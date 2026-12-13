extends Node3D
## Darstellung und Eingabe für Sternenposten.
## Orbit-Kamera, Bauleiste, HUD, Menüs, Events.

const Sim = preload("res://scripts/sim.gd")
const Bot = preload("res://scripts/bot.gd")
const Ui = preload("res://kit/ui.gd")
const Sfx = preload("res://kit/sfx.gd")
const Save = preload("res://kit/save.gd")
const World = preload("res://kit/world.gd")
const Models = preload("res://kit/models.gd")
const Actors = preload("res://kit/actors.gd")
const ChaseCam = preload("res://kit/chase_cam.gd")
const Hud = preload("res://kit/hud.gd")
const Fx3d = preload("res://kit/fx3d.gd")
const Input3d = preload("res://kit/input3d.gd")

var config: Dictionary
var sim: Sim
var menu: Node
var cam: ChaseCam
var hud: Hud
var selected: String = "habitat"
var autoplay: bool = false
var _tool_buttons: Dictionary = {}
var _toolbar_names: Array[String] = []
var _toolbar_offset: int = 0
var _cursor: MeshInstance3D
var _connection_preview: MeshInstance3D
var _cursor_cell := Vector2i(-1, -1)
var _city: Node3D
var _built_version: int = -1
var _rotating: bool = false
var _panning: bool = false
var _clock: float = 0.0
var _hint_timer: float = 0.0
var _hint_index: int = 0
var _difficulty: String = "normal"
var _piping_multimesh: MultiMeshInstance3D
var _connection_lines: Array[Dictionary] = []
var _relay_ring_shown: bool = false
var _world_env: WorldEnvironment
var _sun: DirectionalLight3D
var _toolbar_layer: CanvasLayer
var _toolbar_container: MarginContainer
var _toolbar_hbox: HBoxContainer
var _toolbar_modules_box: HBoxContainer
var _toolbar_scroll_left: Button
var _toolbar_scroll_right: Button
var _toolbar_abriss_btn: Button
var _game_ended: bool = false
var _connection_hint_shown: bool = false
var _research_float_timer: float = 0.0

func _ready() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	_difficulty = str(config["difficulty"])
	sim = Sim.new(config)
	_setup_scene()
	_show_start()

func _setup_scene() -> void:
	World.build(self, "wueste", {
		"fog_density": 0.002,
		"sky_top": "#003366",
		"horizon": "#ff8844",
		"ground": "#8a6f46"
	})
	_build_ground()
	
	_city = Node3D.new()
	add_child(_city)
	
	_find_world_nodes()
	
	_piping_multimesh = MultiMeshInstance3D.new()
	var pipe_node = Models.make_sized("custom/pipe", Vector3(0.15, 0.15, 1.0))
	var pipe_mi := pipe_node.find_child("*") as MeshInstance3D
	var pipe_mesh: Mesh
	if pipe_mi:
		pipe_mesh = pipe_mi.mesh
	else:
		var cyl := CylinderMesh.new()
		cyl.height = 1.0
		cyl.top_radius = 0.075
		cyl.bottom_radius = 0.075
		pipe_mesh = cyl
	pipe_node.queue_free()
	_piping_multimesh.multimesh = MultiMesh.new()
	_piping_multimesh.multimesh.mesh = pipe_mesh
	_piping_multimesh.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_piping_multimesh.multimesh.use_colors = true
	_city.add_child(_piping_multimesh)
	
	cam = ChaseCam.new()
	add_child(cam)
	cam.mode = "orbit"
	cam.distance = 25.0
	cam.orbit_pitch = 0.9
	
	_build_cursor()
	
	hud = Hud.new()
	add_child(hud)
	_build_hud()
	
	_toolbar_layer = CanvasLayer.new()
	_toolbar_layer.layer = 6
	_toolbar_layer.follow_viewport_enabled = true
	add_child(_toolbar_layer)
	
	_build_toolbar()

func _world(c: Vector2i) -> Vector3:
	var cell: float = float(config["cell"])
	var half: float = sim.size() * cell / 2.0
	return Vector3(c.x * cell - half + cell / 2.0, 0.0, c.y * cell - half + cell / 2.0)

func _build_ground() -> void:
	var cell: float = float(config["cell"])
	var n: int = sim.size()
	for x in n:
		for z in n:
			var tile := Models.make_sized("stadt/pavement", Vector3(cell, 0.1, cell))
			Models.tint(tile, Color(0.7, 0.4, 0.3))
			tile.position = _world(Vector2i(x, z)) + Vector3(0, -0.1, 0)
			add_child(tile)

func _find_world_nodes() -> void:
	for child in get_children():
		if child is WorldEnvironment:
			_world_env = child
		elif child is DirectionalLight3D:
			_sun = child

func _cleanup_world() -> void:
	if _world_env and _world_env.is_inside_tree():
		remove_child(_world_env)
		_world_env.queue_free()
		_world_env = null
	if _sun and _sun.is_inside_tree():
		remove_child(_sun)
		_sun.queue_free()
		_sun = null

func _cleanup_all() -> void:
	_cleanup_world()
	
	if _city and _city.is_inside_tree():
		for child in _city.get_children():
			if not child.is_queued_for_deletion():
				child.queue_free()
		remove_child(_city)
		_city.queue_free()
		_city = null
	
	if _piping_multimesh:
		if _piping_multimesh.multimesh:
			if _piping_multimesh.multimesh.mesh:
				_piping_multimesh.multimesh.mesh = null
			_piping_multimesh.multimesh = null
		if _piping_multimesh.is_inside_tree():
			remove_child(_piping_multimesh)
			_piping_multimesh.queue_free()
		_piping_multimesh = null
	
	if _cursor and _cursor.is_inside_tree():
		if _cursor.mesh:
			_cursor.mesh = null
		if _cursor.material_override:
			_cursor.material_override = null
		remove_child(_cursor)
		_cursor.queue_free()
		_cursor = null
	
	if _connection_preview and _connection_preview.is_inside_tree():
		if _connection_preview.mesh:
			_connection_preview.mesh = null
		if _connection_preview.material_override:
			_connection_preview.material_override = null
		remove_child(_connection_preview)
		_connection_preview.queue_free()
		_connection_preview = null
	
	if cam and cam.is_inside_tree():
		remove_child(cam)
		cam.queue_free()
		cam = null
	
	if hud and hud.is_inside_tree():
		remove_child(hud)
		hud.queue_free()
		hud = null
	
	if _toolbar_layer and _toolbar_layer.is_inside_tree():
		remove_child(_toolbar_layer)
		_toolbar_layer.queue_free()
		_toolbar_layer = null
	
	for child in get_children():
		if not child.is_queued_for_deletion():
			child.queue_free()

