extends RefCounted
## Kollision auf dem Boden (x, z) fuer die Sim. Hindernisse sind Dictionaries {x, z, w, d}
## (Mitte x/z, Breite w in x, Tiefe d in z). Kreise sind {pos: Vector2, radius: float}.
## Collide.push_out(p, r, boxes, half)       Kreis aus Kisten und dem Arenarand schieben
## Collide.ray_box / ray_circle              Strahl-Abstand oder INF / -1
## Collide.ray_cast(o, d, boxes, circles, max)  -> {"t", "index", "wall"} naechster Treffer
## Collide.line_clear(a, b, boxes)           frei von Kisten?


static func push_out(p: Vector2, r: float, boxes: Array, half := 0.0) -> Vector2:
	if half > 0.0:
		var limit := half - r
		p = Vector2(clampf(p.x, -limit, limit), clampf(p.y, -limit, limit))
	for w: Dictionary in boxes:
		var hx := float(w["w"]) / 2.0
		var hz := float(w["d"]) / 2.0
		var c := Vector2(float(w["x"]), float(w["z"]))
		var nearest := Vector2(clampf(p.x, c.x - hx, c.x + hx), clampf(p.y, c.y - hz, c.y + hz))
		var off := p - nearest
		var d := off.length()
		if d < r:
			if d > 0.0001:
				p = nearest + off / d * r
			else:
				p.x = c.x + (hx + r) * (1.0 if p.x >= c.x else -1.0)
	return p


static func ray_circle(o: Vector2, d: Vector2, c: Vector2, r: float) -> float:
	var m := o - c
	var b := m.dot(d)
	var disc := b * b - (m.dot(m) - r * r)
	if disc < 0.0:
		return -1.0
	var t := -b - sqrt(disc)
	return t if t >= 0.0 else -1.0


static func ray_box(o: Vector2, d: Vector2, w: Dictionary) -> float:
	var lo := Vector2(float(w["x"]) - float(w["w"]) / 2.0, float(w["z"]) - float(w["d"]) / 2.0)
	var hi := Vector2(float(w["x"]) + float(w["w"]) / 2.0, float(w["z"]) + float(w["d"]) / 2.0)
	var t_min := 0.0
	var t_max := INF
	for axis in 2:
		if absf(d[axis]) < 0.00001:
			if o[axis] < lo[axis] or o[axis] > hi[axis]:
				return INF
		else:
			var t1: float = (lo[axis] - o[axis]) / d[axis]
			var t2: float = (hi[axis] - o[axis]) / d[axis]
			t_min = maxf(t_min, minf(t1, t2))
			t_max = minf(t_max, maxf(t1, t2))
			if t_min > t_max:
				return INF
	return t_min


static func ray_cast(o: Vector2, d: Vector2, boxes: Array, circles: Array, max_t: float) -> Dictionary:
	var wall_t := max_t
	for w: Dictionary in boxes:
		wall_t = minf(wall_t, ray_box(o, d, w))
	var best := -1
	var best_t := wall_t
	for i in circles.size():
		var t := ray_circle(o, d, circles[i]["pos"], float(circles[i]["radius"]))
		if t >= 0.0 and t < best_t:
			best_t = t
			best = i
	return {"t": best_t, "index": best, "wall": best < 0 and wall_t < max_t}


static func line_clear(a: Vector2, b: Vector2, boxes: Array) -> bool:
	var d := b - a
	var length := d.length()
	if length < 0.001:
		return true
	d /= length
	for w: Dictionary in boxes:
		if ray_box(a, d, w) < length:
			return false
	return true
