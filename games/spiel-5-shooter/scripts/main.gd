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
const Settings = preload("res://kit/settings.gd")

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
var autoplay := false
var _clock := 0.0
var _moving := false
var _current_level_index := 0
var _music_player: AudioStreamPlayer
var _boss_hp_bar_id := "boss"


func _ready() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	_current_level_index = 0
	_build_current_level()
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
	_refresh_minimap()
	input = Input3D.new(hud, ["fire", "jump", "cam"], [KEY_SPACE], [])
	sim = Sim.new(config)
	_show_start()


func _build_current_level() -> void:
	var level: Dictionary = config["levels"][_current_level_index]
	World.build(self, level["world_tag"])
	Level.build(self, level)
	_scatter_props(level)


func _scatter_props(level: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 if _current_level_index == 0 else 13
	var half := float(level["arena_half"])
	var list: Array = []
	if _current_level_index == 0:
		for i in 40:
			list.append({"model": "shooter/grass", "x": rng.randf_range(-half, half), "z": rng.randf_range(-half, half),
				"h": 0.35, "ry": rng.randf_range(0, 360)})
		for i in 10:
			var side := 1.0 if i % 2 == 0 else -1.0
			list.append({"model": "shooter/cloud", "x": rng.randf_range(-45, 45), "y": rng.randf_range(26, 34),
				"z": side * rng.randf_range(35, 60), "h": 9.0, "ry": rng.randf_range(0, 360)})
	else:
		for i in 30:
			list.append({"model": "stadt/grass-trees", "x": rng.randf_range(-half, half), "z": rng.randf_range(-half, half),
				"h": 2.0, "ry": rng.randf_range(0, 360)})
		for i in 15:
			var side := 1.0 if i % 2 == 0 else -1.0
			list.append({"model": "shooter/cloud", "x": rng.randf_range(-50, 50), "y": rng.randf_range(30, 40),
				"z": side * rng.randf_range(40, 70), "h": 12.0, "ry": rng.randf_range(0, 360)})
	Level.props(self, list)


func _show_start() -> void:
	input.capture(false)
	menu = Ui.info_screen(self, "Prismatiker", ["Stick / WASD: Bewegen    Maus / Wischen: Zielen",
		"Leertaste / Klick / Tippen: Schiessen    V: Kamera wechseln    Shift: Rennen",
		"Alle 10 Abschüsse wählst du eine Verbesserung. Boss bei 35 Abschüssen."],
		"Start", _start)
	var best: int = Save.read("best", 0)
	if best > 0:
		Ui.label(menu, "Bestwert: %d Abschüsse" % best, Vector2.ZERO, 26)


func _show_end(title: String) -> void:
	input.capture(false)
	menu = Ui.screen(self, title)
	var acc: float = 0.0
	if sim.shots_fired > 0:
		acc = sim.score * 100.0 / sim.shots_fired
	var time_str: String = "%02d:%02d" % [int(sim.time) / 60, int(sim.time) % 60]
	Ui.label(menu, "Abschüsse: %d / %d" % [sim.score, int(config["kills_to_win"])], Vector2.ZERO, 28)
	Ui.label(menu, "Welle: %d" % sim.wave, Vector2(0, 40), 24)
	Ui.label(menu, "Zeit: %s" % time_str, Vector2(0, 70), 24)
	Ui.label(menu, "Trefferquote: %.1f %%" % acc, Vector2(0, 100), 24)
	var best: int = Save.read("best", 0)
	Ui.label(menu, "Bestwert: %d" % best, Vector2(0, 130), 24)
	Ui.menu_button(menu, "Neu starten", "green").pressed.connect(_start)


func _start() -> void:
	_close_menu()
	_current_level_index = 0
	_build_current_level()
	sim = Sim.new(config)
	for node: Node3D in enemy_nodes.values():
		node.queue_free()
	enemy_nodes.clear()
	look_yaw = 0.0
	look_pitch = 0.0
	rig.update(sim.player_pos, sim.yaw, 0.0)
	hud.toast("Los!")
	_refresh_minimap()
	if _music_player:
		_music_player.play()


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
		sound.text = "Ton: Ein" if not Sfx.muted else "Ton: Aus"
		_update_audio_volumes())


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
			Sfx.play(self, "confirm" if sim.status == "won" else "lose", 0.0)
			if sim.score > int(Save.read("best", 0)):
				Save.store("best", sim.score)
			_show_end("Gewonnen!" if sim.status == "won" else "Verloren")
			if _music_player:
				_music_player.stop()
		_check_level_change()
	input.end_frame()
	rig.pitch = look_pitch
	rig.update(sim.player_pos, sim.yaw, dt)
	Models.play(rig.hero(), "walk" if _moving else "idle")
	_sync_enemies()
	_update_hud()


func _check_level_change() -> void:
	if sim.level_index != _current_level_index:
		_current_level_index = sim.level_index
		_build_current_level()
		for node: Node3D in enemy_nodes.values():
			node.queue_free()
		enemy_nodes.clear()
		_refresh_minimap()


func _refresh_minimap() -> void:
	var level: Dictionary = config["levels"][_current_level_index]
	if minimap != null:
		minimap.queue_free()
	minimap = Minimap.new(float(level["arena_half"]))
	hud.add_child(minimap)


