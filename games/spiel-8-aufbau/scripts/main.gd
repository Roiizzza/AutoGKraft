extends Node3D
## Darstellung und Eingabe des Stadtbau-Spiels.
## Linksklick baut oder reisst ab, rechte Maustaste ziehen dreht die Ansicht, Mausrad zoomt,
## WASD verschiebt, Esc pausiert. Unten waehlst du das Gebaeude. Handy: Tippen, Knoepfe < > + -.

const Sim = preload("res://scripts/sim.gd")
const Ui = preload("res://kit/ui.gd")
const Sfx = preload("res://kit/sfx.gd")
const Save = preload("res://kit/save.gd")
const World = preload("res://kit/world.gd")
const Models = preload("res://kit/models.gd")
const ChaseCam = preload("res://kit/chase_cam.gd")
const Hud = preload("res://kit/hud.gd")
const Fx3d = preload("res://kit/fx3d.gd")

var config: Dictionary
var sim: Sim
var menu: VBoxContainer
var cam
var hud
var selected := "house"
var autoplay := false
var _tool_buttons := {}
var _cursor: MeshInstance3D
var _cursor_cell := Vector2i(-1, -1)
var _city: Node3D
var _built_version := -1
var _rotating := false
var _clock := 0.0
var _last_pop_toast := 0
var _float_text_timer := 0.0
var _difficulty := "normal"
var _time_of_day := "tag"
var _last_time_switch := 0.0
var _tutorial_step := 0
var _tutorial_active := false
var _prev_income := 0.0
var _income_flash_timer := 0.0
var _income_flash_color: Color = Color("#ffffff")
var _tutorial_highlight: Node3D
var _tutorial_arrow: Node3D
var _tutorial_label: Label
var _tutorial_label_bg: PanelContainer
var _tutorial_skip_btn: Button
var _info_panel: VBoxContainer
var _selected_building: Vector2i = Vector2i(-1, -1)
var _info_labels: Dictionary = {}
var _grid_lines: Node3D
var _show_grid: bool = false
var _tutorial_highlighted_btn: Button = null
var _cam_shake_timer := 0.0
var _cam_shake_intensity := 0.0

func _ready() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	_difficulty = Save.read("difficulty", "normal")
	_apply_difficulty_config(_difficulty)
	sim = Sim.new(config)
	World.build(self, "tag", {"fog_density": 0.0015})
	_build_ground()
	_city = Node3D.new()
	add_child(_city)
	cam = ChaseCam.new()
	add_child(cam)
	cam.mode = "orbit"
	cam.distance = 22.0
	cam.orbit_pitch = 0.95
	_build_cursor()
	hud = Hud.new()
	add_child(hud)
	hud.add_bar("pop", Rect2(24, 24, 320, 24), Color("#58c46a"))
	_add_hud_text_with_bg("money", Vector2(24, 54), 28)
	_add_hud_text_with_bg("pop", Vector2(24, 90), 24)
	_add_hud_text_with_bg("time", Vector2(24, 122), 20)
	_add_hud_text_with_bg("difficulty", Vector2(24, 150), 18)
	var money_child = hud.find_child("money")
	var money_label: Label = money_child as Label
	if money_label:
		money_label.parse_bbcode = true
	hud.add_pause(_pause)
	_build_toolbar()
	_build_view_buttons()
	_build_info_panel()
	_build_grid_lines()
	_show_start()

func _apply_difficulty_config(diff: String) -> void:
	var diff_cfg: Dictionary = config["difficulties"][diff]
	config["money"] = float(diff_cfg["money"])
	config["pop_goal"] = int(diff_cfg["pop_goal"])
	config["time_limit"] = float(diff_cfg["time_limit"])
	config["types"]["shop"]["jobs_pop"] = int(diff_cfg["jobs_pop"])
	config["income_mult"] = float(diff_cfg["income_mult"])
	config["difficulty"] = diff
	_difficulty = diff
	Save.store("difficulty", diff)

func _world(c: Vector2i) -> Vector3:
	var cell := float(config["cell"])
	var half := sim.size() * cell / 2.0
	return Vector3(c.x * cell - half + cell / 2.0, 0.0, c.y * cell - half + cell / 2.0)

func _build_ground() -> void:
	var cell := float(config["cell"])
	for x in sim.size():
		for z in sim.size():
			var tile := Models.make_sized("stadt/grass", Vector3(cell, 0.1, cell))
			Models.tint(tile, Color(0.72, 0.92, 0.6))
			tile.position = _world(Vector2i(x, z)) + Vector3(0, -0.1, 0)
			add_child(tile)
	var base := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(300, 300)
	base.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#4f8a3c")
	base.material_override = mat
	base.position = Vector3(0, -0.12, 0)
	add_child(base)
	_build_sky()

func _build_cursor() -> void:
	_cursor = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(float(config["cell"]), float(config["cell"]))
	_cursor.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.3, 1.0, 0.3, 0.45)
	_cursor.material_override = mat
	_cursor.visible = false
	add_child(_cursor)

func _build_toolbar() -> void:
	var names: Array = config["order"] + ["abriss", "undo"]
	var shortcuts: Array = ["1", "2", "3", "4", "5", "6", "7", "8", "0"]
	var x := 12.0
	for i: int in range(names.size()):
		var key: String = names[i]
		var shortcut: String = shortcuts[i] if i < shortcuts.size() else ""
		var label := "Abriss" if key == "abriss" else ("Undo" if key == "undo" else "%s %d" % [config["types"][key]["name"], int(config["types"][key]["cost"])])
		if shortcut != "":
			label += " [%s]" % shortcut
		var btn_width := 125 if key in ["road", "park"] else (135 if key in ["house", "shop", "fountain"] else (145 if key == "tower" else 110))
		if shortcut != "":
			btn_width += 25
		var color := "blue" if key not in ["abriss", "undo"] else ("red" if key == "abriss" else "yellow")
		var b := Ui.button(hud, label, Rect2(x, 650, btn_width, 56), color)
		b.add_theme_font_size_override("font_size", 18)
		b.tooltip_text = _get_tooltip_for_tool(key)
		if key == "undo":
			b.pressed.connect(_do_undo)
		elif key == "abriss":
			b.pressed.connect(func(): 
				if _difficulty == "kein_abriss":
					Sfx.play(self, "error", -8.0)
					hud.toast("Abriss deaktiviert", 0.6)
				else:
					selected = key
					_refresh_tools())
		else:
			b.pressed.connect(func(): 
				selected = key
				_refresh_tools())
		_tool_buttons[key] = b
		x += float(btn_width) + 4.0
	_refresh_tools()

func _refresh_tools() -> void:
	for key: String in _tool_buttons:
		var base_color: Color = Color(1.25, 1.25, 0.9) if key == selected else Color(0.8, 0.8, 0.8)
		if key == "abriss" and _difficulty == "kein_abriss":
			base_color = Color(0.4, 0.4, 0.4)
		_tool_buttons[key].modulate = base_color

