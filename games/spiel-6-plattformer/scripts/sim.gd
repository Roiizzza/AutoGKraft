extends RefCounted
## Spiellogik: 3D-Plattformer mit 3 Stages. Plattformen, Muenzen, Leben, Ziel, Gegner, Boss, Blitze, Pickups, Tutorial.
## Vertrag: Sim.new(cfg), step(delta), score (Muenzen), status ("playing" | "won" | "lost"), deterministisch.
## Eingaben: move (x rechts, y vor), yaw, sprint, jump_request (true = jetzt springen; die Sim setzt es zurueck).
## Plattform-Arten (balance.json "kind"): static, slide (pendelt in z), lift (hebt und senkt sich),
## falling (faellt nach fall_delay Sekunden, kommt nach fall_reset zurueck), rotating (dreht sich um Y).
## "y" = Hoehe der Oberflaeche.
## events: land, jump, coin, fall, respawn, goal, hit, enemy_defeated, pickup, boss_hit, phase_change, lightning_warn, lightning_strike, tutorial_done

var cfg: Dictionary
var stage: int = 1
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
var coins_taken: Array[bool] = []
var events: Array[Dictionary] = []

var _coyote := 0.0
var _offsets: Array[Vector3] = []
var _fall_timer: Array[float] = []
var _fall_state: Array[int] = []
var _enemies: Array[Dictionary] = []
var _enemy_positions: Array[Vector3] = []
var _enemy_path_indices: Array[int] = []
var _enemy_path_timers: Array[float] = []
var _boss: Dictionary = {}
var _boss_hp: float = 0.0
var _boss_phase: int = 0
var _boss_position: Vector3 = Vector3.ZERO
var _boss_angle: float = 0.0
var _boss_attack_timer: float = 0.0
var _pickups: Array[Dictionary] = []
var _pickup_taken: Array[bool] = []
var _pickup_respawn_timers: Array[float] = []
var _lightning_timer: float = 0.0
var _lightning_warn_pos: Vector2 = Vector2.ZERO
var _lightning_warning: bool = false
var _wind_gust_timer: float = 0.0
var _shield_active: bool = false
var _tutorial_step: int = 0
var _tutorial_jumps_done: int = 0
var _stage_cfg: Dictionary


func _init(config: Dictionary) -> void:
	cfg = config
	_load_stage(1)


func _load_stage(stage_num: int) -> void:
	stage = stage_num
	_stage_cfg = cfg["stages"][stage - 1]
	status = "playing"
	score = 0
	time = 0.0
	lives = int(cfg["lives"])
	player_pos = Vector2.ZERO
	player_y = 0.0
	vy = 0.0
	yaw = 0.0
	move = Vector2.ZERO
	sprint = false
	jump_request = false
	on_ground = false
	standing = -1
	last_standing = 0
	checkpoint = 0
	_coyote = 0.0
	_wind_gust_timer = 0.0
	_shield_active = false
	_tutorial_step = 0
	_tutorial_jumps_done = 0

	_offsets.clear()
	_fall_timer.clear()
	_fall_state.clear()
	for p in _stage_cfg["platforms"]:
		_offsets.append(Vector3.ZERO)
		_fall_timer.append(0.0)
		_fall_state.append(0)

	coins_taken.clear()
	for c in _stage_cfg["coins"]:
		coins_taken.append(false)

	_enemies.clear()
	_enemy_positions.clear()
	_enemy_path_indices.clear()
	_enemy_path_timers.clear()
	for e in _stage_cfg["enemies"]:
		_enemies.append(e)
		var path: Array = e["path"]
		_enemy_positions.append(Vector3(float(path[0]["x"]), float(_stage_cfg["platforms"][e["platform"]]["y"]), float(path[0]["z"])))
		_enemy_path_indices.append(0)
		_enemy_path_timers.append(0.0)

	_pickups.clear()
	_pickup_taken.clear()
	_pickup_respawn_timers.clear()
	for p in _stage_cfg["pickups"]:
		_pickups.append(p)
		_pickup_taken.append(false)
		_pickup_respawn_timers.append(0.0)

	_boss = {}
	_boss_hp = 0.0
	_boss_phase = 0
	_boss_position = Vector3.ZERO
	_boss_angle = 0.0
	_boss_attack_timer = 0.0
	if _stage_cfg.has("boss"):
		_boss = _stage_cfg["boss"]
		_boss_hp = float(_boss["hp"])
		_boss_phase = 1
		var goal: Dictionary = _stage_cfg["goal"]
		_boss_position = Vector3(float(goal["x"]), float(goal["y"]) + 3.0, float(goal["z"]))

	_lightning_timer = 0.0
	_lightning_warn_pos = Vector2.ZERO
	_lightning_warning = false

	_respawn()


