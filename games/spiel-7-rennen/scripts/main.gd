extends Node3D
## Darstellung und Eingabe des 3D-Rennspiels. Steuerung: W/Pfeil hoch Gas, S Bremse/Rueckwaerts,
## A/D lenken, Esc Pause. Handy: Stick (links/rechts lenkt, Gas automatisch, nach unten bremst).

const Sim = preload("res://scripts/sim.gd")
const Ui = preload("res://kit/ui.gd")
const Sfx = preload("res://kit/sfx.gd")
const Save = preload("res://kit/save.gd")
const World = preload("res://kit/world.gd")
const Level = preload("res://kit/level.gd")
const Track = preload("res://kit/track.gd")
const ChaseCam = preload("res://kit/chase_cam.gd")
const Models = preload("res://kit/models.gd")
const Hud = preload("res://kit/hud.gd")
const Minimap = preload("res://kit/minimap.gd")
const Input3D = preload("res://kit/input3d.gd")
const Fx3d = preload("res://kit/fx3d.gd")

var config: Dictionary
var sim: Sim
var menu: VBoxContainer
var cam
var hud
var input
var minimap
var autoplay := false
var _car: Node3D
var _rival_nodes: Array[Node3D] = []
var _clock := 0.0
var _smoke_t := 0.0
var _motor_t := 0.0
var _hud_visible := true
var _track_index: int = 0
var _track_cfg: Dictionary


func _ready() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	_show_start()


func _add_clouds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 20:
		var cloud := Models.make("shooter/cloud", rng.randf_range(8.0, 15.0))
		cloud.position = Vector3(rng.randf_range(-180.0, 180.0), rng.randf_range(25.0, 45.0), rng.randf_range(-180.0, 180.0))
		cloud.rotation.y = deg_to_rad(rng.randf_range(0.0, 360.0))
		add_child(cloud)

func _show_track_select() -> void:
	_set_hud_visible(false)
	menu = Ui.screen(self, "Strecke wählen")
	var tracks: Array = config["tracks"]
	for i in tracks.size():
		var t: Dictionary = tracks[i]
		var btn = Ui.menu_button(menu, "%s (%d Runden, %d s)" % [t["name"], int(t["laps"]), int(t["time_limit"])], "blue")
		var idx: int = i
		btn.pressed.connect(_on_track_selected.bind(idx))
	Ui.menu_button(menu, "Zurück", "grey").pressed.connect(_show_start)

func _on_track_selected(track_index: int) -> void:
	_track_index = track_index
	_track_cfg = config["tracks"][_track_index]
	_close_menu()
	_start_race()
	_build_track()

func _build_track() -> void:
	var world_name: String = "tag"
	var overrides: Dictionary = {}
	match _track_cfg["name"]:
		"Canyon":
			world_name = "abend"
			overrides = {"fog_density": 0.0, "sun_energy": 1.0, "ambient": 0.4}
		"Oase":
			world_name = "tag"
			overrides = {"fog_density": 0.002, "sun_energy": 1.2, "ambient": 0.5}
		_:
			world_name = "tag"
			overrides = {"fog_density": 0.002, "sun_energy": 1.3, "ambient": 0.5}
	World.build(self, world_name, overrides)
	Level.ground(self, 400.0, Color("#c9b896"))
	_add_clouds()
	Track.build(self, sim.centerline, float(_track_cfg["road_width"]))
	Track.trees(self, sim.centerline, float(_track_cfg["road_width"]) / 2.0 + 4.0, "stadt/grass-trees-tall", 3.5, 5, 3)
	var finish := Models.make_sized("rennen/track-finish", Vector3(float(_track_cfg["road_width"]) + 3.0, 6.0, 5.0))
	finish.position = Vector3(sim.centerline[0].x, 0.0, sim.centerline[0].y)
	finish.rotation.y = Sim._yaw_of(sim.tangents[0])
	add_child(finish)

func _start_race() -> void:
	for n in _rival_nodes:
		n.queue_free()
	_rival_nodes.clear()
	sim = Sim.new(config, _track_index)
	_car = Models.make("rennen/vehicle-truck-red", 1.3)
	add_child(_car)
	for r: Dictionary in _track_cfg["rivals"]:
		var node := Models.make(String(r["color"]), 1.3)
		add_child(node)
		_rival_nodes.append(node)
	cam = ChaseCam.new()
	add_child(cam)
	cam.mode = "chase"
	cam.distance = 7.5
	cam.height = 3.2
	hud = Hud.new()
	add_child(hud)
	hud.add_bar("boost", Rect2(24, 24, 260, 20), Color("#ffb13d"))
	hud.add_text("speed", Vector2(24, 50), 34)
	hud.add_text("lap", Vector2(24, 94), 26)
	hud.add_text("place", Vector2(24, 128), 26)
	hud.add_text("time", Vector2(1010, 24), 26)
	hud.add_pause(_pause)
	hud.add_hint("W: Gas   S: Bremse   A/D: lenken   Esc: Pause")
	minimap = Minimap.new(80.0)
	minimap.polyline = sim.centerline
	hud.add_child(minimap)
	input = Input3D.new(hud, [], [], [])
	input.mouse_look = false
	_set_hud_visible(true)
	hud.toast("Los!")

func _show_start() -> void:
	_set_hud_visible(false)
	menu = Ui.info_screen(self, "Wüsten-Rally", ["W/S: Gas und Bremse    A/D: lenken",
		"Fahre 3 Runden, bevor die Zeit abl\u00e4uft.",
		"Gelbe Boost-Felder geben kurz Schub.", "Neben der Straße wirst du langsamer."], "Start", _start_track_0)
	Ui.menu_button(menu, "Streckenwahl", "blue").pressed.connect(_show_track_select)
	Ui.menu_button(menu, "Beenden", "grey").pressed.connect(_quit_game)

