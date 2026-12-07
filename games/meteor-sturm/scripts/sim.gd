extends RefCounted

class_name Sim

const UPGRADE_IDS = [
	"player_double_shot",
	"player_shield",
	"player_magnet",
	"player_fire_rate",
	"player_pierce",
	"player_spread"
]

var cfg: Dictionary
var status: String = "playing"
var score: int = 0
var lives: int = 3
var player_x: float = 360.0
var target_x: float = 360.0
var entities: Array[Dictionary] = []
var upgrades: Dictionary = {}
var pending_upgrades: Array[Dictionary] = []
var wave_timer: float = 0.0
var upgrade_timer: float = 0.0
var boss_timer: float = 0.0
var boss_spawned: bool = false
var boss_warned: bool = false
var boss_entrance_timer: float = 0.0
var boss_entrance_duration: float = 1.5
var boss_entrance_start_y: float = -210.0
var boss_entrance_end_y: float = 180.0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var next_entity_id: int = 1
var player_hit_this_frame: bool = false
var shield_cooldown_timer: float = 0.0
var shield_active: bool = false
var fire_timer: float = 0.0
var particle_requests: Array[Dictionary] = []
var sound_requests: Array[Dictionary] = []
var float_text_requests: Array[Dictionary] = []
var screen_shake_requests: Array[float] = []
var hit_pause_requests: Array[float] = []
var headless: bool = false
var countdown_active: bool = false
var game_time: float = 0.0
var upgrades_taken: int = 0
var crystals_collected: int = 0

var player_hitbox_w: float = 60.0
var player_hitbox_h: float = 50.0
var player_y: float = 1280.0 - 75.0
var bot_state: Dictionary = {}

func _init(config: Dictionary, headless_mode: bool = true) -> void:
	cfg = config
	rng.seed = 1
	lives = cfg["lives"]
	player_x = 360.0
	target_x = 360.0
	player_y = 1280.0 - 75.0
	player_hitbox_w = 60.0
	player_hitbox_h = 50.0
	upgrade_timer = 0.0
	boss_timer = 0.0
	headless = headless_mode
	bot_state = {"last_target_x": 360.0, "target_change_timer": 0.0}
	game_time = 0.0
	upgrades_taken = 0
	crystals_collected = 0

func step(delta: float) -> void:
	if pending_upgrades.size() > 0:
		return
	if status != "playing" and not countdown_active:
		return

	delta = min(delta, 0.05)

	if countdown_active:
		_countdown_step(delta)
		return

	game_time += delta
	_update_timers(delta)
	
	_check_upgrade_pause()
	if pending_upgrades.size() > 0:
		return
	
	_spawn_waves(delta)
	_check_boss_spawn()

	player_x = move_toward(player_x, target_x, cfg["player_speed"] * delta)
	player_x = clamp(player_x, cfg["player_width"] / 2.0, 720.0 - cfg["player_width"] / 2.0)

	_update_auto_fire(delta)
	_update_entities(delta)
	_cull_entities()
	_check_win_loss()

	shield_cooldown_timer = max(0.0, shield_cooldown_timer - delta)
	if shield_cooldown_timer <= 0.0 and not shield_active and upgrades.has("player_shield"):
		shield_active = true

func _countdown_step(delta: float) -> void:
	game_time += delta
	_update_timers(delta)
	_spawn_waves(delta)
	_check_boss_spawn()

	player_x = move_toward(player_x, target_x, cfg["player_speed"] * delta)
	player_x = clamp(player_x, cfg["player_width"] / 2.0, 720.0 - cfg["player_width"] / 2.0)
	_update_entities(delta)
	_cull_entities()

func _update_timers(delta: float) -> void:
	wave_timer += delta
	upgrade_timer += delta
	boss_timer += delta

func _spawn_waves(delta: float) -> void:
	if boss_spawned:
		return

	# Phase 1: 0-60s, only meteors
	if wave_timer < 60.0:
		_spawn_meteors(delta)
	# Phase 2: 60-120s, + comets
	elif wave_timer < 120.0:
		_spawn_meteors(delta)
		_spawn_comets(delta)
	# Phase 3: 120-180s, + mines
	else:
		_spawn_meteors(delta)
		_spawn_comets(delta)
		_spawn_mines(delta)

