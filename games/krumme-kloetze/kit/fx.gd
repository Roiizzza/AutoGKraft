extends RefCounted
## Effekte: Partikel, Wackeln, aufsteigender Text. Nur fuer die Darstellung, nicht in sim.gd.


static func burst(parent: Node, position: Vector2, color: Color, amount := 24) -> void:
	var p := CPUParticles2D.new()
	p.position = position
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 0.6
	p.spread = 180.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 320.0
	p.gravity = Vector2(0, 600)
	p.scale_amount_min = 5.0
	p.scale_amount_max = 11.0
	p.color = color
	p.z_index = 50
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Wackelt ein Node2D (zum Beispiel die Spielfeld-Wurzel) und setzt es zurueck.
static func shake(target: Node2D, strength := 12.0) -> void:
	var origin: Vector2 = target.get_meta("shake_origin", target.position)
	target.set_meta("shake_origin", origin)
	var tween := target.create_tween()
	for i in 6:
		var offset := Vector2(1 if i % 2 == 0 else -1, 1 if i % 3 == 0 else -1) * strength * (1.0 - i / 6.0)
		tween.tween_property(target, "position", origin + offset, 0.035)
	tween.tween_property(target, "position", origin, 0.035)


static func float_text(parent: Node, position: Vector2, text: String, color := Color.WHITE) -> void:
	var l := Label.new()
	l.text = text
	l.position = position
	l.z_index = 60
	l.add_theme_font_size_override("font_size", 34)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	var tween := l.create_tween()
	tween.tween_property(l, "position", position + Vector2(0, -70), 0.7)
	tween.parallel().tween_property(l, "modulate:a", 0.0, 0.7)
	tween.tween_callback(l.queue_free)
