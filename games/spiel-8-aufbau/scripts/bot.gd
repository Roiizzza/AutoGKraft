extends RefCounted

class_name Bot

static var _state: String = "build_road"
static var _road_tiles_built: int = 0
static var _target_road_tiles: int = 4
static var _last_sim_version: int = -1
static var _road_direction: int = 1
static var _current_road_x: int = 0
static var _current_road_z: int = 0

static func _reset(sim: Sim) -> void:
	_state = "build_road"
	_road_tiles_built = 0
	_target_road_tiles = 4
	_last_sim_version = -1
	_road_direction = 1
	_current_road_x = 0
	_current_road_z = 0

static func _can_afford(sim: Sim, typ: String) -> bool:
	var tdata: Dictionary = sim.cfg["types"][typ]
	return sim.money >= tdata["cost"]

static func _find_house_spot(sim: Sim) -> Vector2i:
	var g: int = sim.cfg["grid"]
	var mid: int = int(g / 2)
	var best_side: Vector2i = Vector2i(-1, -1)
	var best_end: Vector2i = Vector2i(-1, -1)
	for x in range(g):
		for z in range(g):
			if sim.grid[x][z] != "":
				continue
			if not sim._has_road_neighbor(x, z):
				continue
			if z != mid:
				return Vector2i(x, z)
			else:
				if best_end.x == -1:
					best_end = Vector2i(x, z)
	if best_end.x != -1:
		return best_end
	return Vector2i(-1, -1)

static func _find_tower_spot(sim: Sim) -> Vector2i:
	var g: int = sim.cfg["grid"]
	for x in range(g):
		for z in range(g):
			if sim.grid[x][z] == "" and sim._has_road_neighbor(x, z):
				return Vector2i(x, z)
	return Vector2i(-1, -1)

static func _find_shop_spot(sim: Sim) -> Vector2i:
	var g: int = sim.cfg["grid"]
	for x in range(g):
		for z in range(g):
			if sim.grid[x][z] == "" and sim._has_road_neighbor(x, z):
				return Vector2i(x, z)
	return Vector2i(-1, -1)

static func _find_park_spot(sim: Sim) -> Vector2i:
	var g: int = sim.cfg["grid"]
	var best: Vector2i = Vector2i(-1, -1)
	var best_score: int = -1
	for x in range(g):
		for z in range(g):
			if sim.grid[x][z] != "":
				continue
			var score: int = 0
			var dirs: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
			for d in dirs:
				var nx: int = x + d.x
				var nz: int = z + d.y
				if nx >= 0 and nx < g and nz >= 0 and nz < g:
					if sim.grid[nx][nz] == "house" or sim.grid[nx][nz] == "tower":
						score += 1
			if score > best_score:
				best_score = score
				best = Vector2i(x, z)
	return best

static func _count_road_neighbors(sim: Sim, x: int, z: int) -> int:
	var count: int = 0
	var dirs: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
	for d in dirs:
		var nx: int = x + d.x
		var nz: int = z + d.y
		if nx >= 0 and nx < sim.cfg["grid"] and nz >= 0 and nz < sim.cfg["grid"]:
			if sim.grid[nx][nz] == "road":
				count += 1
	return count

static func _build_main_road(sim: Sim) -> bool:
	var g: int = sim.cfg["grid"]
	var mid: int = int(g / 2)
	var start_x: int = int((g - _target_road_tiles) / 2)
	var x: int = start_x + _road_tiles_built
	if x >= start_x + _target_road_tiles:
		_state = "fill_houses"
		return false
	if sim.grid[x][mid] == "road":
		_road_tiles_built += 1
		return true
	if sim.grid[x][mid] == "":
		if _can_afford(sim, "road"):
			var placed: bool = sim.place(Vector2i(x, mid), "road")
			if placed:
				_road_tiles_built += 1
				return true
	return false

