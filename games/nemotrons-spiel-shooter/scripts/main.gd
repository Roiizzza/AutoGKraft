extends Node3D
## Darstellung und Eingabe: zeigt die Sim in 3D, mit First- und Third-Person-Kamera.
## Steuerung: WASD/Pfeile, Maus (Umsehen), Leertaste oder Linksklick (Schiessen), Shift (Rennen),
## V (Kamera wechseln), Esc (Pause). Auf dem Handy: Touch-Stick, Wischen, Knoepfe.

const Sim = preload("res://scripts/sim.gd")
const Ui = preload("res://kit/ui.gd")
const Sfx = preload("res://kit/sfx.gd")
const Save = preload("res://kit/save.gd")
const World = preload("res://kit/world.gd")
const Level = preload("res://kit/level.gd")
const Rig = preload("res://kit/rig.gd")
const Actors = preload("res://kit/actors.gd")
const Models = preload("res://kit/models.gd")
const Hud = preload("res://kit/hud.gd")
const Minimap = preload("res://kit/minimap.gd")
const Input3D = preload("res://kit/input3d.gd")
const Perks = preload("res://kit/perks.gd")
const Fx3d = preload("res://kit/fx3d.gd")

var config: Dictionary
var sim: Sim
var menu: VBoxContainer
var perk_menu: VBoxContainer
var rig
var hud
var input
var minimap
var enemy_nodes := {}
var look_yaw := 0.0
var look_pitch := 0.0
var autoplay := false # true: Eingaben kommen vom Bot (Tests, Screenshots)
var _clock := 0.0
var _moving := false


func _ready() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var level0: Dictionary = config["levels"][0].duplicate(true)
	level0["wall_height"] = config["wall_height"]
	level0["wall_model"] = config["wall_model"]
	World.build(self, level0["theme"])
	Level.build(self, level0)
	rig = Rig.new()
	add_child(rig)
	rig.set_hero(Models.make("plattformer/character", 1.7))
	rig.set_viewmodel(Models.make("shooter/blaster", 0.32))
	hud = Hud.new()
	add_child(hud)
	hud.add_bar("hp", Rect2(24, 24, 320, 26), Color("#58c46a"))
	hud.add_text("kills", Vector2(24, 60), 30)
	hud.add_text("wave", Vector2(24, 100), 24)
	hud.add_pause(_pause)
	hud.crosshair(true)
	minimap = Minimap.new(float(level0["arena_half"]))
	hud.add_child(minimap)
	input = Input3D.new(hud, ["fire", "jump", "cam"], [KEY_SPACE], [])
	sim = Sim.new(config)
	_scatter_props()
	_show_start()


## Gras, Wolken und Baeume aus den Kenney-Paketen, nur zur Zierde.
func _scatter_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var level_cfg: Dictionary = config["levels"][sim.level_index]
	var half := float(level_cfg["arena_half"])
	var list: Array = []
	for i in 40:
		list.append({"model": "shooter/grass", "x": rng.randf_range(-half, half), "z": rng.randf_range(-half, half),
			"h": 0.35, "ry": rng.randf_range(0, 360)})
	for i in 10:
		var side := 1.0 if i % 2 == 0 else -1.0
		list.append({"model": "shooter/cloud", "x": rng.randf_range(-45, 45), "y": rng.randf_range(26, 34),
			"z": side * rng.randf_range(35, 60), "h": 9.0, "ry": rng.randf_range(0, 360)})
	Level.props(self, list)
	
	# Kristall-Kern in der Mitte
	var kern := Models.make("custom/kristall_kern", 2.5)
	kern.position = Vector3(0, 1.25, 0)
	add_child(kern)
	
	# 8 Kristall-Cluster
	for i in 8:
		var angle := rng.randf_range(0, 360)
		var dist := rng.randf_range(half * 0.3, half * 0.8)
		var x := sin(deg_to_rad(angle)) * dist
		var z := cos(deg_to_rad(angle)) * dist
		var cluster := Models.make("plattformer/brick", rng.randf_range(0.8, 1.2))
		Models.tint(cluster, Color("#00ffff44"))
		cluster.position = Vector3(x, 0.5, z)
		cluster.rotation.y = rng.randf_range(0, 360)
		add_child(cluster)


func _show_start() -> void:
	input.capture(false)
	menu = Ui.info_screen(self, "Arena", ["WASD: laufen    Maus: umsehen", "Leertaste oder Klick: schießen",
		"V: Kamera wechseln    Shift: rennen", "Am Wellenende wählst du eine Verbesserung."],
		"Start", _start)
	var best: int = Save.read("best", 0)
	if best > 0:
		Ui.label(menu, "Bestwert: %d Abschüsse" % best, Vector2.ZERO, 26)


func _show_end(title: String) -> void:
	input.capture(false)
	menu = Ui.screen(self, title)
	Ui.label(menu, "Abschüsse: %d   Welle: %d" % [sim.score, sim.wave], Vector2.ZERO, 28)
	Ui.menu_button(menu, "Neu starten", "green").pressed.connect(_start)


func _start() -> void:
	_close_menu()
	sim = Sim.new(config)
	for node: Node3D in enemy_nodes.values():
		node.queue_free()
	enemy_nodes.clear()
	look_yaw = 0.0
	look_pitch = 0.0
	hud.toast("Los!")


