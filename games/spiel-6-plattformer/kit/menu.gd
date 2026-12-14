extends RefCounted
## Fertige Einstellungen und Entwicklermenue. Start- und Pausenmenue bekommen den Knopf "Einstellungen"
## automatisch (Ui.screen / Ui.info_screen). Eigene Menues: Menu.add_settings_button(column, parent)

const Ui = preload("res://kit/ui.gd")
const Settings = preload("res://kit/settings.gd")


static func add_settings_button(column: VBoxContainer, parent: Node) -> void:
	if not is_instance_valid(column) or column.is_queued_for_deletion():
		return
	Ui.menu_button(column, "Einstellungen", "grey").pressed.connect(func(): settings_screen(parent))


## Seite mit Reglern und Schaltern; liegt ueber dem aufrufenden Menue.
static func settings_screen(parent: Node) -> void:
	var column := Ui.screen(parent, "Einstellungen")
	column.get_meta("screen").layer = 20
	_opaque(column)
	column.position.y = 8.0
	column.size.y = 660.0
	column.add_theme_constant_override("separation", 6)
	column.get_child(0).add_theme_font_size_override("font_size", 36)
	_slider(column, "Gesamtlautstaerke", "master", 0.0, 1.0)
	_slider(column, "Effekte", "sfx", 0.0, 1.0)
	_slider(column, "Mausempfindlichkeit", "sens", 0.3, 2.5)
	_slider(column, "Sichtfeld", "fov", 60.0, 100.0)
	_cycle(column, "Grafik", "quality", ["auto", "niedrig", "mittel", "hoch"], parent)
	_cycle(column, "Bildrate", "fps", [30, 60, 120], parent)
	_toggle(column, "Kamerawackeln", "shake", [1.0, 0.0], ["Ein", "Aus"], parent)
	_toggle(column, "Y-Achse umkehren", "invert_y", [false, true], ["Aus", "Ein"], parent)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	var dev := Ui.button(row, "Entwickler", Rect2(0, 0, 246, 56), "yellow")
	dev.add_theme_font_size_override("font_size", 24)
	dev.pressed.connect(func(): dev_screen(parent))
	var back := Ui.button(row, "Zurück", Rect2(0, 0, 246, 56), "green")
	back.add_theme_font_size_override("font_size", 24)
	back.pressed.connect(func():
		column.get_meta("screen").queue_free())


static func _slider(column: VBoxContainer, title: String, key: String, low: float, high: float) -> void:
	var box := VBoxContainer.new()
	column.add_child(box)
	box.add_theme_constant_override("separation", 0)
	var name_label := Ui.label(box, "", Vector2.ZERO, 20)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 1.0 if key == "fov" else 0.05
	slider.value = float(Settings.value(key))
	slider.custom_minimum_size = Vector2(500, 30)
	slider.focus_mode = Control.FOCUS_NONE
	box.add_child(slider)
	var show := func(v: float): name_label.text = "%s: %s" % [title, str(int(v)) if key == "fov" else "%d%%" % int(v * 100.0)]
	show.call(slider.value)
	slider.value_changed.connect(func(v: float):
		Settings.put(key, int(v) if key == "fov" else v)
		show.call(v)
		Settings.apply(column))
	slider.drag_ended.connect(func(_changed: bool):
		var camera := column.get_viewport().get_camera_3d()
		if camera != null and key == "fov":
			camera.fov = float(Settings.value("fov")))


static func _cycle(column: VBoxContainer, title: String, key: String, options: Array, parent: Node) -> void:
	var b := Ui.button(column, "", Rect2(0, 0, 500, 56), "blue")
	b.add_theme_font_size_override("font_size", 26)
	var show := func(): b.text = "%s: %s" % [title, str(Settings.value(key))]
	show.call()
	b.pressed.connect(func():
		var i: int = options.find(Settings.value(key))
		Settings.put(key, options[(i + 1) % options.size()])
		show.call()
		Settings.apply(parent))


