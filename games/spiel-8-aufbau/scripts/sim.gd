extends RefCounted

var grid: Array = []
var money: float = 0.0
var income: float = 0.0
var score: int = 0
var time: float = 0.0
var status: String = "playing"
var version: int = 0
var events: Array = []
var cfg: Dictionary = {}
var difficulty: String = "normal"
var history: Array = []
var tutorial_step: int = 0
var tutorial_done: bool = false
var milestone_count: int = 0

func _init(_cfg: Dictionary) -> void:
	var instance_id = randi()
	print("SIM INIT: id=", instance_id, "start")
	cfg = _cfg.duplicate(true)
	difficulty = cfg.get("difficulty", "normal")
	var diff_cfg: Dictionary = cfg.difficulties[difficulty]
	cfg.money = diff_cfg.money
	cfg.pop_goal = diff_cfg.pop_goal
	cfg.time_limit = diff_cfg.time_limit
	cfg.jobs_pop = diff_cfg.jobs_pop
	cfg.income_mult = diff_cfg.income_mult
	
	var g: int = cfg.grid
	grid = []
	for x in range(g):
		grid.append([])
		for z in range(g):
			grid[x].append("")
	
	money = cfg.money
	income = 0.0
	score = 0
	time = 0.0
	status = "playing"
	version = 0
	events = []
	history = []
	tutorial_step = 0
	tutorial_done = false
	milestone_count = 0
	
	_recompute()
	print("SIM INIT: id=", instance_id, "done, money=", money, "version=", version)

func place(pos, typ: String) -> bool:
	if typ not in cfg.types:
		events.append({"type": "deny", "reason": "unknown_type"})
		return false
	
	var type_cfg: Dictionary = cfg.types[typ]
	var cost: int = type_cfg.cost
	
	if money < cost:
		events.append({"type": "deny", "reason": "no_money", "pos": pos})
		return false
	
	if not _can_place(pos, typ):
		events.append({"type": "deny", "reason": "invalid_position", "pos": pos})
		return false
	
	var x: int = pos.x
	var z: int = pos.y
	var old_type: String = grid[x][z]
	
	if old_type != "":
		events.append({"type": "deny", "reason": "occupied", "pos": pos})
		return false
	
	grid[x][z] = typ
	money -= cost
	version += 1
	
	history.append({
		"action": "place",
		"pos": pos,
		"type": typ,
		"cost": cost,
		"old_type": old_type
	})
	if history.size() > 1:
		history.resize(1)
	
	_recompute()
	
	events.append({"type": "build", "pos": pos, "building_type": typ})
	_check_milestone()
	return true

func remove(pos) -> bool:
	var x: int = pos.x
	var z: int = pos.y
	var typ: String = grid[x][z]
	
	if typ == "" or typ == "road":
		events.append({"type": "deny", "reason": "cannot_remove", "pos": pos})
		return false
	
	if cfg.get("no_demolish", false):
		events.append({"type": "deny", "reason": "no_demolish_mode", "pos": pos})
		return false
	
	var type_cfg: Dictionary = cfg.types[typ]
	var refund_amount: int = int(type_cfg.cost * cfg.refund)
	
	grid[x][z] = ""
	money += refund_amount
	version += 1
	
	history.append({
		"action": "remove",
		"pos": pos,
		"type": typ,
		"refund": refund_amount,
		"old_type": typ
	})
	if history.size() > 1:
		history.resize(1)
	
	_recompute()
	
	events.append({"type": "remove", "pos": pos, "building_type": typ, "refund": refund_amount})
	return true

func undo() -> bool:
	if history.is_empty():
		return false
	
	var last: Dictionary = history.pop_back()
	var pos = last["pos"]
	
	if last["action"] == "place":
		var typ: String = last["type"]
		var cost: int = last["cost"]
		grid[pos.x][pos.y] = ""
		money += cost
		version += 1
		_recompute()
		events.append({"type": "undo", "action": "place", "pos": pos, "building_type": typ})
		return true
	elif last["action"] == "remove":
		var typ: String = last["type"]
		var refund: int = last["refund"]
		grid[pos.x][pos.y] = typ
		money -= refund
		version += 1
		_recompute()
		events.append({"type": "undo", "action": "remove", "pos": pos, "building_type": typ})
		return true
	
	return false

