class_name Sim

var cfg: Dictionary
var stage: int = 1
var stage_cfg: Dictionary

var player_pos: Vector2 = Vector2.ZERO
var player_y: float = 0.5
var vy: float = 0.0
var on_ground: bool = false
var was_on_ground: bool = false
var standing: int = -1
var last_standing: int = -1
var checkpoint: int = 0
var lives: int = 3
var coins_taken: Array[bool] = []
var pickups_taken: Array[bool] = []
var enemies: Array[Dictionary] = []
var boss: Dictionary
var boss_phase: int = 0
var boss_phase_t: float = 0.0
var wind_gust_timer: float = 0.0
var shield_active: bool = false
var shield_timer: float = 0.0
var lightning_warn_pos: Vector2 = Vector2.ZERO
var lightning_warn_timer: float = 0.0
var lightning_strike_timer: float = 0.0
var boss_lightning_warn_pos: Vector2 = Vector2.ZERO
var boss_lightning_warn_timer: float = 0.0
var tutorial_step: int = 0
var tutorial_jumps_done: int = 0
var time_left: float = 0.0
var platform_offsets: Array[float] = []
var platform_states: Array[int] = []

var move_input: Vector2 = Vector2.ZERO
var yaw: float = 0.0
var sprint: bool = false
var jump_request: bool = false
var coyote_timer: float = 0.0
var jump_cooldown: float = 0.0
var apex_timer: float = -1.0
var was_in_air: bool = false

var events: Array[Dictionary] = []
var status: String = "playing"
var score: int = 0
var seed: int = 1337
var rng: RandomNumberGenerator

func _init(config: Dictionary) -> void:
	cfg = config.duplicate(true)
	rng = RandomNumberGenerator.new()
	rng.seed = seed
	_load_stage(1)

func _load_stage(stage_idx: int) -> void:
	stage = stage_idx
	stage_cfg = cfg.stages[stage - 1]
	player_pos = Vector2(stage_cfg.platforms[0].x, stage_cfg.platforms[0].z)
	player_y = stage_cfg.platforms[0].y + 0.5
	vy = 0.0
	on_ground = true
	was_on_ground = true
	standing = 0
	last_standing = 0
	checkpoint = 0
	lives = cfg.lives
	coyote_timer = cfg.coyote_time
	coins_taken = []
	pickups_taken = []
	enemies = []
	boss = {}
	boss_phase = 0
	boss_phase_t = 0.0
	wind_gust_timer = 0.0
	shield_active = false
	shield_timer = 0.0
	lightning_warn_pos = Vector2.ZERO
	lightning_warn_timer = 0.0
	lightning_strike_timer = 0.0
	boss_lightning_warn_pos = Vector2.ZERO
	boss_lightning_warn_timer = 0.0
	tutorial_step = 0
	tutorial_jumps_done = 0
	time_left = stage_cfg.time_limit
	platform_offsets = []
	platform_states = []
	for i in range(stage_cfg.platforms.size()):
		var pf = stage_cfg.platforms[i]
		platform_offsets.append(0.0)
		if pf.kind == "falling":
			platform_states.append(0)
		else:
			platform_states.append(1)
	for i in range(stage_cfg.coins.size()):
		coins_taken.append(false)
	for i in range(stage_cfg.pickups.size()):
		pickups_taken.append(false)
	for e in stage_cfg.enemies:
		enemies.append({
			"platform_index": e.index,
			"type": e.type,
			"patrol_range": e.patrol_range,
			"speed": e.speed,
			"pos": Vector2.ZERO,
			"dir": 1.0,
			"defeated": false,
			"respawn_timer": 0.0
		})
	if stage_cfg.boss:
		boss = {
			"hp": stage_cfg.boss.hp,
			"max_hp": stage_cfg.boss.hp,
			"radius": stage_cfg.boss.radius,
			"height": stage_cfg.boss.height,
			"phases": stage_cfg.boss.phases,
			"phase": 1,
			"phase_t": 0.0,
			"pos": Vector2.ZERO,
			"target_pos": Vector2.ZERO,
			"state": "intro",
			"attack_timer": 0.0,
			"defeated": false
		}
		boss_phase = 1
	status = "playing"
	score = 0
	events.clear()

