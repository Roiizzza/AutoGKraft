extends RefCounted
## Test-Spieler für Sternenposten. Baut verbundene Erweiterung ab (0,0).
## Ziel: Sieg in 180–240 s (Normal, Seed 42).

static func plan(sim) -> Array:
	var steps: Array = []
	
	steps.append([Vector2i(0, 0), "habitat"])
	steps.append([Vector2i(1, 0), "solar"])
	steps.append([Vector2i(2, 0), "solar"])
	steps.append([Vector2i(3, 0), "wind"])
	steps.append([Vector2i(0, 1), "habitat"])
	steps.append([Vector2i(1, 1), "solar"])
	steps.append([Vector2i(2, 1), "greenhouse"])
	steps.append([Vector2i(3, 1), "storage"])
	steps.append([Vector2i(0, 2), "wind"])
	steps.append([Vector2i(1, 2), "lab"])
	steps.append([Vector2i(2, 2), "relay"])
	steps.append([Vector2i(3, 2), "turret"])
	steps.append([Vector2i(0, 3), "hydroponics"])
	steps.append([Vector2i(1, 3), "geothermal"])
	
	return steps

static func act(sim) -> void:
	var plan_steps: Array = plan(sim)
	for s: Array in plan_steps:
		var c: Vector2i = s[0]
		var t: String = s[1]
		if sim.type_at(c) == "":
			if sim.money >= sim.cost_of(t):
				if sim.is_unlocked(t):
					var can_place: bool = false
					if t == "habitat" and c == Vector2i(0, 0):
						can_place = true
					else:
						for n in sim._neighbors(c):
							if sim.type_at(n) != "" and sim._is_connected(n):
								can_place = true
								break
					if can_place:
						sim.place(c, t)
						return
			return