extends RefCounted
## Spiellogic: Schwebende Gärten. 55 Plattformen (7 Arten), 83 Pollen, 13 Wächter, 15 Pickups.
## Vertrag: Sim.new(cfg), step(delta), score (Pollen), status ("playing" | "won" | "lost"), deterministisch.
## Eingaben: move (x rechts, y vor), yaw, sprint, jump_request.
## Plattform-Arten: static, slide, lift, falling, bloom, wind_ring, wither.
## Wächter: root_walker (Patrouille), bloom_drone (Schweben+Schiessen), wind_spirit (folgt Windringen).
## Pickups: pollen_bonus, double_jump, speed_boost, shield.
## Events: jump, land, pollen, bloom, wind_boost, guardian_defeat, hit, fall, respawn, goal, pickup.

var cfg: Dictionary
var status := "playing"
var score := 0
var time := 0.0
var lives: int
var player_pos := Vector2.ZERO
var player_y := 0.0
var vy := 0.0
var yaw := 0.0
var move := Vector2.ZERO
var sprint := false
var jump_request := false
var on_ground := false
var standing := -1
var last_standing := 0
var checkpoint := 0
var pollen_taken: Array[bool] = []
var events: Array[Dictionary] = []

# Platform state
var _offsets: Array[Vector3] = []
var _fall_timer: Array[float] = []
var _fall_state: Array[int] = [] # 0 fest, 1 wackelt, 2 faellt, 3 weg
var _wither_timer: Array[float] = []
var _wither_state: Array[int] = [] # 0 intakt, 1 verfaellt, 2 weg
var _bloom_cooldown: Array[float] = []
var _wind_ring_cooldown: Array[float] = []

# Guardian state
var _guardians: Array[Dictionary] = []
var _guardian_pos: Array[Vector3] = []
var _guardian_vel: Array[Vector3] = []
var _guardian_timer: Array[float] = []
var _guardian_patrol_dir: Array[int] = []
var _guardian_dead: Array[bool] = []

# Pickup state
var _pickups: Array[Dictionary] = []
var _pickup_taken: Array[bool] = []
var _pickup_respawn_timer: Array[float] = []

# Player powerups
var _double_jump_available := false
var _double_jump_used := false
var _speed_boost_timer := 0.0
var _shield_timer := 0.0
var _bloom_cooldown_timer := 0.0
var _wind_ring_cooldown_timer := 0.0

func _init(config: Dictionary) -> void:
	cfg = config
	lives = int(cfg["lives"])
	for p in cfg["platforms"]:
		_offsets.append(Vector3.ZERO)
		_fall_timer.append(0.0)
		_fall_state.append(0)
		_wither_timer.append(0.0)
		_wither_state.append(0)
		_bloom_cooldown.append(0.0)
		_wind_ring_cooldown.append(0.0)
	for pol in cfg["pollen"]:
		pollen_taken.append(false)
	for g in cfg["guardians"]:
		_guardians.append(g)
		_guardian_pos.append(Vector3.ZERO)
		_guardian_vel.append(Vector3.ZERO)
		_guardian_timer.append(0.0)
		_guardian_patrol_dir.append(1)
		_guardian_dead.append(false)
	for pk in cfg["pickups"]:
		_pickups.append(pk)
		_pickup_taken.append(false)
		_pickup_respawn_timer.append(0.0)
	_respawn()

func forward() -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))

func right() -> Vector2:
	return Vector2(cos(yaw), -sin(yaw))

func platform_pos(i: int) -> Vector3:
	var p: Dictionary = cfg["platforms"][i]
	return Vector3(float(p["x"]), float(p["y"]), float(p["z"])) + _offsets[i]

func platform_alive(i: int) -> bool:
	if i < 0 or i >= _fall_state.size():
		return false
	if _fall_state[i] == 3:
		return false
	if _wither_state[i] == 2:
		return false
	return true

