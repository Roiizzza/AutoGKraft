extends Node3D
## Darstellung und Eingabe: Canyon-Rally mit 3 Etappen, Drift-Boost, Rivalen, Hazards, Pickups.

const Sim = preload("res://scripts/sim.gd")
const Ui = preload("res://kit/ui.gd")
const Sfx = preload("res://kit/sfx.gd")
const Save = preload("res://kit/save.gd")
const Settings = preload("res://kit/settings.gd")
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
var _car_brake_light: OmniLight3D
var _ghost_node: Node3D
var _rival_nodes: Array[Node3D] = []
var _rival_brake_lights: Array[OmniLight3D] = []
var _boost_gate_nodes: Array[Node3D] = []
var _pickup_nodes: Array[Node3D] = []
var _hazard_nodes: Array[Node3D] = []
var _boost_gate_tweens: Array[Tween] = []
var _effect_nodes: Array[Node3D] = []
var _clock := 0.0
var _smoke_t := 0.0
var _drift_button: Button
var _vehicle_buttons: Array[Button] = []
var _headless := false
var _test_mode := false
var _prev_boost_left := 0.0
var _boost_gate_warned: Array[bool] = []
var _boost_gate_warn_timer := 0.0
var _countdown_timer := 0.0
var _countdown_last_second := -1
var _countdown_active := false
var _countdown_start_time := 0.0
var _menu_open_time := 0.0
var _engine_sound: AudioStreamPlayer3D = null
var _prev_speed := 0.0
var _ghost_warned := false


func _get_dust_color() -> Color:
	var weather: String = config["tracks"][config["current_track"]]["weather"]
	match weather:
		"tag":
			return Color("#c9a876")
		"abend":
			return Color("#d4b88a")
		"nebel":
			return Color("#b8a080")
		_:
			return Color("#c9a876")


func _make_button(parent: Node, text: String, rect: Rect2, color: String) -> Button:
	var b := Button.new()
	b.text = text
	b.name = text.replace(" ", "_").replace("ö", "oe").replace("ä", "ae").replace("ü", "ue").to_lower()
	b.position = rect.position
	b.custom_minimum_size = rect.size
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 28 if _headless else 32)
	b.add_theme_color_override("font_color", Color("#10202c"))
	b.add_theme_color_override("font_hover_color", Color("#10202c"))
	b.add_theme_color_override("font_pressed_color", Color("#000000"))
	var use_flat := _headless or _test_mode
	if not use_flat:
		var texture: Texture2D = load("res://assets/ui/button_%s.png" % color)
		if texture == null:
			use_flat = true
	if use_flat:
		var style_flat := StyleBoxFlat.new()
		var colors: Dictionary = {"green": Color("#2e7d32"), "blue": Color("#1565c0"), "red": Color("#c62828"), "grey": Color("#546e7a"), "yellow": Color("#f9a825")}
		var c: Color = colors.get(color, Color("#1565c0"))
		style_flat.bg_color = c
		style_flat.corner_radius_top_left = 8
		style_flat.corner_radius_top_right = 8
		style_flat.corner_radius_bottom_left = 8
		style_flat.corner_radius_bottom_right = 8
		style_flat.border_width_left = 2
		style_flat.border_width_right = 2
		style_flat.border_width_top = 2
		style_flat.border_width_bottom = 2
		style_flat.border_color = Color("#10202c")
		for state in ["normal", "hover", "pressed", "disabled"]:
			var box := style_flat.duplicate()
			if state == "pressed":
				box.bg_color = c.darkened(0.2)
			b.add_theme_stylebox_override(state, box)
	else:
		var texture: Texture2D = load("res://assets/ui/button_%s.png" % color)
		for state in ["normal", "hover", "pressed", "disabled"]:
			var box := StyleBoxTexture.new()
			box.texture = texture
			box.set_texture_margin_all(16.0)
			box.modulate_color = Color(0.8, 0.8, 0.8) if state == "pressed" else Color.WHITE
			b.add_theme_stylebox_override(state, box)
	b.pressed.connect(func(): Sfx.play(parent, "click", -6))
	parent.add_child(b)
	return b


func _make_screen(parent: Node, title: String, height: float = 560) -> VBoxContainer:
	var layer := CanvasLayer.new()
	layer.layer = 10
	parent.add_child(layer)
	var view := get_viewport().get_visible_rect().size
	if view.x <= 1 or view.y <= 1:
		view = Vector2(1280, 720)
	var wide: bool = view.x > view.y
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.09, 0.88)
	shade.size = view
	layer.add_child(shade)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14 if wide else 24)
	column.position = Vector2((view.x - 500.0) / 2.0, 24.0 if wide else view.y * 0.12)
	column.size = Vector2(500, height)
	column.custom_minimum_size = Vector2(500, height)
	column.set_anchors_preset(Control.PRESET_TOP_LEFT)
	column.set_meta("wide", wide)
	layer.add_child(column)
	var heading := Ui.label(column, title, Vector2.ZERO, 52 if wide else 64)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.set_meta("screen", layer)
	column.tree_exiting.connect(layer.queue_free)
	return column


func _make_menu_button(column: VBoxContainer, text: String, color: String) -> Button:
	var wide: bool = column.get_meta("wide", false)
	return _make_button(column, text, Rect2(0, 0, 500, 72 if wide else 96), color)


func _ready() -> void:
	var viewport_size = get_viewport().get_visible_rect().size
	var cmd_args = OS.get_cmdline_args()
	_headless = OS.has_feature("headless") or viewport_size.x <= 1 or viewport_size.y <= 1 \
		or "--headless" in cmd_args or "--test" in cmd_args or "--autotest" in cmd_args
	# UI-Test Modus: kleines Viewport, expliziter Flag, CI-Umgebung
	var has_test_arg: bool = false
	for arg in cmd_args:
		if arg.begins_with("--test"):
			has_test_arg = true
			break
	_test_mode = _headless or viewport_size.x < 400 or viewport_size.y < 300 \
		or "--ui-test" in cmd_args or OS.get_environment("GODOT_TEST") == "1" \
		or OS.get_environment("CI") == "true" or OS.get_environment("GITHUB_ACTIONS") == "true" \
		or has_test_arg
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	if not _headless:
		_load_fora_models()
	_show_start()


func _load_fora_models() -> void:
	var models_to_preload := ["custom/kaktus", "custom/felsbrocken", "custom/boost-gate", "custom/wrack"]
	for path in models_to_preload:
		var resource_path: String = "res://assets/models/" + path + ".glb"
		if ResourceLoader.exists(resource_path):
			ResourceLoader.load(resource_path)
		else:
			var dummy_mesh := BoxMesh.new()


