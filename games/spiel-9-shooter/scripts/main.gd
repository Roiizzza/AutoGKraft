extends Node3D
## Darstellung und Eingabe: Hafen der Verlorenen – Nacht-Hafen-Arena mit Containern, Kränen, Halle, 5 Gegnertypen, Boss.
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
var autoplay := false
var _clock := 0.0
var _moving := false
var _hint_shown := false
var _pause_btn: Button
var _sprint_dust_timer := 0.0
var _ambient_player: AudioStreamPlayer
var _forma_timer: Timer
var _prev_hp_ratio: float = 1.0
var _hp_critical_warned: bool = false
var _hp_pulse_tween: Tween
var _hp_anim_tween: Tween
var _crosshair: Control
var _last_pos: Vector2 = Vector2.ZERO
var _wall_collision_cooldown: float = 0.0
var _kill_streak: int = 0
var _last_kill_time: float = 0.0
var _streak_label: Label
var _vignette: ColorRect
var _vignette_tween: Tween
var _neon_lights: Array[OmniLight3D] = []
var _boss_light_tween: Tween
var _boss_fog_active: bool = false
var _world_env: WorldEnvironment
var _end_screen_shown: bool = false

class Crosshair extends Control:
	var kick := 0.0
	var hit_t := 0.0
	var kill_t := 0.0
	var hurt_t := 0.0

	func _draw() -> void:
		var c := size / 2.0
		var base_len := 8.0 + kick * 12.0
		var end_len := 18.0 + kick * 12.0
		var col := Color.WHITE
		if hurt_t > 0.0:
			col = Color.WHITE.lerp(Color("#ff4444"), hurt_t * 5.0)
		elif kill_t > 0.0:
			col = Color.WHITE.lerp(Color("#ffd700"), kill_t * 6.0)
		elif hit_t > 0.0:
			col = Color.WHITE.lerp(Color("#58c46a"), hit_t * 10.0)
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(c + d * base_len, c + d * end_len, col, 3.0)
		draw_circle(c, 2.0, col)

	func update(dt: float) -> void:
		kick = maxf(0.0, kick - dt * 8.0)
		hit_t = maxf(0.0, hit_t - dt * 10.0)
		kill_t = maxf(0.0, kill_t - dt * 7.0)
		hurt_t = maxf(0.0, hurt_t - dt * 5.0)
		if visible:
			queue_redraw()

	func do_kick() -> void:
		kick = 1.0

	func do_hit() -> void:
		hit_t = 1.0

	func do_kill() -> void:
		kill_t = 1.0

	func do_hurt() -> void:
		hurt_t = 1.0


func _ready() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	World.build(self, "nacht", {"sun_energy": 0.15, "ambient": 0.12, "fog_density": 0.025, "fog_color": "#0a0f1a"})
	for child in get_children():
		if child is WorldEnvironment:
			_world_env = child
			break
	Level.build(self, config)
	_scatter_props()
	rig = Rig.new()
	add_child(rig)
	rig.set_hero(Models.make("plattformer/character", 1.7))
	rig.set_viewmodel(Models.make("shooter/blaster", 0.32))
	hud = Hud.new()
	add_child(hud)
	hud.add_bar("hp", Rect2(24, 24, 320, 26), Color("#58c46a"))
	hud.add_bar("boss", Rect2(340, 660, 600, 22), Color("#c03030"))
	hud.set_bar("boss", 0.0)
	hud._bars["boss"]["fill"].visible = false
	hud.add_text("kills", Vector2(24, 60), 30)
	hud.add_text("wave", Vector2(24, 100), 24)
	hud.add_text("streak", Vector2(640, 40), 28)
	_streak_label = hud._texts["streak"]
	_streak_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_streak_label.visible = false
	_vignette = ColorRect.new()
	_vignette.color = Color(0, 0, 0, 0)
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_vignette)
	hud.move_child(_vignette, 0)
	_pause_btn = hud.add_pause(_pause)
	_pause_btn.visible = false
	hud.crosshair(false)
	_crosshair = Crosshair.new()
	_crosshair.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_crosshair)
	minimap = Minimap.new(float(config["arena_half"]))
	hud.add_child(minimap)
	input = Input3D.new(hud, ["fire", "jump", "cam"], [KEY_SPACE], [])
	
	_ambient_player = AudioStreamPlayer.new()
	var ambient_stream = preload("res://assets/sounds/city_placement-a.ogg")
	ambient_stream.loop = true
	_ambient_player.stream = ambient_stream
	_ambient_player.volume_db = -15.0
	add_child(_ambient_player)
	
	sim = Sim.new(config)
	var diff_mult: Dictionary = config["difficulty_multipliers"]["Normal"]
	match int(Save.read("difficulty", 2)):
		1: diff_mult = config["difficulty_multipliers"]["Leicht"]
		2: diff_mult = config["difficulty_multipliers"]["Normal"]
		3: diff_mult = config["difficulty_multipliers"]["Schwer"]
	boss_hp_max = float(config["enemy_types"][4]["hp"]) * float(diff_mult["hp"])
	
	_check_forma_models_built()


