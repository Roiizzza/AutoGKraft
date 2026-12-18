extends RefCounted
class_name Sim
## Spiellogik: Stadtbau. Darf komplett ersetzt werden.
## Vertrag: Sim.new(cfg), step(delta), score (Einwohner), status ("playing" | "won" | "lost"), deterministisch.
## Aktionen (Spieler per Klick, Bot per Aufruf): place(Vector2i, typ) -> bool, remove(Vector2i) -> bool, undo() -> bool.
## Regeln: Haeuser und Tuerme zaehlen nur mit einer Strasse nebenan. Laeden brauchen Einwohner
## (jobs_pop je Laden). Parks und Brunnen steigern angrenzende Wohnhaeuser ("bonus").
## Gewinn: pop_goal Einwohner. Verloren: Zeit abgelaufen.
## events: build, remove, deny (zu wenig Geld oder belegt), milestone (main.gd leert sie).

var cfg: Dictionary
var status := "playing"
var score := 0 # Einwohner
var time := 0.0
var money: float
var income := 0.0 # pro Sekunde
var grid: Array = [] # grid[x][z] = Typ oder ""
var version := 0 # steigt bei jeder Aenderung (main.gd baut dann neu)
var events: Array[Dictionary] = []
var _milestone := 0
var difficulty: String = "normal"
var _history: Array[Dictionary] = [] # letzter Schritt fuer Undo


func _init(config: Dictionary) -> void:
	cfg = config
	money = float(cfg["money"])
	var n := int(cfg["grid"])
	for x in n:
		var column: Array = []
		for z in n:
			column.append("")
		grid.append(column)
	difficulty = config.get("difficulty", "normal")
	_apply_difficulty(config["difficulties"][difficulty])
	_recompute()


func _apply_difficulty(diff_cfg: Dictionary) -> void:
	cfg["money"] = float(diff_cfg["money"])
	cfg["pop_goal"] = int(diff_cfg["pop_goal"])
	cfg["time_limit"] = float(diff_cfg["time_limit"])
	cfg["types"]["shop"]["jobs_pop"] = int(diff_cfg["jobs_pop"])
	cfg["income_mult"] = float(diff_cfg["income_mult"])


func size() -> int:
	return int(cfg["grid"])


func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < size() and c.y < size()


func type_at(c: Vector2i) -> String:
	return grid[c.x][c.y] if inside(c) else ""


func cost_of(type: String) -> float:
	return float(cfg["types"][type]["cost"])


func place(c: Vector2i, type: String) -> bool:
	if status != "playing" or not inside(c) or not cfg["types"].has(type) or grid[c.x][c.y] != "":
		events.append({"t": "deny", "cell": c})
		return false
	if money < cost_of(type):
		events.append({"t": "deny", "cell": c})
		return false
	var prev_money := money
	money -= cost_of(type)
	grid[c.x][c.y] = type
	version += 1
	_history = [{"action": "place", "cell": c, "type": type, "prev_money": prev_money}]
	events.append({"t": "build", "cell": c, "type": type})
	_recompute()
	return true


func remove(c: Vector2i) -> bool:
	if status != "playing" or not inside(c) or grid[c.x][c.y] == "":
		return false
	if difficulty == "kein_abriss":
		events.append({"t": "deny", "cell": c})
		return false
	var prev_money := money
	var removed_type: String = grid[c.x][c.y]
	money += cost_of(removed_type) * float(cfg["refund"])
	grid[c.x][c.y] = ""
	version += 1
	_history = [{"action": "remove", "cell": c, "type": removed_type, "prev_money": prev_money}]
	events.append({"t": "remove", "cell": c})
	_recompute()
	return true


