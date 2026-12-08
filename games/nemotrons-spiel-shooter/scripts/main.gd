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
const Minimap = preload("res://scripts/minimap.gd")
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
var _fire_hold_time := 0.0
var _fire_pressed_prev := false
var _kern: Node3D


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
	hud.add_bar("boss", Rect2(340, 660, 600, 22), Color("#ff00ff"))
	hud.set_bar("boss", 0.0)
	hud.add_text("kills", Vector2(24, 60), 30)
	hud.add_text("wave", Vector2(24, 100), 24)
	hud.add_pause(_pause)
	hud.crosshair(true)
	minimap = Minimap.new(float(level0["arena_half"]))
	hud.add_child(minimap)
	input = Input3D.new(hud, ["fire", "jump", "cam"], [KEY_SPACE], [])
	sim = Sim.new(config)
	_scatter_props()
	_hud_set_visible(false)
	_show_start()


## Gras, Wolken und Baeume aus den Kenney-Paketen, nur zur Zierde.
func _scatter_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var level_cfg: Dictionary = config["levels"][sim.level_index]
	var half := float(level_cfg["arena_half"])
	var theme: String = level_cfg["theme"]
	var list: Array = []
	
	if theme == "tag":
		# Level 1: Tag - warm/hell, Gras
		for i in 40:
			list.append({"model": "shooter/grass", "x": rng.randf_range(-half, half), "z": rng.randf_range(-half, half),
				"h": 0.35, "ry": rng.randf_range(0, 360)})
		for i in 10:
			var side := 1.0 if i % 2 == 0 else -1.0
			list.append({"model": "shooter/cloud", "x": rng.randf_range(-45, 45), "y": rng.randf_range(26, 34),
				"z": side * rng.randf_range(35, 60), "h": 9.0, "ry": rng.randf_range(0, 360)})
	elif theme == "nebel":
		# Level 2: Nebel - Moos-Steine, weniger Wolken
		for i in 30:
			var h := rng.randf_range(0.5, 1.5)
			list.append({"model": "plattformer/brick", "x": rng.randf_range(-half, half), "z": rng.randf_range(-half, half),
				"h": h, "y": h * 0.5, "ry": rng.randf_range(0, 360)})
		for i in 5:
			var side := 1.0 if i % 2 == 0 else -1.0
			list.append({"model": "shooter/cloud", "x": rng.randf_range(-45, 45), "y": rng.randf_range(20, 28),
				"z": side * rng.randf_range(35, 60), "h": 6.0, "ry": rng.randf_range(0, 360)})
	elif theme == "nacht":
		# Level 3: Nacht - leuchtende Kristalle, keine Wolken
		for i in 20:
			var h := rng.randf_range(0.8, 2.0)
			list.append({"model": "plattformer/brick", "x": rng.randf_range(-half, half), "z": rng.randf_range(-half, half),
				"h": h, "y": h * 0.5, "ry": rng.randf_range(0, 360)})
	
	Level.props(self, list)
	
	# Kristall-Kern in der Mitte
	_kern = Models.make("custom/kristall_kern", 2.5)
	_kern.position = Vector3(0, 1.25, 0)
	add_child(_kern)
	
	# 8 Kristall-Cluster (thematisch angepasst)
	for i in 8:
		var angle := rng.randf_range(0, 360)
		var dist := rng.randf_range(half * 0.3, half * 0.8)
		var x := sin(deg_to_rad(angle)) * dist
		var z := cos(deg_to_rad(angle)) * dist
		var h := rng.randf_range(0.8, 1.2)
		var cluster: Node3D
		if theme == "tag":
			cluster = Models.make("plattformer/brick", h)
			Models.tint(cluster, Color("#00ffff44"))
		elif theme == "nebel":
			cluster = Models.make("plattformer/brick", h)
			Models.tint(cluster, Color("#88aaff44"))
		else: # nacht
			cluster = Models.make("plattformer/brick", h)
			Models.tint(cluster, Color("#ff00ff44"))
			var mesh_inst := cluster.find_child("*", true, false)
			while mesh_inst:
				if mesh_inst is MeshInstance3D:
					var mat: StandardMaterial3D = mesh_inst.get_active_material(0) as StandardMaterial3D
					if mat:
						mat.emission_enabled = true
						mat.emission = Color("#ff00ff")
						mat.emission_energy_multiplier = 1.0
				mesh_inst = mesh_inst.find_child("*", true, false)
		cluster.position = Vector3(x, h * 0.5, z)
		cluster.rotation.y = rng.randf_range(0, 360)
		add_child(cluster)


