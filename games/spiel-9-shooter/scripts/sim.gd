extends RefCounted
## Spiellogik: Hafen der Verlorenen – Arena-Shooter mit 5 Gegnertypen, Boss, Perks (pierce, shock), Schwierigkeit.
## Sim ist die Wahrheit, main.gd zeigt sie nur in 3D. Alles passiert auf dem Boden (x, z),
## yaw=0 schaut nach -z. Hoehe und Blickneigung sind reine Darstellung.
## Vertrag: Sim.new(cfg), step(delta), score, status ("playing" | "won" | "lost"). Deterministisch (fester Seed).
## Eingaben (setzen main.gd und bot.gd): move (x rechts, y vorwaerts), yaw, fire, sprint.
## events: Liste fuer Ton und Effekte (shot, hit, kill, hurt, wave, perk, boss_shot, boss_phase, shock), main.gd leert sie nach dem Lesen.
## Zwischen den Wellen bietet die Sim Verbesserungen an: perk_choices ist dann nicht leer und die Zeit steht, bis choose_perk(index) aufgerufen wird.

const Collide = preload("res://kit/collide.gd")
const Nav = preload("res://kit/nav.gd")
const Spawner = preload("res://kit/spawner.gd")
const Perks = preload("res://kit/perks.gd")
const Steer = preload("res://kit/steer.gd")
const Save = preload("res://kit/save.gd")

var cfg: Dictionary
var stats: Dictionary # aenderbare Werte (Perks wirken hier)
var status := "playing"
var score := 0 # Abschuesse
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

var _spawner: Spawner
var _nav: Nav
var _fire_cd := 0.0
var _next_id := 1
var boss_active := false
var boss_hp_max: float = 0.0
var difficulty: int = 2 # 1=Leicht, 2=Normal, 3=Schwer
var _prev_wave: int = 1
var _rerolls_left: int = 1


func _init(config: Dictionary) -> void:
	cfg = config
	var diff_mult: Dictionary = cfg["difficulty_multipliers"]["Normal"]
	difficulty = int(Save.read("difficulty", 2))
	match difficulty:
		1: diff_mult = cfg["difficulty_multipliers"]["Leicht"]
		2: diff_mult = cfg["difficulty_multipliers"]["Normal"]
		3: diff_mult = cfg["difficulty_multipliers"]["Schwer"]
	stats = {"damage": float(cfg["damage"]), "fire_interval": float(cfg["fire_interval"]),
		"player_speed": float(cfg["player_speed"]), "hp_max": float(cfg["player_hp"]), "range": float(cfg["range"]),
		"pierce": 0, "shock": 0}
	hp = float(stats["hp_max"])
	_spawner = Spawner.new(1, float(cfg["spawn_interval"]), float(cfg["spawn_interval_min"]))
	_nav = Nav.new(float(cfg["arena_half"]), 1.0, cfg["walls"], 0.7)
	_rerolls_left = 1


func forward() -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))


func right() -> Vector2:
	return Vector2(cos(yaw), -sin(yaw))


func choose_perk(index: int) -> void:
	if index == -1:
		if _rerolls_left <= 0:
			return
		_rerolls_left -= 1
		perk_choices = Perks.pick(cfg["perks"], 3, _spawner.rng)
		return
	if index < 0 or index >= perk_choices.size():
		return
	var perk: Dictionary = perk_choices[index]
	Perks.apply(stats, perk)
	if perk["stat"] == "hp_max":
		hp += float(perk["add"])
	events.append({"t": "perk", "name": perk["name"]})
	perk_choices = []


func step(delta: float) -> void:
	if status != "playing" or not perk_choices.is_empty():
		return
	time += delta
	_move_player(delta)
	_fire_cd = maxf(0.0, _fire_cd - delta)
	if fire and _fire_cd <= 0.0:
		_fire_cd = float(stats["fire_interval"])
		_shoot()
	if _spawner.due(delta, enemies.size(), int(cfg["max_alive"]), wave):
		_spawn()
	_move_enemies(delta)
	if wave == 5 and score >= 35 and not boss_active:
		_spawn_boss()
	if events.size() > 200:
		events = events.slice(events.size() - 100)
	if hp <= 0.0:
		hp = 0.0
		status = "lost"
	elif score >= int(cfg["kills_to_win"]):
		status = "won"
	if int(time * 20) % 200 == 0:
		print("DEBUG: time=%.1f score=%d enemies=%d hp=%.1f status=%s wave=%d fire=%.2f move=(%.2f,%.2f)" % [time, score, enemies.size(), hp, status, wave, _fire_cd, move.x, move.y])


