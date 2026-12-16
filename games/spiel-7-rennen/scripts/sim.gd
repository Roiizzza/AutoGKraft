extends RefCounted
## Spiellogik: Arcade-Rennen auf einer geschlossenen Strecke. Darf komplett ersetzt werden.
## Vertrag: Sim.new(cfg), step(delta), score (Runden), status ("playing" | "won" | "lost"), deterministisch.
## Eingaben: move.x = Lenken (-1 links, +1 rechts), move.y = Gas (+1) / Bremse und Rueckwaerts (-1).
## Strecke: balance.json "track" (Eckpunkte) wird zu einer glatten Linie `centerline` (Catmull-Rom).
## yaw = Fahrtrichtung (yaw 0 schaut nach -z), player_pos = Auto (x, z), speed in m/s.
## events: lap, boost, finish, offtrack (main.gd leert sie).

const Save = preload("res://kit/save.gd")

var cfg: Dictionary
var track_index: int = 0
var status := "playing"
var score := 0 # geschaffte Runden
var time := 0.0
var player_pos := Vector2.ZERO
var yaw := 0.0
var speed := 0.0
var move := Vector2.ZERO
var sprint := false
var centerline := PackedVector2Array()
var tangents := PackedVector2Array()
var progress := 0 # Index auf der Linie
var checkpoint_ok := false # Streckenhaelfte erreicht (gegen Abkuerzen)
var boost_left := 0.0
var offroad := false
var rivals: Array[Dictionary] = []
var place := 1
var events: Array[Dictionary] = []
var boosts_taken: Array[bool] = []
var paused := false
var wind_gust_timer := 0.0
var wind_active := false
var wind_force := Vector2.ZERO
var jump_timer := 0.0
var jump_active := false
var jump_offset_y := 0.0
var upgrades: Dictionary = {"reifen": 0, "motor": 0, "federung": 0}
var offroad_time: float = 0.0
var boosts_used: int = 0


func _init(config: Dictionary, track_index: int = 0) -> void:
	var tracks: Array = config["tracks"]
	self.track_index = track_index
	cfg = tracks[track_index].duplicate()
	
	var save_upgrades: Dictionary = Save.read("upgrades", {"reifen": 0, "motor": 0, "federung": 0})
	upgrades = save_upgrades
	
	if upgrades["reifen"] == 1:
		cfg["offroad_factor"] = min(float(cfg["offroad_factor"]) + 0.15, 0.7)
	if upgrades["motor"] == 1:
		cfg["max_speed"] = float(cfg["max_speed"]) * 1.15
		cfg["boost_speed"] = float(cfg["boost_speed"]) * 1.15
	if upgrades["federung"] == 1:
		cfg["turn_rate"] = float(cfg["turn_rate"]) * 1.2
		cfg["drag"] = float(cfg["drag"]) * 0.9
	
	_build_track()
	player_pos = centerline[0] + _normal(0) * 1.5
	yaw = _yaw_of(tangents[0])
	for i in cfg["boosts"].size():
		boosts_taken.append(false)
	var index := 0
	for r: Dictionary in cfg["rivals"]:
		var speed_val: float = float(r["speed_factor"]) * float(cfg["max_speed"])
		rivals.append({"idx": 0.0, "speed": speed_val, "lane": float(r["lane_offset"]),
			"pos": centerline[0] + _normal(0) * float(r["lane_offset"]) + tangents[0] * (-6.0 - 4.0 * index), "yaw": yaw, "lap": 0})
		index += 1
	wind_gust_timer = 15.0
	wind_active = false
	wind_force = Vector2.ZERO
	jump_timer = 0.0
	jump_active = false
	jump_offset_y = 0.0
	offroad_time = 0.0
	boosts_used = 0


static func _yaw_of(t: Vector2) -> float:
	return atan2(-t.x, -t.y)


func _normal(i: int) -> Vector2:
	var t := tangents[i]
	return Vector2(-t.y, t.x)


func _build_track() -> void:
	var pts: Array = cfg["track"]
	var n := pts.size()
	var steps := int(cfg["subdivide"])
	for i in n:
		var p0 := _pt(pts, i - 1)
		var p1 := _pt(pts, i)
		var p2 := _pt(pts, i + 1)
		var p3 := _pt(pts, i + 2)
		for s in steps:
			var t := float(s) / steps
			centerline.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t))
	for i in centerline.size():
		tangents.append((centerline[(i + 1) % centerline.size()] - centerline[i]).normalized())


func _pt(pts: Array, i: int) -> Vector2:
	var p: Array = pts[posmod(i, pts.size())]
	return Vector2(float(p[0]), float(p[1]))


func forward() -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))


func right() -> Vector2:
	return Vector2(cos(yaw), -sin(yaw))


## Abstand des Autos von der Streckenmitte (immer >= 0).
func lateral_offset() -> float:
	return player_pos.distance_to(centerline[progress])


