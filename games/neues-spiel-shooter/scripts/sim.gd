extends RefCounted

const Collide = preload("res://kit/collide.gd")
const Nav = preload("res://kit/nav.gd")
const Spawner = preload("res://kit/spawner.gd")
const Perks = preload("res://kit/perks.gd")

var cfg: Dictionary = {}
var stats: Dictionary = {}
var status := "playing"
var score := 0
var time := 0.0
var hp: float = 0.0
var shield: float = 0.0
var max_shield: float = 0.0
var last_damage_time: float = -10.0
var dash_cd: float = 0.0
var dash_invuln: float = 0.0
var player_pos := Vector2.ZERO
var yaw := 0.0
var move := Vector2.ZERO
var sprint := false
var fire := false
var dash := false
var wave := 1
var level := 0
var kills_in_level := 0
var harvester_hp: float = 0.0
var harvester_max_hp: float = 0.0
var harvester_regen_timer: float = 0.0
var enemies: Array = []
var projectiles: Array = []
var events: Array = []
var perk_choices: Array = []
var boss: Dictionary = {}
var boss_active := false
var boss_phase := 0
var boss_phase_timer: float = 0.0
var level_transition_timer: float = 0.0

var _spawner: Spawner = null
var _nav: Nav = null
var _fire_cd := 0.0
var _next_id := 1
var _next_proj_id := 1
var _level_cfg: Dictionary = {}
var _rng: RandomNumberGenerator = null
var _kills_this_wave := 0
var _wave_timer := 0.0
var _boss_spawned := false
var _harvester_regen_active := false
var _harvester_regen_end: float = 0.0
var _spawn_telegraphs: Array = []
var _combo_count: int = 0
var _combo_timer: float = 0.0
var _combo_threshold: float = 1.5

func _init(config: Dictionary) -> void:
	cfg = config
	_rng = RandomNumberGenerator.new()
	_rng.seed = 42
	
	var level_cfg: Dictionary = cfg["levels"][0]
	_level_cfg = level_cfg
	
	var start_stats: Dictionary = cfg["player_start_stats"].duplicate()
	stats = start_stats
	hp = float(stats["hp_max"])
	max_shield = float(stats.get("shield_max", 0))
	shield = max_shield
	dash_cd = 0.0
	
	harvester_max_hp = float(level_cfg["harvester_hp"])
	harvester_hp = harvester_max_hp
	
	var spawn_interval: float = level_cfg.get("spawn_interval", 1.5)
	var spawn_interval_min: float = level_cfg.get("spawn_interval_min", 0.5)
	var spawn_shrink: float = level_cfg.get("spawn_shrink", 0.93)
	_spawner = Spawner.new(123, spawn_interval, spawn_interval_min, spawn_shrink)
	
	_nav = Nav.new(float(level_cfg["arena_half"]), 1.0, level_cfg["walls"], 0.6)
	
	dash_cd = 0.0
	dash_invuln = 0.0
	player_pos = Vector2.ZERO
	yaw = 0.0
	wave = 1
	level = 0
	kills_in_level = 0
	_kills_this_wave = 0
	_wave_timer = 0.0
	_boss_spawned = false
	boss_active = false
	boss_phase = 0
	boss_phase_timer = 0.0
	level_transition_timer = 0.0
	_harvester_regen_active = false
	_harvester_regen_end = 0.0
	
	_spawn_telegraphs.clear()
	_combo_count = 0
	_combo_timer = 0.0
	events.append({"t": "level_start", "level": 1, "name": level_cfg["name"]})

func forward() -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))

func right() -> Vector2:
	return Vector2(cos(yaw), -sin(yaw))

