extends RefCounted
## Bot für Canyon-Rally: Nutzt Drift in Kurven, zielt auf Boost-Tore, bremst vor scharfen Kurven.

static func act(sim) -> void:
	sim.sprint = false
	var n: int = sim.centerline.size()
	var look := 5 + int(clampf(sim.speed / 5.0, 0.0, 8.0))
	
	# Zielpunkt auf der Strecke
	var target: Vector2 = sim.centerline[(sim.progress + look) % n]
	var to: Vector2 = target - sim.player_pos
	var want := atan2(-to.x, -to.y)
	var diff := wrapf(want - sim.yaw, -PI, PI)
	sim.move.x = clampf(-diff * 2.2, -1.0, 1.0)
	
	var turn := absf(diff)
	
	# Drift in Kurven: sprint = true wenn Kurve und schnell genug
	if turn > 0.5 and sim.speed > 10.0:
		sim.sprint = true
	
	# Gas/Bremse
	if turn < 0.35 or sim.speed < 14.0:
		sim.move.y = 1.0
	elif turn > 0.9 and sim.speed > 12.0:
		sim.move.y = -0.6
	else:
		sim.move.y = 0.3
	
	# Boost-Gate ansteuern wenn Boost leer
	if sim.boost_left <= 0.0 and sim.speed > 15.0:
		for b in sim.track["boost_gates"].size():
			var bi: int = sim.track["boost_gates"][b]
			var dist: int = (bi - sim.progress + n) % n
			if dist < 40 and dist > 10:
				# Leicht auf Gate zielen
				var gate_pos: Vector2 = sim.centerline[bi]
				var to_gate: Vector2 = gate_pos - sim.player_pos
				var want_gate := atan2(-to_gate.x, -to_gate.y)
				var diff_gate := wrapf(want_gate - sim.yaw, -PI, PI)
				if absf(diff_gate) < 0.5:
					sim.move.y = 1.0
				break