func _move_player(delta: float) -> void:
	var input := move.limit_length(1.0)
	var speed := float(stats["player_speed"]) * (float(cfg["sprint_factor"]) if sprint else 1.0)
	player_pos += (right() * input.x + forward() * input.y) * speed * delta
	player_pos = Collide.push_out(player_pos, float(cfg["player_radius"]), cfg["walls"], float(cfg["arena_half"]))


func _spawn() -> void:
	var type := _spawner.pick_type(cfg["enemy_types"], wave)
	var enemy_hp: float = float(type["hp"])
	var diff_mult: Dictionary = cfg["difficulty_multipliers"]["Normal"]
	match difficulty:
		1: diff_mult = cfg["difficulty_multipliers"]["Leicht"]
		2: diff_mult = cfg["difficulty_multipliers"]["Normal"]
		3: diff_mult = cfg["difficulty_multipliers"]["Schwer"]
	enemy_hp *= float(diff_mult["hp"])
	enemies.append({"id": _next_id, "type": cfg["enemy_types"].find(type), "pos": _spawner.point(cfg["spawns"]),
		"hp": enemy_hp, "cd": 0.0, "wp": Vector2.ZERO, "wp_t": 0.0, "dash_t": 0.0})
	_next_id += 1


func _spawn_boss() -> void:
	var boss_type: Dictionary = cfg["enemy_types"][4] # Hafen-Boss
	var diff_mult: Dictionary = cfg["difficulty_multipliers"]["Normal"]
	match difficulty:
		1: diff_mult = cfg["difficulty_multipliers"]["Leicht"]
		2: diff_mult = cfg["difficulty_multipliers"]["Normal"]
		3: diff_mult = cfg["difficulty_multipliers"]["Schwer"]
	var boss_hp: float = float(boss_type["hp"]) * float(diff_mult["hp"])
	boss_hp_max = boss_hp
	enemies.append({"id": _next_id, "type": 4, "pos": Vector2(0, 0),
		"hp": boss_hp, "cd": 0.0, "wp": Vector2.ZERO, "wp_t": 0.0, "phase_t": 0.0, "phase": "ram", "rage": false})
	_next_id += 1
	boss_active = true
	events.append({"t": "boss_phase", "phase": "ram", "next_phase": "ram"})