func platform_state(i: int) -> int:
	if _fall_state[i] == 1:
		return 1 # wackelt
	if _fall_state[i] >= 2:
		return 2 # faellt/weg
	if _wither_state[i] == 1:
		return 3 # verfaellt
	return 0

func step(delta: float) -> void:
	if status != "playing":
		return
	time += delta
	var before: Array[Vector3] = _offsets.duplicate()
	_update_platforms(delta)
	_update_guardians(delta)
	_update_pickups(delta)
	_update_powerups(delta)
	# Mitfahren auf bewegten Plattformen.
	if standing >= 0 and on_ground:
		var carry := _offsets[standing] - before[standing]
		player_pos += Vector2(carry.x, carry.z)
		player_y += carry.y
	_move_player(delta)
	_collect_pollen()
	_check_guardian_collision()
	_check_goal()
	_check_fall()
	_check_timeout()
	if events.size() > 200:
		events = events.slice(events.size() - 100)

func _update_platforms(delta: float) -> void:
	var plats: Array = cfg["platforms"]
	for i in plats.size():
		var p: Dictionary = plats[i]
		var kind: String = String(p["kind"])
		match kind:
			"slide":
				_offsets[i] = Vector3(0, 0, sin(time * float(p["speed"])) * float(p["range"]))
			"lift":
				_offsets[i] = Vector3(0, (sin(time * float(p["speed"])) + 1.0) * float(p["range"]), 0)
			"falling":
				if _fall_state[i] == 0 and standing == i and on_ground:
					_fall_state[i] = 1
					_fall_timer[i] = 0.0
				if _fall_state[i] != 0:
					_fall_timer[i] += delta
				if _fall_state[i] == 1 and _fall_timer[i] > float(cfg["fall_delay"]):
					_fall_state[i] = 2
				if _fall_state[i] == 2:
					_offsets[i].y -= 14.0 * delta
					if _offsets[i].y < -6.0:
						_fall_state[i] = 3
				if _fall_state[i] == 3 and _fall_timer[i] > float(cfg["fall_reset"]):
					_fall_state[i] = 0
					_offsets[i] = Vector3.ZERO
			"bloom":
				if _bloom_cooldown[i] > 0.0:
					_bloom_cooldown[i] -= delta
			"wind_ring":
				if _wind_ring_cooldown[i] > 0.0:
					_wind_ring_cooldown[i] -= delta
			"wither":
				if _wither_state[i] == 0 and standing == i and on_ground:
					_wither_state[i] = 1
					_wither_timer[i] = 0.0
				if _wither_state[i] == 1:
					_wither_timer[i] += delta
					var decay_time: float = float(p.get("decay_time", cfg["wither_decay"]))
					if _wither_timer[i] > decay_time:
						_wither_state[i] = 2