func choose_perk(index: int) -> void:
	if index < 0 or index >= perk_choices.size():
		return
	var perk: Dictionary = perk_choices[index]
	Perks.apply(stats, perk)
	events.append({"t": "perk", "name": perk["name"]})
	
	if perk["stat"] == "hp_max" and perk.has("add"):
		hp = minf(hp + float(perk["add"]), float(stats["hp_max"]))
	elif perk["stat"] == "shield_max" and perk.has("add"):
		max_shield = float(stats["shield_max"])
		shield = max_shield
	elif perk["stat"] == "dash":
		if perk.has("mul_cd"):
			stats["dash_cooldown"] = float(stats["dash_cooldown"]) * float(perk["mul_cd"])
		if perk.has("add_dist"):
			stats["dash_distance"] = float(stats["dash_distance"]) + float(perk["add_dist"])
	elif perk["stat"] == "harvester_regen" and perk.has("add"):
		_harvester_regen_active = true
		_harvester_regen_end = time + float(perk["duration"])
	
	perk_choices.clear()

func step(delta: float) -> void:
	if status != "playing":
		return
	
	time += delta
	
	_update_dash(delta)
	_update_shield(delta)
	_update_harvester_regen(delta)
	_update_combo(delta)
	_handle_input(delta)
	_update_fire(delta)
	_check_level_complete(delta)
	
	if level_transition_timer > 0.0:
		return
	
	_spawn_enemies(delta)
	_update_enemies(delta)
	_update_projectiles(delta)
	_update_boss(delta)
	_check_wave_progress(delta)
	_check_harvester()
	
	if harvester_hp <= 0.0:
		status = "lost"
	elif level >= 2 and not boss_active and kills_in_level >= int(_level_cfg["kills_to_win"]):
		status = "won"

func _update_dash(delta: float) -> void:
	if dash_cd > 0.0:
		dash_cd -= delta
	if dash_invuln > 0.0:
		dash_invuln -= delta
	if dash and dash_cd <= 0.0:
		var dash_dist: float = float(stats.get("dash_distance", 8.0))
		var dash_dir: Vector2 = forward() if move.length() < 0.1 else move.normalized()
		var new_pos: Vector2 = player_pos + dash_dir * dash_dist
		new_pos = Collide.push_out(new_pos, 0.5, _level_cfg["walls"], float(_level_cfg["arena_half"]))
		player_pos = new_pos
		dash_cd = float(stats.get("dash_cooldown", 3.0))
		dash_invuln = float(cfg.get("dash_invuln_time", 0.2))
		events.append({"t": "dash", "pos": player_pos})

func _update_shield(delta: float) -> void:
	if max_shield <= 0.0:
		return
	if shield < max_shield and time - last_damage_time >= float(cfg.get("shield_regen_delay", 3.0)):
		shield = minf(shield + float(cfg.get("shield_regen", 5.0)) * delta, max_shield)

func _update_harvester_regen(delta: float) -> void:
	if _harvester_regen_active and time < _harvester_regen_end:
		harvester_hp = minf(harvester_hp + 10.0 * delta, harvester_max_hp)
	elif _harvester_regen_active and time >= _harvester_regen_end:
		_harvester_regen_active = false

func _update_combo(delta: float) -> void:
	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_combo_count = 0
			events.append({"t": "combo", "count": 0})

func _handle_input(delta: float) -> void:
	if move.length() > 0.0:
		var speed: float = float(stats["player_speed"])
		if sprint:
			speed *= 1.5
		var wish_dir: Vector2 = move.normalized()
		var new_pos: Vector2 = player_pos + wish_dir * speed * delta
		new_pos = Collide.push_out(new_pos, 0.5, _level_cfg["walls"], float(_level_cfg["arena_half"]))
		player_pos = new_pos