func _perk_chosen(perk: Dictionary) -> void:
	sim.choose_perk(sim.perk_choices.find(perk))
	perk_menu = null
	input.capture(true)
	hud.toast(String(perk["name"]))
	Sfx.play(self, "powerup", -5.0)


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
				Fx3d.tracer(self, from, Vector3(target.x, 1.1, target.y), Color("#00ffe1"))
				rig.kick(0.08)
				Sfx.play(self, "blaster", -6.0)
			"hit":
				var pos: Vector2 = e["pos"]
				Fx3d.burst(self, Vector3(pos.x, 1.2, pos.y), Color("#ffd86b"), 12)
				Fx3d.float_text(self, Vector3(pos.x, 2.2, pos.y), str(e["dmg"]), Color("#ffe14d"))
				hud.hit_marker()
				Sfx.play(self, "enemy_hurt", -5.0)
				if enemy_nodes.has(e["id"]):
					Actors.flash(enemy_nodes[e["id"]])
			"kill":
				var pos: Vector2 = e["pos"]
				var is_first: bool = e.get("first_kill", false)
				var shake_amt: float = 0.15 if is_first else 0.08
				var vol: float = 0.0 if is_first else -4.0
				Fx3d.explosion(self, Vector3(pos.x, 1.0, pos.y), Color("#ff6a4d"))
				rig.shake(shake_amt)
				Sfx.play(self, "enemy_destroy", vol)
				if enemy_nodes.has(e["id"]):
					enemy_nodes[e["id"]].queue_free()
					enemy_nodes.erase(e["id"])
			"hurt":
				hud.hurt()
				rig.shake(0.05)
				Sfx.play(self, "drop", -3.0)
			"wave":
				Sfx.play(self, "powerup", -5.0)
				hud.toast("Welle %d!" % e["n"])
			"perk":
				hud.toast(String(e["name"]))
				Sfx.play(self, "confirm", -6.0)
			"first_kill":
				hud.toast("Erster Treffer!")
				Sfx.play(self, "confirm", -6.0)
			"level_complete":
				hud.toast("Level abgeschlossen!")
				Sfx.play(self, "powerup", -5.0)
	sim.events.clear()


func _make_enemy(e: Dictionary) -> Node3D:
	var type: Dictionary = config["enemy_types"][e["type"]]
	var name: String = type["name"]
	if name == "Splitter":
		return Models.make("custom/splitter", float(type["height"]))
	elif name == "Prisma":
		var node := Models.make("shooter/enemy-flying", float(type["height"]))
		Models.tint(node, Color("#00ffe1"))
		return node
	elif name == "Monolith":
		return Models.make("custom/monolith", float(type["height"]))
	elif name == "Prismatiker":
		return Models.make("custom/prismatiker", float(type["height"]))
	elif type.has("model"):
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
			var type: Dictionary = config["enemy_types"][e["type"]]
			if type.has("boss"):
				hud.add_bar(_boss_hp_bar_id, Rect2(340, 660, 600, 22), Color("#c03030"))
		var node: Node3D = enemy_nodes[id]
		var type: Dictionary = config["enemy_types"][e["type"]]
		var pos: Vector2 = e["pos"]
		var lift := float(type.get("fly", 0.0)) + sin(_clock * 3.0 + id) * 0.15
		node.position = Vector3(pos.x, lift + absf(sin(_clock * 8.0 + id)) * 0.06 * (0.0 if type.has("fly") else 1.0), pos.y)
		var to_player: Vector2 = sim.player_pos - pos
		node.rotation.y = atan2(-to_player.x, -to_player.y)
		
		if type.has("boss"):
			var hp_ratio: float = e["hp"] / float(type["hp"])
			hud.set_bar(_boss_hp_bar_id, hp_ratio)
	for id in enemy_nodes.keys():
		if not alive.has(id):
			var enemy_type_name: String = ""
			for e in sim.enemies:
				if e["id"] == id:
					enemy_type_name = config["enemy_types"][e["type"]]["name"]
					break
			enemy_nodes[id].queue_free()
			enemy_nodes.erase(id)
			if enemy_type_name == "Prismatiker":
				hud.set_bar(_boss_hp_bar_id, 0.0)


func _update_hud() -> void:
	hud.set_bar("hp", sim.hp / float(sim.stats["hp_max"]))
	hud.set_text("kills", "Abschüsse %d / %d" % [sim.score, int(config["kills_to_win"])])
	hud.set_text("wave", "Welle %d" % sim.wave)
	hud.add_hint("V: Kamera (%s)   Leertaste/Klick: Schiessen   Shift: Rennen" % \
		("Third Person" if rig.third_person else "First Person"))
	var dots: Array = []
	for e: Dictionary in sim.enemies:
		var type: Dictionary = config["enemy_types"][e["type"]]
		var col: Color = Color("#ff5a4d")
		if type.has("boss"):
			col = Color("#ff0000")
		elif type["name"] == "Prisma":
			col = Color("#00ffe1")
		dots.append({"pos": e["pos"], "color": col})
	var level: Dictionary = config["levels"][_current_level_index]
	minimap.set_data(sim.player_pos, sim.yaw, level["walls"], dots)


func _update_audio_volumes() -> void:
	if _music_player:
		_music_player.volume_db = Settings.value("vol") * -20.0