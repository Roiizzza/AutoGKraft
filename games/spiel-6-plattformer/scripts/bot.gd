extends RefCounted
class_name Bot

static func act(sim) -> void:
	var stage_cfg = sim.stage_cfg
	var current_pos = sim.player_pos
	var current_idx = sim.standing if sim.standing >= 0 else sim.last_standing
	var next_idx = min(current_idx + 1, stage_cfg.platforms.size() - 1)
	var target_pos = sim.platform_pos(next_idx)
	var target_y = sim.platform_y(next_idx)
	var dist = current_pos.distance_to(target_pos)
	
	# Predict target position for moving platforms
	var next_pf = stage_cfg.platforms[next_idx]
	var time_to_reach = dist / max(0.1, sim.cfg["player_speed"] * sim.cfg["sprint_factor"])
	
	if next_pf.kind == "slide":
		var move_range = next_pf.get("range", 2.0)
		var speed = next_pf.get("speed", 1.0)
		var offset = sim.platform_offsets[next_idx]
		var predicted_offset = offset + speed * time_to_reach
		while predicted_offset > move_range:
			predicted_offset = move_range - (predicted_offset - move_range)
		while predicted_offset < -move_range:
			predicted_offset = -move_range - (predicted_offset + move_range)
		target_pos.x = next_pf.x + predicted_offset
	elif next_pf.kind == "lift":
		var move_range = next_pf.get("range", 2.0)
		var speed = next_pf.get("speed", 1.0)
		var offset = sim.platform_offsets[next_idx]
		var predicted_offset = offset + speed * time_to_reach
		while predicted_offset > move_range:
			predicted_offset = move_range - (predicted_offset - move_range)
		while predicted_offset < 0.0:
			predicted_offset = -predicted_offset
		target_y = next_pf.y + predicted_offset
	elif next_pf.kind == "rotating":
		var speed = next_pf.get("speed", 0.5)
		var predicted_offset = sim.platform_offsets[next_idx] + speed * time_to_reach
		var r = next_pf.get("range", 2.0)
		target_pos.x = next_pf.x + sin(predicted_offset) * r
		target_pos.y = next_pf.z + cos(predicted_offset) * r
	
	# Face target
	var to_target = (target_pos - current_pos).normalized()
	if to_target.length() > 0.01:
		sim.yaw = atan2(-to_target.x, -to_target.y)
	
	var forward = Vector2(-sin(sim.yaw), -cos(sim.yaw))
	var right = Vector2(cos(sim.yaw), -sin(sim.yaw))
	
	var should_jump = false
	var at_edge = false
	var wait_for_lift = false
	
	if sim.on_ground and sim.standing >= 0:
		var pf = stage_cfg.platforms[sim.standing]
		var pp = sim.platform_pos(sim.standing)
		var hw = pf.w * 0.5
		var hd = pf.d * 0.5
		var edge_margin = 0.5
		if abs(current_pos.x - pp.x) > hw - edge_margin or abs(current_pos.y - pp.y) > hd - edge_margin:
			at_edge = true
		
		# FALLING PLATFORM: jump immediately
		if pf.kind == "falling" and sim.platform_states[sim.standing] == 1:
			should_jump = true
			var next_pp = sim.platform_pos(next_idx)
			var to_next = (next_pp - current_pos).normalized()
			if to_next.length() > 0.01:
				sim.yaw = atan2(-to_next.x, -to_next.y)
				forward = Vector2(-sin(sim.yaw), -cos(sim.yaw))
				right = Vector2(cos(sim.yaw), -sin(sim.yaw))
			sim.move_input = Vector2(0, 1)
			sim.sprint = true
		
		# LIFT PLATFORM
		if pf.kind == "lift":
			var current_lift_y = sim.platform_y(sim.standing)
			var height_diff = abs(current_lift_y - target_y)
			if height_diff < 0.6:
				if at_edge:
					should_jump = true
			else:
				wait_for_lift = true
				if at_edge:
					sim.move_input = Vector2.ZERO
				else:
					var edge_dir = 1.0 if next_pf.x > current_pos.x else -1.0
					var move_dir_lift = Vector2(edge_dir, 0.0)
					var dot_f = move_dir_lift.dot(forward)
					var dot_r = move_dir_lift.dot(right)
					sim.move_input = Vector2(dot_r, dot_f)
				sim.sprint = true
	
	var current_platform_y = sim.platform_y(sim.standing) if sim.standing >= 0 else sim.player_y - 0.5
	var max_jump_rise = sim.cfg["jump_speed"] * sim.cfg["jump_speed"] / (2.0 * sim.cfg["gravity"])
	var max_reachable_y = current_platform_y + 0.5 + max_jump_rise
	var target_is_lift = next_pf.kind == "lift"
	var lift_reachable = target_y <= max_reachable_y
	
	# Jump if target is higher and reachable
	if dist < 4.0 and target_y > current_platform_y + 0.3 and (not target_is_lift or lift_reachable):
		should_jump = true
	
	# Lift-specific
	if target_is_lift:
		if not lift_reachable and at_edge:
			wait_for_lift = true
		elif lift_reachable and at_edge and sim.on_ground:
			should_jump = true
			wait_for_lift = false
	elif at_edge and sim.on_ground and next_idx < stage_cfg.platforms.size():
		var next_pp = sim.platform_pos(next_idx)
		var next_hw = next_pf.w * 0.5
		var curr_pf = stage_cfg.platforms[sim.standing]
		var curr_pp = sim.platform_pos(sim.standing)
		var curr_hw = curr_pf.w * 0.5
		var gap = abs(next_pp.x - curr_pp.x) - (next_hw + curr_hw)
		if gap > 0.15 or dist < 2.5:
			should_jump = true
	
	# Proactive jump when approaching edge
	if sim.on_ground and sim.standing >= 0 and not at_edge:
		var pf = stage_cfg.platforms[sim.standing]
		var pp = sim.platform_pos(sim.standing)
		var hw = pf.w * 0.5
		var dist_to_edge_x = hw - abs(current_pos.x - pp.x)
		var dist_to_edge_z = hw - abs(current_pos.y - pp.y)
		var min_dist_to_edge = min(dist_to_edge_x, dist_to_edge_z)
		if min_dist_to_edge < 1.2 and dist < 3.5:
			should_jump = true
	
	# COIN COLLECTION
	var best_coin_dir = Vector2.ZERO
	var best_coin_dist = 100.0
	for i in range(stage_cfg.coins.size()):
		if sim.coins_taken[i]:
			continue
		var coin = stage_cfg.coins[i]
		var coin_pos = Vector2(coin.x, coin.z)
		var coin_dist = current_pos.distance_to(coin_pos)
		if coin_dist < 4.0 and coin_dist < best_coin_dist:
			best_coin_dist = coin_dist
			best_coin_dir = (coin_pos - current_pos).normalized()
	
	# ENEMY HANDLING
	var enemy_on_path = false
	if sim.on_ground and sim.standing >= 0:
		for e in sim.enemies:
			if e.defeated:
				continue
			if e.platform_index == sim.standing:
				var enemy_dist = current_pos.distance_to(e.pos)
				var to_enemy = (e.pos - current_pos).normalized()
				var dot = to_enemy.dot(forward)
				if dot > 0.15 and enemy_dist < 5.5:
					should_jump = true
					enemy_on_path = true
			elif e.platform_index == next_idx:
				var enemy_dist = current_pos.distance_to(e.pos)
				if enemy_dist < 6.0:
					should_jump = true
					enemy_on_path = true
	elif _enemy_ahead(sim):
		var enemy = _get_nearest_enemy(sim)
		if enemy and sim.on_ground:
			var enemy_dist = current_pos.distance_to(enemy.pos)
			if enemy_dist < 5.5:
				should_jump = true
				enemy_on_path = true
	
	# Lightning avoidance
	if sim.lightning_warn_timer > 0.0:
		var warn_pos = sim.lightning_warn_pos
		var dist_to_warn = current_pos.distance_to(warn_pos)
		if dist_to_warn < 4.5:
			var away = (current_pos - warn_pos).normalized()
			sim.move_input = Vector2(away.dot(right), away.dot(forward))
			should_jump = false
	
	# Boss handling
	if sim.boss and not sim.boss.defeated:
		var boss = sim.boss
		var boss_pos = boss.pos
		var dist_to_boss = current_pos.distance_to(boss_pos)
		if boss.phase <= 2:
			if dist_to_boss < 5.5 and sim.on_ground:
				should_jump = true
				sim.move_input = Vector2.ZERO
		elif boss.phase == 3:
			if dist_to_boss < 6.5:
				var away = (current_pos - boss_pos).normalized()
				sim.move_input = Vector2(away.dot(right), away.dot(forward))
	
	# Wind gust boost
	if sim.wind_gust_timer > 0.0 and sim.on_ground and dist > 2.0:
		should_jump = true
	
	# Emergency jump if falling
	if not sim.on_ground and sim.vy < 0.0:
		var next_pf2 = stage_cfg.platforms[next_idx]
		var next_pp = sim.platform_pos(next_idx)
		var next_py = sim.platform_y(next_idx)
		var horizontal_dist = current_pos.distance_to(next_pp)
		if horizontal_dist < 2.5 and sim.player_y > next_py + 0.5:
			should_jump = true
	
	# Apply movement - deterministic slowdown
	if wait_for_lift and at_edge:
		sim.move_input = Vector2.ZERO
		sim.sprint = false
	elif sim.on_ground and sim.standing >= 0 and stage_cfg.platforms[sim.standing].kind == "lift" and at_edge:
		sim.move_input = Vector2.ZERO
		sim.sprint = false
		var pf = stage_cfg.platforms[sim.standing]
		var curr_pp = sim.platform_pos(sim.standing)
		var curr_hw = pf.w * 0.5
		var next_pp = sim.platform_pos(next_idx)
		var next_hw = next_pf.w * 0.5
		var gap = abs(next_pp.x - curr_pp.x) - (next_hw + curr_hw)
		var current_platform_y2 = sim.platform_y(sim.standing)
		var max_jump_rise2 = sim.cfg["jump_speed"] * sim.cfg["jump_speed"] / (2.0 * sim.cfg["gravity"])
		var max_reachable_y2 = current_platform_y2 + 0.5 + max_jump_rise2
		if gap > 0.15 and target_y <= max_reachable_y2:
			should_jump = true
	else:
		# Deterministic sprint decision based on position hash
		var pos_hash = int(current_pos.x * 100 + current_pos.y * 100) % 10
		var use_sprint = (sim.time_left > stage_cfg.time_limit * 0.3) and (pos_hash > 2)
		sim.move_input = Vector2(0, 1)
		if best_coin_dir != Vector2.ZERO and sim.on_ground and not enemy_on_path:
			var coin_dot_f = best_coin_dir.dot(forward)
			var coin_dot_r = best_coin_dir.dot(right)
			if coin_dot_f > 0.2:
				sim.move_input = Vector2(coin_dot_r * 0.7, max(0.6, coin_dot_f))
		sim.sprint = use_sprint
	
	if should_jump and sim.coyote_timer > 0.0:
		sim.jump_request = true
	
	# Stage progression for test
	if sim.status == "won" and sim.stage < 3:
		sim.stage += 1
		sim._load_stage(sim.stage)

static func _enemy_ahead(sim) -> bool:
	var current_pos = sim.player_pos
	var forward = Vector2(-sin(sim.yaw), -cos(sim.yaw))
	for e in sim.enemies:
		if e.defeated:
			continue
		var to_enemy = (e.pos - current_pos).normalized()
		var dot = to_enemy.dot(forward)
		var dist = current_pos.distance_to(e.pos)
		if dot > 0.35 and dist < 6.5:
			return true
	return false

static func _get_nearest_enemy(sim) -> Dictionary:
	var current_pos = sim.player_pos
	var nearest = null
	var nearest_dist = 100.0
	for e in sim.enemies:
		if e.defeated:
			continue
		var dist = current_pos.distance_to(e.pos)
		if dist < nearest_dist:
			nearest_dist = dist
			nearest = e
	return nearest