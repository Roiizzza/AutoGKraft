extends RefCounted
## Spiellogik: Canyon-Rally mit Drift-Boost-Mechanik, 3 Etappen, Rivalen, Hazards, Pickups.
## Vertrag: Sim.new(cfg), step(delta), score (Runden), status ("playing" | "won" | "lost"), deterministisch.
## Eingaben: move.x = Lenken (-1 links, +1 rechts), move.y = Gas (+1) / Bremse (-1), sprint = Drift gedrückt.

class_name Sim

const Steer = preload("res://kit/steer.gd")

var cfg: Dictionary
var status := "playing"
var score := 0
var time := 0.0
var player_pos := Vector2.ZERO
var yaw := 0.0
var speed := 0.0
var move := Vector2.ZERO
var sprint := false
var centerline := PackedVector2Array()
var tangents := PackedVector2Array()
var progress := 0
var checkpoint_ok := false
var boost_left := 0.0
var offroad := false
var rivals: Array[Dictionary] = []
var place := 1
var prev_place := 1
var events: Array[Dictionary] = []
var boosts_taken: Array[bool] = []

# Drift
var drift_active := false
var drift_angle := 0.0
var drift_score := 0
var total_drift := 0
var last_drift_points := 0

# Lap time tracking
var lap_start_time := 0.0
var last_lap_time := 0.0

# Ghost (Bestzeit-Aufzeichnung)
var ghost_recording: Array[Dictionary] = []
var ghost_data: Array[Dictionary] = []
var ghost_active := false

# Offroad / Upgrades
var offroad_factor: float = 0.45
var max_speed_mult: float = 1.0
var boost_time_mult: float = 1.0
var offroad_immunity := 0.0
var slip_timer := 0.0
var base_drag: float = 0.35

# Vehicle
var vehicle_idx := 0
var track: Dictionary

static func _yaw_of(t: Vector2) -> float:
	return atan2(-t.x, -t.y)


func _normal(i: int) -> Vector2:
	var t := tangents[i]
	return Vector2(-t.y, t.x)


func _pt(pts: Array, i: int) -> Vector2:
	var p: Array = pts[posmod(i, pts.size())]
	return Vector2(float(p[0]), float(p[1]))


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


func _init(config: Dictionary) -> void:
	cfg = config
	
	# Track-Daten aus aktuellem Track holen
	var track: Dictionary = cfg["tracks"][cfg["current_track"]]
	
	# Save laden
	var save := preload("res://kit/save.gd")
	
	# Upgrades laden
	var upg_tires: int = save.read("upg_tires", 0)
	var upg_engine: int = save.read("upg_engine", 0)
	var upg_turbo: int = save.read("upg_turbo", 0)
	vehicle_idx = save.read("vehicle", 0)
	
	var vehicle: Dictionary = cfg["vehicles"][vehicle_idx]
	max_speed_mult = float(vehicle["max_speed_mult"])
	
	if upg_tires > 0:
		offroad_factor = cfg["upgrades"]["tires"][upg_tires - 1]["offroad_factor"]
	else:
		offroad_factor = float(track["offroad_factor"])
	
	if upg_engine > 0:
		max_speed_mult *= cfg["upgrades"]["engine"][upg_engine - 1]["max_speed_mult"]
	
	if upg_turbo > 0:
		boost_time_mult = cfg["upgrades"]["turbo"][upg_turbo - 1]["boost_time_mult"]
	else:
		boost_time_mult = float(vehicle["boost_time_mult"])
	
	base_drag = float(track["drag"])
	
	# Track bauen
	var pts: Array = track["track"]
	var n := pts.size()
	var steps := int(track["subdivide"])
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
	
	player_pos = centerline[0] + _normal(0) * 1.5
	yaw = _yaw_of(tangents[0])
	lap_start_time = 0.0
	last_lap_time = 0.0
	
	for i in track["boost_gates"].size():
		boosts_taken.append(false)
	
	var index := 0
	for r: Dictionary in track["rivals"]:
		rivals.append({"idx": 0.0, "speed": float(r["speed"]), "lane": float(r["lane"]),
			"pos": centerline[0] + _normal(0) * float(r["lane"]) + tangents[0] * (-6.0 - 4.0 * index), "yaw": yaw, "lap": 0,
			"boost_user": bool(r.get("boost_user", false)), "boost_left": 0.0})
		index += 1
	
	# Ghost laden
	var track_idx: int = int(cfg["current_track"])
	var ghost_json: String = save.read("ghost_%d" % track_idx, "")
	if ghost_json != "":
		var ghost_arr: Array = JSON.parse_string(ghost_json)
		if ghost_arr != null:
			ghost_data.assign(ghost_arr)
			ghost_active = true
			# Ghost als Rivale hinzufügen
			rivals.append({"idx": 0.0, "speed": 1.0, "lane": 0.0,
				"pos": centerline[0] + _normal(0) * 0.0 + tangents[0] * (-6.0 - 4.0 * index), "yaw": yaw, "lap": 0,
				"boost_user": false, "boost_left": 0.0, "ghost": true, "ghost_time": 0.0})
	
	# Track für spätere Zugriffe speichern
	self.track = track


