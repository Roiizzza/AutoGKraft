extends RefCounted
## Spiellogik: Arena-Schuetze mit Gegnertypen, Wellen und Verbesserungen. Darf komplett ersetzt werden.
## Die Sim ist die Wahrheit, main.gd zeigt sie nur in 3D. Alles passiert auf dem Boden (x, z),
## yaw=0 schaut nach -z. Hoehe und Blickneigung sind reine Darstellung.
## Vertrag (von tests/run_tests.gd genutzt): Sim.new(cfg), step(delta), score,
## status ("playing" | "won" | "lost"). Deterministisch (fester Seed).
## Eingaben (setzen main.gd und bot.gd): move (x rechts, y vorwaerts), yaw, fire, sprint.
## events: Liste fuer Ton und Effekte (shot, hit, kill, hurt, wave), main.gd leert sie nach dem Lesen.
## Zwischen den Wellen bietet die Sim Verbesserungen an: perk_choices ist dann nicht leer und die Zeit
## steht, bis choose_perk(index) aufgerufen wird.

const Collide = preload("res://kit/collide.gd")
const Nav = preload("res://kit/nav.gd")
const Spawner = preload("res://kit/spawner.gd")
const Perks = preload("res://kit/perks.gd")

var cfg: Dictionary
var stats: Dictionary # aenderbare Werte (Perks wirken hier)
var status := "playing"
var score := 0 # Gesamtabschuesse
var level_score := 0 # Abschuesse im aktuellen Level
var time := 0.0
var hp: float
var player_pos := Vector2.ZERO
var yaw := 0.0
var move := Vector2.ZERO
var fire := false
var sprint := false
var wave := 1
var enemies: Array[Dictionary] = []
var events: Array[Dictionary] = []
var perk_choices: Array = []
var level_index := 0
var boss_spawned := false
var boss_defeated := false

var _spawner: Spawner
var _nav: Nav
var _fire_cd := 0.0
var _next_id := 1
var _level_cfg: Dictionary


func _init(config: Dictionary) -> void:
	cfg = config
	_level_cfg = cfg["levels"][level_index]
	stats = {
		"damage": float(cfg["damage"]),
		"fire_interval": float(cfg["fire_interval"]),
		"player_speed": float(cfg["player_speed"]),
		"hp_max": float(cfg["player_hp"]),
		"range": float(cfg["range"]),
		"pierce": int(cfg["pierce"]),
		"regen": float(cfg["regen"])
	}
	hp = float(stats["hp_max"])
	level_score = 0
	_spawner = Spawner.new(1, float(_level_cfg["spawn_interval"]), float(cfg["spawn_interval_min"]))
	_nav = Nav.new(float(_level_cfg["arena_half"]), 1.0, _level_cfg["walls"], 0.7)


func forward() -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))


func right() -> Vector2:
	return Vector2(cos(yaw), -sin(yaw))


func _get_level_cfg() -> Dictionary:
	return cfg["levels"][level_index]


func choose_perk(index: int) -> void:
	if index < 0 or index >= perk_choices.size():
		return
	var perk: Dictionary = perk_choices[index]
	Perks.apply(stats, perk)
	if perk["stat"] == "hp_max":
		hp += float(perk["add"])
	events.append({"t": "perk", "name": perk["name"]})
	perk_choices = []
	status = "playing"


func step(delta: float) -> void:
	if status != "playing" or not perk_choices.is_empty():
		return
	time += delta
	_move_player(delta)
	_fire_cd = maxf(0.0, _fire_cd - delta)
	if fire and _fire_cd <= 0.0:
		_fire_cd = float(stats["fire_interval"])
		_shoot()
	
	var lvl = _get_level_cfg()
	if _spawner.due(delta, enemies.size(), int(lvl["max_alive"]), wave):
		_spawn()
	_move_enemies(delta)
	
	# Regeneration
	if stats["regen"] > 0.0:
		hp = minf(stats["hp_max"], hp + stats["regen"] * delta)
	
	if events.size() > 200:
		events = events.slice(events.size() - 100)
	if hp <= 0.0:
		hp = 0.0
		status = "lost"
	elif score >= int(cfg["kills_to_win"]):
		status = "won"
	elif boss_spawned:
		if boss_defeated:
			if level_index < 2:
				# Level up
				level_index += 1
				wave = 1
				level_score = 0
				enemies.clear()
				boss_spawned = false
				boss_defeated = false
				_spawner = Spawner.new(1, float(_get_level_cfg()["spawn_interval"]), float(cfg["spawn_interval_min"]))
				_nav = Nav.new(float(_get_level_cfg()["arena_half"]), 1.0, _get_level_cfg()["walls"], 0.7)
				events.append({"t": "level_up", "level": level_index})
			else:
				status = "won"