func step(delta: float) -> void:
	if status != "playing" or paused:
		return
	time += delta
	_wind_gusts(delta)
	_jumps(delta)
	_drive(delta)
	_track_progress()
	_rivals(delta)
	if time >= float(cfg["time_limit"]) and status == "playing":
		status = "lost"


func _wind_gusts(delta: float) -> void:
	if not bool(cfg["wind_gusts"]):
		wind_active = false
		wind_force = Vector2.ZERO
		return
	wind_gust_timer -= delta
	if wind_active:
		wind_gust_timer -= delta
		if wind_gust_timer <= 0.0:
			wind_active = false
			wind_force = Vector2.ZERO
			wind_gust_timer = 15.0
	else:
		if wind_gust_timer <= 0.0:
			wind_active = true
			wind_gust_timer = 1.0
			var rng := RandomNumberGenerator.new()
			rng.seed = int(time * 1000) + track_index
			var angle := rng.randf_range(0.0, TAU)
			wind_force = Vector2(cos(angle), sin(angle)) * 12.0

func _jumps(delta: float) -> void:
	var jumps: Array = cfg["jumps"]
	if jumps.is_empty():
		jump_active = false
		jump_offset_y = 0.0
		return
	var n: int = centerline.size()
	for j in jumps:
		var ji: int = int(j)
		var dist: int = absi(progress - ji)
		if dist > n / 2:
			dist = n - dist
		if dist <= 2 and not jump_active:
			jump_active = true
			jump_timer = 0.8
			break
	if jump_active:
		jump_timer -= delta
		jump_offset_y = 0.5 * sin(PI * (0.8 - jump_timer) / 0.8)
		if jump_timer <= 0.0:
			jump_active = false
			jump_offset_y = 0.0
	else:
		jump_offset_y = 0.0

func _drive(delta: float) -> void:
	var gas := clampf(move.y, -1.0, 1.0)
	var steer := clampf(move.x, -1.0, 1.0)
	var top := float(cfg["max_speed"])
	offroad = lateral_offset() > float(cfg["road_width"]) / 2.0 + 0.5
	if offroad:
		top *= float(cfg["offroad_factor"])
		offroad_time += delta
	if boost_left > 0.0:
		boost_left -= delta
		top = float(cfg["boost_speed"])
		speed = move_toward(speed, top, 60.0 * delta)
	elif gas > 0.0:
		speed += float(cfg["accel"]) * gas * delta * (1.0 - clampf(speed / (top * 1.1), 0.0, 1.0))
	elif gas < 0.0:
		speed -= float(cfg["brake"]) * -gas * delta
	speed -= speed * float(cfg["drag"]) * delta
	if speed > top:
		speed = move_toward(speed, top, 25.0 * delta)
	speed = clampf(speed, -8.0, 45.0)
	var grip := clampf(absf(speed) / 8.0, 0.0, 1.0)
	yaw -= steer * float(cfg["turn_rate"]) * grip * signf(speed) * delta * (1.0 - clampf(speed / 90.0, 0.0, 0.4))
	if wind_active:
		var right_dir := right()
		player_pos += right_dir * wind_force.x * delta
		player_pos += forward() * wind_force.y * delta
	player_pos += forward() * speed * delta


func _track_progress() -> void:
	var n := centerline.size()
	var best := progress
	var best_d := INF
	for k in range(-6, 13):
		var i := posmod(progress + k, n)
		var d := player_pos.distance_squared_to(centerline[i])
		if d < best_d:
			best_d = d
			best = i
	var before := progress
	progress = best
	if progress > n / 2 and progress < n - 8:
		checkpoint_ok = true
	# Start/Ziel: von den letzten Punkten zurueck an den Anfang.
	if before > n - 12 and progress < 12 and checkpoint_ok:
		score += 1
		checkpoint_ok = false
		events.append({"t": "lap", "n": score})
		if score >= int(cfg["laps"]):
			events.append({"t": "finish"})
			status = "won"
	for b in cfg["boosts"].size():
		var bi: int = cfg["boosts"][b]
		if absi(progress - bi) <= 1 and boost_left <= 0.0 and not boosts_taken[b]:
			boosts_taken[b] = true
			boost_left = float(cfg["boost_time"])
			boosts_used += 1
			events.append({"t": "boost"})
	# Boost-Felder sind nach einer Runde wieder frei.
	if before > n - 12 and progress < 12:
		for b in boosts_taken.size():
			boosts_taken[b] = false


func _rivals(delta: float) -> void:
	var n := centerline.size()
	var ahead := 0
	for r in rivals:
		r["idx"] = float(r["idx"]) + float(r["speed"]) * delta / 5.5
		if r["idx"] >= n:
			r["idx"] -= n
			r["lap"] += 1
		var i := int(r["idx"])
		r["pos"] = centerline[i] + _normal(i) * float(r["lane"])
		r["yaw"] = _yaw_of(tangents[i])
		var rival_total: float = float(r["lap"]) * n + float(r["idx"])
		var my_total := float(score) * n + float(progress)
		if rival_total > my_total + 1.0:
			ahead += 1
	place = 1 + ahead