func _build_cursor() -> void:
	_cursor = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(float(config["cell"]), float(config["cell"]))
	_cursor.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.2, 1.0, 0.2, 0.5)
	_cursor.material_override = mat
	_cursor.visible = false
	add_child(_cursor)
	
	_connection_preview = MeshInstance3D.new()
	var line_mesh := ArrayMesh.new()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0, 0)])
	line_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	_connection_preview.mesh = line_mesh
	var preview_mat := StandardMaterial3D.new()
	preview_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	preview_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	preview_mat.albedo_color = Color(0.2, 0.8, 1.0, 0.7)
	preview_mat.emission_enabled = true
	preview_mat.emission = Color(0.2, 0.8, 1.0) * 0.5
	_connection_preview.material_override = preview_mat
	_connection_preview.visible = false
	add_child(_connection_preview)

func _build_hud() -> void:
	var bar_labels: Dictionary = {"o2": "O₂", "energy": "Energie", "research": "Forschung"}
	var bar_colors: Dictionary = {"o2": Color("#44aaff"), "energy": Color("#ffaa00"), "research": Color("#ff44ff")}
	var y_pos: int = 24
	
	for bar_name in ["o2", "energy", "research"]:
		var label := Label.new()
		label.name = bar_name + "_label"
		label.text = bar_labels[bar_name]
		label.position = Vector2(24, y_pos - 22)
		label.size = Vector2(300, 22)
		label.add_theme_font_size_override("font_size", 20)
		label.add_theme_color_override("font_color", Color.WHITE)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 3)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		hud.add_child(label)
		
		hud.add_bar(bar_name, Rect2(24, y_pos, 300, 28), bar_colors[bar_name])
		y_pos += 38
	
	var diff_label := Label.new()
	diff_label.name = "difficulty_label"
	diff_label.text = "Schwierigkeit: %s" % _difficulty.capitalize()
	diff_label.position = Vector2(24, 16)
	diff_label.size = Vector2(300, 28)
	diff_label.add_theme_font_size_override("font_size", 18)
	diff_label.add_theme_color_override("font_color", Color.WHITE)
	diff_label.add_theme_color_override("font_outline_color", Color.BLACK)
	diff_label.add_theme_constant_override("outline_size", 3)
	diff_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hud.add_child(diff_label)
	
	for bar_name in ["o2", "energy", "research"]:
		var bar: ProgressBar = hud.get_node_or_null(bar_name)
		if bar:
			bar.add_theme_stylebox_override("progress", _make_bar_style(bar_colors[bar_name]))
			bar.add_theme_stylebox_override("background", _make_bar_bg_style())
	
	hud.add_text("money", Vector2(24, 130), 24)
	hud.add_text("crew", Vector2(24, 158), 24)
	hud.add_text("time", Vector2(24, 186), 22)
	hud.add_text("hazard", Vector2(24, 214), 22)
	
	var hazard_icon := Label.new()
	hazard_icon.name = "hazard_icon"
	hazard_icon.text = ""
	hazard_icon.position = Vector2(24 + 280, 214)
	hazard_icon.size = Vector2(60, 22)
	hazard_icon.add_theme_font_size_override("font_size", 22)
	hazard_icon.add_theme_color_override("font_color", Color.WHITE)
	hazard_icon.add_theme_color_override("font_outline_color", Color.BLACK)
	hazard_icon.add_theme_constant_override("outline_size", 3)
	hazard_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hud.add_child(hazard_icon)
	
	hud.add_text("connection", Vector2(24, 242), 22)
	
	var connection_icon := ColorRect.new()
	connection_icon.name = "connection_icon"
	connection_icon.size = Vector2(20, 20)
	connection_icon.position = Vector2(24 + 200, 242 + 1)
	connection_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	connection_icon.add_theme_stylebox_override("normal", _make_icon_style())
	hud.add_child(connection_icon)
	
	var pause_btn := hud.add_pause(_pause)
	_reposition_pause_button(pause_btn)
	
	hud._hint.add_theme_font_size_override("font_size", 24)
	hud._hint.add_theme_color_override("font_color", Color.WHITE)
	hud._hint.add_theme_color_override("font_outline_color", Color.BLACK)
	hud._hint.add_theme_constant_override("outline_size", 4)
	
	for name in ["money", "crew", "time", "hazard", "connection"]:
		if hud._texts.has(name):
			var label: Label = hud._texts[name]
			label.add_theme_color_override("font_color", Color.WHITE)
			label.add_theme_color_override("font_outline_color", Color.BLACK)
			label.add_theme_constant_override("outline_size", 3)
	
	var hints := [
		"Wähle ein Modul unten, dann tippe ein freies Feld",
		"Solar billig/wetteranfällig, Wind stabiler, Geothermie stark/spät",
		"Warnungen lesen – Gefahren kommen alle 70–100 s!",
		"Module müssen ans Netz angebunden werden!"
	]
	for h in hints:
		hud.add_hint(h, 614.0)

func _reposition_pause_button(btn: Button) -> void:
	var viewport_width: float = get_viewport().get_visible_rect().size.x
	var btn_w: float = 84.0
	var btn_h: float = 64.0
	var padding: float = 16.0
	btn.position = Vector2(viewport_width - btn_w - padding, padding)
	btn.size = Vector2(btn_w, btn_h)
	btn.custom_minimum_size = Vector2(btn_w, btn_h)

func _make_bar_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(4)
	style.border_width_bottom = 2
	style.border_width_top = 2
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_color = Color(0, 0, 0, 0.8)
	return style

func _make_bar_bg_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.6)
	style.set_corner_radius_all(4)
	style.border_width_bottom = 2
	style.border_width_top = 2
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_color = Color(0, 0, 0, 0.8)
	return style

func _make_icon_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.set_corner_radius_all(4)
	style.border_width_bottom = 2
	style.border_width_top = 2
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_color = Color(0, 0, 0, 0.8)
	return style