func forward() -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))


func right() -> Vector2:
	return Vector2(cos(yaw), -sin(yaw))


func lateral_offset() -> float:
	return player_pos.distance_to(centerline[progress])


func step(delta: float) -> void:
	if status != "playing":
		return
	time += delta
	
	# Ghost-Aufzeichnung: Fortschritt und Yaw speichern
	if not ghost_active:
		ghost_recording.append({"t": time, "progress": progress, "yaw": yaw})
	
	_drive(delta)
	_hazards(delta)
	_pickups(delta)
	_track_progress()
	_rivals(delta)
	if time >= float(track["time_limit"]) and status == "playing":
		status = "lost"


func _drive(delta: float) -> void:
	var gas := clampf(move.y, -1.0, 1.0)
	var steer := clampf(move.x, -1.0, 1.0)
	
	var vehicle: Dictionary = cfg["vehicles"][vehicle_idx]
	var turn_rate: float = float(track["turn_rate"]) * float(vehicle["turn_rate_mult"])
	var top := float(track["max_speed"]) * max_speed_mult
	
	# Offroad prüfen
	offroad = lateral_offset() > float(track["road_width"]) / 2.0 + 0.5
	var current_drag := base_drag
	
	if offroad:
		if offroad_immunity > 0.0:
			offroad_immunity -= delta
		else:
			top *= offroad_factor
			current_drag *= 1.5
	
	if slip_timer > 0.0:
		slip_timer -= delta
		current_drag *= 2.0
	
	# Boost
	if boost_left > 0.0:
		boost_left -= delta
		top = float(track["boost_speed"]) * max_speed_mult
		speed = move_toward(speed, top, 60.0 * delta)
	elif gas > 0.0:
		speed += float(track["accel"]) * gas * delta * (1.0 - clampf(speed / (top * 1.1), 0.0, 1.0))
	elif gas < 0.0:
		speed -= float(track["brake"]) * -gas * delta
	
	speed -= speed * current_drag * delta
	if speed > top:
		speed = move_toward(speed, top, 25.0 * delta)
	speed = clampf(speed, -8.0, 45.0)
	
	# Drift-Logik
	var vel_dir: Vector2 = forward() if speed > 0.1 else Vector2.ZERO
	var ideal_yaw := atan2(-vel_dir.x, -vel_dir.y) if vel_dir != Vector2.ZERO else yaw
	var drift_diff := wrapf(yaw - ideal_yaw, -PI, PI)
	
	if absf(steer) > 0.2 and sprint and speed > 8.0:
		if not drift_active:
			drift_active = true
			drift_angle = 0.0
			drift_score = 0
			events.append({"t": "drift_start"})
		drift_angle += absf(drift_diff) * delta * 2.0
	else:
		if drift_active:
			drift_active = false
			last_drift_points = int(absf(drift_angle) * speed * 10.0)
			total_drift += last_drift_points
			drift_score = last_drift_points
			var boost_gain: float = min(float(drift_score) * 0.02, float(track["boost_time"]) * boost_time_mult)
			boost_left += boost_gain
			events.append({"t": "drift_end", "points": last_drift_points, "boost_gain": boost_gain})
	
	# Lenkung
	var grip := clampf(absf(speed) / 8.0, 0.0, 1.0)
	var drift_mult := 1.0
	if drift_active:
		drift_mult = 1.5
	yaw -= steer * turn_rate * grip * signf(speed) * delta * drift_mult * (1.0 - clampf(speed / 90.0, 0.0, 0.4))
	
	player_pos += forward() * speed * delta


