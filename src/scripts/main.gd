extends Node2D
## Darstellung und Touch-Eingabe. Die Regeln stehen in sim.gd.

const Sim = preload("res://scripts/sim.gd")
const SPOT_RADIUS := 42.0

var config: Dictionary
var sim: Sim
var selected_type := "arrow"
var info: Label
var wave_button: Button
var type_buttons := {}


func _ready() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	sim = Sim.new(config)
	_build_ui()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	info = Label.new()
	info.position = Vector2(24, 24)
	info.add_theme_font_size_override("font_size", 36)
	layer.add_child(info)

	var bar := HBoxContainer.new()
	bar.position = Vector2(16, 1160)
	bar.size = Vector2(688, 100)
	bar.add_theme_constant_override("separation", 12)
	layer.add_child(bar)
	for type in config["towers"]:
		var b := _button(bar, "%s %d" % [type.capitalize(), int(config["towers"][type]["cost"])])
		b.toggle_mode = true
		b.button_pressed = type == selected_type
		b.pressed.connect(_select.bind(type))
		type_buttons[type] = b
	wave_button = _button(bar, "")
	wave_button.pressed.connect(_on_wave_button)


func _button(parent: Control, text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 30)
	parent.add_child(b)
	return b


func _select(type: String) -> void:
	selected_type = type
	for t in type_buttons:
		type_buttons[t].button_pressed = t == type


func _on_wave_button() -> void:
	if sim.status == "won" or sim.status == "lost":
		sim = Sim.new(config)
	else:
		sim.start_wave()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var pos: Vector2 = get_global_mouse_position()
	for i in config["spots"].size():
		if pos.distance_to(sim.spot_position(i)) <= SPOT_RADIUS:
			if sim.towers.has(i):
				sim.upgrade(i)
			else:
				sim.build(i, selected_type)
			return


func _process(delta: float) -> void:
	# Feste Schritte, damit sich das Spiel wie in den Bot-Tests verhaelt.
	var left: float = minf(delta, 0.25)
	while left > 0.0:
		sim.step(minf(left, 0.05))
		left -= 0.05
	info.text = "Gold %d    Leben %d    Welle %d/%d" % [sim.gold, sim.lives, sim.wave, config["waves"].size()]
	match sim.status:
		"building":
			wave_button.text = "Welle starten"
		"wave":
			wave_button.text = "Welle läuft"
		"won":
			wave_button.text = "Gewonnen! Neu"
		"lost":
			wave_button.text = "Verloren. Neu"
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 720, 1280), Color("#1f3b2c"))
	var points := PackedVector2Array()
	for p in config["path"]:
		points.append(Vector2(p[0], p[1]))
	draw_polyline(points, Color("#8d7355"), 56.0)

	for i in config["spots"].size():
		var pos := sim.spot_position(i)
		if not sim.towers.has(i):
			draw_circle(pos, SPOT_RADIUS, Color(1, 1, 1, 0.12))
			continue
		var t: Dictionary = sim.towers[i]
		draw_circle(pos, 34.0, Color(config["towers"][t["type"]]["color"]))
		for level in t["level"]:
			draw_circle(pos + Vector2(-14 + 14 * level, 0), 5.0, Color.WHITE)

	for e in sim.enemies:
		var def: Dictionary = config["enemies"][e["type"]]
		var pos := sim.position_at(e["dist"])
		var r := float(def["radius"])
		draw_circle(pos, r, Color(def["color"]))
		draw_rect(Rect2(pos + Vector2(-r, -r - 10), Vector2(2 * r * e["hp"] / e["max_hp"], 5)), Color("#5dff7a"))

	for s in sim.shots:
		draw_line(s["from"], s["to"], Color.WHITE, 4.0)