func _get_tooltip_for_tool(key: String) -> String:
	match key:
		"road":
			return "Straße (1) - Kosten: 10 - Verbindet Gebäude"
		"house":
			return "Haus (2) - Kosten: 50 - +5 Ew., +1.5 $/s - Braucht Straße"
		"shop":
			return "Laden (3) - Kosten: 120 - +8 $/s pro Laden - Braucht 8 Ew. pro Laden"
		"tower":
			return "Wohnturm (4) - Kosten: 220 - +14 Ew., +3.5 $/s - Braucht Straße\nKlick auf Haus: Upgrade für 170 (behält Straße)"
		"park":
			return "Park (5) - Kosten: 40 - +40% Bonus für angrenzende Häuser"
		"fountain":
			return "Brunnen (6) - Kosten: 90 - +60% Bonus für angrenzende Häuser"
		"abriss":
			return "Abriss (7) - Entfernt Gebäude, 50% Erstattung"
		"undo":
			return "Rückgängig (0/Backspace) - Macht letzten Schritt rückgängig"
		_:
			return ""
	return ""

func _handle_tool_shortcut(keycode: int) -> void:
	var tool_map: Dictionary = {
		KEY_1: "road",
		KEY_2: "house",
		KEY_3: "shop",
		KEY_4: "tower",
		KEY_5: "park",
		KEY_6: "fountain",
		KEY_7: "abriss",
		KEY_8: "undo",
		KEY_0: "undo",
		KEY_BACKSPACE: "undo"
	}
	if tool_map.has(keycode):
		var tool: String = tool_map[keycode]
		if tool == "undo":
			_do_undo()
		elif tool == "abriss" and _difficulty == "kein_abriss":
			Sfx.play(self, "error", -8.0)
			hud.toast("Abriss deaktiviert", 0.6)
		else:
			selected = tool
			_refresh_tools()
			Sfx.play(self, "click", -10.0)

func _build_view_buttons() -> void:
	var defs: Array = [["<", -0.3, 0.0, 0.0], [">", 0.3, 0.0, 0.0], ["+", 0.0, 0.0, 0.85], ["-", 0.0, 0.0, 1.18]]
	var x := 24.0
	for d in defs:
		var b := Ui.button(hud, d[0], Rect2(x, 180, 56, 56), "grey")
		b.name = "ViewBtn_%s" % d[0]
		b.add_theme_font_size_override("font_size", 28)
		b.add_theme_color_override("font_color", Color("#f0f0f0"))
		b.add_theme_color_override("font_hover_color", Color("#ffffff"))
		b.pressed.connect(func():
			cam.orbit_by(d[1], d[2])
			if d[3] != 0.0:
				cam.zoom_by(d[3]))
		x += 62.0


func _build_sky() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in range(12):
		var cloud := Models.make("shooter/cloud", 0.0, 30.0)
		Models.tint(cloud, Color(1.0, 1.0, 1.0, 0.7))
		var x := rng.randi_range(-60, 60)
		var z := rng.randi_range(-60, 60)
		var y := rng.randi_range(25, 45)
		cloud.position = Vector3(x, y, z)
		cloud.scale = Vector3.ONE * rng.randf_range(1.5, 3.0)
		cloud.rotation_degrees.y = rng.randf_range(0, 360)
		add_child(cloud)

func _build_info_panel() -> void:
	_info_panel = VBoxContainer.new()
	_info_panel.name = "BuildingInfoPanel"
	_info_panel.custom_minimum_size = Vector2(260, 0)
	var panel_bg := PanelContainer.new()
	panel_bg.add_theme_constant_override("margin_top", 8)
	panel_bg.add_theme_constant_override("margin_bottom", 8)
	panel_bg.add_theme_constant_override("margin_left", 8)
	panel_bg.add_theme_constant_override("margin_right", 8)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.12, 0.92)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.3, 0.3, 0.4, 0.8)
	panel_bg.add_theme_stylebox_override("panel", style)
	_info_panel.add_child(panel_bg)
	
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	panel_bg.add_child(inner)
	
	var title := Label.new()
	title.text = "Gebäude-Info"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("#ffffcc"))
	title.add_theme_color_override("font_outline_color", Color("#000000"))
	title.add_theme_constant_override("outline_size", 1)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(title)
	
	var separator := HSeparator.new()
	separator.add_theme_color_override("separation_color", Color(0.3, 0.3, 0.4, 0.8))
	inner.add_child(separator)
	
	_info_labels["type"] = _make_info_label(inner, "Typ:", "–")
	_info_labels["pop"] = _make_info_label(inner, "Einwohner:", "–")
	_info_labels["income"] = _make_info_label(inner, "Einkommen:", "–")
	_info_labels["bonus"] = _make_info_label(inner, "Bonus:", "–")
	_info_labels["road"] = _make_info_label(inner, "Straßenanschluss:", "–")
	
	_info_panel.visible = false
	hud.add_child(_info_panel)
	_info_panel.global_position = Vector2(24, 250)
	
	_show_grid = Save.read("show_grid", false)

func _make_info_label(parent: VBoxContainer, label_text: String, value_text: String) -> Label:
	var container := HBoxContainer.new()
	container.add_theme_constant_override("separation", 8)
	var label := Label.new()
	label.text = label_text
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color("#bbbbbb"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.custom_minimum_size = Vector2(110, 0)
	container.add_child(label)
	var value := Label.new()
	value.text = value_text
	value.add_theme_font_size_override("font_size", 18)
	value.add_theme_color_override("font_color", Color("#ffffff"))
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	container.add_child(value)
	parent.add_child(container)
	return value


func _add_hud_text_with_bg(name: String, pos: Vector2, font_size: int) -> void:
	var panel := PanelContainer.new()
	panel.name = name
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.7)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", style)
	hud.add_child(panel)
	panel.global_position = pos
	var lbl := Label.new()
	lbl.name = name
	lbl.text = ""
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", Color("#ffffff"))
	lbl.add_theme_color_override("font_outline_color", Color("#000000"))
	lbl.add_theme_constant_override("outline_size", 1)
	panel.add_child(lbl)


func _build_grid_lines() -> void:
	_grid_lines = Node3D.new()
	_grid_lines.name = "GridLines"
	var cell := float(config["cell"])
	var size := sim.size()
	var half := size * cell / 2.0
	var line_mat := StandardMaterial3D.new()
	line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.15)
	line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in range(size + 1):
		var x_line := MeshInstance3D.new()
		var x_mesh := PlaneMesh.new()
		x_mesh.size = Vector2(size * cell, 0.02)
		x_line.mesh = x_mesh
		x_line.material_override = line_mat
		x_line.rotation_degrees.x = -90
		x_line.position = Vector3(-half + cell / 2.0, 0.02, -half + i * cell)
		_grid_lines.add_child(x_line)
		var z_line := MeshInstance3D.new()
		var z_mesh := PlaneMesh.new()
		z_mesh.size = Vector2(size * cell, 0.02)
		z_line.mesh = z_mesh
		z_line.material_override = line_mat
		z_line.rotation_degrees.x = -90
		z_line.position = Vector3(-half + i * cell, 0.02, -half + cell / 2.0)
		_grid_lines.add_child(z_line)
	_grid_lines.visible = _show_grid
	add_child(_grid_lines)