func _hazards(delta: float) -> void:
	for h: Dictionary in track["hazards"]:
		var hx: float = float(h["x"])
		var hz: float = float(h["z"])
		var hr: float = float(h["r"])
		var dist := player_pos.distance_to(Vector2(hx, hz))
		if dist < hr:
			slip_timer = 1.5
			events.append({"t": "slip"})
			break


func _pickups(delta: float) -> void:
	for p: Dictionary in track["pickups"]:
		if p.get("taken_at", 0.0) > 0.0:
			if time - p["taken_at"] > 20.0:
				p["taken_at"] = 0.0
			continue
		var px: float = float(p["x"])
		var pz: float = float(p["z"])
		var dist := player_pos.distance_to(Vector2(px, pz))
		if dist < 1.5:
			p["taken_at"] = time
			offroad_immunity = 5.0
			events.append({"t": "repair"})
			break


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
	
	# Start/Ziel
	if before > n - 12 and progress < 12 and checkpoint_ok:
		score += 1
		checkpoint_ok = false
		var lap_time: float = time - lap_start_time
		last_lap_time = lap_time
		lap_start_time = time
		events.append({"t": "lap", "n": score, "lap_time": lap_time})
		if score >= int(track["laps"]):
			events.append({"t": "finish"})
			status = "won"
	
	# Boost-Gates
	for b in track["boost_gates"].size():
		var bi: int = track["boost_gates"][b]
		if abs(progress - bi) <= 1 and boost_left <= 0.0 and not boosts_taken[b]:
			boosts_taken[b] = true
			boost_left = float(track["boost_time"]) * boost_time_mult
			events.append({"t": "boost", "gate": b})
	
	# Boost-Gates nach Runde zurücksetzen
	if before > n - 12 and progress < 12:
		for b in boosts_taken.size():
			boosts_taken[b] = false