func _scatter_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var half := float(config["arena_half"])
	
	# Container-Stapel (FORMA) - 3 Instanzen -> MultiMesh
	_add_multimesh_props("custom/container_stapel", [
		Vector3(-24, 0, -24), Vector3(24, 0, -24), Vector3(-24, 0, 24)
	], 7.2, [0.0, 0.0, 0.0])
	
	# Kraene (FORMA, gespiegelt) - 2 Instanzen -> MultiMesh
	_add_multimesh_props("custom/kran", [
		Vector3(-20, 0, 20), Vector3(20, 0, 20)
	], 18.0, [0.0, 180.0])
	
	# Lagerhalle (FORMA, Mitte) - 1 Instanz -> einzelner Node
	var halle := Models.make("custom/lagerhalle", 6.0)
	halle.position = Vector3(0, 0, 0)
	add_child(halle)
	
	# Gras/Baeume (Kenney) - 20 Instanzen -> MultiMesh
	var grass_positions: Array[Vector3] = []
	var grass_rotations: Array[float] = []
	for i in 20:
		grass_positions.append(Vector3(rng.randf_range(-half, half), 0, rng.randf_range(-half, half)))
		grass_rotations.append(rng.randf_range(0, 360))
	_add_multimesh_props("stadt/grass-trees-tall", grass_positions, 2.0, grass_rotations)
	
	# Nebelbänke (tief, Kenney) - 15 Instanzen -> MultiMesh
	var fog_positions: Array[Vector3] = []
	var fog_rotations: Array[float] = []
	for i in 15:
		fog_positions.append(Vector3(rng.randf_range(-half, half), 1.5, rng.randf_range(-half, half)))
		fog_rotations.append(rng.randf_range(0, 360))
	_add_multimesh_props("shooter/cloud", fog_positions, 3.0, fog_rotations)
	
	# Himmel-Wolken (hoch, Kenney) - 8 Instanzen -> MultiMesh
	var sky_positions: Array[Vector3] = []
	var sky_rotations: Array[float] = []
	for i in 8:
		sky_positions.append(Vector3(rng.randf_range(-half, half), rng.randf_range(30, 40), rng.randf_range(-half, half)))
		sky_rotations.append(rng.randf_range(0, 360))
	_add_multimesh_props("plattformer/cloud", sky_positions, 8.0, sky_rotations)
	
	# Neon-Lichter an Container-Ecken (einzelne Lights, keine MultiMesh)
	for i in 12:
		var angle := rng.randf_range(0, 360)
		var dist := rng.randf_range(10, 24)
		var x := sin(deg_to_rad(angle)) * dist
		var z := cos(deg_to_rad(angle)) * dist
		var light_node := OmniLight3D.new()
		light_node.light_color = Color("#00ffff") if i % 2 == 0 else Color("#ff00ff")
		light_node.light_energy = 0.8
		light_node.omni_range = 8.0
		light_node.position = Vector3(x, 3.0, z)
		add_child(light_node)
		_neon_lights.append(light_node)


func _add_multimesh_props(model_path: String, positions: Array[Vector3], height: float, rotations: Array[float]) -> void:
	var prototype := Models.make(model_path, height)
	var mesh_instance: MeshInstance3D = null
	for child in prototype.get_children():
		if child is MeshInstance3D:
			mesh_instance = child
			break
	if mesh_instance == null or mesh_instance.mesh == null:
		# Fallback: einzelne Nodes
		for i in positions.size():
			var node := Models.make(model_path, height)
			node.position = positions[i]
			node.rotation_degrees.y = rotations[i]
			add_child(node)
		prototype.queue_free()
		return
	
	var mesh := mesh_instance.mesh.duplicate()
	prototype.queue_free()
	
	var multimesh := MultiMesh.new()
	multimesh.mesh = mesh
	multimesh.instance_count = positions.size()
	multimesh.use_colors = false
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	
	var mm_instance := MultiMeshInstance3D.new()
	mm_instance.multimesh = multimesh
	
	for i in positions.size():
		var transform := Transform3D()
		transform.basis = Basis(Vector3(0, 1, 0), deg_to_rad(rotations[i]))
		transform.origin = positions[i]
		multimesh.set_instance_transform(i, transform)
	
	add_child(mm_instance)


func _check_forma_models_built() -> void:
	var boss_path := "res://assets/models/custom/hafen_boss.glb"
	if ResourceLoader.exists(boss_path):
		_show_start()
		return
	
	hud.toast("Modelle werden gebaut...", 10.0)
	_forma_timer = Timer.new()
	_forma_timer.wait_time = 0.1
	_forma_timer.autostart = true
	_forma_timer.one_shot = false
	_forma_timer.timeout.connect(_on_forma_timer_timeout.bind(_forma_timer, boss_path))
	add_child(_forma_timer)


func _on_forma_timer_timeout(timer: Timer, boss_path: String) -> void:
	if ResourceLoader.exists(boss_path):
		timer.stop()
		timer.queue_free()
		_forma_timer = null
		_show_start()
	else:
		Models.make("custom/hafen_boss", 1.0)