func _update_fire(delta: float) -> void:
	_fire_cd -= delta
	if fire and _fire_cd <= 0.0:
		_fire_cd = float(stats["fire_interval"])
		var range_m: float = float(stats["range"])
		var damage: int = int(stats["damage"])
		
		var best_target: Dictionary = {}
		var best_dist: float = INF
		for e: Dictionary in enemies:
			if not _is_targetable(e):
				continue
			var d: float = player_pos.distance_to(e["pos"])
			if d < best_dist and d <= range_m:
				best_dist = d
				best_target = e
		if boss_active and not boss.is_empty():
			if _is_targetable(boss):
				var d: float = player_pos.distance_to(boss["pos"])
				if d < best_dist and d <= range_m:
					best_dist = d
					best_target = boss
		
		if not best_target.is_empty():
			var hit_pos: Vector2 = best_target["pos"]
			var hit: bool = true
			events.append({"t": "shot", "from": player_pos, "to": hit_pos, "hit": hit})
			
			var actual_dmg: int = damage
			if best_target == boss:
				_hurt_boss(actual_dmg)
			else:
				var shielded: bool = false
				if best_target.has("type"):
					var etype: Dictionary = _level_cfg["enemy_types"][best_target["type"]]
					if etype.get("shield_front", false):
						var to_target: Vector2 = best_target["pos"] - player_pos
						if to_target.length() > 0.01:
							var angle_to_target: float = atan2(-to_target.x, -to_target.y)
							var enemy_yaw: float = best_target.get("yaw", 0.0)
							var angle_diff: float = abs(wrapf(angle_to_target - enemy_yaw, -PI, PI))
							if angle_diff < PI * 0.5:
								shielded = true
								actual_dmg = int(actual_dmg * (1.0 - float(etype.get("shield_reduction", 0.5))))
				_hurt_enemy(best_target["id"], actual_dmg, hit_pos, shielded)
		else:
			events.append({"t": "shot", "from": player_pos, "to": player_pos + forward() * range_m, "hit": false})

func _is_targetable(e: Dictionary) -> bool:
	if not e.has("type"):
		return true
	var etype: Dictionary = _level_cfg["enemy_types"][e["type"]]
	if etype.get("stealth", false) and e.get("stealth_active", false):
		return false
	return true

func _hurt_enemy(enemy_id: int, dmg: int, hit_pos: Vector2, shielded: bool = false) -> void:
	for i in range(enemies.size()):
		if enemies[i]["id"] == enemy_id:
			var etype: Dictionary = _level_cfg["enemy_types"][enemies[i]["type"]]
			var max_hp: float = float(etype["hp"])
			var is_crit: bool = dmg > max_hp * 0.25
			enemies[i]["hp"] -= dmg
			events.append({"t": "hit", "id": enemy_id, "pos": hit_pos, "dmg": dmg, "crit": is_crit, "shielded": shielded})
			if enemies[i]["hp"] <= 0:
				events.append({"t": "kill", "id": enemy_id, "pos": enemies[i]["pos"], "type": etype["name"]})
				_on_enemy_killed(enemies[i])
				enemies.remove_at(i)
			break

func _on_enemy_killed(enemy: Dictionary) -> void:
	score += 1
	kills_in_level += 1
	_kills_this_wave += 1
	
	if _combo_timer > 0.0:
		_combo_count += 1
	else:
		_combo_count = 1
	_combo_timer = _combo_threshold
	events.append({"t": "combo", "count": _combo_count})
	
	var etype: Dictionary = _level_cfg["enemy_types"][enemy["type"]]
	if etype.get("on_death_projectiles", 0) > 0:
		var count: int = etype["on_death_projectiles"]
		var proj_dmg: int = etype.get("projectile_damage", 6)
		var proj_speed: float = etype.get("projectile_speed", 10.0)
		for j in range(count):
			var angle: float = (j / float(count)) * 2.0 * PI
			var dir: Vector2 = Vector2(cos(angle), sin(angle))
			projectiles.append({
				"id": _next_proj_id,
				"pos": enemy["pos"],
				"vel": dir * proj_speed,
				"damage": proj_dmg,
				"from_enemy": true,
				"life": 3.0
			})
			_next_proj_id += 1

func _hurt_boss(dmg: int) -> void:
	boss["hp"] -= dmg
	events.append({"t": "boss_hit", "pos": boss["pos"]})
	if boss["hp"] <= 0:
		events.append({"t": "boss_dead", "pos": boss["pos"], "name": boss["name"]})
		boss_active = false
		boss.clear()

func _update_enemies(delta: float) -> void:
	var half: float = float(_level_cfg["arena_half"])
	var arena_limit: float = half - 1.0
	
	for i in range(enemies.size() - 1, -1, -1):
		var e: Dictionary = enemies[i]
		var etype: Dictionary = _level_cfg["enemy_types"][e["type"]]
		
		if etype.get("fly", 0.0) > 0.0:
			_update_flying_enemy(e, etype, delta)
		else:
			_update_ground_enemy(e, etype, delta, arena_limit)
		
		_update_enemy_attack(e, etype, delta)
		_update_enemy_special(e, etype, delta)
		
		if e["hp"] <= 0:
			_on_enemy_killed(e)
			enemies.remove_at(i)