func _neighbors(c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if inside(c + d):
			out.append(c + d)
	return out


func has_road_next_to(c: Vector2i) -> bool:
	for n in _neighbors(c):
		if grid[n.x][n.y] == "road":
			return true
	return false


func _bonus(c: Vector2i) -> float:
	var b := 0.0
	for n in _neighbors(c):
		var t: String = grid[n.x][n.y]
		if t != "" and cfg["types"][t].has("bonus"):
			b += float(cfg["types"][t]["bonus"])
	return b


func _recompute() -> void:
	var pop := 0.0
	var home_income := 0.0
	var shops := 0
	for x in size():
		for z in size():
			var t: String = grid[x][z]
			if t == "":
				continue
			var def: Dictionary = cfg["types"][t]
			var c := Vector2i(x, z)
			if def.get("needs_road", false) and not has_road_next_to(c):
				continue
			if def.has("pop"):
				pop += float(def["pop"]) * (1.0 + _bonus(c))
				home_income += float(def["income"]) * (1.0 + _bonus(c))
			elif t == "shop":
				shops += 1
	var shop_income := 0.0
	if shops > 0:
		var per_shop: float = float(cfg["types"]["shop"]["income"])
		var need := float(shops) * float(cfg["types"]["shop"]["jobs_pop"])
		shop_income = per_shop * float(shops) * minf(1.0, pop / need)
	score = int(pop)
	income = (home_income + shop_income) * float(cfg.get("income_mult", 1.0))


func step(delta: float) -> void:
	if status != "playing":
		return
	time += delta
	money += income * delta
	var step_milestone := score / 10
	if step_milestone > _milestone:
		_milestone = step_milestone
		events.append({"t": "milestone", "pop": score})
	if score >= int(cfg["pop_goal"]):
		status = "won"
	elif time >= float(cfg["time_limit"]):
		status = "lost"
	if events.size() > 200:
		events = events.slice(events.size() - 100)

func upgrade(c: Vector2i, new_type: String) -> bool:
	if status != "playing" or not inside(c) or not cfg["types"].has(new_type) or grid[c.x][c.y] == "":
		events.append({"t": "deny", "cell": c})
		return false
	var old_type: String = grid[c.x][c.y]
	if old_type != "house" or new_type != "tower":
		events.append({"t": "deny", "cell": c})
		return false
	if not has_road_next_to(c):
		events.append({"t": "deny", "cell": c})
		return false
	var diff_cost: float = cost_of(new_type) - cost_of(old_type)
	if money < diff_cost:
		events.append({"t": "deny", "cell": c})
		return false
	var prev_money := money
	money -= diff_cost
	grid[c.x][c.y] = new_type
	version += 1
	_history = [{"action": "upgrade", "cell": c, "old_type": old_type, "new_type": new_type, "prev_money": prev_money}]
	events.append({"t": "build", "cell": c, "type": new_type, "upgrade": true})
	_recompute()
	return true


func undo() -> bool:
	if status != "playing" or _history.size() == 0:
		return false
	var last := _history[0]
	var c: Vector2i = last["cell"]
	var action: String = last["action"]
	var prev_money: float = last["prev_money"]
	if action == "place":
		if grid[c.x][c.y] != last["type"]:
			return false
		grid[c.x][c.y] = ""
		money = prev_money
		version += 1
		events.append({"t": "remove", "cell": c})
	elif action == "remove":
		var restored_type: String = last["type"]
		if grid[c.x][c.y] != "":
			return false
		grid[c.x][c.y] = restored_type
		money = prev_money
		version += 1
		events.append({"t": "build", "cell": c, "type": restored_type})
	elif action == "upgrade":
		if grid[c.x][c.y] != last["new_type"]:
			return false
		grid[c.x][c.y] = last["old_type"]
		money = prev_money
		version += 1
		events.append({"t": "build", "cell": c, "type": last["old_type"]})
	_history.clear()
	_recompute()
	return true


func to_dict() -> Dictionary:
	var grid_data: Array = []
	for x in size():
		var row: Array = []
		for z in size():
			row.append(grid[x][z])
		grid_data.append(row)
	return {
		"grid": grid_data,
		"money": money,
		"time": time,
		"score": score,
		"income": income,
		"difficulty": difficulty,
		"status": status,
		"version": version,
		"_milestone": _milestone,
	}


static func from_dict(config: Dictionary, data: Dictionary):
	var sim = Sim.new(config)
	sim.money = float(data["money"])
	sim.time = float(data["time"])
	sim.score = int(data["score"])
	sim.income = float(data["income"])
	sim.difficulty = data["difficulty"]
	sim.status = data["status"]
	sim.version = int(data["version"])
	sim._milestone = int(data["_milestone"])
	var grid_data: Array = data["grid"]
	for x in range(grid_data.size()):
		for z in range(grid_data[x].size()):
			sim.grid[x][z] = grid_data[x][z]
	sim._recompute()
	return sim