func step(delta: float) -> void:
	if status != "playing":
		return
	time_left -= delta
	if time_left <= 0.0:
		_die()
		return
	_update_platforms(delta)
	_move_player(delta)
	_move_enemies(delta)
	_check_enemies()
	_check_pickups()
	_check_coins()
	_check_goal()
	_update_lightning(delta)
	_update_boss(delta)
	_update_tutorial()
	_update_checkpoint()
	events.clear()

func platform_pos(index: int) -> Vector2:
	if index < 0 or index >= stage_cfg.platforms.size():
		return Vector2.ZERO
	var pf = stage_cfg.platforms[index]
	var offset = platform_offsets[index]
	if pf.kind == "slide":
		return Vector2(pf.x + offset, pf.z)
	elif pf.kind == "lift":
		return Vector2(pf.x, pf.z)
	elif pf.kind == "rotating":
		var angle = offset
		var cx = pf.x
		var cz = pf.z
		var r = pf.get("range", 2.0)
		return Vector2(cx + sin(angle) * r, cz + cos(angle) * r)
	else:
		return Vector2(pf.x, pf.z)

func platform_y(index: int) -> float:
	if index < 0 or index >= stage_cfg.platforms.size():
		return -100.0
	var pf = stage_cfg.platforms[index]
	if pf.kind == "lift":
		return pf.y + platform_offsets[index]
	elif pf.kind == "falling":
		if platform_states[index] == 2:
			return -100.0
		return pf.y
	else:
		return pf.y

func supported_at(pos: Vector2) -> bool:
	for i in range(stage_cfg.platforms.size()):
		var pf = stage_cfg.platforms[i]
		if platform_states[i] == 2:
			continue
		var pp = platform_pos(i)
		var py = platform_y(i)
		var hw = pf.w * 0.5
		var hd = pf.d * 0.5
		if abs(pos.x - pp.x) <= hw + cfg.player_radius and abs(pos.y - pp.y) <= hd + cfg.player_radius:
			return true
	return false

func _update_platforms(delta: float) -> void:
	for i in range(stage_cfg.platforms.size()):
		var pf = stage_cfg.platforms[i]
		match pf.kind:
			"slide":
				var range = pf.get("range", 2.0)
				var speed = pf.get("speed", 1.0)
				platform_offsets[i] += speed * delta
				if platform_offsets[i] > range:
					platform_offsets[i] = range
					speed = -abs(speed)
					pf.speed = speed
				elif platform_offsets[i] < -range:
					platform_offsets[i] = -range
					speed = abs(speed)
					pf.speed = speed
			"lift":
				var range = pf.get("range", 2.0)
				var speed = pf.get("speed", 1.0)
				platform_offsets[i] += speed * delta
				if platform_offsets[i] > range:
					platform_offsets[i] = range
					pf.speed = -abs(speed)
				elif platform_offsets[i] < 0.0:
					platform_offsets[i] = 0.0
					pf.speed = abs(speed)
			"rotating":
				var speed = pf.get("speed", 0.5)
				platform_offsets[i] += speed * delta
			"falling":
				if platform_states[i] == 0:
					var pp = platform_pos(i)
					if player_pos.distance_to(pp) < pf.w * 0.5 + cfg.player_radius and on_ground and standing == i:
						platform_states[i] = 1
						platform_offsets[i] = 0.0
				elif platform_states[i] == 1:
					platform_offsets[i] += delta
					if platform_offsets[i] >= cfg.fall_delay:
						platform_states[i] = 2
						events.append({"t": "fall", "index": i})
				elif platform_states[i] == 2:
					platform_offsets[i] += delta
					if platform_offsets[i] >= cfg.fall_reset:
						platform_states[i] = 0
						platform_offsets[i] = 0.0

