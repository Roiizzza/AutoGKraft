extends RefCounted
## Spielt wie ein guter Spieler: laeuft Plattform fuer Plattform zum Ziel, springt an der Kante,
## wartet, wenn die naechste Plattform gerade zu weit weg ist. Nur Eingaben: move, yaw, jump_request.


static func _gap(sim, i: int) -> float:
	var plat: Dictionary = sim.cfg["platforms"][i]
	var c: Vector3 = sim.platform_pos(i)
	var dx := maxf(absf(sim.player_pos.x - c.x) - float(plat["w"]) / 2.0, 0.0)
	var dz := maxf(absf(sim.player_pos.y - c.z) - float(plat["d"]) / 2.0, 0.0)
	return Vector2(dx, dz).length()


static func act(sim) -> void:
	sim.sprint = false
	var plats: Array = sim.cfg["platforms"]
	var current: int = sim.last_standing
	var target_index := mini(current + 1, plats.size() - 1)
	var goal_mode := current >= plats.size() - 1
	var target: Vector3 = sim.platform_pos(target_index)
	var aim := Vector2(target.x, target.z)
	if goal_mode:
		aim = Vector2(float(sim.cfg["goal"]["x"]), float(sim.cfg["goal"]["z"]))
	var to: Vector2 = aim - sim.player_pos
	if to.length() < 0.2:
		sim.move = Vector2.ZERO
		return
	sim.yaw = atan2(-to.x, -to.y)
	sim.move = Vector2(0, 1)
	if not sim.on_ground or goal_mode:
		return
	var ahead: Vector2 = sim.player_pos + to.normalized() * 0.35
	if not sim.supported_at(ahead):
		var dy: float = target.y - sim.player_y
		if _gap(sim, target_index) <= 3.0 and dy <= 1.3 and sim.platform_alive(target_index):
			sim.jump_request = true
		else:
			sim.move = Vector2.ZERO # warten, bis die Plattform passt
