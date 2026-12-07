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


func _init(config: Dictionary) -> void:
	cfg = config
	stats = {"damage": float(cfg["damage"]), "fire_interval": float(cfg["fire_interval"]),
		"player_speed": float(cfg["player_speed"]), "hp_max": float(cfg["player_hp"]), "range": float(cfg["range"])}
	hp = float(stats["hp_max"])
	_spawner = Spawner.new(1, float(cfg["spawn_interval"]), float(cfg["spawn_interval_min"]))
	_nav = Nav.new(float(cfg["arena_half"]), 1.0, cfg["walls"], 0.7)


func forward() -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))


func right() -> Vector2:
	return Vector2(cos(yaw), -sin(yaw))


func choose_perk(index: int) -> void:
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
	if events.size() > 200:
		events = events.slice(events.size() - 100)
	if hp <= 0.0:
		hp = 0.0
		status = "lost"
	elif score >= int(cfg["kills_to_win"]):
		status = "won"


func _move_player(delta: float) -> void:
	var input := move.limit_length(1.0)
	var speed := float(stats["player_speed"]) * (float(cfg["sprint_factor"]) if sprint else 1.0)
	player_pos += (right() * input.x + forward() * input.y) * speed * delta
	player_pos = Collide.push_out(player_pos, float(cfg["player_radius"]), cfg["walls"], float(cfg["arena_half"]))


func _spawn() -> void:
	var type := _spawner.pick_type(cfg["enemy_types"], wave)
	enemies.append({"id": _next_id, "type": cfg["enemy_types"].find(type), "pos": _spawner.point(cfg["spawns"]),
		"hp": float(type["hp"]), "cd": 0.0, "wp": Vector2.ZERO, "wp_t": 0.0})
	_next_id += 1


func _move_enemies(delta: float) -> void:
	var bonus := 1.0 + float(cfg["wave_speed_bonus"]) * (wave - 1)
	for e in enemies:
		var type: Dictionary = cfg["enemy_types"][e["type"]]
		var radius := float(type["radius"])
		var reach := radius + float(cfg["player_radius"]) + 0.15
		var to_player: Vector2 = player_pos - e["pos"]
		var dist := to_player.length()
		if dist > reach:
			var goal: Vector2 = player_pos
			if not type.has("fly"):
				e["wp_t"] = float(e["wp_t"]) - delta
				if e["wp_t"] <= 0.0:
					e["wp"] = _nav.step_toward(e["pos"], player_pos)
					e["wp_t"] = 0.3
				goal = e["wp"]
			var dir: Vector2 = (goal - e["pos"]).normalized()
			e["pos"] += dir * minf(float(type["speed"]) * bonus * delta, dist - reach)
			if not type.has("fly"):
				e["pos"] = Collide.push_out(e["pos"], radius, cfg["walls"], float(cfg["arena_half"]))
		e["cd"] = maxf(0.0, float(e["cd"]) - delta)
		if dist <= reach + 0.1 and float(e["cd"]) <= 0.0:
			e["cd"] = float(cfg["enemy_hit_interval"])
			hp -= float(type["damage"])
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


func _shoot() -> void:
	var circles: Array = []
	for e: Dictionary in enemies:
		circles.append({"pos": e["pos"], "radius": cfg["enemy_types"][e["type"]]["radius"]})
	var hit := Collide.ray_cast(player_pos, forward(), cfg["walls"], circles, float(stats["range"]))
	events.append({"t": "shot", "from": player_pos, "to": player_pos + forward() * float(hit["t"]), "hit": hit["index"] >= 0})
	var index: int = hit["index"]
	if index < 0:
		return
	var e: Dictionary = enemies[index]
	e["hp"] = float(e["hp"]) - float(stats["damage"])
	events.append({"t": "hit", "id": e["id"], "pos": e["pos"], "dmg": int(stats["damage"])})
	if float(e["hp"]) <= 0.0:
		events.append({"t": "kill", "id": e["id"], "pos": e["pos"], "type": e["type"]})
		enemies.remove_at(index)
		score += 1
		var new_wave := 1 + score / int(cfg["kills_per_wave"])
		if new_wave != wave:
			wave = new_wave
			events.append({"t": "wave", "n": wave})
			perk_choices = Perks.pick(cfg["perks"], 3, _spawner.rng)
