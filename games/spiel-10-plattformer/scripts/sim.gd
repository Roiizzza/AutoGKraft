extends RefCounted
## Spiellogik: 3D-Huepfspiel. Plattformen, Muenzen, Leben, Ziel. Darf komplett ersetzt werden.
## Vertrag: Sim.new(cfg), step(delta), score (Muenzen), status ("playing" | "won" | "lost"), deterministisch.
## Eingaben: move (x rechts, y vor), yaw, sprint, jump_request (true = jetzt springen; die Sim setzt es zurueck).
## Plattform-Arten (balance.json "kind"): static, slide (pendelt in z), lift (hebt und senkt sich),
## falling (faellt nach fall_delay Sekunden, kommt nach fall_reset zurueck). "y" = Hoehe der Oberflaeche.
## events: land, jump, coin, fall, respawn, goal (main.gd leert sie).

var cfg: Dictionary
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
var standing := -1 # Index der Plattform unter den Fuessen
var last_standing := 0 # zuletzt betretene Plattform (auch in der Luft gueltig)
var checkpoint := 0
var coins_taken: Array[bool] = []
var events: Array[Dictionary] = []

var _coyote := 0.0
var _offsets: Array[Vector3] = [] # aktuelle Verschiebung je Plattform
var _fall_timer: Array[float] = []
var _fall_state: Array[int] = [] # 0 fest, 1 wackelt, 2 faellt, 3 weg


func _init(config: Dictionary) -> void:
	cfg = config
	lives = int(cfg["lives"])
	for p in cfg["platforms"]:
		_offsets.append(Vector3.ZERO)
		_fall_timer.append(0.0)
		_fall_state.append(0)
	for c in cfg["coins"]:
		coins_taken.append(false)
	_respawn()


func forward() -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))


func right() -> Vector2:
	return Vector2(cos(yaw), -sin(yaw))


## Mitte und Oberflaeche einer Plattform jetzt (x, y, z), ohne Verschiebung bei "weg".
func platform_pos(i: int) -> Vector3:
	var p: Dictionary = cfg["platforms"][i]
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
	# Mitfahren auf bewegten Plattformen.
	if standing >= 0 and on_ground:
		var carry := _offsets[standing] - before[standing]
		player_pos += Vector2(carry.x, carry.z)
		player_y += carry.y
	_move_player(delta)
	_collect()
	var goal: Dictionary = cfg["goal"]
	if Vector3(player_pos.x - float(goal["x"]), player_y - float(goal["y"]), player_pos.y - float(goal["z"])).length() < 1.6:
		if score >= int(cfg["coins_needed"]):
			events.append({"t": "goal"})
			status = "won"
	if player_y < float(cfg["kill_y"]):
		lives -= 1
		events.append({"t": "fall"})
		if lives <= 0:
			status = "lost"
		else:
			_respawn()
	if time >= float(cfg["time_limit"]) and status == "playing":
		status = "lost"
	if events.size() > 200:
		events = events.slice(events.size() - 100)


func _update_platforms(delta: float) -> void:
	var plats: Array = cfg["platforms"]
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


func _move_player(delta: float) -> void:
	var input := move.limit_length(1.0)
	var speed := float(cfg["player_speed"]) * (float(cfg["sprint_factor"]) if sprint else 1.0)
	player_pos += (right() * input.x + forward() * input.y) * speed * delta
	# Springen (mit kurzer Nachfrist nach dem Verlassen der Kante).
	_coyote = float(cfg["coyote_time"]) if on_ground else maxf(0.0, _coyote - delta)
	if jump_request:
		jump_request = false
		if _coyote > 0.0:
			vy = float(cfg["jump_speed"])
			on_ground = false
			_coyote = 0.0
			events.append({"t": "jump"})
	var old_y := player_y
	vy -= float(cfg["gravity"]) * delta
	player_y += vy * delta
	var was_grounded := on_ground
	on_ground = false
	standing = -1
	if vy <= 0.0:
		var best := -INF
		for i in cfg["platforms"].size():
			var top := _top_at(i, player_pos)
			# Landet nur, wer von oben kommt (Fuesse waren zuletzt ueber der Flaeche).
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
			if cfg["platforms"][standing].get("checkpoint", false):
				checkpoint = standing


## Oberflaeche der Plattform i an dieser Stelle, sonst -INF.
func _top_at(i: int, p: Vector2) -> float:
	if _fall_state[i] == 3:
		return -INF
	var plat: Dictionary = cfg["platforms"][i]
	var c := platform_pos(i)
	var r := float(cfg["player_radius"]) * 0.6
	if absf(p.x - c.x) <= float(plat["w"]) / 2.0 + r and absf(p.y - c.z) <= float(plat["d"]) / 2.0 + r:
		return c.y
	return -INF


## Gibt es an dieser Stelle (fast) auf Fusshoehe Boden? Fuer Kanten-Erkennung im Bot.
func supported_at(p: Vector2) -> bool:
	for i in cfg["platforms"].size():
		var top := _top_at(i, p)
		if top > -INF and absf(top - player_y) < 0.6:
			return true
	return false


func _collect() -> void:
	for i in cfg["coins"].size():
		if coins_taken[i]:
			continue
		var c: Dictionary = cfg["coins"][i]
		var d := Vector3(player_pos.x - float(c["x"]), player_y + 0.5 - float(c["y"]), player_pos.y - float(c["z"]))
		if d.length() < 1.1:
			coins_taken[i] = true
			score += 1
			events.append({"t": "coin", "i": i})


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
