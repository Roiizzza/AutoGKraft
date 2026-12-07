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
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.09, 0.88)
	shade.size = Vector2(720, 1280)
	layer.add_child(shade)
	var column := VBoxContainer.new()
	column.position = Vector2(110, 260)
	column.size = Vector2(500, 760)
	column.add_theme_constant_override("separation", 24)
	layer.add_child(column)
	var heading := label(column, title, Vector2.ZERO, 64)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.set_meta("screen", layer)
	# Auch column.queue_free() schliesst das ganze Menue samt dunkler Flaeche.
	column.tree_exiting.connect(layer.queue_free)
	return column


## Button fuer ein screen()-Menue.
static func menu_button(column: VBoxContainer, text: String, color := "blue") -> Button:
	return button(column, text, Rect2(0, 0, 500, 96), color)