func _show_start() -> void:
	_show_hud(false)
	var best_easy: float = Save.read("best_time_easy", 0.0)
	var best_normal: float = Save.read("best_time_normal", 0.0)
	var best_hard: float = Save.read("best_time_hard", 0.0)
	var best_speedrun: float = Save.read("best_time_speedrun", 0.0)
	var best_sparfuchs: float = Save.read("best_time_sparfuchs", 0.0)
	var best_kein_abriss: float = Save.read("best_time_kein_abriss", 0.0)
	var has_save: bool = Save.read("has_save", false)
	menu = Ui.screen(self, "Mini-Stadt")
	var layer: CanvasLayer = menu.get_meta("screen")
	var shade: ColorRect = layer.get_child(0) as ColorRect
	shade.color = Color(0.0, 0.0, 0.0, 0.9)
	var lines := [
		"Baue Straßen, Häuser, Läden und Türme.",
		"Gebäude brauchen Straße. Läden brauchen Einwohner.",
		"Parks/Brunnen werten Häuser auf.",
		"Ziel: %d Einwohner vor Zeitablauf." % int(config["pop_goal"]),
		"Bestzeiten: Einfach %s | Normal %s | Schwer %s" % [
			"%ds" % int(best_easy) if best_easy > 0 else "--",
			"%ds" % int(best_normal) if best_normal > 0 else "--",
			"%ds" % int(best_hard) if best_hard > 0 else "--"
		],
		"         Speedrun %s | Sparfuchs %s | Kein Abriss %s" % [
			"%ds" % int(best_speedrun) if best_speedrun > 0 else "--",
			"%ds" % int(best_sparfuchs) if best_sparfuchs > 0 else "--",
			"%ds" % int(best_kein_abriss) if best_kein_abriss > 0 else "--"
		]
	]
	for line: String in lines:
		var l := Ui.label(menu, line, Vector2.ZERO, 18)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 500
		l.add_theme_color_override("font_color", Color("#ffffff"))
		l.add_theme_color_override("font_outline_color", Color("#000000"))
		l.add_theme_constant_override("outline_size", 1)
	if has_save:
		Ui.menu_button(menu, "Fortsetzen", "green").pressed.connect(_continue_game)
	Ui.menu_button(menu, "Spielen", "green").pressed.connect(_start_game)
	Ui.menu_button(menu, "Schwierigkeit", "blue").pressed.connect(_show_difficulty)
	var bot_strat: String = Save.read("bot_strategy", "standard")
	Ui.menu_button(menu, "Bot-Strategie: %s" % bot_strat.capitalize(), "yellow").pressed.connect(_show_bot_strategy)
	Ui.menu_button(menu, "Bestzeiten kopieren", "yellow").pressed.connect(_copy_best_times)

func _show_difficulty() -> void:
	_close_menu()
	_show_hud(false)
	menu = Ui.screen(self, "Schwierigkeit wählen")
	var diffs := [
		["Einfach", "Startgeld 400, Ziel 60 Ew., 900 s, Läden ab 6 Ew., Einkommen +25%"],
		["Normal", "Startgeld 300, Ziel 80 Ew., 600 s, Läden ab 8 Ew., Einkommen normal"],
		["Schwer", "Startgeld 200, Ziel 100 Ew., 450 s, Läden ab 10 Ew., Einkommen -15%"],
		["Speedrun", "Startgeld 300, Ziel 80 Ew., 180 s, Läden ab 8 Ew., eigene Bestzeit"],
		["Sparfuchs", "Startgeld 100, Ziel 80 Ew., 600 s, Läden ab 8 Ew., eigene Bestzeit"],
		["Kein Abriss", "Startgeld 300, Ziel 80 Ew., 600 s, Läden ab 8 Ew., kein Abriss, eigene Bestzeit"]
	]
	for i: int in range(6):
		var key: String = ["easy", "normal", "hard", "speedrun", "sparfuchs", "kein_abriss"][i]
		var btn := Ui.menu_button(menu, diffs[i][0], "green" if key == _difficulty else "blue")
		btn.pressed.connect(func(): _set_difficulty(key))
		var desc_label := Ui.label(menu, diffs[i][1], Vector2.ZERO, 20)
		desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_label.custom_minimum_size.x = 500
		desc_label.add_theme_color_override("font_color", Color("#ffffff"))
		desc_label.add_theme_color_override("font_outline_color", Color("#000000"))
		desc_label.add_theme_constant_override("outline_size", 1)
		Ui.label(menu, "", Vector2.ZERO, 12)
	Ui.menu_button(menu, "Zurück", "grey").pressed.connect(_show_start)

func _set_difficulty(key: String) -> void:
	_apply_difficulty_config(key)
	_close_menu()
	_show_start()


func _show_bot_strategy() -> void:
	_close_menu()
	_show_hud(false)
	menu = Ui.screen(self, "Bot-Strategie wählen")
	var strategies := [
		["Standard", "Hauptstraße + abwechselnd Häuser/Läden/Türme"],
		["Booster", "Wie Standard, plus optimale Parks/Brunnen"]
	]
	for i: int in range(2):
		var key: String = ["standard", "booster"][i]
		var current_strat: String = Save.read("bot_strategy", "standard")
		var btn := Ui.menu_button(menu, strategies[i][0], "green" if key == current_strat else "blue")
		btn.pressed.connect(func(): _set_bot_strategy(key))
		var desc_label := Ui.label(menu, strategies[i][1], Vector2.ZERO, 20)
		desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_label.custom_minimum_size.x = 500
		desc_label.add_theme_color_override("font_color", Color("#ffffff"))
		desc_label.add_theme_color_override("font_outline_color", Color("#000000"))
		desc_label.add_theme_constant_override("outline_size", 1)
		Ui.label(menu, "", Vector2.ZERO, 12)
	Ui.menu_button(menu, "Zurück", "grey").pressed.connect(_show_start)


func _set_bot_strategy(key: String) -> void:
	Save.store("bot_strategy", key)
	_close_menu()
	_show_start()


