extends Node3D

const Sim = preload("res://scripts/sim.gd")
const Bot = preload("res://scripts/bot.gd")
const Models = preload("res://kit/models.gd")
const World = preload("res://kit/world.gd")
const ChaseCam = preload("res://kit/chase_cam.gd")
const Input3D = preload("res://kit/input3d.gd")
const Hud = preload("res://kit/hud.gd")
const Fx3d = preload("res://kit/fx3d.gd")
const Sfx = preload("res://kit/sfx.gd")
const Save = preload("res://kit/save.gd")
const Ui = preload("res://kit/ui.gd")

var sim: Sim
var camera_rig: ChaseCam
var input: Input3D
var hud: Hud

var selected_tool: String = "road"
var cursor_pos: Vector2i = Vector2i(-1, -1)
var cursor_can_place: bool = false
var cursor_mesh: MeshInstance3D
var city_root: Node3D
var last_version: int = -1

var toolbar_buttons: Array[Button] = []
var hud_bars: Dictionary = {}
var hud_texts: Dictionary = {}
var pause_button: Button
var tutorial_overlay: Control
var tutorial_arrow: Sprite3D
var tutorial_step: int = 0
var tutorial_done: bool = false

var time_of_day: float = 0.0
var day_night_cycle: float = 60.0
var grid_lines: Node3D
var show_grid: bool = true

var income_flash_timer: float = 0.0
var last_income: float = 0.0
var float_text_timer: float = 0.0

var colorblind_mode: bool = false
var balance_data: Dictionary = {}

var is_menu_open: bool = false
var prev_sim_status: String = ""

func _ready() -> void:
	randomize()
	
	# Load balance data
	balance_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	
	World.build(self, "tag", {"sun_energy": 1.2, "ambient": 0.4})
	
	camera_rig = ChaseCam.new()
	camera_rig.mode = "orbit"
	camera_rig.distance = 35.0
	camera_rig.orbit_pitch = 1.1
	add_child(camera_rig)
	
	input = Input3D.new(self)
	
	hud = Hud.new()
	add_child(hud)
	
	city_root = Node3D.new()
	city_root.name = "CityRoot"
	add_child(city_root)
	
	grid_lines = Node3D.new()
	grid_lines.name = "GridLines"
	add_child(grid_lines)
	
	_build_cursor()
	_build_ui()
	_build_hud()
	
	colorblind_mode = Save.read("colorblind", false)
	_apply_colorblind_mode()
	
	var saved_state: Dictionary = Save.read("game_state", {})
	if not saved_state.is_empty():
		_show_main_menu(true)
	else:
		_show_main_menu(false)

func _build_cursor() -> void:
	cursor_mesh = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(1.9, 0.1, 1.9)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color.GREEN
	cursor_mesh.mesh = box
	cursor_mesh.material_override = mat
	cursor_mesh.visible = false
	add_child(cursor_mesh)

func _build_ui() -> void:
	var toolbar: HBoxContainer = HBoxContainer.new()
	toolbar.name = "Toolbar"
	toolbar.anchors_preset = Control.PRESET_BOTTOM_WIDE
	toolbar.offset_bottom = 20
	toolbar.offset_left = 20
	toolbar.offset_right = 20
	toolbar.add_theme_constant_override("separation", 8)
	add_child(toolbar)
	
	var tool_order: Array = balance_data.order if balance_data else ["road", "house", "shop", "tower", "park", "fountain", "remove"]
	
	for i in range(tool_order.size()):
		var tool: String = tool_order[i]
		var btn: Button = Button.new()
		btn.name = "Tool_" + tool
		btn.custom_minimum_size = Vector2(64, 64)
		btn.tooltip_text = _get_tooltip(tool)
		
		var icon: TextureRect = TextureRect.new()
		icon.custom_minimum_size = Vector2(48, 48)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		btn.add_child(icon)
		
		var shortcut_label: Label = Label.new()
		shortcut_label.text = str((i + 1) % 10)
		shortcut_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		shortcut_label.anchors_preset = Control.PRESET_TOP_RIGHT
		shortcut_label.offset_top = -2
		shortcut_label.offset_right = -2
		shortcut_label.add_theme_font_size_override("font_size", 18)
		btn.add_child(shortcut_label)
		
		btn.pressed.connect(_on_tool_selected.bind(tool))
		btn.mouse_entered.connect(_on_tool_hover.bind(tool, true))
		btn.mouse_exited.connect(_on_tool_hover.bind(tool, false))
		
		toolbar.add_child(btn)
		toolbar_buttons.append(btn)
	
	var undo_btn: Button = Button.new()
	undo_btn.name = "Tool_undo"
	undo_btn.custom_minimum_size = Vector2(64, 64)
	undo_btn.tooltip_text = "Rückgängig (0/Backspace)"
	var undo_icon: TextureRect = TextureRect.new()
	undo_icon.custom_minimum_size = Vector2(48, 48)
	undo_btn.add_child(undo_icon)
	undo_btn.pressed.connect(_on_undo)
	toolbar.add_child(undo_btn)
	toolbar_buttons.append(undo_btn)
	
	_update_toolbar_icons()

func _get_tooltip(tool: String) -> String:
	if not sim:
		var tc: Dictionary = balance_data.types.get(tool, {})
		var name: String = tc.get("name", tool)
		var cost: int = tc.get("cost", 0)
		var pop: int = tc.get("pop", 0)
		var income: int = tc.get("income", 0)
		var bonus: int = tc.get("bonus", 0)
		var needs_road: bool = tc.get("needs_road", false)
		
		var txt: String = "%s\nKosten: %d" % [name, cost]
		if pop > 0:
			txt += "\nEinwohner: +%d" % pop
		if income > 0:
			txt += "\nEinkommen: %d $/s" % income
		if bonus > 0:
			txt += "\nBonus: +%d Einwohner in Umgebung" % bonus
		if needs_road:
			txt += "\nBenötigt Straßenanschluss"
		return txt
	
	var tc: Dictionary = sim.cfg.types.get(tool, {})
	var name: String = tc.get("name", tool)
	var cost: int = tc.get("cost", 0)
	var pop: int = tc.get("pop", 0)
	var income: int = tc.get("income", 0)
	var bonus: int = tc.get("bonus", 0)
	var needs_road: bool = tc.get("needs_road", false)
	
	var txt: String = "%s\nKosten: %d" % [name, cost]
	if pop > 0:
		txt += "\nEinwohner: +%d" % pop
	if income > 0:
		txt += "\nEinkommen: %d $/s (bei %d Ew.)" % [income, sim.cfg.jobs_pop]
	if bonus > 0:
		txt += "\nBonus: +%d Einwohner in Umgebung" % bonus
	if needs_road:
		txt += "\nBenötigt Straßenanschluss"
	return txt

func _on_tool_hover(tool: String, entered: bool) -> void:
	if entered:
		hud.add_hint(_get_tooltip(tool))
	else:
		hud.add_hint("")

func _on_tool_selected(tool: String) -> void:
	selected_tool = tool
	_update_toolbar_icons()

func _on_undo() -> void:
	if sim and sim.undo():
		Sfx.play(self, "back", -6)
		Fx3d.ring(self, Vector3(cursor_pos.x * sim.cfg.cell, 0.5, cursor_pos.y * sim.cfg.cell), Color.YELLOW, 0.5)
		_rebuild_city()

