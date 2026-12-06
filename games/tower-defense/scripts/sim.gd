extends RefCounted
## Reine Spiellogik ohne Grafik. Deterministisch, damit Bots und Tests sie nutzen koennen.
## Vertrag (von tests/run_tests.gd genutzt): Sim.new(cfg), build(spot, type), upgrade(spot),
## start_wave(), step(delta), gold, lives, wave, status, towers, enemies.

var cfg: Dictionary
var gold: int
var lives: int
var wave := 0
var status := "building" # building | wave | won | lost
var towers := {} # spot index -> {type, level, cooldown}
var enemies: Array = [] # {type, hp, max_hp, dist}
var shots: Array = [] # {from, to, ttl}, nur fuer die Darstellung

var _queue: Array = []
var _spawn_timer := 0.0
var _path: Array = []
var _path_length := 0.0


func _init(config: Dictionary) -> void:
	cfg = config
	gold = int(cfg["start_gold"])
	lives = int(cfg["lives"])
	for p in cfg["path"]:
		_path.append(Vector2(p[0], p[1]))
	for i in range(1, _path.size()):
		_path_length += _path[i - 1].distance_to(_path[i])


func spot_position(spot: int) -> Vector2:
	var p: Array = cfg["spots"][spot]
	return Vector2(p[0], p[1])


func position_at(dist: float) -> Vector2:
	var left := dist
	for i in range(1, _path.size()):
		var seg: float = _path[i - 1].distance_to(_path[i])
		if left <= seg:
			return _path[i - 1].move_toward(_path[i], left)
		left -= seg
	return _path[_path.size() - 1]


func build(spot: int, type: String) -> bool:
	if status == "won" or status == "lost":
		return false
	if spot < 0 or spot >= cfg["spots"].size() or towers.has(spot) or not cfg["towers"].has(type):
		return false
	var cost := int(cfg["towers"][type]["cost"])
	if gold < cost:
		return false
	gold -= cost
	towers[spot] = {"type": type, "level": 1, "cooldown": 0.0}
	return true


func upgrade_cost(spot: int) -> int:
	if not towers.has(spot):
		return -1
	var t: Dictionary = towers[spot]
	var def: Dictionary = cfg["towers"][t["type"]]
	if t["level"] >= int(def["max_level"]):
		return -1
	return int(def["upgrade_cost"]) * int(t["level"])


func upgrade(spot: int) -> bool:
	if status == "won" or status == "lost":
		return false
	var cost := upgrade_cost(spot)
	if cost < 0 or gold < cost:
		return false
	gold -= cost
	towers[spot]["level"] += 1
	return true


func start_wave() -> bool:
	if status != "building" or wave >= cfg["waves"].size():
		return false
	var spawn: Array = cfg["waves"][wave]["spawn"]
	_queue.clear()
	for i in range(0, spawn.size(), 2):
		for n in int(spawn[i + 1]):
			_queue.append(spawn[i])
	wave += 1
	_spawn_timer = 0.0
	status = "wave"
	return true


func step(delta: float) -> void:
	for s in shots:
		s["ttl"] -= delta
	shots = shots.filter(func(s): return s["ttl"] > 0.0)
	if status != "wave":
		return
	_spawn(delta)
	_move(delta)
	_fire(delta)
	_cleanup()


func _spawn(delta: float) -> void:
	_spawn_timer -= delta
	if _queue.is_empty() or _spawn_timer > 0.0:
		return
	var type: String = _queue.pop_front()
	var hp: float = float(cfg["enemies"][type]["hp"]) * (1.0 + float(cfg["hp_growth_per_wave"]) * (wave - 1))
	enemies.append({"type": type, "hp": hp, "max_hp": hp, "dist": 0.0})
	_spawn_timer = float(cfg["waves"][wave - 1]["interval"])


func _move(delta: float) -> void:
	for e in enemies:
		e["dist"] += float(cfg["enemies"][e["type"]]["speed"]) * delta


func _fire(delta: float) -> void:
	for spot in towers:
		var t: Dictionary = towers[spot]
		t["cooldown"] -= delta
		if t["cooldown"] > 0.0:
			continue
		var def: Dictionary = cfg["towers"][t["type"]]
		var origin := spot_position(spot)
		var target = null
		for e in enemies:
			if e["hp"] <= 0.0 or e["dist"] >= _path_length:
				continue
			if origin.distance_to(position_at(e["dist"])) > float(def["range"]):
				continue
			if target == null or e["dist"] > target["dist"]:
				target = e
		if target == null:
			continue
		var damage: float = float(def["damage"]) * (1.0 + 0.7 * (t["level"] - 1))
		var hit := position_at(target["dist"])
		if float(def["splash"]) > 0.0:
			for e in enemies:
				if position_at(e["dist"]).distance_to(hit) <= float(def["splash"]):
					e["hp"] -= damage
		else:
			target["hp"] -= damage
		t["cooldown"] = float(def["cooldown"])
		shots.append({"from": origin, "to": hit, "ttl": 0.08})


func _cleanup() -> void:
	var alive: Array = []
	for e in enemies:
		if e["hp"] <= 0.0:
			gold += int(cfg["enemies"][e["type"]]["reward"])
		elif e["dist"] >= _path_length:
			lives -= 1
		else:
			alive.append(e)
	enemies = alive
	if lives <= 0:
		lives = 0
		status = "lost"
	elif enemies.is_empty() and _queue.is_empty():
		status = "won" if wave >= cfg["waves"].size() else "building"