func forward() -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))


func right() -> Vector2:
	return Vector2(cos(yaw), -sin(yaw))


func platform_pos(i: int) -> Vector3:
	var p: Dictionary = _stage_cfg["platforms"][i]
	return Vector3(float(p["x"]), float(p["y"]), float(p["z"])) + _offsets[i]


func platform_alive(i: int) -> bool:
	return _fall_state[i] != 3


func platform_state(i: int) -> int:
	return _fall_state[i]


func step(delta: float) -> void:
	if status != "playing":
		return
	time += delta
	var before: Array[Vector3] = _offsets.duplicate()
	_update_platforms(delta)
	_update_enemies(delta)
	_update_boss(delta)
	_update_lightning(delta)
	_update_pickups(delta)
	_update_tutorial()

	if standing >= 0 and on_ground:
		var carry := _offsets[standing] - before[standing]
		player_pos += Vector2(carry.x, carry.z)
		player_y += carry.y

	_move_player(delta)
	_collect()
	_check_enemies()
	_check_pickups()
	_check_boss()
	_check_lightning()

	var goal: Dictionary = _stage_cfg["goal"]
	if Vector3(player_pos.x - float(goal["x"]), player_y - float(goal["y"]), player_pos.y - float(goal["z"])).length() < 1.6:
		if score >= int(_stage_cfg["coins_needed"]):
			events.append({"t": "goal"})
			status = "won"
		else:
			events.append({"t": "goal_blocked", "needed": int(_stage_cfg["coins_needed"]), "have": score})

	if player_y < float(cfg["kill_y"]):
		lives -= 1
		events.append({"t": "fall"})
		if lives <= 0:
			status = "lost"
		else:
			_respawn()

	if time >= float(_stage_cfg["time_limit"]) and status == "playing":
		status = "lost"

	if _wind_gust_timer > 0.0:
		_wind_gust_timer -= delta

	if events.size() > 200:
		events = events.slice(events.size() - 100)


func _update_platforms(delta: float) -> void:
	var plats: Array = _stage_cfg["platforms"]
	for i in plats.size():
		var p: Dictionary = plats[i]
		match String(p["kind"]):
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
			"rotating":
				var angle := time * float(p["speed"])
				var radius := float(p["radius"])
				_offsets[i] = Vector3(sin(angle) * radius, 0, cos(angle) * radius)


func _update_enemies(delta: float) -> void:
	for ei in _enemies.size():
		var e: Dictionary = _enemies[ei]
		var path: Array = e["path"]
		var speed: float = float(e["speed"])
		var platform_idx: int = e["platform"]
		var plat_y: float = float(_stage_cfg["platforms"][platform_idx]["y"])
		var current_target: int = _enemy_path_indices[ei]
		var target_pos: Vector3 = Vector3(float(path[current_target]["x"]), plat_y, float(path[current_target]["z"]))
		var current_pos: Vector3 = _enemy_positions[ei]
		var to_target: Vector3 = target_pos - current_pos
		to_target.y = 0.0
		var dist: float = to_target.length()
		if dist < 0.5:
			_enemy_path_indices[ei] = (current_target + 1) % path.size()
		else:
			var dir: Vector3 = to_target.normalized()
			_enemy_positions[ei] += dir * speed * delta
			_enemy_positions[ei].y = plat_y