func _move_player(delta: float) -> void:
	was_on_ground = on_ground
	var speed = cfg.player_speed
	if sprint:
		speed *= cfg.sprint_factor
	var forward = Vector2(-sin(yaw), -cos(yaw))
	var right = Vector2(cos(yaw), -sin(yaw))
	var move_dir = forward * move_input.y + right * move_input.x
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()
	player_pos += move_dir * speed * delta
	vy -= cfg.gravity * delta
	player_y += vy * delta
	
	# Track jump apex (vy crosses from positive to zero/negative)
	if not on_ground and vy > 0.0:
		was_in_air = true
	if was_in_air and vy <= 0.0 and apex_timer < 0.0:
		apex_timer = 0.0
	
	on_ground = false
	standing = -1
	for i in range(stage_cfg.platforms.size()):
		if platform_states[i] == 2:
			continue
		var pf = stage_cfg.platforms[i]
		var pp = platform_pos(i)
		var py = platform_y(i)
		var hw = pf.w * 0.5
		var hd = pf.d * 0.5
		var px = player_pos.x
		var pz = player_pos.y
		if abs(px - pp.x) <= hw + cfg.player_radius and abs(pz - pp.y) <= hd + cfg.player_radius:
			var platform_top = py + 0.5
			var at_platform_level = abs(player_y - platform_top) < 0.2 and vy <= 0.0
			var crossing_down = player_y <= platform_top and player_y + vy * delta >= platform_top and vy < 0.0
			if at_platform_level or crossing_down:
				player_y = platform_top
				vy = 0.0
				on_ground = true
				standing = i
				if not was_on_ground:
					events.append({"t": "land"})
					# Check for perfect landing (within 0.1s of apex)
					if apex_timer >= 0.0 and apex_timer <= 0.1:
						events.append({"t": "perfect_land"})
				break
	# Fallback: if was on ground and still over same platform, keep grounded
	if not on_ground and was_on_ground and last_standing >= 0:
		var pf = stage_cfg.platforms[last_standing]
		var pp = platform_pos(last_standing)
		var hw = pf.w * 0.5
		var hd = pf.d * 0.5
		if abs(player_pos.x - pp.x) <= hw + cfg.player_radius and abs(player_pos.y - pp.y) <= hd + cfg.player_radius:
			var py = platform_y(last_standing)
			player_y = py + 0.5
			vy = 0.0
			on_ground = true
			standing = last_standing
	if on_ground:
		coyote_timer = cfg.coyote_time
		last_standing = standing
		apex_timer = -1.0
		was_in_air = false
	else:
		coyote_timer -= delta
		if apex_timer >= 0.0:
			apex_timer += delta
	if jump_request and jump_cooldown <= 0.0:
		if on_ground or coyote_timer > 0.0:
			var jv = cfg.jump_speed
			if wind_gust_timer > 0.0:
				jv *= 1.5
				wind_gust_timer = 0.0
			vy = jv
			on_ground = false
			events.append({"t": "jump"})
			jump_cooldown = 0.1
			if tutorial_step < 3:
				tutorial_jumps_done += 1
				events.append({"t": "tutorial_done", "step": tutorial_jumps_done})
	jump_request = false
	if jump_cooldown > 0.0:
		jump_cooldown -= delta
	if wind_gust_timer > 0.0:
		wind_gust_timer -= delta
	if shield_timer > 0.0:
		shield_timer -= delta
		if shield_timer <= 0.0:
			shield_active = false
	if player_y < cfg.kill_y:
		_die()

func _die() -> void:
	lives -= 1
	if lives <= 0:
		status = "lost"
		events.append({"t": "game_over"})
	else:
		_respawn()

func _respawn() -> void:
	var cp_idx = checkpoint
	if cp_idx < 0 or cp_idx >= stage_cfg.platforms.size():
		cp_idx = 0
	var pf = stage_cfg.platforms[cp_idx]
	player_pos = Vector2(pf.x, pf.z)
	player_y = pf.y + 0.5
	vy = 0.0
	on_ground = true
	standing = cp_idx
	last_standing = cp_idx
	events.append({"t": "respawn"})

func _move_enemies(delta: float) -> void:
	for e in enemies:
		if e.defeated:
			e.respawn_timer -= delta
			if e.respawn_timer <= 0.0:
				e.defeated = false
				var pf = stage_cfg.platforms[e.platform_index]
				e.pos = Vector2(pf.x, pf.z)
				e.dir = 1.0
			continue
		var pf = stage_cfg.platforms[e.platform_index]
		var pp = platform_pos(e.platform_index)
		e.pos.x += e.dir * e.speed * delta
		if abs(e.pos.x - pp.x) > e.patrol_range:
			e.dir *= -1.0
			e.pos.x = pp.x + e.dir * e.patrol_range