func _build_toolbar() -> void:
	for child in _toolbar_layer.get_children():
		child.queue_free()
	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	_toolbar_layer.add_child(vbox)
	
	var spacer := Control.new()
	vbox.add_child(spacer)
	
	var container := MarginContainer.new()
	container.add_theme_constant_override("margin_left", 8)
	container.add_theme_constant_override("margin_right", 8)
	container.add_theme_constant_override("margin_top", 0)
	container.add_theme_constant_override("margin_bottom", 8)
	vbox.add_child(container)
	
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 4)
	container.add_child(hbox)
	
	var scroll_left := Button.new()
	scroll_left.text = "<"
	scroll_left.custom_minimum_size = Vector2(56, 56)
	scroll_left.add_theme_font_size_override("font_size", 20)
	scroll_left.pressed.connect(_scroll_toolbar_left)
	scroll_left.set_meta("toolbar", true)
	hbox.add_child(scroll_left)
	
	var modules_box := HBoxContainer.new()
	modules_box.add_theme_constant_override("separation", 4)
	hbox.add_child(modules_box)
	
	var scroll_right := Button.new()
	scroll_right.text = ">"
	scroll_right.custom_minimum_size = Vector2(56, 56)
	scroll_right.add_theme_font_size_override("font_size", 20)
	scroll_right.pressed.connect(_scroll_toolbar_right)
	scroll_right.set_meta("toolbar", true)
	hbox.add_child(scroll_right)
	
	var abriss_btn := Button.new()
	abriss_btn.text = "Abriss"
	abriss_btn.custom_minimum_size = Vector2(70, 56)
	abriss_btn.add_theme_font_size_override("font_size", 14)
	abriss_btn.pressed.connect(func(): _select_tool("abriss"))
	abriss_btn.set_meta("toolbar", true)
	hbox.add_child(abriss_btn)
	
	_toolbar_container = container
	_toolbar_hbox = hbox
	_toolbar_modules_box = modules_box
	_toolbar_scroll_left = scroll_left
	_toolbar_scroll_right = scroll_right
	_toolbar_abriss_btn = abriss_btn
	
	_refresh_toolbar()

func _scroll_toolbar_left() -> void:
	Sfx.play(self, "click")
	_toolbar_offset = max(0, _toolbar_offset - 2)
	_refresh_toolbar()

func _scroll_toolbar_right() -> void:
	Sfx.play(self, "click")
	var all_keys: Array[String] = []
	for key in config["order"]:
		if key == "abriss":
			continue
		all_keys.append(str(key))
	var visible_count: int = 6
	var max_offset: int = max(0, all_keys.size() - visible_count)
	_toolbar_offset = min(max_offset, _toolbar_offset + 2)
	_refresh_toolbar()

func _select_tool(key: String) -> void:
	if key != "abriss" and not sim.is_unlocked(key):
		Sfx.play(self, "error")
		hud.toast("Noch nicht freigeschaltet!", 1.5)
		return
	selected = key
	_refresh_toolbar()
	Sfx.play(self, "click")

func _shorten_name(name: String) -> String:
	if name.length() <= 10:
		return name
	var short_map: Dictionary = {
		"Gewächshaus": "Gewächshs",
		"Hydroponik": "Hydropon",
		"Geothermie": "Geotherm",
		"Solarmodul": "Solarmod",
		"Windrad": "Windrad",
		"Relais": "Relais",
		"Geschütz": "Geschütz",
		"Labor": "Labor",
		"Speicher": "Speicher",
		"Habitat": "Habitat"
	}
	return short_map.get(name, name.substr(0, 10))

func _refresh_toolbar() -> void:
	for child in _toolbar_modules_box.get_children():
		if child is Button:
			child.queue_free()
	_tool_buttons.clear()
	
	var all_keys: Array[String] = []
	for key in config["order"]:
		if key == "abriss":
			continue
		all_keys.append(str(key))
	
	var visible_count: int = 6
	var start_idx: int = _toolbar_offset
	var end_idx: int = min(start_idx + visible_count, all_keys.size())
	
	_toolbar_scroll_left.disabled = _toolbar_offset <= 0
	_toolbar_scroll_right.disabled = _toolbar_offset + visible_count >= all_keys.size()
	
	for i in range(start_idx, end_idx):
		var key: String = all_keys[i]
		if not sim.is_unlocked(key) and key not in ["habitat", "solar", "wind", "greenhouse", "storage"]:
			continue
		var cost: int = int(config["types"][key]["cost"])
		var def: Dictionary = config["types"][key]
		var short_name: String = _shorten_name(def["name"])
		var label: String = "%s %d" % [short_name, cost]
		var btn_color: String = "blue"
		if not sim.is_unlocked(key):
			btn_color = "grey"
		var b := Ui.button(_toolbar_modules_box, label, Rect2(0, 0, 70, 56), btn_color)
		b.custom_minimum_size = Vector2(70, 56)
		b.size = Vector2(70, 56)
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(func(k=key): _select_tool(k))
		b.set_meta("toolbar", true)
		
		var tooltip_lines: Array[String] = [def["name"], "Kosten: %d" % cost]
		if def.has("o2") and def["o2"] != 0:
			tooltip_lines.append("O₂: %+.1f/s" % def["o2"])
		if def.has("energy") and def["energy"] != 0:
			tooltip_lines.append("Energie: %+.1f/s" % def["energy"])
		if def.has("crew") and def["crew"] != 0:
			tooltip_lines.append("Crew: %+d" % def["crew"])
		if def.has("research") and def["research"] != 0:
			tooltip_lines.append("Forschung: %+.1f/s" % def["research"])
		if def.has("income") and def["income"] != 0:
			tooltip_lines.append("Einkommen: %+.1f/s" % def["income"])
		if def.has("o2_buffer"):
			tooltip_lines.append("O₂-Puffer: %d" % def["o2_buffer"])
		if def.has("energy_buffer"):
			tooltip_lines.append("E-Puffer: %d" % def["energy_buffer"])
		b.tooltip_text = "\n".join(tooltip_lines)
		_tool_buttons[key] = b
	
	for key: String in _tool_buttons:
		var btn: Button = _tool_buttons[key]
		if key == selected:
			btn.modulate = Color(1.3, 1.3, 1.0)
		else:
			btn.modulate = Color(0.8, 0.8, 0.8)
		if key != "abriss" and not sim.is_unlocked(key):
			btn.disabled = true
		else:
			btn.disabled = false
	
	_toolbar_abriss_btn.modulate = Color(1.3, 1.3, 1.0) if selected == "abriss" else Color(0.8, 0.8, 0.8)