func _move_player(delta: float) -> void:
	var input := move.limit_length(1.0)
	var speed := float(stats["player_speed"]) * (float(cfg["sprint_factor"]) if sprint else 1.0)
	player_pos += (right() * input.x + forward() * input.y) * speed * delta
	var lvl = _get_level_cfg()
	player_pos = Collide.push_out(player_pos, float(cfg["player_radius"]), lvl["walls"], float(lvl["arena_half"]))


func _spawn() -> void:
	var lvl = _get_level_cfg()
	var type := _spawner.pick_type(cfg["enemy_types"], wave)
	
	# Boss spawn logic
	if type["name"] == "Boss: Kristall-Wächter":
		if boss_spawned:
			return
		boss_spawned = true
	
	enemies.append({
		"id": _next_id,
		"type": cfg["enemy_types"].find(type),
		"pos": _spawner.point(lvl["spawns"]),
		"hp": float(type["hp"]),
		"cd": 0.0,
		"wp": Vector2.ZERO,
		"wp_t": 0.0,
		"phase": 0,
		"phase_t": 0.0
	})
	_next_id += 1
	
	# Spawn boss when level_score reaches boss_at (per level)
	if level_score >= int(cfg["boss_at"]) and not boss_spawned:
		_spawn_boss(lvl)


func _spawn_boss(lvl: Dictionary) -> void:
	var boss_type: int = -1
	for i in range(cfg["enemy_types"].size()):
		if cfg["enemy_types"][i]["name"] == "Boss: Kristall-Wächter":
			boss_type = i
			break
	if boss_type < 0:
		return
	boss_spawned = true
	enemies.append({
		"id": _next_id,
		"type": boss_type,
		"pos": _spawner.point(lvl["spawns"]),
		"hp": float(cfg["enemy_types"][boss_type]["hp"]),
		"cd": 0.0,
		"wp": Vector2.ZERO,
		"wp_t": 0.0,
		"phase": 0,
		"phase_t": 0.0
	})
	_next_id += 1
	events.append({"t": "boss_spawn"})


func _move_enemies(delta: float) -> void:
	var bonus := 1.0 + float(cfg["wave_speed_bonus"]) * (wave - 1)
	var lvl = _get_level_cfg()
	
	for e in enemies:
		var type: Dictionary = cfg["enemy_types"][e["type"]]
		var radius := float(type["radius"])
		var reach := radius + float(cfg["player_radius"]) + 0.15
		var to_player: Vector2 = player_pos - e["pos"]
		var dist := to_player.length()
		
		# Boss behavior
		if type["name"] == "Boss: Kristall-Wächter":
			_move_boss(e, type, delta, bonus, to_player, dist, reach, lvl)
			continue
		
		if dist > reach:
			var goal: Vector2 = player_pos
			var behavior: String = type.get("behavior", "seek")
			
			if behavior == "fly":
				goal = player_pos
			elif behavior == "strafe":
				# Strafe at distance 6-8
				var strafe_dist := 7.0
				if dist > strafe_dist + 1.0:
					goal = player_pos
				else:
					# Circle around player
					var angle := atan2(to_player.x, to_player.y)
					goal = player_pos + Vector2(sin(angle), cos(angle)) * strafe_dist
			else:
				# seek (default)
				if not type.has("fly"):
					e["wp_t"] = float(e["wp_t"]) - delta
					if e["wp_t"] <= 0.0:
						e["wp"] = _nav.step_toward(e["pos"], player_pos)
						e["wp_t"] = 0.3
					goal = e["wp"]
			
			var dir: Vector2 = (goal - e["pos"]).normalized()
			var move_dist := minf(float(type["speed"]) * bonus * delta, dist - reach)
			e["pos"] += dir * move_dist
			
			if not type.has("fly"):
				e["pos"] = Collide.push_out(e["pos"], radius, lvl["walls"], float(lvl["arena_half"]))
		
		e["cd"] = maxf(0.0, float(e["cd"]) - delta)
		if dist <= reach + 0.1 and float(e["cd"]) <= 0.0:
			e["cd"] = float(cfg["enemy_hit_interval"])
			hp -= float(type["damage"])
			events.append({"t": "hurt", "pos": e["pos"]})
	
	# Gegner schieben sich auseinander
	for i in enemies.size():
		for j in range(i + 1, enemies.size()):
			var gap: Vector2 = enemies[j]["pos"] - enemies[i]["pos"]
			var d := gap.length()
			var min_d: float = float(cfg["enemy_types"][enemies[i]["type"]]["radius"]) + float(cfg["enemy_types"][enemies[j]["type"]]["radius"])
			if d < min_d and d > 0.001:
				var push := gap / d * (min_d - d) * 0.5
				enemies[i]["pos"] -= push
				enemies[j]["pos"] += push


