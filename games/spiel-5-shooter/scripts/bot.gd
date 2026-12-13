extends RefCounted
## Spielt wie ein guter Spieler. Wird vor jedem Simulationsschritt aufgerufen.
## Setzt nur Eingaben, die auch ein Spieler hat: move, yaw, fire, sprint (und waehlt Verbesserungen).

static func act(sim) -> void:
	if not sim.perk_choices.is_empty():
		sim.choose_perk(0)
	
	var target: Dictionary = {}
	var best := INF
	var has_boss := false
	for e: Dictionary in sim.enemies:
		var type: Dictionary = sim.cfg["enemy_types"][e["type"]]
		var d: float = sim.player_pos.distance_to(e["pos"])
		if type.has("boss"):
			has_boss = true
			target = e
			best = d
			break
		if d < best:
			best = d
			target = e
	
	sim.sprint = false
	if target.is_empty():
		sim.fire = false
		sim.move = Vector2.ZERO
		return
	
	var to_enemy: Vector2 = target["pos"] - sim.player_pos
	sim.yaw = atan2(-to_enemy.x, -to_enemy.y)
	sim.fire = true
	
	var away := -to_enemy.normalized()
	var side := Vector2(-away.y, away.x)
	var wish := side * 0.4
	
	var type: Dictionary = sim.cfg["enemy_types"][target["type"]]
	if type.has("boss"):
		var desired_dist: float = 18.0
		if best < desired_dist:
			wish = away * 0.7 + side * 1.0
		elif best > desired_dist + 4.0:
			wish = -away * 0.5 + side * 0.8
		else:
			wish = side * 1.2
		if best < 10.0:
			wish = away * 1.0 + side * 0.5
	else:
		if best < 7.0:
			wish = away + side * 0.6
	
	var home: Vector2 = -sim.player_pos
	if home.length() > 14.0:
		wish += home.normalized()
	
	wish = wish.limit_length(1.0)
	sim.move = Vector2(wish.dot(sim.right()), wish.dot(sim.forward()))