func step(dt: float) -> void:
	if status != "playing":
		return
	
	time += dt
	money += income * dt
	
	if score >= cfg.pop_goal:
		status = "won"
		events.append({"type": "win"})
	elif time >= cfg.time_limit:
		status = "lost"
		events.append({"type": "lose"})

func _can_place(pos, typ: String) -> bool:
	var x: int = pos.x
	var z: int = pos.y
	var g: int = cfg.grid
	
	if x < 0 or x >= g or z < 0 or z >= g:
		return false
	
	if grid[x][z] != "":
		return false
	
	var type_cfg: Dictionary = cfg.types[typ]
	if type_cfg.needs_road:
		return _has_road_neighbor(pos)
	
	return true

func _has_road_neighbor(pos) -> bool:
	var x: int = pos.x
	var z: int = pos.y
	var g: int = cfg.grid
	
	var dirs = [[-1, 0], [1, 0], [0, -1], [0, 1]]
	for dir in dirs:
		var dx = dir[0]
		var dz = dir[1]
		var nx: int = x + dx
		var nz: int = z + dz
		if nx >= 0 and nx < g and nz >= 0 and nz < g:
			if grid[nx][nz] == "road":
				return true
	return false

func _recompute() -> void:
	var g: int = cfg.grid
	var total_pop: int = 0
	var total_income: float = 0.0
	var bonus_grid: Array = []
	
	for x in range(g):
		bonus_grid.append([])
		for z in range(g):
			bonus_grid[x].append(0)
	
	for x in range(g):
		for z in range(g):
			var typ: String = grid[x][z]
			if typ == "":
				continue
			var type_cfg: Dictionary = cfg.types[typ]
			total_pop += type_cfg.pop
			if type_cfg.bonus > 0:
				for dx in range(-1, 2):
					for dz in range(-1, 2):
						var nx: int = x + dx
						var nz: int = z + dz
						if nx >= 0 and nx < g and nz >= 0 and nz < g:
							bonus_grid[nx][nz] += type_cfg.bonus
	
	for x in range(g):
		for z in range(g):
			var typ: String = grid[x][z]
			if typ == "":
				continue
			var type_cfg: Dictionary = cfg.types[typ]
			if type_cfg.income > 0:
				var bonus: int = bonus_grid[x][z]
				var effective_jobs: int = cfg.jobs_pop + bonus
				var efficiency: float = 0.0
				if effective_jobs > 0:
					efficiency = min(1.0, total_pop / float(effective_jobs))
				total_income += type_cfg.income * efficiency
	
	total_income *= cfg.income_mult
	
	score = total_pop
	income = total_income

func _check_milestone() -> void:
	var new_milestones: int = score / 10
	if new_milestones > milestone_count:
		milestone_count = new_milestones
		events.append({"type": "milestone", "count": milestone_count})

func get_tutorial_target():
	if tutorial_step < cfg.tutorial_steps.size():
		var step: Dictionary = cfg.tutorial_steps[tutorial_step]
		return Vector2i(step.target_cell[0], step.target_cell[1])
	return Vector2i(-1, -1)

func advance_tutorial(pos) -> void:
	if tutorial_done:
		return
	if tutorial_step >= cfg.tutorial_steps.size():
		tutorial_done = true
		return
	
	var step: Dictionary = cfg.tutorial_steps[tutorial_step]
	var target = Vector2i(step.target_cell[0], step.target_cell[1])
	if pos == target:
		tutorial_step += 1
		if tutorial_step >= cfg.tutorial_steps.size():
			tutorial_done = true

func get_state() -> Dictionary:
	return {
		"grid": grid,
		"money": money,
		"income": income,
		"score": score,
		"time": time,
		"status": status,
		"version": version,
		"difficulty": difficulty,
		"tutorial_step": tutorial_step,
		"tutorial_done": tutorial_done,
		"milestone_count": milestone_count
	}

func load_state(state: Dictionary) -> void:
	grid = state.grid
	money = state.money
	income = state.income
	score = state.score
	time = state.time
	status = state.status
	version = state.version
	difficulty = state.difficulty
	tutorial_step = state.tutorial_step
	tutorial_done = state.tutorial_done
	milestone_count = state.milestone_count
	_recompute()