func _spawn_meteors(delta: float) -> void:
	var spawn_interval = lerp(cfg["meteor_big_spawn"], 1.5, min(wave_timer / 60.0, 1.0))
	if rng.randf_range(0.0, 1.0) < delta / spawn_interval:
		var size_roll = rng.randf_range(0.0, 1.0)
		if size_roll < 0.3:
			_spawn_meteor("meteor_big", 101, 84, cfg["meteor_big_hp"], cfg["meteor_big_speed"], cfg["meteor_big_score"])
		elif size_roll < 0.6:
			_spawn_meteor("meteor_medium", 43, 43, cfg["meteor_med_hp"], cfg["meteor_med_speed"], cfg["meteor_med_score"])
		else:
			_spawn_meteor("meteor_small", 28, 28, cfg["meteor_small_hp"], cfg["meteor_small_speed"], cfg["meteor_small_score"])

func _spawn_meteor(type_id: String, w: int, h: int, hp: int, speed: float, score_val: int) -> void:
	var x = rng.randf_range(w / 2.0, 720.0 - w / 2.0)
	_spawn_meteor_at(type_id, w, h, hp, speed, score_val, x, -h)

func _spawn_meteor_at(type_id: String, w: int, h: int, hp: int, speed: float, score_val: int, x: float, y: float) -> void:
	var entity = {
		"id": next_entity_id,
		"type": type_id,
		"x": x,
		"y": y,
		"w": w,
		"h": h,
		"hp": hp,
		"max_hp": hp,
		"speed_y": speed,
		"speed_x": rng.randf_range(-30.0, 30.0),
		"score": score_val,
		"is_enemy": true
	}
	next_entity_id += 1
	entities.append(entity)

func _spawn_comets(delta: float) -> void:
	if rng.randf_range(0.0, 1.0) < delta / cfg["comet_spawn"]:
		var x = rng.randf_range(50.0, 670.0)
		var dx = rng.randf_range(-cfg["comet_dx"], cfg["comet_dx"])
		var entity = {
			"id": next_entity_id,
			"type": "comet",
			"x": x,
			"y": -43,
			"w": 43,
			"h": 43,
			"hp": cfg["comet_hp"],
			"max_hp": cfg["comet_hp"],
			"speed_y": cfg["comet_speed"],
			"speed_x": dx,
			"score": cfg["comet_score"],
			"is_enemy": true
		}
		next_entity_id += 1
		entities.append(entity)

func _spawn_mines(delta: float) -> void:
	if rng.randf_range(0.0, 1.0) < delta / cfg["mine_spawn"]:
		var entity = {
			"id": next_entity_id,
			"type": "mine",
			"x": 360.0,
			"y": -91,
			"w": 91,
			"h": 91,
			"hp": cfg["mine_hp"],
			"max_hp": cfg["mine_hp"],
			"speed_y": cfg["mine_speed"],
			"speed_x": 0.0,
			"seek_speed": cfg["mine_seek"],
			"score": cfg["mine_score"],
			"is_enemy": true
		}
		next_entity_id += 1
		entities.append(entity)

func _check_upgrade_pause() -> void:
	if upgrade_timer >= cfg["upgrade_interval"] and not boss_spawned:
		upgrade_timer = 0.0
		if not headless:
			pending_upgrades = _generate_upgrade_choices()
			if pending_upgrades.size() > 0:
				status = "upgrade_pause"

func _generate_upgrade_choices() -> Array[Dictionary]:
	var available = UPGRADE_IDS.duplicate()
	var current_levels: Dictionary = {}
	for id in upgrades:
		current_levels[id] = upgrades[id]

	var choices: Array[Dictionary] = []
	for i in range(3):
		if available.is_empty():
			break
		var idx = rng.randi_range(0, available.size() - 1)
		var id = available[idx]
		available.remove_at(idx)

		var level = current_levels.get(id, 0)
		if id == "player_fire_rate" and level >= 3:
			continue
		if id == "player_shield" and level >= 1:
			continue

		var choice = _make_upgrade_choice(id, level + 1)
		choices.append(choice)
	return choices