func _start_track_0() -> void:
	_on_track_selected(0)

func _quit_game() -> void:
	get_tree().quit()


func _set_hud_visible(visible: bool) -> void:
	_hud_visible = visible
	if hud != null:
		hud.visible = visible

func _show_end(title: String) -> void:
	_set_hud_visible(false)
	menu = Ui.screen(self, title)
	Ui.label(menu, "Runden: %d   Zeit: %.1f s   Platz %d" % [sim.score, sim.time, sim.place], Vector2.ZERO, 26)
	if sim.status == "won":
		Ui.menu_button(menu, "Neu starten", "green").pressed.connect(_start)
		if _track_index < config["tracks"].size() - 1:
			Ui.menu_button(menu, "Nächstes Rennen", "blue").pressed.connect(_next_track)
		Ui.menu_button(menu, "Menü", "gray").pressed.connect(_show_track_select)
	else:
		Ui.menu_button(menu, "Neu versuchen", "green").pressed.connect(_start)
		Ui.menu_button(menu, "Menü", "gray").pressed.connect(_show_track_select)

func _next_track() -> void:
	_close_menu()
	_on_track_selected(_track_index + 1)


func _start() -> void:
	_close_menu()
	_start_race()


func _pause() -> void:
	if menu != null:
		return
	_set_hud_visible(false)
	menu = Ui.screen(self, "Pause")
	Ui.menu_button(menu, "Weiter", "green").pressed.connect(_close_menu)
	Ui.menu_button(menu, "Neu starten", "yellow").pressed.connect(_start)
	Ui.menu_button(menu, "Aufgeben", "red").pressed.connect(_show_track_select)


func _close_menu() -> void:
	if menu != null:
		menu.get_meta("screen").queue_free()
		menu = null
	_set_hud_visible(true)


func _unhandled_input(event: InputEvent) -> void:
	if menu == null:
		input.event(event)


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_clock += dt
	if menu == null and sim != null:
		if not autoplay and input != null:
			input.poll()
			var gas: float = input.move.y
			if input.touch.enabled:
				gas = 1.0 if input.move.y > -0.3 else -1.0
			sim.move = Vector2(input.move.x, gas)
			if input.pause_pressed:
				_pause()
		sim.step(dt)
		_play_events()
		_motor_sound(dt)
		if sim.status != "playing":
			Sfx.play(self, "confirm" if sim.status == "won" else "lose")
			if sim.status == "won":
				var best_key: String = "best_time_track_%d" % _track_index
				var best: float = float(Save.read(best_key, 0.0))
				if best == 0.0 or sim.time < best:
					Save.store(best_key, snappedf(sim.time, 0.1))
			_show_end("Ziel!" if sim.status == "won" else "Zeit abgelaufen")
	if input != null:
		input.end_frame()
	if sim != null:
		_update_view(dt)


func _play_events() -> void:
	for e: Dictionary in sim.events:
		match e["t"]:
			"lap":
				hud.toast("Runde %d / %d" % [e["n"], int(_track_cfg["laps"])])
				Sfx.play(self, "confirm")
			"boost":
				cam.shake(0.18)
				Sfx.play(self, "powerup")
				hud.toast("Boost!", 0.8)
				Fx3d.burst(self, _car.position + Vector3(0, 0.5, 0), Color("#ffb13d"), 8)
	sim.events.clear()


func _motor_sound(dt: float) -> void:
	_motor_t -= dt
	if sim.speed > 10.0 and _motor_t <= 0.0:
		_motor_t = 0.3
		Sfx.play(self, "blaster_repeater", -10.0)

func _update_view(dt: float) -> void:
	var car_y: float = sim.jump_offset_y
	_car.position = Vector3(sim.player_pos.x, car_y, sim.player_pos.y)
	_car.rotation.y = sim.yaw
	_car.rotation.z = lerpf(_car.rotation.z, -sim.move.x * 0.12 * clampf(sim.speed / 20.0, 0.0, 1.0), dt * 6.0)
	for i in _rival_nodes.size():
		var r: Dictionary = sim.rivals[i]
		_rival_nodes[i].position = Vector3(r["pos"].x, 0.0, r["pos"].y)
		_rival_nodes[i].rotation.y = r["yaw"]
	cam.fov = 70.0 + (8.0 if sim.boost_left > 0.0 else 0.0)
	cam.follow(Vector3(sim.player_pos.x, car_y, sim.player_pos.y), sim.yaw, dt)
	_smoke_t -= dt
	if (sim.offroad and sim.speed > 5.0 or sim.boost_left > 0.0) and _smoke_t <= 0.0:
		_smoke_t = 0.08
		Fx3d.burst(self, _car.position + Vector3(0, 0.3, 0), Color("#a58a5c") if sim.offroad else Color("#ffb13d"), 5)
	hud.set_bar("boost", sim.boost_left / float(_track_cfg["boost_time"]))
	hud.set_text("speed", "%d km/h" % int(absf(sim.speed) * 3.6))
	hud.set_text("lap", "Runde %d / %d" % [mini(sim.score + 1, int(_track_cfg["laps"])), int(_track_cfg["laps"])])
	hud.set_text("place", "Platz %d / %d" % [sim.place, sim.rivals.size() + 1])
	hud.set_text("time", "%d s" % int(maxf(0.0, float(_track_cfg["time_limit"]) - sim.time)))
	var dots: Array = [{"pos": sim.player_pos, "color": Color("#ff4d4d")}]
	for r: Dictionary in sim.rivals:
		dots.append({"pos": r["pos"], "color": Color("#9cf06a")})
	minimap.set_data(sim.player_pos, sim.yaw, [], dots)