func _update_toolbar_icons() -> void:
	if not sim:
		return
	
	for i in range(toolbar_buttons.size()):
		var btn: Button = toolbar_buttons[i]
		if i >= sim.cfg.order.size() + 1:
			break
		
		var tool: String = sim.cfg.order[i] if i < sim.cfg.order.size() else "undo"
		var tc: Dictionary = sim.cfg.types.get(tool, {})
		var model_name: String = tc.get("model", "")
		
		var icon: TextureRect = btn.get_child(0) as TextureRect
		if model_name != "" and tool != "remove" and tool != "undo":
			icon.texture = null
		elif tool == "remove":
			icon.texture = null
		elif tool == "undo":
			icon.texture = null
		
		var is_selected: bool = (tool == selected_tool)
		btn.modulate = Color.WHITE if not is_selected else Color.YELLOW
		
		if tool == "remove" and sim.cfg.get("no_demolish", false):
			btn.disabled = true
			btn.modulate = Color.GRAY
		else:
			btn.disabled = false

func _build_hud() -> void:
	var pop_bar: ProgressBar = ProgressBar.new()
	pop_bar.name = "PopBar"
	pop_bar.min_value = 0
	pop_bar.max_value = 100
	pop_bar.value = 0
	pop_bar.custom_minimum_size = Vector2(200, 24)
	pop_bar.anchors_preset = Control.PRESET_TOP_LEFT
	pop_bar.offset_top = 20
	pop_bar.offset_left = 20
	var pop_bar_style: StyleBoxFlat = StyleBoxFlat.new()
	pop_bar_style.bg_color = Color(0.1, 0.1, 0.1, 0.8)
	if colorblind_mode:
		pop_bar_style.bg_color = Color(0.2, 0.5, 1.0)
	else:
		pop_bar_style.bg_color = Color(0.35, 0.77, 0.42)
	pop_bar.add_theme_stylebox_override("progress", pop_bar_style)
	add_child(pop_bar)
	hud_bars["pop"] = pop_bar
	
	var money_label: Label = Label.new()
	money_label.name = "MoneyLabel"
	money_label.text = "Geld: 300 | $/s: 0.0"
	money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	money_label.anchors_preset = Control.PRESET_TOP_LEFT
	money_label.offset_top = 50
	money_label.offset_left = 20
	money_label.add_theme_font_size_override("font_size", 20)
	add_child(money_label)
	hud_texts["money"] = money_label
	
	var pop_label: Label = Label.new()
	pop_label.name = "PopLabel"
	pop_label.text = "Einwohner: 0 / 80"
	pop_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	pop_label.anchors_preset = Control.PRESET_TOP_LEFT
	pop_label.offset_top = 80
	pop_label.offset_left = 20
	pop_label.add_theme_font_size_override("font_size", 20)
	add_child(pop_label)
	hud_texts["pop"] = pop_label
	
	var pop_rate_label: Label = Label.new()
	pop_rate_label.name = "PopRateLabel"
	pop_rate_label.text = "+0.0 Ew./s"
	pop_rate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	pop_rate_label.anchors_preset = Control.PRESET_TOP_LEFT
	pop_rate_label.offset_top = 110
	pop_rate_label.offset_left = 20
	pop_rate_label.add_theme_font_size_override("font_size", 18)
	pop_rate_label.modulate = Color(0.35, 0.77, 0.42)
	add_child(pop_rate_label)
	hud_texts["pop_rate"] = pop_rate_label
	
	var time_label: Label = Label.new()
	time_label.name = "TimeLabel"
	time_label.text = "Zeit: 0 / 600s"
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	time_label.anchors_preset = Control.PRESET_TOP_LEFT
	time_label.offset_top = 135
	time_label.offset_left = 20
	time_label.add_theme_font_size_override("font_size", 20)
	add_child(time_label)
	hud_texts["time"] = time_label
	
	var diff_label: Label = Label.new()
	diff_label.name = "DiffLabel"
	diff_label.text = "Schwierigkeit: Normal"
	diff_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	diff_label.anchors_preset = Control.PRESET_TOP_LEFT
	diff_label.offset_top = 160
	diff_label.offset_left = 20
	diff_label.add_theme_font_size_override("font_size", 18)
	add_child(diff_label)
	hud_texts["diff"] = diff_label
	
	pause_button = Button.new()
	pause_button.text = "II"
	pause_button.custom_minimum_size = Vector2(64, 64)
	pause_button.add_theme_font_size_override("font_size", 24)
	pause_button.anchors_preset = Control.PRESET_TOP_LEFT
	pause_button.offset_top = 200
	pause_button.offset_left = 20
	pause_button.pressed.connect(_on_pause)
	add_child(pause_button)

func _show_main_menu(with_continue: bool) -> void:
	is_menu_open = true
	var column: VBoxContainer = Ui.screen(self, "Stadtbau")
	column.size = Vector2(500, 600)
	column.add_theme_constant_override("separation", 10)
	
	if with_continue:
		var btn: Button = Ui.menu_button(column, "Fortsetzen")
		btn.custom_minimum_size = Vector2(500, 64)
		btn.pressed.connect(_start_game.bind(true))
	
	var btn_start: Button = Ui.menu_button(column, "Start")
	btn_start.custom_minimum_size = Vector2(500, 64)
	btn_start.pressed.connect(_start_new_game.bind("normal"))
	
	var btn_new: Button = Ui.menu_button(column, "Neues Spiel")
	btn_new.custom_minimum_size = Vector2(500, 64)
	btn_new.pressed.connect(_show_difficulty_menu)
	
	var btn_settings: Button = Ui.menu_button(column, "Einstellungen")
	btn_settings.custom_minimum_size = Vector2(500, 64)
	btn_settings.pressed.connect(_show_settings)
	
	var btn_export: Button = Ui.menu_button(column, "Bestzeiten exportieren")
	btn_export.custom_minimum_size = Vector2(500, 64)
	btn_export.pressed.connect(_export_best_times)
	
	var btn_quit: Button = Ui.menu_button(column, "Beenden", "red")
	btn_quit.custom_minimum_size = Vector2(500, 64)
	btn_quit.pressed.connect(_quit_game)
	
	column.get_meta("screen").tree_exiting.connect(_on_menu_closed)

func _show_difficulty_menu() -> void:
	is_menu_open = true
	var column: VBoxContainer = Ui.screen(self, "Schwierigkeit")
	column.size = Vector2(500, 650)
	column.add_theme_constant_override("separation", 8)
	
	for diff_name in ["easy", "normal", "hard", "speedrun", "sparfuchs", "no_demolish"]:
		var diff_cfg: Dictionary = balance_data.difficulties[diff_name] if balance_data else {}
		var desc: String = "%s: Start $%d, Ziel %d Ew., %ds" % [diff_name.capitalize(), diff_cfg.get("money", 0), diff_cfg.get("pop_goal", 0), diff_cfg.get("time_limit", 0)]
		var btn: Button = Ui.menu_button(column, desc)
		btn.custom_minimum_size = Vector2(500, 64)
		btn.add_theme_font_size_override("font_size", 18)
		btn.pressed.connect(_start_new_game.bind(diff_name))
	
	var btn_back: Button = Ui.menu_button(column, "Zurück")
	btn_back.custom_minimum_size = Vector2(500, 64)
	btn_back.add_theme_font_size_override("font_size", 18)
	btn_back.pressed.connect(_show_main_menu.bind(false))
	
	column.get_meta("screen").tree_exiting.connect(_on_menu_closed)

