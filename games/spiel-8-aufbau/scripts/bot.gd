extends RefCounted
## Baut wie ein vernuenftiger Spieler: erst eine Hauptstrasse, dann abwechselnd Haeuser, Laeden und Tuerme
## entlang der Strasse. Ohne eigenen Zustand: nimmt immer den ersten freien Eintrag des Plans.


static func plan(sim) -> Array:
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


static func act(sim) -> void:
	for s: Array in plan(sim):
		var c: Vector2i = s[0]
		if sim.type_at(c) == "":
			if sim.money >= sim.cost_of(s[1]):
				sim.place(c, s[1])
			return
