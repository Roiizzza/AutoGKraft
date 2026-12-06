extends RefCounted
## Spielt wie ein guter Spieler. Wird vor jedem Simulationsschritt aufgerufen.
## Muss zur Spiellogik in sim.gd passen und darf nur Eingaben setzen, die ein Spieler auch hat.


static func act(sim) -> void:
	var lowest := Vector2(sim.player_x, -1.0)
	for item: Vector2 in sim.items:
		if item.y > lowest.y:
			lowest = item
	sim.target_x = lowest.x