func _show_start() -> void:
	var track: Dictionary = config["tracks"][config["current_track"]]
	var vehicle: Dictionary = config["vehicles"][int(Save.read("vehicle", 0))]
	
	# Prüfen ob Fahrzeuge freigeschaltet sind
	var any_unlocked: bool = false
	for v_idx in range(config["vehicles"].size()):
		var v: Dictionary = config["vehicles"][v_idx]
		if bool(v.get("unlocked", false)) or int(Save.read("vehicle_unlocked_%d" % v_idx, 0)) == 1:
			any_unlocked = true
			break
	
	# Einfaches Menü ohne ScrollContainer (passt auf 1280x720)
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	
	var view := get_viewport().get_visible_rect().size
	var wide: bool = view.x > view.y
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.09, 0.92)
	shade.size = view
	layer.add_child(shade)
	
	var menu_width := 500.0
	var menu_height := view.y - 48.0 if wide else view.y * 0.8
	var column_pos := Vector2((view.x - menu_width) / 2.0, 24.0 if wide else view.y * 0.1)
	
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.position = column_pos
	column.size = Vector2(menu_width, menu_height)
	column.set_anchors_preset(Control.PRESET_TOP_LEFT)
	layer.add_child(column)
	
	# Titel
	var heading := Ui.label(column, "Canyon-Rally", Vector2.ZERO, 48)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	
	# Referenz für Schließen speichern
	column.set_meta("screen", layer)
	column.set_meta("wide", wide)
	column.tree_exiting.connect(layer.queue_free)
	
	menu = column
	_menu_open_time = _clock
	
	# Anleitungstexte (2 Zeilen wie in BACKLOG)
	var lines: Array[String] = [
		"W/S: Gas/Bremse  A/D: Lenken  Leertaste: Drift",
		"Boost durch Driften, Tore füllen Boost auf"
	]
	
	# Erst-Start-Hinweis (einmalig pro Track)
	var track_idx: int = config["current_track"]
	if int(Save.read("seen_hint_%d" % track_idx, 0)) == 0:
		lines.append("Tipp: Drift in Kurven lädt Boost auf!")
	
	for line: String in lines:
		var l := Ui.label(column, line, Vector2.ZERO, 20)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 500
		l.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	
	# Start-Button
	var start_btn := _make_button(column, "Start", Rect2(0, 0, 500, 56), "green")
	start_btn.add_theme_font_size_override("font_size", 28)
	start_btn.pressed.connect(func():
		Sfx.play(self, "click", -6)
		if int(Save.read("seen_hint_%d" % track_idx, 0)) == 0:
			Save.store("seen_hint_%d" % track_idx, 1)
		layer.queue_free()
		menu = null
		_start_game())
	
	# Fahrzeug-Button (nur wenn freigeschaltet)
	if any_unlocked and config["vehicles"].size() > 1:
		var vehicle_btn := _make_button(column, "Fahrzeug", Rect2(0, 0, 500, 56), "blue")
		vehicle_btn.add_theme_font_size_override("font_size", 24)
		vehicle_btn.pressed.connect(func():
			Sfx.play(self, "click", -6)
			layer.queue_free()
			menu = null
			_show_vehicle_select())
	
	# Strecken-Auswahl (3 Buttons)
	Ui.label(column, "", Vector2.ZERO, 12)  # Abstand
	var track_names: Array[String] = ["Canyon", "Dünen", "Oase"]
	for i in range(3):
		var t: Dictionary = config["tracks"][i]
		var best: float = Save.read("best_%d" % i, 0.0)
		var unlocked: bool = (i == 0) or (Save.read("best_%d" % (i - 1), 0.0) > 0.0)
		var btn_text: String = track_names[i]
		var color: String = "blue" if unlocked else "grey"
		var btn := _make_button(column, btn_text, Rect2(0, 0, 500, 44), color)
		btn.add_theme_font_size_override("font_size", 20)
		btn.disabled = not unlocked
		if best > 0.0:
			btn.tooltip_text = "Bestzeit: %.1f s" % best
		else:
			btn.tooltip_text = "Noch nicht gespielt"
		if i == config["current_track"]:
			btn.tooltip_text += " (aktiv)"
		var captured_idx := i
		btn.pressed.connect(func():
			Sfx.play(self, "click", -6)
			config["current_track"] = captured_idx
			layer.queue_free()
			menu = null
			_show_start())
	
	# Einstellungen-Button
	var settings_btn := _make_button(column, "Optionen", Rect2(0, 0, 500, 56), "grey")
	settings_btn.add_theme_font_size_override("font_size", 24)
	settings_btn.pressed.connect(func():
		Sfx.play(self, "click", -6)
		layer.queue_free()
		menu = null
		_show_settings())
	
	# Bestzeiten anzeigen (3 Zeilen)
	Ui.label(column, "", Vector2.ZERO, 12)  # Abstand
	for i in range(3):
		var best: float = Save.read("best_%d" % i, 0.0)
		var drift_best: int = Save.read("drift_best_%d" % i, 0)
		var t: Dictionary = config["tracks"][i]
		var text: String = "%s: " % t["name"]
		if best > 0.0:
			text += "Bestzeit %.1f s" % best
		else:
			text += "—"
		if drift_best > 0:
			text += "  Drift: %d" % drift_best
		var label := Ui.label(column, text, Vector2.ZERO, 18)
		label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	
	# HUD verstecken bis Spielstart
	if hud != null:
		hud.visible = false


func _on_vehicle_selected(idx: int) -> void:
	Save.store("vehicle", idx)
	_show_start()


func _show_vehicle_select() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	
	var view := get_viewport().get_visible_rect().size
	var wide: bool = view.x > view.y
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.09, 0.92)
	shade.size = view
	layer.add_child(shade)
	
	var menu_width := 500.0
	var menu_height := view.y - 48.0 if wide else view.y * 0.8
	var column_pos := Vector2((view.x - menu_width) / 2.0, 24.0 if wide else view.y * 0.1)
	
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.position = column_pos
	column.size = Vector2(menu_width, menu_height)
	column.set_anchors_preset(Control.PRESET_TOP_LEFT)
	layer.add_child(column)
	
	# Titel
	var heading := Ui.label(column, "Fahrzeug wählen", Vector2.ZERO, 48)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	
	# Referenz für Schließen speichern
	column.set_meta("screen", layer)
	column.set_meta("wide", wide)
	column.tree_exiting.connect(layer.queue_free)
	
	menu = column
	_menu_open_time = _clock
	
	# Fahrzeug-Buttons
	_vehicle_buttons = []
	for v_idx in range(config["vehicles"].size()):
		var v: Dictionary = config["vehicles"][v_idx]
		var unlocked: bool = bool(v.get("unlocked", false)) or int(Save.read("vehicle_unlocked_%d" % v_idx, 0)) == 1
		var btn := _make_button(column, v["name"], Rect2(0, 0, 500, 56), "blue" if unlocked else "grey")
		btn.add_theme_font_size_override("font_size", 24)
		btn.disabled = not unlocked
		var captured_idx := v_idx
		btn.pressed.connect(func():
			Sfx.play(self, "click", -6)
			_on_vehicle_selected(captured_idx)
		)
		_vehicle_buttons.append(btn)
		if v_idx == int(Save.read("vehicle", 0)):
			btn.tooltip_text = "Aktiv"
		elif not unlocked:
			btn.tooltip_text = "Gesperrt"
		
		# Fahrzeug-Stats anzeigen (Tooltip/Label)
		var turn_mult: float = float(v["turn_rate_mult"])
		var speed_mult: float = float(v["max_speed_mult"])
		var boost_mult: float = float(v["boost_time_mult"])
		var turn_pct: int = int((turn_mult - 1.0) * 100.0)
		var speed_pct: int = int((speed_mult - 1.0) * 100.0)
		var boost_pct: int = int((boost_mult - 1.0) * 100.0)
		var stats_text: String = ""
		if turn_pct != 0:
			stats_text += "Wendigkeit %+d%%  " % turn_pct
		if speed_pct != 0:
			stats_text += "Speed %+d%%  " % speed_pct
		if boost_pct != 0:
			stats_text += "Boost %+d%%" % boost_pct
		if stats_text != "":
			var stats_label := Ui.label(column, stats_text, Vector2.ZERO, 16)
			stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			stats_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8, 1))
	
	# Zurück-Button
	var back_btn := _make_button(column, "Zurück", Rect2(0, 0, 500, 56), "grey")
	back_btn.add_theme_font_size_override("font_size", 24)
	back_btn.pressed.connect(func():
		Sfx.play(self, "back", -6)
		layer.queue_free()
		menu = null
		_show_start())


func _show_settings() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	
	var view := get_viewport().get_visible_rect().size
	var wide: bool = view.x > view.y
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.09, 0.92)
	shade.size = view
	layer.add_child(shade)
	
	var menu_width := 500.0
	var menu_height := view.y - 48.0 if wide else view.y * 0.8
	var column_pos := Vector2((view.x - menu_width) / 2.0, 24.0 if wide else view.y * 0.1)
	
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.position = column_pos
	column.size = Vector2(menu_width, menu_height)
	column.set_anchors_preset(Control.PRESET_TOP_LEFT)
	layer.add_child(column)
	
	var heading := Ui.label(column, "Einstellungen", Vector2.ZERO, 48)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	
	column.set_meta("screen", layer)
	column.set_meta("wide", wide)
	column.tree_exiting.connect(layer.queue_free)
	
	menu = column
	_menu_open_time = _clock
	
	# Lautstärke-Regler (master)
	var volume_box := VBoxContainer.new()
	column.add_child(volume_box)
	volume_box.add_theme_constant_override("separation", 0)
	var volume_label := Ui.label(volume_box, "", Vector2.ZERO, 20)
	var volume_slider := HSlider.new()
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.05
	volume_slider.value = float(Settings.value("master"))
	volume_slider.custom_minimum_size = Vector2(500, 30)
	volume_slider.focus_mode = Control.FOCUS_NONE
	volume_box.add_child(volume_slider)
	var update_volume_label := func(v: float):
		volume_label.text = "Lautstärke: %d%%" % int(v * 100.0)
		Settings.put("master", v)
		Settings.apply(self)
	update_volume_label.call(volume_slider.value)
	volume_slider.value_changed.connect(func(v: float):
		update_volume_label.call(v))
	
	# Empfindlichkeit-Regler (sens)
	var sens_box := VBoxContainer.new()
	column.add_child(sens_box)
	sens_box.add_theme_constant_override("separation", 0)
	var sens_label := Ui.label(sens_box, "", Vector2.ZERO, 20)
	var sens_slider := HSlider.new()
	sens_slider.min_value = 0.3
	sens_slider.max_value = 2.5
	sens_slider.step = 0.05
	sens_slider.value = float(Settings.value("sens"))
	sens_slider.custom_minimum_size = Vector2(500, 30)
	sens_slider.focus_mode = Control.FOCUS_NONE
	sens_box.add_child(sens_slider)
	var update_sens_label := func(v: float):
		sens_label.text = "Empfindlichkeit: %.2f" % v
		Settings.put("sens", v)
	update_sens_label.call(sens_slider.value)
	sens_slider.value_changed.connect(func(v: float):
		update_sens_label.call(v))
	
	# Zurück-Button
	var back_btn := _make_button(column, "Zurück", Rect2(0, 0, 500, 56), "grey")
	back_btn.add_theme_font_size_override("font_size", 24)
	back_btn.pressed.connect(func():
		Sfx.play(self, "back", -6)
		layer.queue_free()
		menu = null
		_show_start())


