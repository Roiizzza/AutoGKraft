extends RefCounted
## Spiellogik der Vorlage: fallende Punkte auffangen. Darf komplett ersetzt werden.
## Vertrag (von tests/run_tests.gd genutzt): Sim.new(cfg), step(delta), score,
## status ("playing" | "won" | "lost"). Ohne Zufall mit unbekanntem Seed.

var cfg: Dictionary
var status := "playing"
var score := 0
var lives: int
var player_x := 360.0
var target_x := 360.0
var items: Array = [] # Vector2

var _timer := 0.0
var _rng := RandomNumberGenerator.new()


func _init(config: Dictionary) -> void:
	cfg = config
	lives = int(cfg["lives"])
	_rng.seed = 1


func step(delta: float) -> void:
	if status != "playing":
		return
	_timer -= delta
	if _timer <= 0.0:
		items.append(Vector2(_rng.randf_range(80.0, 640.0), 0.0))
		_timer = float(cfg["spawn_interval"])
	player_x = move_toward(player_x, target_x, float(cfg["player_speed"]) * delta)
	var left: Array = []
	for item: Vector2 in items:
		item.y += float(cfg["fall_speed"]) * delta
		if item.y < 1100.0:
			left.append(item)
		elif absf(item.x - player_x) <= float(cfg["player_width"]) / 2.0:
			score += 1
		else:
			lives -= 1
	items = left
	if score >= int(cfg["goal"]):
		status = "won"
	elif lives <= 0:
		status = "lost"