func _copy_best_times() -> void:
	var best_easy: float = Save.read("best_time_easy", 0.0)
	var best_normal: float = Save.read("best_time_normal", 0.0)
	var best_hard: float = Save.read("best_time_hard", 0.0)
	var best_speedrun: float = Save.read("best_time_speedrun", 0.0)
	var best_sparfuchs: float = Save.read("best_time_sparfuchs", 0.0)
	var best_kein_abriss: float = Save.read("best_time_kein_abriss", 0.0)
	
	var parts: Array[String] = []
	if best_easy > 0:
		parts.append("Easy: %ds" % int(best_easy))
	if best_normal > 0:
		parts.append("Normal: %ds" % int(best_normal))
	if best_hard > 0:
		parts.append("Hard: %ds" % int(best_hard))
	if best_speedrun > 0:
		parts.append("Speedrun: %ds" % int(best_speedrun))
	if best_sparfuchs > 0:
		parts.append("Sparfuchs: %ds" % int(best_sparfuchs))
	if best_kein_abriss > 0:
		parts.append("Kein Abriss: %ds" % int(best_kein_abriss))
	
	var text: String = ", ".join(parts) if parts.size() > 0 else "Keine Bestzeiten vorhanden"
	DisplayServer.clipboard_set(text)
	hud.toast("Bestzeiten kopiert: %s" % text, 2.0)
	Sfx.play(self, "confirm", -6.0)

func _start_game() -> void:
	_close_menu()
	_hide_building_info()
	Save.store("has_save", false)
	Save.store("save_data", {})
	var game_config := config.duplicate(true)
	var bot_strat: String = Save.read("bot_strategy", "standard")
	game_config["bot_strategy"] = bot_strat
	sim = Sim.new(game_config)
	_built_version = -1
	_last_pop_toast = 0
	_tutorial_step = 0
	_time_of_day = "tag"
	_last_time_switch = 0.0
	_prev_income = sim.income
	_income_flash_timer = 0.0
	World.build(self, "tag", {"fog_density": 0.0015})
	
	cam.distance = 35.0
	cam.orbit_pitch = 1.1
	var tween: Tween = cam.create_tween()
	tween.tween_property(cam, "distance", 22.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(cam, "orbit_pitch", 0.95, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	_tutorial_active = Save.read("tutorial_done", false) == false
	if _tutorial_active:
		_start_tutorial()
	else:
		hud.toast("Baue los!")

func _start_tutorial() -> void:
	_tutorial_step = 0
	_show_tutorial_step()

func _show_tutorial_step() -> void:
	if _tutorial_step >= config["tutorial_steps"].size():
		_end_tutorial()
		return
	var step: Dictionary = config["tutorial_steps"][_tutorial_step]
	var cell: Vector2i = Vector2i(step["cell"][0], step["cell"][1])
	var tool: String = step["tool"]
	var text: String = step["text"]
	selected = tool
	_refresh_tools()
	
	if tool != "" and _tool_buttons.has(tool):
		_highlight_tutorial_button(tool)
	
	if _tutorial_highlight != null:
		_tutorial_highlight.queue_free()
	_tutorial_highlight = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(float(config["cell"]) * 1.1, float(config["cell"]) * 1.1)
	_tutorial_highlight.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 1.0, 0.3, 0.5)
	_tutorial_highlight.material_override = mat
	_tutorial_highlight.position = _world(cell) + Vector3(0, 0.1, 0)
	_tutorial_highlight.rotation_degrees.x = -90
	add_child(_tutorial_highlight)
	
	if _tutorial_arrow != null:
		_tutorial_arrow.queue_free()
	_tutorial_arrow = _make_tutorial_arrow(_world(cell))
	add_child(_tutorial_arrow)
	
	if _tutorial_label != null:
		_tutorial_label.queue_free()
	if _tutorial_label_bg != null:
		_tutorial_label_bg.queue_free()
	_tutorial_label_bg = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.8)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	_tutorial_label_bg.add_theme_stylebox_override("panel", style)
	_tutorial_label_bg.custom_minimum_size = Vector2(1000, 100)
	hud.add_child(_tutorial_label_bg)
	_tutorial_label_bg.global_position = Vector2(140, 24)
	
	_tutorial_label = Label.new()
	_tutorial_label.text = text
	_tutorial_label.add_theme_font_size_override("font_size", 30)
	_tutorial_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tutorial_label.add_theme_color_override("font_color", Color("#ffffff"))
	_tutorial_label.add_theme_color_override("font_outline_color", Color("#000000"))
	_tutorial_label.add_theme_constant_override("outline_size", 2)
	_tutorial_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_label.custom_minimum_size = Vector2(760, 80)
	_tutorial_label_bg.add_child(_tutorial_label)
	
	if _tutorial_skip_btn == null:
		_tutorial_skip_btn = Ui.button(hud, "Tutorial überspringen", Rect2(470, 580, 340, 56), "orange")
		_tutorial_skip_btn.add_theme_font_size_override("font_size", 22)
		_tutorial_skip_btn.add_theme_color_override("font_color", Color("#ffffff"))
		_tutorial_skip_btn.add_theme_color_override("font_hover_color", Color("#ffffcc"))
		_tutorial_skip_btn.add_theme_color_override("font_outline_color", Color("#000000"))
		_tutorial_skip_btn.add_theme_constant_override("outline_size", 2)
		_tutorial_skip_btn.pressed.connect(_skip_tutorial)

func _skip_tutorial() -> void:
	_end_tutorial()
	Save.store("tutorial_done", true)

func _end_tutorial(show_toast: bool = true) -> void:
	_tutorial_active = false
	_stop_tutorial_button_highlight()
	if _tutorial_highlight != null:
		_tutorial_highlight.queue_free()
		_tutorial_highlight = null
	if _tutorial_arrow != null:
		_tutorial_arrow.queue_free()
		_tutorial_arrow = null
	if _tutorial_label != null:
		_tutorial_label.queue_free()
		_tutorial_label = null
	if _tutorial_label_bg != null:
		_tutorial_label_bg.queue_free()
		_tutorial_label_bg = null
	if _tutorial_skip_btn != null:
		_tutorial_skip_btn.queue_free()
		_tutorial_skip_btn = null
	Save.store("tutorial_done", true)
	if show_toast:
		hud.toast("Tutorial abgeschlossen! Baue weiter.")


func _make_tutorial_arrow(target_pos: Vector3) -> Node3D:
	var arrow := Node3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.4
	cone.height = 1.5
	var arrow_mesh := MeshInstance3D.new()
	arrow_mesh.mesh = cone
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 1.0, 0.3, 0.9)
	arrow_mesh.material_override = mat
	arrow_mesh.position = Vector3(0, 2.5, 0)
	arrow_mesh.rotation_degrees.x = -90
	arrow.add_child(arrow_mesh)
	var tween := arrow.create_tween()
	tween.set_loops()
	tween.set_parallel(true)
	tween.tween_property(arrow_mesh, "position:y", 3.5, 0.8)
	tween.tween_property(arrow_mesh, "position:y", 2.5, 0.8)
	arrow.position = target_pos + Vector3(0, 0.1, 0)
	return arrow