func _show_start() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	
	if hud:
		hud.visible = false
	if _toolbar_layer:
		_toolbar_layer.visible = false
	
	var view := get_viewport().get_visible_rect().size
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.09, 0.88)
	shade.size = view
	layer.add_child(shade)
	
	var column := VBoxContainer.new()
	column.position = Vector2((view.x - 500.0) / 2.0, 60.0)
	column.size = Vector2(500, 560)
	column.add_theme_constant_override("separation", 10)
	layer.add_child(column)
	
	var title := Label.new()
	title.text = "Sternenposten"
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.add_theme_constant_override("outline_size", 4)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size.x = 500
	column.add_child(title)
	
	var lines: Array[String] = [
		"Baue Module (Habitat, Solar, Wind, Gewächshaus, Speicher)",
		"Leitungen verbinden Module automatisch – nur verbundene zählen!",
		"Forschung schaltet Labor, Relais, Geschütz, Hydroponik, Geothermie frei",
		"Ziel: Forschungsstufe 5 (1000 Punkte) erreichen vor Zeit/Resourcen-Ende"
	]
	for line in lines:
		var l := Label.new()
		l.text = line
		l.add_theme_font_size_override("font_size", 22)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 3)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 500
		column.add_child(l)
	
	var best: float = Save.read("best_time", 0.0)
	if best > 0.0:
		var best_label := Label.new()
		best_label.text = "Bestzeit: %d s" % int(best)
		best_label.add_theme_font_size_override("font_size", 22)
		best_label.add_theme_color_override("font_outline_color", Color.BLACK)
		best_label.add_theme_constant_override("outline_size", 3)
		best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(best_label)
	
	var diff_label := Label.new()
	diff_label.text = "Schwierigkeit:"
	diff_label.add_theme_font_size_override("font_size", 22)
	diff_label.add_theme_color_override("font_outline_color", Color.BLACK)
	diff_label.add_theme_constant_override("outline_size", 3)
	diff_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(diff_label)
	
	var diff_hbox := HBoxContainer.new()
	diff_hbox.add_theme_constant_override("separation", 10)
	column.add_child(diff_hbox)
	
	for diff in ["easy", "normal", "hard"]:
		var btn_text: String = diff.capitalize()
		var btn := Button.new()
		btn.text = btn_text
		btn.custom_minimum_size = Vector2(140, 56)
		btn.size = Vector2(140, 56)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 20)
		btn.add_theme_color_override("font_color", Color("#10202c"))
		var texture: Texture2D = load("res://assets/ui/button_%s.png" % ("blue" if diff == _difficulty else "grey"))
		for state in ["normal", "hover", "pressed", "disabled"]:
			var box := StyleBoxTexture.new()
			box.texture = texture
			box.set_texture_margin_all(16.0)
			box.modulate_color = Color(0.8, 0.8, 0.8) if state == "pressed" else Color.WHITE
			btn.add_theme_stylebox_override(state, box)
		btn.pressed.connect(func(d=diff): _set_difficulty(d))
		diff_hbox.add_child(btn)
	
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 20)
	column.add_child(spacer)
	
	var start_btn := Button.new()
	start_btn.text = "Start"
	start_btn.custom_minimum_size = Vector2(500, 64)
	start_btn.size = Vector2(500, 64)
	start_btn.focus_mode = Control.FOCUS_NONE
	start_btn.add_theme_font_size_override("font_size", 28)
	start_btn.add_theme_color_override("font_color", Color("#10202c"))
	var green_tex: Texture2D = load("res://assets/ui/button_green.png")
	for state in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxTexture.new()
		box.texture = green_tex
		box.set_texture_margin_all(16.0)
		box.modulate_color = Color(0.8, 0.8, 0.8) if state == "pressed" else Color.WHITE
		start_btn.add_theme_stylebox_override(state, box)
	start_btn.pressed.connect(func():
		layer.queue_free()
		_start_game())
	column.add_child(start_btn)
	
	var settings_btn := Button.new()
	settings_btn.text = "Einstellungen"
	settings_btn.custom_minimum_size = Vector2(500, 56)
	settings_btn.size = Vector2(500, 56)
	settings_btn.focus_mode = Control.FOCUS_NONE
	settings_btn.add_theme_font_size_override("font_size", 22)
	settings_btn.add_theme_color_override("font_color", Color("#10202c"))
	var grey_tex: Texture2D = load("res://assets/ui/button_grey.png")
	for state in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxTexture.new()
		box.texture = grey_tex
		box.set_texture_margin_all(16.0)
		box.modulate_color = Color(0.8, 0.8, 0.8) if state == "pressed" else Color.WHITE
		settings_btn.add_theme_stylebox_override(state, box)
	settings_btn.pressed.connect(func():
		layer.queue_free()
		_open_settings())
	column.add_child(settings_btn)
	
	column.tree_exiting.connect(layer.queue_free)
	menu = layer

func _set_difficulty(diff: String) -> void:
	_difficulty = diff
	config["difficulty"] = diff
	
	match diff:
		"easy":
			config["money"] = 400
			config["hazard_interval_min"] = 90
			config["hazard_interval_max"] = 130
			config["o2_per_crew"] = 0.3
			config["energy_per_crew"] = 0.1
		"normal":
			config["money"] = 300
			config["hazard_interval_min"] = 70
			config["hazard_interval_max"] = 100
			config["o2_per_crew"] = 0.5
			config["energy_per_crew"] = 0.2
		"hard":
			config["money"] = 200
			config["hazard_interval_min"] = 50
			config["hazard_interval_max"] = 80
			config["o2_per_crew"] = 0.8
			config["energy_per_crew"] = 0.4
	
	var diff_label: Label = hud.get_node_or_null("difficulty_label")
	if diff_label:
		diff_label.text = "Schwierigkeit: %s" % _difficulty.capitalize()
	
	_refresh_toolbar()
	Sfx.play(self, "click")
	_show_start()

func _open_settings() -> void:
	_close_menu()
	pass

func _start_game() -> void:
	_close_menu()
	_cleanup_all()
	_setup_scene()
	config["difficulty"] = _difficulty
	sim = Sim.new(config)
	_built_version = -1
	_hint_timer = 0.0
	_hint_index = 0
	_relay_ring_shown = false
	_connection_hint_shown = false
	_game_ended = false
	hud.toast("Baue dein erstes Habitat bei (0,0)!", 3.0)
	Sfx.play(self, "confirm")

