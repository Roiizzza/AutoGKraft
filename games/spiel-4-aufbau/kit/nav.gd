extends RefCounted
## Wegfindung um Hindernisse (A* auf einem Raster, deterministisch). Fuer Gegner, die nicht blind
## gegen Waende laufen sollen.
## var nav := Nav.new(arena_half, 1.0, cfg["walls"], 0.6)
## nav.path(von, nach) -> Array[Vector2] (Weltpunkte); nav.step_toward(von, nach) -> naechster Zwischenpunkt

const Collide = preload("res://kit/collide.gd")

var half: float
var cell: float
var grid := AStarGrid2D.new()
var _boxes: Array
var _n := 0


func _init(arena_half: float, cell_size: float, boxes: Array, margin := 0.5) -> void:
	half = arena_half
	cell = cell_size
	_boxes = boxes
	_n = int(ceil(half * 2.0 / cell))
	grid.region = Rect2i(0, 0, _n, _n)
	grid.cell_size = Vector2(cell, cell)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in _n:
		for y in _n:
			var c := to_world(Vector2i(x, y))
			for w: Dictionary in boxes:
				if absf(c.x - float(w["x"])) < float(w["w"]) / 2.0 + margin \
						and absf(c.y - float(w["z"])) < float(w["d"]) / 2.0 + margin:
					grid.set_point_solid(Vector2i(x, y), true)
					break


func to_cell(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int((p.x + half) / cell), 0, _n - 1), clampi(int((p.y + half) / cell), 0, _n - 1))


func to_world(c: Vector2i) -> Vector2:
	return Vector2(c.x * cell - half + cell / 2.0, c.y * cell - half + cell / 2.0)


func path(from: Vector2, to: Vector2) -> Array[Vector2]:
	var result: Array[Vector2] = []
	var a := to_cell(from)
	var b := to_cell(to)
	if grid.is_point_solid(a) or grid.is_point_solid(b):
		result.append(to)
		return result
	for c in grid.get_id_path(a, b):
		result.append(to_world(c))
	result.append(to)
	return result


## Naechster Punkt, auf den man zulaufen soll (die Strecke dorthin ist frei).
func step_toward(from: Vector2, to: Vector2) -> Vector2:
	if Collide.line_clear(from, to, _boxes):
		return to
	var points := path(from, to)
	for i in range(points.size() - 1, -1, -1):
		if Collide.line_clear(from, points[i], _boxes):
			return points[i]
	return points[0] if not points.is_empty() else to