func _highlight_tutorial_button(tool: String) -> void:
	if not _tool_buttons.has(tool):
		return
	_stop_tutorial_button_highlight()
	var btn: Button = _tool_buttons[tool]
	var tween := btn.create_tween()
	tween.set_loops()
	tween.set_parallel(true)
	tween.tween_property(btn, "modulate", Color(1.0, 1.0, 0.5, 1.0), 0.5)
	tween.tween_property(btn, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.5)
	_tutorial_highlighted_btn = btn


func _stop_tutorial_button_highlight() -> void:
	if _tutorial_highlighted_btn != null and is_instance_valid(_tutorial_highlighted_btn):
		_tutorial_highlighted_btn.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_tutorial_highlighted_btn = null


func _milestone_effect() -> void:
	var center := _world(Vector2i(sim.size() / 2, sim.size() / 2))
	var m := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.45
	torus.outer_radius = 0.5
	m.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#58c46a")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mat
	m.position = center + Vector3(0, 0.05, 0)
	m.scale = Vector3.ONE * 0.2
	add_child(m)
	var tween := m.create_tween()
	tween.set_parallel(true)
	tween.tween_property(m, "scale", Vector3.ONE * 6.0, 1.0)
	tween.tween_property(mat, "albedo_color:a", 0.0, 1.0)
	tween.chain().tween_callback(m.queue_free)
	_cam_shake(0.15, 0.3)

func _cam_shake(intensity: float, duration: float) -> void:
	_cam_shake_intensity = intensity
	_cam_shake_timer = duration

func _apply_cam_shake(dt: float) -> void:
	if _cam_shake_timer <= 0.0:
		return
	_cam_shake_timer -= dt
	var t := _cam_shake_timer / 0.3
	var shake_amount := _cam_shake_intensity * t
	cam.orbit_yaw += randf_range(-shake_amount, shake_amount)
	cam.orbit_pitch += randf_range(-shake_amount * 0.5, shake_amount * 0.5)
	cam.orbit_pitch = clampf(cam.orbit_pitch, 0.2, 1.5)


func _victory_effects() -> void:
	var center := _world(Vector2i(sim.size() / 2, sim.size() / 2))
	var colors: Array[Color] = [Color("#ffd700"), Color("#58c46a"), Color("#4a90d9"), Color("#00ffff")]
	for i in range(12):
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_interval(i * 0.33)
		var c: Color = colors[randi() % colors.size()]
		tween.tween_callback(func(): Fx3d.burst(self, center + Vector3(randf_range(-3.0, 3.0), 2.0, randf_range(-3.0, 3.0)), c, 5))
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_interval(0.0)
	tween.tween_callback(func(): Fx3d.ring(self, center + Vector3(0, 0.05, 0), Color("#ffd700"), 4.0))


func _defeat_effects() -> void:
	var center := _world(Vector2i(sim.size() / 2, sim.size() / 2))
	Fx3d.ring(self, center + Vector3(0, 0.05, 0), Color("#ff3333"), 4.0)
	Fx3d.burst(self, center + Vector3(0, 1.0, 0), Color("#ff3333"), 20)


func _show_end(title: String) -> void:
	_show_hud(false)
	_end_tutorial(false)
	_hide_building_info()
	Save.store("has_save", false)
	Save.store("save_data", {})
	menu = Ui.screen(self, title)
	var layer: CanvasLayer = menu.get_meta("screen")
	var shade: ColorRect = layer.get_child(0) as ColorRect
	shade.color = Color(0.0, 0.0, 0.0, 0.85)
	var elapsed_str: String = "%d s" % int(sim.time)
	var stats: String
	if sim.status == "won":
		var remaining_str: String = "%d s" % int(maxf(0.0, float(config["time_limit"]) - sim.time))
		stats = "Einwohner: %d / %d\nVerbrauchte Zeit: %s\nVerbleibende Zeit: %s" % [sim.score, int(config["pop_goal"]), elapsed_str, remaining_str]
	else:
		stats = "Einwohner: %d / %d\nVerbrauchte Zeit: %s" % [sim.score, int(config["pop_goal"]), elapsed_str]
	var stats_label := Ui.label(menu, stats, Vector2.ZERO, 28)
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_label.custom_minimum_size.x = 500
	stats_label.add_theme_color_override("font_color", Color("#ffffff"))
	stats_label.add_theme_color_override("font_outline_color", Color("#000000"))
	stats_label.add_theme_constant_override("outline_size", 1)
	
	if sim.status == "won":
		var strategy_stats := _calculate_strategy_stats()
		var detail_stats := "Häuser: %d  Läden: %d  Türme: %d  Parks: %d  Brunnen: %d\nStraßenlänge: %d  Endgeld: %d" % [
			strategy_stats.houses, strategy_stats.shops, strategy_stats.towers,
			strategy_stats.parks, strategy_stats.fountains,
			strategy_stats.road_length, int(sim.money)
		]
		var detail_label := Ui.label(menu, detail_stats, Vector2.ZERO, 20)
		detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail_label.custom_minimum_size.x = 500
		detail_label.add_theme_color_override("font_color", Color("#ffffcc"))
		detail_label.add_theme_color_override("font_outline_color", Color("#000000"))
		detail_label.add_theme_constant_override("outline_size", 1)
	
	var best_key: String = "best_time_%s" % _difficulty
	var best: float = Save.read(best_key, 0.0)
	if sim.status == "won":
		if best == 0.0 or sim.time < best:
			Ui.label(menu, "Neue Bestzeit: %d s!" % int(sim.time), Vector2.ZERO, 26)
			Save.store(best_key, snappedf(sim.time, 1.0))
		else:
			var diff_name: String = _difficulty.capitalize()
			if _difficulty == "speedrun":
				diff_name = "Speedrun"
			elif _difficulty == "sparfuchs":
				diff_name = "Sparfuchs"
			elif _difficulty == "kein_abriss":
				diff_name = "Kein Abriss"
			Ui.label(menu, "Bestzeit (%s): %d s" % [diff_name, int(best)], Vector2.ZERO, 22)
		_victory_effects()
	elif sim.status == "lost":
		_defeat_effects()
	Ui.menu_button(menu, "Neu starten", "green").pressed.connect(_start_game)
	Ui.menu_button(menu, "Startmenü", "blue").pressed.connect(_show_start)


func _calculate_strategy_stats() -> Dictionary:
	var result := {"houses": 0, "shops": 0, "towers": 0, "parks": 0, "fountains": 0, "road_length": 0}
	for x in sim.size():
		for z in sim.size():
			var t: String = sim.type_at(Vector2i(x, z))
			match t:
				"house":
					result.houses += 1
				"shop":
					result.shops += 1
				"tower":
					result.towers += 1
				"park":
					result.parks += 1
				"fountain":
					result.fountains += 1
				"road":
					result.road_length += 1
	return result

