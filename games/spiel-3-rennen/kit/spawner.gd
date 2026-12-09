extends RefCounted
## Takt und Auswahl fuer Gegner- oder Gegenstands-Spawns, deterministisch ueber den eigenen Zufall.
## var spawner := Spawner.new(seed, 1.5, 0.5, 0.93)       # Abstand, Mindestabstand, Verkuerzung je Welle
## if spawner.due(delta, alive, max_alive, wave): ... neu spawnen
## spawner.point(cfg["spawns"])  -> Vector2;  spawner.pick_type(cfg["enemy_types"], wave) -> Dictionary
## Typen: {"name", "weight", "from_wave", ...}; ab from_wave kann ein Typ vorkommen.

var rng := RandomNumberGenerator.new()
var interval: float
var min_interval: float
var shrink: float
var _timer := 1.0


func _init(seed_value: int, base_interval: float, minimum: float, shrink_per_wave := 0.93) -> void:
	rng.seed = seed_value
	interval = base_interval
	min_interval = minimum
	shrink = shrink_per_wave


func due(delta: float, alive: int, max_alive: int, wave: int) -> bool:
	_timer -= delta
	if _timer > 0.0 or alive >= max_alive:
		return false
	_timer = maxf(min_interval, interval * pow(shrink, wave - 1))
	return true


func point(points: Array) -> Vector2:
	var p: Array = points[rng.randi() % points.size()]
	return Vector2(float(p[0]), float(p[1]))


func pick_type(types: Array, wave: int) -> Dictionary:
	var total := 0.0
	for t: Dictionary in types:
		if wave >= int(t.get("from_wave", 1)):
			total += float(t.get("weight", 1.0))
	var roll := rng.randf() * total
	for t: Dictionary in types:
		if wave >= int(t.get("from_wave", 1)):
			roll -= float(t.get("weight", 1.0))
			if roll <= 0.0:
				return t
	return types[0]