func _show_start() -> void:
	input.capture(false)
	menu = Ui.screen(self, "Kristall-Kavernen")
	var best: int = Save.read("best", 0)
	if best > 0:
		var best_label := Ui.label(menu, "Bestwert: %d Abschüsse" % best, Vector2.ZERO, 56)
		best_label.add_theme_color_override("font_color", Color("#ffcc00"))
	var best_time: int = Save.read("best_time", -1)
	if best_time >= 0:
		var minutes := best_time / 60
		var seconds := best_time % 60
		var time_label := Ui.label(menu, "Bestzeit: %d:%02d" % [minutes, seconds], Vector2.ZERO, 40)
		time_label.add_theme_color_override("font_color", Color("#00ffff"))
	var start_btn := Ui.menu_button(menu, "Start", "green")
	start_btn.add_theme_font_size_override("font_size", 40)
	start_btn.custom_minimum_size = Vector2(300, 80)
	start_btn.pressed.connect(_start)
	World.build(self, "tag", {"exposure": 1.2, "ambient": 0.9, "sun_energy": 1.6, "fog_density": 0.002})
	_add_start_clouds()


func _show_end(title: String) -> void:
	input.capture(false)
	_hud_set_visible(false)
	menu = Ui.screen(self, title)
	var theme_name: String = config["levels"][sim.level_index]["theme"]
	var display_name: String = _theme_display_name(theme_name)
	if sim.status == "won":
		Ui.label(menu, "Gewonnen! %d Abschüsse, Welle %d, Level %d: %s" % [sim.score, sim.wave, sim.level_index + 1, display_name], Vector2.ZERO, 36)
	else:
		Ui.label(menu, "Verloren! %d Abschüsse, Welle %d, Level %d: %s" % [sim.score, sim.wave, sim.level_index + 1, display_name], Vector2.ZERO, 36)
	var restart_btn := Ui.menu_button(menu, "Neu starten", "green")
	restart_btn.add_theme_font_size_override("font_size", 40)
	restart_btn.custom_minimum_size = Vector2(300, 80)
	restart_btn.pressed.connect(_start)
	World.build(self, "tag", {"exposure": 1.1, "ambient": 0.8, "sun_energy": 1.4, "fog_density": 0.003})


func _theme_display_name(theme: String) -> String:
	match theme:
		"tag": return "Tag"
		"nebel": return "Nebel"
		"nacht": return "Nacht"
		_: return theme.capitalize()

func _add_start_clouds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 12:
		var side := 1.0 if i % 2 == 0 else -1.0
		var cloud := Models.make("shooter/cloud", rng.randf_range(6.0, 10.0))
		cloud.position = Vector3(rng.randf_range(-50, 50), rng.randf_range(28, 40), side * rng.randf_range(40, 70))
		cloud.rotation.y = rng.randf_range(0, 360)
		add_child(cloud)

func _start() -> void:
	_close_menu()
	sim = Sim.new(config)
	for node: Node3D in enemy_nodes.values():
		node.queue_free()
	enemy_nodes.clear()
	look_yaw = 0.0
	look_pitch = 0.0
	_fire_hold_time = 0.0
	_fire_pressed_prev = false
	_remove_boss_hud()
	_hud_set_visible(true)
	var level_cfg: Dictionary = config["levels"][sim.level_index]
	World.build(self, level_cfg["theme"])
	hud.toast("Los!")


func _pause() -> void:
	if menu != null or perk_menu != null:
		return
	input.capture(false)
	_hud_set_visible(false)
	menu = Ui.screen(self, "Pause")
	var continue_btn := Ui.menu_button(menu, "Weiter", "green")
	continue_btn.add_theme_font_size_override("font_size", 36)
	continue_btn.custom_minimum_size = Vector2(280, 70)
	continue_btn.pressed.connect(_close_menu)
	var restart_btn := Ui.menu_button(menu, "Neu starten", "yellow")
	restart_btn.add_theme_font_size_override("font_size", 36)
	restart_btn.custom_minimum_size = Vector2(280, 70)
	restart_btn.pressed.connect(_start)


func _hud_set_visible(visible: bool) -> void:
	hud.set_visible(visible)
	minimap.set_visible(visible)