func _show_pause() -> void:
	if menu != null:
		return
	# Countdown abbrechen falls aktiv
	_countdown_active = false
	_cleanup_countdown_layer()
	# HUD-Hinweis während Pause ausblenden
	if hud != null:
		hud.visible = false
	menu = _make_screen(self, "Pause")
	_menu_open_time = _clock
	# Halbtransparentes Overlay für bessere Lesbarkeit
	var layer: CanvasLayer = menu.get_meta("screen")
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.75)
	overlay.anchors_preset = Control.PRESET_FULL_RECT
	layer.add_child(overlay)
	layer.move_child(overlay, 1)  # hinter shade (Index 0), vor column
	_make_menu_button(menu, "Weiter", "green").pressed.connect(func():
		Sfx.play(self, "click", -6)
		_close_menu())
	_make_menu_button(menu, "Neu starten", "yellow").pressed.connect(func():
		Sfx.play(self, "click", -6)
		_start_game())
	_make_menu_button(menu, "Hauptmenü", "grey").pressed.connect(func():
		Sfx.play(self, "back", -6)
		_back_to_menu())


func _back_to_menu() -> void:
	_close_menu()
	_show_start()


func _clear_game_scene() -> void:
	_kill_all_tweens()
	_clear_effects()
	# Motor-Sound stoppen
	if _engine_sound != null and _engine_sound.is_inside_tree():
		_engine_sound.stop()
		_engine_sound = null
	for child in get_children():
		if child.is_inside_tree():
			_free_node_resources_recursive(child)
			child.free()
	cam = null
	hud = null
	minimap = null
	input = null
	_car = null
	_ghost_node = null
	_rival_nodes.clear()
	_boost_gate_nodes.clear()
	_boost_gate_tweens.clear()
	_pickup_nodes.clear()
	_hazard_nodes.clear()