func _pause() -> void:
	if menu != null:
		return
	hud.visible = false
	_toolbar_layer.visible = false
	
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	
	var view := get_viewport().get_visible_rect().size
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.09, 0.88)
	shade.size = view
	layer.add_child(shade)
	
	var scroll := ScrollContainer.new()
	var wide := view.x > view.y
	var menu_width: float = 500.0
	var menu_height: float = 560.0 if wide else 700.0
	scroll.position = Vector2((view.x - menu_width) / 2.0, 24.0 if wide else view.y * 0.12)
	scroll.size = Vector2(menu_width, menu_height)
	scroll.custom_minimum_size = Vector2(menu_width, menu_height)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layer.add_child(scroll)
	
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14 if wide else 24)
	scroll.add_child(column)
	
	var heading := Label.new()
	heading.text = "Pause"
	heading.add_theme_font_size_override("font_size", 52 if wide else 64)
	heading.add_theme_color_override("font_color", Color.WHITE)
	heading.add_theme_color_override("font_outline_color", Color.BLACK)
	heading.add_theme_constant_override("outline_size", 4)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	
	Ui.menu_button(column, "Weiter", "green").pressed.connect(_close_menu)
	Ui.menu_button(column, "Neu starten", "yellow").pressed.connect(_start_game)
	Ui.menu_button(column, "Optionen", "grey").pressed.connect(_open_settings)
	
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 24)
	column.add_child(spacer)
	
	var stats_column := VBoxContainer.new()
	stats_column.add_theme_constant_override("separation", 8)
	column.add_child(stats_column)
	
	var stats: Array[String] = [
		"Zeit: %d s" % int(sim.time),
		"Module: %d" % _count_modules(),
		"O₂: %.0f / %.0f" % [sim.o2, float(config["o2_max"]) + sim.o2_buffer],
		"Energie: %.0f / %.0f" % [sim.energy, float(config["energy_max"]) + sim.energy_buffer],
		"Forschung: %.0f / %d" % [sim.research, int(config["research_goal"])],
		"Crew: %d" % sim.crew,
		"Schwierigkeit: %s" % _difficulty.capitalize()
	]
	for stat in stats:
		var l := Label.new()
		l.text = stat
		l.add_theme_font_size_override("font_size", 22)
		l.add_theme_color_override("font_color", Color.WHITE)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 3)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = 460
		stats_column.add_child(l)
	
	column.set_meta("screen", layer)
	column.tree_exiting.connect(layer.queue_free)
	menu = layer

func _close_menu() -> void:
	if menu != null:
		menu.queue_free()
		menu = null
	hud.visible = true
	_toolbar_layer.visible = true

func _show_end(won: bool) -> void:
	_game_ended = true
	_close_menu()
	hud.visible = false
	_toolbar_layer.visible = false
	
	var title: String = "Posten etabliert!" if won else "Posten verloren"
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var view := get_viewport().get_visible_rect().size
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.1, 0.15, 0.9)
	shade.size = view
	layer.add_child(shade)
	var column := VBoxContainer.new()
	column.position = Vector2((view.x - 500.0) / 2.0, 24.0 if view.x > view.y else view.y * 0.12)
	column.size = Vector2(500, 560)
	column.add_theme_constant_override("separation", 14 if view.x > view.y else 24)
	layer.add_child(column)
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size", 52 if view.x > view.y else 64)
	heading.add_theme_color_override("font_color", Color.WHITE)
	heading.add_theme_color_override("font_outline_color", Color.BLACK)
	heading.add_theme_constant_override("outline_size", 4)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", StyleBoxFlat.new())
	var panel_style: StyleBoxFlat = panel.get_theme_stylebox("panel")
	panel_style.bg_color = Color(0.0, 0.0, 0.0, 0.6)
	panel_style.set_corner_radius_all(12)
	panel_style.border_width_bottom = 2
	panel_style.border_width_top = 2
	panel_style.border_width_left = 2
	panel_style.border_width_right = 2
	panel_style.border_color = Color(0.3, 0.5, 0.7, 0.8)
	column.add_child(panel)
	
	var stats_column := VBoxContainer.new()
	stats_column.add_theme_constant_override("separation", 8)
	panel.add_child(stats_column)
	
	var labels: Array[String] = [
		"Zeit: %d s" % int(sim.time),
		"Module: %d" % _count_modules(),
		"Max. Crew: %d" % sim._max_crew,
		"Überlebte Gefahren: %d" % sim._survived_hazards,
		"Forschung: %.0f / %d" % [sim.research, int(config["research_goal"])],
		"Seed: %d" % sim._start_seed
	]
	if not won:
		labels.insert(0, "Grund: %s" % sim.loss_reason)
	
	for label_text in labels:
		var l := Label.new()
		l.text = label_text
		l.add_theme_font_size_override("font_size", 26)
		l.add_theme_color_override("font_color", Color.WHITE)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 3)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 460
		stats_column.add_child(l)
	
	if won:
		var best: float = Save.read("best_time", 0.0)
		if best == 0.0 or sim.time < best:
			Save.store("best_time", snappedf(sim.time, 1.0))
			var best_label := Label.new()
			best_label.text = "NEUE BESTZEIT!"
			best_label.add_theme_font_size_override("font_size", 30)
			best_label.add_theme_color_override("font_color", Color("#ffff00"))
			best_label.add_theme_color_override("font_outline_color", Color.BLACK)
			best_label.add_theme_constant_override("outline_size", 4)
			best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			column.add_child(best_label)
		
		Fx3d.explosion(self, _world(Vector2i(0, 0)) + Vector3(0, 2, 0), Color("#ffd800"))
		Fx3d.burst(self, _world(Vector2i(0, 0)) + Vector3(0, 3, 0), Color("#ffff00"), 50)
		cam.shake(0.2)
		Sfx.play(self, "powerup", 3.0)
	else:
		Fx3d.explosion(self, _world(Vector2i(0, 0)) + Vector3(0, 2, 0), Color("#ff3333"))
		cam.shake(0.3)
		cam.zoom_by(1.2)
		Sfx.play(self, "blaster", 2.0)
	
	var btn := Button.new()
	btn.text = "Neu starten"
	btn.name = "Neu starten"
	btn.custom_minimum_size = Vector2(500, 72 if view.x > view.y else 96)
	btn.size = Vector2(500, 72 if view.x > view.y else 96)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 28)
	btn.add_theme_color_override("font_color", Color("#10202c"))
	var green_tex: Texture2D = load("res://assets/ui/button_green.png")
	for state in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxTexture.new()
		box.texture = green_tex
		box.set_texture_margin_all(16.0)
		box.modulate_color = Color(0.8, 0.8, 0.8) if state == "pressed" else Color.WHITE
		btn.add_theme_stylebox_override(state, box)
	btn.pressed.connect(func():
		layer.queue_free()
		_start_game())
	column.add_child(btn)
	
	menu = layer