func _rivals(delta: float) -> void:
	var n := centerline.size()
	var ahead := 0
	
	# Rivalen-Positionen sammeln für Separation
	var rival_positions: Array[Vector2] = []
	for r in rivals:
		if not bool(r.get("ghost", false)):
			rival_positions.append(r["pos"])
	
	# Spieler-Rivalen Separation: Spieler wird leicht weggeschoben
	var player_sep: Vector2 = Steer.separate(player_pos, rival_positions, 2.5)
	if player_sep.length() > 0.01:
		player_pos += player_sep * delta * 5.0
		events.append({"t": "bump"})
	
	for r in rivals:
		if bool(r.get("ghost", false)):
			# Ghost: folgt aufgezeichneter Linie basierend auf ghost_time
			r["ghost_time"] += delta
			var target_time: float = r["ghost_time"]
			var prev_idx: int = 0
			var next_idx: int = ghost_data.size() - 1
			
			# Nächsten und vorherigen Aufnahmepunkt finden
			for i in range(ghost_data.size()):
				var pt: Dictionary = ghost_data[i]
				if float(pt["t"]) >= target_time:
					next_idx = i
					if i > 0:
						prev_idx = i - 1
					break
			
			var prev: Dictionary = ghost_data[prev_idx]
			var next: Dictionary = ghost_data[next_idx]
			var t_prev: float = float(prev["t"])
			var t_next: float = float(next["t"])
			
			var interp: float = 0.0
			if t_next > t_prev:
				interp = (target_time - t_prev) / (t_next - t_prev)
			interp = clampf(interp, 0.0, 1.0)
			
			var prog_prev: int = int(prev["progress"])
			var prog_next: int = int(next["progress"])
			var yaw_prev: float = float(prev["yaw"])
			var yaw_next: float = float(next["yaw"])
			
			# Progress interpolieren (mit Rundenerkennung)
			var prog_diff: float = float(prog_next - prog_prev)
			if prog_diff < -n * 0.5:
				prog_diff += n
			elif prog_diff > n * 0.5:
				prog_diff -= n
			var prog_interp: float = float(prog_prev) + prog_diff * interp
			r["idx"] = posmod(int(prog_interp), n)
			
			# Yaw interpolieren
			var yaw_diff: float = wrapf(yaw_next - yaw_prev, -PI, PI)
			r["yaw"] = yaw_prev + yaw_diff * interp
			
			var i := int(r["idx"])
			r["pos"] = centerline[i] + _normal(i) * float(r["lane"])
			
			# Ghost nicht in Platzierung einbeziehen
			continue
		
		var idx: float = float(r["idx"]) + float(r["speed"]) * float(track["max_speed"]) * delta / 5.5
		r["idx"] = idx
		if r["idx"] >= n:
			r["idx"] -= n
			r["lap"] += 1
		var i := int(r["idx"])
		
		# Separation: Rivalen schieben sich gegenseitig
		var sep: Vector2 = Steer.separate(r["pos"], rival_positions, 2.5)
		var lane_offset: float = sep.dot(_normal(i))
		var new_lane: float = float(r["lane"]) + lane_offset * 3.0 * delta
		new_lane = clampf(new_lane, -float(track["road_width"]) * 0.45, float(track["road_width"]) * 0.45)
		r["lane"] = new_lane
		
		r["pos"] = centerline[i] + _normal(i) * new_lane
		r["yaw"] = _yaw_of(tangents[i])
		
		# Rival Boost-Logik
		if bool(r["boost_user"]) and float(r["boost_left"]) <= 0.0:
			# Nächstes Boost-Gate suchen
			for b in track["boost_gates"].size():
				var bi: int = track["boost_gates"][b]
				var dist_to_gate := (bi - i + n) % n
				if dist_to_gate < 30 and dist_to_gate > 5:
					r["boost_left"] = float(track["boost_time"]) * 1.0
					break
		
		if float(r["boost_left"]) > 0.0:
			r["boost_left"] -= delta
		
		var rival_total: float = float(r["lap"]) * n + float(r["idx"])
		var my_total := float(score) * n + float(progress)
		if rival_total > my_total + 1.0:
			ahead += 1
	
	place = 1 + ahead

	# Overtake detection
	if place != prev_place:
		var diff := prev_place - place
		events.append({"t": "overtake", "diff": diff, "new_place": place})
		prev_place = place


# Save-Zugriff (wird von main.gd injiziert)
var Save: Object

func _get_save() -> Object:
	if Save == null:
		Save = preload("res://kit/save.gd")
	return Save


func _get_cfg() -> Dictionary:
	return cfg


func save_ghost() -> void:
	if ghost_recording.size() > 10:
		var track_idx: int = int(cfg["current_track"])
		var save := _get_save()
		var json_str: String = JSON.stringify(ghost_recording)
		save.store("ghost_%d" % track_idx, json_str)
		ghost_data = ghost_recording.duplicate()
		ghost_active = true