func _move_enemies(delta: float) -> void:
	var bonus := 1.0 + float(cfg["wave_speed_bonus"]) * (wave - 1)
	var diff_mult: Dictionary = cfg["difficulty_multipliers"]["Normal"]
	match difficulty:
		1: diff_mult = cfg["difficulty_multipliers"]["Leicht"]
		2: diff_mult = cfg["difficulty_multipliers"]["Normal"]
		3: diff_mult = cfg["difficulty_multipliers"]["Schwer"]
	for e in enemies:
		var type: Dictionary = cfg["enemy_types"][e["type"]]
		var radius := float(type["radius"])
		var reach := radius + float(cfg["player_radius"]) + 0.15
		var to_player: Vector2 = player_pos - e["pos"]
		var dist := to_player.length()
		var is_boss: bool = type.has("boss") and type["boss"] == true
		var speed_mult: float = float(type["speed"]) * bonus
		speed_mult *= float(diff_mult["speed"])
		if is_boss:
			if not e.has("phase_t"):
				e["phase_t"] = 0.0
			if not e.has("phase"):
				e["phase"] = "ram"
			if not e.has("rage"):
				e["rage"] = false
			
			var hp_ratio: float = float(e["hp"]) / boss_hp_max
			if hp_ratio < 0.3 and not bool(e["rage"]):
				e["rage"] = true
				events.append({"t": "boss_rage", "pos": e["pos"]})
			
			var phase_timer_limit: float = 5.0 if bool(e["rage"]) else 8.0
			e["phase_t"] = float(e["phase_t"]) + delta
			if float(e["phase_t"]) >= phase_timer_limit:
				e["phase_t"] = 0.0
				if String(e["phase"]) == "ram":
					e["phase"] = "circle"
					events.append({"t": "boss_phase", "phase": "circle", "next_phase": "circle"})
				else:
					e["phase"] = "ram"
					events.append({"t": "boss_phase", "phase": "ram", "next_phase": "ram"})
			
			if bool(e["rage"]):
				speed_mult *= 1.5
			
			if String(e["phase"]) == "ram":
				speed_mult *= 2.0
				var goal: Vector2 = player_pos
				var dir: Vector2 = (goal - e["pos"]).normalized()
				e["pos"] += dir * minf(speed_mult * delta, dist - reach)
				e["pos"] = Collide.push_out(e["pos"], radius, cfg["walls"], float(cfg["arena_half"]))
			else:
				var angle := time + float(e["id"]) * 0.5
				var circle_pos: Vector2 = player_pos + Vector2(sin(angle) * 8.0, cos(angle) * 8.0)
				var to_circle: Vector2 = circle_pos - e["pos"]
				var dir: Vector2 = to_circle.normalized()
				e["pos"] += dir * minf(speed_mult * delta, to_circle.length())
				e["pos"] = Collide.push_out(e["pos"], radius, cfg["walls"], float(cfg["arena_half"]))
				if float(e["cd"]) <= 0.0:
					e["cd"] = 2.0
					_boss_shoot(e)
		else:
			var stealth_dist: float = float(type.get("stealth", 0.0))
			if stealth_dist > 0.0 and dist > stealth_dist:
				continue
			if dist > reach:
				var goal: Vector2 = player_pos
				if not type.has("fly"):
					e["wp_t"] = float(e["wp_t"]) - delta
					if e["wp_t"] <= 0.0:
						e["wp"] = _nav.step_toward(e["pos"], player_pos)
						e["wp_t"] = 0.3
					goal = e["wp"]
				var dir: Vector2 = (goal - e["pos"]).normalized()
				var type_name: String = String(type["name"])
				if type_name == "Hafen-Wächter":
					e["dash_t"] = float(e["dash_t"]) - delta
					if e["dash_t"] <= 0.0:
						speed_mult *= 3.0
						e["dash_t"] = 3.4
					elif e["dash_t"] > 3.0:
						pass
				e["pos"] += dir * minf(speed_mult * delta, dist - reach)
				if not type.has("fly"):
					e["pos"] = Collide.push_out(e["pos"], radius, cfg["walls"], float(cfg["arena_half"]))
		e["cd"] = maxf(0.0, float(e["cd"]) - delta)
		if dist <= reach + 0.1 and float(e["cd"]) <= 0.0:
			e["cd"] = float(cfg["enemy_hit_interval"])
			var dmg: float = float(type["damage"]) * float(diff_mult["damage"])
			hp -= dmg
			events.append({"t": "hurt", "pos": e["pos"]})
	# Gegner schieben sich auseinander, damit sie keinen Klumpen bilden.
	for i in enemies.size():
		for j in range(i + 1, enemies.size()):
			var gap: Vector2 = enemies[j]["pos"] - enemies[i]["pos"]
			var d := gap.length()
			var min_d: float = float(cfg["enemy_types"][enemies[i]["type"]]["radius"]) + float(cfg["enemy_types"][enemies[j]["type"]]["radius"])
			if d < min_d and d > 0.001:
				var push := gap / d * (min_d - d) * 0.5
				enemies[i]["pos"] -= push
				enemies[j]["pos"] += push