func _show_settings() -> void:
	is_menu_open = true
	var column: VBoxContainer = Ui.screen(self, "Einstellungen")
	column.size = Vector2(500, 400)
	column.add_theme_constant_override("separation", 12)
	
	var cb_text: String = "Farbenblind-Modus: %s" % ["Ein" if colorblind_mode else "Aus"]
	var btn_cb: Button = Ui.menu_button(column, cb_text)
	btn_cb.custom_minimum_size = Vector2(500, 64)
	btn_cb.add_theme_font_size_override("font_size", 18)
	btn_cb.pressed.connect(_toggle_colorblind)
	
	var btn_back: Button = Ui.menu_button(column, "Zurück")
	btn_back.custom_minimum_size = Vector2(500, 64)
	btn_back.add_theme_font_size_override("font_size", 18)
	btn_back.pressed.connect(_show_main_menu.bind(false))
	
	column.get_meta("screen").tree_exiting.connect(_on_menu_closed)

func _toggle_colorblind() -> void:
	colorblind_mode = not colorblind_mode
	Save.store("colorblind", colorblind_mode)
	_apply_colorblind_mode()
	_show_settings()

func _apply_colorblind_mode() -> void:
	if hud_bars.has("pop"):
		var bar: ProgressBar = hud_bars["pop"]
		var theme: Theme = bar.theme.duplicate() if bar.theme else Theme.new()
		var style: StyleBoxFlat = theme.get_stylebox("progress", "ProgressBar").duplicate() if theme.get_stylebox("progress", "ProgressBar") else StyleBoxFlat.new()
		style.bg_color = Color(0.2, 0.5, 1.0)
		theme.set_stylebox("progress", "ProgressBar", style)
		bar.theme = theme
	
	if hud_texts.has("pop_rate"):
		hud_texts["pop_rate"].modulate = Color(0.2, 0.5, 1.0)

func _export_best_times() -> void:
	var times: Dictionary = Save.read("best_times", {})
	var text: String = ""
	for diff in ["easy", "normal", "hard", "speedrun", "sparfuchs", "no_demolish"]:
		if times.has(diff):
			text += "%s: %ds, " % [diff.capitalize(), times[diff]]
	if text != "":
		text = text.left(text.length() - 2)
	DisplayServer.clipboard_set(text)
	hud.toast("Bestzeiten kopiert: %s" % text, 3.0)

