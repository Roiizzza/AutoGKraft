extends RefCounted
## Spiellogik: Sternenposten. Deterministisch, keine Nodes.
## Vertrag: Sim.new(cfg), step(delta), status ("playing" | "won" | "lost"), Bot.act(sim).

var cfg: Dictionary
var status := "playing"
var score: int = 0
var money: float = 0.0
var o2: float = 0.0
var energy: float = 0.0
var crew: int = 0
var research: float = 0.0
var time: float = 0.0
var version := 0
var events: Array[Dictionary] = []
var loss_reason: String = ""

var grid: Array = []
var hazard_timer: float = 0.0
var hazard_rng: RandomNumberGenerator
var difficulty: String = "normal"
var unlocked_modules: Array[String] = []
var module_defs: Dictionary
var connections: Array[Dictionary] = []
var connected_cells: Array[Vector2i] = []
var o2_buffer: float = 0.0
var energy_buffer: float = 0.0
var solar_multiplier: float = 1.0
var solar_multiplier_timer: float = 0.0
var energy_multiplier: float = 1.0
var energy_multiplier_timer: float = 0.0
var hazard_warn_timer: float = 0.0
var hazard_warn_type: String = ""
var _milestones_reached: Array[int] = []
var _max_crew: int = 0
var _survived_hazards: int = 0
var _start_seed: int = 0

var o2_rate: float = 0.0
var energy_rate: float = 0.0
var crew_rate: float = 0.0
var research_rate: float = 0.0

func _init(config: Dictionary) -> void:
	cfg = config
	money = float(cfg["money"])
	o2 = float(cfg["o2_start"])
	energy = float(cfg["energy_start"])
	crew = int(cfg["crew_start"])
	research = 0.0
	time = 0.0
	version = 0
	events = []
	loss_reason = ""
	status = "playing"
	
	var n: int = int(cfg["grid"])
	grid = []
	for x in n:
		var column: Array = []
		for z in n:
			column.append("")
		grid.append(column)
	
	difficulty = str(cfg["difficulty"])
	module_defs = cfg["types"]
	unlocked_modules = ["habitat", "solar", "wind", "greenhouse", "storage"]
	
	hazard_rng = RandomNumberGenerator.new()
	_start_seed = int(cfg["hazard_seed"])
	hazard_rng.seed = _start_seed
	hazard_timer = float(hazard_rng.randi_range(int(cfg["hazard_interval_min"]), int(cfg["hazard_interval_max"])))
	hazard_warn_timer = 0.0
	hazard_warn_type = ""
	
	solar_multiplier = 1.0
	solar_multiplier_timer = 0.0
	energy_multiplier = 1.0
	energy_multiplier_timer = 0.0
	
	o2_buffer = 0.0
	energy_buffer = 0.0
	
	_milestones_reached = []
	_max_crew = crew
	_survived_hazards = 0
	
	connections = []
	connected_cells = []
	
	_recompute()

func size() -> int:
	return int(cfg["grid"])

func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < size() and c.y < size()

func type_at(c: Vector2i) -> String:
	return grid[c.x][c.y] if inside(c) else ""

func cost_of(type: String) -> float:
	return float(module_defs[type]["cost"])

func is_unlocked(type: String) -> bool:
	return type in unlocked_modules

