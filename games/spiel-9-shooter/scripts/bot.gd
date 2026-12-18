extends RefCounted
## Spielt wie ein guter Spieler. Wird vor jedem Simulationsschritt aufgerufen.
## Setzt nur Eingaben, die auch ein Spieler hat: move, yaw, fire, sprint (und waehlt Verbesserungen).

static func act(sim) -> void:
	if not sim.perk_choices.is_empty():
		_choose_best_perk(sim)
	var target: Dictionary = _pick_target(sim)
	if target.is_empty():
		sim.fire = false
		sim.move = Vector2.ZERO
		sim.sprint = false
		return
	var type: Dictionary = sim.cfg["enemy_types"][target["type"]]
	var is_boss: bool = type.has("boss") and type["boss"] == true
	var to_enemy: Vector2 = target["pos"] - sim.player_pos
	var dist: float = to_enemy.length()
	sim.yaw = atan2(-to_enemy.x, -to_enemy.y)
	sim.fire = true
	var away := -to_enemy.normalized()
	var side := Vector2(-away.y, away.x)
	var wish := Vector2.ZERO
	sim.sprint = false
	if is_boss:
		var boss_phase: String = "ram"
		if target.has("phase"):
			boss_phase = String(target["phase"])
		if boss_phase == "ram":
			sim.sprint = true
			wish = away * 1.0 + side * 1.0
		else:
			sim.sprint = true
			wish = side * 1.0 + away * 0.2
		if dist < 10.0:
			wish = away * 1.0 + side * 0.8
	elif dist > 12.0:
		wish = -away * 0.8
	elif dist > 7.0:
		wish = -away * 0.3 + side * 0.5
	else:
		wish = away * 0.6 + side * 0.6
	var home: Vector2 = -sim.player_pos
	if home.length() > 20.0:
		wish += home.normalized() * 0.4
	wish = wish.limit_length(1.0)
	sim.move = Vector2(wish.dot(sim.right()), wish.dot(sim.forward()))


static func _pick_target(sim) -> Dictionary:
	var boss_target: Dictionary = {}
	var best_target: Dictionary = {}
	var best_score := -1.0
	var regular_count := 0
	for e: Dictionary in sim.enemies:
		var type: Dictionary = sim.cfg["enemy_types"][e["type"]]
		var is_boss: bool = type.has("boss") and type["boss"] == true
		var d: float = sim.player_pos.distance_to(e["pos"])
		if is_boss:
			boss_target = e
			continue
		regular_count += 1
		var stealth_dist: float = float(type.get("stealth", 0.0))
		if stealth_dist > 0.0 and d > stealth_dist:
			continue
		var hp: float = float(e["hp"])
		var radius: float = float(type["radius"])
		var threat: float = float(type["damage"]) / maxf(1.0, d)
		var score: float = (1.0 / maxf(1.0, hp)) * 100.0 + threat * 10.0 - d * 0.5
		if score > best_score:
			best_score = score
			best_target = e
	var hp_ratio: float = sim.hp / sim.stats["hp_max"]
	var boss_hp_ratio: float = 1.0
	if not boss_target.is_empty():
		var boss_type: Dictionary = sim.cfg["enemy_types"][boss_target["type"]]
		boss_hp_ratio = float(boss_target["hp"]) / float(boss_type["hp"])
	if not boss_target.is_empty() and (regular_count <= 10 or hp_ratio >= 0.3 or boss_hp_ratio < 0.9):
		return boss_target
	return best_target


static func _choose_best_perk(sim) -> void:
	var best_idx := 0
	var best_value := -1.0
	for i in sim.perk_choices.size():
		var perk: Dictionary = sim.perk_choices[i]
		var val: float = _perk_value(sim, perk)
		if val > best_value:
			best_value = val
			best_idx = i
	sim.choose_perk(best_idx)


static func _perk_value(sim, perk: Dictionary) -> float:
	var id: String = perk["id"]
	var enemies_count: int = sim.enemies.size()
	var wave: int = sim.wave
	var hp_ratio: float = sim.hp / sim.stats["hp_max"]
	match id:
		"pierce":
			return 50.0 + enemies_count * 8.0
		"shock":
			return 45.0 + enemies_count * 6.0
		"rate":
			return 35.0 + (1.0 - hp_ratio) * 20.0
		"dmg":
			return 30.0 + wave * 3.0
		"speed":
			return 20.0 + (1.0 - hp_ratio) * 15.0
		"hp":
			return 15.0 + (1.0 - hp_ratio) * 40.0
	return 0.0
