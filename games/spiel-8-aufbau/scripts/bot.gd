extends RefCounted

static var rng: RandomNumberGenerator = RandomNumberGenerator.new()

static func _init() -> void:
	rng.seed = 42

static func act(sim) -> void:
	if sim.status != "playing":
		return
	print("BOT ACT: money=", sim.money, "pop=", sim.score, "income=", sim.income, "version=", sim.version)
	
	var g: int = sim.cfg.grid
	var mid: int = int(g / 2)
	var road_cost: int = sim.cfg.types["road"].cost
	var house_cost: int = sim.cfg.types["house"].cost
	var shop_cost: int = sim.cfg.types["shop"].cost
	var tower_cost: int = sim.cfg.types["tower"].cost
	var park_cost: int = sim.cfg.types["park"].cost
	var fountain_cost: int = sim.cfg.types["fountain"].cost
	
	# Phase 1: Build starter (center 2 roads, 2 houses, 2 shops)
	var starter_cells: Array[Vector2i] = [
		Vector2i(5, mid), Vector2i(6, mid),
		Vector2i(5, mid - 1), Vector2i(6, mid - 1),
		Vector2i(5, mid + 1), Vector2i(6, mid + 1)
	]
	var starter_types: Array[String] = ["road", "road", "house", "house", "shop", "shop"]
	
	var starter_done: bool = true
	for i in range(starter_cells.size()):
		if sim.grid[starter_cells[i].x][starter_cells[i].y] == "":
			starter_done = false
	
	print("BOT STARTER: done=", starter_done, "money=", sim.money)
	
	if not starter_done:
		for i in range(starter_cells.size()):
			var pos: Vector2i = starter_cells[i]
			var typ: String = starter_types[i]
			if sim.grid[pos.x][pos.y] == "" and sim._can_place(pos, typ):
				if sim.money >= sim.cfg.types[typ].cost:
					print("BOT PLACE STARTER: ", typ, " at ", pos, " cost ", sim.cfg.types[typ].cost)
					sim.place(pos, typ)
					return
		return
	
	# Phase 2: Expand outward from center along main road (row mid)
	var total_pop: int = sim.score
	var jobs_pop: int = sim.cfg.jobs_pop
	
	# Try each offset from center
	for offset in range(1, mid):
		for side in [-1, 1]:
			var x: int = mid + side * offset
			if x < 0 or x >= g:
				continue
			
			# 1. Build road at (x, mid) if missing
			if sim.grid[x][mid] == "" and sim._can_place(Vector2i(x, mid), "road"):
				if sim.money >= road_cost:
					sim.place(Vector2i(x, mid), "road")
					return
			
			# 2. Build house at (x, mid-1) if road exists and we can afford
			if sim.grid[x][mid - 1] == "" and sim._can_place(Vector2i(x, mid - 1), "house"):
				if sim.money >= house_cost:
					sim.place(Vector2i(x, mid - 1), "house")
					return
			
			# 3. Build shop at (x, mid+1) if road exists, pop supports it, and we can afford
			if total_pop >= jobs_pop and sim.grid[x][mid + 1] == "" and sim._can_place(Vector2i(x, mid + 1), "shop"):
				if sim.money >= shop_cost:
					sim.place(Vector2i(x, mid + 1), "shop")
					return
	
	# Phase 3: Build towers when rich
	if sim.money >= tower_cost:
		for x in range(g):
			for row in [mid - 1, mid + 1]:
				if row >= 0 and row < g:
					if sim.grid[x][row] == "" and sim._can_place(Vector2i(x, row), "tower"):
						sim.place(Vector2i(x, row), "tower")
						return
	
	# Phase 4: Build boosters near houses
	for x in range(g):
		for row in [mid - 2, mid + 2]:
			if row >= 0 and row < g:
				if sim.grid[x][row] == "":
					var near_house: bool = false
					for dx in [-1, 0, 1]:
						for dz in [-1, 0, 1]:
							var nx: int = x + dx
							var nz: int = row + dz
							if nx >= 0 and nx < g and nz >= 0 and nz < g:
								if sim.grid[nx][nz] == "house":
									near_house = true
					if near_house:
						var booster_type: String = "park" if rng.randi() % 2 == 0 else "fountain"
						var b_cost: int = park_cost if booster_type == "park" else fountain_cost
						if sim._can_place(Vector2i(x, row), booster_type) and sim.money >= b_cost:
							sim.place(Vector2i(x, row), booster_type)
							return
	
	# Phase 5: Fill any empty cell near road
	for x in range(g):
		for z in range(g):
			if sim.grid[x][z] == "":
				if sim._can_place(Vector2i(x, z), "house") and sim.money >= house_cost:
					sim.place(Vector2i(x, z), "house")
					return
				if total_pop >= jobs_pop and sim._can_place(Vector2i(x, z), "shop") and sim.money >= shop_cost:
					sim.place(Vector2i(x, z), "shop")
					return