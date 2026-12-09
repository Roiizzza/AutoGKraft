extends RefCounted
## Einfache Bewegungsregeln fuer Gegner und Begleiter (alles Vector2 auf dem Boden). Gibt Richtungen
## (Laenge 0 bis 1) zurueck; mit Geschwindigkeit und delta multiplizieren.
## Steer.seek(pos, ziel)           hinlaufen        Steer.flee(pos, gefahr)       weglaufen
## Steer.strafe(pos, ziel)         seitlich kreisen Steer.separate(pos, andere, r) Abstand halten
## Steer.wander(pos, zeit, id)     ziellos schlendern, deterministisch


static func seek(pos: Vector2, target: Vector2) -> Vector2:
	return (target - pos).normalized()


static func flee(pos: Vector2, danger: Vector2) -> Vector2:
	return (pos - danger).normalized()


static func strafe(pos: Vector2, target: Vector2, clockwise := true) -> Vector2:
	var to := (target - pos).normalized()
	return Vector2(-to.y, to.x) * (1.0 if clockwise else -1.0)


static func separate(pos: Vector2, others: Array, radius: float) -> Vector2:
	var push := Vector2.ZERO
	for o: Vector2 in others:
		var d := pos.distance_to(o)
		if d > 0.001 and d < radius:
			push += (pos - o) / d * (radius - d) / radius
	return push.limit_length(1.0)


static func wander(pos: Vector2, time: float, id: int) -> Vector2:
	var angle := sin(time * 0.7 + float(id) * 1.7) * PI + cos(time * 0.3 + float(id)) * PI * 0.5
	return Vector2(cos(angle), sin(angle))