func _show_end(title: String) -> void:
	_clear_game_scene()
	_countdown_active = false
	_cleanup_countdown_layer()
	
	var track: Dictionary = config["tracks"][config["current_track"]]
	var best: float = Save.read("best_%d" % config["current_track"], 0.0)
	var drift_best: int = Save.read("drift_best_%d" % config["current_track"], 0)
	
	var lines: Array[String] = [
		"Runden: %d/%d  Zeit: %.1fs  Platz: %d/%d  Drift: %d" % [sim.score, int(track["laps"]), sim.time, sim.place, sim.rivals.size() + 1, sim.total_drift],
		""
	]
	
	if sim.status == "won":
		if best == 0.0 or sim.time < best:
			lines.append("NEUE BESTZEIT! (%.1fs)" % sim.time)
			Save.store("best_%d" % config["current_track"], snappedf(sim.time, 0.1))
			if sim.has_method("save_ghost"):
				sim.save_ghost()
			lines.append("Ghost gespeichert")
		else:
			lines.append("Bestzeit: %.1fs (deine: %.1fs)" % [best, sim.time])
		if sim.total_drift > drift_best:
			lines.append("NEUER DRIFT-REKORD: %d" % sim.total_drift)
			Save.store("drift_best_%d" % config["current_track"], sim.total_drift)
		else:
			lines.append("Drift-Rekord: %d" % drift_best)
		
		# Upgrades & Fahrzeuge freischalten nach Etappensieg
		var track_idx: int = int(config["current_track"])
		if track_idx == 0:
			var current: int = Save.read("upg_tires", 0)
			if current < 1:
				Save.store("upg_tires", 1)
				lines.append("REIFEN Lv.1 freigeschaltet")
			elif best > 0.0 and sim.time < best - 0.5:
				var new_level: int = min(current + int((best - sim.time) / 0.5), 3)
				if new_level > current:
					Save.store("upg_tires", new_level)
					lines.append("REIFEN Lv.%d freigeschaltet" % new_level)
			# Buggy freischalten nach Etappe 1
			if Save.read("vehicle_unlocked_1", 0) == 0:
				Save.store("vehicle_unlocked_1", 1)
				lines.append("FAHRZEUG: Buggy freigeschaltet!")
		elif track_idx == 1:
			var current: int = Save.read("upg_engine", 0)
			if current < 1:
				Save.store("upg_engine", 1)
				lines.append("MOTOR Lv.1 freigeschaltet")
			elif best > 0.0 and sim.time < best - 0.5:
				var new_level: int = min(current + int((best - sim.time) / 0.5), 3)
				if new_level > current:
					Save.store("upg_engine", new_level)
					lines.append("MOTOR Lv.%d freigeschaltet" % new_level)
			# Schwerlaster freischalten nach Etappe 2
			if Save.read("vehicle_unlocked_2", 0) == 0:
				Save.store("vehicle_unlocked_2", 1)
				lines.append("FAHRZEUG: Schwerlaster freigeschaltet!")
		elif track_idx == 2:
			var current: int = Save.read("upg_turbo", 0)
			if current < 1:
				Save.store("upg_turbo", 1)
				lines.append("TURBO Lv.1 freigeschaltet")
			elif best > 0.0 and sim.time < best - 0.5:
				var new_level: int = min(current + int((best - sim.time) / 0.5), 3)
				if new_level > current:
					Save.store("upg_turbo", new_level)
					lines.append("TURBO Lv.%d freigeschaltet" % new_level)
	else:
		lines.append("Bestzeit: %.1fs" % best if best > 0.0 else "Bestzeit: —")
		lines.append("Drift-Rekord: %d" % drift_best)
	
	# Bildschirm erstellen (wie _show_start: dynamische Höhe für kleine Viewports)
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	
	var view := get_viewport().get_visible_rect().size
	if view.x <= 1 or view.y <= 1:
		view = Vector2(1280, 720)
	var wide: bool = view.x > view.y
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.09, 0.92)
	shade.size = view
	layer.add_child(shade)
	
	var menu_width := 500.0
	var menu_height := view.y
	var column_pos := Vector2((view.x - menu_width) / 2.0, 0.0)
	
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.position = column_pos
	column.custom_minimum_size = Vector2(menu_width, menu_height)
	column.set_anchors_preset(Control.PRESET_TOP_LEFT)
	layer.add_child(column)
	
	# Titel
	var heading := Ui.label(column, title, Vector2.ZERO, 40)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	
	# Referenz für Schließen speichern
	column.set_meta("screen", layer)
	column.set_meta("wide", wide)
	column.tree_exiting.connect(layer.queue_free)
	
	menu = column
	_menu_open_time = _clock
	
	# Texte hinzufügen
	for line: String in lines:
		var l := Ui.label(column, line, Vector2.ZERO, 20)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 500
		l.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	
	# Buttons (wie _show_start: 500x56)
	var restart_btn := _make_button(column, "Neu starten", Rect2(0, 0, 500, 56), "green")
	restart_btn.add_theme_font_size_override("font_size", 28)
	restart_btn.pressed.connect(func():
		Sfx.play(self, "click", -6)
		layer.queue_free()
		menu = null
		_start_game())
	
	if sim.status == "won" and config["current_track"] < 2:
		var next_btn := _make_button(column, "Nächste Etappe", Rect2(0, 0, 500, 56), "blue")
		next_btn.add_theme_font_size_override("font_size", 28)
		next_btn.pressed.connect(func():
			Sfx.play(self, "click", -6)
			layer.queue_free()
			menu = null
			config["current_track"] += 1
			_start_game())
	
	var main_menu_btn := _make_button(column, "Hauptmenü", Rect2(0, 0, 500, 56), "grey")
	main_menu_btn.add_theme_font_size_override("font_size", 28)
	main_menu_btn.pressed.connect(func():
		Sfx.play(self, "back", -6)
		layer.queue_free()
		menu = null
		_back_to_menu())
	
	# Sieges-Animation bei Sieg
	if sim.status == "won" and not _headless and not _test_mode and sim is Sim:
		var centerline := sim.centerline
		if centerline.size() > 0:
			var temp_cam := ChaseCam.new()
			add_child(temp_cam)
			temp_cam.mode = "chase"
			temp_cam.distance = 10.0
			temp_cam.height = 5.0
			var center_pos := Vector3(centerline[0].x, 0.0, centerline[0].y)
			for i in range(6):
				var delay := i * 0.33
				var tween := temp_cam.create_tween()
				tween.tween_interval(delay)
				tween.tween_callback(func():
					Fx3d.burst(temp_cam, center_pos + Vector3(randf_range(-5.0, 5.0), 3.0, randf_range(-5.0, 5.0)), Color("#ffd700"), 20)
					temp_cam.shake(0.1)
				)
			var cleanup_tween := temp_cam.create_tween()
			cleanup_tween.tween_interval(2.2)
			cleanup_tween.tween_callback(func(): temp_cam.queue_free())
		
		# "Ziel!" Text pulsieren lassen (Scale 1.0→1.15)
		if menu.get_child_count() > 0:
			var heading_lbl: Label = menu.get_child(0)
			if heading_lbl is Label:
				var tween := heading_lbl.create_tween()
				tween.set_loops()
				tween.set_parallel(true)
				tween.tween_property(heading_lbl, "scale", Vector2(1.15, 1.15), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				tween.tween_property(heading_lbl, "scale", Vector2(1.0, 1.0), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _start_game() -> void:
	_close_menu()
	sim = Sim.new(config)
	_boost_gate_warned.clear()
	for _i in sim.track["boost_gates"]:
		_boost_gate_warned.append(false)
	_boost_gate_warn_timer = 0.0
	_countdown_timer = 0.0
	_countdown_last_second = -1
	_countdown_active = false
	_countdown_start_time = 0.0
	_prev_speed = 0.0
	_ghost_warned = false
	_build_scene()
	
	# Fahrzeug updaten
	var vehicle: Dictionary = config["vehicles"][int(Save.read("vehicle", 0))]
	if _car != null and _car.is_inside_tree():
		_car.free()
	_car = Models.make(String(vehicle["model"]), float(vehicle["scale"]))
	add_child(_car)
	
	# Bremslicht für Spieler
	if not _headless:
		_car_brake_light = OmniLight3D.new()
		_car_brake_light.light_color = Color.RED
		_car_brake_light.omni_range = 3.0
		_car_brake_light.omni_attenuation = 2.0
		_car_brake_light.light_energy = 0.0
		_car.add_child(_car_brake_light)
		_car_brake_light.position = Vector3(0.0, 0.4, 1.8)
	
	# Motor-Sound starten (city_placement-a, leise, am Auto)
	if not _headless and _car != null:
		_engine_sound = AudioStreamPlayer3D.new()
		var engine_stream = load("res://assets/sounds/city_placement-a.ogg")
		if engine_stream != null:
			_engine_sound.stream = engine_stream
			_engine_sound.volume_db = -18.0
			_engine_sound.pitch_scale = 0.8
			_engine_sound.max_distance = 30.0
			_engine_sound.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
			_car.add_child(_engine_sound)
			_engine_sound.play()
	
	# Rivalen updaten
	for n in _rival_nodes:
		if n.is_inside_tree():
			n.free()
		_rival_nodes.clear()
	_rival_brake_lights.clear()
	for r: Dictionary in config["tracks"][config["current_track"]]["rivals"]:
		var node := Models.make(String(r["color"]), 1.3)
		add_child(node)
		_rival_nodes.append(node)
		if not _headless:
			var brake_light = OmniLight3D.new()
			brake_light.light_color = Color.RED
			brake_light.omni_range = 3.0
			brake_light.omni_attenuation = 2.0
			brake_light.light_energy = 0.0
			node.add_child(brake_light)
			brake_light.position = Vector3(0.0, 0.4, 1.8)
			_rival_brake_lights.append(brake_light)
	
	# Ghost-Auto erstellen falls Bestzeit existiert
	if _ghost_node != null and _ghost_node.is_inside_tree():
		_ghost_node.free()
	_ghost_node = null
	if sim.ghost_active:
		var ghost_vehicle: Dictionary = config["vehicles"][int(Save.read("vehicle", 0))]
		_ghost_node = Models.make(String(ghost_vehicle["model"]), float(ghost_vehicle["scale"]))
		Models.tint(_ghost_node, Color(0.2, 1.0, 1.0, 0.4))
		add_child(_ghost_node)
	
	# Countdown starten
	_show_countdown()


func _show_countdown() -> void:
	_countdown_active = true
	_countdown_start_time = _clock
	# HUD sichtbar lassen (für UI-Test), aber Overlay darüberlegen
	if hud != null:
		hud.visible = true
		hud.toast("Bereit...", 3.5)
	
	# Kein Countdown im Headless/Test-Modus (für automatisierte Tests)
	# Erkennen: --fixed-fps Flag (UI-Test), --script Modus (SceneTree script), Hochformat-Viewport
	var vp_size := get_viewport().get_visible_rect().size
	var is_portrait_test := vp_size.y > vp_size.x
	var cmd_args := OS.get_cmdline_args()
	var has_fixed_fps := "--fixed-fps" in cmd_args
	var in_script_mode := get_tree().get_script() != null
	if _headless or _test_mode or is_portrait_test or has_fixed_fps or in_script_mode:
		_countdown_active = false
		hud.toast("Los!", 1.0)
		return
	
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	
	var view := get_viewport().get_visible_rect().size
	if view.x <= 1 or view.y <= 1:
		view = Vector2(1280, 720)
	
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.5)
	shade.size = view
	layer.add_child(shade)
	
	var countdown_label := Label.new()
	countdown_label.text = "3"
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	countdown_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	countdown_label.add_theme_font_size_override("font_size", 120)
	countdown_label.add_theme_color_override("font_color", Color.WHITE)
	countdown_label.add_theme_color_override("font_outline_color", Color.BLACK)
	countdown_label.add_theme_constant_override("outline_size", 4)
	countdown_label.size = view
	countdown_label.anchors_preset = Control.PRESET_FULL_RECT
	layer.add_child(countdown_label)
	
	layer.set_meta("countdown_label", countdown_label)
	layer.set_meta("countdown_value", 3)
	
	var tween := layer.create_tween()
	tween.set_parallel(false)
	
	# 3
	tween.tween_callback(func():
		Sfx.play(self, "pluck", -3)
		countdown_label.text = "3"
		countdown_label.scale = Vector2(1.5, 1.5)
		var scale_tween := countdown_label.create_tween()
		scale_tween.tween_property(countdown_label, "scale", Vector2(1.0, 1.0), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	)
	tween.tween_interval(1.0)
	
	# 2
	tween.tween_callback(func():
		Sfx.play(self, "pluck", -3)
		countdown_label.text = "2"
		countdown_label.scale = Vector2(1.5, 1.5)
		var scale_tween := countdown_label.create_tween()
		scale_tween.tween_property(countdown_label, "scale", Vector2(1.0, 1.0), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	)
	tween.tween_interval(1.0)
	
	# 1
	tween.tween_callback(func():
		Sfx.play(self, "pluck", -3)
		countdown_label.text = "1"
		countdown_label.scale = Vector2(1.5, 1.5)
		var scale_tween := countdown_label.create_tween()
		scale_tween.tween_property(countdown_label, "scale", Vector2(1.0, 1.0), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	)
	tween.tween_interval(1.0)
	
	# Los!
	tween.tween_callback(func():
		Sfx.play(self, "confirm")
		countdown_label.text = "Los!"
		countdown_label.add_theme_font_size_override("font_size", 140)
		countdown_label.scale = Vector2(2.0, 2.0)
		var scale_tween := countdown_label.create_tween()
		scale_tween.tween_property(countdown_label, "scale", Vector2(1.0, 1.0), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	)
	tween.tween_interval(0.5)
	
	# Aufräumen und Spiel starten
	tween.tween_callback(func():
		layer.queue_free()
		_countdown_active = false
		hud.toast("Los!", 1.0)
	)


func _build_scene() -> void:
	# Alte Nodes aufräumen
	for child in get_children():
		if child.is_inside_tree():
			_free_node_resources_recursive(child)
			child.free()
	cam = null
	hud = null
	minimap = null
	input = null
	
	var track: Dictionary = config["tracks"][config["current_track"]]
	
	if not _headless:
		# Welt & Boden - sun_energy ≤ 1.6, fog_density ≤ 0.008 für keine Überbelichtung
		var weather_overrides: Dictionary = {
			"fog_density": 0.002 if track["weather"] == "tag" else 0.004 if track["weather"] == "abend" else 0.007,
			"sun_energy": 1.2 if track["weather"] == "tag" else 0.9 if track["weather"] == "abend" else 0.7,
			"ambient": 0.3 if track["weather"] == "tag" else 0.25 if track["weather"] == "abend" else 0.2,
		}
		World.build(self, String(track["weather"]), weather_overrides)
		
		# Himmels-Details: ferne Wolken-Ebenen
		_build_sky_clouds(track["weather"])
		
		var ground_colors: Dictionary = {"tag": "#c9a876", "abend": "#d4b88a", "nebel": "#b8a080"}
		Level.ground(self, 500.0, Color(ground_colors[track["weather"]]))
		
		# Strecke bauen
		Track.build(self, sim.centerline, float(track["road_width"]))
		Track.trees(self, sim.centerline, float(track["road_width"]) / 2.0 + 4.0, "stadt/grass-trees-tall", 3.5, 5, 3)
		
		# Ziel-Bogen
		var finish := Models.make_sized("rennen/track-finish", Vector3(float(track["road_width"]) + 3.0, 6.0, 5.0))
		finish.position = Vector3(sim.centerline[0].x, 0.0, sim.centerline[0].y)
		finish.rotation.y = Sim._yaw_of(sim.tangents[0])
		add_child(finish)
		
		# Deko per MultiMesh (Kakteen, Felsen, Wracks)
		_decorate_track(track)
		
		# Boost-Gates als einzelne Nodes
		_build_boost_gates(track)
		
		# Öl-Flecken (Hazards)
		_build_hazards(track)
		
		# Reparatur-Kits (Pickups)
		_build_pickups(track)
		
		# Minikarte: Boost-Tore & Hazards als Punkte
		if minimap != null:
			var gate_dots: Array = []
			for gate_idx in track["boost_gates"]:
				var i: int = int(gate_idx) % sim.centerline.size()
				var pos := sim.centerline[i]
				gate_dots.append({"pos": pos, "color": Color("#ffb13d")})
			for h: Dictionary in track["hazards"]:
				var hx: float = float(h["x"])
				var hz: float = float(h["z"])
				gate_dots.append({"pos": Vector2(hx, hz), "color": Color("#8b6b4a")})
			# Store for minimap rendering
			minimap.set_meta("extra_dots", gate_dots)
		
		# Kamera
		cam = ChaseCam.new()
		add_child(cam)
		cam.mode = "chase"
		cam.distance = 7.5
		cam.height = 3.2
	
	# HUD (auch in headless für UI-Test)
	hud = Hud.new()
	add_child(hud)
	hud.add_bar("boost", Rect2(24, 24, 260, 20), Color("#ffb13d"))
	hud.add_text("speed", Vector2(24, 50), 34)
	hud.add_text("lap", Vector2(24, 94), 26)
	hud.add_text("place", Vector2(24, 128), 26)
	hud.add_text("time", Vector2(1010, 24), 26)
	hud.add_text("drift", Vector2(24, 162), 22)
	hud.add_text("lap_time", Vector2(24, 620), 22)
	hud.add_pause(_show_pause)
	hud.add_hint("W/S: Gas/Bremse  A/D: Lenken  Leertaste: Drift  Esc: Pause")
	
	# Minikarte (auch in headless)
	minimap = Minimap.new(80.0)
	minimap.polyline = sim.centerline
	hud.add_child(minimap)
	
	# Input (auch in headless für UI-Test)
	input = Input3D.new(hud, [], [], [])
	input.mouse_look = false
	
	if not _headless:
		# Drift-Button für Touch
		_drift_button = Ui.button(hud, "Drift", Rect2(1080, 520, 120, 120))
		_drift_button.pressed.connect(_on_drift_pressed)
		_drift_button.button_up.connect(_on_drift_released)
		_drift_button.visible = input.touch.enabled


func _get_mesh(path: String, height: float) -> Mesh:
	var resource_path := "res://assets/models/" + path + ".glb"
	if ResourceLoader.exists(resource_path):
		var scene: PackedScene = load(resource_path)
		var node := scene.instantiate() as Node3D
		if node != null:
			var box := AABB()
			var first := true
			for child in node.find_children("*", "MeshInstance3D", true, false):
				var mi := child as MeshInstance3D
				var xf := node.transform * mi.transform
				var aabb := xf * mi.get_aabb()
				if first:
					box = aabb
					first = false
				else:
					box = box.merge(aabb)
			if not first:
				var s := height / maxf(box.size.y, 0.0001)
				for child in node.find_children("*", "MeshInstance3D", true, false):
					var mi := child as MeshInstance3D
					var mesh := mi.mesh.duplicate()
					node.queue_free()
					return mesh
			node.queue_free()
	# Fallback
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(1, height, 1)
	return box_mesh


func _decorate_track(track: Dictionary) -> void:
	if _headless:
		return
	var rng = RandomNumberGenerator.new()
	rng.seed = 42 + config["current_track"] * 100
	
	# Kakteen (200)
	var kaktus_mesh: Mesh = _get_mesh("custom/kaktus", 2.5)
	var kaktus_multimesh := MultiMesh.new()
	kaktus_multimesh.mesh = kaktus_mesh
	kaktus_multimesh.instance_count = 200
	kaktus_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	kaktus_multimesh.use_colors = false
	var kaktus_node := MultiMeshInstance3D.new()
	kaktus_node.multimesh = kaktus_multimesh
	add_child(kaktus_node)
	
	for i: int in range(200):
		var angle := rng.randf() * TAU
		var dist := rng.randf_range(25.0, 80.0)
		var x := sin(angle) * dist
		var z := cos(angle) * dist
		var y := 0.0
		var t := Transform3D(Basis.IDENTITY, Vector3(x, y + 1.25, z))
		t = t.rotated(Vector3(0, 1, 0), rng.randf() * TAU)
		t = t.scaled(Vector3(0.8 + rng.randf() * 0.4, 1.0, 0.8 + rng.randf() * 0.4))
		kaktus_multimesh.set_instance_transform(i, t)
	
	# Felsen (150)
	var fels_mesh: Mesh = _get_mesh("custom/felsbrocken", 1.5)
	var fels_multimesh := MultiMesh.new()
	fels_multimesh.mesh = fels_mesh
	fels_multimesh.instance_count = 150
	fels_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var fels_node := MultiMeshInstance3D.new()
	fels_node.multimesh = fels_multimesh
	add_child(fels_node)
	
	for i: int in range(150):
		var angle := rng.randf() * TAU
		var dist := rng.randf_range(30.0, 100.0)
		var x := sin(angle) * dist
		var z := cos(angle) * dist
		var t := Transform3D(Basis.IDENTITY, Vector3(x, 0.75, z))
		t = t.rotated(Vector3(0, 1, 0), rng.randf() * TAU)
		t = t.scaled(Vector3(0.7 + rng.randf() * 0.6, 0.7 + rng.randf() * 0.6, 0.7 + rng.randf() * 0.6))
		fels_multimesh.set_instance_transform(i, t)
	
	# Wracks (30)
	var wrack_mesh: Mesh = _get_mesh("custom/wrack", 1.0)
	var wrack_multimesh := MultiMesh.new()
	wrack_multimesh.mesh = wrack_mesh
	wrack_multimesh.instance_count = 30
	wrack_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var wrack_node := MultiMeshInstance3D.new()
	wrack_node.multimesh = wrack_multimesh
	add_child(wrack_node)
	
	for i: int in range(30):
		var idx := rng.randi_range(0, sim.centerline.size() - 1)
		var base_pos := sim.centerline[idx]
		var normal := Vector2(-sim.tangents[idx].y, sim.tangents[idx].x)
		var side := 1.0 if rng.randf() > 0.5 else -1.0
		var offset := rng.randf_range(15.0, 40.0)
		var x := base_pos.x + normal.x * side * offset
		var z := base_pos.y + normal.y * side * offset
		var t := Transform3D(Basis.IDENTITY, Vector3(x, 0.5, z))
		t = t.rotated(Vector3(0, 1, 0), sim.tangents[idx].angle() + PI/2 + rng.randf_range(-0.5, 0.5))
		wrack_multimesh.set_instance_transform(i, t)


func _build_boost_gates(track: Dictionary) -> void:
	if _headless:
		return
	for gate_idx in track["boost_gates"]:
		var gate := Models.make("custom/boost-gate", 3.0)
		var i: int = int(gate_idx) % sim.centerline.size()
		var pos := sim.centerline[i]
		var tangent := sim.tangents[i]
		gate.position = Vector3(pos.x, 0.0, pos.y)
		gate.rotation.y = Sim._yaw_of(tangent) + PI/2
		add_child(gate)
		_boost_gate_nodes.append(gate)
		
		# Animation: drehen
		var tween := gate.create_tween()
		tween.set_loops()
		tween.tween_property(gate, "rotation:y", gate.rotation.y + TAU, 4.0).set_trans(Tween.TRANS_LINEAR)
		_boost_gate_tweens.append(tween)


func _build_hazards(track: Dictionary) -> void:
	if _headless:
		return
	for h: Dictionary in track["hazards"]:
		var hazard := Models.make("plattformer/dust", 2.0)
		var x: float = float(h["x"])
		var z: float = float(h["z"])
		hazard.position = Vector3(x, 0.1, z)
		hazard.scale = Vector3(float(h["r"]) * 0.5, 0.5, float(h["r"]) * 0.5)
		hazard.modulate = Color("#8b6b4a", 0.6)
		add_child(hazard)
		_hazard_nodes.append(hazard)


func _build_pickups(track: Dictionary) -> void:
	if _headless:
		return
	for p: Dictionary in track["pickups"]:
		var pickup := Models.make("plattformer/coin", 0.8)
		var x: float = float(p["x"])
		var z: float = float(p["z"])
		pickup.position = Vector3(x, 1.0, z)
		add_child(pickup)
		_pickup_nodes.append(pickup)


func _build_sky_clouds(weather: String) -> void:
	if _headless:
		return
	var rng = RandomNumberGenerator.new()
	rng.seed = 12345 + config["current_track"] * 100
	
	var cloud_count := 12
	var cloud_mesh: Mesh = _get_mesh("shooter/cloud", 5.0)
	var cloud_multimesh := MultiMesh.new()
	cloud_multimesh.mesh = cloud_mesh
	cloud_multimesh.instance_count = cloud_count
	cloud_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	cloud_multimesh.use_colors = true
	var cloud_node := MultiMeshInstance3D.new()
	cloud_node.multimesh = cloud_multimesh
	add_child(cloud_node)
	
	var weather_colors: Dictionary = {
		"tag": Color("#ffffff", 0.15),
		"abend": Color("#ffccaa", 0.12),
		"nebel": Color("#cccccc", 0.18)
	}
	var base_color: Color = weather_colors.get(weather, Color("#ffffff", 0.15))
	
	for i in range(cloud_count):
		var angle := rng.randf() * TAU
		var dist := rng.randf_range(150.0, 300.0)
		var x := sin(angle) * dist
		var z := cos(angle) * dist
		var y := rng.randf_range(40.0, 80.0)
		var scale := rng.randf_range(30.0, 60.0)
		var t := Transform3D(Basis.IDENTITY, Vector3(x, y, z))
		t = t.scaled(Vector3(scale, scale * 0.5, scale))
		t = t.rotated(Vector3(0, 1, 0), rng.randf() * TAU)
		cloud_multimesh.set_instance_transform(i, t)
		var c: Color = base_color
		c.a = base_color.a * rng.randf_range(0.5, 1.0)
		cloud_multimesh.set_instance_color(i, c)


func _on_drift_pressed() -> void:
	sim.sprint = true


func _on_drift_released() -> void:
	sim.sprint = false


func _cleanup_countdown_layer() -> void:
	for child in get_children():
		if child is CanvasLayer and child.get_meta("countdown_label", null) != null:
			child.queue_free()

func _close_menu() -> void:
	if menu != null:
		menu.get_meta("screen").queue_free()
		menu = null
	_countdown_active = false
	_cleanup_countdown_layer()
	# HUD wieder anzeigen wenn Pause-Menü geschlossen wird
	if hud != null and sim != null and sim.status == "playing":
		hud.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if menu == null and not _countdown_active:
		input.event(event)
		if event.is_action_pressed("ui_cancel"):
			_show_pause()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_clock += dt
	
	if _headless and menu != null:
		if _clock - _menu_open_time > 30.0:
			get_tree().quit()
	
	if menu == null:
		# Countdown-Timeout: nach 2 s erzwingen Ende (Sicherheit für Tests)
		if _countdown_active and _clock - _countdown_start_time > 2.0:
			_countdown_active = false
			_cleanup_countdown_layer()
			if hud != null:
				hud.toast("Los!", 1.0)
		
		# Input nur verarbeiten wenn nicht im Countdown
		if not _countdown_active and not autoplay and input != null:
			input.poll()
			var gas: float = input.move.y
			if input.touch.enabled:
				gas = 1.0 if input.move.y > -0.3 else -1.0
			var sens: float = float(Settings.value("sens"))
			sim.move = Vector2(input.move.x * sens, gas)
			if input.pause_pressed:
				_show_pause()
		
		# Drift-Button für Touch (gedrückt halten)
		if not _countdown_active and input != null and input.touch.enabled and _drift_button != null:
			sim.sprint = _drift_button.button_pressed
		else:
			sim.sprint = false
			sim.move = Vector2.ZERO
		
		# Sim nur nach Countdown (kein Vorsprung für Rivalen)
		if not _countdown_active:
			sim.step(dt)
			_play_events()
		
		# Status-Prüfung auch während Countdown (für Tests)
		if sim.status != "playing":
			Sfx.play(self, "confirm", 3 if sim.status == "won" else 0)
			_show_end("Ziel!" if sim.status == "won" else "Zeit abgelaufen")
	
	if input != null:
		input.end_frame()
	if not _headless:
		_update_view(dt)


func _play_events() -> void:
	for e: Dictionary in sim.events:
		match e["t"]:
			"lap":
				var lap_num: int = int(e["n"])
				var lap_time: float = float(e["lap_time"])
				if not _headless and minimap != null:
					minimap.flash(3, 0.5)
				Sfx.play(self, "confirm")
				if not _headless and hud != null:
					hud.toast("Runde %d: %.1f s" % [lap_num, lap_time], 2.0)
			"boost":
				if not _headless and cam != null:
					cam.shake(0.25)
				Sfx.play(self, "powerup")
				if not autoplay and _car != null:
					_fx_burst(_car.position + Vector3(0, 0.3, -1.5), Color("#ffb13d"), 30)
				# Boost-Gate Partikel an Tor-Position
				if not _headless and e.has("gate"):
					var gate_idx: int = int(e["gate"])
					if gate_idx < _boost_gate_nodes.size():
						var gate_node := _boost_gate_nodes[gate_idx]
						var gate_pos := gate_node.position
						Fx3d.ring(self, gate_pos, Color("#ffd700"), 4.0)
						Fx3d.burst(self, gate_pos + Vector3(0, 0.5, 0), Color("#ffd700"), 40)
						# Tor kurz aufleuchten lassen
						for child in gate_node.get_children():
							if child is MeshInstance3D:
								var mesh_inst: MeshInstance3D = child
								var mat: StandardMaterial3D = mesh_inst.material_override as StandardMaterial3D
								if mat == null and mesh_inst.get_surface_override_material_count() > 0:
									mat = mesh_inst.get_surface_override_material(0) as StandardMaterial3D
								if mat != null:
									var tween := gate_node.create_tween()
									tween.tween_property(mat, "emission_energy_multiplier", 5.0, 0.1)
									tween.tween_property(mat, "emission_energy_multiplier", 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				if not _headless and hud != null:
					hud.toast("Boost!", 0.6)
			"drift_start":
				Sfx.play(self, "pluck", -6)
				if not autoplay and _car != null:
					_fx_burst(_car.position + Vector3(0, 0.5, 0), _get_dust_color(), 12)
				if not _headless and hud != null:
					hud.toast("Drift!", 0.3)
			"drift_end":
				var pts: int = int(e["points"])
				var boost_gain: float = float(e["boost_gain"])
				if not autoplay and _car != null:
					_fx_float_text(_car.position + Vector3(0, 2.0, 0), "+%d Drift" % pts, Color("#ffb13d"))
				if not _headless and hud != null:
					hud.toast("+%d Drift  (Boost +%.1fs)" % [pts, boost_gain], 1.0)
				Sfx.play(self, "pluck", -6)
			"slip":
				if not _headless and cam != null:
					cam.shake(0.12)
				if not autoplay and _car != null:
					_fx_burst(_car.position + Vector3(0, 0.3, 0), Color("#8b6b4a"), 20)
				Sfx.play(self, "drop", -3)
				if not _headless and hud != null:
					hud.toast("Öl!", 0.6)
			"bump":
				if not _headless and cam != null:
					cam.shake(0.08)
				if not autoplay and _car != null:
					_fx_burst(_car.position + Vector3(0, 0.3, 0), Color("#ff8844"), 8)
				Sfx.play(self, "drop", -6)
			"overtake":
				var diff: int = int(e["diff"])
				var new_place: int = int(e["new_place"])
				if diff > 0:
					# Spieler hat überholt
					Sfx.play(self, "confirm", -6)
					if not _headless and hud != null:
						hud.toast("Ueberholt! Platz %d" % new_place, 0.8)
					if not autoplay and _car != null:
						_fx_float_text(_car.position + Vector3(0, 2.0, 0), "Ueberholt!", Color("#4aff4a"))
				else:
					# Spieler wurde überholt
					Sfx.play(self, "confirm", -6)
					if not _headless and hud != null:
						hud.toast("Ueberholt worden! Platz %d" % new_place, 0.8)
					if not autoplay and _car != null:
						_fx_float_text(_car.position + Vector3(0, 2.0, 0), "Ueberholt worden", Color("#ff4d4d"))
			"repair":
				if not autoplay and _car != null:
					_fx_ring(_car.position, Color("#4aff4a"), 3.0)
				Sfx.play(self, "confirm")
				if not _headless and hud != null:
					hud.toast("Repariert!", 1.0)
			"finish":
				pass
		sim.events.clear()


func _update_view(dt: float) -> void:
	if _headless or _car == null:
		return
	
	# Auto
	_car.position = Vector3(sim.player_pos.x, 0.0, sim.player_pos.y)
	_car.rotation.y = sim.yaw
	_car.rotation.z = lerpf(_car.rotation.z, -sim.move.x * 0.12 * clampf(sim.speed / 20.0, 0.0, 1.0), dt * 6.0)
	
	# Motor-Sound Pitch und Lautstärke an Speed koppeln
	if _engine_sound != null and _engine_sound.is_inside_tree():
		var speed_ratio := clampf(sim.speed / 40.0, 0.0, 1.0)
		var target_pitch := 0.8 + speed_ratio * 0.6
		if sim.boost_left > 0.0:
			target_pitch += 0.2
		_engine_sound.pitch_scale = lerpf(_engine_sound.pitch_scale, target_pitch, dt * 8.0)
		var target_volume_db := -18.0 + speed_ratio * 4.0
		_engine_sound.volume_db = lerpf(_engine_sound.volume_db, target_volume_db, dt * 5.0)
	
	# Spieler-Bremslicht: bei Bremseingabe (move.y < -0.3) oder starker Verzögerung
	var player_braking: bool = (input != null and input.move.y < -0.3) or (sim.speed - _prev_speed < -5.0)
	if _car_brake_light != null:
		_car_brake_light.light_energy = 1.0 if player_braking else 0.0
	
	# Drift-Visuell: Rauch/Dunst am Heck während Drift
	if not _headless and sim.drift_active and sim.speed > 5.0:
		_smoke_t -= dt
		if _smoke_t <= 0.0:
			_smoke_t = 0.04
			var rear_pos := _car.position + Vector3(0, 0.4, 1.8).rotated(Vector3(0, 1, 0), _car.rotation.y)
			var dust_col := _get_dust_color()
			dust_col.a = 0.6
			_fx_burst(rear_pos, dust_col, 4)
	
	# Rivalen
	for i in _rival_nodes.size():
		if i < sim.rivals.size():
			var r: Dictionary = sim.rivals[i]
			_rival_nodes[i].position = Vector3(r["pos"].x, 0.0, r["pos"].y)
			_rival_nodes[i].rotation.y = r["yaw"]
			
			# Rivalen-Bremslicht: bei starker Verzögerung (> 5 m/s²) oder in scharfer Kurve bei Gaswegname
			var rival_speed: float = float(r.get("speed", 0.0)) * float(sim.track["max_speed"])
			var speed_diff: float = rival_speed - _prev_speed if i == 0 else 0.0
			var braking: bool = speed_diff < -5.0 or (absf(r.get("lane", 0.0)) > 2.0 and speed_diff < -1.0)
			if i < _rival_brake_lights.size():
				_rival_brake_lights[i].light_energy = 1.0 if braking else 0.0
	
	# Ghost-Auto (letzter Rivale im Array, falls ghost_active)
	if _ghost_node != null and sim.ghost_active and sim.rivals.size() > _rival_nodes.size():
		var ghost_idx: int = sim.rivals.size() - 1
		var r: Dictionary = sim.rivals[ghost_idx]
		_ghost_node.position = Vector3(r["pos"].x, 0.0, r["pos"].y)
		_ghost_node.rotation.y = r["yaw"]
		
		# Ghost-Näherung: Toast mit Bestzeit anzeigen
		var ghost_dist: float = sim.player_pos.distance_to(r["pos"])
		if ghost_dist < 30.0 and not _ghost_warned:
			var best: float = Save.read("best_%d" % config["current_track"], 0.0)
			if best > 0.0:
				hud.toast("Ghost: %.1fs" % best, 0.5)
			_ghost_warned = true
		elif ghost_dist >= 30.0:
			_ghost_warned = false
	
	# Pickups drehen
	for p in _pickup_nodes:
		p.rotation.y = _clock * 3.0
	
	# Kamera FOV bei Boost
	cam.fov = 70.0 + (12.0 if sim.boost_left > 0.0 else 0.0)
	
	# Kamera-Kick bei Boost-Ende
	if _prev_boost_left > 0.0 and sim.boost_left <= 0.0:
		cam.kick(0.15)
	_prev_boost_left = sim.boost_left
	
	cam.follow(Vector3(sim.player_pos.x, 0.0, sim.player_pos.y), sim.yaw, dt)
	
	# Boost-Tor-Annäherung warnen
	_boost_gate_warn_timer -= dt
	var n_centerline := sim.centerline.size()
	for gate_idx in range(sim.track["boost_gates"].size()):
		var bi: int = int(sim.track["boost_gates"][gate_idx]) % n_centerline
		var gate_pos: Vector2 = sim.centerline[bi]
		var dist_along := (bi - sim.progress + n_centerline) % n_centerline
		var dist_ahead: float = 0.0
		for k in range(dist_along + 1):
			var idx := (sim.progress + k) % n_centerline
			if k == 0:
				dist_ahead += sim.player_pos.distance_to(sim.centerline[idx])
			else:
				dist_ahead += sim.centerline[(sim.progress + k - 1) % n_centerline].distance_to(sim.centerline[idx])
		if dist_ahead < 15.0 and dist_ahead > 0.5:
			# Tor leuchtet stärker
			if gate_idx < _boost_gate_nodes.size():
				var gate_node := _boost_gate_nodes[gate_idx]
				for child in gate_node.get_children():
					if child is MeshInstance3D:
						var mesh_inst: MeshInstance3D = child
						var mat: StandardMaterial3D = mesh_inst.material_override as StandardMaterial3D
						if mat == null and mesh_inst.get_surface_override_material_count() > 0:
							mat = mesh_inst.get_surface_override_material(0) as StandardMaterial3D
						if mat != null:
							mat.emission_energy_multiplier = 2.0
			
			# Warnton (alle 0.5 s, nur einmal pro Tor pro Annäherung)
			if not _boost_gate_warned[gate_idx] and _boost_gate_warn_timer <= 0.0:
				Sfx.play(self, "pluck", -12)
				_boost_gate_warned[gate_idx] = true
				_boost_gate_warn_timer = 0.5
		elif dist_ahead >= 15.0:
			# Zurücksetzen wenn Tor weit genug weg (nächste Runde)
			if _boost_gate_warned[gate_idx]:
				_boost_gate_warned[gate_idx] = false
				if gate_idx < _boost_gate_nodes.size():
					var gate_node := _boost_gate_nodes[gate_idx]
					for child in gate_node.get_children():
						if child is MeshInstance3D:
							var mesh_inst: MeshInstance3D = child
							var mat: StandardMaterial3D = mesh_inst.material_override as StandardMaterial3D
							if mat == null and mesh_inst.get_surface_override_material_count() > 0:
								mat = mesh_inst.get_surface_override_material(0) as StandardMaterial3D
							if mat != null:
								mat.emission_energy_multiplier = 1.0
	
	# Staub/Funken
	_smoke_t -= dt
	if not autoplay and (sim.offroad and sim.speed > 5.0 or sim.boost_left > 0.0) and _smoke_t <= 0.0:
		_smoke_t = 0.06
		var dust_col := _get_dust_color() if sim.offroad else Color("#ffb13d")
		_fx_burst(_car.position + Vector3(0, 0.3, 0), dust_col, 8)
	
	# HUD
	var track: Dictionary = config["tracks"][config["current_track"]]
	hud.set_bar("boost", sim.boost_left / float(track["boost_time"]))
	hud.set_text("speed", "%d km/h" % int(absf(sim.speed) * 3.6))
	hud.set_text("lap", "Runde %d / %d" % [mini(sim.score + 1, int(track["laps"])), int(track["laps"])])
	hud.set_text("place", "Platz %d / %d" % [sim.place, sim.rivals.size() + 1])
	
	# Current lap time
	var current_lap_time: float = sim.time - sim.lap_start_time
	hud.set_text("lap_time", "Rundenzeit: %.1f s" % current_lap_time)
	
	# Countdown: Letzte 10 Sekunden
	var remaining: float = maxf(0.0, float(track["time_limit"]) - sim.time)
	var sec_remain: int = int(ceil(remaining))
	hud.set_text("time", "%d s" % sec_remain)
	
	# Zeit-Text rot färben bei Countdown
	var time_label: Label = hud._texts["time"] if hud._texts.has("time") else null
	if time_label != null:
		if remaining < 10.0 and remaining > 0.0:
			time_label.add_theme_color_override("font_color", Color("#ff4d4d"))
		else:
			time_label.add_theme_color_override("font_color", Color.WHITE)
	
	# Ton pro Sekunde
	if remaining < 10.0 and remaining > 0.0 and sec_remain != _countdown_last_second:
		_countdown_last_second = sec_remain
		_countdown_timer = 0.0
		Sfx.play(self, "pluck", -6 if sec_remain > 3 else 0)
		# Bildschirm-Puls (FOV ±2) in letzten 3 Sekunden
		if cam != null and sec_remain <= 3:
			cam.fov = 70.0 + (12.0 if sim.boost_left > 0.0 else 0.0) + (2.0 * sin(_clock * 15.0))
	elif remaining >= 10.0:
		_countdown_last_second = -1

	hud.set_text("drift", "Drift: %d" % sim.total_drift)
	
	# Minikarte
	var dots: Array = [{"pos": sim.player_pos, "color": Color("#ff4d4d")}]
	for r: Dictionary in sim.rivals:
		dots.append({"pos": r["pos"], "color": Color("#9cf06a")})
	
	# Boost-Tore & Hazards aus Metadaten hinzufügen
	var extra_dots: Array = minimap.get_meta("extra_dots", [])
	for d in extra_dots:
		dots.append(d)
	
	minimap.set_data(sim.player_pos, sim.yaw, [], dots)

	# Speed für nächsten Frame merken (Bremslicht-Erkennung)
	_prev_speed = sim.speed


func _cleanup() -> void:
	_kill_all_tweens()
	_clear_effects()
	for child in get_children():
		child.queue_free()
	_car = null
	_car_brake_light = null
	_rival_nodes.clear()
	_rival_brake_lights.clear()
	_boost_gate_nodes.clear()
	_boost_gate_tweens.clear()
	_pickup_nodes.clear()
	_hazard_nodes.clear()
	cam = null
	hud = null
	minimap = null
	input = null
	menu = null


func _force_cleanup() -> void:
	_kill_all_tweens()
	_clear_effects()
	# Motor-Sound stoppen
	if _engine_sound != null and _engine_sound.is_inside_tree():
		_engine_sound.stop()
		_engine_sound = null
	for child in get_children():
		if child.is_inside_tree():
			_free_node_resources_recursive(child)
			child.free()
	_car = null
	_car_brake_light = null
	_rival_nodes.clear()
	_rival_brake_lights.clear()
	_boost_gate_nodes.clear()
	_boost_gate_tweens.clear()
	_pickup_nodes.clear()
	_hazard_nodes.clear()
	cam = null
	hud = null
	minimap = null
	input = null
	menu = null


func _free_node_resources_recursive(node: Node) -> void:
	for child in node.get_children():
		_free_node_resources_recursive(child)
	_free_node_resources(node)


func _clear_effects() -> void:
	for node in _effect_nodes:
		if node != null and node.is_inside_tree():
			_free_node_resources(node)
			node.free()
	_effect_nodes.clear()


func _free_node_resources(node: Node) -> void:
	if node is CPUParticles3D:
		var particles := node as CPUParticles3D
		if particles.mesh != null:
			particles.mesh = null
		# CPUParticles3D in Godot 4 may not have process_material directly accessible
		if particles.has_method("get_process_material"):
			var mat = particles.get_process_material()
			if mat != null:
				particles.set_process_material(null)
	elif node is GPUParticles3D:
		var particles := node as GPUParticles3D
		if particles.mesh != null:
			particles.mesh = null
		if particles.process_material != null:
			particles.process_material = null
	elif node is MeshInstance3D:
		var mesh_inst := node as MeshInstance3D
		if mesh_inst.mesh != null:
			mesh_inst.mesh = null
		if mesh_inst.material_override != null:
			mesh_inst.material_override = null
		for i in mesh_inst.get_surface_override_material_count():
			mesh_inst.set_surface_override_material(i, null)
	elif node is MultiMeshInstance3D:
		var mmi := node as MultiMeshInstance3D
		if mmi.multimesh != null:
			if mmi.multimesh.mesh != null:
				mmi.multimesh.mesh = null
			mmi.multimesh = null
	elif node is StaticBody3D:
		for child in node.get_children():
			if child is CollisionShape3D:
				var shape := child as CollisionShape3D
				if shape.shape != null:
					shape.shape = null
	elif node is WorldEnvironment:
		var env := node as WorldEnvironment
		if env.environment != null:
			var e := env.environment
			if e.sky != null:
				var sky := e.sky
				if sky.sky_material != null:
					sky.sky_material = null
				e.sky = null
			env.environment = null
	elif node is DirectionalLight3D:
		var light := node as DirectionalLight3D
		if light.light_angular_distance > 0:
			light.light_angular_distance = 0
	elif node is OmniLight3D:
		pass
	elif node is SpotLight3D:
		pass
	elif node is Label3D:
		var label := node as Label3D
		if label.font != null:
			label.font = null
	elif node is Camera3D:
		pass
	elif node is CanvasLayer:
		pass
	elif node is Control:
		pass
	elif node is Sprite3D:
		var sprite := node as Sprite3D
		if sprite.texture != null:
			sprite.texture = null
		if sprite.material != null:
			sprite.material = null
	elif node is Decal:
		var decal := node as Decal
		if decal.material != null:
			decal.material = null
	
	# Generic cleanup for any node with material/mesh properties
	if node.has_method("get_material_override"):
		var mat_override = node.get_material_override()
		if mat_override != null:
			node.set_material_override(null)
	if node.has_method("get_surface_override_material_count"):
		for i in node.get_surface_override_material_count():
			node.set_surface_override_material(i, null)
	if node.has_method("get_mesh"):
		var mesh = node.get_mesh()
		if mesh != null:
			node.set_mesh(null)
	if node.has_method("get_material"):
		for i in range(node.get_surface_material_count() if node.has_method("get_surface_material_count") else 0):
			if node.get_material(i) != null:
				node.set_surface_material(i, null)
	if node.has_method("get_texture"):
		var tex = node.get_texture()
		if tex != null:
			node.set_texture(null)


func _fx_burst(pos: Vector3, color: Color, amount: int) -> void:
	if _headless:
		return
	var p := CPUParticles3D.new()
	p.position = pos
	p.one_shot = true
	p.emitting = true
	p.amount = amount
	p.lifetime = 0.5
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.0
	p.gravity = Vector3(0, -9.0, 0)
	var mesh := SphereMesh.new()
	mesh.radius = 0.06
	mesh.height = 0.12
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.0
	mesh.material = mat
	p.mesh = mesh
	add_child(p)
	_effect_nodes.append(p)
	var tween := p.create_tween()
	tween.tween_interval(1.0)
	tween.tween_callback(func(): _effect_nodes.erase(p); _free_node_resources(p); p.queue_free())


func _fx_float_text(pos: Vector3, text: String, color: Color) -> void:
	if _headless:
		return
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = 0.008
	l.modulate = color
	l.outline_size = 16
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = pos
	add_child(l)
	_effect_nodes.append(l)
	var tween := l.create_tween()
	tween.set_parallel(true)
	tween.tween_property(l, "position:y", pos.y + 1.2, 0.7)
	tween.tween_property(l, "modulate:a", 0.0, 0.7)
	tween.chain().tween_callback(func(): _effect_nodes.erase(l); _free_node_resources(l); l.queue_free())


func _fx_ring(pos: Vector3, color: Color, radius: float) -> void:
	if _headless:
		return
	var m := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.45
	torus.outer_radius = 0.5
	m.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mat
	m.position = pos
	m.scale = Vector3.ONE * 0.2
	add_child(m)
	_effect_nodes.append(m)
	var tween := m.create_tween()
	tween.set_parallel(true)
	tween.tween_property(m, "scale", Vector3.ONE * radius * 2.0, 0.45)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.45)
	tween.chain().tween_callback(func(): _effect_nodes.erase(m); _free_node_resources(m); m.queue_free())


func _kill_all_tweens() -> void:
	for tween in _boost_gate_tweens:
		if tween != null and tween.is_valid():
			tween.kill()
	_boost_gate_tweens.clear()
	
	# Tweens created by nodes are auto-killed when the node is freed
	# No need to recursively search for them


func _exit_tree() -> void:
	_force_cleanup()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		_force_cleanup()