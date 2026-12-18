extends RefCounted

class_name Sim

var grid: Array = []
var money: int = 0
var income: float = 0.0
var score: int = 0
var time: float = 0.0
var status: String = "playing"
var version: int = 0
var events: Array[Dictionary] = []
var cfg: Dictionary = {}
var _undo_stack: Array[Dictionary] = []
var _income_accumulator: float = 0.0
var _income_effect_timer: float = 0.0
var _lamp_upgrades: Array = []
var _house_variants: Array = []

func _init(config: Dictionary) -> void:
	print("SIM INIT: money=", config["money"], "grid=", config["grid"])
	cfg = config.duplicate(true)
	var g: int = cfg["grid"]
	grid = []
	for x in range(g):
		grid.append([])
		for z in range(g):
			grid[x].append("")
	_lamp_upgrades = []
	_house_variants = []
	for x in range(g):
		_lamp_upgrades.append([])
		_house_variants.append([])
		for z in range(g):
			_lamp_upgrades[x].append(false)
			_house_variants[x].append(0)
	money = cfg["money"]
	time = 0.0
	status = "playing"
	version = 0
	events = []
	_undo_stack = []
	_income_accumulator = 0.0
	_income_effect_timer = 0.0
	_recompute()
	print("SIM INIT DONE: version=", version, "money=", money, "grid[4][6]=", grid[4][6])

func place(pos: Vector2i, typ: String) -> bool:
	print("SIM PLACE: pos=", pos, "typ=", typ, "version=", version, "money=", money)
	var x: int = pos.x
	var z: int = pos.y
	var g: int = cfg["grid"]
	if x < 0 or x >= g or z < 0 or z >= g:
		events.append({"t": "deny", "reason": "out_of_bounds"})
		return false
	if typ == "lamp":
		return _upgrade_road_to_lamp(pos)
	if grid[x][z] != "":
		events.append({"t": "deny", "reason": "occupied"})
		return false
	var tdata: Dictionary = cfg["types"][typ]
	var cost: int = tdata["cost"]
	if cost > money:
		events.append({"t": "deny", "reason": "no_money"})
		return false
	if tdata.get("needs_road", false) and not _has_road_neighbor(x, z):
		events.append({"t": "deny", "reason": "needs_road"})
		return false
	if typ == "shop":
		var jobs_pop: int = cfg.get("jobs_pop", 8)
		if score < jobs_pop:
			events.append({"t": "deny", "reason": "not_enough_pop"})
			return false
	var variant: int = 0
	if typ == "house":
		variant = _pick_house_variant(x, z)
		_house_variants[x][z] = variant
	grid[x][z] = typ
	money -= cost
	version += 1
	_undo_stack.append({"action": "place", "pos": pos, "type": typ, "cost": cost, "variant": variant})
	events.append({"t": "build", "pos": pos, "type": typ})
	_recompute()
	return true

func _upgrade_road_to_lamp(pos: Vector2i) -> bool:
	var x: int = pos.x
	var z: int = pos.y
	var g: int = cfg["grid"]
	if x < 0 or x >= g or z < 0 or z >= g:
		events.append({"t": "deny", "reason": "out_of_bounds"})
		return false
	var typ: String = grid[x][z]
	if typ != "road" and typ != "road_lamp":
		events.append({"t": "deny", "reason": "not_a_road"})
		return false
	if typ == "road_lamp":
		events.append({"t": "deny", "reason": "already_has_lamp"})
		return false
	if not _is_straight_road(x, z):
		events.append({"t": "deny", "reason": "not_straight_road"})
		return false
	var tdata: Dictionary = cfg["types"]["lamp"]
	var cost: int = tdata["cost"]
	if cost > money:
		events.append({"t": "deny", "reason": "no_money"})
		return false
	grid[x][z] = "road_lamp"
	_lamp_upgrades[x][z] = true
	money -= cost
	version += 1
	_undo_stack.append({"action": "lamp_upgrade", "pos": pos, "cost": cost})
	events.append({"t": "lamp_upgrade", "pos": pos})
	return true

func _is_straight_road(x: int, z: int) -> bool:
	var g: int = cfg["grid"]
	var neighbors: Array[Vector2i] = []
	var dirs: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
	for d in dirs:
		var nx: int = x + d.x
		var nz: int = z + d.y
		if nx >= 0 and nx < g and nz >= 0 and nz < g and _is_road(nx, nz):
			neighbors.append(d)
	var count: int = neighbors.size()
	if count == 2:
		var n1: Vector2i = neighbors[0]
		var n2: Vector2i = neighbors[1]
		if n1.x == -n2.x and n1.y == -n2.y:
			return true
	return false

func _pick_house_variant(x: int, z: int) -> int:
	var used: Array[bool] = [false, false, false, false]
	var g: int = cfg["grid"]
	var dirs: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
	for d in dirs:
		var nx: int = x + d.x
		var nz: int = z + d.y
		if nx >= 0 and nx < g and nz >= 0 and nz < g:
			if grid[nx][nz] == "house":
				var neighbor_variant: int = _house_variants[nx][nz]
				if neighbor_variant >= 0 and neighbor_variant < 4:
					used[neighbor_variant] = true
	for i in range(4):
		if not used[i]:
			return i
	return randi() % 4

func remove(pos: Vector2i) -> bool:
	var x: int = pos.x
	var z: int = pos.y
	var g: int = cfg["grid"]
	if x < 0 or x >= g or z < 0 or z >= g:
		return false
	var typ: String = grid[x][z]
	if typ == "" or typ == "road":
		return false
	var tdata: Dictionary = cfg["types"][typ]
	var refund: int = int(tdata["cost"] * cfg["refund"])
	var variant: int = _house_variants[x][z] if typ == "house" else 0
	grid[x][z] = ""
	_house_variants[x][z] = 0
	money += refund
	version += 1
	_undo_stack.append({"action": "remove", "pos": pos, "type": typ, "refund": refund, "variant": variant})
	events.append({"t": "remove", "pos": pos, "type": typ})
	_recompute()
	return true