func _pause() -> void:
	if menu != null or perk_menu != null:
		return
	input.capture(false)
	menu = Ui.screen(self, "Pause")
	Ui.menu_button(menu, "Weiter", "green").pressed.connect(_close_menu)
	Ui.menu_button(menu, "Neu starten", "yellow").pressed.connect(_start)
	var sound := Ui.menu_button(menu, "Ton: Ein" if not Sfx.muted else "Ton: Aus", "grey")
	sound.pressed.connect(func():
		Sfx.muted = not Sfx.muted
		sound.text = "Ton: Ein" if not Sfx.muted else "Ton: Aus")


func _close_menu() -> void:
	if menu != null:
		menu.get_meta("screen").queue_free()
		menu = null
	input.capture(true)


func _unhandled_input(event: InputEvent) -> void:
	if menu == null and perk_menu == null:
		input.event(event)


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	var running := menu == null and perk_menu == null
	if running:
		_clock += dt
		_gather_input()
		sim.step(dt)
		_play_events()
		if not sim.perk_choices.is_empty() and not autoplay:
			input.capture(false)
			perk_menu = Perks.show_menu(self, sim.perk_choices, _perk_chosen)
		if sim.status != "playing":
			Sfx.play(self, "confirm" if sim.status == "won" else "lose")
			if sim.score > int(Save.read("best", 0)):
				Save.store("best", sim.score)
			_show_end("Gewonnen!" if sim.status == "won" else "Verloren")
	input.end_frame()
	rig.pitch = look_pitch
	rig.update(sim.player_pos, sim.yaw, dt)
	Models.play(rig.hero(), "walk" if _moving else "idle")
	_sync_enemies()
	_update_hud()


func _perk_chosen(perk: Dictionary) -> void:
	sim.choose_perk(sim.perk_choices.find(perk))
	perk_menu = null
	input.capture(true)
	hud.toast(String(perk["name"]))
	Sfx.play(self, "powerup")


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
	sim.fire = input.fire
	_moving = input.move.length() > 0.1


func _play_events() -> void:
	for e: Dictionary in sim.events:
		match e["t"]:
			"shot":
				var fwd := Vector3(sim.forward().x, 0, sim.forward().y)
				var from := Vector3(sim.player_pos.x, 1.3, sim.player_pos.y) + fwd * 0.9
				var target: Vector2 = e["to"]
				Fx3d.tracer(self, from, Vector3(target.x, 1.1, target.y))
				rig.kick()
				Sfx.play(self, "blaster", -8.0)
			"hit":
				var pos: Vector2 = e["pos"]
				Fx3d.burst(self, Vector3(pos.x, 1.2, pos.y), Color("#ffd86b"), 8)
				Fx3d.float_text(self, Vector3(pos.x, 2.2, pos.y), str(e["dmg"]), Color("#ffe14d"))
				hud.hit_marker()
				Sfx.play(self, "enemy_hurt", -6.0)
				if enemy_nodes.has(e["id"]):
					Actors.flash(enemy_nodes[e["id"]])
			"kill":
				var pos: Vector2 = e["pos"]
				Fx3d.explosion(self, Vector3(pos.x, 1.0, pos.y), Color("#ff6a4d"))
				Sfx.play(self, "enemy_destroy")
				if enemy_nodes.has(e["id"]):
					enemy_nodes[e["id"]].queue_free()
					enemy_nodes.erase(e["id"])
			"hurt":
				hud.hurt()
				rig.shake(0.05)
				Sfx.play(self, "drop")
			"wave":
				Sfx.play(self, "powerup")
				hud.toast("Welle %d!" % e["n"])
	sim.events.clear()


func _make_enemy(e: Dictionary) -> Node3D:
	var type: Dictionary = config["enemy_types"][e["type"]]
	if type.has("model"):
		return Models.make(String(type["model"]), float(type["height"]))
	var node := Actors.make_enemy(Color(String(type["color"])))
	node.scale = Vector3.ONE * float(type["height"]) / 1.95
	return node


func _sync_enemies() -> void:
	var alive := {}
	for e: Dictionary in sim.enemies:
		var id: int = e["id"]
		alive[id] = true
		if not enemy_nodes.has(id):
			var made := _make_enemy(e)
			add_child(made)
			enemy_nodes[id] = made
		var node: Node3D = enemy_nodes[id]
		var type: Dictionary = config["enemy_types"][e["type"]]
		var pos: Vector2 = e["pos"]
		var lift := float(type.get("fly", 0.0)) + sin(_clock * 3.0 + id) * 0.15
		node.position = Vector3(pos.x, lift + absf(sin(_clock * 8.0 + id)) * 0.06 * (0.0 if type.has("fly") else 1.0), pos.y)
		var to_player: Vector2 = sim.player_pos - pos
		node.rotation.y = atan2(-to_player.x, -to_player.y)
	for id in enemy_nodes.keys():
		if not alive.has(id):
			enemy_nodes[id].queue_free()
			enemy_nodes.erase(id)


func _update_hud() -> void:
	hud.set_bar("hp", sim.hp / float(sim.stats["hp_max"]))
	hud.set_text("kills", "Abschüsse %d / %d" % [sim.score, int(config["kills_to_win"])])
	hud.set_text("wave", "Welle %d" % sim.wave)
	hud.add_hint("V: Kamera (%s)   Leertaste/Klick: Schießen   Shift: Rennen" % \
		("Third Person" if rig.third_person else "First Person"))
	var dots: Array = []
	for e: Dictionary in sim.enemies:
		dots.append({"pos": e["pos"], "color": Color("#ff5a4d")})
	var level_cfg: Dictionary = config["levels"][sim.level_index]
	minimap.set_data(sim.player_pos, sim.yaw, level_cfg["walls"], dots)