static func _extend_road(sim: Sim) -> bool:
	var g: int = sim.cfg["grid"]
	var mid: int = int(g / 2)
	var leftmost: int = g
	var rightmost: int = -1
	for x in range(g):
		if sim.grid[x][mid] == "road":
			if x < leftmost:
				leftmost = x
			if x > rightmost:
				rightmost = x
	var extended: bool = false
	if leftmost > 0 and sim.grid[leftmost - 1][mid] == "" and _can_afford(sim, "road"):
		sim.place(Vector2i(leftmost - 1, mid), "road")
		extended = true
	elif rightmost < g - 1 and sim.grid[rightmost + 1][mid] == "" and _can_afford(sim, "road"):
		sim.place(Vector2i(rightmost + 1, mid), "road")
		extended = true
	return extended

static func _count_house_spots(sim: Sim) -> int:
	var count: int = 0
	var g: int = sim.cfg["grid"]
	var mid: int = int(g / 2)
	for x in range(g):
		for z in range(g):
			if sim.grid[x][z] == "" and sim._has_road_neighbor(x, z):
				if z != mid:
					count += 1
	return count

static func _count_end_spots(sim: Sim) -> int:
	var count: int = 0
	var g: int = sim.cfg["grid"]
	var mid: int = int(g / 2)
	for x in range(g):
		if sim.grid[x][mid] == "" and sim._has_road_neighbor(x, mid):
			count += 1
	return count

static func act(sim: Sim) -> void:
	if sim.version == 0 or sim.version < _last_sim_version:
		_reset(sim)
	_last_sim_version = sim.version

	if sim.status != "playing":
		return

	match _state:
		"build_road":
			if not _build_main_road(sim):
				return
		"fill_houses":
			var jobs_pop: int = sim.cfg.get("jobs_pop", 8)
			var side_spots: int = _count_house_spots(sim)
			var end_spots: int = _count_end_spots(sim)
			if sim.score < sim.cfg["pop_goal"] and (side_spots > 0 or end_spots > 0):
				if sim.score < jobs_pop:
					if _can_afford(sim, "house"):
						var pos: Vector2i = _find_house_spot(sim)
						if pos.x >= 0:
							sim.place(pos, "house")
							return
					if _can_afford(sim, "tower"):
						var pos: Vector2i = _find_tower_spot(sim)
						if pos.x >= 0:
							sim.place(pos, "tower")
							return
				else:
					if side_spots > 0 and _can_afford(sim, "house"):
						var pos: Vector2i = _find_house_spot(sim)
						if pos.x >= 0:
							sim.place(pos, "house")
							return
					if side_spots == 0 and end_spots > 0:
						if _extend_road(sim):
							_state = "fill_houses"
							return
						if _can_afford(sim, "house"):
							var pos: Vector2i = _find_house_spot(sim)
							if pos.x >= 0:
								sim.place(pos, "house")
								return
					if _can_afford(sim, "tower") and sim.money >= 220:
						var pos: Vector2i = _find_tower_spot(sim)
						if pos.x >= 0:
							sim.place(pos, "tower")
							return
					if sim.income < 20.0 and _can_afford(sim, "shop") and sim.money >= 120 and sim.money > 200:
						var pos: Vector2i = _find_shop_spot(sim)
						if pos.x >= 0:
							sim.place(pos, "shop")
							return
					if _can_afford(sim, "park") and sim.money >= 40 and sim.money > 150:
						var pos: Vector2i = _find_park_spot(sim)
						if pos.x >= 0:
							var adj_count: int = 0
							var dirs: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
							for d in dirs:
								var nx: int = pos.x + d.x
								var nz: int = pos.y + d.y
								if nx >= 0 and nx < sim.cfg["grid"] and nz >= 0 and nz < sim.cfg["grid"]:
									if sim.grid[nx][nz] == "house" or sim.grid[nx][nz] == "tower":
										adj_count += 1
							if adj_count >= 2:
								sim.place(pos, "park")
								return
					if _can_afford(sim, "fountain") and sim.money >= 90 and sim.money > 200:
						for x in range(sim.cfg["grid"]):
							for z in range(sim.cfg["grid"]):
								if sim.grid[x][z] == "" and sim._has_road_neighbor(x, z):
									sim.place(Vector2i(x, z), "fountain")
									return
			else:
				_state = "extend_road"
		"extend_road":
			if _count_house_spots(sim) == 0 and sim.score < sim.cfg["pop_goal"]:
				if _extend_road(sim):
					_state = "fill_houses"
					return
			_state = "fill_houses"

func act_instance(sim: Sim) -> void:
	act(sim)