func _update_ground_enemy(e: Dictionary, etype: Dictionary, delta: float, arena_limit: float) -> void:
	var speed: float = float(etype["speed"])
	var target_pos: Vector2 = Vector2.ZERO
	
	if boss_active and e.get("is_boss_minion", false):
		target_pos = boss["pos"]
	else:
		target_pos = Vector2.ZERO
	
	var to_target: Vector2 = target_pos - e["pos"]
	var dist: float = to_target.length()
	
	if dist > 0.5:
		var step_pos: Vector2 = _nav.step_toward(e["pos"], target_pos)
		var move_dir: Vector2 = (step_pos - e["pos"]).normalized()
		e["pos"] += move_dir * speed * delta
		e["pos"] = Collide.push_out(e["pos"], float(etype["radius"]), _level_cfg["walls"], arena_limit)
		if move_dir.length() > 0.01:
			e["yaw"] = atan2(-move_dir.x, -move_dir.y)
	else:
		var to_player: Vector2 = player_pos - e["pos"]
		if to_player.length() > 0.01:
			e["yaw"] = atan2(-to_player.x, -to_player.y)
	
	var harv_dist: float = e["pos"].length()
	if harv_dist <= 3.0:
		harvester_hp -= float(cfg.get("harvester_damage_per_enemy", 15.0)) * delta
		if harvester_hp > 0:
			events.append({"t": "harvester_hurt", "hp": harvester_hp})

func _update_flying_enemy(e: Dictionary, etype: Dictionary, delta: float) -> void:
	var speed: float = float(etype["speed"])
	var target_pos: Vector2 = player_pos
	var to_target: Vector2 = target_pos - e["pos"]
	var dist: float = to_target.length()
	
	if dist > 2.0:
		e["pos"] += to_target.normalized() * speed * delta
		if to_target.length() > 0.01:
			e["yaw"] = atan2(-to_target.x, -to_target.y)
	else:
		var strafe_dir: Vector2 = Vector2(-to_target.y, to_target.x).normalized()
		e["pos"] += strafe_dir * speed * 0.5 * delta
		if to_target.length() > 0.01:
			e["yaw"] = atan2(-to_target.x, -to_target.y)

func _update_enemy_attack(e: Dictionary, etype: Dictionary, delta: float) -> void:
	if etype.get("ranged", false):
		e["cd"] -= delta
		if e["cd"] <= 0.0:
			e["cd"] = float(etype.get("attack_interval", 2.0))
			var proj_speed: float = float(etype.get("projectile_speed", 12.0))
			var proj_dmg: int = etype.get("projectile_damage", 6)
			var to_player: Vector2 = player_pos - e["pos"]
			if to_player.length() > 0.01:
				projectiles.append({
					"id": _next_proj_id,
					"pos": e["pos"],
					"vel": to_player.normalized() * proj_speed,
					"damage": proj_dmg,
					"from_enemy": true,
					"life": 5.0
				})
				_next_proj_id += 1
				events.append({"t": "enemy_shot", "from": e["pos"], "to": player_pos})
	else:
		var harv_dist: float = e["pos"].length()
		if harv_dist <= 1.5:
			e["cd"] -= delta
			if e["cd"] <= 0.0:
				e["cd"] = 1.0
				harvester_hp -= float(etype["damage"]) * delta * 10.0
				if harvester_hp > 0:
					events.append({"t": "harvester_hurt", "hp": harvester_hp})

