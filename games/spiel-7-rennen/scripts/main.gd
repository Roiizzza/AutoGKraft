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


func _ready() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	sim = Sim.new(config)
	World.build(self, "tag", {"fog_density": 0.002, "sun_energy": 1.3, "ambient": 0.5})
	Level.ground(self, 400.0, Color("#c9b896"))
	_add_clouds()
	Track.build(self, sim.centerline, float(config["road_width"]))
	Track.trees(self, sim.centerline, float(config["road_width"]) / 2.0 + 4.0, "stadt/grass-trees-tall", 3.5, 5, 3)
	var finish := Models.make_sized("rennen/track-finish", Vector3(float(config["road_width"]) + 3.0, 6.0, 5.0))
	finish.position = Vector3(sim.centerline[0].x, 0.0, sim.centerline[0].y)
	finish.rotation.y = Sim._yaw_of(sim.tangents[0])
	add_child(finish)
	_car = Models.make("rennen/vehicle-truck-red", 1.3)
	add_child(_car)
	for r: Dictionary in config["rivals"]:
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
	_show_start()


func _add_clouds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 20:
		var cloud := Models.make("shooter/cloud", rng.randf_range(8.0, 15.0))
		cloud.position = Vector3(rng.randf_range(-180.0, 180.0), rng.randf_range(25.0, 45.0), rng.randf_range(-180.0, 180.0))
		cloud.rotation.y = deg_to_rad(rng.randf_range(0.0, 360.0))
		add_child(cloud)

func _show_start() -> void:
	_set_hud_visible(false)
	menu = Ui.info_screen(self, "Wüsten-Rally", ["W/S: Gas und Bremse    A/D: lenken",
		"Fahre %d Runden, bevor die Zeit abl\u00e4uft." % int(config["laps"]),
		"Gelbe Boost-Felder geben kurz Schub.", "Neben der Stra\u00dfe wirst du langsamer."], "Start", _start)
	var best: float = Save.read("best_time", 0.0)
	if best > 0.0:
		Ui.label(menu, "Bestzeit: %.1f s" % best, Vector2.ZERO, 26)


func _set_hud_visible(visible: bool) -> void:
	_hud_visible = visible
	if hud != null:
		hud.visible = visible

func _show_end(title: String) -> void:
	_set_hud_visible(false)
	menu = Ui.screen(self, title)
	Ui.label(menu, "Runden: %d   Zeit: %.1f s   Platz %d" % [sim.score, sim.time, sim.place], Vector2.ZERO, 26)
	Ui.menu_button(menu, "Neu starten", "green").pressed.connect(_start)


func _start() -> void:
	_close_menu()
	sim = Sim.new(config)
	_set_hud_visible(true)
	hud.toast("Los!")


func _pause() -> void:
	if menu != null:
		return
	_set_hud_visible(false)
	menu = Ui.screen(self, "Pause")
	Ui.menu_button(menu, "Weiter", "green").pressed.connect(_close_menu)
	Ui.menu_button(menu, "Neu starten", "yellow").pressed.connect(_start)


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
	if menu == null:
		if not autoplay:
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
			if sim.status == "won" and (float(Save.read("best_time", 0.0)) == 0.0 or sim.time < float(Save.read("best_time", 0.0))):
				Save.store("best_time", snappedf(sim.time, 0.1))
			_show_end("Ziel!" if sim.status == "won" else "Zeit abgelaufen")
	input.end_frame()
	_update_view(dt)


func _play_events() -> void:
	for e: Dictionary in sim.events:
		match e["t"]:
			"lap":
				hud.toast("Runde %d / %d" % [e["n"], int(config["laps"])])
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
	_car.position = Vector3(sim.player_pos.x, 0.0, sim.player_pos.y)
	_car.rotation.y = sim.yaw
	_car.rotation.z = lerpf(_car.rotation.z, -sim.move.x * 0.12 * clampf(sim.speed / 20.0, 0.0, 1.0), dt * 6.0)
	for i in _rival_nodes.size():
		var r: Dictionary = sim.rivals[i]
		_rival_nodes[i].position = Vector3(r["pos"].x, 0.0, r["pos"].y)
		_rival_nodes[i].rotation.y = r["yaw"]
	cam.fov = 70.0 + (8.0 if sim.boost_left > 0.0 else 0.0)
	cam.follow(Vector3(sim.player_pos.x, 0.0, sim.player_pos.y), sim.yaw, dt)
	_smoke_t -= dt
	if (sim.offroad and sim.speed > 5.0 or sim.boost_left > 0.0) and _smoke_t <= 0.0:
		_smoke_t = 0.08
		Fx3d.burst(self, _car.position + Vector3(0, 0.3, 0), Color("#a58a5c") if sim.offroad else Color("#ffb13d"), 5)
	hud.set_bar("boost", sim.boost_left / float(config["boost_time"]))
	hud.set_text("speed", "%d km/h" % int(absf(sim.speed) * 3.6))
	hud.set_text("lap", "Runde %d / %d" % [mini(sim.score + 1, int(config["laps"])), int(config["laps"])])
	hud.set_text("place", "Platz %d / %d" % [sim.place, sim.rivals.size() + 1])
	hud.set_text("time", "%d s" % int(maxf(0.0, float(config["time_limit"]) - sim.time)))
	var dots: Array = [{"pos": sim.player_pos, "color": Color("#ff4d4d")}]
	for r: Dictionary in sim.rivals:
		dots.append({"pos": r["pos"], "color": Color("#9cf06a")})
	minimap.set_data(sim.player_pos, sim.yaw, [], dots)