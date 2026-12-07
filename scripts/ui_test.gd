extends SceneTree
## Bedien-Test fuer alle Spiele: klickt Start, Pause, Ende und Neustart durch.
## Meldet Zeilen "UI-FEHLER: ..." (feste Texte, damit alte und neue Fehler vergleichbar sind).

var main: Node
var errors := {}
var screen_size := Vector2(720, 1280)


func _initialize() -> void:
	screen_size = Vector2(ProjectSettings.get_setting("display/window/size/viewport_width", 720),
		ProjectSettings.get_setting("display/window/size/viewport_height", 1280))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await frames(10)
	check_view()
	await shot("1-start")

	var start := find_button(["start", "spielen"])
	if start == null:
		fail("kein Startbildschirm mit einem Knopf 'Start'")
	else:
		var before := snapshot()
		await frames(60)
		if snapshot() != before:
			fail("das Spiel laeuft schon, bevor 'Start' gedrueckt wurde")
		start.pressed.emit()
		await frames(10)
		check_view()
		if shaded():
			fail("nach 'Start' liegt noch eine dunkle Flaeche ueber dem Spiel")
		var started := snapshot()
		await frames(90)
		if snapshot() == started:
			fail("nach 'Start' laeuft das Spiel nicht")

	if OS.get_environment("SHOTS_DIR") != "":
		await play(900)
		await shot("2-spiel")
		# 3D-Spiele mit umschaltbarer Kamera (Ich/Verfolger): auch die andere Ansicht fotografieren.
		var rig = main.get("rig")
		if rig != null and rig.has_method("toggle"):
			rig.toggle()
			await play(90)
			await shot("2b-kamera2")
			rig.toggle()
		if main.get("autoplay") != null:
			main.set("autoplay", false)
	await check_pause()
	for result in ["lost", "won"]:
		await check_end(result)

	for message in errors:
		print("UI-FEHLER: ", message)
	print("UI-TEST FERTIG")
	quit()


func check_pause() -> void:
	var pause := find_button(["ii", "pause", "⏸"])
	if pause == null:
		return
	pause.pressed.emit()
	await frames(5)
	check_view()
	await shot("3-pause")
	var paused := snapshot()
	await frames(60)
	if snapshot() != paused:
		fail("das Spiel laeuft waehrend der Pause weiter")
	var resume := find_button(["weiter", "fortsetzen"])
	if resume == null:
		fail("im Pausenmenue fehlt der Knopf 'Weiter'")
		return
	resume.pressed.emit()
	await frames(10)
	if shaded():
		fail("nach 'Weiter' liegt noch eine dunkle Flaeche ueber dem Spiel")


func check_end(result: String) -> void:
	var sim = main.get("sim")
	if sim == null:
		fail("main.gd braucht die Variable 'sim'")
		return
	sim.status = result
	await frames(20)
	check_view()
	if result == "lost":
		await shot("4-ende")
	var again := find_button(["neu", "nochmal", "noch einmal"])
	if again == null:
		fail("am Spielende (%s) fehlt der Knopf 'Neu starten'" % result)
		return
	again.pressed.emit()
	await frames(20)
	var fresh = main.get("sim")
	if fresh == null or fresh.status in ["won", "lost"]:
		fail("'Neu starten' beginnt keine neue Runde")
	if shaded():
		fail("nach 'Neu starten' liegt noch eine dunkle Flaeche ueber dem Spiel")


## Spielt mit dem Test-Bot weiter, damit auf dem Foto etwas los ist.
func play(count: int) -> void:
	var bot = load("res://scripts/bot.gd")
	if main.get("autoplay") != null:
		main.set("autoplay", true) # 3D-Spiele lesen sonst Tastatur und Maus statt des Bots
	for i in count:
		var sim = main.get("sim")
		if sim == null or sim.status in ["won", "lost"]:
			return
		if bot != null:
			bot.act(sim)
		await process_frame


func shot(name: String) -> void:
	var folder := OS.get_environment("SHOTS_DIR")
	if folder == "":
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.get_width() > image.get_height():
		image.resize(960, 540)
	else:
		image.resize(405, 720)
	image.save_jpg(folder.path_join(name + ".jpg"), 0.8)


func fail(message: String) -> void:
	errors[message] = true


func frames(count: int) -> void:
	for i in count:
		await process_frame


## Alle sichtbaren Bedienelemente unterhalb der Hauptszene.
func controls(node: Node, found: Array) -> Array:
	if node.is_queued_for_deletion() or (node is CanvasLayer and not node.visible):
		return found
	if node is Control and node.is_visible_in_tree():
		found.append(node)
	for child in node.get_children():
		controls(child, found)
	return found


func find_button(words: Array) -> Button:
	for control in controls(main, []):
		if control is Button and not control.disabled:
			var text: String = control.text.strip_edges().to_lower()
			for word in words:
				if text == word or (word.length() > 2 and text.contains(word)):
					return control
	return null


## Halbdurchsichtige Flaeche ueber dem ganzen Bildschirm = ein Menue (oder ein vergessener Rest).
func shaded() -> bool:
	for control in controls(main, []):
		if control is ColorRect and control.color.a > 0.5 and control.color.a < 0.99:
			if control.size.x >= screen_size.x * 0.9 and control.size.y >= screen_size.y * 0.9:
				return true
	return false


func check_view() -> void:
	for control in controls(main, []):
		if not (control is Button or control is Label):
			continue
		var text: String = control.text
		var font: Font = control.get_theme_font("font")
		for i in text.length():
			var code := text.unicode_at(i)
			if code > 127 and not font.has_char(code):
				fail("Zeichen '%s' fehlt in der Schrift und erscheint als leeres Kaestchen" % text[i])
		if control is Button:
			var rect: Rect2 = control.get_global_rect()
			if not Rect2(Vector2.ZERO, screen_size).has_point(rect.get_center()):
				fail("Knopf '%s' liegt ausserhalb des Bildschirms" % control.text)


## Zustand der Simulation als Text, um "laeuft" und "steht" zu unterscheiden.
func snapshot() -> String:
	var sim = main.get("sim")
	if sim == null:
		return ""
	var values := []
	for property in sim.get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			values.append(str(sim.get(property.name)))
	return "|".join(values)