func _update_guardians(delta: float) -> void:
	for gi in _guardians.size():
		if _guardian_dead[gi]:
			continue
		var g: Dictionary = _guardians[gi]
		var gtype: String = String(g["type"])
		var plat_idx: int = int(g["platform"])
		if not platform_alive(plat_idx):
			continue
		var plat_pos: Vector3 = platform_pos(plat_idx)
		var plat: Dictionary = cfg["platforms"][plat_idx]
		var half_w: float = float(plat["w"]) / 2.0
		var half_d: float = float(plat["d"]) / 2.0
		match gtype:
			"root_walker":
				# Patroliere auf der Plattform in x-Richtung
				var speed: float = float(g["speed"])
				var range: float = float(g["patrol_range"])
				_guardian_timer[gi] += delta
				var target_x: float = plat_pos.x + _guardian_patrol_dir[gi] * range
				var cur_x: float = _guardian_pos[gi].x
				if absf(cur_x - target_x) < 0.1:
					_guardian_patrol_dir[gi] *= -1
					target_x = plat_pos.x + _guardian_patrol_dir[gi] * range
				var dir_x: float = 1.0 if target_x > cur_x else -1.0
				var new_x: float = cur_x + dir_x * speed * delta
				new_x = clampf(new_x, plat_pos.x - half_w + 0.3, plat_pos.x + half_w - 0.3)
				_guardian_pos[gi] = Vector3(new_x, plat_pos.y + 0.5, plat_pos.z)
			"bloom_drone":
				# Schwebe ueber der Plattform, schiess auf Spieler
				var hover_h: float = float(g["hover_height"])
				var shoot_int: float = float(g["shoot_interval"])
				var speed: float = float(g["speed"])
				_guardian_timer[gi] += delta
				# Schwebe-Bewegung (Kreis)
				var angle: float = _guardian_timer[gi] * 1.5
				var target_pos: Vector3 = plat_pos + Vector3(sin(angle) * 1.5, hover_h, cos(angle) * 1.5)
				_guardian_pos[gi] = _guardian_pos[gi].lerp(target_pos, minf(1.0, speed * delta * 0.5))
				# Schiessen
				if _guardian_timer[gi] > shoot_int:
					_guardian_timer[gi] = 0.0
					var to_player: Vector3 = Vector3(player_pos.x, player_y, player_pos.y) - _guardian_pos[gi]
					var dist: float = to_player.length()
					if dist < 12.0:
						# Projektile-Logik: sofortiger Treffer-Check (Raycast in der Sim)
						if dist < 2.0: # Nahbereich -> Treffer
							_take_hit(gi)
			"wind_spirit":
				# Folge Windringen, ignoriere Spieler
				var follow_r: float = float(g["follow_radius"])
				var speed: float = float(g["speed"])
				# Finde naechsten Windring
				var best_ring: int = -1
				var best_dist: float = INF
				for i in cfg["platforms"].size():
					if String(cfg["platforms"][i]["kind"]) == "wind_ring" and platform_alive(i):
						var rpos: Vector3 = platform_pos(i)
						var d: float = _guardian_pos[gi].distance_to(rpos)
						if d < best_dist:
							best_dist = d
							best_ring = i
				if best_ring >= 0:
					var rpos: Vector3 = platform_pos(best_ring)
					var to_ring: Vector3 = rpos - _guardian_pos[gi]
					if to_ring.length() > 0.5:
						_guardian_pos[gi] += to_ring.normalized() * speed * delta
				else:
					# Patrouliere auf Heimat-Plattform
					_guardian_timer[gi] += delta
					var angle: float = _guardian_timer[gi] * 0.8
					var target_pos: Vector3 = plat_pos + Vector3(sin(angle) * half_w * 0.7, 1.0, cos(angle) * half_d * 0.7)
					_guardian_pos[gi] = _guardian_pos[gi].lerp(target_pos, minf(1.0, speed * delta * 0.3))

func _update_pickups(delta: float) -> void:
	for pi in _pickups.size():
		if _pickup_taken[pi]:
			_pickup_respawn_timer[pi] += delta
			var respawn_time: float = float(_pickups[pi]["respawn"])
			if _pickup_respawn_timer[pi] >= respawn_time:
				_pickup_taken[pi] = false
				_pickup_respawn_timer[pi] = 0.0

func _update_powerups(delta: float) -> void:
	if _speed_boost_timer > 0.0:
		_speed_boost_timer -= delta
	if _shield_timer > 0.0:
		_shield_timer -= delta
	if _bloom_cooldown_timer > 0.0:
		_bloom_cooldown_timer -= delta
	if _wind_ring_cooldown_timer > 0.0:
		_wind_ring_cooldown_timer -= delta

