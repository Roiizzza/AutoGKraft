extends RefCounted
## Faehrt wie ein guter Spieler: zielt auf einen Punkt vor dem Auto auf der Streckenmitte und gibt je nach
## Kurve Gas. Nur Eingaben: move.x (lenken), move.y (Gas).


static func act(sim) -> void:
	sim.sprint = false
	var n: int = sim.centerline.size()
	var look := 5 + int(clampf(sim.speed / 5.0, 0.0, 6.0))
	var target: Vector2 = sim.centerline[(sim.progress + look) % n]
	# Sandsturm-Wind kompensieren: Zielpunkt gegen den Wind verschieben
	if sim.sandstorm_active:
		target += sim.sandstorm_wind * 0.3
	var to: Vector2 = target - sim.player_pos
	var want := atan2(-to.x, -to.y)
	var diff := wrapf(want - sim.yaw, -PI, PI)
	sim.move.x = clampf(-diff * 2.2, -1.0, 1.0)
	var turn := absf(diff)
	sim.move.y = 1.0 if turn < 0.35 or sim.speed < 14.0 else 0.0
	if turn > 0.9 and sim.speed > 12.0:
		sim.move.y = -0.6