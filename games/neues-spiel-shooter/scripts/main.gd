extends Node3D
## Darstellung: Sternenstaub-Jäger. Harvester schützen, 3 Level, Bosses, Touch-Steuerung.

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
var menu: Control
var perk_menu: Control
var rig
var hud
var input
var minimap
var enemy_nodes := {}
var projectile_nodes := {}
var look_yaw := 0.0
var look_pitch := 0.0
var autoplay := false
var _clock := 0.0
var _moving := false
var _harvester_node: Node3D
var _harvester_core: Node3D
var _harvester_beam: Node3D
var _dash_button: TextureButton
var _dash_cd_progress: float = 0.0
var _hint_timer: float = 0.0
var _hint_labels := ["Schütze den Harvester!", "Tippe links: Bewegen", "Tippe rechts unten: Dash (unverwundbar)"]
var _harvester_low_warn: float = 0.0
var _boss_bar_id := ""
var _level_transitioning := false
var _transition_timer: float = 0.0
var _hardcore_border: Control
var _hardcore_mode := false
var _damage_indicators: Array = []
var _vignette: ColorRect

func _ready() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	_build_world(0)
	Level.build(self, config["levels"][0])
	_scatter_props(config["levels"][0])
	rig = Rig.new()
	add_child(rig)
	rig.set_hero(Models.make("plattformer/character", 1.7))
	rig.set_viewmodel(Models.make("shooter/blaster", 0.32))
	rig.third_person = true
	
	_create_harvester()
	
	hud = Hud.new()
	add_child(hud)
	hud.add_bar("hp", Rect2(24, 24, 320, 26), Color("#58c46a"))
	hud.add_bar("shield", Rect2(24, 54, 320, 18), Color("#4dd0e1"))
	hud.add_bar("harvester", Rect2(340, 24, 600, 32), Color("#ffd600"))
	hud.add_text("kills", Vector2(840, 24), 28)
	hud.add_text("wave", Vector2(840, 60), 24)
	hud.add_text("level", Vector2(840, 90), 20)
	hud.add_text("combo", Vector2(1080, 24), 24)
	hud.set_text("combo", "")
	hud.add_pause(_pause)
	hud.crosshair(true)
	
	_create_hardcore_border()
	_create_vignette()
	
	minimap = Minimap.new(float(config["levels"][0]["arena_half"]))
	hud.add_child(minimap)
	minimap.set_position(Vector2(1080, 540))
	minimap.set_size(Vector2(180, 180))
	
	var touch_buttons := ["fire", "jump", "cam"]
	input = Input3D.new(hud, touch_buttons, [KEY_SPACE], [])
	
	_create_dash_button()
	
	sim = Sim.new(config)
	_show_start()

func _create_harvester() -> void:
	_harvester_node = Node3D.new()
	add_child(_harvester_node)
	
	var core_model := Models.make("custom/harvester", 6.0)
	_harvester_core = core_model
	_harvester_node.add_child(_harvester_core)
	
	var beam = MeshInstance3D.new()
	var cyl = CylinderMesh.new()
	cyl.top_radius = 0.08
	cyl.bottom_radius = 0.08
	cyl.height = 50.0
	beam.mesh = cyl
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#ffd600")
	mat.emission_enabled = true
	mat.emission = Color("#ffd600")
	mat.emission_energy_multiplier = 0.8
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.4
	beam.material_override = mat
	_harvester_beam = beam
	_harvester_node.add_child(_harvester_beam)
	
	_harvester_node.position = Vector3(0, 1.0, 0)

