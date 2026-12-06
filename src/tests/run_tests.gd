extends SceneTree
## Qualitaetstore des Loops. Der Agent darf diese Datei nicht aendern.
## Bots spielen das Spiel ohne Grafik durch; die Zahlen dienen auch als Feedback.

const Sim = preload("res://scripts/sim.gd")
const DT := 0.05
const MAX_STEPS := 40000

var config: Dictionary
var failures: Array[String] = []


func _initialize() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	if not parsed is Dictionary:
		print("FAIL: data/balance.json ist kein gueltiges JSON")
		quit(1)
		return
	config = parsed

	check(config["waves"].size() >= 8, "mindestens 8 Wellen")
	check(config["spots"].size() >= 6, "mindestens 6 Bauplaetze")
	check(config["towers"].size() >= 2, "mindestens 2 Turmtypen")
	check(config["enemies"].size() >= 3, "mindestens 3 Gegnertypen")
	test_rules()

	var passive := play("passiv", 0, false)
	var lazy := play("faul (2 Tuerme, keine Upgrades)", 2, false)
	var smart := play("klug (alles bauen und upgraden)", config["spots"].size(), true)
	check(passive["status"] == "lost", "wer nichts baut, verliert")
	check(lazy["status"] == "lost", "zwei Tuerme ohne Upgrades reichen nicht")
	check(smart["status"] == "won", "mit guter Strategie ist das Spiel gewinnbar")
	check(play("klug", config["spots"].size(), true) == smart, "Simulation ist deterministisch")

	for f in failures:
		print("FAIL: " + f)
	print("RESULT: %s" % ("OK" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)


func check(condition: bool, name: String) -> void:
	if not condition:
		failures.append(name)


func test_rules() -> void:
	var sim := Sim.new(config)
	var type: String = config["towers"].keys()[0]
	check(sim.build(0, type), "Turm bauen funktioniert")
	check(not sim.build(0, type), "belegter Platz ist gesperrt")
	sim.gold = 0
	check(not sim.build(1, type), "ohne Gold kein Turm")
	check(not sim.upgrade(0), "ohne Gold kein Upgrade")


## Plaetze mit der meisten Wegabdeckung zuerst.
func ranked_spots(sim: Sim) -> Array:
	var scores := []
	for i in config["spots"].size():
		var covered := 0
		for d in range(0, 6000, 20):
			if sim.spot_position(i).distance_to(sim.position_at(d)) <= 160.0:
				covered += 1
		scores.append([covered, i])
	scores.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	return scores.map(func(s): return s[1])


func shop(sim: Sim, spots: Array, max_towers: int, upgrades: bool) -> void:
	var types: Array = config["towers"].keys()
	while sim.towers.size() < max_towers:
		var type: String = types[sim.towers.size() % types.size()]
		var spot: int = spots[sim.towers.size()]
		# Ab sechs Tuermen lohnen sich Upgrades vor weiteren Bauten.
		if upgrades and sim.towers.size() >= 6 and upgrade_any(sim, spots):
			continue
		if not sim.build(spot, type):
			return
	while upgrades and upgrade_any(sim, spots):
		pass


func upgrade_any(sim: Sim, spots: Array) -> bool:
	for spot in spots:
		if sim.upgrade(spot):
			return true
	return false


func play(name: String, max_towers: int, upgrades: bool) -> Dictionary:
	var sim := Sim.new(config)
	var spots := ranked_spots(sim)
	var log := []
	var steps := 0
	while steps < MAX_STEPS and sim.status != "won" and sim.status != "lost":
		if sim.status == "building":
			shop(sim, spots, max_towers, upgrades)
			if not sim.start_wave():
				break
		sim.step(DT)
		steps += 1
		check(sim.gold >= 0, "Gold wird nie negativ")
		if sim.status != "wave":
			log.append("W%d:L%d/G%d" % [sim.wave, sim.lives, sim.gold])
	var result := {"status": sim.status, "wave": sim.wave, "lives": sim.lives, "seconds": int(steps * DT)}
	print("BOT %s -> %s | %s" % [name, result, " ".join(log)])
	return result