func _boss_shoot(e: Dictionary) -> void:
	var diff_mult: Dictionary = cfg["difficulty_multipliers"]["Normal"]
	match difficulty:
		1: diff_mult = cfg["difficulty_multipliers"]["Leicht"]
		2: diff_mult = cfg["difficulty_multipliers"]["Normal"]
		3: diff_mult = cfg["difficulty_multipliers"]["Schwer"]
	var circles: Array = []
	for other: Dictionary in enemies:
		if other["id"] != e["id"]:
			circles.append({"pos": other["pos"], "radius": cfg["enemy_types"][other["type"]]["radius"]})
	circles.append({"pos": player_pos, "radius": float(cfg["player_radius"])})
	var to_player: Vector2 = player_pos - e["pos"]
	var dir: Vector2 = to_player.normalized()
	var hit := Collide.ray_cast(e["pos"], dir, cfg["walls"], circles, float(cfg["enemy_types"][e["type"]].get("range", 30.0)))
	if hit["index"] >= 0 and hit["index"] == circles.size() - 1:
		hp -= float(cfg["enemy_types"][e["type"]]["damage"]) * float(diff_mult["damage"])
		events.append({"t": "hurt", "pos": e["pos"]})
		events.append({"t": "boss_shot", "from": e["pos"], "to": player_pos})


func _shoot() -> void:
	var pierce_count: int = int(stats["pierce"])
	var circles: Array = []
	for e: Dictionary in enemies:
		circles.append({"pos": e["pos"], "radius": cfg["enemy_types"][e["type"]]["radius"], "id": e["id"]})
	var hit := Collide.ray_cast(player_pos, forward(), cfg["walls"], circles, float(stats["range"]))
	var end_pos: Vector2 = player_pos + forward() * float(hit["t"])
	events.append({"t": "shot", "from": player_pos, "to": end_pos, "hit": hit["index"] >= 0})
	var index: int = hit["index"]
	var pierced: Array[int] = []
	while index >= 0 and index < enemies.size():
		var e: Dictionary = enemies[index]
		var eid: int = e["id"]
		if pierced.has(eid):
			break
		pierced.append(eid)
		e["hp"] = float(e["hp"]) - float(stats["damage"])
		events.append({"t": "hit", "id": eid, "pos": e["pos"], "dmg": int(stats["damage"])})
		if float(e["hp"]) <= 0.0:
			events.append({"t": "kill", "id": eid, "pos": e["pos"], "type": e["type"]})
			if int(stats["shock"]) > 0:
				_apply_shock(e["pos"], eid)
			if index >= 0 and index < enemies.size():
				enemies.remove_at(index)
			score += 1
			var new_wave := 1 + score / int(cfg["kills_per_wave"])
			if new_wave != wave:
				var prev_wave := wave
				wave = new_wave
				_prev_wave = prev_wave
				events.append({"t": "wave", "prev": prev_wave, "next": wave})
				perk_choices = Perks.pick(cfg["perks"], 3, _spawner.rng)
				_rerolls_left = 1
		if pierced.size() > int(stats["pierce"]):
			break
		if index < enemies.size():
			var remaining_circles: Array = []
			for other: Dictionary in enemies:
				if other["id"] != eid:
					remaining_circles.append({"pos": other["pos"], "radius": cfg["enemy_types"][other["type"]]["radius"], "id": other["id"]})
			hit = Collide.ray_cast(e["pos"], forward(), cfg["walls"], remaining_circles, float(stats["range"]) - (e["pos"] - player_pos).length())
			index = hit["index"]
		else:
			break
		end_pos = player_pos + forward() * float(hit["t"])


func _apply_shock(pos: Vector2, killer_id: int) -> void:
	for e: Dictionary in enemies:
		if e["id"] == killer_id:
			continue
		var to_e: Vector2 = e["pos"] - pos
		if to_e.length() <= 3.0:
			e["hp"] = float(e["hp"]) - 15.0
			events.append({"t": "shock", "pos": e["pos"], "id": e["id"]})
			if float(e["hp"]) <= 0.0:
				events.append({"t": "kill", "id": e["id"], "pos": e["pos"], "type": e["type"]})
				enemies.erase(e)
				score += 1
				var new_wave := 1 + score / int(cfg["kills_per_wave"])
				if new_wave != wave:
					var prev_wave := wave
					wave = new_wave
					_prev_wave = prev_wave
					events.append({"t": "wave", "prev": prev_wave, "next": wave})
					perk_choices = Perks.pick(cfg["perks"], 3, _spawner.rng)