func _scatter_props(level_cfg: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var half: float = float(level_cfg["arena_half"])
	var world_tag: String = level_cfg["world"]
	
	if world_tag == "tag":
		for i in 50:
			var node := Models.make("shooter/grass", 0.4)
			node.position = Vector3(rng.randf_range(-half, half), 0.0, rng.randf_range(-half, half))
			node.rotation_degrees.y = rng.randf_range(0, 360)
			add_child(node)
		for i in 12:
			var side := 1.0 if i % 2 == 0 else -1.0
			var node := Models.make("shooter/cloud", 10.0)
			node.position = Vector3(rng.randf_range(-50, 50), rng.randf_range(30, 40), side * rng.randf_range(40, 70))
			node.rotation_degrees.y = rng.randf_range(0, 360)
			add_child(node)
	elif world_tag == "abend":
		for i in 30:
			var node := Models.make("shooter/grass", 0.4)
			node.position = Vector3(rng.randf_range(-half, half), 0.0, rng.randf_range(-half, half))
			node.rotation_degrees.y = rng.randf_range(0, 360)
			add_child(node)
		for i in 15:
			var node := Models.make("stadt/grass-trees", rng.randf_range(2.0, 3.5))
			node.position = Vector3(rng.randf_range(-half + 2, half - 2), 0.0, rng.randf_range(-half + 2, half - 2))
			node.rotation_degrees.y = rng.randf_range(0, 360)
			add_child(node)
		for i in 10:
			var node := Models.make("shooter/cloud", 8.0)
			node.position = Vector3(rng.randf_range(-50, 50), rng.randf_range(25, 35), rng.randf_range(-60, 60))
			node.rotation_degrees.y = rng.randf_range(0, 360)
			add_child(node)
		for i in 20:
			var node := Models.make("shooter/wall-low", rng.randf_range(1.5, 3.0))
			node.position = Vector3(rng.randf_range(-half + 3, half - 3), 0.0, rng.randf_range(-half + 3, half - 3))
			node.rotation_degrees.y = rng.randf_range(0, 360)
			Models.tint(node, Color("#cc88ff"))
			add_child(node)
		for i in 15:
			var node := Models.make("plattformer/brick", rng.randf_range(0.8, 1.5))
			node.position = Vector3(rng.randf_range(-half + 2, half - 2), 0.0, rng.randf_range(-half + 2, half - 2))
			node.rotation_degrees.y = rng.randf_range(0, 360)
			Models.tint(node, Color("#ffaa66"))
			add_child(node)
	elif world_tag == "nebel":
		for i in 20:
			var node := Models.make("shooter/grass", 0.3)
			node.position = Vector3(rng.randf_range(-half, half), 0.0, rng.randf_range(-half, half))
			node.rotation_degrees.y = rng.randf_range(0, 360)
			add_child(node)
		for i in 20:
			var node := Models.make("plattformer/cloud", rng.randf_range(1.0, 2.0))
			node.position = Vector3(rng.randf_range(-half, half), rng.randf_range(0.5, 3.0), rng.randf_range(-half, half))
			node.rotation_degrees.y = rng.randf_range(0, 360)
			add_child(node)
		for i in 30:
			var node := Models.make("plattformer/cloud", rng.randf_range(0.3, 0.6))
			node.position = Vector3(rng.randf_range(-half, half), rng.randf_range(0.1, 0.8), rng.randf_range(-half, half))
			node.rotation_degrees.y = rng.randf_range(0, 360)
			Models.tint(node, Color("#4b0082"))
			add_child(node)
		for i in 15:
			var node := Models.make("shooter/wall-low", rng.randf_range(1.0, 2.0))
			node.position = Vector3(rng.randf_range(-half + 3, half - 3), 0.0, rng.randf_range(-half + 3, half - 3))
			node.rotation_degrees.y = rng.randf_range(0, 360)
			Models.tint(node, Color("#9b6bff"))
			add_child(node)

func _create_dash_button() -> void:
	_dash_button = TextureButton.new()
	_dash_button.custom_minimum_size = Vector2(120, 120)
	_dash_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	var img := Image.create(120, 120, false, Image.FORMAT_RGB8)
	img.fill(Color(0, 0, 0))
	for x in range(120):
		for y in range(120):
			var center := Vector2(60, 60)
			var dist := Vector2(x, y).distance_to(center)
			if dist < 55:
				img.set_pixel(x, y, Color("#4dd0e1") if dist > 45 else Color("#80deea"))
	_dash_button.texture_normal = ImageTexture.create_from_image(img)
	_dash_button.anchor_right = 1.0
	_dash_button.anchor_bottom = 1.0
	_dash_button.offset_right = -20
	_dash_button.offset_bottom = -20
	_dash_button.add_theme_constant_override("focus_mode", Control.FOCUS_NONE)
	hud.add_child(_dash_button)
	_dash_button.pressed.connect(_on_dash_pressed)

func _create_hardcore_border() -> void:
	_hardcore_border = ColorRect.new()
	_hardcore_border.color = Color(1, 0.2, 0.2, 0.0)
	_hardcore_border.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hardcore_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hardcore_border.z_index = -1
	hud.add_child(_hardcore_border)

func _create_vignette() -> void:
	_vignette = ColorRect.new()
	_vignette.color = Color(1, 0.1, 0.1, 0.0)
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette.z_index = 100
	var shader = Shader.new()
	shader.code = """
	shader_type canvas_item;
	uniform float progress : hint_range(0.0, 1.0);
	uniform float time;
	void fragment() {
		vec2 uv = UV - vec2(0.5);
		float dist = length(uv) * 1.4;
		float vig = smoothstep(0.5, 1.0, dist);
		vig *= 0.3 * progress * (0.7 + 0.3 * sin(time * 8.0));
		COLOR = vec4(1.0, 0.1, 0.1, vig);
	}
	"""
	_vignette.material = ShaderMaterial.new()
	_vignette.material.shader = shader
	hud.add_child(_vignette)

func _set_hardcore_border(enabled: bool) -> void:
	_hardcore_mode = enabled
	if _hardcore_border:
		var target_alpha: float = 0.3 if enabled else 0.0
		_hardcore_border.color = Color(1, 0.2, 0.2, target_alpha)

func _update_harvester_hardcore_tint() -> void:
	if _hardcore_mode and sim.harvester_hp / sim.harvester_max_hp >= 0.2:
		Models.tint(_harvester_core, Color("#ff3333"))

func _on_dash_pressed() -> void:
	if not sim.perk_choices.is_empty():
		return
	sim.dash = true

func _show_start() -> void:
	input.capture(false)
	_hide_game_ui()
	var lines: Array = [
		"Sternenstaub-Jäger",
		"Schütze den Harvester in der Mitte",
		"Links tippen: Bewegen  |  Rechts: Auto Feuer  |  Unten rechts: Dash",
		"Nach jeder Welle: Upgrade wählen"
	]
	menu = Ui.info_screen(self, "Sternenstaub-Jäger", lines, "Start", _start)
	var best_normal: int = Save.read("best_normal", 0)
	var best_hardcore: int = Save.read("best_hardcore", 0)
	var hardcore_unlocked: bool = Save.read("hardcore_unlocked", false)
	
	var score_panel := PanelContainer.new()
	score_panel.add_theme_constant_override("margin_top", 8)
	score_panel.add_theme_constant_override("margin_bottom", 8)
	score_panel.add_theme_constant_override("margin_left", 16)
	score_panel.add_theme_constant_override("margin_right", 16)
	var panel_bg := StyleBoxFlat.new()
	panel_bg.bg_color = Color(0, 0, 0, 0.6)
	panel_bg.corner_radius_top_left = 8
	panel_bg.corner_radius_top_right = 8
	panel_bg.corner_radius_bottom_left = 8
	panel_bg.corner_radius_bottom_right = 8
	score_panel.add_theme_stylebox_override("panel", panel_bg)
	menu.add_child(score_panel)
	
	var score_vbox := VBoxContainer.new()
	score_vbox.add_theme_constant_override("separation", 4)
	score_panel.add_child(score_vbox)
	
	var normal_label := Label.new()
	normal_label.text = "Bestwert Normal: %d" % best_normal
	normal_label.add_theme_font_size_override("font_size", 24)
	normal_label.add_theme_color_override("font_color", Color("#ffd600"))
	normal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_vbox.add_child(normal_label)
	
	if hardcore_unlocked:
		var hardcore_label := Label.new()
		hardcore_label.text = "Bestwert Hardcore: %d" % best_hardcore
		hardcore_label.add_theme_font_size_override("font_size", 24)
		hardcore_label.add_theme_color_override("font_color", Color("#ff6bcc"))
		hardcore_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		score_vbox.add_child(hardcore_label)
		Ui.menu_button(menu, "Hardcore", "yellow").pressed.connect(func(): _start_hardcore())
	
	var badge := Label.new()
	badge.text = "HARDCORE"
	badge.add_theme_font_size_override("font_size", 20)
	badge.add_theme_color_override("font_color", Color("#ff3333"))
	badge.add_theme_color_override("font_outline_color", Color.BLACK)
	badge.add_theme_constant_override("outline_size", 3)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.custom_minimum_size = Vector2(120, 36)
	badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	badge.offset_right = -40
	badge.offset_top = 20
	var badge_bg := StyleBoxFlat.new()
	badge_bg.bg_color = Color(1, 0.1, 0.1, 0.8)
	badge_bg.corner_radius_top_left = 6
	badge_bg.corner_radius_top_right = 6
	badge_bg.corner_radius_bottom_left = 6
	badge_bg.corner_radius_bottom_right = 6
	badge.add_theme_stylebox_override("normal", badge_bg)
	menu.add_child(badge)
	badge.visible = config.get("hardcore", false)

func _start_hardcore() -> void:
	config["hardcore"] = true
	_start()

func _start() -> void:
	_close_menu()
	config["hardcore"] = config.get("hardcore", false)
	_set_hardcore_border(config["hardcore"])
	sim = Sim.new(config)
	for node in enemy_nodes.values():
		node.queue_free()
	enemy_nodes.clear()
	for node in projectile_nodes.values():
		node.queue_free()
	projectile_nodes.clear()
	look_yaw = 0.0
	look_pitch = 0.0
	_hint_timer = 0.0
	_harvester_low_warn = 0.0
	_level_transitioning = false
	_rebuild_level(0)
	hud.toast("Los!")
	_update_harvester_hardcore_tint()

func _rebuild_level(level_idx: int) -> void:
	var level_cfg: Dictionary = config["levels"][level_idx]
	_build_world(level_idx)
	Level.build(self, level_cfg)
	_scatter_props(level_cfg)
	minimap.half = float(level_cfg["arena_half"])

func _build_world(level_idx: int) -> void:
	var level_cfg: Dictionary = config["levels"][level_idx]
	var world_tag: String = level_cfg["world"]
	match world_tag:
		"tag":
			World.build(self, "tag", {"sun_energy": 1.3, "ambient": 0.4, "fog_density": 0.0})
		"abend":
			World.build(self, "abend", {"sun_energy": 0.9, "ambient": 0.3, "fog_density": 0.05, "sun_color": "#ffaa66"})
		"nebel":
			World.build(self, "nebel", {"sun_energy": 0.4, "ambient": 0.15, "fog_density": 0.15, "fog_color": "#222244"})
		_:
			World.build(self, world_tag)

func _show_end(title: String) -> void:
	input.capture(false)
	_hide_game_ui()
	menu = Ui.screen(self, title)
	var stats_lines: Array = [
		"Zeit: %02d:%02d" % [int(sim.time) / 60, int(sim.time) % 60],
		"Abschüsse: %d" % sim.score,
		"Harvester HP: %d%%" % int(sim.harvester_hp / sim.harvester_max_hp * 100),
		"Level: %d / 3" % [sim.level + 1]
	]
	for line in stats_lines:
		Ui.label(menu, line, Vector2.ZERO, 24)
	Ui.menu_button(menu, "Neu starten", "green").pressed.connect(_start)
	Ui.menu_button(menu, "Hauptmenü", "blue").pressed.connect(_show_start)
	if sim.status == "won" and not config.get("hardcore", false):
		Save.store("hardcore_unlocked", true)
	if sim.status == "lost":
		World.build(self, "tag", {"sun_energy": 1.0, "ambient": 0.5})
	if config.get("hardcore", false):
		var badge := Label.new()
		badge.text = "HARDCORE"
		badge.add_theme_font_size_override("font_size", 20)
		badge.add_theme_color_override("font_color", Color("#ff3333"))
		badge.add_theme_color_override("font_outline_color", Color.BLACK)
		badge.add_theme_constant_override("outline_size", 3)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.custom_minimum_size = Vector2(120, 36)
		badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		badge.offset_right = -40
		badge.offset_top = 20
		var badge_bg := StyleBoxFlat.new()
		badge_bg.bg_color = Color(1, 0.1, 0.1, 0.8)
		badge_bg.corner_radius_top_left = 6
		badge_bg.corner_radius_top_right = 6
		badge_bg.corner_radius_bottom_left = 6
		badge_bg.corner_radius_bottom_right = 6
		badge.add_theme_stylebox_override("normal", badge_bg)
		menu.add_child(badge)

func _pause() -> void:
	if menu != null or perk_menu != null:
		return
	input.capture(false)
	_hide_game_ui()
	menu = Ui.screen(self, "Pause")
	Ui.menu_button(menu, "Weiter", "green").pressed.connect(_close_menu)
	Ui.menu_button(menu, "Neu starten", "yellow").pressed.connect(_start)
	var sound_text := "Ton: Ein" if not Sfx.muted else "Ton: Aus"
	var sound_btn := Ui.menu_button(menu, sound_text, "grey")
	sound_btn.pressed.connect(func():
		Sfx.muted = not Sfx.muted
		sound_btn.text = "Ton: Ein" if not Sfx.muted else "Ton: Aus")

func _close_menu() -> void:
	if menu != null:
		menu.get_meta("screen").queue_free()
		menu = null
	_show_game_ui()
	input.capture(true)

func _hide_game_ui() -> void:
	if hud:
		hud.visible = false
	if _dash_button:
		_dash_button.visible = false

func _show_game_ui() -> void:
	if hud:
		hud.visible = true
	if _dash_button:
		_dash_button.visible = true

func _unhandled_input(event: InputEvent) -> void:
	if menu == null and perk_menu == null:
		input.event(event)

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	var running := menu == null and perk_menu == null and not _level_transitioning and sim != null
	if running:
		_clock += dt
		_hint_timer += dt
		_gather_input()
		sim.step(dt)
		_play_events()
		_handle_level_transition(dt)
		
		if not sim.perk_choices.is_empty() and not autoplay:
			input.capture(false)
			_hide_game_ui()
			perk_menu = _show_perk_menu(sim.perk_choices)
		
		if sim.status != "playing":
			Sfx.play(self, "confirm" if sim.status == "won" else "lose")
			if sim.score > int(Save.read("best_normal", 0)) and not config.get("hardcore", false):
				Save.store("best_normal", sim.score)
			elif config.get("hardcore", false) and sim.score > int(Save.read("best_hardcore", 0)):
				Save.store("best_hardcore", sim.score)
			_show_end("Gewonnen!" if sim.status == "won" else "Verloren")
	
	if _level_transitioning:
		_transition_timer -= dt
		if _transition_timer <= 0.0:
			_level_transitioning = false
			_rebuild_level(sim.level)
 
	if input:
		input.end_frame()
	rig.pitch = look_pitch
	rig.update(sim.player_pos, sim.yaw, dt)
	Models.play(rig.hero(), "walk" if _moving else "idle")
	_sync_harvester(dt)
	_sync_enemies()
	_sync_projectiles()
	_update_damage_indicators(dt)
	_update_vignette(dt)
	_update_hud()

func _handle_level_transition(dt: float) -> void:
	if sim.level_transition_timer > 0.0 and not _level_transitioning:
		_level_transitioning = true
		_transition_timer = 2.0
		for node in enemy_nodes.values():
			node.queue_free()
		enemy_nodes.clear()
		for node in projectile_nodes.values():
			node.queue_free()
		projectile_nodes.clear()
		hud.toast("Level %d: %s" % [sim.level + 2, config["levels"][sim.level + 1]["name"]])

func _gather_input() -> void:
	if autoplay:
		look_yaw = sim.yaw
		return
	if input == null:
		return
	input.poll()
	var look: Vector2 = input.take_look()
	look_yaw -= look.x
	look_pitch = clampf(look_pitch - look.y, -1.2, 1.2)
	if input.cam_pressed:
		rig.toggle()
	if input.pause_pressed:
		_pause()
	
	if input.move.length() > 0.1:
		var target_angle := atan2(-input.move.x, -input.move.y)
		sim.yaw = target_angle
	
	sim.move = input.move
	sim.sprint = input.sprint
	sim.fire = input.fire
	_moving = input.move.length() > 0.1

func _show_perk_menu(choices: Array) -> Control:
	var screen := Ui.screen(self, "Wähle eine Verbesserung")
	var container := VBoxContainer.new()
	container.add_theme_constant_override("separation", 16)
	screen.add_child(container)
	container.anchors_preset = Control.PRESET_CENTER
	container.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	
	var cards: Array[HBoxContainer] = []
	var perk_icons := {
		"plasma": "🔥",
		"rapid": "⚡",
		"afterburner": "🚀",
		"hull": "🛡️",
		"range": "🎯",
		"shield": "✨",
		"dash_charge": "⚡",
		"harvester_regen": "💛"
	}
	
	for perk: Dictionary in choices:
		var card := HBoxContainer.new()
		card.custom_minimum_size = Vector2(600, 64)
		card.add_theme_constant_override("separation", 12)
		
		var icon_label := Label.new()
		icon_label.text = perk_icons.get(perk["id"], "⬆")
		icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		icon_label.custom_minimum_size = Vector2(64, 64)
		icon_label.add_theme_font_size_override("font_size", 32)
		card.add_child(icon_label)
		
		var info_vbox := VBoxContainer.new()
		info_vbox.add_theme_constant_override("separation", 2)
		
		var name_label := Label.new()
		name_label.text = perk["name"]
		name_label.add_theme_font_size_override("font_size", 22)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		info_vbox.add_child(name_label)
		
		var desc_label := Label.new()
		desc_label.text = perk["text"]
		desc_label.add_theme_font_size_override("font_size", 16)
		desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		desc_label.add_theme_color_override("font_color", Color("#cccccc"))
		info_vbox.add_child(desc_label)
		
		card.add_child(info_vbox)
		
		var btn := Button.new()
		btn.text = "Wählen"
		btn.custom_minimum_size = Vector2(120, 48)
		btn.add_theme_font_size_override("font_size", 18)
		btn.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		btn.pressed.connect(Callable(self, "_on_perk_picked").bind(perk))
		card.add_child(btn)
		
		card.mouse_entered.connect(Callable(self, "_on_card_hover").bind(card, true))
		card.mouse_exited.connect(Callable(self, "_on_card_hover").bind(card, false))
		
		var tooltip_timer := Timer.new()
		tooltip_timer.wait_time = 0.5
		tooltip_timer.one_shot = true
		card.add_child(tooltip_timer)
		
		var tooltip_data := {
			"panel": null,
			"text": perk["text"],
			"screen": screen
		}
		card.set_meta("tooltip_data", tooltip_data)
		
		tooltip_timer.timeout.connect(Callable(self, "_show_perk_tooltip").bind(tooltip_data))
		
		card.gui_input.connect(Callable(self, "_on_perk_card_gui_input").bind(tooltip_timer, tooltip_data))
		
		cards.append(card)
		container.add_child(card)
	
	for i in range(cards.size()):
		var card: HBoxContainer = cards[i]
		card.modulate = Color(1, 1, 1, 0)
		card.position = Vector2(0, 50)
		var tween: Tween = card.create_tween()
		tween.tween_interval(i * 0.1)
		tween.tween_property(card, "modulate:a", 1.0, 0.3)
		tween.tween_property(card, "position", Vector2(0, 0), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	return screen

func _on_perk_picked(perk: Dictionary) -> void:
	sim.choose_perk(sim.perk_choices.find(perk))
	perk_menu = null
	_show_game_ui()
	input.capture(true)
	hud.toast(String(perk["name"]))
	Sfx.play(self, "powerup")

func _on_card_hover(card: HBoxContainer, entered: bool) -> void:
	card.modulate = Color("#ffffcc") if entered else Color("#ffffff")

func _show_perk_tooltip(data: Dictionary) -> void:
	if data["panel"] == null:
		var panel := PanelContainer.new()
		panel.add_theme_constant_override("margin_top", 8)
		panel.add_theme_constant_override("margin_bottom", 8)
		panel.add_theme_constant_override("margin_left", 16)
		panel.add_theme_constant_override("margin_right", 16)
		var panel_bg := StyleBoxFlat.new()
		panel_bg.bg_color = Color(0, 0, 0, 0.85)
		panel_bg.corner_radius_top_left = 8
		panel_bg.corner_radius_top_right = 8
		panel_bg.corner_radius_bottom_left = 8
		panel_bg.corner_radius_bottom_right = 8
		panel.add_theme_stylebox_override("panel", panel_bg)
		var label := Label.new()
		label.text = data["text"]
		label.add_theme_font_size_override("font_size", 20)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(400, 80)
		label.add_theme_color_override("font_color", Color("#ffffcc"))
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 4)
		panel.add_child(label)
		panel.set_anchors_preset(Control.PRESET_CENTER)
		panel.position = Vector2(640, 300)
		data["screen"].add_child(panel)
		data["panel"] = panel
	data["panel"].visible = true

func _hide_perk_tooltip(data: Dictionary) -> void:
	if data["panel"]:
		data["panel"].visible = false

func _on_perk_card_gui_input(timer: Timer, data: Dictionary, event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			timer.start()
		else:
			timer.stop()
			_hide_perk_tooltip(data)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			timer.start()
		elif event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			timer.stop()
			_hide_perk_tooltip(data)

func _play_events() -> void:
	for e: Dictionary in sim.events:
		match e["t"]:
			"shot":
				var fwd := Vector3(sim.forward().x, 0, sim.forward().y)
				var from := Vector3(sim.player_pos.x, 1.3, sim.player_pos.y) + fwd * 0.9
				var target: Vector2 = e["to"]
				Fx3d.tracer(self, from, Vector3(target.x, 1.1, target.y), Color("#ffd600"))
				rig.kick()
				Sfx.play(self, "blaster", -8.0)
			"hit":
				var pos: Vector2 = e["pos"]
				Fx3d.burst(self, Vector3(pos.x, 1.2, pos.y), Color("#ffd86b"), 10)
				var text_color: Color = Color("#ffe14d")
				if e.get("crit", false):
					text_color = Color("#ffaa00")
				elif e.get("shielded", false):
					text_color = Color("#4dd0e1")
				Fx3d.float_text(self, Vector3(pos.x, 2.2, pos.y), str(e["dmg"]), text_color)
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
				var angle: float = e.get("angle", 0.0)
				_add_damage_indicator(angle)
			"shield_hit":
				Fx3d.ring(self, Vector3(e["pos"].x, 1.5, e["pos"].y), Color("#4dd0e1"), 2.0)
				Sfx.play(self, "powerup", -8.0)
			"dash":
				Fx3d.burst(self, Vector3(e["pos"].x, 0.5, e["pos"].y), Color("#4dd0e1"), 15)
				Sfx.play(self, "jump_a", -4.0)
			"wave":
				Fx3d.ring(self, Vector3(0, 0.5, 0), Color("#ffd600"), 10.0)
				rig.kick()
				hud.toast("Welle %d!" % e["n"], 3.0)
				Sfx.play(self, "powerup")
			"perk":
				Sfx.play(self, "powerup")
			"boss_spawn":
				rig.shake(0.2)
				rig.kick(0.4)
				hud.toast("BOSS: %s!" % e["name"], 5.0)
				Sfx.play(self, "enemy_attack", 0.0)
				_create_boss_bar(e["name"], e["max_hp"])
				if rig.has_method("look_at_target"):
					rig.look_at_target(Vector3(e["pos"].x, 2.0, e["pos"].y), 2.0)
				else:
					rig.kick(0.4)
			"boss_hit":
				Fx3d.burst(self, Vector3(e["pos"].x, 2.0, e["pos"].y), Color("#ff6a4d"), 8)
				Sfx.play(self, "enemy_hurt", -4.0)
				_update_boss_bar(e["pos"])
			"boss_dead":
				Engine.time_scale = 0.15
				var tween := create_tween()
				tween.tween_callback(Callable(self, "_reset_time_scale"))
				tween.tween_interval(0.5)
				var boss_color: Color = Color("#ff6a4d")
				if e.has("name"):
					var bc: String = sim._level_cfg["boss"]["color"]
					boss_color = Color(String(bc))
				Fx3d.ring(self, Vector3(e["pos"].x, 2.0, e["pos"].y), boss_color, 20.0)
				rig.shake(0.4)
				Fx3d.burst(self, Vector3(e["pos"].x, 2.0, e["pos"].y), boss_color, 30)
				Sfx.play(self, "enemy_destroy")
				Sfx.play(self, "break")
				Sfx.play(self, "powerup", -3.0)
				_remove_boss_bar()
			"boss_phase":
				rig.shake(0.25)
				if sim.boss_active:
					Fx3d.explosion(self, Vector3(sim.boss["pos"].x, 2.0, sim.boss["pos"].y), Color(String(sim._level_cfg["boss"]["color"])))
				Engine.time_scale = 0.3
				var tween := create_tween()
				tween.tween_callback(Callable(self, "_reset_time_scale"))
				tween.tween_interval(0.3)
				hud.toast("Phase %d!" % e["phase"])
			"boss_shot":
				for i in range(e["count"]):
					var angle: float = (i - (e["count"] - 1) * 0.5) * 0.3
					var dir: Vector2 = (Vector2(e["to"].x, e["to"].y) - e["from"]).normalized().rotated(angle) if e.has("to") else (sim.player_pos - e["from"]).normalized().rotated(angle)
					Fx3d.tracer(self, Vector3(e["from"].x, 2.5, e["from"].y), Vector3(e["from"].x + dir.x * 30, 2.0, e["from"].y + dir.y * 30), Color("#ff6b6b"))
			"boss_shard_aura":
				Sfx.play(self, "enemy_attack", -3.0)
			"boss_void_beam":
				Fx3d.ring(self, Vector3(e["from"].x, 2.0, e["from"].y), Color("#8b00ff"), e["width"])
				rig.shake(0.15)
			"level_start":
				hud.toast("Level %d: %s" % [e["level"], e["name"]])
			"level_complete":
				Fx3d.ring(self, Vector3(0, 0.5, 0), Color("#ffd600"), 15.0)
				rig.shake(0.15)
				hud.toast("Level %d gemeistert!" % e["level"], 4.0)
				Sfx.play(self, "confirm", 0.0)
				var timer := Timer.new()
				timer.wait_time = 0.3
				timer.one_shot = true
				add_child(timer)
				timer.timeout.connect(func(): Sfx.play(self, "powerup", -3.0))
				timer.start()
			"harvester_hurt":
				if e["hp"] > 0:
					Fx3d.burst(self, Vector3(0, 2.0, 0), Color("#ff6b6b"), 6)
			"enemy_shot":
				Fx3d.tracer(self, Vector3(e["from"].x, 1.0, e["from"].y), Vector3(e["to"].x, 1.0, e["to"].y), Color("#ff6bcc"))
			"teleport":
				Fx3d.burst(self, Vector3(e["pos"].x, 1.0, e["pos"].y), Color("#ff6bcc"), 12)
				Sfx.play(self, "enemy_attack", -6.0)
			"teleport_telegraph":
				Fx3d.ring(self, Vector3(e["pos"].x, 0.5, e["pos"].y), Color("#ff6bcc"), 2.0)
			"spawn_telegraph":
				Fx3d.ring(self, Vector3(e["pos"].x, 0.2, e["pos"].y), Color(1, 1, 1, 0.5), 1.2)
			"boss_summon":
				Sfx.play(self, "enemy_attack", -3.0)
			"boss_shield_throw":
				Sfx.play(self, "powerup", -3.0)
			"combo":
				var count: int = e["count"]
				if count > 1:
					hud.set_text("combo", "Combo x%d" % count)
				else:
					hud.set_text("combo", "")
				if count >= 3:
					Sfx.play(self, "plat_coin", -6.0)
	
	sim.events.clear()

class BossPhaseMarkers extends Control:
	var sim_ref: Sim
	var boss_cfg: Dictionary
	
	func _draw() -> void:
		if not sim_ref or not sim_ref.boss_active:
			return
		if not boss_cfg or not boss_cfg.has("phases"):
			return
		var width: float = size.x
		for i in range(1, boss_cfg["phases"].size()):
			var phase: Dictionary = boss_cfg["phases"][i]
			var threshold: float = phase.get("hp_threshold", 0.0)
			if threshold > 0.0:
				var x: float = width * threshold
				draw_line(Vector2(x, 0), Vector2(x, size.y), Color(1, 1, 1, 0.6), 2.0)

func _create_boss_bar(name: String, max_hp: float) -> void:
	_boss_bar_id = hud.add_bar("boss", Rect2(340, 660, 600, 22), Color("#c03030"))
	hud.set_bar("boss", 1.0)
	hud.add_text("boss_name", Vector2(340, 630), 22)
	hud.set_text("boss_name", name)
	
	var bar_back: Control = hud.get_child(0)
	while bar_back and not bar_back.name.begins_with("boss"):
		bar_back = bar_back.get_next()
	
	if bar_back:
		var phase_markers := BossPhaseMarkers.new()
		phase_markers.name = "boss_phase_markers"
		phase_markers.mouse_filter = Control.MOUSE_FILTER_IGNORE
		phase_markers.set_anchors_preset(Control.PRESET_FULL_RECT)
		phase_markers.offset_left = 3
		phase_markers.offset_top = 3
		phase_markers.offset_right = -3
		phase_markers.offset_bottom = -3
		phase_markers.sim_ref = sim
		phase_markers.boss_cfg = sim._level_cfg["boss"]
		bar_back.add_child(phase_markers)

func _update_boss_bar(pos: Vector2) -> void:
	if _boss_bar_id != "" and sim.boss_active:
		hud.set_bar("boss", sim.boss["hp"] / sim.boss["max_hp"])

func _remove_boss_bar() -> void:
	if _boss_bar_id != "":
		hud.remove_bar("boss")
		hud.remove_text("boss_name")
		_boss_bar_id = ""

func _reset_time_scale() -> void:
	Engine.time_scale = 1.0

func _sync_harvester(dt: float) -> void:
	_harvester_core.rotation.y += dt * 1.5
	
	var beam_height := 50.0 + sin(_clock * 3.0) * 2.0
	_harvester_beam.position = Vector3(0, beam_height * 0.5, 0)
	_harvester_beam.scale = Vector3(0.08 + sin(_clock * 4.0) * 0.01, beam_height, 0.08 + sin(_clock * 4.0) * 0.01)
	
	for child in _harvester_core.get_children():
		if child.name.begins_with("harvester_rotor_blade"):
			child.rotation.z += dt * 8.0
	
	if fmod(_clock, 0.1) < dt:
		Fx3d.tracer(self, Vector3(0, 1.0, 0), Vector3(0, 50.0, 0), Color("#ffd600"))
	
	if fmod(_clock, 0.15) < dt:
		Fx3d.burst(self, Vector3(0, 0.5, 0), Color("#ffd600"), 8)
	
	if fmod(_clock, 0.5) < dt:
		Fx3d.ring(self, Vector3(0, 2.0, 0), Color("#ffd600"), 1.0)
	
	if sim._harvester_regen_active:
		if fmod(_clock, 0.5) < dt:
			Fx3d.ring(self, Vector3(0, 0.5, 0), Color("#ffd600"), 3.0)
			Fx3d.burst(self, Vector3(0, 0.5, 0), Color("#ffd600"), 6)
	
	if sim.harvester_hp / sim.harvester_max_hp < 0.2:
		_harvester_low_warn += dt
		if _harvester_low_warn >= 2.0:
			_harvester_low_warn = 0.0
			Fx3d.burst(self, Vector3(0, 3.0, 0), Color("#ff3333"), 12)
			Sfx.play(self, "enemy_attack", -6.0)
			Sfx.play(self, "hit", -6.0)
		var pulse := 0.8 + sin(_clock * 10.0) * 0.2
		Models.tint(_harvester_core, Color("#ff3333") * pulse)
	elif _hardcore_mode:
		Models.tint(_harvester_core, Color("#ff3333"))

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
		var etype: Dictionary = sim._level_cfg["enemy_types"][e["type"]]
		var pos: Vector2 = e["pos"]
		var lift := float(etype.get("fly", 0.0)) + sin(_clock * 3.0 + id) * 0.15
		var bob := absf(sin(_clock * 8.0 + id)) * 0.06 * (0.0 if etype.has("fly") else 1.0)
		node.position = Vector3(pos.x, lift + bob, pos.y)
		
		var to_player: Vector2 = sim.player_pos - pos
		node.rotation.y = atan2(-to_player.x, -to_player.y)
		
		if etype.get("shield_front", false):
			var shield = node.get_node_or_null("shield_front")
			if shield:
				var to_player_angle := atan2(-to_player.x, -to_player.y)
				shield.rotation.y = to_player_angle + PI
				shield.visible = true
		
		if etype.get("stealth", false) and e["stealth_active"]:
			Models.tint(node, Color(String(etype["color"])) * Color(1, 1, 1, float(etype["stealth_alpha"])))
			if fmod(_clock, 0.5) < 0.05:
				Fx3d.ring(self, Vector3(pos.x, 0.5, pos.y), Color("#9b6bff"), 1.5)
		else:
			Models.tint(node, Color(String(etype["color"])))
			if etype.get("shield_front", false):
				var shield = node.get_node_or_null("shield_front")
				if shield:
					shield.visible = true
		
		if sim.boss_active and id == sim.boss.get("id", -1):
			var hp_ratio: float = sim.boss["hp"] / sim.boss["max_hp"]
			var scale: float = lerpf(1.0, 1.2, 1.0 - hp_ratio)
			node.scale = Vector3.ONE * scale
	
	for id in enemy_nodes.keys():
		if not alive.has(id):
			enemy_nodes[id].queue_free()
			enemy_nodes.erase(id)

func _sync_projectiles() -> void:
	var alive := {}
	for p: Dictionary in sim.projectiles:
		var id: int = p["id"]
		alive[id] = true
		if not projectile_nodes.has(id):
			var node: MeshInstance3D = MeshInstance3D.new()
			var sphere: SphereMesh = SphereMesh.new()
			sphere.radius = 0.1
			node.mesh = sphere
			var mat: StandardMaterial3D = StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color("#ff6bcc") if p["from_enemy"] else Color("#ffd600")
			mat.emission_enabled = true
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = 2.0
			node.material_override = mat
			add_child(node)
			projectile_nodes[id] = node
		var node: Node3D = projectile_nodes[id]
		node.position = Vector3(p["pos"].x, 1.0, p["pos"].y)
	
	for id in projectile_nodes.keys():
		if not alive.has(id):
			projectile_nodes[id].queue_free()
			projectile_nodes.erase(id)

func _make_enemy(e: Dictionary) -> Node3D:
	var etype: Dictionary = sim._level_cfg["enemy_types"][e["type"]]
	var node: Node3D
	if etype.has("model"):
		node = Models.make(String(etype["model"]), float(etype["height"]))
	else:
		node = Actors.make_enemy(Color(String(etype["color"])))
		node.scale = Vector3.ONE * float(etype["height"]) / 1.95
	Models.tint(node, Color(String(etype["color"])))
	
	if etype.get("shield_front", false):
		var shield = MeshInstance3D.new()
		var cyl = CylinderMesh.new()
		cyl.top_radius = float(etype["radius"]) * 1.2
		cyl.bottom_radius = float(etype["radius"]) * 1.2
		cyl.height = float(etype["height"]) * 0.8
		shield.mesh = cyl
		var mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color("#6b9bff")
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a = 0.4
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		shield.material_override = mat
		shield.position = Vector3(0, float(etype["height"]) * 0.4, float(etype["radius"]) * 1.3)
		shield.name = "shield_front"
		node.add_child(shield)
	
	return node

func _update_hud() -> void:
	hud.set_bar("hp", sim.hp / float(sim.stats["hp_max"]))
	hud.set_bar("shield", sim.shield / float(sim.stats["shield_max"]) if sim.stats["shield_max"] > 0 else 0.0)
	hud.set_bar("harvester", sim.harvester_hp / sim.harvester_max_hp)
	hud.set_text("kills", "Abschüsse %d / %d" % [sim.score, int(sim._level_cfg["kills_to_win"])])
	hud.set_text("wave", "Welle %d / %d" % [sim.wave, int(sim._level_cfg["waves"])])
	hud.set_text("level", "Level %d / 3" % [sim.level + 1])
	
	if _hint_timer < 5.0:
		hud.add_hint(_hint_labels[0])
	elif _hint_timer < 15.0:
		hud.add_hint(_hint_labels[1])
	elif _hint_timer < 30.0:
		hud.add_hint(_hint_labels[2])
	
	var dots: Array = []
	for e: Dictionary in sim.enemies:
		var etype: Dictionary = sim._level_cfg["enemy_types"][e["type"]]
		var color := Color("#ff5a4d")
		var shape := "dot"
		if etype.get("boss", false) or (sim.boss_active and e["id"] == sim.boss.get("id")):
			color = Color("#c03030")
			shape = "circle_big"
		elif etype.get("fly", false):
			color = Color("#6bff6b")
			shape = "triangle"
		elif etype.get("stealth", false):
			color = Color("#9b6bff")
			shape = "dot_pulse"
		elif etype.get("teleport", false):
			color = Color("#ff6bcc")
			shape = "triangle_up"
		elif etype.get("shield_front", false):
			color = Color("#6b9bff")
			shape = "square"
		dots.append({"pos": e["pos"], "color": color, "shape": shape})
	
	if sim.boss_active:
		dots.append({"pos": sim.boss["pos"], "color": Color("#c03030"), "shape": "circle_big"})
 
	dots.append({"pos": Vector2.ZERO, "color": Color("#ffd600"), "shape": "star"})
	minimap.set_data(sim.player_pos, sim.yaw, sim._level_cfg["walls"], dots)
	
	_dash_cd_progress = 1.0 - (sim.dash_cd / float(sim.cfg["dash_cooldown"]))
	_update_dash_button()
	
	if sim.harvester_hp / sim.harvester_max_hp < 0.2:
		var pulse := 0.5 + sin(_clock * 5.0) * 0.5
		hud.set_bar_color("harvester", Color("#ff3333").lerp(Color("#ffd600"), pulse))

func _update_dash_button() -> void:
	if _dash_button == null:
		return
	var img := Image.create(120, 120, false, Image.FORMAT_RGB8)
	img.fill(Color(0, 0, 0))
	for x in range(120):
		for y in range(120):
			var center := Vector2(60, 60)
			var dist := Vector2(x, y).distance_to(center)
			if dist < 55:
				var progress_angle := _dash_cd_progress * 2.0 * PI - PI / 2
				var point_angle := atan2(y - 60, x - 60)
				if dist > 45 or point_angle <= progress_angle:
					var col := Color("#4dd0e1") if sim.dash_cd <= 0.0 else Color("#80deea")
					if sim.dash_cd > 0.0:
						col = Color("#ffaa00")
					img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	_dash_button.texture_normal = tex

func _add_damage_indicator(angle: float) -> void:
	var indicator := {
		"angle": angle,
		"timer": 0.8,
		"node": null
	}
	var arrow := TextureRect.new()
	arrow.custom_minimum_size = Vector2(48, 48)
	arrow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for x in range(48):
		for y in range(48):
			var cx := x - 24
			var cy := y - 24
			var dist := sqrt(cx * cx + cy * cy)
			if dist < 24 and dist > 8:
				var pt_angle: float = atan2(cy, cx)
				var target_angle: float = angle - PI / 2
				var diff: float = abs(wrapf(pt_angle - target_angle, -PI, PI))
				if diff < 0.4:
					img.set_pixel(x, y, Color(1, 0.1, 0.1, 0.9))
	arrow.texture = ImageTexture.create_from_image(img)
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(arrow)
	indicator["node"] = arrow
	_damage_indicators.append(indicator)

func _update_damage_indicators(dt: float) -> void:
	for i in range(_damage_indicators.size() - 1, -1, -1):
		var ind: Dictionary = _damage_indicators[i]
		ind["timer"] -= dt
		if ind["node"]:
			var alpha: float = ind["timer"] / 0.8
			ind["node"].modulate = Color(1, 1, 1, alpha)
			var pos_angle: float = ind["angle"] - PI / 2
			var radius: float = 400.0
			ind["node"].position = Vector2(640 + cos(pos_angle) * radius, 360 + sin(pos_angle) * radius)
			ind["node"].rotation = ind["angle"]
		if ind["timer"] <= 0.0:
			if ind["node"]:
				ind["node"].queue_free()
			_damage_indicators.remove_at(i)

func _update_vignette(dt: float) -> void:
	if sim.harvester_hp / sim.harvester_max_hp < 0.2:
		var progress: float = 1.0 - (sim.harvester_hp / sim.harvester_max_hp) / 0.2
		_vignette.material.set_shader_parameter("progress", progress)
		_vignette.material.set_shader_parameter("time", _clock)
	else:
		_vignette.material.set_shader_parameter("progress", 0.0)