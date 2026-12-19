extends RefCounted
## Bot fuer Schwebende Gaerten: Pfadfindung zu target_index, bloom/wind_ring nutzen, Waechter vermeiden.

static func _gap(sim, i: int) -> float:
	var plat: Dictionary = sim.cfg["platforms"][i]
	var c: Vector3 = sim.platform_pos(i)
	var dx := maxf(absf(sim.player_pos.x - c.x) - float(plat["w"]) / 2.0, 0.0)
	var dz := maxf(absf(sim.player_pos.y - c.z) - float(plat["d"]) / 2.0, 0.0)
	return Vector2(dx, dz).length()

static func _is_bloom(sim, i: int) -> bool:
	if i < 0 or i >= sim.cfg["platforms"].size():
		return false
	return String(sim.cfg["platforms"][i]["kind"]) == "bloom"

static func _is_wind_ring(sim, i: int) -> bool:
	if i < 0 or i >= sim.cfg["platforms"].size():
		return false
	return String(sim.cfg["platforms"][i]["kind"]) == "wind_ring"

static func _is_wither(sim, i: int) -> bool:
	if i < 0 or i >= sim.cfg["platforms"].size():
		return false
	return String(sim.cfg["platforms"][i]["kind"]) == "wither"

static func _has_guardian(sim, i: int) -> bool:
	for gi in sim._guardians.size():
		if sim._guardian_dead[gi]:
			continue
		if int(sim._guardians[gi]["platform"]) == i:
			var gtype: String = String(sim._guardians[gi]["type"])
			if gtype == "root_walker" or gtype == "bloom_drone":
				return true
	return false

static func _guardian_type_at(sim, i: int) -> String:
	for gi in sim._guardians.size():
		if sim._guardian_dead[gi]:
			continue
		if int(sim._guardians[gi]["platform"]) == i:
			return String(sim._guardians[gi]["type"])
	return ""

static func _guardian_pos_at(sim, i: int) -> Vector3:
	for gi in sim._guardians.size():
		if sim._guardian_dead[gi]:
			continue
		if int(sim._guardians[gi]["platform"]) == i:
			return sim._guardian_pos[gi]
	return Vector3.ZERO

static func _can_reach_platform(sim, from_idx: int, to_idx: int) -> bool:
	if to_idx < 0 or to_idx >= sim.cfg["platforms"].size():
		return false
	if not sim.platform_alive(to_idx):
		return false
	var gap: float = _gap(sim, to_idx)
	var from_plat: Dictionary = sim.cfg["platforms"][from_idx]
	var to_plat: Dictionary = sim.cfg["platforms"][to_idx]
	var from_pos: Vector3 = sim.platform_pos(from_idx)
	var to_pos: Vector3 = sim.platform_pos(to_idx)
	var dy: float = to_pos.y - from_pos.y
	# Normale Sprungreichweite ~2.5m horizontal, 1.2m vertikal
	# Bloom/Windring erhoehen Reichweite
	var max_gap: float = 2.5
	var max_dy: float = 1.2
	if _is_bloom(sim, to_idx) or _is_wind_ring(sim, to_idx):
		max_gap = 3.5
		max_dy = 2.5
	return gap <= max_gap and dy <= max_dy

static func _dist_to_platform_edge(sim, plat_idx: int, dir: Vector2) -> float:
	if plat_idx < 0 or plat_idx >= sim.cfg["platforms"].size():
		return INF
	var plat: Dictionary = sim.cfg["platforms"][plat_idx]
	var c: Vector3 = sim.platform_pos(plat_idx)
	var half_w: float = float(plat["w"]) / 2.0
	var half_d: float = float(plat["d"]) / 2.0
	var local_x: float = sim.player_pos.x - c.x
	var local_z: float = sim.player_pos.y - c.z
	var margin: float = float(sim.cfg["player_radius"]) * 0.6
	if absf(dir.x) > absf(dir.y):
		var edge: float = half_w - margin
		if dir.x > 0:
			return edge - local_x
		else:
			return local_x + edge
	else:
		var edge: float = half_d - margin
		if dir.y > 0:
			return edge - local_z
		else:
			return local_z + edge

static func _guardian_on_platform(sim, plat_idx: int) -> Dictionary:
	for gi in sim._guardians.size():
		if sim._guardian_dead[gi]:
			continue
		if int(sim._guardians[gi]["platform"]) == plat_idx:
			return sim._guardians[gi]
	return {}

