extends RefCounted
## Spielt wie ein guter Spieler: folgt Plattform-Pfad aller Stages, springt an Kanten, weicht Gegnern aus, meidet Blitze, besiegt Boss.

static func _gap(sim, from_index: int, to_index: int) -> float:
	var plats: Array = sim._stage_cfg["platforms"]
	var from_plat: Dictionary = plats[from_index]
	var to_plat: Dictionary = plats[to_index]
	var from_pos: Vector3 = sim.platform_pos(from_index)
	var to_pos: Vector3 = sim.platform_pos(to_index)
	var dx := maxf(absf(from_pos.x - to_pos.x) - (float(from_plat["w"]) + float(to_plat["w"])) / 2.0, 0.0)
	var dz := maxf(absf(from_pos.z - to_pos.z) - (float(from_plat["d"]) + float(to_plat["d"])) / 2.0, 0.0)
	return Vector2(dx, dz).length()


static func _enemy_ahead(sim, ahead_pos: Vector2) -> Dictionary:
	for ei in sim._enemies.size():
		var epos: Vector3 = sim._enemy_positions[ei]
		var d := Vector2(ahead_pos.x - epos.x, ahead_pos.y - epos.z)
		if d.length() < 1.5:
			return {"index": ei, "pos": Vector2(epos.x, epos.z)}
	return {}


static func _can_jump_on_boss(sim) -> bool:
	if sim._boss_hp <= 0.0 or sim._boss_phase == 0:
		return false
	var player_pos_3d: Vector3 = Vector3(sim.player_pos.x, sim.player_y, sim.player_pos.y)
	var d: Vector3 = player_pos_3d - sim._boss_position
	return d.length() < float(sim._boss["radius"]) + 1.0 and sim.vy <= 0.0


static func _strafe_from_boss(sim) -> void:
	var player_pos_3d: Vector3 = Vector3(sim.player_pos.x, sim.player_y, sim.player_pos.y)
	var away: Vector3 = player_pos_3d - sim._boss_position
	away.y = 0.0
	if away.length() > 0.0:
		away = away.normalized()
		sim.move = Vector2(away.x, away.z)
		sim.yaw = atan2(-away.x, -away.z)


static func _wait_for_platform(sim, current_index: int, target_index: int) -> bool:
	var plat: Dictionary = sim._stage_cfg["platforms"][target_index]
	var kind: String = String(plat["kind"])
	var gap: float = _gap(sim, current_index, target_index)
	if kind == "slide":
		var range_val: float = float(plat["range"])
		var speed: float = float(plat["speed"])
		var offset_z: float = sin(sim.time * speed) * range_val
		var target_z: float = float(plat["z"]) + offset_z
		var current_plat: Dictionary = sim._stage_cfg["platforms"][current_index]
		var current_z: float = float(current_plat["z"])
		var dz := absf(current_z - target_z)
		return gap > 3.5 or dz > 2.5
	elif kind == "lift":
		var range_val: float = float(plat["range"])
		var speed: float = float(plat["speed"])
		var offset_y: float = (sin(sim.time * speed) + 1.0) * range_val
		var target_y: float = float(plat["y"]) + offset_y
		var dy: float = target_y - sim.player_y
		return gap > 3.5 or dy > 1.3
	elif kind == "rotating":
		var speed: float = float(plat["speed"])
		var radius: float = float(plat["radius"])
		var angle: float = sim.time * speed
		var target_x: float = float(plat["x"]) + sin(angle) * radius
		var target_z: float = float(plat["z"]) + cos(angle) * radius
		var current_plat: Dictionary = sim._stage_cfg["platforms"][current_index]
		var current_pos: Vector3 = sim.platform_pos(current_index)
		var dx := absf(current_pos.x - target_x)
		var dz := absf(current_pos.z - target_z)
		return gap > 3.5 or Vector2(dx, dz).length() > 2.5
	return false


static func act(sim) -> void:
	sim.sprint = true
	var plats: Array = sim._stage_cfg["platforms"]
	var current: int = sim.last_standing
	var target_index := mini(current + 1, plats.size() - 1)
	var goal_mode := current >= plats.size() - 1
	var target: Vector3 = sim.platform_pos(target_index)
	var aim := Vector2(target.x, target.z)
	if goal_mode:
		aim = Vector2(float(sim._stage_cfg["goal"]["x"]), float(sim._stage_cfg["goal"]["z"]))
	var to: Vector2 = aim - sim.player_pos
	if to.length() < 0.2:
		sim.move = Vector2.ZERO
		return

	if sim._boss_hp > 0.0 and sim._boss_phase > 0:
		if sim._boss_phase == 3:
			_strafe_from_boss(sim)
			if sim._lightning_warning:
				var warn_d: Vector2 = Vector2(sim.player_pos.x - sim._lightning_warn_pos.x, sim.player_pos.y - sim._lightning_warn_pos.y)
				if warn_d.length() < 2.0:
					var away: Vector2 = warn_d.normalized()
					sim.move = away
					sim.yaw = atan2(-away.x, -away.y)
			return
		elif sim._boss_phase <= 2:
			if _can_jump_on_boss(sim):
				sim.jump_request = true
			return

	if sim._lightning_warning:
		var warn_d: Vector2 = Vector2(sim.player_pos.x - sim._lightning_warn_pos.x, sim.player_pos.y - sim._lightning_warn_pos.y)
		if warn_d.length() < 2.5:
			var away: Vector2 = warn_d.normalized()
			sim.move = away * 0.5
			sim.yaw = atan2(-away.x, -away.y)
			return

	var enemy_info: Dictionary = _enemy_ahead(sim, sim.player_pos + to.normalized() * 2.0)
	if enemy_info:
		var enemy_pos: Vector2 = enemy_info["pos"]
		var to_enemy: Vector2 = enemy_pos - sim.player_pos
		var perp: Vector2 = Vector2(-to_enemy.y, to_enemy.x).normalized()
		sim.move = perp * 0.5
		sim.yaw = atan2(-perp.x, -perp.y)
		return

	sim.yaw = atan2(-to.x, -to.y)
	sim.move = Vector2(0, 1)

	if not sim.on_ground or goal_mode:
		return

	var ahead: Vector2 = sim.player_pos + to.normalized() * 0.35
	if not sim.supported_at(ahead):
		var dy: float = target.y - sim.player_y
		var gap: float = _gap(sim, current, target_index)
		if gap <= 3.5 and dy <= 1.3 and sim.platform_alive(target_index):
			sim.jump_request = true
		else:
			sim.move = Vector2.ZERO