func _close_menu() -> void:
	if menu != null:
		menu.get_meta("screen").queue_free()
		menu = null
	input.capture(true)
	_hud_set_visible(true)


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
			perk_menu = _show_perk_menu(sim.perk_choices)
		if sim.status != "playing":
			Sfx.play(self, "confirm" if sim.status == "won" else "lose")
			if sim.score > int(Save.read("best", 0)):
				Save.store("best", sim.score)
			if sim.status == "won":
				var current_time: int = int(sim.time)
				var best_time: int = Save.read("best_time", -1)
				if best_time < 0 or current_time < best_time:
					Save.store("best_time", current_time)
			_show_end("Gewonnen!" if sim.status == "won" else "Verloren")
	input.end_frame()
	
	# Kristall-Kern animieren (Rotation + Pulsieren)
	if _kern:
		_kern.rotation.y += dt * 0.5
		_kern.scale = Vector3.ONE * (1.0 + sin(_clock * 2.0) * 0.05)
	
	rig.pitch = look_pitch
	rig.update(sim.player_pos, sim.yaw, dt)
	Models.play(rig.hero(), "walk" if _moving else "idle")
	_sync_enemies()
	_update_hud()


func _perk_chosen(perk: Dictionary) -> void:
	sim.choose_perk(sim.perk_choices.find(perk))
	perk_menu = null
	input.capture(true)
	Fx3d.ring(self, Vector3(sim.player_pos.x, 0.5, sim.player_pos.y), Color("#ffcc00"), 2.0)
	rig.kick()
	hud.toast("%s: %s" % [perk["name"], perk["text"]], 2.5)
	Sfx.play(self, "powerup", 0.0)


func _show_perk_menu(choices: Array) -> VBoxContainer:
	var screen := Ui.screen(self, "Wähle eine Verbesserung")
	var perk_icons: Dictionary = {
		"dmg": "⚔",
		"rate": "⏱",
		"speed": "👟",
		"hp": "❤",
		"pierce": "🔱",
		"regen": "💧"
	}
	var perk_colors: Dictionary = {
		"dmg": Color("#ff4444"),
		"rate": Color("#ffcc00"),
		"speed": Color("#44ff44"),
		"hp": Color("#4488ff"),
		"pierce": Color("#ff44ff"),
		"regen": Color("#00ffff")
	}
	for i in range(choices.size()):
		var perk: Dictionary = choices[i]
		var pid: String = perk["id"]
		var icon: String = perk_icons.get(pid, "★")
		var color: Color = perk_colors.get(pid, Color("#ffffff"))
		var btn := Ui.menu_button(screen, "%s  %s: %s  [%d]" % [icon, perk["name"], perk["text"], i + 1], "blue")
		btn.add_theme_font_size_override("font_size", 32)
		btn.add_theme_color_override("font_color", color)
		btn.custom_minimum_size = Vector2(500, 80)
		btn.pressed.connect(func(): 
			screen.get_meta("screen").queue_free()
			_perk_chosen(perk))
	return screen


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
	
	var move_input: Vector2 = input.move
	if move_input.length() < 0.15:
		move_input = Vector2.ZERO
	
	sim.move = move_input
	sim.yaw = look_yaw
	sim.sprint = input.sprint
	
	var fire_now: bool = input.fire
	if fire_now:
		if not _fire_pressed_prev:
			# Tap: sofort feuern
			sim.fire = true
			_fire_hold_time = 0.0
			# Touch feedback: kurzer visueller Ring am Crosshair
			if not autoplay:
				Fx3d.ring(self, Vector3(sim.player_pos.x, 1.0, sim.player_pos.y), Color("#00ffff88"), 1.5)
		else:
			_fire_hold_time += 0.016
			if _fire_hold_time >= 0.3:
				# Hold >0.3s: Autofeuer
				sim.fire = true
			else:
				sim.fire = false
	else:
		_fire_hold_time = 0.0
		sim.fire = false
	_fire_pressed_prev = fire_now
	
	_moving = move_input.length() > 0.1