func _pause() -> void:
	if menu != null:
		return
	_show_hud(false)
	menu = Ui.screen(self, "Pause")
	var layer: CanvasLayer = menu.get_meta("screen")
	var shade: ColorRect = layer.get_child(0) as ColorRect
	shade.color = Color(0.0, 0.0, 0.0, 0.7)
	# Hide the pause button from hud.add_pause
	for child in hud.get_children():
		if child.name == "PauseButton" or (child is Button and child.text == "II"):
			child.visible = false
	var stats := "Geld: %d   Einwohner: %d / %d\nZeit: %d s   Schwierigkeit: %s" % [
		int(sim.money), sim.score, int(config["pop_goal"]), int(maxf(0.0, float(config["time_limit"]) - sim.time)), _difficulty.capitalize()
	]
	var stats_label := Ui.label(menu, stats, Vector2.ZERO, 22)
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_label.custom_minimum_size.x = 500
	stats_label.add_theme_color_override("font_color", Color("#ffffff"))
	stats_label.add_theme_color_override("font_outline_color", Color("#000000"))
	stats_label.add_theme_constant_override("outline_size", 1)
	Ui.menu_button(menu, "Weiter", "green").pressed.connect(_close_menu)
	Ui.menu_button(menu, "Speichern & Beenden", "yellow").pressed.connect(_save_and_quit)
	Ui.menu_button(menu, "Neu starten", "yellow").pressed.connect(_start_game)
	var grid_btn := Ui.menu_button(menu, "Gitter %s" % ["aus", "ein"][int(_show_grid)], "blue")
	grid_btn.pressed.connect(_toggle_grid)
	Ui.menu_button(menu, "Aufgeben", "red").pressed.connect(_give_up)

func _give_up() -> void:
	_close_menu()
	sim.status = "lost"
	sim.time = float(config["time_limit"])
	_show_end("Aufgegeben")


func _save_and_quit() -> void:
	var save_data: Dictionary = sim.to_dict()
	Save.store("save_data", save_data)
	Save.store("has_save", true)
	Save.store("save_difficulty", _difficulty)
	_close_menu()
	_show_start()