func _update_enemy_special(e: Dictionary, etype: Dictionary, delta: float) -> void:
	if etype.get("stealth", false):
		e["stealth_timer"] -= delta
		if e["stealth_timer"] <= 0.0:
			e["stealth_active"] = not e["stealth_active"]
			if e["stealth_active"]:
				e["stealth_timer"] = float(etype.get("stealth_duration", 2.0))
			else:
				e["stealth_timer"] = float(etype.get("stealth_cooldown", 4.0))
	
	if etype.get("teleport", false):
		e["teleport_timer"] -= delta
		if not e.has("teleport_telegraph_sent"):
			e["teleport_telegraph_sent"] = false
		if e["teleport_timer"] <= 0.5 and not e["teleport_telegraph_sent"]:
			var behind_pos: Vector2 = player_pos - forward() * 5.0
			behind_pos = Collide.push_out(behind_pos, float(etype["radius"]), _level_cfg["walls"], float(_level_cfg["arena_half"]))
			events.append({"t": "teleport_telegraph", "pos": behind_pos})
			e["teleport_telegraph_sent"] = true
		if e["teleport_timer"] <= 0.0:
			e["teleport_timer"] = float(etype.get("teleport_interval", 5.0))
			e["teleport_telegraph_sent"] = false
			var behind_pos: Vector2 = player_pos - forward() * 5.0
			behind_pos = Collide.push_out(behind_pos, float(etype["radius"]), _level_cfg["walls"], float(_level_cfg["arena_half"]))
			e["pos"] = behind_pos
			events.append({"t": "teleport", "pos": e["pos"]})
			e["stun_timer"] = float(etype.get("teleport_stun", 0.5))

func _update_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		p["pos"] += p["vel"] * delta
		p["life"] -= delta
		
		if p["life"] <= 0.0:
			projectiles.remove_at(i)
			continue
		
		if p["from_enemy"]:
			var dist: float = p["pos"].distance_to(player_pos)
			if dist <= 0.6 and dash_invuln <= 0.0:
				_hurt_player(p["damage"], p["pos"])
				projectiles.remove_at(i)
		else:
			for e: Dictionary in enemies:
				var etype: Dictionary = _level_cfg["enemy_types"][e["type"]]
				var dist: float = p["pos"].distance_to(e["pos"])
				if dist <= float(etype["radius"]) + 0.3:
					var shielded: bool = false
					if etype.get("shield_front", false):
						var to_target: Vector2 = e["pos"] - player_pos
						if to_target.length() > 0.01:
							var angle_to_target: float = atan2(-to_target.x, -to_target.y)
							var enemy_yaw: float = e.get("yaw", 0.0)
							var angle_diff: float = abs(wrapf(angle_to_target - enemy_yaw, -PI, PI))
							if angle_diff < PI * 0.5:
								shielded = true
					_hurt_enemy(e["id"], p["damage"], p["pos"], shielded)
					projectiles.remove_at(i)
					break
			if boss_active and not boss.is_empty():
				var dist: float = p["pos"].distance_to(boss["pos"])
				if dist <= float(boss.get("radius", 2.0)) + 0.3:
					_hurt_boss(p["damage"])
					projectiles.remove_at(i)

func _hurt_player(dmg: int, from_pos: Vector2 = Vector2.ZERO) -> void:
	if dash_invuln > 0.0:
		return
	if shield > 0.0:
		var absorbed: float = minf(shield, dmg)
		shield -= absorbed
		dmg -= int(absorbed)
		if absorbed > 0:
			events.append({"t": "shield_hit", "pos": player_pos})
	if dmg > 0:
		hp -= dmg
		last_damage_time = time
		var angle: float = 0.0
		if from_pos != Vector2.ZERO:
			var dir: Vector2 = player_pos - from_pos
			if dir.length() > 0.01:
				angle = atan2(-dir.x, -dir.y)
		events.append({"t": "hurt", "pos": player_pos, "angle": angle})
	if hp <= 0.0:
		status = "lost"