func _make_upgrade_choice(id: String, level: int) -> Dictionary:
	match id:
		"player_double_shot":
			return {"id": id, "name": "Doppelschuss", "icon": "powerup_bolt", "desc": "Zwei parallele Laser", "level": level}
		"player_shield":
			return {"id": id, "name": "Schild", "icon": "powerup_shield", "desc": "Blockt 1 Treffer, 10s CD", "level": level}
		"player_magnet":
			return {"id": id, "name": "Magnet", "icon": "powerup_star", "desc": "Zieht Kristalle an (150px)", "level": level}
		"player_fire_rate":
			return {"id": id, "name": "Schnelleres Feuer", "icon": "powerup_star", "desc": "Schussintervall -20% (max 3x)", "level": level}
		"player_pierce":
			return {"id": id, "name": "Durchschlag", "icon": "powerup_bolt", "desc": "Laser durchdringen 1 Gegner", "level": level}
		"player_spread":
			return {"id": id, "name": "Breitenschuss", "icon": "powerup_star", "desc": "3-Schuss-Fächer (-15°, 0°, +15°)", "level": level}
	return {}

func _check_boss_spawn() -> void:
	if boss_spawned:
		return
	if boss_timer >= cfg["boss_time"]:
		if not boss_warned:
			boss_warned = true
			sound_requests.append({"name": "warning"})
		# Spawn boss after 2 seconds warning
		if boss_timer >= cfg["boss_time"] + 2.0:
			_spawn_boss()
			boss_spawned = true

func _spawn_boss() -> void:
	var entity = {
		"id": next_entity_id,
		"type": "boss",
		"x": 360.0,
		"y": boss_entrance_start_y,
		"w": int(97 * 2.5),
		"h": int(84 * 2.5),
		"hp": cfg["boss_hp"],
		"max_hp": cfg["boss_hp"],
		"speed_y": 0.0,
		"speed_x": 0.0,
		"score": cfg["boss_score"],
		"is_enemy": true,
		"is_boss": true,
		"pattern_timer": 0.0,
		"current_pattern": "A",
		"entrance_timer": 0.0,
		"entrance_duration": boss_entrance_duration,
		"entrance_start_y": boss_entrance_start_y,
		"entrance_end_y": boss_entrance_end_y,
		"in_entrance": true
	}
	next_entity_id += 1
	entities.append(entity)
	boss_entrance_timer = 0.0

func _update_auto_fire(delta: float) -> void:
	var fire_interval = cfg["fire_interval"]
	if upgrades.has("player_fire_rate"):
		fire_interval *= pow(0.8, upgrades["player_fire_rate"])

	fire_timer += delta
	if fire_timer >= fire_interval:
		fire_timer = 0.0
		_spawn_player_laser()
		sound_requests.append({"name": "laser", "volume_db": -12.0})

func _spawn_player_laser() -> void:
	var has_spread = upgrades.has("player_spread")
	var has_double = upgrades.has("player_double_shot")
	var has_pierce = upgrades.has("player_pierce")
	var pierce_count = 1 if has_pierce else 0

	var angles = [0.0]
	if has_spread:
		angles = [-0.2618, 0.0, 0.2618]  # -15°, 0°, +15° in radians

	var offsets = [0.0]
	if has_double:
		offsets = [-16.0, 16.0]

	for offset in offsets:
		for angle in angles:
			var entity = {
				"id": next_entity_id,
				"type": "laser_player",
				"x": player_x + offset,
				"y": 1280.0 - 75.0 - 54.0,
				"w": 9,
				"h": 54,
				"speed_y": -cfg["laser_speed"] * cos(angle),
				"speed_x": cfg["laser_speed"] * sin(angle),
				"pierce": pierce_count,
				"is_player_laser": true
			}
			next_entity_id += 1
			entities.append(entity)

func _update_entities(delta: float) -> void:
	player_hit_this_frame = false

	for entity in entities:
		_update_entity(entity, delta)

	# Collision detection
	_check_collisions()

	# Remove dead entities
	var alive_entities: Array[Dictionary] = []
	for entity in entities:
		if entity.get("hp", 1) > 0:
			alive_entities.append(entity)
	entities = alive_entities