func undo() -> bool:
	if _undo_stack.is_empty():
		return false
	var last: Dictionary = _undo_stack.pop_back()
	if last["action"] == "place":
		var pos: Vector2i = last["pos"]
		var typ: String = last["type"]
		if typ == "house":
			_house_variants[pos.x][pos.y] = 0
		grid[pos.x][pos.y] = ""
		money += last["cost"]
		version += 1
		events.append({"t": "remove", "pos": pos, "type": typ, "undo": true})
	elif last["action"] == "remove":
		var pos: Vector2i = last["pos"]
		grid[pos.x][pos.y] = last["type"]
		if last["type"] == "house":
			_house_variants[pos.x][pos.y] = last.get("variant", 0)
		money -= last["refund"]
		version += 1
		events.append({"t": "build", "pos": pos, "type": last["type"], "undo": true})
	elif last["action"] == "lamp_upgrade":
		var pos: Vector2i = last["pos"]
		grid[pos.x][pos.y] = "road"
		_lamp_upgrades[pos.x][pos.y] = false
		money += last["cost"]
		version += 1
		events.append({"t": "lamp_remove", "pos": pos, "undo": true})
	_recompute()
	return true

func step(delta: float) -> void:
	if status != "playing":
		return
	time += delta
	_income_accumulator += income * delta
	var gained: int = int(_income_accumulator)
	if gained > 0:
		money += gained
		_income_accumulator -= gained
	if income > 0.0:
		_income_effect_timer += delta
		if _income_effect_timer >= 2.0:
			var amount: int = int(income * 2.0)
			if amount > 0:
				events.append({"t": "income_collect", "amount": amount})
			_income_effect_timer = 0.0
	if time >= cfg["time_limit"]:
		status = "lost"
		events.append({"t": "lose"})
	if score >= cfg["pop_goal"]:
		status = "won"
		events.append({"t": "win"})

func _has_road_neighbor(x: int, z: int) -> bool:
	var g: int = cfg["grid"]
	var dirs: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
	for d in dirs:
		var nx: int = x + d.x
		var nz: int = z + d.y
		if nx >= 0 and nx < g and nz >= 0 and nz < g:
			var ntyp: String = grid[nx][nz]
			if ntyp == "road" or ntyp == "road_lamp":
				return true
	return false

func _is_road(x: int, z: int) -> bool:
	var typ: String = grid[x][z]
	return typ == "road" or typ == "road_lamp"

func _recompute() -> void:
	var total_pop: int = 0
	var total_income: float = 0.0
	var g: int = cfg["grid"]
	var income_mult: float = cfg.get("income_mult", 1.0)
	var bonus_grid: Array = []
	for x in range(g):
		bonus_grid.append([])
		for z in range(g):
			bonus_grid[x].append(0.0)
	for x in range(g):
		for z in range(g):
			var typ: String = grid[x][z]
			if typ == "":
				continue
			var tdata: Dictionary = cfg["types"][typ]
			if tdata.has("bonus"):
				var bonus: float = tdata["bonus"]
				var dirs: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
				for d in dirs:
					var nx: int = x + d.x
					var nz: int = z + d.y
					if nx >= 0 and nx < g and nz >= 0 and nz < g:
						bonus_grid[nx][nz] += bonus
	for x in range(g):
		for z in range(g):
			var typ: String = grid[x][z]
			if typ == "":
				continue
			var tdata: Dictionary = cfg["types"][typ]
			var has_road: bool = not tdata.get("needs_road", false) or _has_road_neighbor(x, z)
			if not has_road:
				continue
			if tdata.has("pop"):
				total_pop += tdata["pop"]
			if tdata.has("income"):
				var base_income: float = tdata["income"]
				var bonus: float = bonus_grid[x][z]
				if typ == "shop":
					var jobs_pop: int = cfg.get("jobs_pop", 8)
					var efficiency: float = min(1.0, float(score) / float(jobs_pop)) if jobs_pop > 0 else 1.0
					total_income += base_income * efficiency * income_mult * (1.0 + bonus)
				else:
					total_income += base_income * income_mult * (1.0 + bonus)
	score = total_pop
	income = total_income

func get_building_info(pos: Vector2i) -> Dictionary:
	var x: int = pos.x
	var z: int = pos.y
	var g: int = cfg["grid"]
	if x < 0 or x >= g or z < 0 or z >= g:
		return {}
	var typ: String = grid[x][z]
	if typ == "":
		return {}
	var tdata: Dictionary = cfg["types"][typ]
	var has_road: bool = not tdata.get("needs_road", false) or _has_road_neighbor(x, z)
	var bonus: float = 0.0
	var dirs: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
	for d in dirs:
		var nx: int = x + d.x
		var nz: int = z + d.y
		if nx >= 0 and nx < g and nz >= 0 and nz < g:
			var ntyp: String = grid[nx][nz]
			if ntyp != "" and cfg["types"][ntyp].has("bonus"):
				bonus += cfg["types"][ntyp]["bonus"]
	return {
		"type": typ,
		"name": tdata["name"],
		"pop": tdata.get("pop", 0) if has_road else 0,
		"income": tdata.get("income", 0.0) * (1.0 + bonus) * cfg.get("income_mult", 1.0) if has_road else 0.0,
		"bonus": bonus,
		"has_road": has_road
	}