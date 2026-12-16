extends Control
## Kleine Karte von oben. Funktioniert fuer jedes Spiel, das auf dem Boden (x, z) spielt.
## var map := Minimap.new(20.0); hud.add_child(map)             # 20 = halbe Arenagroesse
## map.polyline = PackedVector2Array([...])  optional: Linie (Strecke) statt/zusaetzlich zu Kisten
## map.set_data(spieler_pos: Vector2, yaw, kisten: Array (Dictionary x,z,w,d), punkte: Array [{pos, color}])

var half := 20.0
var player := Vector2.ZERO
var yaw := 0.0
var boxes: Array = []
var dots: Array = []
var polyline := PackedVector2Array() # z. B. Rennstrecke: Weltpunkte (x, z), werden als Linie gezeichnet


func _init(arena_half := 20.0) -> void:
	half = arena_half
	custom_minimum_size = Vector2(170, 170)
	size = Vector2(170, 170)
	position = Vector2(1090, 100)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func set_data(p: Vector2, y: float, b: Array, d: Array) -> void:
	player = p
	yaw = y
	boxes = b
	dots = d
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
	var pc := _to_map(player)
	var fwd := Vector2(-sin(yaw), -cos(yaw))
	draw_circle(pc, 5.0, Color("#4fa3ff"))
	draw_line(pc, pc + fwd * 14.0, Color.WHITE, 2.0)
