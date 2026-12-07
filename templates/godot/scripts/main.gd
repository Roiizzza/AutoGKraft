extends Node2D
## Darstellung und Touch-Eingabe der Vorlage, mit Start- und Endbildschirm.

const Sim = preload("res://scripts/sim.gd")
const Ui = preload("res://kit/ui.gd")

var config: Dictionary
var sim: Sim
var info: Label
var menu: VBoxContainer


func _ready() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	sim = Sim.new(config)
	info = Ui.label(self, "", Vector2(24, 24))
	_show_menu("Neues Spiel", "Start")


func _show_menu(title: String, button_text: String) -> void:
	menu = Ui.screen(self, title)
	Ui.menu_button(menu, button_text, "green").pressed.connect(_start)


func _start() -> void:
	menu.get_meta("screen").queue_free()
	menu = null
	sim = Sim.new(config)


func _unhandled_input(event: InputEvent) -> void:
	var touched: bool = event is InputEventMouseButton and event.pressed
	var dragged: bool = event is InputEventMouseMotion and event.button_mask != 0
	if menu == null and (touched or dragged):
		sim.target_x = get_global_mouse_position().x


func _process(delta: float) -> void:
	if menu == null:
		sim.step(minf(delta, 0.05))
		if sim.status != "playing":
			_show_menu("Gewonnen!" if sim.status == "won" else "Verloren", "Neu starten")
	info.text = "Punkte %d/%d    Leben %d" % [sim.score, int(config["goal"]), sim.lives]
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 720, 1280), Color("#1f2d3b"))
	var width := float(config["player_width"])
	draw_rect(Rect2(sim.player_x - width / 2.0, 1100, width, 30), Color("#4fa3ff"))
	for item: Vector2 in sim.items:
		draw_circle(item, 24.0, Color("#f7d154"))
