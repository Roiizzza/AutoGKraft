extends RefCounted

static func plan(sim, strategy: String = "standard") -> Array:
	if strategy == "booster":
		return _plan_booster(sim)
	return _plan_standard(sim)


static func _plan_standard(sim) -> Array:
	var n: int = sim.size()
	var row := n / 2
	var steps: Array = []
	var money: float = sim.money
	var road_cost: float = sim.cost_of("road")
	var house_cost: float = sim.cost_of("house")

	if money < 200:
		for c in range(1, n - 1):
			steps.append([Vector2i(c, row), "road"])
			if money >= road_cost + house_cost:
				steps.append([Vector2i(c, row - 1), "house"])
				money -= road_cost + house_cost
			else:
				money -= road_cost
	else:
		for c in range(1, n - 1):
			steps.append([Vector2i(c, row), "road"])

	var jobs_pop: int = int(sim.cfg["types"]["shop"].get("jobs_pop", 8))
	var pop_goal: int = int(sim.cfg["pop_goal"])
	var mix := ["house", "house", "house", "shop", "house", "tower", "house", "shop", "house", "tower",
		"house", "shop", "house", "tower", "house", "shop", "house", "tower", "shop", "tower"]
	var homes := 0
	var other := 0
	for kind: String in mix:
		if kind == "house":
			steps.append([Vector2i(1 + homes, row - 1), "house"])
			homes += 1
		elif kind == "shop" and jobs_pop <= pop_goal:
			steps.append([Vector2i(1 + other, row + 1), kind])
			other += 1
		elif kind == "tower":
			steps.append([Vector2i(1 + other, row + 1), kind])
			other += 1
	return steps


static func _plan_booster(sim) -> Array:
	var n: int = sim.size()
	var row := n / 2
	var steps: Array = []
	var money: float = sim.money
	var road_cost: float = sim.cost_of("road")
	var house_cost: float = sim.cost_of("house")
	var park_cost: float = sim.cost_of("park")
	var fountain_cost: float = sim.cost_of("fountain")

	if money < 200:
		for c in range(1, n - 1):
			steps.append([Vector2i(c, row), "road"])
			if money >= road_cost + house_cost:
				steps.append([Vector2i(c, row - 1), "house"])
				money -= road_cost + house_cost
			else:
				money -= road_cost
	else:
		for c in range(1, n - 1):
			steps.append([Vector2i(c, row), "road"])

	var jobs_pop: int = int(sim.cfg["types"]["shop"].get("jobs_pop", 8))
	var pop_goal: int = int(sim.cfg["pop_goal"])
	var mix := ["house", "house", "house", "shop", "house", "tower", "house", "shop", "house", "tower",
		"house", "shop", "house", "tower", "house", "shop", "house", "tower", "shop", "tower"]
	var homes := 0
	var other := 0
	for kind: String in mix:
		if kind == "house":
			steps.append([Vector2i(1 + homes, row - 1), "house"])
			homes += 1
		elif kind == "shop" and jobs_pop <= pop_goal:
			steps.append([Vector2i(1 + other, row + 1), kind])
			other += 1
		elif kind == "tower":
			steps.append([Vector2i(1 + other, row + 1), kind])
			other += 1

	var booster_positions := _find_best_booster_positions(sim, steps)
	for pos in booster_positions:
		steps.append(pos)

	return steps


static func _find_best_booster_positions(sim, planned_steps: Array) -> Array:
	var n: int = sim.size()
	var grid: Array = []
	for x in range(n):
		var col: Array = []
		for z in range(n):
			col.append("")
		grid.append(col)

	var costs := {
		"road": sim.cost_of("road"),
		"house": sim.cost_of("house"),
		"shop": sim.cost_of("shop"),
		"tower": sim.cost_of("tower"),
		"park": sim.cost_of("park"),
		"fountain": sim.cost_of("fountain")
	}

	var money: float = sim.money
	for s: Array in planned_steps:
		var c: Vector2i = s[0]
		var t: String = s[1]
		if sim.inside(c):
			grid[c.x][c.y] = t
			if costs.has(t):
				money -= costs[t]

	var boosters: Array = []
	var max_boosters := 4

	for i in range(max_boosters):
		var best_pos: Vector2i = Vector2i(-1, -1)
		var best_type: String = ""
		var best_score: float = 0.0

		for x in range(n):
			for z in range(n):
				var c := Vector2i(x, z)
				if not sim.inside(c) or grid[c.x][c.y] != "":
					continue
				if not _has_house_neighbor(grid, c):
					continue

				for btype in ["fountain", "park"]:
					var cost: float = costs[btype]
					if money < cost:
						continue
					var bonus_val: float = float(sim.cfg["types"][btype]["bonus"])
					var score := _calculate_booster_score(grid, c, bonus_val)
					if score > best_score:
						best_score = score
						best_pos = c
						best_type = btype

		if best_pos != Vector2i(-1, -1) and best_score > 0:
			boosters.append([best_pos, best_type])
			grid[best_pos.x][best_pos.y] = best_type
			money -= costs[best_type]
		else:
			break

	return boosters


static func _is_house_type(cell_type: String) -> bool:
	return cell_type == "house" or cell_type == "tower"


static func _has_house_neighbor(grid: Array, c: Vector2i) -> bool:
	if grid.size() == 0:
		return false
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n: Vector2i = c + d
		if n.x >= 0 and n.y >= 0 and n.x < grid.size() and n.y < grid[0].size():
			if _is_house_type(grid[n.x][n.y]):
				return true
	return false


static func _calculate_booster_score(grid: Array, c: Vector2i, bonus_val: float) -> float:
	var score := 0.0
	if grid.size() == 0:
		return 0.0
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n: Vector2i = c + d
		if n.x >= 0 and n.y >= 0 and n.x < grid.size() and n.y < grid[0].size():
			if _is_house_type(grid[n.x][n.y]):
				score += bonus_val
	return score


static func act(sim) -> void:
	var strategy: String = sim.cfg.get("bot_strategy", "standard")
	for s: Array in plan(sim, strategy):
		var c: Vector2i = s[0]
		if sim.type_at(c) == "":
			if sim.money >= sim.cost_of(s[1]):
				sim.place(c, s[1])
			return