func _start_new_game(difficulty: String) -> void:
	# Close any open menus
	for child in get_children():
		if child is CanvasLayer and child.layer == 10:
			child.queue_free()
	
	is_menu_open = false
	
	var cfg: Dictionary = balance_data.duplicate(true)
	cfg.difficulty = difficulty
	
	sim = Sim.new(cfg)
	
	_rebuild_city()
	last_version = -1
	
	_update_hud()
	_update_toolbar_icons()
	
	tutorial_step = 0
	tutorial_done = Save.read("tutorial_done", false)
	if not tutorial_done:
		_show_tutorial_step(0)
	
	camera_rig.distance = 35.0
	camera_rig.orbit_pitch = 1.1
	var tween: Tween = create_tween()
	tween.tween_property(camera_rig, "distance", 22.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(camera_rig, "orbit_pitch", 0.95, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	Sfx.play(self, "confirm")

func _start_game(continue_save: bool) -> void:
	# Close any open menus
	for child in get_children():
		if child is CanvasLayer and child.layer == 10:
			child.queue_free()
	
	is_menu_open = false
	
	if continue_save:
		var saved: Dictionary = Save.read("game_state", {})
		if not saved.is_empty():
			var cfg: Dictionary = balance_data.duplicate(true)
			cfg.difficulty = saved.difficulty
			sim = Sim.new(cfg)
			sim.load_state(saved)
			_rebuild_city()
			last_version = -1
			_update_hud()
			_update_toolbar_icons()
	
	Sfx.play(self, "confirm")

func _quit_game() -> void:
	get_tree().quit()

func _on_pause() -> void:
	if not sim or sim.status != "playing":
		return
	
	_show_pause_menu()

func _show_pause_menu() -> void:
	is_menu_open = true
	var column: VBoxContainer = Ui.screen(self, "Pause")
	column.size = Vector2(500, 550)
	column.add_theme_constant_override("separation", 10)
	
	var btn_resume: Button = Ui.menu_button(column, "Weiter")
	btn_resume.custom_minimum_size = Vector2(500, 64)
	btn_resume.add_theme_font_size_override("font_size", 18)
	btn_resume.pressed.connect(_resume_game)
	
	var btn_stats: Button = Ui.menu_button(column, "Statistiken")
	btn_stats.custom_minimum_size = Vector2(500, 64)
	btn_stats.add_theme_font_size_override("font_size", 18)
	btn_stats.pressed.connect(_show_statistics)
	
	var btn_grid: Button = Ui.menu_button(column, "Gitternetz: %s" % ["Ein" if show_grid else "Aus"])
	btn_grid.custom_minimum_size = Vector2(500, 64)
	btn_grid.add_theme_font_size_override("font_size", 18)
	btn_grid.pressed.connect(_toggle_grid)
	
	var btn_save: Button = Ui.menu_button(column, "Speichern & Beenden")
	btn_save.custom_minimum_size = Vector2(500, 64)
	btn_save.add_theme_font_size_override("font_size", 18)
	btn_save.pressed.connect(_save_and_quit)
	
	var btn_menu: Button = Ui.menu_button(column, "Hauptmenü")
	btn_menu.custom_minimum_size = Vector2(500, 64)
	btn_menu.add_theme_font_size_override("font_size", 18)
	btn_menu.pressed.connect(_return_to_menu)
	
	column.get_meta("screen").tree_exiting.connect(_on_menu_closed)

func _resume_game() -> void:
	Sfx.play(self, "back")
	# Close pause menu
	for child in get_children():
		if child is CanvasLayer and child.layer == 10:
			child.queue_free()
			break

func _show_statistics() -> void:
	if not sim:
		return
	
	is_menu_open = true
	var stats: Dictionary = _calculate_statistics()
	
	var column: VBoxContainer = Ui.screen(self, "Statistiken")
	column.size = Vector2(500, 750)
	column.add_theme_constant_override("separation", 8)
	
	var lines: Array[String] = [
		"--- Einwohner/s (gesamt): %.1f ---" % stats.pop_per_sec,
		"  Häuser: %.1f Ew./s (%d Stk.)" % [stats.house_pop_per_sec, stats.houses],
		"  Türme: %.1f Ew./s (%d Stk.)" % [stats.tower_pop_per_sec, stats.towers],
		"",
		"--- Einkommen/s (gesamt): %.1f ---" % stats.income_per_sec,
		"  Läden: %.1f $/s (%d Stk.)" % [stats.shop_income_per_sec, stats.shops],
		"",
		"Häuser: %d" % stats.houses,
		"Läden: %d" % stats.shops,
		"Türme: %d" % stats.towers,
		"Parks: %d" % stats.parks,
		"Brunnen: %d" % stats.fountains,
		"Straßenlänge: %d" % stats.road_length,
		"Bonus-Abdeckung: %.0f%%" % stats.bonus_coverage,
		"Längste Straße: %d" % stats.longest_road,
		"Endgeld: %.0f" % sim.money
	]
	
	for line in lines:
		var l: Label = Ui.label(column, line, Vector2.ZERO, 18)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		if line.begins_with("---"):
			l.add_theme_color_override("font_color", Color.YELLOW)
		elif line.begins_with("  "):
			l.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	
	var btn_back: Button = Ui.menu_button(column, "Zurück")
	btn_back.custom_minimum_size = Vector2(500, 64)
	btn_back.add_theme_font_size_override("font_size", 18)
	btn_back.pressed.connect(_show_pause_menu)
	
	column.get_meta("screen").tree_exiting.connect(_on_menu_closed)

func _calculate_statistics() -> Dictionary:
	var g: int = sim.cfg.grid
	var houses: int = 0
	var shops: int = 0
	var towers: int = 0
	var parks: int = 0
	var fountains: int = 0
	var road_length: int = 0
	var bonus_cells: int = 0
	var total_cells: int = 0
	var longest_road: int = 0
	
	var pop_per_sec: float = 0.0
	var income_per_sec: float = 0.0
	
	# Per-building-type breakdown
	var house_pop_per_sec: float = 0.0
	var tower_pop_per_sec: float = 0.0
	var shop_income_per_sec: float = 0.0
	
	for x in range(g):
		for z in range(g):
			var typ: String = sim.grid[x][z]
			if typ == "":
				continue
			
			var tc: Dictionary = sim.cfg.types[typ]
			
			match typ:
				"house":
					houses += 1
					var bonus: int = 0
					for dx in [-1, 0, 1]:
						for dz in [-1, 0, 1]:
							var nx: int = x + dx
							var nz: int = z + dz
							if nx >= 0 and nx < g and nz >= 0 and nz < g:
								var nt: String = sim.grid[nx][nz]
								if nt == "park":
									bonus += 2
								elif nt == "fountain":
									bonus += 3
					var base_pop: float = tc.pop
					var effective_pop: float = base_pop * (1.0 + bonus * 0.1)
					house_pop_per_sec += effective_pop
					pop_per_sec += effective_pop
				"shop":
					shops += 1
					var bonus: int = 0
					for dx in [-1, 0, 1]:
						for dz in [-1, 0, 1]:
							var nx: int = x + dx
							var nz: int = z + dz
							if nx >= 0 and nx < g and nz >= 0 and nz < g:
								var nt: String = sim.grid[nx][nz]
								if nt == "park":
									bonus += 2
								elif nt == "fountain":
									bonus += 3
					var effective_jobs: int = sim.cfg.jobs_pop + bonus
					var efficiency: float = min(1.0, sim.score / float(effective_jobs)) if effective_jobs > 0 else 0.0
					var income: float = tc.income * efficiency * sim.cfg.income_mult
					shop_income_per_sec += income
					income_per_sec += income
				"tower":
					towers += 1
					var bonus: int = 0
					for dx in [-1, 0, 1]:
						for dz in [-1, 0, 1]:
							var nx: int = x + dx
							var nz: int = z + dz
							if nx >= 0 and nx < g and nz >= 0 and nz < g:
								var nt: String = sim.grid[nx][nz]
								if nt == "park":
									bonus += 2
								elif nt == "fountain":
									bonus += 3
					var base_pop: float = tc.pop
					var effective_pop: float = base_pop * (1.0 + bonus * 0.1)
					tower_pop_per_sec += effective_pop
					pop_per_sec += effective_pop
				"park":
					parks += 1
				"fountain":
					fountains += 1
				"road":
					road_length += 1
	
	for x in range(g):
		for z in range(g):
			if sim.grid[x][z] != "":
				total_cells += 1
				var has_bonus: bool = false
				for dx in [-1, 0, 1]:
					for dz in [-1, 0, 1]:
						var nx: int = x + dx
						var nz: int = z + dz
						if nx >= 0 and nx < g and nz >= 0 and nz < g:
							var nt: String = sim.grid[nx][nz]
							if nt == "park" or nt == "fountain":
								has_bonus = true
				if has_bonus:
					bonus_cells += 1
	
	var visited: Array = []
	for x in range(g):
		visited.append([])
		for z in range(g):
			visited[x].append(false)
	
	for x in range(g):
		for z in range(g):
			if sim.grid[x][z] == "road" and not visited[x][z]:
				var length: int = _flood_fill_road(x, z, visited)
				if length > longest_road:
					longest_road = length
	
	var bonus_coverage: float = (bonus_cells / float(total_cells) * 100.0) if total_cells > 0 else 0.0
	
	return {
		"pop_per_sec": pop_per_sec,
		"income_per_sec": income_per_sec,
		"house_pop_per_sec": house_pop_per_sec,
		"tower_pop_per_sec": tower_pop_per_sec,
		"shop_income_per_sec": shop_income_per_sec,
		"houses": houses,
		"shops": shops,
		"towers": towers,
		"parks": parks,
		"fountains": fountains,
		"road_length": road_length,
		"bonus_coverage": bonus_coverage,
		"longest_road": longest_road
	}

func _flood_fill_road(x: int, z: int, visited: Array) -> int:
	var g: int = sim.cfg.grid
	var stack: Array[Vector2i] = [Vector2i(x, z)]
	var count: int = 0
	
	while stack.size() > 0:
		var pos: Vector2i = stack.pop_back()
		if pos.x < 0 or pos.x >= g or pos.y < 0 or pos.y >= g:
			continue
		if visited[pos.x][pos.y]:
			continue
		if sim.grid[pos.x][pos.y] != "road":
			continue
		
		visited[pos.x][pos.y] = true
		count += 1
		
		stack.append(Vector2i(pos.x - 1, pos.y))
		stack.append(Vector2i(pos.x + 1, pos.y))
		stack.append(Vector2i(pos.x, pos.y - 1))
		stack.append(Vector2i(pos.x, pos.y + 1))
	
	return count

func _toggle_grid() -> void:
	show_grid = not show_grid
	_update_grid_visibility()
	_show_pause_menu()

func _update_grid_visibility() -> void:
	for child in grid_lines.get_children():
		child.queue_free()
	
	if not show_grid:
		return
	
	var g: int = sim.cfg.grid
	var cell: float = sim.cfg.cell
	var half: float = g * cell * 0.5
	
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.unshaded = true
	mat.albedo_color = Color(1, 1, 1, 0.15)
	
	for i in range(g + 1):
		var line: MeshInstance3D = MeshInstance3D.new()
		var prim: PlaneMesh = PlaneMesh.new()
		prim.size = Vector2(g * cell, 0.02)
		line.mesh = prim
		line.material_override = mat
		line.position = Vector3(i * cell - half, 0.01, -half)
		line.rotation.x = -PI / 2
		grid_lines.add_child(line)
	
	for i in range(g + 1):
		var line: MeshInstance3D = MeshInstance3D.new()
		var prim: PlaneMesh = PlaneMesh.new()
		prim.size = Vector2(g * cell, 0.02)
		line.mesh = prim
		line.material_override = mat
		line.position = Vector3(-half, 0.01, i * cell - half)
		line.rotation.x = -PI / 2
		grid_lines.add_child(line)

func _save_and_quit() -> void:
	if sim:
		var state: Dictionary = sim.get_state()
		Save.store("game_state", state)
	get_tree().quit()

func _return_to_menu() -> void:
	# Close any open menus
	for child in get_children():
		if child is CanvasLayer and child.layer == 10:
			child.queue_free()
	is_menu_open = false
	_show_main_menu(false)

func _on_menu_closed() -> void:
	is_menu_open = false

func _show_tutorial_step(step_idx: int) -> void:
	if tutorial_overlay:
		tutorial_overlay.queue_free()
	if tutorial_arrow:
		tutorial_arrow.queue_free()
	
	if step_idx >= sim.cfg.tutorial_steps.size():
		tutorial_done = true
		Save.store("tutorial_done", true)
		_show_hud(true)
		return
	
	var step: Dictionary = sim.cfg.tutorial_steps[step_idx]
	
	_show_hud(false)
	
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	
	tutorial_overlay = Control.new()
	tutorial_overlay.anchors_preset = Control.PRESET_FULL_RECT
	tutorial_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(tutorial_overlay)
	
	var panel: Panel = Panel.new()
	panel.anchors_preset = Control.PRESET_BOTTOM_WIDE
	panel.offset_bottom = 180
	panel.offset_left = 100
	panel.offset_right = -100
	panel.custom_minimum_size = Vector2(0, 140)
	tutorial_overlay.add_child(panel)
	
	var label: Label = Label.new()
	label.text = step.text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.anchors_preset = Control.PRESET_FULL_RECT
	label.add_theme_font_size_override("font_size", 24)
	panel.add_child(label)
	
	var skip_btn: Button = Button.new()
	skip_btn.text = "Tutorial überspringen"
	skip_btn.anchors_preset = Control.PRESET_BOTTOM_RIGHT
	skip_btn.offset_bottom = 20
	skip_btn.offset_right = 20
	skip_btn.custom_minimum_size = Vector2(200, 56)
	skip_btn.add_theme_font_size_override("font_size", 18)
	skip_btn.pressed.connect(_skip_tutorial)
	tutorial_overlay.add_child(skip_btn)
	
	var target_cell: Vector2i = Vector2i(step.target_cell[0], step.target_cell[1])
	var world_pos: Vector3 = Vector3(target_cell.x * sim.cfg.cell - (sim.cfg.grid * sim.cfg.cell * 0.5), 5.0, target_cell.y * sim.cfg.cell - (sim.cfg.grid * sim.cfg.cell * 0.5))
	
	tutorial_arrow = Sprite3D.new()
	tutorial_arrow.texture = null
	tutorial_arrow.position = world_pos
	tutorial_arrow.scale = Vector3(2, 2, 2)
	tutorial_arrow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(tutorial_arrow)
	
	var tween: Tween = create_tween()
	tween.set_loops()
	tween.tween_property(tutorial_arrow, "position:y", world_pos.y + 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(tutorial_arrow, "modulate:a", 0.5, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _skip_tutorial() -> void:
	tutorial_done = true
	Save.store("tutorial_done", true)
	if tutorial_overlay:
		var layer = tutorial_overlay.get_parent()
		if layer:
			layer.queue_free()
		tutorial_overlay = null
	if tutorial_arrow:
		tutorial_arrow.queue_free()
		tutorial_arrow = null
	_show_hud(true)

func _show_hud(show: bool) -> void:
	for btn in toolbar_buttons:
		btn.visible = show
	pause_button.visible = show
	for key in hud_bars:
		hud_bars[key].visible = show
	for key in hud_texts:
		hud_texts[key].visible = show

func _rebuild_city() -> void:
	for child in city_root.get_children():
		child.queue_free()
	
	var g: int = sim.cfg.grid
	var cell: float = sim.cfg.cell
	var half: float = g * cell * 0.5
	
	for x in range(g):
		for z in range(g):
			var typ: String = sim.grid[x][z]
			if typ == "":
				continue
			
			var tc: Dictionary = sim.cfg.types[typ]
			var model_name: String = tc.model
			
			if typ == "road":
				_build_road_tile(x, z, cell, half)
			elif typ == "house":
				_build_building(x, z, "building-small-" + "abcd"[randi() % 4], cell, half, Color(0.9, 0.7, 0.5))
			elif typ == "shop":
				_build_building(x, z, "building-small-c", cell, half, Color(0.6, 0.7, 0.9))
			elif typ == "tower":
				_build_building(x, z, "building-small-b", cell, half, Color(0.9, 0.8, 0.4))
			elif typ == "park":
				_build_park(x, z, cell, half)
			elif typ == "fountain":
				_build_fountain(x, z, cell, half)
	
	_update_grid_visibility()
	last_version = sim.version

func _build_road_tile(x: int, z: int, cell: float, half: float) -> void:
	var neighbors: Array[Vector2i] = []
	var directions: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
	for dir in directions:
		var nx: int = x + dir.x
		var nz: int = z + dir.y
		if nx >= 0 and nx < sim.cfg.grid and nz >= 0 and nz < sim.cfg.grid:
			if sim.grid[nx][nz] == "road":
				neighbors.append(dir)
	
	var model_name: String = "road-straight"
	var rotation: float = 0.0
	var use_lightposts: bool = false
	
	if neighbors.size() == 0:
		model_name = "road-straight"
		rotation = 0.0
	elif neighbors.size() == 1:
		model_name = "road-straight"
		var n: Vector2i = neighbors[0]
		if n.x != 0:
			rotation = PI / 2
		else:
			rotation = 0.0
	elif neighbors.size() == 2:
		var n1: Vector2i = neighbors[0]
		var n2: Vector2i = neighbors[1]
		if n1.x == -n2.x and n1.y == -n2.y:
			model_name = "road-straight"
			if n1.x != 0:
				rotation = PI / 2
			else:
				rotation = 0.0
			if randf() < 0.3:
				use_lightposts = true
		else:
			model_name = "road-corner"
			if (n1.x == -1 and n2.y == -1) or (n1.y == -1 and n2.x == -1):
				rotation = 0.0
			elif (n1.x == 1 and n2.y == -1) or (n1.y == -1 and n2.x == 1):
				rotation = PI / 2
			elif (n1.x == 1 and n2.y == 1) or (n1.y == 1 and n2.x == 1):
				rotation = PI
			else:
				rotation = -PI / 2
	elif neighbors.size() == 3:
		model_name = "road-split"
		var missing: Vector2i = Vector2i(0, 0)
		var dirs: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
		for dir in dirs:
			var found: bool = false
			for n in neighbors:
				if n.x == dir.x and n.y == dir.y:
					found = true
					break
			if not found:
				missing = dir
				break
		if missing.x == -1:
			rotation = 0.0
		elif missing.x == 1:
			rotation = PI
		elif missing.y == -1:
			rotation = PI / 2
		else:
			rotation = -PI / 2
	else:
		model_name = "road-intersection"
		rotation = 0.0
	
	if use_lightposts:
		model_name = "road-straight-lightposts"
	
	var inst: Node3D = Models.make(model_name, 1.0)
	if inst:
		inst.position = Vector3(x * cell - half, 0.0, z * cell - half)
		inst.rotation.y = rotation
		city_root.add_child(inst)
		
		if not sim.cfg.get("no_demolish", false):
			var area: Area3D = Area3D.new()
			area.name = "RoadArea_%d_%d" % [x, z]
			var col: CollisionShape3D = CollisionShape3D.new()
			var box: BoxShape3D = BoxShape3D.new()
			box.size = Vector3(cell * 0.9, 0.5, cell * 0.9)
			col.shape = box
			area.add_child(col)
			inst.add_child(area)

func _build_building(x: int, z: int, model_name: String, cell: float, half: float, tint_color: Color) -> void:
	var inst: Node3D = Models.make(model_name, 3.0)
	if inst:
		inst.position = Vector3(x * cell - half + cell * 0.5, 0.0, z * cell - half + cell * 0.5)
		Models.tint(inst, tint_color)
		city_root.add_child(inst)
		
		var area: Area3D = Area3D.new()
		area.name = "BuildingArea_%d_%d" % [x, z]
		var col: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(cell * 0.9, 3.0, cell * 0.9)
		col.shape = box
		area.add_child(col)
		inst.add_child(area)

func _build_park(x: int, z: int, cell: float, half: float) -> void:
	var inst: Node3D = Models.make("grass-trees", 1.0)
	if inst:
		inst.position = Vector3(x * cell - half + cell * 0.5, 0.0, z * cell - half + cell * 0.5)
		city_root.add_child(inst)
		
		var area: Area3D = Area3D.new()
		area.name = "ParkArea_%d_%d" % [x, z]
		var col: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(cell * 0.9, 1.0, cell * 0.9)
		col.shape = box
		area.add_child(col)
		inst.add_child(area)

func _build_fountain(x: int, z: int, cell: float, half: float) -> void:
	var inst: Node3D = Models.make("pavement-fountain", 2.0)
	if inst:
		inst.position = Vector3(x * cell - half + cell * 0.5, 0.0, z * cell - half + cell * 0.5)
		city_root.add_child(inst)
		
		var area: Area3D = Area3D.new()
		area.name = "FountainArea_%d_%d" % [x, z]
		var col: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(cell * 0.9, 2.0, cell * 0.9)
		col.shape = box
		area.add_child(col)
		inst.add_child(area)

func _process(delta: float) -> void:
	if not sim:
		return
	
	if sim.status != prev_sim_status:
		if sim.status == "won":
			_on_win()
		elif sim.status == "lost":
			_on_lose()
		prev_sim_status = sim.status
	
	if sim.status == "playing" and not is_menu_open:
		sim.step(delta)
		Bot.act(sim)
		_handle_events()
		_update_cursor()
		_update_hud()
		_update_day_night(delta)
		_emit_building_float_texts(delta)
		_check_income_flash(delta)
	else:
		_update_hud()

func _handle_events() -> void:
	for event in sim.events:
		match event.type:
			"build":
				_on_build(event)
			"remove":
				_on_remove(event)
			"deny":
				_on_deny(event)
			"milestone":
				_on_milestone(event)
			"win":
				_on_win()
			"lose":
				_on_lose()
			"undo":
				_on_undo_event(event)
	sim.events.clear()

func _on_build(event: Dictionary) -> void:
	var pos: Vector2i = event.pos
	var typ: String = event.get("type", "")
	var world_pos: Vector3 = Vector3(pos.x * sim.cfg.cell - (sim.cfg.grid * sim.cfg.cell * 0.5), 1.0, pos.y * sim.cfg.cell - (sim.cfg.grid * sim.cfg.cell * 0.5))
	
	match typ:
		"road":
			Sfx.play(self, "city_placement-a", -3)
			Fx3d.ring(self, world_pos, Color.WHITE, 1.5)
			Fx3d.float_text(self, world_pos, "+Straße", Color.WHITE)
		"house":
			Sfx.play(self, "city_placement-b", -3)
			Fx3d.ring(self, world_pos, Color(0.35, 0.77, 0.42), 1.5)
			Fx3d.float_text(self, world_pos, "+%d Ew." % sim.cfg.types[typ].pop, Color(0.35, 0.77, 0.42))
		"shop":
			Sfx.play(self, "city_placement-b", -3)
			Fx3d.ring(self, world_pos, Color(0.29, 0.56, 0.85), 1.5)
			Fx3d.float_text(self, world_pos, "Laden", Color(0.29, 0.56, 0.85))
		"tower":
			Sfx.play(self, "powerup", -3)
			Sfx.play(self, "city_placement-b", -6)
			Fx3d.ring(self, world_pos, Color(1.0, 0.84, 0.0), 2.0)
			Fx3d.float_text(self, world_pos, "+%d Ew." % sim.cfg.types[typ].pop, Color(1.0, 0.84, 0.0))
		"park":
			Sfx.play(self, "city_placement-a", -3)
			Fx3d.ring(self, world_pos, Color(0.0, 1.0, 1.0), 2.0)
			Fx3d.float_text(self, world_pos, "+Bonus", Color(0.0, 1.0, 1.0))
		"fountain":
			Sfx.play(self, "city_placement-a", -3)
			Fx3d.ring(self, world_pos, Color(0.0, 1.0, 1.0), 2.0)
			Fx3d.float_text(self, world_pos, "+Bonus", Color(0.0, 1.0, 1.0))
	
	if not tutorial_done:
		sim.advance_tutorial(pos)
		if sim.tutorial_step > tutorial_step:
			tutorial_step = sim.tutorial_step
			if tutorial_overlay:
				var layer = tutorial_overlay.get_parent()
				if layer:
					layer.queue_free()
				tutorial_overlay = null
			if tutorial_arrow:
				tutorial_arrow.queue_free()
				tutorial_arrow = null
			if not tutorial_done:
				_show_tutorial_step(tutorial_step)
			else:
				_show_hud(true)
	
	_rebuild_city()

func _on_remove(event: Dictionary) -> void:
	var pos: Vector2i = event.pos
	var world_pos: Vector3 = Vector3(pos.x * sim.cfg.cell - (sim.cfg.grid * sim.cfg.cell * 0.5), 1.0, pos.y * sim.cfg.cell - (sim.cfg.grid * sim.cfg.cell * 0.5))
	
	Sfx.play(self, "city_removal-a", -3)
	Fx3d.ring(self, world_pos, Color.RED, 1.5)
	Fx3d.burst(self, world_pos, Color(0.5, 0.5, 0.5), 10)
	Fx3d.float_text(self, world_pos, "Abriss", Color.RED)
	
	_rebuild_city()

func _on_deny(event: Dictionary) -> void:
	Sfx.play(self, "error", -3)
	hud.toast("Geht nicht: %s" % event.reason, 2.0)
	
	if cursor_mesh.visible:
		var tween: Tween = create_tween()
		tween.tween_property(cursor_mesh, "modulate:r", 1.0, 0.1).set_loops(4, true).set_trans(Tween.TRANS_SINE)

func _on_milestone(event: Dictionary) -> void:
	var count: int = event.count
	var world_center: Vector3 = Vector3(0, 2.0, 0)
	
	hud.toast("+10 Einwohner! (Meilenstein %d)" % count, 2.0)
	Sfx.play(self, "powerup", -3)
	var ring_color: Color = Color(0.35, 0.77, 0.42) if not colorblind_mode else Color(0.2, 0.5, 1.0)
	Fx3d.ring(self, world_center, ring_color, 10.0)
	camera_rig.shake(0.15)

func _on_win() -> void:
	var stats: Dictionary = _calculate_statistics()
	var lines: Array[String] = [
		"Sieg erreicht!",
		"Einwohner: %d" % sim.score,
		"Zeit: %.1fs" % sim.time,
		"Endgeld: %.0f" % sim.money,
		"Häuser: %d" % stats.houses,
		"Läden: %d" % stats.shops,
		"Türme: %d" % stats.towers,
		"Parks: %d" % stats.parks,
		"Brunnen: %d" % stats.fountains,
		"Straßenlänge: %d" % stats.road_length
	]
	
	var best_times: Dictionary = Save.read("best_times", {})
	var diff: String = sim.difficulty
	if not best_times.has(diff) or sim.time < best_times[diff]:
		best_times[diff] = int(sim.time)
		Save.store("best_times", best_times)
		lines.append("Neue Bestzeit!")
	else:
		lines.append("Bestzeit: %ds" % best_times[diff])
	
	var column: VBoxContainer = Ui.screen(self, "Sieg")
	column.size = Vector2(500, 700)
	column.add_theme_constant_override("separation", 8)
	for line in lines:
		var l: Label = Ui.label(column, line, Vector2.ZERO, 20)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	var btn_restart: Button = Ui.menu_button(column, "Neu starten")
	btn_restart.custom_minimum_size = Vector2(500, 64)
	btn_restart.add_theme_font_size_override("font_size", 18)
	btn_restart.pressed.connect(func():
		column.get_meta("screen").queue_free()
		_start_new_game.call(sim.difficulty)
	)
	
	var btn_menu: Button = Ui.menu_button(column, "Hauptmenü")
	btn_menu.custom_minimum_size = Vector2(500, 64)
	btn_menu.add_theme_font_size_override("font_size", 18)
	btn_menu.pressed.connect(func():
		column.get_meta("screen").queue_free()
		_show_main_menu.call(false)
	)
	
	Sfx.play(self, "confirm")
	for i in range(60):
		var colors: Array[Color] = [Color(1.0, 0.84, 0.0), Color(0.35, 0.77, 0.42), Color(0.29, 0.56, 0.85), Color(0.0, 1.0, 1.0)]
		Fx3d.burst(self, Vector3(randf_range(-10, 10), 5.0, randf_range(-10, 10)), colors[randi() % 4], 1)
	
func _on_lose() -> void:
	var column: VBoxContainer = Ui.screen(self, "Niederlage")
	column.size = Vector2(500, 450)
	column.add_theme_constant_override("separation", 10)
	
	var lines: Array[String] = [
		"Zeit abgelaufen!",
		"Einwohner: %d / %d" % [sim.score, sim.cfg.pop_goal],
		"Zeit: %.1fs" % sim.time
	]
	
	for line in lines:
		var l: Label = Ui.label(column, line, Vector2.ZERO, 20)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	var btn_restart: Button = Ui.menu_button(column, "Neu starten")
	btn_restart.custom_minimum_size = Vector2(500, 64)
	btn_restart.add_theme_font_size_override("font_size", 18)
	btn_restart.pressed.connect(func():
		column.get_meta("screen").queue_free()
		_start_new_game.call(sim.difficulty)
	)
	
	var btn_menu: Button = Ui.menu_button(column, "Hauptmenü")
	btn_menu.custom_minimum_size = Vector2(500, 64)
	btn_menu.add_theme_font_size_override("font_size", 18)
	btn_menu.pressed.connect(func():
		column.get_meta("screen").queue_free()
		_show_main_menu.call(false)
	)
	
	Sfx.play(self, "lose")
	Fx3d.ring(self, Vector3(0, 2.0, 0), Color.RED, 10.0)

func _on_undo_event(event: Dictionary) -> void:
	Sfx.play(self, "back", -6)
	Fx3d.ring(self, Vector3(event.pos.x * sim.cfg.cell - (sim.cfg.grid * sim.cfg.cell * 0.5), 1.0, event.pos.y * sim.cfg.cell - (sim.cfg.grid * sim.cfg.cell * 0.5)), Color.YELLOW, 1.0)

func _update_cursor() -> void:
	var ray_origin: Vector3 = camera_rig.global_position
	var ray_dir: Vector3 = -camera_rig.global_transform.basis.z
	var ray_len: float = 100.0
	
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_dir * ray_len)
	query.collision_mask = 1
	var result: Dictionary = space_state.intersect_ray(query)
	
	if result:
		var hit_pos: Vector3 = result.position
		var g: int = sim.cfg.grid
		var cell: float = sim.cfg.cell
		var half: float = g * cell * 0.5
		
		var x: int = int((hit_pos.x + half) / cell)
		var z: int = int((hit_pos.z + half) / cell)
		
		x = clamp(x, 0, g - 1)
		z = clamp(z, 0, g - 1)
		
		cursor_pos = Vector2i(x, z)
		cursor_mesh.position = Vector3(x * cell - half + cell * 0.5, 0.1, z * cell - half + cell * 0.5)
		cursor_mesh.visible = true
		
		cursor_can_place = sim._can_place(cursor_pos, selected_tool) and sim.money >= sim.cfg.types[selected_tool].cost
		if selected_tool == "remove":
			cursor_can_place = sim.grid[x][z] != "" and sim.grid[x][z] != "road" and not sim.cfg.get("no_demolish", false)
		elif selected_tool == "undo":
			cursor_can_place = false
			cursor_mesh.visible = false
		
		if colorblind_mode:
			cursor_mesh.material_override.albedo_color = Color(0.0, 0.5, 1.0) if cursor_can_place else Color(1.0, 0.5, 0.0)
		else:
			cursor_mesh.material_override.albedo_color = Color(0.35, 0.77, 0.42) if cursor_can_place else Color(1.0, 0.2, 0.2)
	else:
		cursor_mesh.visible = false
		cursor_can_place = false

func _update_hud() -> void:
	if not sim:
		return
	
	var pop_bar: ProgressBar = hud_bars["pop"]
	pop_bar.max_value = sim.cfg.pop_goal
	pop_bar.value = sim.score
	
	hud_texts["money"].text = "Geld: %.0f | $/s: %.1f" % [sim.money, sim.income]
	hud_texts["pop"].text = "Einwohner: %d / %d" % [sim.score, sim.cfg.pop_goal]
	
	var pop_per_sec: float = _calculate_pop_per_sec()
	hud_texts["pop_rate"].text = "+%.1f Ew./s" % pop_per_sec
	
	var time_left: float = max(0.0, sim.cfg.time_limit - sim.time)
	hud_texts["time"].text = "Zeit: %.0f / %ds" % [time_left, sim.cfg.time_limit]
	
	hud_texts["diff"].text = "Schwierigkeit: %s" % sim.difficulty.capitalize()
	
	if sim.status == "won" or sim.status == "lost":
		pause_button.disabled = true
	else:
		pause_button.disabled = false

func _calculate_pop_per_sec() -> float:
	var g: int = sim.cfg.grid
	var total_pop: int = sim.score
	var pop_rate: float = 0.0
	
	for x in range(g):
		for z in range(g):
			var typ: String = sim.grid[x][z]
			if typ == "house" or typ == "tower":
				var bonus: int = 0
				for dx in [-1, 0, 1]:
					for dz in [-1, 0, 1]:
						var nx: int = x + dx
						var nz: int = z + dz
						if nx >= 0 and nx < g and nz >= 0 and nz < g:
							var nt: String = sim.grid[nx][nz]
							if nt == "park":
								bonus += 2
							elif nt == "fountain":
								bonus += 3
				var base_pop: int = sim.cfg.types[typ].pop
				pop_rate += base_pop * (1.0 + bonus * 0.1)
	
	return pop_rate

func _update_day_night(delta: float) -> void:
	time_of_day += delta
	var cycle_pos: float = fmod(time_of_day, day_night_cycle) / day_night_cycle
	
	var sun_angle: float = cycle_pos * PI * 2.0 - PI / 2.0
	var sun_dir: Vector3 = Vector3(cos(sun_angle), sin(sun_angle), 0.0).normalized()
	
	var sun: DirectionalLight3D = get_node_or_null("Sun") as DirectionalLight3D
	if not sun:
		sun = DirectionalLight3D.new()
		sun.name = "Sun"
		sun.light_energy = 1.2
		sun.light_color = Color(1.0, 0.95, 0.85)
		sun.shadow_enabled = true
		add_child(sun)
	
	sun.global_rotation = Vector3(-PI / 2, 0, 0).rotated(Vector3(0, 1, 0), atan2(sun_dir.x, sun_dir.z))
	
	var energy: float = 1.2 * max(0.3, sin(sun_angle) * 0.5 + 0.5)
	var ambient: float = 0.4 * max(0.3, sin(sun_angle) * 0.5 + 0.5)
	sun.light_energy = energy
	
	World.build(self, "tag", {"sun_energy": energy, "ambient": ambient})

func _emit_building_float_texts(delta: float) -> void:
	float_text_timer += delta
	if float_text_timer >= 2.0:
		float_text_timer = 0.0
		_do_emit_float_texts()

func _do_emit_float_texts() -> void:
	var g: int = sim.cfg.grid
	var cell: float = sim.cfg.cell
	var half: float = g * cell * 0.5
	var total_pop: int = sim.score
	
	for x in range(g):
		for z in range(g):
			var typ: String = sim.grid[x][z]
			if typ == "":
				continue
			
			var tc: Dictionary = sim.cfg.types[typ]
			var world_pos: Vector3 = Vector3(x * cell - half + cell * 0.5, 3.0, z * cell - half + cell * 0.5)
			
			if typ == "house" or typ == "tower":
				var bonus: int = 0
				for dx in [-1, 0, 1]:
					for dz in [-1, 0, 1]:
						var nx: int = x + dx
						var nz: int = z + dz
						if nx >= 0 and nx < g and nz >= 0 and nz < g:
							var nt: String = sim.grid[nx][nz]
							if nt == "park":
								bonus += 2
							elif nt == "fountain":
								bonus += 3
				
				var base_pop: int = tc.pop
				var effective_pop: float = base_pop * (1.0 + bonus * 0.1)
				
				if effective_pop > 0:
					var pop_color: Color = Color(0.35, 0.77, 0.42) if not colorblind_mode else Color(0.2, 0.5, 1.0)
					Fx3d.float_text(self, world_pos, "+%.1f Ew." % effective_pop, pop_color)
			
			elif typ == "shop":
				var bonus: int = 0
				for dx in [-1, 0, 1]:
					for dz in [-1, 0, 1]:
						var nx: int = x + dx
						var nz: int = z + dz
						if nx >= 0 and nx < g and nz >= 0 and nz < g:
							var nt: String = sim.grid[nx][nz]
							if nt == "park":
								bonus += 2
							elif nt == "fountain":
								bonus += 3
				
				var effective_jobs: int = sim.cfg.jobs_pop + bonus
				var efficiency: float = min(1.0, total_pop / float(effective_jobs)) if effective_jobs > 0 else 0.0
				var income: float = tc.income * efficiency * sim.cfg.income_mult
				
				if income > 0.1:
					Fx3d.float_text(self, world_pos, "+%.1f $/s" % income, Color(0.29, 0.56, 0.85))

func _check_income_flash(delta: float) -> void:
	if sim.income > last_income + 0.1:
		income_flash_timer = 1.0
		hud_texts["money"].modulate = Color(0.35, 0.77, 0.42) if not colorblind_mode else Color(0.2, 0.5, 1.0)
	elif sim.income < last_income - 0.1:
		income_flash_timer = 1.0
		hud_texts["money"].modulate = Color(1.0, 0.2, 0.2)
	
	if income_flash_timer > 0:
		income_flash_timer -= delta
		if income_flash_timer <= 0:
			hud_texts["money"].modulate = Color.WHITE
	
	last_income = sim.income

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo:
			match event.keycode:
				KEY_1: _on_tool_selected("road")
				KEY_2: _on_tool_selected("house")
				KEY_3: _on_tool_selected("shop")
				KEY_4: _on_tool_selected("tower")
				KEY_5: _on_tool_selected("park")
				KEY_6: _on_tool_selected("fountain")
				KEY_7: _on_tool_selected("remove")
				KEY_0, KEY_BACKSPACE: _on_undo()
				KEY_C: _center_camera()
				KEY_ESCAPE: _on_pause()
	
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_on_left_click()
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			_on_right_click()

func _on_left_click() -> void:
	if sim.status != "playing":
		return
	
	if selected_tool == "undo":
		_on_undo()
		return
	
	if selected_tool == "remove":
		if sim.remove(cursor_pos):
			pass
		return
	
	if sim.place(cursor_pos, selected_tool):
		pass

func _on_right_click() -> void:
	if sim.status != "playing":
		return
	
	var typ: String = sim.grid[cursor_pos.x][cursor_pos.y]
	if typ == "house" and selected_tool == "tower":
		var house_cost: int = sim.cfg.types["house"].cost
		var tower_cost: int = sim.cfg.types["tower"].cost
		var diff: int = tower_cost - house_cost
		
		if sim.money >= diff:
			sim.grid[cursor_pos.x][cursor_pos.y] = "tower"
			sim.money -= diff
			sim.version += 1
			sim._recompute()
			Sfx.play(self, "powerup", -3)
			Fx3d.ring(self, Vector3(cursor_pos.x * sim.cfg.cell - (sim.cfg.grid * sim.cfg.cell * 0.5), 1.0, cursor_pos.y * sim.cfg.cell - (sim.cfg.grid * sim.cfg.cell * 0.5)), Color(1.0, 0.84, 0.0), 2.0)
			_rebuild_city()
	elif typ == "road" and selected_tool == "fountain":
		if sim.money >= 30:
			sim.money -= 30
			sim.version += 1
			_rebuild_city()
			Sfx.play(self, "city_placement-a", -3)

func _center_camera() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(camera_rig, "distance", 22.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(camera_rig, "orbit_pitch", 0.95, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(camera_rig, "orbit_target", Vector3(0, 0, 0), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)