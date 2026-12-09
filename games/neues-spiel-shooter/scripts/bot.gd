extends RefCounted
## Bot für Sternenstaub-Jäger. Schützt Harvester, weicht aus, wählt Perk 0.

static func act(sim) -> void:
	if not sim.perk_choices.is_empty():
		var best_perk := 0
		var hp_ratio: float = sim.hp / float(sim.stats["hp_max"])
		var perk_scores: Array = []
		for i in range(sim.perk_choices.size()):
			var perk: Dictionary = sim.perk_choices[i]
			var score: float = 0.0
			if hp_ratio < 0.4 and (perk["stat"] == "hp_max" or perk["stat"] == "shield_max"):
				score = 100.0
			elif perk["stat"] == "damage":
				score = 50.0
			elif perk["stat"] == "fire_interval":
				score = 45.0
			elif perk["stat"] == "player_speed":
				score = 40.0
			elif perk["stat"] == "range":
				score = 35.0
			elif perk["stat"] == "dash":
				score = 30.0
			elif perk["stat"] == "hp_max":
				score = 20.0
			elif perk["stat"] == "shield_max":
				score = 15.0
			elif perk["stat"] == "harvester_regen":
				score = 10.0
			else:
				score = 5.0
			perk_scores.append({"index": i, "score": score})
		
		perk_scores.sort_custom(func(a: Dictionary, b: Dictionary): return a["score"] > b["score"])
		best_perk = perk_scores[0]["index"]
		sim.choose_perk(best_perk)
		return
	
	var harvester_pos := Vector2.ZERO
	var enemies_in_range := 0
	var enemies_near_player := 0
	var imminent_threats := []
	
	for e: Dictionary in sim.enemies:
		var etype: Dictionary = sim._level_cfg["enemy_types"][e["type"]]
		if etype.get("stealth", false) and e["stealth_active"]:
			continue
		var d_player: float = sim.player_pos.distance_to(e["pos"])
		var d_harv: float = e["pos"].distance_to(harvester_pos)
		
		if d_player <= float(sim.cfg["auto_fire_range"]):
			enemies_in_range += 1
		if d_player < 4.0:
			enemies_near_player += 1
		
		if d_harv < 4.0:
			imminent_threats.append({"enemy": e, "d_harv": d_harv, "d_player": d_player, "pos": e["pos"]})
	
	if sim.boss_active:
		var d_boss_player: float = sim.player_pos.distance_to(sim.boss["pos"])
		var d_boss_harv: float = sim.boss["pos"].distance_to(harvester_pos)
		if d_boss_player <= float(sim.cfg["auto_fire_range"]):
			enemies_in_range += 1
		if d_boss_harv < 4.0:
			imminent_threats.append({"enemy": sim.boss, "d_harv": d_boss_harv, "d_player": d_boss_player, "pos": sim.boss["pos"]})
	
	sim.fire = false
	sim.move = Vector2.ZERO
	sim.sprint = true
	sim.dash = false
	
	if enemies_in_range > 0:
		sim.fire = true
	
	var patrol_angle: float = sim.time * 1.0
	var patrol_pos: Vector2 = Vector2(cos(patrol_angle), sin(patrol_angle)) * 8.5
	var to_patrol: Vector2 = patrol_pos - sim.player_pos
	var wish: Vector2 = Vector2.ZERO
	
	if to_patrol.length() > 1.0:
		wish += to_patrol.normalized() * 0.7
	
	var primary_threat_pos: Vector2 = Vector2.ZERO
	var has_imminent := false
	
	for threat in imminent_threats:
		has_imminent = true
		wish += (threat.pos - sim.player_pos).normalized() * 1.0
		primary_threat_pos = threat.pos
	
	if (enemies_near_player >= 3 or has_imminent) and sim.dash_cd <= 0.0:
		sim.dash = true
		return
	
	wish = wish.limit_length(1.0)
	sim.move = wish
	
	if has_imminent:
		var to_threat: Vector2 = primary_threat_pos - sim.player_pos
		sim.yaw = atan2(-to_threat.x, -to_threat.y)
	else:
		var tangent: Vector2 = Vector2(-sin(patrol_angle), cos(patrol_angle))
		sim.yaw = atan2(-tangent.x, -tangent.y)