func _play_events() -> void:
	for e: Dictionary in sim.events:
		match e["t"]:
			"shot":
				var fwd := Vector3(sim.forward().x, 0, sim.forward().y)
				var from := Vector3(sim.player_pos.x, 1.3, sim.player_pos.y) + fwd * 0.9
				var target: Vector2 = e["to"]
				Fx3d.tracer(self, from, Vector3(target.x, 1.1, target.y), Color("#00ffff"))
				rig.kick()
				Sfx.play(self, "blaster", -8.0)
			"hit":
				var pos: Vector2 = e["pos"]
				Fx3d.burst(self, Vector3(pos.x, 1.2, pos.y), Color("#ffd86b"), 12)
				Fx3d.float_text(self, Vector3(pos.x, 2.2, pos.y), str(e["dmg"]), Color("#ffff00"))
				hud.hit_marker()
				Sfx.play(self, "enemy_hurt", -6.0)
				if enemy_nodes.has(e["id"]):
					Actors.flash(enemy_nodes[e["id"]])
			"kill":
				var pos: Vector2 = e["pos"]
				Fx3d.explosion(self, Vector3(pos.x, 1.0, pos.y), Color("#00ffff"))
				Fx3d.ring(self, Vector3(pos.x, 1.0, pos.y), Color("#ffcc00"), 2.0)
				rig.shake(0.1)
				Sfx.play(self, "enemy_destroy")
				if enemy_nodes.has(e["id"]):
					enemy_nodes[e["id"]].queue_free()
					enemy_nodes.erase(e["id"])
			"hurt":
				hud.hurt()
				rig.shake(0.08)
				Sfx.play(self, "drop", -4.0)
			"wave":
				Sfx.play(self, "powerup", -2.0)
				hud.toast("Welle %d!" % e["n"])
			"boss_shot":
				var from_pos: Vector3 = Vector3(e["from"].x, 2.5, e["from"].y)
				var to_pos: Vector3 = Vector3(e["to"].x, 1.5, e["to"].y)
				Fx3d.tracer(self, from_pos, to_pos, Color("#ff00ff"))
				Sfx.play(self, "blaster_repeater", -4.0)
			"boss_phase":
				var boss_id: int = -1
				for id in enemy_nodes:
					var node: Node3D = enemy_nodes[id]
					var type_idx: int = 0
					for i in range(config["enemy_types"].size()):
						if config["enemy_types"][i]["name"] == "Boss: Kristall-Wächter":
							type_idx = i
							break
					if node.get_meta("enemy_type", -1) == type_idx:
						boss_id = id
						break
				if boss_id != -1:
					var boss_node: Node3D = enemy_nodes[boss_id]
					Fx3d.explosion(self, boss_node.position, Color("#ff00ff"))
					Fx3d.ring(self, boss_node.position, Color("#ff00ff"), 5.0)
					rig.shake(0.3)
					hud.toast("Phase 2: Wut!")
				Sfx.play(self, "powerup", 0.0)
			"boss_defeated":
				hud.toast("Boss besiegt!")
				Sfx.play(self, "confirm")
			"level_up":
				_rebuild_level(e["level"])
				hud.toast("Level %d: %s!" % [e["level"] + 1, _theme_display_name(config["levels"][e["level"]]["theme"])])
				Sfx.play(self, "powerup", -2.0)
			"boss_spawn":
				hud.toast("Boss: Kristall-Wächter!")
				Sfx.play(self, "powerup")
				_add_boss_hud()
	sim.events.clear()


func _add_boss_hud() -> void:
	hud.set_bar("boss", 1.0)


func _remove_boss_hud() -> void:
	hud.set_bar("boss", 0.0)


func _rebuild_level(new_level_index: int) -> void:
	# Visueller Übergang: Ring, Shake, kurze Pause
	Fx3d.ring(self, Vector3(sim.player_pos.x, 0.5, sim.player_pos.y), Color("#00ffff"), 3.0)
	rig.shake(0.2)
	await get_tree().create_timer(0.3).timeout
	
	var level_cfg: Dictionary = config["levels"][new_level_index].duplicate(true)
	level_cfg["wall_height"] = config["wall_height"]
	level_cfg["wall_model"] = config["wall_model"]
	
	# Themen-spezifische World-Einstellungen
	var theme: String = level_cfg["theme"]
	if theme == "tag":
		World.build(self, theme)
	elif theme == "nebel":
		World.build(self, theme, {"fog_density": 0.03, "fog": Color("#88aaff"), "sun_energy": 0.8})
	elif theme == "nacht":
		World.build(self, theme, {"ambient": 0.25, "sun_energy": 0.3})
	else:
		World.build(self, theme)
	
	Level.build(self, level_cfg)
	
	for node in get_children():
		if node is Node3D and node != rig and node != rig.hero() and node != rig.viewmodel():
			var is_prop := false
			for child in node.get_children():
				if child is MeshInstance3D:
					is_prop = true
					break
			if is_prop:
				node.queue_free()
	
	_scatter_props()
	
	for node: Node3D in enemy_nodes.values():
		node.queue_free()
	enemy_nodes.clear()
	
	if minimap:
		minimap.queue_free()
	minimap = Minimap.new(float(level_cfg["arena_half"]))
	hud.add_child(minimap)
	
	_remove_boss_hud()