static func act(sim) -> void:
	var plats: Array = sim.cfg["platforms"]
	var current: int = sim.last_standing
	var target_index := mini(current + 1, plats.size() - 1)
	var goal_mode := current >= plats.size() - 1
	
	# Sprint-Logik: falling-Plattformen, echte Lücken, gefährliche Waechter auf aktueller Plattform
	var need_sprint := false
	if current >= 0 and current < plats.size():
		var cur_plat: Dictionary = plats[current]
		if String(cur_plat["kind"]) == "falling":
			need_sprint = true
		# Sprinten wenn bloome_drone oder root_walker auf aktueller Plattform
		var guardian := _guardian_on_platform(sim, current)
		if guardian:
			var gtype: String = String(guardian["type"])
			if gtype == "bloom_drone" or gtype == "root_walker":
				need_sprint = true
	# Prüfe ob nächster Sprung eine echte Lücke hat
	var next_gap: float = _gap(sim, target_index)
	if next_gap > 1.0:
		need_sprint = true
	sim.sprint = need_sprint
	
	# Suche naechstes erreichbares Ziel (bevoruge bloom/wind_ring/pickups)
	var best_target := target_index
	var best_score := -INF
	for i in range(current + 1, min(current + 8, plats.size())):
		if not sim.platform_alive(i):
			continue
		if _is_wither(sim, i):
			continue # Wither-Plattformen meiden
		var reachable := _can_reach_platform(sim, current, i)
		if not reachable:
			continue
		var score: float = 0.0
		# Bevoruge bloom und wind_ring
		if _is_bloom(sim, i):
			score += 10.0
		if _is_wind_ring(sim, i):
			score += 8.0
		# Bevoruge Plattformen mit Pickups
		for pi in sim._pickups.size():
			if not sim._pickup_taken[pi] and int(sim._pickups[pi]["platform"]) == i:
				score += 5.0
		# Bevoruge naeheres Ziel (kleinerer Index)
		score += (plats.size() - i) * 0.1
		# Vermeide Waechter auf Zielplattform
		if _has_guardian(sim, i):
			var gtype := _guardian_type_at(sim, i)
			if gtype == "bloom_drone":
				score -= 3.0
			elif gtype == "root_walker":
				score -= 1.0
		if score > best_score:
			best_score = score
			best_target = i
	target_index = best_target
	
	var target: Vector3 = sim.platform_pos(target_index)
	var aim := Vector2(target.x, target.z)
	if goal_mode:
		var goal: Dictionary = sim.cfg["goal"]
		aim = Vector2(float(goal["x"]), float(goal["z"]))
	var to: Vector2 = aim - sim.player_pos
	if to.length() < 0.3:
		sim.move = Vector2.ZERO
		return
	sim.yaw = atan2(-to.x, -to.y)
	sim.move = Vector2(0, 1)
	
	if not sim.on_ground or goal_mode:
		return
	
	# Waechter-Vermeidung auf aktueller Plattform
	if current >= 0 and current < plats.size():
		var guardian := _guardian_on_platform(sim, current)
		if guardian and not sim._guardian_dead[sim._guardians.find(guardian)]:
			var gtype: String = String(guardian["type"])
			if gtype == "bloom_drone":
				# Seitlich ausweichen
				var perp: Vector2 = Vector2(-to.y, to.x).normalized()
				sim.move = (Vector2(0, 1) + perp * 0.5).normalized()
			elif gtype == "root_walker":
				# Versuchen, auf Waechter zu springen (defeat)
				var gpos: Vector3 = _guardian_pos_at(sim, current)
				var plat: Dictionary = plats[current]
				var plat_pos: Vector3 = sim.platform_pos(current)
				var half_w: float = float(plat["w"]) / 2.0
				var at_edge: bool = absf(gpos.x - plat_pos.x) > half_w * 0.6
				var dist_to_guardian: float = Vector2(sim.player_pos.x - gpos.x, sim.player_pos.y - gpos.z).length()
				if at_edge and dist_to_guardian < 2.0 and sim.on_ground:
					sim.jump_request = true
	
	var ahead: Vector2 = sim.player_pos + to.normalized() * 0.35
	var gap: float = _gap(sim, target_index)
	var dy: float = target.y - sim.player_y
	var is_next_platform: bool = target_index == current + 1
	var dist_to_edge: float = _dist_to_platform_edge(sim, current, to.normalized())
	
	# Springen wenn: keine Bodenunterstützung VORAUS, ODER nächstes Platform mit echter Lücke und wir nah am Rand
	var should_jump: bool = false
	if not sim.supported_at(ahead):
		should_jump = true
	elif is_next_platform and gap > 0.5 and dist_to_edge < 1.0:
		should_jump = true
	
	if should_jump:
		var can_jump: bool = gap <= 3.0 and dy <= 1.3 and sim.platform_alive(target_index)
		
		# Nicht springen bei winzigen Luecken auf gleicher Hoehe
		if gap < 0.5 and dy <= 0.1:
			can_jump = false
		
		# Bloom-Plattform: frueh springen fuer Boost
		if _is_bloom(sim, target_index) and gap <= 3.5 and dy <= 2.5:
			if sim._bloom_cooldown_timer <= 0.0:
				can_jump = true
				sim.jump_request = true
		# Windring in Reichweite: ziele darauf
		elif _is_wind_ring(sim, target_index) and gap <= 3.5:
			if sim._wind_ring_cooldown_timer <= 0.0:
				can_jump = true
				sim.jump_request = true
		# Root_walker auf Ziel: warte Luecke, springe von oben
		elif _has_guardian(sim, target_index) and _guardian_type_at(sim, target_index) == "root_walker":
			var gpos: Vector3 = _guardian_pos_at(sim, target_index)
			var plat: Dictionary = plats[target_index]
			var plat_pos: Vector3 = sim.platform_pos(target_index)
			var half_w: float = float(plat["w"]) / 2.0
			var at_edge: bool = absf(gpos.x - plat_pos.x) > half_w * 0.6
			if at_edge and gap <= 3.0 and dy <= 1.3:
				can_jump = true
				sim.jump_request = true
			else:
				sim.move = Vector2.ZERO
		# Bloom_drone auf Ziel: seitlich ausweichen
		elif _has_guardian(sim, target_index) and _guardian_type_at(sim, target_index) == "bloom_drone":
			if gap <= 3.0 and dy <= 1.3:
				sim.move = Vector2(0.3, 0.8).normalized()
				sim.jump_request = true
		# Wind_spirit: ignorieren
		elif can_jump:
			sim.jump_request = true
		else:
			sim.move = Vector2.ZERO