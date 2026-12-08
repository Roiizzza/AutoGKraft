extends RefCounted
## Spielt wie ein guter Spieler. Wird vor jedem Simulationsschritt aufgerufen.
## Setzt nur Eingaben, die auch ein Spieler hat: move, yaw, fire, sprint (und waehlt Verbesserungen).


static func act(sim) -> void:
	if not sim.perk_choices.is_empty():
		sim.choose_perk(0)
	var target: Dictionary = {}
	var best := INF
	var boss_type: int = -1
	for i in range(sim.cfg["enemy_types"].size()):
		if sim.cfg["enemy_types"][i]["name"] == "Boss: Kristall-Wächter":
			boss_type = i
			break
	# Prioritize boss
	for e: Dictionary in sim.enemies:
		if boss_type >= 0 and e["type"] == boss_type:
			target = e
			break
	if target.is_empty():
		for e: Dictionary in sim.enemies:
			var d: float = sim.player_pos.distance_to(e["pos"])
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
	# Abstand halten und seitlich ausweichen, Hindernisse sind dabei Deckung.
	var away := -to_enemy.normalized()
	var side := Vector2(-away.y, away.x)
	var wish := side * 0.4
	if best < 7.0:
		wish = away + side * 0.6
	var home: Vector2 = -sim.player_pos
	if home.length() > 14.0:
		wish += home.normalized()
	wish = wish.limit_length(1.0)
	sim.move = Vector2(wish.dot(sim.right()), wish.dot(sim.forward()))