func _make_enemy(e: Dictionary) -> Node3D:
	var type: Dictionary = config["enemy_types"][e["type"]]
	var node: Node3D
	if type.has("model"):
		var model_path: String = String(type["model"])
		var height: float = float(type["height"])
		if model_path == "plattformer/character" and type["name"] == "Kristall-Golem":
			node = Models.make(model_path, height)
			Models.tint(node, Color("#00ffff33"))
			var mesh_inst := node.find_child("*", true, false)
			while mesh_inst:
				if mesh_inst is MeshInstance3D:
					var mat: StandardMaterial3D = mesh_inst.get_active_material(0) as StandardMaterial3D
					if mat:
						mat.emission_enabled = true
						mat.emission = Color("#00ffff")
						mat.emission_energy_multiplier = 2.0
				mesh_inst = mesh_inst.find_child("*", true, false)
		elif model_path.begins_with("custom/"):
			node = Models.make(model_path, height)
		else:
			node = Models.make(model_path, height)
	else:
		node = Actors.make_enemy(Color(String(type["color"])))
		node.scale = Vector3.ONE * float(type["height"]) / 1.95
	return node


func _sync_enemies() -> void:
	var alive := {}
	var boss_type_idx: int = -1
	for i in range(config["enemy_types"].size()):
		if config["enemy_types"][i]["name"] == "Boss: Kristall-Wächter":
			boss_type_idx = i
			break
	
	for e: Dictionary in sim.enemies:
		var id: int = e["id"]
		alive[id] = true
		if not enemy_nodes.has(id):
			var made := _make_enemy(e)
			add_child(made)
			enemy_nodes[id] = made
			made.set_meta("enemy_type", e["type"])
		var node: Node3D = enemy_nodes[id]
		var type: Dictionary = config["enemy_types"][e["type"]]
		var pos: Vector2 = e["pos"]
		var lift := float(type.get("fly", 0.0)) + sin(_clock * 3.0 + id) * 0.15
		node.position = Vector3(pos.x, lift + absf(sin(_clock * 8.0 + id)) * 0.06 * (0.0 if type.has("fly") else 1.0), pos.y)
		var to_player: Vector2 = sim.player_pos - pos
		node.rotation.y = atan2(-to_player.x, -to_player.y)
		
		if e["type"] == boss_type_idx:
			var phase: int = int(e.get("phase", 0))
			var phase_t: float = float(e.get("phase_t", 0.0))
			if phase == 0:
				Models.tint(node, Color("#ffffff"))
			else:
				Models.tint(node, Color("#ff00ff"))
			var mesh_inst := node.find_child("*", true, false)
			while mesh_inst:
				if mesh_inst is MeshInstance3D:
					var mat: StandardMaterial3D = mesh_inst.get_active_material(0) as StandardMaterial3D
					if mat:
						if phase == 0:
							mat.emission_enabled = false
						else:
							mat.emission_enabled = true
							mat.emission = Color("#ff00ff")
							mat.emission_energy_multiplier = 2.0
				mesh_inst = mesh_inst.find_child("*", true, false)
	
	for id in enemy_nodes.keys():
		if not alive.has(id):
			enemy_nodes[id].queue_free()
			enemy_nodes.erase(id)


func _update_hud() -> void:
	hud.set_bar("hp", sim.hp / float(sim.stats["hp_max"]))
	hud.set_text("kills", "Abschüsse %d / %d" % [sim.score, int(config["kills_to_win"])])
	hud.set_text("wave", "Welle %d" % sim.wave)
	var dots: Array = []
	var boss_pos: Vector2 = Vector2.ZERO
	var boss_type_idx: int = -1
	for i in range(config["enemy_types"].size()):
		if config["enemy_types"][i]["name"] == "Boss: Kristall-Wächter":
			boss_type_idx = i
			break
	for e: Dictionary in sim.enemies:
		if e["type"] == boss_type_idx:
			boss_pos = e["pos"]
			dots.append({"pos": e["pos"], "color": Color("#ff00ff")})
		else:
			dots.append({"pos": e["pos"], "color": Color("#ff5a4d")})
	var level_cfg: Dictionary = config["levels"][sim.level_index]
	minimap.set_data(sim.player_pos, sim.yaw, level_cfg["walls"], dots, boss_pos, sim.yaw)
