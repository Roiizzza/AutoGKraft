extends SceneTree
## Allgemeine Qualitaetstore fuer neue Spiele. Der Agent darf diese Datei nicht aendern.

const Sim = preload("res://scripts/sim.gd")
const Bot = preload("res://scripts/bot.gd")
const DT := 0.05
const MAX_STEPS := 24000 # 20 Spielminuten

var failures: Array[String] = []


func _initialize() -> void:
	var config = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	if not config is Dictionary:
		print("FAIL: data/balance.json ist kein gueltiges JSON")
		quit(1)
		return
	var passive := play(config, false)
	var bot := play(config, true)
	if passive["status"] == "won":
		failures.append("wer nichts tut, darf nicht gewinnen")
	if bot["status"] != "won":
		failures.append("der Bot muss gewinnen koennen")
	if bot["seconds"] < 20:
		failures.append("eine Partie dauert mindestens 20 Sekunden")
	if play(config, true) != bot:
		failures.append("Simulation ist deterministisch")
	for f in failures:
		print("FAIL: " + f)
	print("RESULT: %s" % ("OK" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)


func play(config: Dictionary, active: bool) -> Dictionary:
	var sim := Sim.new(config)
	var steps := 0
	while steps < MAX_STEPS and sim.status == "playing":
		if active:
			Bot.act(sim)
		sim.step(DT)
		steps += 1
	var result := {"status": sim.status, "score": sim.score, "seconds": int(steps * DT)}
	print("BOT %s -> %s" % ["aktiv" if active else "passiv", result])
	return result