func _update_entity(entity: Dictionary, delta: float) -> void:
	var type_id = entity["type"]
	entity.x += entity.get("speed_x", 0.0) * delta
	entity.y += entity.get("speed_y", 0.0) * delta

	if type_id == "mine":
		var dx = player_x - entity.x
		if abs(dx) > 0.1:
			var dir = sign(dx)
			entity.speed_x = move_toward(entity.speed_x, dir * entity.seek_speed, entity.seek_speed * delta * 5.0)
		entity.speed_x = clamp(entity.speed_x, -entity.seek_speed, entity.seek_speed)

	elif type_id == "boss":
		if entity.get("in_entrance", false):
			entity.entrance_timer += delta
			var t = entity.entrance_timer / entity.entrance_duration
			if t >= 1.0:
				t = 1.0
				entity.in_entrance = false
				entity.y = entity.entrance_end_y
				entity.speed_y = cfg["boss_speed"]
				entity.pattern_timer = 0.0
			else:
				var eased = _ease_out_bounce(t)
				entity.y = entity.entrance_start_y + (entity.entrance_end_y - entity.entrance_start_y) * eased
		else:
			entity.pattern_timer += delta
			var pattern_a_interval = cfg["boss_pattern_a_interval"]
			var pattern_b_interval = cfg["boss_pattern_b_interval"]

			if entity.current_pattern == "A" and entity.pattern_timer >= pattern_a_interval:
				entity.pattern_timer = 0.0
				entity.current_pattern = "B"
				_boss_fire_pattern_a(entity)
			elif entity.current_pattern == "B" and entity.pattern_timer >= pattern_b_interval:
				entity.pattern_timer = 0.0
				entity.current_pattern = "A"
				_boss_fire_pattern_b(entity)

			# Boss moves down slowly then stops
			if entity.y < 200.0:
				entity.speed_y = cfg["boss_speed"]
			else:
				entity.speed_y = 0.0

	elif type_id == "crystal":
		if upgrades.has("player_magnet"):
			var dx = player_x - entity.x
			var dy = (1280.0 - 75.0) - entity.y
			var dist = sqrt(dx * dx + dy * dy)
			if dist < cfg["magnet_radius"] and dist > 1.0:
				var force = 300.0 / dist
				entity.speed_x += dx * force * delta
				entity.speed_y += dy * force * delta

func _boss_fire_pattern_a(entity: Dictionary) -> void:
	# Fan pattern: 5 shots spread across screen
	for i in range(5):
		var angle = -0.5236 + i * 0.2618  # -30° to +30°
		var laser = {
			"id": next_entity_id,
			"type": "laser_enemy",
			"x": entity.x,
			"y": entity.y + entity.h / 2.0,
			"w": 9,
			"h": 54,
			"speed_y": 600.0 * cos(angle),
			"speed_x": 600.0 * sin(angle),
			"is_enemy_laser": true
		}
		next_entity_id += 1
		entities.append(laser)
	sound_requests.append({"name": "boss_laser"})

func _boss_fire_pattern_b(entity: Dictionary) -> void:
	# Targeted salvo: 3 shots aimed at player + 2 mines
	for i in range(3):
		var dx = player_x - entity.x
		var angle = atan2(dx, -600.0)
		var laser = {
			"id": next_entity_id,
			"type": "laser_enemy",
			"x": entity.x,
			"y": entity.y + entity.h / 2.0,
			"w": 9,
			"h": 54,
			"speed_y": 600.0 * cos(angle),
			"speed_x": 600.0 * sin(angle),
			"is_enemy_laser": true
		}
		next_entity_id += 1
		entities.append(laser)
	sound_requests.append({"name": "boss_laser"})

	# Spawn 2 mines
	for i in range(2):
		var mx = entity.x + (-100.0 if i == 0 else 100.0)
		var mine = {
			"id": next_entity_id,
			"type": "mine",
			"x": mx,
			"y": entity.y + entity.h / 2.0,
			"w": 91,
			"h": 91,
			"hp": cfg["mine_hp"],
			"max_hp": cfg["mine_hp"],
			"speed_y": cfg["mine_speed"],
			"speed_x": 0.0,
			"seek_speed": cfg["mine_seek"],
			"score": cfg["mine_score"],
			"is_enemy": true
		}
		next_entity_id += 1
		entities.append(mine)