func _move_player(delta: float) -> void:
	var input := move.limit_length(1.0)
	var base_speed := float(cfg["player_speed"])
	if _speed_boost_timer > 0.0:
		base_speed *= 1.5
	var speed := base_speed * (float(cfg["sprint_factor"]) if sprint else 1.0)
	player_pos += (right() * input.x + forward() * input.y) * speed * delta
	# Springen (mit kurzer Nachfrist nach dem Verlassen der Kante).
	_coyote = float(cfg["coyote_time"]) if on_ground else maxf(0.0, _coyote - delta)
	if jump_request:
		jump_request = false
		if _coyote > 0.0:
			vy = float(cfg["jump_speed"])
			on_ground = false
			_coyote = 0.0
			_double_jump_used = false
			events.append({"t": "jump"})
		elif _double_jump_available and not _double_jump_used:
			vy = float(cfg["jump_speed"]) * 0.9
			_double_jump_used = true
			events.append({"t": "jump"})
	var old_y := player_y
	vy -= float(cfg["gravity"]) * delta
	player_y += vy * delta
	var was_grounded := on_ground
	on_ground = false
	standing = -1
	if vy <= 0.0:
		var best := -INF
		for i in cfg["platforms"].size():
			if not platform_alive(i):
				continue
			var top := _top_at(i, player_pos)
			if top > -INF and old_y >= top - 0.25 and player_y <= top and top > best:
				best = top
				standing = i
		if standing >= 0:
			player_y = best
			vy = 0.0
			on_ground = true
			last_standing = standing
			if not was_grounded:
				events.append({"t": "land"})
				# Check for bloom platform
				var plat: Dictionary = cfg["platforms"][standing]
				if String(plat["kind"]) == "bloom" and _bloom_cooldown[standing] <= 0.0 and _bloom_cooldown_timer <= 0.0:
					vy = float(plat["launch_speed"])
					on_ground = false
					_bloom_cooldown[standing] = float(cfg["bloom_cooldown"])
					_bloom_cooldown_timer = float(cfg["bloom_cooldown"])
					events.append({"t": "bloom"})
			if cfg["platforms"][standing].get("checkpoint", false):
				checkpoint = standing
				events.append({"t": "checkpoint"})

func _top_at(i: int, p: Vector2) -> float:
	if not platform_alive(i):
		return -INF
	var plat: Dictionary = cfg["platforms"][i]
	var c := platform_pos(i)
	var r := float(cfg["player_radius"]) * 0.6
	if absf(p.x - c.x) <= float(plat["w"]) / 2.0 + r and absf(p.y - c.z) <= float(plat["d"]) / 2.0 + r:
		return c.y
	return -INF

func supported_at(p: Vector2) -> bool:
	for i in cfg["platforms"].size():
		if not platform_alive(i):
			continue
		var top := _top_at(i, p)
		if top > -INF and absf(top - player_y) < 0.6:
			return true
		# Windring als Sprungbrett betrachten
		var plat: Dictionary = cfg["platforms"][i]
		if String(plat["kind"]) == "wind_ring" and platform_alive(i):
			var c := platform_pos(i)
			var rad: float = float(plat.get("radius", 1.5))
			if Vector2(p.x - c.x, p.y - c.z).length() <= rad + 0.5:
				return true
	return false

func _collect_pollen() -> void:
	for i in cfg["pollen"].size():
		if pollen_taken[i]:
			continue
		var c: Dictionary = cfg["pollen"][i]
		var d := Vector3(player_pos.x - float(c["x"]), player_y + 0.5 - float(c["y"]), player_pos.y - float(c["z"]))
		if d.length() < 1.1:
			pollen_taken[i] = true
			score += 1
			events.append({"t": "pollen", "i": i})