func _update_boss(delta: float) -> void:
	if _boss_hp <= 0.0 or _boss_phase == 0:
		return

	var player_pos_3d: Vector3 = Vector3(player_pos.x, player_y, player_pos.y)
	var to_player: Vector3 = player_pos_3d - _boss_position
	var dist: float = to_player.length()

	_boss_attack_timer -= delta

	match _boss_phase:
		1:
			if dist > 4.0:
				var dir: Vector3 = to_player.normalized()
				_boss_position += dir * 3.0 * delta
				_boss_position.y = 3.0 + _stage_cfg["goal"]["y"]
			else:
				_boss_attack_timer = 1.5
				_boss_phase = 2
				events.append({"t": "phase_change", "phase": 2})
		2:
			_boss_angle += delta * 1.5
			var orbit_radius: float = 5.0
			var target_x: float = _stage_cfg["goal"]["x"] + sin(_boss_angle) * orbit_radius
			var target_z: float = _stage_cfg["goal"]["z"] + cos(_boss_angle) * orbit_radius
			var target_pos: Vector3 = Vector3(target_x, 3.0 + _stage_cfg["goal"]["y"], target_z)
			var to_target: Vector3 = target_pos - _boss_position
			to_target.y = 0.0
			if to_target.length() > 0.5:
				_boss_position += to_target.normalized() * 4.0 * delta
			_boss_position.y = 3.0 + _stage_cfg["goal"]["y"]

			if _boss_attack_timer <= 0.0:
				events.append({"t": "boss_wind_gust", "pos": Vector2(_boss_position.x, _boss_position.z)})
				_boss_attack_timer = 3.0
				if _boss_hp < float(_boss["hp"]) * 0.5:
					_boss_phase = 3
					events.append({"t": "phase_change", "phase": 3})
		3:
			if _boss_attack_timer <= 0.0:
				var strike_pos: Vector2 = Vector2(player_pos.x + randf_range(-3.0, 3.0), player_pos.y + randf_range(-3.0, 3.0))
				events.append({"t": "lightning_warn", "pos": strike_pos})
				_boss_attack_timer = 1.5


func _update_lightning(delta: float) -> void:
	var interval: float = float(_stage_cfg["lightning_interval"])
	if interval <= 0.0:
		return

	_lightning_timer += delta
	if _lightning_warning:
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_lightning_warning = false
			events.append({"t": "lightning_strike", "pos": _lightning_warn_pos})
			_lightning_timer = interval
	else:
		if _lightning_timer >= interval - 0.5:
			var plats: Array = _stage_cfg["platforms"]
			var idx: int = randi() % plats.size()
			var p: Dictionary = plats[idx]
			_lightning_warn_pos = Vector2(float(p["x"]), float(p["z"]))
			_lightning_warning = true
			events.append({"t": "lightning_warn", "pos": _lightning_warn_pos})
			_lightning_timer = 0.5


func _update_pickups(delta: float) -> void:
	for pi in _pickups.size():
		if _pickup_taken[pi]:
			_pickup_respawn_timers[pi] += delta
			if _pickup_respawn_timers[pi] >= 20.0:
				_pickup_taken[pi] = false
				_pickup_respawn_timers[pi] = 0.0


func _update_tutorial() -> void:
	if _tutorial_step >= 3:
		return
	if _tutorial_jumps_done >= 3:
		_tutorial_step = 3
		events.append({"t": "tutorial_done"})
		return


func _move_player(delta: float) -> void:
	var input := move.limit_length(1.0)
	var speed := float(cfg["player_speed"]) * (float(cfg["sprint_factor"]) if sprint else 1.0)
	player_pos += (right() * input.x + forward() * input.y) * speed * delta

	_coyote = float(cfg["coyote_time"]) if on_ground else maxf(0.0, _coyote - delta)
	if jump_request:
		jump_request = false
		if _coyote > 0.0:
			var jump_mult: float = 1.5 if _wind_gust_timer > 0.0 else 1.0
			vy = float(cfg["jump_speed"]) * jump_mult
			on_ground = false
			_coyote = 0.0
			_wind_gust_timer = 0.0
			_tutorial_jumps_done += 1
			events.append({"t": "jump"})

	var old_y := player_y
	vy -= float(cfg["gravity"]) * delta
	player_y += vy * delta
	var was_grounded := on_ground
	on_ground = false
	standing = -1
	if vy <= 0.0:
		var best := -INF
		for i in _stage_cfg["platforms"].size():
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
			if _stage_cfg["platforms"][standing].get("checkpoint", false):
				checkpoint = standing


func _top_at(i: int, p: Vector2) -> float:
	if _fall_state[i] == 3:
		return -INF
	var plat: Dictionary = _stage_cfg["platforms"][i]
	var c := platform_pos(i)
	var r := float(cfg["player_radius"]) * 0.6
	if absf(p.x - c.x) <= float(plat["w"]) / 2.0 + r and absf(p.y - c.z) <= float(plat["d"]) / 2.0 + r:
		return c.y
	return -INF