func _check_collisions() -> void:
	var player_half_w = player_hitbox_w / 2.0
	var player_half_h = player_hitbox_h / 2.0
	var player_left = player_x - player_half_w
	var player_right = player_x + player_half_w
	var player_top = player_y - player_half_h
	var player_bottom = player_y + player_half_h

	for i in range(entities.size()):
		var e1 = entities[i]
		if not e1.get("is_player_laser", false) and not e1.get("is_enemy_laser", false):
			continue

		for j in range(entities.size()):
			if i == j:
				continue
			var e2 = entities[j]

			if e1.get("is_player_laser", false) and e2.get("is_enemy", false):
				if _rects_overlap(e1, e2):
					_on_laser_hit_enemy(e1, e2)
					if e1.get("hp", 1) <= 0:
						break
			elif e1.get("is_enemy_laser", false) and not e2.get("is_enemy", false):
				pass

	# Player vs enemy/enemy_laser/crystal
	for entity in entities:
		if entity.get("is_enemy", false) or entity.get("is_enemy_laser", false):
			if _rects_overlap_player(entity):
				_on_player_hit(entity)
		elif entity.get("type") == "crystal":
			if _rects_overlap_player(entity):
				_on_crystal_collect(entity)

func _rects_overlap(a: Dictionary, b: Dictionary) -> bool:
	var a_left = a.x - a.w / 2.0
	var a_right = a.x + a.w / 2.0
	var a_top = a.y - a.h / 2.0
	var a_bottom = a.y + a.h / 2.0

	var b_left = b.x - b.w / 2.0
	var b_right = b.x + b.w / 2.0
	var b_top = b.y - b.h / 2.0
	var b_bottom = b.y + b.h / 2.0

	return a_left < b_right and a_right > b_left and a_top < b_bottom and a_bottom > b_top

func _rect_overlap_point(entity: Dictionary, px: float, py: float) -> bool:
	var half_w = entity.w / 2.0
	var half_h = entity.h / 2.0
	return px > entity.x - half_w and px < entity.x + half_w and py > entity.y - half_h and py < entity.y + half_h

func _rects_overlap_player(entity: Dictionary) -> bool:
	var half_w = entity.w / 2.0
	var half_h = entity.h / 2.0
	var e_left = entity.x - half_w
	var e_right = entity.x + half_w
	var e_top = entity.y - half_h
	var e_bottom = entity.y + half_h
	var p_left = player_x - player_hitbox_w / 2.0
	var p_right = player_x + player_hitbox_w / 2.0
	var p_top = player_y - player_hitbox_h / 2.0
	var p_bottom = player_y + player_hitbox_h / 2.0
	return e_left < p_right and e_right > p_left and e_top < p_bottom and e_bottom > p_top

func _on_laser_hit_enemy(laser: Dictionary, enemy: Dictionary) -> void:
	enemy.hp -= 1
	if enemy.hp <= 0:
		score += enemy.score
		float_text_requests.append({"x": enemy.x, "y": enemy.y, "text": "+" + str(int(enemy.score))})
		sound_requests.append({"name": "hit"})

		if enemy.type == "meteor_big" or enemy.type == "meteor_medium" or enemy.type == "meteor_small":
			particle_requests.append({"x": enemy.x, "y": enemy.y, "color": "yellow", "count": 6, "duration": 0.4})
			particle_requests.append({"x": enemy.x, "y": enemy.y, "color": "orange", "count": 6, "duration": 0.4})
		elif enemy.type == "comet":
			particle_requests.append({"x": enemy.x, "y": enemy.y, "color": "cyan", "count": 12, "duration": 0.4})
		elif enemy.type == "mine":
			particle_requests.append({"x": enemy.x, "y": enemy.y, "color": "red", "count": 12, "duration": 0.4})

		if enemy.type == "meteor_big":
			_spawn_meteor_at("meteor_medium", 43, 43, cfg["meteor_med_hp"], cfg["meteor_med_speed"], cfg["meteor_med_score"], enemy.x - 20.0, enemy.y)
			_spawn_meteor_at("meteor_medium", 43, 43, cfg["meteor_med_hp"], cfg["meteor_med_speed"], cfg["meteor_med_score"], enemy.x + 20.0, enemy.y)
			sound_requests.append({"name": "break"})
			particle_requests.append({"x": enemy.x, "y": enemy.y, "color": "gray", "count": 20, "duration": 0.6})
		elif enemy.type == "meteor_medium":
			_spawn_meteor_at("meteor_small", 28, 28, cfg["meteor_small_hp"], cfg["meteor_small_speed"], cfg["meteor_small_score"], enemy.x - 15.0, enemy.y)
			_spawn_meteor_at("meteor_small", 28, 28, cfg["meteor_small_hp"], cfg["meteor_small_speed"], cfg["meteor_small_score"], enemy.x + 15.0, enemy.y)
			sound_requests.append({"name": "break"})
			particle_requests.append({"x": enemy.x, "y": enemy.y, "color": "gray", "count": 20, "duration": 0.6})
		elif enemy.type == "boss":
			status = "won"
			sound_requests.append({"name": "confirm"})
			particle_requests.append({"x": enemy.x, "y": enemy.y, "color": "orange", "count": 40, "duration": 3.0})
			particle_requests.append({"x": enemy.x, "y": enemy.y, "color": "red", "count": 40, "duration": 3.0})

		# Crystal drop chance
		if enemy.type.begins_with("meteor_") and rng.randf_range(0.0, 1.0) < cfg["crystal_chance"]:
			_spawn_crystal(enemy.x, enemy.y)
			sound_requests.append({"name": "drop"})

	laser.pierce -= 1
	if laser.pierce < 0:
		laser.hp = 0