func _count_modules() -> int:
	var count: int = 0
	for x in sim.size():
		for z in sim.size():
			if sim.type_at(Vector2i(x, z)) != "":
				count += 1
	return count

func _cell_under(pos: Vector2) -> Vector2i:
	var from: Vector3 = cam.camera.project_ray_origin(pos)
	var dir: Vector3 = cam.camera.project_ray_normal(pos)
	if absf(dir.y) < 0.0001:
		return Vector2i(-1, -1)
	var t: float = -from.y / dir.y
	if t < 0.0:
		return Vector2i(-1, -1)
	var hit := from + dir * t
	var cell: float = float(config["cell"])
	var half: float = sim.size() * cell / 2.0
	var c := Vector2i(int(floor((hit.x + half) / cell)), int(floor((hit.z + half) / cell)))
	return c if sim.inside(c) else Vector2i(-1, -1)

func _unhandled_input(event: InputEvent) -> void:
	if menu != null:
		return
	
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if event.is_double_click():
				var c := _cell_under(event.position)
				if c == Vector2i(-1, -1):
					cam.orbit_target = _world(Vector2i(0, 0))
					cam.place_orbit()
			else:
				_act_on(_cell_under(event.position))
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_rotating = event.pressed
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			cam.zoom_by(0.92)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			cam.zoom_by(1.08)
	elif event is InputEventScreenTouch and event.pressed:
		if event.is_double_click():
			var c := _cell_under(event.position)
			if c == Vector2i(-1, -1):
				cam.orbit_target = _world(Vector2i(0, 0))
				cam.place_orbit()
		else:
			_act_on(_cell_under(event.position))
	elif event is InputEventMouseMotion:
		_cursor_cell = _cell_under(event.position)
		if _rotating:
			cam.orbit_by(-event.relative.x * 0.008, event.relative.y * 0.005)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_pause()
		elif event.keycode == KEY_A:
			cam.pan(Vector3(-1, 0, 0) * 10.0)
		elif event.keycode == KEY_D:
			cam.pan(Vector3(1, 0, 0) * 10.0)
		elif event.keycode == KEY_W:
			cam.pan(Vector3(0, 0, -1) * 10.0)
		elif event.keycode == KEY_S:
			cam.pan(Vector3(0, 0, 1) * 10.0)

func _act_on(c: Vector2i) -> void:
	if not sim.inside(c):
		return
	if selected == "abriss":
		if sim.remove(c):
			Sfx.play(self, "city_removal-a")
	else:
		if sim.place(c, selected):
			Sfx.play(self, "city_placement-a", -3.0)

func _process(delta: float) -> void:
	if _game_ended:
		return
	var dt: float = minf(delta, 0.05)
	_clock += dt
	
	if menu == null:
		if not autoplay:
			Bot.act(sim)
		sim.step(dt)
		_play_events()
		
		if sim.status != "playing":
			_show_end(sim.status == "won")
			return
	
	if _built_version != sim.version:
		_rebuild_city()
	
	cam.follow(Vector3.ZERO, 0.0, dt)
	_update_cursor()
	_update_hud()
	_update_hints(dt)
	_update_research_float(dt)

func _play_events() -> void:
	for e: Dictionary in sim.events:
		match e["t"]:
			"build":
				var p := _world(e["cell"])
				Fx3d.ring(self, p + Vector3(0, 0.05, 0), Color("#ffffff"), 1.8)
				Fx3d.burst(self, p + Vector3(0, 0.8, 0), Color("#ffd86b"), 8)
				cam.shake(0.02)
				Sfx.play(self, "city_placement-b", -3.0)
				var def: Dictionary = config["types"][e["type"]]
				var o2_str: String = "" if def.get("o2", 0) == 0 else " O₂ %+.1f/s" % def["o2"]
				var e_str: String = "" if def.get("energy", 0) == 0 else " E %+.1f/s" % def["energy"]
				hud.toast("%s gebaut%s%s" % [def["name"], o2_str, e_str], 2.0)
			
			"remove":
				Fx3d.burst(self, _world(e["cell"]) + Vector3(0, 0.8, 0), Color("#c9c9c9"), 10)
			
			"deny":
				Sfx.play(self, "error", -8.0)
				match e.get("reason", ""):
					"money":
						hud.toast("Nicht genug Geld!", 1.0)
					"no_connection":
						hud.toast("Keine Verbindung zum Netz!", 1.5)
						if not _connection_hint_shown:
							hud.toast("Module müssen ans Netz angebunden werden!", 3.0)
							_connection_hint_shown = true
					"locked":
						hud.toast("Modul noch nicht freigeschaltet!", 1.5)
					"base":
						hud.toast("Basis-Habitat kann nicht entfernt werden!", 1.5)
					_:
						hud.toast("Geht nicht", 0.6)
			
			"milestone":
				Fx3d.ring(self, _world(Vector2i(0, 0)) + Vector3(0, 3, 0), Color("#00ffff"), 4.0)
				Fx3d.burst(self, _world(Vector2i(0, 0)) + Vector3(0, 3, 0), Color("#00ffff"), 20)
				Sfx.play(self, "powerup")
				var tier: int = e["tier"]
				var names: Array[String] = e["new_modules"]
				if names.size() > 0:
					hud.toast("Forschungsstufe %d! Neu: %s" % [tier / 50, ", ".join(names)], 3.0)
				else:
					hud.toast("Forschungsstufe %d erreicht!" % (tier / 50), 2.5)
				if tier == 150 and not _relay_ring_shown:
					_relay_ring_shown = true
				_refresh_toolbar()
			
			"hazard_warn":
				Sfx.play(self, "powerup", 2.0)
				match e["type"]:
					"dust":
						hud.toast("⚠ Staubsturm naht in 5 s!", 4.0)
					"flare":
						hud.toast("⚠ Sonnenaktivität erkannt in 5 s!", 4.0)
					"fauna":
						hud.toast("⚠ Bewegung am Perimeter in 5 s!", 4.0)
				_fx_hazard_warn()
			
			"hazard_start":
				match e["type"]:
					"dust":
						Fx3d.burst(self, _world(Vector2i(sim.size()/2, sim.size()/2)) + Vector3(0, 1, 0), Color("#cc8844"), 15)
						if _world_env and _world_env.environment:
							_world_env.environment.fog_density = 0.012
						Sfx.play(self, "blaster", -6.0)
						hud.toast("Staubsturm! Solar -50%", 3.0)
					"flare":
						if _sun:
							_sun.light_energy = 2.0
						Sfx.play(self, "blaster", 0.0)
						hud.toast("Sonnenausbruch! Energie -30%", 3.0)
					"fauna":
						if e.has("cell"):
							var p := _world(e["cell"])
							Fx3d.ring(self, p + Vector3(0, 0.1, 0), Color("#ff3333"), 2.5)
							Fx3d.tracer(self, Vector3(p.x + 50.0, 2.0, p.z), p + Vector3(0, 1, 0), Color("#ff3333"))
							Fx3d.burst(self, p + Vector3(0, 1, 0), Color("#ff3333"), 20)
							cam.shake(0.1)
						Sfx.play(self, "enemy_attack")
						hud.toast("Fauna-Angriff!", 2.0)
			
			"hazard_end":
				match e["type"]:
					"dust":
						if _world_env and _world_env.environment:
							_world_env.environment.fog_density = 0.002
						hud.toast("Staubsturm vorbei", 1.5)
					"flare":
						if _sun:
							_sun.light_energy = 1.0
						hud.toast("Sonnenaktivität vorbei", 1.5)
			
			"damage":
				if e.has("cell"):
					var p := _world(e["cell"])
					Actors.flash(self)
					Fx3d.burst(self, p + Vector3(0, 1, 0), Color("#888888"), 15)
					Sfx.play(self, "break")
					hud.toast("Modul beschädigt!", 2.0)
			
			"defended":
				if e.has("cell"):
					var p := _world(e["cell"])
					Fx3d.ring(self, p + Vector3(0, 0.1, 0), Color("#44ff44"), 2.5)
					Fx3d.burst(self, p + Vector3(0, 1, 0), Color("#44ff44"), 20)
					Sfx.play(self, "confirm")
					hud.toast("Abgewehrt!", 1.5)
	
	sim.events.clear()