func _update_boss(delta: float) -> void:
	if not boss_active:
		return
	
	var boss_cfg: Dictionary = _level_cfg["boss"]
	boss_phase_timer -= delta
	
	if boss_phase == 0 and boss["hp"] <= boss_cfg["hp"] * 0.5 and boss_cfg["phases"].size() > 1:
		boss_phase = 1
		boss_phase_timer = float(boss_cfg["phases"][1].get("duration", 4.0))
		events.append({"t": "boss_phase", "phase": 2})
	elif boss_phase == 1 and boss["hp"] <= boss_cfg["hp"] * 0.2 and boss_cfg["phases"].size() > 2:
		boss_phase = 2
		boss_phase_timer = float(boss_cfg["phases"][2].get("duration", 3.0))
		events.append({"t": "boss_phase", "phase": 3})
	
	var phase_cfg: Dictionary = boss_cfg["phases"][boss_phase]
	
	match boss_cfg["name"]:
		"Sandwurm":
			_update_boss_sandwurm(phase_cfg, delta)
		"Kristallwächter":
			_update_boss_kristallwaechter(phase_cfg, delta)
		"Leerenfürst":
			_update_boss_leerenfuerst(phase_cfg, delta)

func _update_boss_sandwurm(phase_cfg: Dictionary, delta: float) -> void:
	var speed: float = float(_level_cfg["boss"]["speed"])
	var target_pos: Vector2 = player_pos
	
	if boss_phase == 0:
		if boss_phase_timer <= 0.0:
			boss_phase_timer = float(phase_cfg.get("duration", 4.0))
			events.append({"t": "boss_shot", "from": boss["pos"], "to": player_pos, "count": 1})
		boss["pos"] = _nav.step_toward(boss["pos"], target_pos)
		boss["pos"] += (target_pos - boss["pos"]).normalized() * speed * delta
	elif boss_phase == 1:
		if boss_phase_timer <= 0.0:
			boss_phase_timer = float(phase_cfg.get("salvo_interval", 0.3))
			var salvo: int = phase_cfg.get("salvo", 5)
			events.append({"t": "boss_shot", "from": boss["pos"], "to": player_pos, "count": salvo})
		boss["pos"] = _nav.step_toward(boss["pos"], target_pos)
		boss["pos"] += (target_pos - boss["pos"]).normalized() * speed * delta
	else:
		boss["pos"] = _nav.step_toward(boss["pos"], target_pos)
		boss["pos"] += (target_pos - boss["pos"]).normalized() * speed * 2.0 * delta

func _update_boss_kristallwaechter(phase_cfg: Dictionary, delta: float) -> void:
	var speed: float = float(_level_cfg["boss"]["speed"])
	var target_pos: Vector2 = player_pos
	
	if boss_phase == 0:
		if boss_phase_timer <= 0.0:
			boss_phase_timer = float(phase_cfg.get("shield_duration", 4.0))
			events.append({"t": "boss_shield_throw"})
		boss["pos"] = _nav.step_toward(boss["pos"], target_pos)
		boss["pos"] += (target_pos - boss["pos"]).normalized() * speed * 0.5 * delta
	elif boss_phase == 1:
		if boss_phase_timer <= 0.0:
			boss_phase_timer = float(phase_cfg.get("aura_interval", 3.0))
			var proj_count: int = phase_cfg.get("projectiles", 8)
			events.append({"t": "boss_shard_aura", "from": boss["pos"], "count": proj_count, "damage": phase_cfg.get("projectile_damage", 12), "speed": phase_cfg.get("projectile_speed", 15.0)})
			for i in range(proj_count):
				var angle: float = (i / float(proj_count)) * 2.0 * PI
				var dir: Vector2 = Vector2(cos(angle), sin(angle))
				projectiles.append({
					"id": _next_proj_id,
					"pos": boss["pos"],
					"vel": dir * float(phase_cfg.get("projectile_speed", 15.0)),
					"damage": phase_cfg.get("projectile_damage", 12),
					"from_enemy": true,
					"life": 4.0
				})
				_next_proj_id += 1
		boss["pos"] = _nav.step_toward(boss["pos"], target_pos)
		boss["pos"] += (target_pos - boss["pos"]).normalized() * speed * delta
	else:
		boss["pos"] = _nav.step_toward(boss["pos"], target_pos)
		boss["pos"] += (target_pos - boss["pos"]).normalized() * speed * 1.5 * delta