func _move_boss(e: Dictionary, type: Dictionary, delta: float, bonus: float, to_player: Vector2, dist: float, reach: float, lvl: Dictionary) -> void:
	e["phase_t"] = float(e["phase_t"]) + delta
	
	if e["phase"] == 0:
		# Phase 0: Rammen (seek) for 30 seconds
		if e["phase_t"] >= 30.0:
			e["phase"] = 1
			e["phase_t"] = 0.0
			events.append({"t": "boss_phase", "phase": 1})
		
		if dist > reach:
			var dir: Vector2 = to_player.normalized()
			e["pos"] += dir * minf(float(type["speed"]) * bonus * delta, dist - reach)
	
	if e["phase"] == 1:
		# Phase 1: Strafe + Schuss alle 2s
		var strafe_dist := 8.0
		var angle := atan2(to_player.x, to_player.y)
		var goal := player_pos + Vector2(sin(angle), cos(angle)) * strafe_dist
		
		if dist > strafe_dist + 1.0:
			goal = player_pos
		
		var dir: Vector2 = (goal - e["pos"]).normalized()
		var boss_radius: float = float(type["radius"])
		e["pos"] += dir * minf(float(type["speed"]) * bonus * delta * 0.8, maxf(dist, 0.1))
		e["pos"] = Collide.push_out(e["pos"], boss_radius, lvl["walls"], float(lvl["arena_half"]))
		
		# Boss shot every 2 seconds
		if e["phase_t"] >= 2.0:
			e["phase_t"] = 0.0
			_boss_shoot(e, type)

	e["cd"] = maxf(0.0, float(e["cd"]) - delta)
	if dist <= reach + 0.1 and float(e["cd"]) <= 0.0:
		e["cd"] = float(cfg["enemy_hit_interval"])
		hp -= float(type["damage"])
		events.append({"t": "hurt", "pos": e["pos"]})


func _boss_shoot(e: Dictionary, type: Dictionary) -> void:
	# Raycast from boss to player
	var circles: Array = [{"pos": player_pos, "radius": float(cfg["player_radius"])}]
	var hit := Collide.ray_cast(e["pos"], (player_pos - e["pos"]).normalized(), _get_level_cfg()["walls"], circles, float(type["radius"]) + 50.0)
	if hit["index"] >= 0:
		hp -= float(type["damage"])
		events.append({"t": "boss_shot", "from": e["pos"], "to": player_pos, "hit": true})
		events.append({"t": "hurt", "pos": player_pos})
	else:
		events.append({"t": "boss_shot", "from": e["pos"], "to": player_pos + (player_pos - e["pos"]).normalized() * 50.0, "hit": false})


func _shoot() -> void:
	var pierce_count := int(stats["pierce"])
	var hits_done := 0
	var from_pos := player_pos
	var dir := forward()
	var lvl = _get_level_cfg()
	
	while hits_done <= pierce_count:
		var circles: Array = []
		for e: Dictionary in enemies:
			circles.append({"pos": e["pos"], "radius": cfg["enemy_types"][e["type"]]["radius"]})
		
		var hit := Collide.ray_cast(from_pos, dir, lvl["walls"], circles, float(stats["range"]))
		var hit_pos := from_pos + dir * float(hit["t"])
		events.append({"t": "shot", "from": from_pos, "to": hit_pos, "hit": hit["index"] >= 0})
		
		var index: int = hit["index"]
		if index < 0:
			break
		
		var e: Dictionary = enemies[index]
		e["hp"] = float(e["hp"]) - float(stats["damage"])
		events.append({"t": "hit", "id": e["id"], "pos": e["pos"], "dmg": int(stats["damage"])})
		
		if float(e["hp"]) <= 0.0:
			var killed_type: int = e["type"]
			events.append({"t": "kill", "id": e["id"], "pos": e["pos"], "type": e["type"]})
			enemies.remove_at(index)
			score += 1
			level_score += 1
			
			# Check if boss was defeated
			if cfg["enemy_types"][killed_type]["name"] == "Boss: Kristall-Wächter":
				boss_defeated = true
				events.append({"t": "boss_defeated"})
			
			# Check for perk choice every 10 kills (but not at 50+)
			if level_score % int(cfg["kills_per_wave"]) == 0 and level_score < int(cfg["kills_to_win"]):
				perk_choices = Perks.pick(cfg["perks"], 3, _spawner.rng)
				break
			
			# Check for wave change
			var new_wave := 1 + level_score / int(cfg["kills_per_wave"])
			if new_wave != wave:
				wave = new_wave
				events.append({"t": "wave", "n": wave})
		else:
			# Pierce: continue raycast from hit position
			from_pos = hit_pos
			hits_done += 1
			if hits_done > pierce_count:
				break


func _level_up() -> void:
	if level_index < 2:
		level_index += 1
		wave = 1
		level_score = 0
		enemies.clear()
		boss_spawned = false
		boss_defeated = false
		_spawner = Spawner.new(1, float(_get_level_cfg()["spawn_interval"]), float(cfg["spawn_interval_min"]))
		_nav = Nav.new(float(_get_level_cfg()["arena_half"]), 1.0, _get_level_cfg()["walls"], 0.7)
		events.append({"t": "level_up", "level": level_index})