func _neighbors(c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if inside(c + d):
			out.append(c + d)
	return out

func _has_connection(c1: Vector2i, c2: Vector2i) -> bool:
	for conn in connections:
		if (conn["a"] == c1 and conn["b"] == c2) or (conn["a"] == c2 and conn["b"] == c1):
			return true
	return false

func _add_connection(c1: Vector2i, c2: Vector2i) -> void:
	if not _has_connection(c1, c2):
		connections.append({"a": c1, "b": c2})

func _remove_connections_for(c: Vector2i) -> void:
	var new_connections: Array[Dictionary] = []
	for conn in connections:
		if conn["a"] != c and conn["b"] != c:
			new_connections.append(conn)
	connections = new_connections

func _recompute_connections() -> void:
	connections = []
	for x in size():
		for z in size():
			var c := Vector2i(x, z)
			var t: String = grid[x][z]
			if t == "":
				continue
			for n in _neighbors(c):
				var nt: String = grid[n.x][n.y]
				if nt != "":
					_add_connection(c, n)

func _bfs_connected() -> void:
	connected_cells = []
	if not inside(Vector2i(0, 0)) or grid[0][0] == "":
		return
	var queue: Array[Vector2i] = [Vector2i(0, 0)]
	var visited: Array[Vector2i] = [Vector2i(0, 0)]
	while queue.size() > 0:
		var current: Vector2i = queue.pop_front()
		connected_cells.append(current)
		for n in _neighbors(current):
			if n in visited:
				continue
			if grid[n.x][n.y] == "":
				continue
			if not _has_connection(current, n):
				continue
			visited.append(n)
			queue.append(n)

func _is_connected(c: Vector2i) -> bool:
	return c in connected_cells

func _has_habitat_near(c: Vector2i) -> bool:
	for x in range(max(0, c.x - 2), min(size(), c.x + 3)):
		for z in range(max(0, c.y - 2), min(size(), c.y + 3)):
			if grid[x][z] == "habitat":
				return true
	return false

func _recompute() -> float:
	_recompute_connections()
	_bfs_connected()
	
	o2_buffer = 0.0
	energy_buffer = 0.0
	var o2_production: float = 0.0
	var energy_production: float = 0.0
	var crew_change: int = 0
	var research_production: float = 0.0
	var income_production: float = 0.0
	
	for x in size():
		for z in size():
			var t: String = grid[x][z]
			if t == "":
				continue
			var def: Dictionary = module_defs[t]
			var c := Vector2i(x, z)
			var connected: bool = _is_connected(c)
			
			if t == "storage":
				o2_buffer += float(def.get("o2_buffer", 0))
				energy_buffer += float(def.get("energy_buffer", 0))
				continue
			
			if not connected:
				continue
			
			if t == "greenhouse" and def.get("needs_habitat_near", false):
				if not _has_habitat_near(c):
					continue
			
			var o2_val: float = float(def.get("o2", 0))
			var energy_val: float = float(def.get("energy", 0))
			var crew_val: int = int(def.get("crew", 0))
			var research_val: float = float(def.get("research", 0))
			var income_val: float = float(def.get("income", 0))
			
			if t == "solar" and def.get("weather_affected", false):
				energy_val *= solar_multiplier
			
			o2_production += o2_val
			energy_production += energy_val
			crew_change += crew_val
			research_production += research_val
			income_production += income_val
	
	var o2_per_crew: float = float(cfg["o2_per_crew"])
	var energy_per_crew: float = float(cfg["energy_per_crew"])
	var o2_consumption: float = crew * o2_per_crew
	var energy_consumption: float = crew * energy_per_crew
	
	var net_o2: float = o2_production - o2_consumption
	var net_energy: float = energy_production - energy_consumption
	
	o2_rate = net_o2
	energy_rate = net_energy
	crew_rate = float(crew_change)
	research_rate = research_production
	
	var o2_max: float = float(cfg["o2_max"])
	var energy_max: float = float(cfg["energy_max"])
	
	if crew > _max_crew:
		_max_crew = crew
	
	return income_production

func place(c: Vector2i, type: String) -> bool:
	if status != "playing" or not inside(c) or not module_defs.has(type) or grid[c.x][c.y] != "":
		events.append({"t": "deny", "cell": c, "reason": "invalid"})
		return false
	if not is_unlocked(type):
		events.append({"t": "deny", "cell": c, "reason": "locked"})
		return false
	if money < cost_of(type):
		events.append({"t": "deny", "cell": c, "reason": "money"})
		return false
	
	if type != "habitat" or grid[0][0] != "":
		var can_connect: bool = false
		for n in _neighbors(c):
			if grid[n.x][n.y] != "" and _is_connected(n):
				can_connect = true
				break
		if not can_connect:
			events.append({"t": "deny", "cell": c, "reason": "no_connection"})
			return false
	
	money -= cost_of(type)
	grid[c.x][c.y] = type
	version += 1
	events.append({"t": "build", "cell": c, "type": type})
	_recompute()
	return true

func remove(c: Vector2i) -> bool:
	if status != "playing" or not inside(c) or grid[c.x][c.y] == "":
		return false
	var t: String = grid[c.x][c.y]
	if t == "habitat" and c == Vector2i(0, 0):
		events.append({"t": "deny", "cell": c, "reason": "base"})
		return false
	money += cost_of(t) * float(cfg["refund"])
	grid[c.x][c.y] = ""
	version += 1
	events.append({"t": "remove", "cell": c})
	_recompute()
	return true

func _pick_hazard() -> String:
	var total_weight: int = 0
	for w in cfg["hazard_weights"]:
		total_weight += int(w)
	var roll: int = hazard_rng.randi_range(1, total_weight)
	var acc: int = 0
	for i in range(cfg["hazard_types"].size()):
		acc += int(cfg["hazard_weights"][i])
		if roll <= acc:
			return str(cfg["hazard_types"][i])
	return str(cfg["hazard_types"][0])

func _apply_hazard(type: String) -> void:
	match type:
		"dust":
			solar_multiplier = 0.5
			solar_multiplier_timer = 20.0
			events.append({"t": "hazard_start", "type": "dust"})
		"flare":
			energy_multiplier = 0.7
			energy_multiplier_timer = 15.0
			events.append({"t": "hazard_start", "type": "flare"})
		"fauna":
			var targets: Array[Vector2i] = []
			for cell in connected_cells:
				if grid[cell.x][cell.y] != "":
					targets.append(cell)
			if targets.size() > 0:
				var target := targets[hazard_rng.randi_range(0, targets.size() - 1)]
				var defended: bool = false
				for x in size():
					for z in size():
						if grid[x][z] == "turret" and _is_connected(Vector2i(x, z)):
							var turret_pos := Vector2i(x, z)
							if turret_pos.distance_to(target) <= 3:
								defended = true
								break
					if defended:
						break
				if defended:
					events.append({"t": "defended", "cell": target})
					_survived_hazards += 1
				else:
					var damage: float = 30.0 * (1.0 if difficulty == "normal" else (0.7 if difficulty == "easy" else 1.3))
					events.append({"t": "damage", "cell": target, "damage": damage})
					_survived_hazards += 1
			else:
				events.append({"t": "hazard_start", "type": "fauna"})
				_survived_hazards += 1

func _check_milestones() -> void:
	var milestones: Array[int] = [50, 150, 300, 600, 1000]
	for m in milestones:
		if m in _milestones_reached:
			continue
		if research >= m:
			_milestones_reached.append(m)
			var new_modules: Array[String] = []
			match m:
				50:
					new_modules = []
				150:
					new_modules = ["lab", "relay"]
				300:
					new_modules = ["turret", "hydroponics"]
				600:
					new_modules = ["geothermal"]
				1000:
					new_modules = []
			for nm in new_modules:
				if nm not in unlocked_modules:
					unlocked_modules.append(nm)
			events.append({"t": "milestone", "tier": m, "new_modules": new_modules})

func step(delta: float) -> void:
	if status != "playing":
		return
	
	time += delta
	
	if solar_multiplier_timer > 0.0:
		solar_multiplier_timer -= delta
		if solar_multiplier_timer <= 0.0:
			solar_multiplier = 1.0
			events.append({"t": "hazard_end", "type": "dust"})
	
	if energy_multiplier_timer > 0.0:
		energy_multiplier_timer -= delta
		if energy_multiplier_timer <= 0.0:
			energy_multiplier = 1.0
			events.append({"t": "hazard_end", "type": "flare"})
	
	if hazard_warn_timer > 0.0:
		hazard_warn_timer -= delta
		if hazard_warn_timer <= 0.0:
			_apply_hazard(hazard_warn_type)
			hazard_warn_type = ""
	
	hazard_timer -= delta
	if hazard_timer <= 0.0 and hazard_warn_timer <= 0.0:
		hazard_warn_type = _pick_hazard()
		hazard_warn_timer = 5.0
		events.append({"t": "hazard_warn", "type": hazard_warn_type})
		hazard_timer = float(hazard_rng.randi_range(int(cfg["hazard_interval_min"]), int(cfg["hazard_interval_max"])))
	
	var income: float = _recompute()
	money += income * delta
	
	o2 = clampf(o2 + o2_rate * delta, 0.0, float(cfg["o2_max"]) + o2_buffer)
	energy = clampf(energy + energy_rate * delta, 0.0, float(cfg["energy_max"]) + energy_buffer)
	crew = max(0, crew + int(crew_rate * delta))
	research += research_rate * delta
	score = int(research)
	
	_check_milestones()
	
	if research >= float(cfg["research_goal"]):
		status = "won"
	elif o2 <= 0.0:
		status = "lost"
		loss_reason = "O2 leer"
	elif energy <= 0.0:
		status = "lost"
		loss_reason = "Energie leer"
	elif crew <= 0:
		status = "lost"
		loss_reason = "Crew tot"
	elif time >= float(cfg["time_limit"]):
		status = "lost"
		loss_reason = "Zeit abgelaufen"
	
	if events.size() > 100:
		events = events.slice(events.size() - 50)