func _update_boss_leerenfuerst(phase_cfg: Dictionary, delta: float) -> void:
	var speed: float = float(_level_cfg["boss"]["speed"])
	var target_pos: Vector2 = player_pos
	
	if boss_phase == 0:
		if boss_phase_timer <= 0.0:
			boss_phase_timer = float(phase_cfg.get("duration", 5.0))
			var salvo: int = phase_cfg.get("salvo", 3)
			events.append({"t": "boss_shot", "from": boss["pos"], "to": player_pos, "count": salvo})
		boss["pos"] = _nav.step_toward(boss["pos"], target_pos)
		boss["pos"] += (target_pos - boss["pos"]).normalized() * speed * delta
	elif boss_phase == 1:
		if boss_phase_timer <= 0.0:
			boss_phase_timer = float(phase_cfg.get("duration", 4.0))
			var shades: int = phase_cfg.get("shades", 3)
			events.append({"t": "boss_summon", "count": shades})
			for i in range(shades):
				var spawn_pos: Vector2 = boss["pos"] + Vector2(_rng.randf_range(-3.0, 3.0), _rng.randf_range(-3.0, 3.0))
				spawn_pos = Collide.push_out(spawn_pos, 0.5, _level_cfg["walls"], float(_level_cfg["arena_half"]))
				var to_player: Vector2 = player_pos - spawn_pos
				var init_yaw: float = atan2(-to_player.x, -to_player.y) if to_player.length() > 0.01 else 0.0
				enemies.append({
					"id": _next_id,
					"type": _find_enemy_type_index("Schatten"),
					"pos": spawn_pos,
					"hp": 80,
					"cd": 0.0,
					"stealth_active": false,
					"stealth_timer": 2.0,
					"is_boss_minion": true,
					"yaw": init_yaw
				})
				_next_id += 1
		boss["pos"] = _nav.step_toward(boss["pos"], target_pos)
		boss["pos"] += (target_pos - boss["pos"]).normalized() * speed * delta
	else:
		if boss_phase_timer <= 0.0:
			boss_phase_timer = float(phase_cfg.get("duration", 3.0))
			events.append({"t": "boss_void_beam", "from": boss["pos"], "to": player_pos, "width": phase_cfg.get("width", 4.0)})
			var beam_dir: Vector2 = (target_pos - boss["pos"]).normalized()
			var perp: Vector2 = Vector2(-beam_dir.y, beam_dir.x)
			for i in range(5):
				var offset: float = (i - 2) * float(phase_cfg.get("width", 4.0)) / 4.0
				var check_pos: Vector2 = boss["pos"] + beam_dir * 10.0 + perp * offset
				if check_pos.distance_to(player_pos) < float(phase_cfg.get("width", 4.0)) / 2.0 + 0.5:
					_hurt_player(int(phase_cfg.get("damage_per_sec", 50)) * 0.1, boss["pos"])
		boss["pos"] = _nav.step_toward(boss["pos"], target_pos)
		boss["pos"] += (target_pos - boss["pos"]).normalized() * speed * delta

func _find_enemy_type_index(name: String) -> int:
	for i in range(_level_cfg["enemy_types"].size()):
		if _level_cfg["enemy_types"][i]["name"] == name:
			return i
	return 0

func _check_wave_progress(delta: float) -> void:
	if boss_active:
		return
	
	var kills_per_wave: int = int(_level_cfg["kills_per_wave"])
	if _kills_this_wave >= kills_per_wave:
		wave += 1
		_kills_this_wave = 0
		_wave_timer = 0.0
		events.append({"t": "wave", "n": wave})
		
		if wave > int(_level_cfg["waves"]) and not _boss_spawned:
			_spawn_boss()
			_boss_spawned = true
		elif wave <= int(_level_cfg["waves"]):
			perk_choices = Perks.pick(cfg["perks"], 3, _rng)

func _spawn_boss() -> void:
	var boss_cfg: Dictionary = _level_cfg["boss"]
	boss = {
		"id": _next_id,
		"name": boss_cfg["name"],
		"hp": boss_cfg["hp"],
		"max_hp": boss_cfg["hp"],
		"pos": _spawner.point(_level_cfg["spawns"]),
		"speed": boss_cfg["speed"],
		"radius": boss_cfg["radius"],
		"height": boss_cfg["height"],
		"damage": boss_cfg["damage"],
		"color": boss_cfg["color"],
		"phase": 0
	}
	_next_id += 1
	boss_active = true
	boss_phase = 0
	boss_phase_timer = float(boss_cfg["phases"][0].get("telegraph", 1.5))
	events.append({"t": "boss_spawn", "name": boss_cfg["name"], "max_hp": boss_cfg["hp"]})

