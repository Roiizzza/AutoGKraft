extends Node3D
## Darstellung und Eingabe des 3D-Huepfspiels (Third Person; V wechselt in First Person).
## Steuerung: WASD/Pfeile, Maus (Umsehen), Leertaste (Springen), Shift (Rennen), Esc (Pause).
## Auf dem Handy: Touch-Stick, Wischen, Knoepfe Sprung und Kamera.

const Sim = preload("res://scripts/sim.gd")
const Ui = preload("res://kit/ui.gd")
const Sfx = preload("res://kit/sfx.gd")
const Save = preload("res://kit/save.gd")
const World = preload("res://kit/world.gd")
const Level = preload("res://kit/level.gd")
const Rig = preload("res://kit/rig.gd")
const Models = preload("res://kit/models.gd")
const Hud = preload("res://kit/hud.gd")
const Input3D = preload("res://kit/input3d.gd")
const Fx3d = preload("res://kit/fx3d.gd")

var config: Dictionary
var sim: Sim
var menu: VBoxContainer
var rig
var hud
var input
var look_yaw := 0.0
var look_pitch := -0.25
var autoplay := false
var _clock := 0.0
var _plat_nodes: Array[Node3D] = []
var _coin_nodes: Array[Node3D] = []
var _flag: Node3D
var _moving := false


func _ready() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	World.build(self, "tag", {"fog_density": 0.002})
	_build_level()
	rig = Rig.new()
	add_child(rig)
	rig.third_person = true
	rig.set_hero(Models.make("plattformer/character", 1.1))
	rig.set_viewmodel(Node3D.new())
	hud = Hud.new()
	add_child(hud)
	hud.add_bar("time", Rect2(24, 24, 320, 22), Color("#4fa3ff"))
	hud.add_text("coins", Vector2(24, 54), 30)
	hud.add_text("lives", Vector2(24, 94), 24)
	hud.add_pause(_pause)
	hud.add_hint("Leertaste: springen   V: Kamera   Shift: rennen")
	input = Input3D.new(hud, ["jump", "cam"], [], [KEY_SPACE])
	sim = Sim.new(config)
	_show_start()


func _build_level() -> void:
	for p: Dictionary in config["platforms"]:
		var size := Vector3(float(p["w"]), 0.55, float(p["d"]))
		var node := Models.make_sized(String(p["model"]), size)
		add_child(node)
		_plat_nodes.append(node)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var props: Array = []
	for i in 14:
		props.append({"model": "plattformer/cloud", "x": rng.randf_range(-25, 30), "y": rng.randf_range(-22, -12),
			"z": rng.randf_range(-100, 10), "h": rng.randf_range(3, 5), "ry": rng.randf_range(0, 360)})
	for p: Dictionary in config["platforms"]:
		if String(p["kind"]) == "static" and rng.randf() < 0.7:
			props.append({"model": "plattformer/grass", "x": float(p["x"]) + float(p["w"]) * 0.3, "y": float(p["y"]),
				"z": float(p["z"]) + float(p["d"]) * 0.3, "h": 0.35, "ry": rng.randf_range(0, 360)})
	Level.props(self, props)
	for c: Dictionary in config["coins"]:
		var coin := Models.make("plattformer/coin", 0.6, 1.0, true)
		coin.position = Vector3(float(c["x"]), float(c["y"]), float(c["z"]))
		add_child(coin)
		_coin_nodes.append(coin)
	var goal: Dictionary = config["goal"]
	_flag = Models.make("plattformer/flag", 2.2)
	_flag.position = Vector3(float(goal["x"]), float(goal["y"]), float(goal["z"]))
	add_child(_flag)


func _show_start() -> void:
	input.capture(false)
	menu = Ui.info_screen(self, "Hüpf-Insel", ["WASD: laufen    Maus: umsehen", "Leertaste: springen (auch in der Luft kurz nach der Kante)",
		"Sammle %d Münzen und erreiche die Fahne." % int(config["coins_needed"]), "Fällst du, geht es zum letzten Rastplatz."],
		"Start", _start)
	var best: int = Save.read("best_coins", 0)
	if best > 0:
		Ui.label(menu, "Bestwert: %d Münzen" % best, Vector2.ZERO, 26)