func _show_start() -> void:
	input.capture(false)
	_pause_btn.visible = false
	if _crosshair and is_instance_valid(_crosshair):
		_crosshair.visible = false
	var hint_lines: Array = [
		"Linker Daumen: Laufen  Rechter Daumen: Zielen",
		"Tippen: Schießen  Doppel-Tippen: Sprinten",
		"Wellenende: Bergungs-Technik wählen"
	]
	menu = Ui.info_screen(self, "Hafen der Verlorenen", hint_lines, "Start", _start)
	var diff_names := ["Leicht", "Normal", "Schwer"]
	for i in 3:
		var key: String = "best_%d" % (i + 1)
		var best: int = Save.read(key, 0)
		if best > 0:
			var best_label := Ui.label(menu, "Bestwert (%s): %d" % [diff_names[i], best], Vector2.ZERO, 22)
			best_label.add_theme_color_override("font_color", Color("#e8e8f0"))
			best_label.add_theme_color_override("font_outline_color", Color.BLACK)
			best_label.add_theme_constant_override("outline_size", 6)
	# Improve contrast for start screen
	var screen_layer: CanvasLayer = menu.get_meta("screen")
	for i in screen_layer.get_child_count():
		var child: Node = screen_layer.get_child(i)
		if child is ColorRect:
			child.color = Color(0.02, 0.04, 0.06, 0.95)