func _check_guardian_collision() -> void:
	for gi in _guardians.size():
		if _guardian_dead[gi]:
			continue
		var gpos: Vector3 = _guardian_pos[gi]
		var d := Vector3(player_pos.x - gpos.x, player_y + 0.5 - gpos.y, player_pos.y - gpos.z)
		if d.length() < 1.0:
			var g: Dictionary = _guardians[gi]
			var gtype: String = String(g["type"])
			if gtype == "root_walker" and vy < 0.0 and player_y > gpos.y + 0.3:
				# Von oben besiegen
				_guardian_dead[gi] = true
				score += int(cfg["root_walker_defeat_bonus"])
				vy = float(cfg["jump_speed"]) * 0.7
				on_ground = false
				events.append({"t": "guardian_defeat", "type": "root_walker", "bonus": int(cfg["root_walker_defeat_bonus"])})
			elif gtype == "bloom_drone" and vy < 0.0 and player_y > gpos.y + 0.3:
				_guardian_dead[gi] = true
				score += int(cfg["bloom_drone_defeat_bonus"])
				vy = float(cfg["jump_speed"]) * 0.7
				on_ground = false
				events.append({"t": "guardian_defeat", "type": "bloom_drone", "bonus": int(cfg["bloom_drone_defeat_bonus"])})
			elif gtype == "wind_spirit":
				# Windgeist gibt Bonus wenn man ihn "beruehrt" (nahe kommt)
				score += int(cfg["wind_spirit_defeat_bonus"])
				events.append({"t": "wind_spirit_touch"})
			else:
				# Seitlicher Kontakt -> Schaden
				_take_hit(gi)

func _take_hit(from_guardian: int) -> void:
	if _shield_timer > 0.0:
		events.append({"t": "shield_block"})
		return
	lives -= 1
	events.append({"t": "hit", "lives": lives})
	if lives <= 0:
		status = "lost"
	else:
		_respawn()

func _check_goal() -> void:
	var goal: Dictionary = cfg["goal"]
	if Vector3(player_pos.x - float(goal["x"]), player_y - float(goal["y"]), player_pos.y - float(goal["z"])).length() < 2.0:
		if score >= int(cfg["coins_needed"]):
			events.append({"t": "goal"})
			status = "won"

func _check_fall() -> void:
	if player_y < float(cfg["kill_y"]):
		lives -= 1
		events.append({"t": "fall"})
		if lives <= 0:
			status = "lost"
		else:
			_respawn()

func _check_timeout() -> void:
	if time >= float(cfg["time_limit"]) and status == "playing":
		status = "lost"

func _respawn() -> void:
	var p := platform_pos(checkpoint)
	_offsets[checkpoint] = Vector3.ZERO
	_fall_state[checkpoint] = 0
	_wither_state[checkpoint] = 0
	player_pos = Vector2(p.x, p.z)
	player_y = p.y
	vy = 0.0
	on_ground = true
	standing = checkpoint
	last_standing = checkpoint
	_double_jump_used = false
	events.append({"t": "respawn"})

# Pickup collection (called from main.gd when player touches pickup)
func collect_pickup(index: int) -> void:
	if index < 0 or index >= _pickups.size() or _pickup_taken[index]:
		return
	var pk: Dictionary = _pickups[index]
	var ptype: String = String(pk["type"])
	_pickup_taken[index] = true
	_pickup_respawn_timer[index] = 0.0
	match ptype:
		"pollen_bonus":
			score += 5
			events.append({"t": "pickup", "type": "pollen_bonus", "amount": 5})
		"double_jump":
			_double_jump_available = true
			events.append({"t": "pickup", "type": "double_jump"})
		"speed_boost":
			_speed_boost_timer = 10.0
			events.append({"t": "pickup", "type": "speed_boost"})
		"shield":
			_shield_timer = 10.0
			events.append({"t": "pickup", "type": "shield"})
	# Windring Boost Check (separat, da Plattform-basiert)
	# Wird in _move_player bei Landung auf wind_ring geprueft

# Called from main.gd when player enters wind_ring
func trigger_wind_ring(platform_index: int) -> void:
	if _wind_ring_cooldown[platform_index] <= 0.0 and _wind_ring_cooldown_timer <= 0.0:
		var plat: Dictionary = cfg["platforms"][platform_index]
		vy = float(plat["boost_speed"])
		on_ground = false
		_wind_ring_cooldown[platform_index] = float(cfg["wind_ring_cooldown"])
		_wind_ring_cooldown_timer = float(cfg["wind_ring_cooldown"])
		events.append({"t": "wind_boost"})

var _coyote := 0.0