func _check_enemies() -> void:
	for e in enemies:
		if e.defeated:
			continue
		var dist = player_pos.distance_to(e.pos)
		var combined_radius = cfg.player_radius + 0.6
		if dist <= combined_radius:
			var enemy_platform_y = platform_y(e.platform_index)
			var enemy_height = enemy_platform_y + 1.0
			if vy < 0.0 and player_y > enemy_height:
				e.defeated = true
				e.respawn_timer = 20.0
				score += 1
				events.append({"t": "enemy_defeated", "pos": e.pos, "index": enemies.find(e)})
			else:
				if shield_active:
					shield_active = false
					events.append({"t": "shield_block"})
				else:
					events.append({"t": "hit"})
					_die()
				break

func _check_pickups() -> void:
	for i in range(stage_cfg.pickups.size()):
		if pickups_taken[i]:
			continue
		var pu = stage_cfg.pickups[i]
		var pf = stage_cfg.platforms[pu.index]
		var pp = platform_pos(pu.index)
		var py = platform_y(pu.index)
		var dist = player_pos.distance_to(pp)
		if dist < 1.5 and abs(player_y - py) < 2.0:
			pickups_taken[i] = true
			match pu.type:
				"wind_gust":
					wind_gust_timer = 5.0
					events.append({"t": "pickup", "type": "wind_gust"})
				"shield":
					shield_active = true
					shield_timer = 10.0
					events.append({"t": "pickup", "type": "shield"})
				"time_bonus":
					time_left += 30.0
					events.append({"t": "pickup", "type": "time_bonus"})

func _check_coins() -> void:
	for i in range(stage_cfg.coins.size()):
		if coins_taken[i]:
			continue
		var coin = stage_cfg.coins[i]
		var dist = player_pos.distance_to(Vector2(coin.x, coin.z))
		if dist < 1.0 and abs(player_y - coin.y) < 1.5:
			coins_taken[i] = true
			score += 1
			events.append({"t": "coin", "index": i})

func _check_goal() -> void:
	for i in range(stage_cfg.platforms.size()):
		var pf = stage_cfg.platforms[i]
		if pf.get("goal", false):
			var pp = platform_pos(i)
			var py = platform_y(i)
			var dist = player_pos.distance_to(pp)
			if dist < 2.0 and abs(player_y - py) < 2.0:
				var coins_collected = 0
				for taken in coins_taken:
					if taken:
						coins_collected += 1
				if coins_collected >= stage_cfg.coins_needed:
					if stage < 3:
						status = "won"
						events.append({"t": "stage_complete", "stage": stage})
					else:
						status = "won"
						events.append({"t": "game_complete"})
				else:
					events.append({"t": "not_enough_coins", "needed": stage_cfg.coins_needed, "have": coins_collected})
			break

func _update_lightning(delta: float) -> void:
	if stage != 3:
		return
	var interval = stage_cfg.lightning_interval
	if interval <= 0.0:
		return
	lightning_strike_timer -= delta
	lightning_warn_timer -= delta
	if lightning_warn_timer > 0.0:
		return
	if lightning_strike_timer <= 0.0:
		var platforms_with_players = []
		for i in range(stage_cfg.platforms.size()):
			if platform_states[i] != 2:
				platforms_with_players.append(i)
		if platforms_with_players.is_empty():
			return
		var idx = platforms_with_players[rng.randi_range(0, platforms_with_players.size() - 1)]
		var pf = stage_cfg.platforms[idx]
		var pp = platform_pos(idx)
		lightning_warn_pos = pp
		lightning_warn_timer = 0.5
		lightning_strike_timer = interval
		events.append({"t": "lightning_warn", "pos": pp})
	else:
		var strike_pos = lightning_warn_pos
		var dist = player_pos.distance_to(strike_pos)
		if dist < 2.5:
			if shield_active:
				shield_active = false
				shield_timer = 0.0
				events.append({"t": "shield_block"})
			else:
				events.append({"t": "hit"})
				_die()
		events.append({"t": "lightning_strike", "pos": strike_pos})
		lightning_strike_timer = interval

