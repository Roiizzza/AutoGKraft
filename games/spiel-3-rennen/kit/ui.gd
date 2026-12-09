extends RefCounted
## Fertige Oberflaeche. Buttons sind echte Godot-Buttons mit Klickton.

const Sfx = preload("res://kit/sfx.gd")


## Farben: blue, green, red, grey, yellow
static func button(parent: Node, text: String, rect: Rect2, color := "blue") -> Button:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.custom_minimum_size = rect.size
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 32)
	b.add_theme_color_override("font_color", Color("#10202c"))
	b.add_theme_color_override("font_hover_color", Color("#10202c"))
	b.add_theme_color_override("font_pressed_color", Color("#000000"))
	var texture: Texture2D = load("res://assets/ui/button_%s.png" % color)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxTexture.new()
		box.texture = texture
		box.set_texture_margin_all(16.0)
		box.modulate_color = Color(0.8, 0.8, 0.8) if state == "pressed" else Color.WHITE
		b.add_theme_stylebox_override(state, box)
	b.pressed.connect(func(): Sfx.play(parent, "click"))
	parent.add_child(b)
	return b


static func label(parent: Node, text: String, position: Vector2, font_size := 36) -> Label:
	var l := Label.new()
	l.text = text
	l.position = position
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l


## Vollbild-Menue mit Titel. Gibt die Spalte zurueck, in die Inhalte kommen.
## Schliessen: column.get_meta("screen").queue_free()
static func screen(parent: Node, title: String) -> VBoxContainer:
	var layer := CanvasLayer.new()
	layer.layer = 10
	parent.add_child(layer)
	# Passt sich dem Bildschirm an (Quer- oder Hochformat).
	var view := Vector2(720, 1280)
	if parent.is_inside_tree():
		view = parent.get_viewport().get_visible_rect().size
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.09, 0.88)
	shade.size = view
	layer.add_child(shade)
	var column := VBoxContainer.new()
	var wide := view.x > view.y
	column.position = Vector2((view.x - 500.0) / 2.0, 24.0 if wide else view.y * 0.12)
	column.size = Vector2(500, 560)
	column.add_theme_constant_override("separation", 14 if wide else 24)
	column.set_meta("wide", wide)
	layer.add_child(column)
	var heading := label(column, title, Vector2.ZERO, 52 if wide else 64)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.set_meta("screen", layer)
	if title == "Pause":
		_settings_later(column, parent)
	# Auch column.queue_free() schliesst das ganze Menue samt dunkler Flaeche.
	column.tree_exiting.connect(layer.queue_free)
	return column


## Button fuer ein screen()-Menue.
static func menu_button(column: VBoxContainer, text: String, color := "blue") -> Button:
	return button(column, text, Rect2(0, 0, 500, 72 if column.get_meta("wide", false) else 96), color)


## Einfaches Textmenue (Anleitung): Ui.info_screen(self, "So spielst du", ["WASD: laufen", "Maus: umsehen"], "Los", callback)
static func info_screen(parent: Node, title: String, lines: Array, button_text: String, on_close: Callable) -> VBoxContainer:
	var column := screen(parent, title)
	for line: String in lines:
		var l := label(column, line, Vector2.ZERO, 24 if column.get_meta("wide", false) else 26)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART # lange Zeilen umbrechen, sonst waechst das Menue aus dem Bild
		l.custom_minimum_size.x = 500
	menu_button(column, button_text, "green").pressed.connect(func():
		column.get_meta("screen").queue_free()
		on_close.call())
	if button_text == "Start":
		_settings_later(column, parent)
	return column


## Haengt "Einstellungen" ans Ende des Menues, nachdem das Spiel seine eigenen Knoepfe angelegt hat.
static func _settings_later(column: VBoxContainer, parent: Node) -> void:
	var menu: GDScript = load("res://kit/menu.gd")
	menu.add_settings_button.call_deferred(column, parent)
