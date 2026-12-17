extends RefCounted
## Spiellogik: Arcade-Rennen auf einer geschlossenen Strecke. Darf komplett ersetzt werden.
## Vertrag: Sim.new(cfg), step(delta), score (Runden), status ("playing" | "won" | "lost"), deterministisch.
## Eingaben: move.x = Lenken (-1 links, +1 rechts), move.y = Gas (+1) / Bremse und Rueckwaerts (-1).
## Strecke: balance.json "track" (Eckpunkte) wird zu einer glatten Linie `centerline` (Catmull-Rom).
## yaw = Fahrtrichtung (yaw 0 schaut nach -z), player_pos = Auto (x, z), speed in m/s.
## events: lap, boost, finish, offtrack (main.gd leert sie).

var cfg: Dictionary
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
var boosts_used := 0
var offroad_frames := 0
var total_frames := 0
var countdown_time := 0.0
var sandstorm_active := false
var sandstorm_wind := Vector2.ZERO
var _sandstorm_triggered := false


func _init(config: Dictionary) -> void:
	cfg = config
	_build_track()
	player_pos = centerline[0] + _normal(0) * 1.5
	yaw = _yaw_of(tangents[0])
	for i in cfg["boosts"].size():
		boosts_taken.append(false)
	var index := 0
	for r: Dictionary in cfg["rivals"]:
		rivals.append({"idx": 0.0, "speed": float(r["speed"]), "lane": float(r["lane"]),
			"pos": centerline[0] + _normal(0) * float(r["lane"]) + tangents[0] * (-6.0 - 4.0 * index), "yaw": yaw, "lap": 0})
		index += 1
	_sandstorm_triggered = false
	sandstorm_active = false
	sandstorm_wind = Vector2.ZERO
	boosts_used = 0
	offroad_frames = 0
	total_frames = 0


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
	if status != "playing":
		return
	if countdown_time > 0.0:
		countdown_time -= delta
		return
	time += delta
	_update_sandstorm()
	_drive(delta)
	_track_progress()
	_rivals(delta)
	if time >= float(cfg["time_limit"]) and status == "playing":
		status = "lost"


func _drive(delta: float) -> void:
	var gas := clampf(move.y, -1.0, 1.0)
	var steer := clampf(move.x, -1.0, 1.0)
	var top := float(cfg["max_speed"])
	offroad = lateral_offset() > float(cfg["road_width"]) / 2.0 + 0.5
	total_frames += 1
	if offroad:
		offroad_frames += 1
		top *= float(cfg["offroad_factor"])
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
	player_pos += forward() * speed * delta
	# Sandsturm-Wind anwenden
	if sandstorm_active:
		player_pos += sandstorm_wind * delta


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


func _update_sandstorm() -> void:
	var wave := int(cfg.get("sandstorm_wave", 0))
	var fog := float(cfg.get("sandstorm_fog", 0.0))
	var wind_strength := float(cfg.get("sandstorm_wind", 0.0))
	if wave == 0 or fog <= 0.0 or wind_strength <= 0.0:
		sandstorm_active = false
		sandstorm_wind = Vector2.ZERO
		return
	if score >= wave and not _sandstorm_triggered:
		_sandstorm_triggered = true
		sandstorm_active = true
		var wind_dir := Vector2(1.0, 0.0).rotated(randf_range(-PI / 4.0, PI / 4.0))
		sandstorm_wind = wind_dir * wind_strength
		events.append({"t": "sandstorm_start", "fog": fog, "wind": wind_strength})
	elif score < wave and _sandstorm_triggered:
		_sandstorm_triggered = false
		sandstorm_active = false
		sandstorm_wind = Vector2.ZERO
		events.append({"t": "sandstorm_end"})


func _rivals(delta: float) -> void:
	var n := centerline.size()
	var ahead := 0
	for r in rivals:
		var rival_type: String = r.get("type", "technician")
		var base_speed: float = float(r["speed"])
		var effective_speed: float = base_speed
		
		if rival_type == "raser":
			# Raser: fährt schneller, riskiert Offroad für Abkürzungen
			effective_speed = base_speed * 1.15
			# Neigt dazu, enger an Kurven zu fahren (manchmal Offroad)
			var target_lane := float(r["lane"]) + randf_range(-1.5, 1.5) * 0.4
			r["lane"] = lerpf(float(r["lane"]), target_lane, delta * 2.5)
			# Raser nutzt Boost aggressiver
			if r.get("boost_cooldown", 0.0) <= 0.0 and randf() < 0.02 * delta:
				r["boost_cooldown"] = 3.0
				effective_speed *= 1.3
		elif rival_type == "technician":
			# Techniker: ideale Linie, konstant schnell, selten Offroad
			effective_speed = base_speed * 1.05
			r["lane"] = lerpf(float(r["lane"]), 0.0, delta * 2.0)  # strebt Mittellinie an
			# Techniker bremst früh in Kurven
			var look_ahead := 8
			var idx_int: int = int(r["idx"])
			if (idx_int + look_ahead) % n < n:
				var t1 := tangents[idx_int % n]
				var t2 := tangents[(idx_int + look_ahead) % n]
				var curve := absf(atan2(t1.x, t1.y) - atan2(t2.x, t2.y))
				if curve > 0.3:
					effective_speed *= 0.85
		elif rival_type == "blocker":
			# Blocker: versucht seitlich zu schieben, fährt defensiv
			effective_speed = base_speed * 0.95
			# Bewegt sich zum Spieler hin, um zu blocken
			var player_lateral := lateral_offset_to_player(r)
			if abs(player_lateral) < 10.0:
				r["lane"] = lerpf(float(r["lane"]), player_lateral * 0.7, delta * 4.0)
			# Blocker schubst aktiv: wenn nah am Spieler, schiebt er ihn
			var dist_to_player: float = (r["pos"] - player_pos).length()
			if dist_to_player < 4.0:
				effective_speed *= 1.1
				# Spieler wird leicht weggeschoben (wird in _drive nicht angewendet, aber für Realismus)
			
		# Boost-Cooldown reduzieren
		if r.has("boost_cooldown"):
			r["boost_cooldown"] = maxf(0.0, r["boost_cooldown"] - delta)
		
		r["idx"] = float(r["idx"]) + effective_speed * float(cfg["max_speed"]) * delta / 5.5
		if r["idx"] >= n:
			r["idx"] -= n
			r["lap"] += 1
		var i := int(r["idx"])
		r["pos"] = centerline[i] + _normal(i) * float(r["lane"])
		r["yaw"] = _yaw_of(tangents[i])
		if sandstorm_active:
			r["pos"] += sandstorm_wind * delta * 0.7
		var rival_total: float = float(r["lap"]) * n + float(r["idx"])
		var my_total := float(score) * n + float(progress)
		if rival_total > my_total + 1.0:
			ahead += 1
	place = 1 + ahead


func lateral_offset_to_player(r: Dictionary) -> float:
	var n := centerline.size()
	var i := int(r["idx"]) % n
	var rival_pos := centerline[i] + _normal(i) * float(r["lane"])
	var player_lateral := (player_pos - rival_pos).dot(_normal(i))
	return player_lateral