func _update_boss(delta: float) -> void:
	if not boss or boss.defeated or stage != 3:
		return
	var bp = stage_cfg.boss
	var spawn_pf = stage_cfg.platforms[bp.spawn_platform]
	var spawn_pos = platform_pos(bp.spawn_platform)
	var boss_base_y = platform_y(bp.spawn_platform)
	boss.pos = spawn_pos
	boss.phase_t += delta
	match boss.phase:
		1:
			if boss.state == "intro":
				boss.state = "charge"
				boss.attack_timer = 2.0
			elif boss.state == "charge":
				boss.attack_timer -= delta
				var to_player = (player_pos - boss.pos).normalized()
				boss.pos += to_player * 8.0 * delta
				if boss.attack_timer <= 0.0:
					boss.state = "recover"
					boss.attack_timer = 1.5
					events.append({"t": "boss_charge_impact"})
			elif boss.state == "recover":
				boss.attack_timer -= delta
				if boss.attack_timer <= 0.0:
					boss.state = "charge"
					boss.attack_timer = 2.0
			if boss.hp <= bp.max_hp * 2.0 / 3.0:
				boss.phase = 2
				boss.phase_t = 0.0
				boss.state = "circle"
				events.append({"t": "phase_change", "phase": 2})
		2:
			if boss.state == "circle":
				var angle = boss.phase_t * 1.0
				var r = 6.0
				boss.pos = spawn_pos + Vector2(sin(angle) * r, cos(angle) * r)
				boss.attack_timer -= delta
				if boss.attack_timer <= 0.0:
					boss.state = "gust"
					boss.attack_timer = 1.0
					events.append({"t": "boss_gust"})
			elif boss.state == "gust":
				boss.attack_timer -= delta
				if boss.attack_timer <= 0.0:
					boss.state = "circle"
					boss.attack_timer = 3.0
			if boss.hp <= bp.max_hp * 1.0 / 3.0:
				boss.phase = 3
				boss.phase_t = 0.0
				boss.state = "barrage"
				boss.attack_timer = 0.5
				events.append({"t": "phase_change", "phase": 3})
		3:
			if boss.state == "barrage":
				if boss_lightning_warn_timer > 0.0:
					boss_lightning_warn_timer -= delta
					if boss_lightning_warn_timer <= 0.0:
						var strike_pos = boss_lightning_warn_pos
						events.append({"t": "lightning_strike", "pos": strike_pos})
						var dist = player_pos.distance_to(strike_pos)
						if dist < 2.0:
							if shield_active:
								shield_active = false
								shield_timer = 0.0
								events.append({"t": "shield_block"})
							else:
								events.append({"t": "hit"})
								_die()
						boss.attack_timer = 0.3
				else:
					boss.attack_timer -= delta
					if boss.attack_timer <= 0.0:
						var strike_pos = player_pos + Vector2(rng.randi_range(-2, 2), rng.randi_range(-2, 2))
						boss_lightning_warn_pos = strike_pos
						boss_lightning_warn_timer = 0.5
						events.append({"t": "boss_lightning_warn", "from": boss.pos, "to": strike_pos})
						events.append({"t": "lightning_warn", "pos": strike_pos})
						boss.attack_timer = 0.8
	var _dist = boss.pos.distance_to(player_pos)
	var boss_top_y = boss_base_y + bp.height
	if vy < 0.0 and player_y > boss_top_y and boss.phase <= 2:
		boss.hp -= 10
		events.append({"t": "boss_hit"})
		if boss.hp <= 0:
			boss.defeated = true
			events.append({"t": "goal"})

func _update_tutorial() -> void:
	if tutorial_step >= 3:
		return
	if tutorial_jumps_done >= 3:
		tutorial_step = 3
		events.append({"t": "tutorial_done", "step": 3})

func _update_checkpoint() -> void:
	if on_ground and standing >= 0:
		var pf = stage_cfg.platforms[standing]
		if pf.get("checkpoint", false):
			events.append({"t": "checkpoint_reached", "index": standing})