func _show_end(title: String, won: bool) -> void:
	input.capture(false)
	_ambient_player.stop()
	if _crosshair and is_instance_valid(_crosshair):
		_crosshair.visible = false
	var perk_names: Array = []
	for e: Dictionary in sim.events:
		if e["t"] == "perk":
			perk_names.append(String(e["name"]))
	var perks_str: String = ", ".join(perk_names) if perk_names.size() > 0 else "keine"
	menu = Ui.screen(self, title)
	var stats_label := Ui.label(menu, "Abschüsse: %d  Zeit: %ds  Welle: %d  Perks: %s" % [sim.score, int(sim.time), sim.wave, perks_str], Vector2.ZERO, 28)
	stats_label.add_theme_color_override("font_color", Color("#e8e8f0"))
	stats_label.add_theme_color_override("font_outline_color", Color.BLACK)
	stats_label.add_theme_constant_override("outline_size", 8)
	
	if won:
		var player_pos_3d := Vector3(sim.player_pos.x, 1.0, sim.player_pos.y)
		Fx3d.ring(self, player_pos_3d, Color("#00ffff"), 10.0)
		rig.shake(0.3)
		var diff_key: String = "best_%d" % sim.difficulty
		var best: int = Save.read(diff_key, 0)
		if sim.score > best:
			var best_label := Ui.label(menu, "NEUER BESTWERT!", Vector2.ZERO, 36)
			best_label.add_theme_color_override("font_color", Color("#ffd700"))
			best_label.add_theme_color_override("font_outline_color", Color.BLACK)
			best_label.add_theme_constant_override("outline_size", 8)
			var tween := create_tween()
			tween.set_loops()
			tween.tween_property(best_label, "modulate:a", 0.3, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tween.tween_property(best_label, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	Ui.menu_button(menu, "Neu starten", "green").pressed.connect(_start)
	Ui.menu_button(menu, "Zum Menü", "grey").pressed.connect(_show_start)
	# Improve contrast for end screen
	var screen_layer: CanvasLayer = menu.get_meta("screen")
	for i in screen_layer.get_child_count():
		var child: Node = screen_layer.get_child(i)
		if child is ColorRect:
			child.color = Color(0.02, 0.04, 0.06, 0.95)


func _start() -> void:
	_close_menu()
	_reset_boss_arena()
	sim = Sim.new(config)
	for node: Node3D in enemy_nodes.values():
		node.queue_free()
	enemy_nodes.clear()
	look_yaw = 0.0
	look_pitch = 0.0
	_hint_shown = false
	_prev_hp_ratio = 1.0
	_hp_critical_warned = false
	_last_pos = Vector2.ZERO
	_wall_collision_cooldown = 0.0
	_kill_streak = 0
	_last_kill_time = 0.0
	_end_screen_shown = false
	if _hp_pulse_tween and is_instance_valid(_hp_pulse_tween):
		_hp_pulse_tween.kill()
		_hp_pulse_tween = null
	if _hp_anim_tween and is_instance_valid(_hp_anim_tween):
		_hp_anim_tween.kill()
		_hp_anim_tween = null
	if _vignette_tween and is_instance_valid(_vignette_tween):
		_vignette_tween.kill()
		_vignette_tween = null
	if _vignette and is_instance_valid(_vignette):
		_vignette.color = Color(0, 0, 0, 0)
	if hud._bars.has("hp"):
		hud._bars["hp"]["fill"].modulate = Color(1.0, 1.0, 1.0, 1.0)
		hud._bars["hp"]["fill"].size.x = float(hud._bars["hp"]["full"])
	_ambient_player.play()
	hud.toast("Los!")
	hud.set_bar("boss", 0.0)
	hud._bars["boss"]["fill"].visible = false
	if _crosshair and is_instance_valid(_crosshair):
		_crosshair.visible = true


func _pause() -> void:
	if menu != null or perk_menu != null:
		return
	input.capture(false)
	_ambient_player.stop()
	if _crosshair and is_instance_valid(_crosshair):
		_crosshair.visible = false
	menu = Ui.screen(self, "Pause")
	Ui.menu_button(menu, "Weiter", "green").pressed.connect(_close_menu)
	Ui.menu_button(menu, "Neu starten", "yellow").pressed.connect(_start)
	var sound := Ui.menu_button(menu, "Ton: Ein" if not Sfx.muted else "Ton: Aus", "grey")
	sound.pressed.connect(func():
		Sfx.muted = not Sfx.muted
		if Sfx.muted:
			_ambient_player.stop()
		elif sim.status == "playing":
			_ambient_player.play()
		sound.text = "Ton: Ein" if not Sfx.muted else "Ton: Aus")
	var diff_names := ["Leicht", "Normal", "Schwer"]
	var diff_btn := Ui.menu_button(menu, "Schwierigkeit: %s" % diff_names[sim.difficulty - 1], "grey")
	diff_btn.pressed.connect(func():
		var next_idx: int = (sim.difficulty % 3) + 1
		sim.difficulty = next_idx
		Save.store("difficulty", next_idx)
		diff_btn.text = "Schwierigkeit: %s" % diff_names[next_idx - 1])
	Ui.menu_button(menu, "Zum Menü", "grey").pressed.connect(_show_start)
	# Improve contrast for pause menu
	var screen_layer: CanvasLayer = menu.get_meta("screen")
	for i in screen_layer.get_child_count():
		var child: Node = screen_layer.get_child(i)
		if child is ColorRect:
			child.color = Color(0.02, 0.04, 0.06, 0.95)


func _close_menu() -> void:
	if menu != null:
		menu.get_meta("screen").queue_free()
		menu = null
	_pause_btn.visible = true
	input.capture(true)
	if sim.status == "playing" and not Sfx.muted:
		_ambient_player.play()
	if _crosshair and is_instance_valid(_crosshair):
		_crosshair.visible = true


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
		if sim.sprint:
			_sprint_dust_timer += dt
			if _sprint_dust_timer >= 0.15:
				_sprint_dust_timer = 0.0
				var pos := Vector3(sim.player_pos.x, 0.2, sim.player_pos.y)
				Fx3d.burst(self, pos, Color("#888888"), 3)
		if not sim.perk_choices.is_empty() and not autoplay:
			input.capture(false)
			_show_perk_menu()
	if sim.status != "playing" and not _end_screen_shown:
		_end_screen_shown = true
		Sfx.play(self, "confirm" if sim.status == "won" else "lose")
		var diff_key: String = "best_%d" % sim.difficulty
		if sim.score > int(Save.read(diff_key, 0)):
			Save.store(diff_key, sim.score)
		_show_end("Hafen gesichert!" if sim.status == "won" else "Überrannt!", sim.status == "won")
	input.end_frame()
	rig.pitch = look_pitch
	rig.update(sim.player_pos, sim.yaw, dt)
	_check_wall_collision(dt)
	Models.play(rig.hero(), "walk" if _moving else "idle")
	_sync_enemies()
	_update_hud()
	if _crosshair and is_instance_valid(_crosshair):
		_crosshair.update(dt)


func _check_wall_collision(dt: float) -> void:
	if _wall_collision_cooldown > 0.0:
		_wall_collision_cooldown -= dt
		_last_pos = sim.player_pos
		return
	var expected_move: Vector2 = sim.move * float(sim.stats["player_speed"]) * (float(config["sprint_factor"]) if sim.sprint else 1.0) * dt
	var actual_move: Vector2 = sim.player_pos - _last_pos
	if expected_move.length() > 0.1 and actual_move.length() < expected_move.length() * 0.5:
		var wall_point: Vector2 = _last_pos + expected_move.normalized() * minf(actual_move.length(), expected_move.length())
		Fx3d.burst(self, Vector3(wall_point.x, 0.5, wall_point.y), Color("#888888"), 4)
		Sfx.play(self, "city_removal-a", -12.0)
		rig.shake(0.03, 0.05)
		_wall_collision_cooldown = 0.15
	_last_pos = sim.player_pos


func _perk_chosen(perk: Dictionary) -> void:
	sim.choose_perk(sim.perk_choices.find(perk))
	perk_menu = null
	input.capture(true)
	hud.toast(String(perk["name"]))
	Sfx.play(self, "confirm", -3.0)
	if _crosshair and is_instance_valid(_crosshair):
		_crosshair.visible = true


func _show_perk_menu() -> void:
	input.capture(false)
	if _crosshair and is_instance_valid(_crosshair):
		_crosshair.visible = false
	perk_menu = Ui.screen(self, "Bergungs-Technik wählen")
	var choices: Array = sim.perk_choices
	for perk: Dictionary in choices:
		var container := HBoxContainer.new()
		container.custom_minimum_size = Vector2(0, 80)
		container.add_theme_constant_override("separation", 16)
		
		var icon_label := Label.new()
		icon_label.text = perk.get("icon", "?")
		icon_label.add_theme_font_size_override("font_size", 48)
		icon_label.custom_minimum_size = Vector2(80, 80)
		icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		container.add_child(icon_label)
		
		var text_container := VBoxContainer.new()
		text_container.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		text_container.add_theme_constant_override("separation", 4)
		
		var name_label := Label.new()
		name_label.text = String(perk["name"])
		name_label.add_theme_font_size_override("font_size", 28)
		name_label.add_theme_color_override("font_color", Color("#e8e8f0"))
		name_label.add_theme_color_override("font_outline_color", Color.BLACK)
		name_label.add_theme_constant_override("outline_size", 4)
		text_container.add_child(name_label)
		
		var desc_label := Label.new()
		desc_label.text = String(perk["text"])
		desc_label.add_theme_font_size_override("font_size", 20)
		desc_label.add_theme_color_override("font_color", Color("#aaaacc"))
		desc_label.add_theme_color_override("font_outline_color", Color.BLACK)
		desc_label.add_theme_constant_override("outline_size", 2)
		text_container.add_child(desc_label)
		
		container.add_child(text_container)
		
		var btn := Ui.menu_button(perk_menu, "", "blue")
		btn.custom_minimum_size = Vector2(1200, 80)
		btn.get_child(0).queue_free()
		btn.add_child(container)
		btn.set_meta("perk", perk)
		btn.pressed.connect(func():
			perk_menu.get_meta("screen").queue_free()
			_perk_chosen(btn.get_meta("perk")))
		
		var tooltip_timer := Timer.new()
		tooltip_timer.wait_time = 2.0
		tooltip_timer.one_shot = true
		tooltip_timer.autostart = false
		btn.add_child(tooltip_timer)
		var tooltip_label: Label = null
		
		btn.mouse_entered.connect(func():
			tooltip_timer.start())
		
		btn.mouse_exited.connect(func():
			tooltip_timer.stop()
			if tooltip_label and is_instance_valid(tooltip_label):
				tooltip_label.queue_free()
				tooltip_label = null)
		
		# Touch-hold support for mobile
		btn.gui_input.connect(func(event: InputEvent):
			if event is InputEventScreenTouch and event.pressed:
				tooltip_timer.start()
			elif event is InputEventScreenTouch and not event.pressed:
				tooltip_timer.stop()
				if tooltip_label and is_instance_valid(tooltip_label):
					tooltip_label.queue_free()
					tooltip_label = null)
		
		tooltip_timer.timeout.connect(func():
			if not is_instance_valid(btn):
				return
			var chosen_perks: Array[String] = []
			for e: Dictionary in sim.events:
				if e["t"] == "perk":
					for p: Dictionary in config["perks"]:
						if String(p["name"]) == String(e["name"]):
							chosen_perks.append(String(p["id"]))
							break
			var synergy_ids: Array = perk.get("synergy", [])
			var synergy_names: Array[String] = []
			for pid in synergy_ids:
				if pid in chosen_perks:
					for p: Dictionary in config["perks"]:
						if String(p["id"]) == String(pid):
							synergy_names.append(String(p["name"]))
							break
			var tooltip_text: String = String(perk["text"])
			if synergy_names.size() > 0:
				tooltip_text += "\nSynergiert mit: " + ", ".join(synergy_names)
			tooltip_label = Label.new()
			tooltip_label.text = tooltip_text
			tooltip_label.add_theme_font_size_override("font_size", 24)
			tooltip_label.add_theme_color_override("font_color", Color("#e8e8f0"))
			tooltip_label.add_theme_color_override("font_outline_color", Color.BLACK)
			tooltip_label.add_theme_constant_override("outline_size", 4)
			tooltip_label.custom_minimum_size = Vector2(400, 80)
			tooltip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tooltip_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			var tip_bg := PanelContainer.new()
			var style := StyleBoxFlat.new()
			style.bg_color = Color(0.02, 0.04, 0.06, 0.95)
			style.border_width_bottom = 2
			style.border_color = Color("#00ffff")
			style.corner_radius_top_left = 8
			style.corner_radius_top_right = 8
			style.corner_radius_bottom_left = 8
			style.corner_radius_bottom_right = 8
			tip_bg.add_theme_stylebox_override("panel", style)
			tip_bg.custom_minimum_size = Vector2(440, 120)
			tip_bg.add_child(tooltip_label)
			btn.add_child(tip_bg)
			tip_bg.anchors_preset = Control.PRESET_CENTER_BOTTOM
			tip_bg.offset_bottom = 90
			tip_bg.grow_horizontal = Control.GROW_DIRECTION_BOTH
			tip_bg.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 220))
	
	# Re-Roll Button
	var reroll_btn := Ui.menu_button(perk_menu, "Neu würfeln (%d)" % sim._rerolls_left, "grey")
	reroll_btn.custom_minimum_size = Vector2(1200, 40)
	reroll_btn.disabled = sim._rerolls_left <= 0
	reroll_btn.pressed.connect(func():
		Sfx.play(self, "pluck")
		sim.choose_perk(-1)
		perk_menu.get_meta("screen").queue_free()
		_show_perk_menu())
	
	# Improve contrast for perk menu
	var screen_layer: CanvasLayer = perk_menu.get_meta("screen")
	for i in screen_layer.get_child_count():
		var child: Node = screen_layer.get_child(i)
		if child is ColorRect:
			child.color = Color(0.02, 0.04, 0.06, 0.95)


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
				Fx3d.tracer(self, from, Vector3(target.x, 1.1, target.y), Color("#00ffff"))
				Fx3d.burst(self, from, Color("#00ffff"), 4)
				rig.kick(0.15)
				if _crosshair and is_instance_valid(_crosshair):
					_crosshair.do_kick()
				Sfx.play(self, "blaster", -8.0)
			"hit":
				var pos: Vector2 = e["pos"]
				Fx3d.burst(self, Vector3(pos.x, 1.2, pos.y), Color("#ffd86b"), 8)
				Fx3d.float_text(self, Vector3(pos.x, 2.2, pos.y), str(e["dmg"]), Color("#ffe14d"))
				hud.hit_marker()
				if _crosshair and is_instance_valid(_crosshair):
					_crosshair.do_hit()
				Sfx.play(self, "enemy_hurt", -6.0)
				if enemy_nodes.has(e["id"]):
					Actors.flash(enemy_nodes[e["id"]])
			"kill":
				var pos: Vector2 = e["pos"]
				Fx3d.explosion(self, Vector3(pos.x, 1.0, pos.y), Color("#ff6a4d"))
				rig.shake(0.08, 0.15)
				if _crosshair and is_instance_valid(_crosshair):
					_crosshair.do_kill()
				rig.kick(0.1)
				Sfx.play(self, "enemy_destroy")
				var is_boss_kill: bool = false
				if enemy_nodes.has(e["id"]):
					var node: Node3D = enemy_nodes[e["id"]]
					var sim_e: Dictionary = {}
					for se in sim.enemies:
						if se["id"] == e["id"]:
							sim_e = se
							break
					if sim_e and config["enemy_types"][sim_e["type"]].has("boss"):
						is_boss_kill = true
					_dissolve_enemy(node)
					enemy_nodes.erase(e["id"])
				var now: float = _clock
				if now - _last_kill_time <= 3.0:
					_kill_streak += 1
				else:
					_kill_streak = 1
				_last_kill_time = now
				if _kill_streak in [5, 10, 15]:
					Sfx.play(self, "powerup", 0.0)
				if is_boss_kill:
					_reset_boss_arena()
			"hurt":
				hud.hurt()
				rig.shake(0.05, 0.1)
				if _crosshair and is_instance_valid(_crosshair):
					_crosshair.do_hurt()
				Sfx.play(self, "drop", -4.0)
				var dmg: int = 0
				if e.has("dmg"):
					dmg = int(e["dmg"])
				else:
					for en in sim.enemies:
						if en["pos"].distance_to(e["pos"]) < 2.0:
							var etype: Dictionary = config["enemy_types"][en["type"]]
							dmg = int(etype["damage"])
							break
				if dmg > 0:
					Fx3d.float_text(self, Vector3(sim.player_pos.x, 2.0, sim.player_pos.y), "-%d" % dmg, Color("#ff4444"))
			"wave":
				rig.shake(0.15, 0.3)
				var player_pos_3d := Vector3(sim.player_pos.x, 1.0, sim.player_pos.y)
				Fx3d.ring(self, player_pos_3d, Color("#ffffff"), 15.0)
				Sfx.play(self, "powerup", 0.0)
				Engine.time_scale = 0.3
				await get_tree().create_timer(0.3).timeout
				Engine.time_scale = 1.0
				hud.toast("Welle %d!" % e["next"])
			"perk":
				pass
			"boss_shot":
				var from_pos: Vector2 = e["from"]
				var to_pos: Vector2 = e["to"]
				Fx3d.tracer(self, Vector3(from_pos.x, 2.5, from_pos.y), Vector3(to_pos.x, 1.5, to_pos.y), Color("#ff00ff"))
				Sfx.play(self, "blaster_repeater", -4.0)
			"shock":
				var pos: Vector2 = e["pos"]
				Fx3d.explosion(self, Vector3(pos.x, 1.0, pos.y), Color("#00ffff"))
				Sfx.play(self, "powerup")
			"pierce":
				var pos: Vector2 = e["pos"]
				Fx3d.ring(self, Vector3(pos.x, 0.5, pos.y), Color("#00ffff"), 2.0)
			"boss_phase":
				var phase: String = String(e["phase"])
				var next_phase: String = String(e.get("next_phase", phase))
				if phase == "ram":
					hud.toast("Boss: Rammen! Schwachpunkt: Front")
				else:
					hud.toast("Boss: Salve! Schwachpunkt: Rücken")
				rig.shake(0.2, 0.4)
				var boss_node: Node3D = null
				for id in enemy_nodes.keys():
					var e_node: Node3D = enemy_nodes[id]
					var sim_e: Dictionary = {}
					for sim_e_dict in sim.enemies:
						if sim_e_dict["id"] == id:
							sim_e = sim_e_dict
							break
					if sim_e and config["enemy_types"][sim_e["type"]].has("boss"):
						boss_node = e_node
						break
				if boss_node:
					Fx3d.explosion(self, boss_node.global_position, Color("#ff00ff"))
					var ring_tween := create_tween()
					ring_tween.set_loops(4)
					ring_tween.tween_callback(Callable(self, "_weakpoint_ring").bind(boss_node.global_position))
					ring_tween.tween_interval(0.5)
					if phase == "ram":
						Actors.flash(boss_node)
						Models.tint(boss_node, Color("#ff0000"))
						call_deferred("_reset_boss_tint", boss_node)
					else:
						Actors.flash(boss_node)
						Models.tint(boss_node, Color("#00ffff"))
						call_deferred("_reset_boss_tint", boss_node)
				Sfx.play(self, "powerup", 3.0)
			"boss_rage":
				var pos: Vector2 = e["pos"]
				Fx3d.explosion(self, Vector3(pos.x, 2.0, pos.y), Color("#ff0000"))
				rig.shake(0.3, 0.5)
				Sfx.play(self, "powerup", 5.0)
				var boss_node: Node3D = null
				for id in enemy_nodes.keys():
					var e_node: Node3D = enemy_nodes[id]
					var sim_e: Dictionary = {}
					for sim_e_dict in sim.enemies:
						if sim_e_dict["id"] == id:
							sim_e = sim_e_dict
							break
					if sim_e and config["enemy_types"][sim_e["type"]].has("boss"):
						boss_node = e_node
						break
				if boss_node:
					var tween := create_tween()
					tween.set_loops()
					tween.tween_property(boss_node, "modulate", Color("#ff0000"), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
					tween.tween_property(boss_node, "modulate", Color("#ff4444"), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sim.events.clear()


func _make_enemy(e: Dictionary) -> Node3D:
	var type: Dictionary = config["enemy_types"][e["type"]]
	if type.has("model"):
		var model_path: String = String(type["model"])
		if model_path == "custom/hafen_boss":
			return Models.make("custom/hafen_boss", 5.0)
		return Models.make(model_path, float(type["height"]))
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
			_play_spawn_effect(made, e)
		var node: Node3D = enemy_nodes[id]
		var type: Dictionary = config["enemy_types"][e["type"]]
		var pos: Vector2 = e["pos"]
		var is_boss: bool = type.has("boss") and type["boss"] == true
		var lift := float(type.get("fly", 0.0))
		if is_boss:
			lift = 0.0
		else:
			lift += sin(_clock * 3.0 + id) * 0.15
		node.position = Vector3(pos.x, lift + absf(sin(_clock * 8.0 + id)) * 0.06 * (0.0 if type.has("fly") else 1.0), pos.y)
		var to_player: Vector2 = sim.player_pos - pos
		node.rotation.y = atan2(-to_player.x, -to_player.y)
		
		# Neon-Schleicher Stealth-Effekt
		var type_name: String = String(type["name"])
		if type_name == "Neon-Schleicher":
			var dist: float = to_player.length()
			var stealth_dist: float = float(type.get("stealth", 5.0))
			if dist > stealth_dist:
				Models.tint(node, Color(1.0, 0.0, 1.0, 0.15))
				if fmod(_clock, 0.2) < 0.1:
					Fx3d.burst(self, Vector3(pos.x, lift + 1.0, pos.y), Color("#ff00ff"), 1)
			else:
				Models.tint(node, Color.WHITE)
		
		if is_boss:
			hud._bars["boss"]["fill"].visible = true
			hud.set_bar("boss", float(e["hp"]) / boss_hp_max)
			if not _boss_fog_active:
				_boss_fog_active = true
				if _world_env and _world_env.environment:
					_world_env.environment.fog_density = 0.04
					_world_env.environment.fog_light_color = Color("#1a0a0a")
				if _boss_light_tween and is_instance_valid(_boss_light_tween):
					_boss_light_tween.kill()
				_boss_light_tween = create_tween()
				_boss_light_tween.set_loops()
				for light in _neon_lights:
					_boss_light_tween.tween_property(light, "light_color", Color("#ff0000"), 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
					_boss_light_tween.tween_property(light, "light_color", Color("#ff4444"), 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for id in enemy_nodes.keys():
		if not alive.has(id):
			enemy_nodes[id].queue_free()
			enemy_nodes.erase(id)


func _update_hud() -> void:
	var hp_ratio: float = sim.hp / float(sim.stats["hp_max"])
	var hp_bar_key: String = "hp"
	
	if hud._bars.has(hp_bar_key):
		var bar: Dictionary = hud._bars[hp_bar_key]
		var fill: ColorRect = bar["fill"]
		var target_width: float = float(bar["full"]) * hp_ratio
		
		if _hp_anim_tween and is_instance_valid(_hp_anim_tween):
			_hp_anim_tween.kill()
		
		var current_width: float = fill.size.x
		if abs(current_width - target_width) > 1.0:
			_hp_anim_tween = create_tween()
			_hp_anim_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_hp_anim_tween.tween_property(fill, "size:x", target_width, 0.2)
		
		var base_color: Color = bar["color"]
		var low_color: Color = Color("#e2503f")
		var display_color: Color = base_color.lerp(low_color, 1.0 - hp_ratio)
		fill.color = display_color
		
		if hp_ratio < 0.3 and not _hp_critical_warned:
			_hp_critical_warned = true
			hud.toast("Kritisch!", 1.5)
			_start_hp_pulse(fill, base_color)
		elif hp_ratio >= 0.3 and _hp_critical_warned:
			_hp_critical_warned = false
			_stop_hp_pulse(fill, base_color)
		
		if hp_ratio > _prev_hp_ratio and _prev_hp_ratio > 0.0:
			_flash_hp_green(fill, base_color)
		
		_prev_hp_ratio = hp_ratio
	
	# Vignette bei wenig Leben
	if hp_ratio < 0.3:
		if _vignette_tween and is_instance_valid(_vignette_tween):
			_vignette_tween.kill()
		_vignette_tween = create_tween()
		_vignette_tween.set_loops()
		_vignette_tween.tween_property(_vignette, "color:a", 0.4, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_vignette_tween.tween_property(_vignette, "color:a", 0.15, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	elif _vignette.color.a > 0.0:
		if _vignette_tween and is_instance_valid(_vignette_tween):
			_vignette_tween.kill()
		_vignette_tween = create_tween()
		_vignette_tween.tween_property(_vignette, "color:a", 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	hud.set_text("kills", "Abschüsse %d / %d" % [sim.score, int(config["kills_to_win"])])
	hud.set_text("wave", "Welle %d" % sim.wave)
	if _kill_streak >= 3:
		var color: Color
		if _kill_streak <= 5:
			color = Color.WHITE
		elif _kill_streak <= 10:
			color = Color("#ffff00")
		else:
			color = Color("#00ffff")
		_streak_label.text = "STREAK: %d" % _kill_streak
		_streak_label.add_theme_color_override("font_color", color)
		_streak_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_streak_label.add_theme_constant_override("outline_size", 4)
		_streak_label.visible = true
	else:
		_streak_label.visible = false
	if sim.time - _last_kill_time > 3.0 and _kill_streak > 0:
		_kill_streak = 0
		_streak_label.visible = false
	if sim.time < 30.0 and not _hint_shown:
		hud.add_hint("Linker Daumen: Laufen  Rechter Daumen: Zielen  Tippen: Schießen  Doppel-Tippen: Sprinten")
		_hint_shown = true
	elif sim.time >= 30.0:
		hud.add_hint("")
	var dots: Array = []
	for e: Dictionary in sim.enemies:
		var type: Dictionary = config["enemy_types"][e["type"]]
		var is_boss: bool = type.has("boss") and type["boss"] == true
		dots.append({"pos": e["pos"], "color": Color("#c03030") if is_boss else Color("#ff5a4d"), "size": 8.0 if is_boss else 4.0})
	var container_boxes: Array = [
		{"x": -24.0, "z": -24.0, "w": 7.2, "d": 7.8},
		{"x": 24.0, "z": -24.0, "w": 7.2, "d": 7.8},
		{"x": -24.0, "z": 24.0, "w": 7.2, "d": 7.8},
		{"x": 0.0, "z": 0.0, "w": 15.0, "d": 10.0}
	]
	minimap.set_data(sim.player_pos, sim.yaw, container_boxes, dots)


var boss_hp_max: float = 0.0


func _reset_boss_tint(boss_node: Node3D) -> void:
	await get_tree().create_timer(0.5).timeout
	if is_instance_valid(boss_node):
		Models.tint(boss_node, Color.WHITE)


func _start_hp_pulse(fill: ColorRect, base_color: Color) -> void:
	if _hp_pulse_tween and is_instance_valid(_hp_pulse_tween):
		_hp_pulse_tween.kill()
	_hp_pulse_tween = create_tween()
	_hp_pulse_tween.set_loops()
	_hp_pulse_tween.tween_property(fill, "modulate:a", 0.5, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_hp_pulse_tween.tween_property(fill, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _stop_hp_pulse(fill: ColorRect, base_color: Color) -> void:
	if _hp_pulse_tween and is_instance_valid(_hp_pulse_tween):
		_hp_pulse_tween.kill()
		_hp_pulse_tween = null
	fill.modulate = Color(1.0, 1.0, 1.0, 1.0)


func _flash_hp_green(fill: ColorRect, base_color: Color) -> void:
	var original_color: Color = fill.color
	fill.color = Color("#58c46a")
	var tween := create_tween()
	tween.tween_property(fill, "color", original_color, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _play_spawn_effect(node: Node3D, e: Dictionary) -> void:
	var pos: Vector3 = node.global_position
	Fx3d.ring(self, pos, Color("#00ffff"), 2.0)
	Fx3d.burst(self, pos, Color("#00ffff"), 6)
	Sfx.play(self, "pluck", -10.0)
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(node, meshes)
	for mesh in meshes:
		mesh.set("modulate", Color(1.0, 1.0, 1.0, 0.0))
		var tween := create_tween()
		if tween:
			tween.tween_method(Callable(mesh, "_set_modulate_alpha").bind(mesh), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _set_modulate_alpha(mesh: MeshInstance3D, alpha: float) -> void:
	mesh.set("modulate", Color(1.0, 1.0, 1.0, alpha))


func _collect_meshes(node: Node, meshes: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		meshes.append(node)
	for child in node.get_children():
		_collect_meshes(child, meshes)


func _dissolve_enemy(node: Node3D) -> void:
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(node, meshes)
	for mesh in meshes:
		var tween := create_tween()
		tween.set_parallel()
		tween.tween_property(mesh, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(mesh, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var pos: Vector3 = node.global_position
	Fx3d.burst(self, pos, Color("#ffffff"), 8)
	await get_tree().create_timer(0.3).timeout
	if is_instance_valid(node):
		node.queue_free()


func _weakpoint_ring(pos: Vector3) -> void:
	Fx3d.ring(self, pos, Color("#ffffff"), 5.0)


func _reset_boss_arena() -> void:
	if _boss_fog_active:
		_boss_fog_active = false
		if _world_env and _world_env.environment:
			_world_env.environment.fog_density = 0.025
			_world_env.environment.fog_light_color = Color("#0a0f1a")
	if _boss_light_tween and is_instance_valid(_boss_light_tween):
		_boss_light_tween.kill()
		_boss_light_tween = null
	for i in _neon_lights.size():
		var light: OmniLight3D = _neon_lights[i]
		var original_color: Color = Color("#00ffff") if i % 2 == 0 else Color("#ff00ff")
		var tween := create_tween()
		tween.tween_property(light, "light_color", original_color, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
