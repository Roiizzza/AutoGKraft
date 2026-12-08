extends Control
## Angepasste Minimap mit Boss-Marker und Spieler-Pfeil

var half := 20.0
var player := Vector2.ZERO
var yaw := 0.0
var boxes: Array = []
var dots: Array = []
var polyline := PackedVector2Array()
var boss_pos: Vector2 = Vector2.ZERO
var has_boss := false
var player_yaw := 0.0


func _init(arena_half := 20.0) -> void:
	half = arena_half
	custom_minimum_size = Vector2(170, 170)
	size = Vector2(170, 170)
	position = Vector2(1090, 100)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func set_data(p: Vector2, y: float, b: Array, d: Array, bp: Vector2 = Vector2.ZERO, py: float = 0.0) -> void:
	player = p
	yaw = y
	boxes = b
	dots = d
	boss_pos = bp
	has_boss = bp != Vector2.ZERO
	player_yaw = py
	queue_redraw()


func _to_map(p: Vector2) -> Vector2:
	return (p / (half * 2.0) + Vector2(0.5, 0.5)) * size


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45))
	if polyline.size() > 1:
		var pts := PackedVector2Array()
		for p in polyline:
			pts.append(_to_map(p))
		draw_polyline(pts, Color(0.85, 0.85, 0.9, 0.9), 3.0)
	for w: Dictionary in boxes:
		var c := _to_map(Vector2(float(w["x"]), float(w["z"])))
		var s := Vector2(float(w["w"]), float(w["d"])) / (half * 2.0) * size
		draw_rect(Rect2(c - s / 2.0, s), Color(0.7, 0.75, 0.8, 0.8))
	for d: Dictionary in dots:
		draw_circle(_to_map(d["pos"]), 3.0, d["color"])
	if has_boss:
		draw_circle(_to_map(boss_pos), 6.0, Color("#ff00ff"))
	var pc := _to_map(player)
	var fwd := Vector2(-sin(player_yaw), -cos(player_yaw))
	var right := Vector2(cos(player_yaw), -sin(player_yaw))
	var p1 := pc + fwd * 8.0
	var p2 := pc - fwd * 4.0 + right * 4.0
	var p3 := pc - fwd * 4.0 - right * 4.0
	draw_polygon([p1, p2, p3], [Color("#4fa3ff")])
	draw_polyline([p1, p2, p3, p1], Color.WHITE, 2.0)