func supported_at(p: Vector2) -> bool:
	for i in _stage_cfg["platforms"].size():
		var top := _top_at(i, p)
		if top > -INF and absf(top - player_y) < 0.6:
			return true
	return false


func _collect() -> void:
	for i in _stage_cfg["coins"].size():
		if coins_taken[i]:
			continue
		var c: Dictionary = _stage_cfg["coins"][i]
		var d := Vector3(player_pos.x - float(c["x"]), player_y + 0.5 - float(c["y"]), player_pos.y - float(c["z"]))
		if d.length() < 1.1:
			coins_taken[i] = true
			score += 1
			events.append({"t": "coin", "i": i})


func _check_enemies() -> void:
	for ei in _enemies.size():
		var epos: Vector3 = _enemy_positions[ei]
		var d := Vector3(player_pos.x - epos.x, player_y + 0.5 - epos.y, player_pos.y - epos.z)
		if d.length() < 1.0:
			if vy > 0.0 and player_y > epos.y + 0.5:
				_enemies.remove_at(ei)
				_enemy_positions.remove_at(ei)
				_enemy_path_indices.remove_at(ei)
				_enemy_path_timers.remove_at(ei)
				score += 1
				events.append({"t": "enemy_defeated", "pos": Vector2(epos.x, epos.z)})
				return
			else:
				if _shield_active:
					_shield_active = false
					events.append({"t": "shield_block"})
				else:
					lives -= 1
					events.append({"t": "hit"})
					if lives <= 0:
						status = "lost"
					else:
						_respawn()
				return


func _check_pickups() -> void:
	for pi in _pickups.size():
		if _pickup_taken[pi]:
			continue
		var p: Dictionary = _pickups[pi]
		var plat_idx: int = p["platform"]
		var plat_pos: Vector3 = platform_pos(plat_idx)
		var pickup_pos: Vector3 = plat_pos + Vector3(float(p["offset"]["x"]), float(p["offset"]["y"]), float(p["offset"]["z"]))
		var d := Vector3(player_pos.x - pickup_pos.x, player_y + 0.5 - pickup_pos.y, player_pos.y - pickup_pos.z)
		if d.length() < 1.0:
			_pickup_taken[pi] = true
			_pickup_respawn_timers[pi] = 0.0
			var ptype: String = String(p["type"])
			match ptype:
				"wind_gust":
					_wind_gust_timer = 5.0
				"shield":
					_shield_active = true
				"time_bonus":
					time -= 30.0
			events.append({"t": "pickup", "type": ptype, "pos": Vector2(pickup_pos.x, pickup_pos.z)})


func _check_boss() -> void:
	if _boss_hp <= 0.0 or _boss_phase == 0:
		return
	var player_pos_3d: Vector3 = Vector3(player_pos.x, player_y, player_pos.y)
	var d := player_pos_3d - _boss_position
	if d.length() < float(_boss["radius"]) + 0.5:
		if vy > 0.0 and player_y > _boss_position.y - 1.0:
			_boss_hp -= 10.0
			events.append({"t": "boss_hit", "hp": _boss_hp})
			vy = float(cfg["jump_speed"]) * 0.7
			if _boss_hp <= 0.0:
				_boss_phase = 0
				events.append({"t": "boss_defeated"})
		else:
			if _shield_active:
				_shield_active = false
				events.append({"t": "shield_block"})
			else:
				lives -= 1
				events.append({"t": "hit"})
				if lives <= 0:
					status = "lost"
				else:
					_respawn()


func _check_lightning() -> void:
	if not _lightning_warning:
		return
	var d := Vector2(player_pos.x - _lightning_warn_pos.x, player_pos.y - _lightning_warn_pos.y)
	if d.length() < 1.5:
		if _shield_active:
			_shield_active = false
			events.append({"t": "shield_block"})
		else:
			lives -= 1
			events.append({"t": "hit"})
			if lives <= 0:
				status = "lost"
			else:
				_respawn()


func _respawn() -> void:
	var p := platform_pos(checkpoint)
	_offsets[checkpoint] = Vector3.ZERO
	_fall_state[checkpoint] = 0
	player_pos = Vector2(p.x, p.z)
	player_y = p.y
	vy = 0.0
	on_ground = true
	standing = checkpoint
	last_standing = checkpoint
	events.append({"t": "respawn"})