func _continue_game() -> void:
	var save_data: Dictionary = Save.read("save_data", {})
	if save_data.size() == 0:
		hud.toast("Kein Spielstand gefunden", 1.0)
		return
	var saved_difficulty: String = Save.read("save_difficulty", "normal")
	_apply_difficulty_config(saved_difficulty)
	_close_menu()
	_hide_building_info()
	var game_config := config.duplicate(true)
	var bot_strat: String = Save.read("bot_strategy", "standard")
	game_config["bot_strategy"] = bot_strat
	sim = Sim.from_dict(game_config, save_data)
	_built_version = -1
	_last_pop_toast = 0
	_tutorial_step = 0
	_time_of_day = "tag"
	_last_time_switch = 0.0
	_prev_income = sim.income
	_income_flash_timer = 0.0
	World.build(self, _time_of_day, {"fog_density": 0.0015})
	
	cam.distance = 35.0
	cam.orbit_pitch = 1.1
	var tween: Tween = cam.create_tween()
	tween.tween_property(cam, "distance", 22.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(cam, "orbit_pitch", 0.95, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	hud.toast("Spiel fortgesetzt!")


func _toggle_grid() -> void:
	_show_grid = not _show_grid
	if _grid_lines != null:
		_grid_lines.visible = _show_grid
	Save.store("show_grid", _show_grid)
	_close_menu()
	_pause()

func _show_hud(visible: bool) -> void:
	for key in _tool_buttons:
		_tool_buttons[key].visible = visible
	for child in hud.get_children():
		if child.name.begins_with("ViewBtn") or child.name == "BuildingInfoPanel" or child.name in ["money", "pop", "time", "difficulty"] or child.name == "PauseButton" or (child is Button and child.text == "II"):
			child.visible = visible

func _close_menu() -> void:
	if menu != null:
		menu.get_meta("screen").queue_free()
		menu = null
	_show_hud(true)
	# Show the pause button again
	for child in hud.get_children():
		if child.name == "PauseButton" or (child is Button and child.text == "II"):
			child.visible = true

func _cell_under(pos: Vector2) -> Vector2i:
	var from: Vector3 = cam.camera.project_ray_origin(pos)
	var dir: Vector3 = cam.camera.project_ray_normal(pos)
	if absf(dir.y) < 0.0001:
		return Vector2i(-1, -1)
	var t := -from.y / dir.y
	if t < 0.0:
		return Vector2i(-1, -1)
	var hit := from + dir * t
	var cell := float(config["cell"])
	var half := sim.size() * cell / 2.0
	var c := Vector2i(int(floor((hit.x + half) / cell)), int(floor((hit.z + half) / cell)))
	return c if sim.inside(c) else Vector2i(-1, -1)

func _unhandled_input(event: InputEvent) -> void:
	if menu != null:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_act_on(_cell_under(event.position))
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_rotating = event.pressed
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			cam.zoom_by(0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			cam.zoom_by(1.1)
	elif event is InputEventMouseMotion:
		_cursor_cell = _cell_under(event.position)
		if _rotating:
			cam.orbit_by(-event.relative.x * 0.01, event.relative.y * 0.006)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_pause()
		elif event.keycode in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_0, KEY_BACKSPACE]:
			_handle_tool_shortcut(event.keycode)

func _act_on(c: Vector2i) -> void:
	if not sim.inside(c):
		return
	if _tutorial_active and _tutorial_step < config["tutorial_steps"].size():
		var expected: Dictionary = config["tutorial_steps"][_tutorial_step]
		var exp_cell: Vector2i = Vector2i(expected["cell"][0], expected["cell"][1])
		var exp_tool: String = expected["tool"]
		if c == exp_cell and selected == exp_tool:
			if selected == "abriss":
				sim.remove(c)
			else:
				sim.place(c, selected)
			_tutorial_step += 1
			_show_tutorial_step()
			return
	
	var cell_type: String = sim.type_at(c)
	var is_building: bool = cell_type != ""
	var is_demolition: bool = selected == "abriss"
	
	if is_demolition:
		if is_building:
			sim.remove(c)
			_hide_building_info()
		return
	
	if is_building:
		if selected == "tower" and cell_type == "house":
			if sim.upgrade(c, "tower"):
				_hide_building_info()
		elif _selected_building == c:
			_hide_building_info()
		else:
			_show_building_info(c)
	else:
		_hide_building_info()
		sim.place(c, selected)

func _do_undo() -> void:
	if sim.undo():
		Sfx.play(self, "city_removal-a", -4.0)
		hud.toast("Rückgängig", 0.8)

func _show_building_info(c: Vector2i) -> void:
	var type: String = sim.type_at(c)
	if type == "":
		return
	var def: Dictionary = config["types"][type]
	var display_name: String = def["name"]
	var pop: int = 0
	var income: float = 0.0
	var bonus: float = 0.0
	var has_road: bool = true
	
	if def.get("needs_road", false):
		has_road = sim.has_road_next_to(c)
	
	if def.has("pop"):
		bonus = _get_bonus(c)
		pop = int(float(def["pop"]) * (1.0 + bonus))
		income = float(def["income"]) * (1.0 + bonus)
	elif type == "shop":
		var shops := 0
		var total_pop := 0.0
		for xx in sim.size():
			for zz in sim.size():
				var cc := Vector2i(xx, zz)
				var tt := sim.type_at(cc)
				if tt == "shop" and sim.has_road_next_to(cc):
					shops += 1
				elif tt in ["house", "tower"] and sim.has_road_next_to(cc):
					var ddef: Dictionary = config["types"][tt]
					total_pop += float(ddef["pop"]) * (1.0 + _get_bonus(cc))
		if shops > 0:
			var per_shop: float = float(config["types"]["shop"]["income"])
			var need := float(shops) * float(config["types"]["shop"]["jobs_pop"])
			income = per_shop * float(shops) * minf(1.0, total_pop / need)
	elif def.has("bonus"):
		bonus = float(def["bonus"])
	
	_selected_building = c
	_info_labels["type"].text = display_name
	_info_labels["pop"].text = "%d" % pop if pop > 0 else "–"
	_info_labels["income"].text = "+%.1f/s" % income if income > 0 else "–"
	_info_labels["bonus"].text = "+%.0f%%" % (bonus * 100) if bonus > 0 else "–"
	_info_labels["road"].text = "Ja" if has_road else "Nein"
	_info_panel.visible = true

func _hide_building_info() -> void:
	_selected_building = Vector2i(-1, -1)
	_info_panel.visible = false

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_clock += dt
	_float_text_timer += dt
	if menu == null:
		if not autoplay:
			_pan(dt)
		sim.step(dt)
		_play_events()
		if sim.status != "playing":
			Sfx.play(self, "confirm" if sim.status == "won" else "lose")
			_show_end("Stadt geschafft!" if sim.status == "won" else "Zeit abgelaufen")
		if _float_text_timer >= 2.0:
			_emit_building_float_texts()
			_float_text_timer = 0.0
		_update_time_of_day()
	if _built_version != sim.version:
		_rebuild_city()
		if _selected_building != Vector2i(-1, -1) and sim.type_at(_selected_building) == "":
			_hide_building_info()
	_apply_cam_shake(dt)
	cam.follow(Vector3.ZERO, 0.0, dt)
	_update_cursor()
	_update_hud()

func _update_time_of_day() -> void:
	var cycle_pos := fmod(sim.time, 120.0)
	var new_time: String = "tag" if cycle_pos < 60.0 else "nacht"
	if new_time != _time_of_day:
		_time_of_day = new_time
		World.build(self, _time_of_day, {"fog_density": 0.0015})

func _pan(dt: float) -> void:
	var v := Vector3.ZERO
	v.x = float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
	v.z = float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
	if v != Vector3.ZERO:
		var turn := Basis(Vector3.UP, cam.orbit_yaw)
		cam.pan(turn * v.normalized() * 12.0 * dt)

func _play_events() -> void:
	for e: Dictionary in sim.events:
		match e["t"]:
			"build":
				var p := _world(e["cell"])
				var type_name: String = e["type"]
				var is_upgrade: bool = e.get("upgrade", false)
				var ring_color: Color
				var burst_color: Color
				var sfx_name: String
				var float_text_str: String = ""
				var float_text_color: Color = Color("#ffffff")
				match type_name:
					"road":
						ring_color = Color("#ffffff")
						burst_color = Color("#ffffff")
						sfx_name = "city_placement-a"
						float_text_str = "Straße"
						float_text_color = Color("#ffffff")
					"house":
						ring_color = Color("#58c46a")
						burst_color = Color("#58c46a")
						sfx_name = "city_placement-b"
						float_text_str = "+%d Ew." % int(config["types"]["house"]["pop"])
						float_text_color = Color("#58c46a")
					"shop":
						ring_color = Color("#4a90d9")
						burst_color = Color("#4a90d9")
						sfx_name = "city_placement-a"
						float_text_str = "+%.1f $/s" % config["types"]["shop"]["income"]
						float_text_color = Color("#4a90d9")
					"tower":
						ring_color = Color("#ffd700")
						burst_color = Color("#ffd700")
						sfx_name = "powerup" if not is_upgrade else "city_placement-b"
						float_text_str = "+%d Ew." % int(config["types"]["tower"]["pop"]) if not is_upgrade else "+9 Ew. (Upgrade)"
						float_text_color = Color("#ffd700")
					"park":
						ring_color = Color("#00ffff")
						burst_color = Color("#00ffff")
						sfx_name = "city_placement-a"
						float_text_str = "+%.0f%% Bonus" % (config["types"]["park"]["bonus"] * 100)
						float_text_color = Color("#00ffff")
					"fountain":
						ring_color = Color("#00ffff")
						burst_color = Color("#00ffff")
						sfx_name = "city_placement-b"
						float_text_str = "+%.0f%% Bonus" % (config["types"]["fountain"]["bonus"] * 100)
						float_text_color = Color("#00ffff")
					"_":
						ring_color = Color("#ffffff")
						burst_color = Color("#ffd86b")
						sfx_name = "city_placement-a"
				Fx3d.ring(self, p + Vector3(0, 0.05, 0), ring_color, 1.6)
				Fx3d.burst(self, p + Vector3(0, 0.6, 0), burst_color, 10)
				Sfx.play(self, sfx_name, -4.0)
				if float_text_str != "":
					Fx3d.float_text(self, p + Vector3(0, 2.0, 0), float_text_str, float_text_color)
			"remove":
				var p := _world(e["cell"]) + Vector3(0, 0.6, 0)
				for i in range(5):
					var offset := Vector3(randf_range(-0.5, 0.5), randf_range(0.0, 0.8), randf_range(-0.5, 0.5))
					Fx3d.burst(self, p + offset, Color("#888888"), 4)
				Fx3d.float_text(self, _world(e["cell"]) + Vector3(0, 2.0, 0), "Abriss", Color("#c9c9c9"))
				Sfx.play(self, "city_removal-a", -4.0)
			"deny":
				Sfx.play(self, "error", -8.0)
				hud.toast("Geht nicht", 0.6)
			"milestone":
				hud.toast("%d Einwohner!" % e["pop"])
				Sfx.play(self, "powerup")
				_milestone_effect()
	sim.events.clear()

func _emit_building_float_texts() -> void:
	for x in sim.size():
		for z in sim.size():
			var c := Vector2i(x, z)
			var type := sim.type_at(c)
			if type == "":
				continue
			var def: Dictionary = config["types"][type]
			var active: bool = true
			if def.get("needs_road", false) and not sim.has_road_next_to(c):
				active = false
			if not active:
				continue
			var p := _world(c) + Vector3(0, 2.0, 0)
			var bonus: float = _get_bonus(c)
			if def.has("pop") and def.has("income"):
				var pop_val: float = float(def["pop"]) * (1.0 + bonus)
				var inc_val: float = float(def["income"]) * (1.0 + bonus)
				if pop_val > 0 or inc_val > 0:
					Fx3d.float_text(self, p, "+%d Ew.  +%.1f $/s" % [int(pop_val), inc_val], Color("#58c46a"))
			elif type == "shop":
				if not sim.has_road_next_to(c):
					continue
				var shops := 0
				var pop := 0.0
				for xx in sim.size():
					for zz in sim.size():
						var cc := Vector2i(xx, zz)
						var tt := sim.type_at(cc)
						if tt == "shop" and sim.has_road_next_to(cc):
							shops += 1
						elif tt in ["house", "tower"] and sim.has_road_next_to(cc):
							var ddef: Dictionary = config["types"][tt]
							pop += float(ddef["pop"]) * (1.0 + _get_bonus(cc))
				if shops > 0:
					var per_shop: float = float(config["types"]["shop"]["income"])
					var need := float(shops) * float(config["types"]["shop"]["jobs_pop"])
					var shop_income := per_shop * float(shops) * minf(1.0, pop / need)
					var per_shop_income := per_shop * minf(1.0, pop / need)
					if per_shop_income > 0:
						Fx3d.float_text(self, p, "+%.1f $/s" % per_shop_income, Color("#4a90d9"))

func _get_bonus(c: Vector2i) -> float:
	var b := 0.0
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n: Vector2i = c + d
		if sim.inside(n):
			var t: String = sim.type_at(n)
			if t != "" and config["types"][t].has("bonus"):
				b += float(config["types"][t]["bonus"])
	return b

func _rebuild_city() -> void:
	_built_version = sim.version
	for child in _city.get_children():
		child.queue_free()
	var scale := float(config["cell"])
	for x in sim.size():
		for z in sim.size():
			var c := Vector2i(x, z)
			var type := sim.type_at(c)
			if type == "":
				continue
			var node: Node3D
			if type == "road":
				node = _road_tile(c)
			else:
				node = Models.make(String(config["types"][type]["model"]), 0.0, scale)
				if type in ["house", "shop", "tower"]:
					var active: bool = sim.has_road_next_to(c)
					if not active:
						Models.tint(node, Color(0.55, 0.55, 0.55))
			node.position = _world(c)
			_city.add_child(node)

func _road_tile(c: Vector2i) -> Node3D:
	var n: bool = sim.type_at(c + Vector2i(0, -1)) == "road"
	var e: bool = sim.type_at(c + Vector2i(1, 0)) == "road"
	var s: bool = sim.type_at(c + Vector2i(0, 1)) == "road"
	var w: bool = sim.type_at(c + Vector2i(-1, 0)) == "road"
	var count := int(n) + int(e) + int(s) + int(w)
	var model := "stadt/road-straight"
	var turns := 0
	if count == 4:
		model = "stadt/road-intersection"
	elif count == 3:
		model = "stadt/road-split"
		turns = 0 if not n else (1 if not w else (2 if not s else 3))
	elif count == 2 and not ((n and s) or (e and w)):
		model = "stadt/road-corner"
		if w and s:
			turns = 0
		elif s and e:
			turns = 1
		elif e and n:
			turns = 2
		else:
			turns = 3
	else:
		turns = 1 if (e or w) and not (n or s) else 0
		if (n and s) or (e and w):
			var connected_to_intersection := false
			for dir in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
				var neighbor_c: Vector2i = c + dir
				if sim.inside(neighbor_c) and sim.type_at(neighbor_c) == "road":
					var nn := sim.type_at(neighbor_c + Vector2i(0, -1)) == "road"
					var ne := sim.type_at(neighbor_c + Vector2i(1, 0)) == "road"
					var ns := sim.type_at(neighbor_c + Vector2i(0, 1)) == "road"
					var nw := sim.type_at(neighbor_c + Vector2i(-1, 0)) == "road"
					var neighbor_count := int(nn) + int(ne) + int(ns) + int(nw)
					if neighbor_count >= 3:
						connected_to_intersection = true
						break
			if connected_to_intersection and randf() < 0.3:
				model = "stadt/road-straight-lightposts"
	var node := Models.make(model, 0.0, float(config["cell"]))
	node.rotation_degrees.y = turns * 90.0
	return node

func _update_cursor() -> void:
	_cursor.visible = menu == null and sim.inside(_cursor_cell) and not _tutorial_active
	if _cursor.visible:
		_cursor.position = _world(_cursor_cell) + Vector3(0, 0.08, 0)
		var cell_type: String = sim.type_at(_cursor_cell)
		var free := cell_type == ""
		var ok := false
		if selected == "abriss":
			ok = not free and _difficulty != "kein_abriss"
		elif selected == "tower" and cell_type == "house" and sim.has_road_next_to(_cursor_cell):
			var diff_cost: float = sim.cost_of("tower") - sim.cost_of("house")
			ok = sim.money >= diff_cost
		else:
			ok = free and sim.money >= sim.cost_of(selected)
		(_cursor.material_override as StandardMaterial3D).albedo_color = Color(0.3, 1.0, 0.3, 0.45) if ok else Color(1.0, 0.3, 0.3, 0.45)

func _update_hud() -> void:
	hud.set_bar("pop", float(sim.score) / float(config["pop_goal"]))
	
	if sim.income != _prev_income:
		if sim.income > _prev_income:
			_income_flash_color = Color("#58c46a")
		else:
			_income_flash_color = Color("#ff3333")
		_income_flash_timer = 1.0
		_prev_income = sim.income
	
	var income_text: String
	if _income_flash_timer > 0.0:
		income_text = "[color=#%s]+%.1f/s[/color]" % [_income_flash_color.to_html(false), sim.income]
		_income_flash_timer -= 1.0 / 60.0
	else:
		income_text = "+%.1f/s" % sim.income
	
	hud.set_text("money", "Geld %d  %s" % [int(sim.money), income_text])
	hud.set_text("pop", "Einwohner %d / %d" % [sim.score, int(config["pop_goal"])])
	hud.set_text("time", "Zeit %d s" % int(maxf(0.0, float(config["time_limit"]) - sim.time)))
	var diff_names := {"easy": "Einfach", "normal": "Normal", "hard": "Schwer", "speedrun": "Speedrun", "sparfuchs": "Sparfuchs", "kein_abriss": "Kein Abriss"}
	hud.set_text("difficulty", "Schwierigkeit: %s" % diff_names[_difficulty])