func _spawn_crystal(x: float, y: float) -> void:
	var entity = {
		"id": next_entity_id,
		"type": "crystal",
		"x": x,
		"y": y,
		"w": 31,
		"h": 30,
		"speed_y": cfg["crystal_speed"],
		"speed_x": rng.randf_range(-30.0, 30.0),
		"score": cfg["crystal_score"]
	}
	next_entity_id += 1
	entities.append(entity)

func _on_player_hit(entity: Dictionary) -> void:
	if shield_active:
		shield_active = false
		shield_cooldown_timer = cfg["shield_cooldown"]
		sound_requests.append({"name": "shield_down"})
		player_hit_this_frame = true
		entity.hp = 0
		return

	if player_hit_this_frame:
		return
	player_hit_this_frame = true

	lives -= 1
	sound_requests.append({"name": "lose"})
	screen_shake_requests.append(14.0)
	hit_pause_requests.append(0.05)
	particle_requests.append({"x": player_x, "y": 1280.0 - 75.0, "color": "red", "count": 10, "duration": 0.3})

	if lives <= 0:
		status = "lost"
		sound_requests.append({"name": "gameover"})

	entity.hp = 0

func _on_crystal_collect(entity: Dictionary) -> void:
	score += entity.score
	crystals_collected += 1
	float_text_requests.append({"x": entity.x, "y": entity.y, "text": "+" + str(int(entity.score))})
	sound_requests.append({"name": "drop"})
	particle_requests.append({"x": entity.x, "y": entity.y, "color": "cyan", "count": 8, "duration": 0.3})
	entity.hp = 0

func _cull_entities() -> void:
	var culled: Array[Dictionary] = []
	for entity in entities:
		var y = entity.y
		var h = entity.h
		if y < -h - 200.0 or y > 1400.0:
			continue
		if entity.get("type") == "laser_player" and y < -100.0:
			continue
		if entity.get("type") == "laser_enemy" and y > 1400.0:
			continue
		culled.append(entity)
	entities = culled
	
	if entities.size() > 500:
		entities = entities.slice(-500)

func _check_win_loss() -> void:
	if status == "won" or status == "lost":
		return

	if lives <= 0:
		status = "lost"
		sound_requests.append({"name": "gameover"})

func apply_upgrade(index: int) -> void:
	if index < 0 or index >= pending_upgrades.size():
		return
	var choice = pending_upgrades[index]
	var id = choice["id"]
	var level = choice["level"]

	if upgrades.has(id):
		upgrades[id] = level
	else:
		upgrades[id] = level

	upgrades_taken += 1

	if id == "player_shield":
		shield_active = true
		shield_cooldown_timer = 0.0
		sound_requests.append({"name": "shield_up"})

	pending_upgrades = []
	status = "playing"
	sound_requests.append({"name": "powerup"})

func get_upgrade_choices() -> Array[Dictionary]:
	return pending_upgrades

func _ease_out_bounce(t: float) -> float:
	var n1 = 7.5625
	var d1 = 2.75
	if t < 1.0 / d1:
		return n1 * t * t
	elif t < 2.0 / d1:
		t -= 1.5 / d1
		return n1 * t * t + 0.75
	elif t < 2.5 / d1:
		t -= 2.25 / d1
		return n1 * t * t + 0.9375
	else:
		t -= 2.625 / d1
		return n1 * t * t + 0.984375