func _check_harvester() -> void:
	if harvester_hp <= 0.0:
		status = "lost"

func _check_level_complete(delta: float) -> void:
	if level_transition_timer > 0.0:
		level_transition_timer -= delta
		if level_transition_timer <= 0.0:
			_load_next_level()
		return
	
	if level < 2 and kills_in_level >= int(_level_cfg["kills_to_win"]) and not boss_active:
		level += 1
		level_transition_timer = 2.0
		wave = 1
		_kills_this_wave = 0
		kills_in_level = 0
		_boss_spawned = false
		events.append({"t": "level_complete", "level": level})
		
		enemies.clear()
		projectiles.clear()

func _load_next_level() -> void:
	var level_cfg: Dictionary = cfg["levels"][level]
	_level_cfg = level_cfg
	
	_nav = Nav.new(float(level_cfg["arena_half"]), 1.0, level_cfg["walls"], 0.6)
	
	var spawn_interval: float = level_cfg.get("spawn_interval", 1.5)
	var spawn_interval_min: float = level_cfg.get("spawn_interval_min", 0.5)
	var spawn_shrink: float = level_cfg.get("spawn_shrink", 0.93)
	_spawner = Spawner.new(123 + level * 100, spawn_interval, spawn_interval_min, spawn_shrink)
	
	harvester_max_hp = float(level_cfg["harvester_hp"])
	harvester_hp = harvester_max_hp
	
	wave = 1
	_kills_this_wave = 0
	_boss_spawned = false
	boss_active = false
	boss_phase = 0
	boss_phase_timer = 0.0
	_spawn_telegraphs.clear()
	_combo_count = 0
	_combo_timer = 0.0
	
	events.append({"t": "level_start", "level": level + 1, "name": level_cfg["name"]})
	
	perk_choices = Perks.pick(cfg["perks"], 3, _rng)

func _spawn_enemies(delta: float) -> void:
	if boss_active or level_transition_timer > 0.0:
		return
	
	var max_alive: int = int(_level_cfg.get("max_alive", 12))
	if enemies.size() >= max_alive:
		return
	
	for i in range(_spawn_telegraphs.size() - 1, -1, -1):
		var tel: Dictionary = _spawn_telegraphs[i]
		tel["timer"] -= delta
		if tel["timer"] <= 0.0:
			events.append({"t": "spawn_telegraph", "pos": tel["pos"]})
			var etype: Dictionary = tel["etype"]
			var to_player: Vector2 = player_pos - tel["pos"]
			var init_yaw: float = atan2(-to_player.x, -to_player.y) if to_player.length() > 0.01 else 0.0
			enemies.append({
				"id": _next_id,
				"type": tel["type_index"],
				"pos": tel["pos"],
				"hp": tel["hp"],
				"cd": float(etype.get("attack_interval", 1.0)),
				"stealth_active": false,
				"stealth_timer": float(etype.get("stealth_duration", 2.0)),
				"teleport_timer": float(etype.get("teleport_interval", 5.0)),
				"is_boss_minion": false,
				"yaw": init_yaw
			})
			_next_id += 1
			_spawn_telegraphs.remove_at(i)
	
	if _spawner.due(delta, enemies.size(), max_alive, wave):
		var spawn_pos: Vector2 = _spawner.point(_level_cfg["spawns"])
		var etype: Dictionary = _spawner.pick_type(_level_cfg["enemy_types"], wave)
		var type_index: int = _find_enemy_type_index(etype["name"])
		
		var hp: int = int(etype["hp"])
		if wave > 1:
			hp = int(hp * (1.0 + (wave - 1) * 0.1))
		
		_spawn_telegraphs.append({
			"pos": spawn_pos,
			"timer": 0.8,
			"type_index": type_index,
			"hp": hp,
			"etype": etype
		})