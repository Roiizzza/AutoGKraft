extends Node2D
## Darstellung und Touch-Eingabe der Vorlage.

const Sim = preload("res://scripts/sim.gd")

var config: Dictionary
var sim: Sim
var info: Label


func _ready() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	sim = Sim.new(config)
	info = Label.new()
	info.position = Vector2(24, 24)
	info.add_theme_font_size_override("font_size", 36)
	add_child(info)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if sim.status != "playing":
			sim = Sim.new(config)
		sim.target_x = get_global_mouse_position().x
	elif event is InputEventMouseMotion and event.button_mask != 0:
		sim.target_x = get_global_mouse_position().x


func _process(delta: float) -> void:
	sim.step(minf(delta, 0.05))
	var end := "" if sim.status == "playing" else ("\nGewonnen! Tippen" if sim.status == "won" else "\nVerloren. Tippen")
	info.text = "Punkte %d/%d    Leben %d%s" % [sim.score, int(config["goal"]), sim.lives, end]
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 720, 1280), Color("#1f2d3b"))
	var width := float(config["player_width"])
	draw_rect(Rect2(sim.player_x - width / 2.0, 1100, width, 30), Color("#4fa3ff"))
	for item: Vector2 in sim.items:
		draw_circle(item, 24.0, Color("#f7d154"))
