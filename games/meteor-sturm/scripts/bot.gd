extends RefCounted

class_name Bot

static func act(sim: Sim) -> void:
	if sim.pending_upgrades.size() > 0:
		sim.apply_upgrade(_choose_best_upgrade(sim))
		sim.bot_state["target_change_timer"] = 0.0
		return

	if sim.status != "playing":
		return

	sim.bot_state["target_change_timer"] += 0.05
	if sim.bot_state["target_change_timer"] >= 0.5:
		sim.bot_state["target_change_timer"] = 0.0
		sim.bot_state["last_target_x"] = _find_best_x(sim)
	
	sim.target_x = sim.bot_state["last_target_x"]

static func _choose_best_upgrade(sim: Sim) -> int:
	var choices = sim.pending_upgrades
	var has_shield = sim.upgrades.has("player_shield")
	var lives = sim.lives

	var shield_priority = 100 if not has_shield else 10
	var priority = {
		"player_shield": shield_priority,
		"player_double_shot": 95,
		"player_fire_rate": 85,
		"player_pierce": 75,
		"player_spread": 65,
		"player_magnet": 55
	}

	var best_idx = 0
	var best_score = -1
	for i in range(choices.size()):
		var id = choices[i]["id"]
		var score = priority.get(id, 0)
		score += choices[i]["level"] * 5
		if score > best_score:
			best_score = score
			best_idx = i
	return best_idx

static func _find_best_x(sim: Sim) -> float:
	var player_x = sim.player_x
	var player_y = 1280.0 - 75.0 + 37.5
	var best_x = player_x
	var best_score = -1e9

	for test_x in range(50, 671, 4):
		var score = _evaluate_position(sim, test_x, player_y)
		var move_cost = abs(test_x - player_x) * 0.5
		score -= move_cost
		if score > best_score:
			best_score = score
			best_x = test_x

	return clamp(best_x, 30.0, 720.0 - 30.0)

static func _evaluate_position(sim: Sim, test_x: float, test_y: float) -> float:
	var score = 0.0
	var player_half_w = 30.0
	var player_half_h = 25.0
	var has_magnet = sim.upgrades.has("player_magnet")
	var magnet_radius = sim.cfg["magnet_radius"]

	var danger = 0.0
	var crystal_bonus = 0.0
	var shoot_bonus = 0.0

	for entity in sim.entities:
		var type_id = entity.get("type", "")

		if entity.get("is_enemy", false):
			var time_to_reach = _time_to_reach_player(entity, test_x, test_y, player_half_w, player_half_h)
			if time_to_reach > 0.0 and time_to_reach < 8.0:
				danger += 80.0 / max(time_to_reach, 0.1)
				if type_id == "meteor_big":
					danger += 20.0 / max(time_to_reach, 0.1)
				elif type_id == "mine":
					danger += 15.0 / max(time_to_reach, 0.1)
				elif type_id == "comet":
					danger += 10.0 / max(time_to_reach, 0.1)

			var dx = entity.x - test_x
			if abs(dx) < 100.0 and entity.y < test_y:
				var enemy_score = entity.get("score", 0)
				shoot_bonus += enemy_score * 1.0 / max(test_y - entity.y, 50.0)

		elif entity.get("is_enemy_laser", false):
			var time_to_reach = _time_to_reach_player(entity, test_x, test_y, player_half_w, player_half_h)
			if time_to_reach > 0.0 and time_to_reach < 5.0:
				danger += 80.0 / max(time_to_reach, 0.1)

		elif type_id == "crystal":
			var dx = entity.x - test_x
			var dy = entity.y - test_y
			var dist = sqrt(dx * dx + dy * dy)
			if dist < 400.0:
				crystal_bonus += 20.0 / max(dist, 1.0)

	var center_bonus = (360.0 - abs(test_x - 360.0)) * 0.5

	score = crystal_bonus + center_bonus + shoot_bonus - danger
	return score

static func _time_to_reach_player(entity: Dictionary, target_x: float, target_y: float, player_half_w: float, player_half_h: float) -> float:
	var speed_y = entity.get("speed_y", 0.0)
	var speed_x = entity.get("speed_x", 0.0)

	if speed_y == 0.0:
		return -1.0

	var entity_half_w = entity.w / 2.0
	var entity_half_h = entity.h / 2.0
	var player_top = target_y - player_half_h
	var player_bottom = target_y + player_half_h
	var entity_top_0 = entity.y - entity_half_h
	var entity_bottom_0 = entity.y + entity_half_h

	var t_start = (player_top - entity_bottom_0) / speed_y
	var t_end = (player_bottom - entity_top_0) / speed_y

	if t_end < 0.0:
		return -1.0
	t_start = max(t_start, 0.0)

	var half_w = entity_half_w + player_half_w

	if speed_x == 0.0:
		var dx = abs(entity.x - target_x)
		if dx < half_w:
			return t_start + 0.01
		return -1.0

	var t_cross = (target_x - entity.x) / speed_x
	if t_cross > t_start and t_cross < t_end:
		return t_cross

	var future_x_start = entity.x + speed_x * t_start
	var future_x_end = entity.x + speed_x * t_end
	if abs(future_x_start - target_x) < half_w or abs(future_x_end - target_x) < half_w:
		return t_start + 0.01

	return -1.0

static func _will_overlap(entity: Dictionary, target_x: float, target_y: float, time: float, player_half_w: float, player_half_h: float) -> bool:
	var type_id = entity.get("type", "")
	var future_x = entity.x
	var future_y = entity.y

	if type_id == "mine":
		var dx = target_x - entity.x
		var seek_speed = entity.get("seek_speed", 60.0)
		var current_speed_x = entity.get("speed_x", 0.0)
		var max_accel = seek_speed * 5.0
		var target_speed_x = 0.0
		if abs(dx) > 0.1:
			var dir = 1.0 if dx > 0.0 else -1.0
			target_speed_x = dir * seek_speed
		var new_speed_x = move_toward(current_speed_x, target_speed_x, max_accel * time)
		future_x = entity.x + new_speed_x * time
		future_y = entity.y + entity.get("speed_y", 0.0) * time
	else:
		future_x = entity.x + entity.get("speed_x", 0.0) * time
		future_y = entity.y + entity.get("speed_y", 0.0) * time

	var half_w = entity.w / 2.0 + player_half_w
	var half_h = entity.h / 2.0 + player_half_h

	return abs(future_x - target_x) < half_w and abs(future_y - target_y) < half_h