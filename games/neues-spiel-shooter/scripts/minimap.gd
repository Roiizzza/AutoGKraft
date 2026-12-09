extends "res://kit/minimap.gd"

func _draw() -> void:
	super._draw()
	draw_circle(Vector2(size.x / 2.0, size.y / 2.0), size.x / 2.0 - 2.0, Color(0.5, 0.5, 0.5, 0.5))