func _show_end(title: String) -> void:
	input.capture(false)
	menu = Ui.screen(self, title)
	Ui.label(menu, "Münzen: %d   Zeit: %d s" % [sim.score, int(sim.time)], Vector2.ZERO, 28)
	Ui.menu_button(menu, "Neu starten", "green").pressed.connect(_start)


func _start() -> void:
	_close_menu()
	sim = Sim.new(config)
	look_yaw = 0.0
	look_pitch = -0.25
	hud.toast("Los!")


func _pause() -> void:
	if menu != null:
		return
	input.capture(false)
	menu = Ui.screen(self, "Pause")
	Ui.menu_button(menu, "Weiter", "green").pressed.connect(_close_menu)
	Ui.menu_button(menu, "Neu starten", "yellow").pressed.connect(_start)


func _close_menu() -> void:
	if menu != null:
		menu.get_meta("screen").queue_free()
		menu = null
	input.capture(true)


func _unhandled_input(event: InputEvent) -> void:
	if menu == null:
		input.event(event)


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_clock += dt
	if menu == null:
		_gather_input()
		sim.step(dt)
		_play_events()
		if sim.status != "playing":
			Sfx.play(self, "confirm" if sim.status == "won" else "lose")
			if sim.score > int(Save.read("best_coins", 0)):
				Save.store("best_coins", sim.score)
			_show_end("Geschafft!" if sim.status == "won" else "Verloren")
	input.end_frame()
	rig.pitch = look_pitch
	rig.update(sim.player_pos, sim.yaw, dt, sim.player_y)
	_animate()
	_update_view()


func _gather_input() -> void:
	if autoplay:
		look_yaw = sim.yaw
		return
	input.poll()
	var look: Vector2 = input.take_look()
	look_yaw -= look.x
	look_pitch = clampf(look_pitch - look.y, -1.2, 1.2)
	if input.cam_pressed:
		rig.toggle()
	if input.pause_pressed:
		_pause()
	sim.move = input.move
	sim.yaw = look_yaw
	sim.sprint = input.sprint
	if input.jump_pressed:
		sim.jump_request = true
	_moving = input.move.length() > 0.1


func _play_events() -> void:
	for e: Dictionary in sim.events:
		var feet := Vector3(sim.player_pos.x, sim.player_y, sim.player_pos.y)
		match e["t"]:
			"jump":
				Sfx.play(self, "jump_a", -6.0)
			"land":
				Sfx.play(self, "plat_land", -6.0)
				Fx3d.ring(self, feet + Vector3(0, 0.05, 0), Color(1, 1, 1, 0.6), 0.8)
			"coin":
				var c: Dictionary = config["coins"][e["i"]]
				var pos := Vector3(float(c["x"]), float(c["y"]), float(c["z"]))
				Fx3d.burst(self, pos, Color("#ffd23d"), 12)
				Fx3d.float_text(self, pos + Vector3(0, 0.5, 0), "+1", Color("#ffd23d"))
				Sfx.play(self, "plat_coin")
			"fall":
				Sfx.play(self, "plat_fall")
				hud.hurt()
			"respawn":
				hud.toast("Weiter geht's!")
			"goal":
				Fx3d.explosion(self, feet + Vector3(0, 1, 0), Color("#ffd23d"))
	sim.events.clear()


func _animate() -> void:
	var animation := "jump" if not sim.on_ground else ("walk" if (_moving or autoplay and sim.move.length() > 0.1) else "idle")
	Models.play(rig.hero(), animation)
	rig.hero().rotation.y = 0.0 if not autoplay else 0.0


func _update_view() -> void:
	for i in _plat_nodes.size():
		var p: Vector3 = sim.platform_pos(i)
		var node := _plat_nodes[i]
		node.visible = sim.platform_alive(i)
		node.position = Vector3(p.x, p.y - 0.55, p.z)
		if sim.platform_state(i) == 1:
			node.position.x += sin(_clock * 60.0) * 0.05
	for i in _coin_nodes.size():
		_coin_nodes[i].visible = not sim.coins_taken[i]
		_coin_nodes[i].rotation.y = _clock * 3.0
	_flag.rotation.y = sin(_clock * 2.0) * 0.2
	hud.set_bar("time", 1.0 - sim.time / float(config["time_limit"]))
	hud.set_text("coins", "Münzen %d / %d" % [sim.score, int(config["coins_needed"])])
	hud.set_text("lives", "Leben %d" % sim.lives)