func _fx_hazard_warn() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var pulse := ColorRect.new()
	pulse.name = "hazard_pulse"
	pulse.size = viewport_size
	pulse.color = Color(1, 0.3, 0.3, 0)
	pulse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pulse.z_index = 100
	add_child(pulse)
	
	var tween := create_tween()
	tween.set_parallel(true)
	for i in range(3):
		tween.tween_property(pulse, "color:a", 0.3, 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(pulse, "color:a", 0.0, 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.finished.connect(func(): pulse.queue_free())

func _rebuild_city() -> void:
	_built_version = sim.version
	
	for child in _city.get_children():
		if child != _piping_multimesh and not child.is_queued_for_deletion():
			child.queue_free()
	
	if _piping_multimesh.multimesh:
		_piping_multimesh.multimesh.instance_count = 0
	
	var cell: float = float(config["cell"])
	var n: int = sim.size()
	
	var type_counts: Dictionary = {}
	var type_instances: Dictionary = {}
	
	for x in n:
		for z in n:
			var c := Vector2i(x, z)
			var t: String = sim.type_at(c)
			if t == "":
				continue
			var connected: bool = sim._is_connected(c)
			var is_storage: bool = t == "storage"
			if not connected and not is_storage:
				continue
			if not type_counts.has(t):
				type_counts[t] = 0
				type_instances[t] = []
			type_counts[t] += 1
			type_instances[t].append(c)
	
	for t in type_instances:
		var instances: Array = type_instances[t]
		var count: int = instances.size()
		var def: Dictionary = config["types"][t]
		var model_path: String = str(def["model"])
		var base_color: Color = Color(def["color"])
		var disconnected_color: Color = Color(0.4, 0.4, 0.4)
		
		if count > 5:
			var sample_node := Models.make(model_path, 0.0, cell)
			var sample_mi := sample_node.find_child("*") as MeshInstance3D
			var mesh: Mesh
			if sample_mi:
				mesh = sample_mi.mesh
			else:
				mesh = sample_node.mesh
			sample_node.queue_free()
			
			if not mesh:
				continue
			
			var multimesh_node := MultiMeshInstance3D.new()
			var multimesh := MultiMesh.new()
			multimesh.mesh = mesh
			multimesh.transform_format = MultiMesh.TRANSFORM_3D
			multimesh.use_colors = true
			multimesh.instance_count = count
			multimesh_node.multimesh = multimesh
			_city.add_child(multimesh_node)
			
			for i in range(count):
				var c: Vector2i = instances[i]
				var connected: bool = sim._is_connected(c)
				var tf := Transform3D.IDENTITY
				tf.origin = _world(c) + Vector3(0, cell * 0.5, 0)
				multimesh.set_instance_transform(i, tf)
				multimesh.set_instance_color(i, base_color if connected else disconnected_color)
		else:
			for c_raw in instances:
				var c: Vector2i = c_raw
				var connected: bool = sim._is_connected(c)
				var node := Models.make(model_path, 0.0, cell)
				Models.tint(node, base_color if connected else disconnected_color)
				node.position = _world(c) + Vector3(0, cell * 0.5, 0)
				_city.add_child(node)
	
	_connection_lines = []
	if _piping_multimesh.multimesh:
		_piping_multimesh.multimesh.instance_count = 0
	
	for conn in sim.connections:
		var a: Vector2i = conn["a"]
		var b: Vector2i = conn["b"]
		var ta: String = sim.type_at(a)
		var tb: String = sim.type_at(b)
		if ta == "" or tb == "":
			continue
		var ca: bool = sim._is_connected(a)
		var cb: bool = sim._is_connected(b)
		if not (ca and cb):
			continue
		
		var pa := _world(a)
		var pb := _world(b)
		var mid := (pa + pb) * 0.5
		var dir := (pb - pa).normalized()
		var dist := pa.distance_to(pb)
		
		var angle: float = atan2(dir.x, dir.z)
		
		if not _piping_multimesh.multimesh:
			continue
		if _piping_multimesh.multimesh.instance_count == 0:
			_piping_multimesh.multimesh.instance_count = 1
		else:
			_piping_multimesh.multimesh.instance_count += 1
		var idx: int = _piping_multimesh.multimesh.instance_count - 1
		
		var tf := Transform3D.IDENTITY
		tf.origin = mid + Vector3(0, 0.3, 0)
		tf = tf.rotated(Vector3(0, 1, 0), angle)
		tf = tf.scaled(Vector3(1.0, 1.0, dist / cell))
		_piping_multimesh.multimesh.set_instance_transform(idx, tf)
		
		var pipe_color: Color = Color("#66aaff") if ta != "storage" and tb != "storage" else Color("#44ff88")
		_piping_multimesh.multimesh.set_instance_color(idx, pipe_color)
	
	if sim.unlocked_modules.has("relay") and not _relay_ring_shown:
		_relay_ring_shown = true

func _update_cursor() -> void:
	_cursor.visible = menu == null and sim.inside(_cursor_cell)
	_connection_preview.visible = false
	
	if _cursor.visible:
		_cursor.position = _world(_cursor_cell) + Vector3(0, 0.1, 0)
		var free := sim.type_at(_cursor_cell) == ""
		var ok: bool = false
		var nearest_connected: Vector2i = Vector2i(-1, -1)
		
		if selected == "abriss":
			ok = not free and sim.type_at(_cursor_cell) != "habitat"
		else:
			ok = free and sim.money >= sim.cost_of(selected) and sim.is_unlocked(selected)
			if ok and selected != "habitat":
				var can_connect: bool = false
				var best_dist: int = 999
				for n in sim._neighbors(_cursor_cell):
					if sim.type_at(n) != "" and sim._is_connected(n):
						can_connect = true
						var dist := _cursor_cell.distance_to(n)
						if dist < best_dist:
							best_dist = dist
							nearest_connected = n
						break
				if not can_connect:
					ok = false
				elif nearest_connected != Vector2i(-1, -1):
					_connection_preview.visible = true
					var from_pos := _world(_cursor_cell) + Vector3(0, 0.2, 0)
					var to_pos := _world(nearest_connected) + Vector3(0, 0.2, 0)
					var line_mesh: ArrayMesh = _connection_preview.mesh as ArrayMesh
					var arrays: Array = []
					arrays.resize(Mesh.ARRAY_MAX)
					arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([from_pos, to_pos])
					line_mesh.clear_surfaces()
					line_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
		
		var mat: StandardMaterial3D = _cursor.material_override as StandardMaterial3D
		if ok:
			mat.albedo_color = Color(0.2, 1.0, 0.2, 0.5)
		elif free:
			mat.albedo_color = Color(1.0, 1.0, 0.2, 0.5)
		else:
			mat.albedo_color = Color(1.0, 0.2, 0.2, 0.5)

func _update_hud() -> void:
	var o2_max: float = float(config["o2_max"]) + sim.o2_buffer
	var energy_max: float = float(config["energy_max"]) + sim.energy_buffer
	
	hud.set_bar("o2", clampf(sim.o2 / o2_max, 0.0, 1.0))
	hud.set_bar("energy", clampf(sim.energy / energy_max, 0.0, 1.0))
	hud.set_bar("research", clampf(sim.research / float(config["research_goal"]), 0.0, 1.0))
	
	var income_rate: float = 0.0
	for x in sim.size():
		for z in sim.size():
			var t: String = sim.type_at(Vector2i(x, z))
			if t != "" and sim._is_connected(Vector2i(x, z)):
				var def: Dictionary = config["types"][t]
				income_rate += float(def.get("income", 0))
	
	hud.set_text("money", "Geld %d  (+%.1f/s)  O₂: %+.1f/s  E: %+.1f/s  F: %+.1f/s" % [int(sim.money), income_rate, sim.o2_rate, sim.energy_rate, sim.research_rate])
	hud.set_text("crew", "Crew %d" % sim.crew)
	hud.set_text("time", "Zeit %d / %d s" % [int(sim.time), int(config["time_limit"])])
	
	var hazard_str: String = "Nächstes Hazard: %.0f s" % max(0.0, sim.hazard_timer)
	var hazard_icon_text: String = ""
	if sim.hazard_warn_timer > 0.0:
		hazard_str = "⚠ %s in %.0f s!" % [sim.hazard_warn_type.capitalize(), sim.hazard_warn_timer]
		match sim.hazard_warn_type:
			"dust":
				hazard_icon_text = "☀"
			"flare":
				hazard_icon_text = "☀"
			"fauna":
				hazard_icon_text = "👁"
	hud.set_text("hazard", hazard_str)
	
	var hazard_icon: Label = hud.get_node_or_null("hazard_icon")
	if hazard_icon:
		hazard_icon.text = hazard_icon_text
	
	var connected_count: int = 0
	var total_count: int = 0
	for x in sim.size():
		for z in sim.size():
			if sim.type_at(Vector2i(x, z)) != "":
				total_count += 1
				if sim._is_connected(Vector2i(x, z)):
					connected_count += 1
	
	if total_count > 0:
		hud.set_text("connection", "Verbunden: %d / %d" % [connected_count, total_count])
	else:
		hud.set_text("connection", "Verbunden: 0 / 0")
	
	var icon: ColorRect = hud.get_node_or_null("connection_icon")
	if icon:
		if total_count == 0:
			icon.color = Color(0.5, 0.5, 0.5, 0.5)
		elif connected_count == total_count:
			icon.color = Color(0.2, 1.0, 0.2, 1.0)
		elif connected_count > 0:
			icon.color = Color(1.0, 1.0, 0.2, 1.0)
		else:
			icon.color = Color(1.0, 0.2, 0.2, 1.0)

func _update_hints(dt: float) -> void:
	if sim.status != "playing":
		return
	_hint_timer += dt
	var hints: Array[String] = [
		"Wähle ein Modul unten, dann tippe ein freies Feld",
		"Solar billig/wetteranfällig, Wind stabiler, Geothermie stark/spät",
		"Warnungen lesen – Gefahren kommen alle 70–100 s!"
	]
	var timings: Array[float] = [5.0, 15.0, 25.0]
	if _hint_index < hints.size() and _hint_timer >= timings[_hint_index]:
		hud.toast(hints[_hint_index], 4.0)
		_hint_index += 1

func _update_research_float(dt: float) -> void:
	if sim.status != "playing":
		return
	_research_float_timer += dt
	if _research_float_timer >= 2.0:
		_research_float_timer = 0.0
		for x in sim.size():
			for z in sim.size():
				var c := Vector2i(x, z)
				var t: String = sim.type_at(c)
				if t == "" or not sim._is_connected(c):
					continue
				var def: Dictionary = config["types"][t]
				var rate: float = float(def.get("research", 0))
				if rate > 0.0:
					var p := _world(c) + Vector3(0, 3.0, 0)
					var color: Color = Color(def.get("color", "#ffffff"))
					Fx3d.float_text(self, p, "+%.1f Forschung/s" % rate, color)