static func _toggle(column: VBoxContainer, title: String, key: String, values: Array, names: Array, parent: Node) -> void:
	var b := Ui.button(column, "", Rect2(0, 0, 500, 56), "blue")
	b.add_theme_font_size_override("font_size", 26)
	var show := func(): b.text = "%s: %s" % [title, names[maxi(values.find(Settings.value(key)), 0)]]
	show.call()
	b.pressed.connect(func():
		var i: int = values.find(Settings.value(key))
		Settings.put(key, values[(i + 1) % values.size()])
		show.call()
		Settings.apply(parent))


## Entwickler-/Admin-Menue: Messwerte, Zeitlupe, Gott-Modus, Level ueberspringen (falls das Spiel es kann).
## Das Spiel kann die Hooks anbieten: main.dev_hooks = {"Boss rufen": Callable, ...}
static func dev_screen(parent: Node) -> void:
	var column := Ui.screen(parent, "Entwickler")
	column.get_meta("screen").layer = 30
	_opaque(column)
	column.add_theme_constant_override("separation", 10)
	column.position.y = 40.0
	column.get_child(0).add_theme_font_size_override("font_size", 40)
	var fps := Ui.button(column, "", Rect2(0, 0, 500, 56), "blue")
	fps.add_theme_font_size_override("font_size", 26)
	var show_fps := func(): fps.text = "Lastanzeige: %s" % ("Ein" if bool(Settings.value("show_fps")) else "Aus")
	show_fps.call()
	fps.pressed.connect(func():
		Settings.put("show_fps", not bool(Settings.value("show_fps")))
		show_fps.call()
		Settings.apply(parent))
	var speed := Ui.button(column, "Spieltempo: " + str(Engine.time_scale) + "x", Rect2(0, 0, 500, 56), "blue")
	speed.add_theme_font_size_override("font_size", 26)
	speed.pressed.connect(func():
		var steps := [0.25, 0.5, 1.0, 2.0, 4.0]
		var i := steps.find(Engine.time_scale)
		Engine.time_scale = steps[(i + 1) % steps.size()]
		speed.text = "Spieltempo: " + str(Engine.time_scale) + "x")
	var wire := Ui.button(column, "Drahtgitter-Ansicht", Rect2(0, 0, 500, 56), "blue")
	wire.add_theme_font_size_override("font_size", 26)
	wire.pressed.connect(func():
		var view := column.get_viewport()
		view.debug_draw = Viewport.DEBUG_DRAW_DISABLED if view.debug_draw == Viewport.DEBUG_DRAW_WIREFRAME else Viewport.DEBUG_DRAW_WIREFRAME)
	var hooks = parent.get("dev_hooks")
	if hooks is Dictionary:
		for title: String in hooks:
			var hook := Ui.button(column, title, Rect2(0, 0, 500, 56), "yellow")
			hook.add_theme_font_size_override("font_size", 26)
			hook.pressed.connect(hooks[title])
	var sim = parent.get("sim")
	if sim != null and sim.get("god") != null:
		var god := Ui.button(column, "Gott-Modus: Aus", Rect2(0, 0, 500, 56), "red")
		god.add_theme_font_size_override("font_size", 26)
		god.pressed.connect(func():
			sim.god = not sim.god
			god.text = "Gott-Modus: %s" % ("Ein" if sim.god else "Aus"))
	var back := Ui.button(column, "Zurück", Rect2(0, 0, 500, 56), "green")
	back.add_theme_font_size_override("font_size", 26)
	back.pressed.connect(func(): column.get_meta("screen").queue_free())


## Seiten wie Einstellungen verdecken das Menue darunter ganz.
static func _opaque(column: VBoxContainer) -> void:
	for child in column.get_meta("screen").get_children():
		if child is ColorRect:
			child.color.a = 0.98
