extends SceneTree
## Bedien-Test fuer alle Spiele: klickt Start, Pause, Ende und Neustart durch.
## Meldet Zeilen "UI-FEHLER: ..." (feste Texte, damit alte und neue Fehler vergleichbar sind).

var main: Node
var errors := {}
var gates := {} # Messwerte aus den Fotos (nur im Foto-Modus), landen im Optik-Bericht
var screen_size := Vector2(720, 1280)


func _initialize() -> void:
	screen_size = Vector2(ProjectSettings.get_setting("display/window/size/viewport_width", 720),
		ProjectSettings.get_setting("display/window/size/viewport_height", 1280))
	if OS.get_environment("SHOTS_DIR") != "":
		root.scaling_3d_scale = 0.5 # Software-Rendering ist langsam: 3D etwas kleiner, Oberflaeche bleibt scharf
		root.msaa_3d = Viewport.MSAA_DISABLED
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
		await frames(30)
		if snapshot() != before:
			fail("das Spiel laeuft schon, bevor 'Start' gedrueckt wurde")
		start.pressed.emit()
		await frames(10)
		check_view()
		if shaded():
			fail("nach 'Start' liegt noch eine dunkle Flaeche ueber dem Spiel")
		var started := snapshot()
		await frames(45)
		if snapshot() == started:
			fail("nach 'Start' laeuft das Spiel nicht")

	if OS.get_environment("SHOTS_DIR") != "":
		Engine.time_scale = 2.0
		await play(420)
		Engine.time_scale = 1.0
		await shot("2-spiel")
		measure("laufendes Spiel")
		# 3D-Spiele mit umschaltbarer Kamera (Ich/Verfolger): auch die andere Ansicht fotografieren.
		var rig = main.get("rig")
		if rig != null and rig.has_method("toggle"):
			rig.toggle()
			await play(40)
			await shot("2b-kamera2")
			rig.toggle()
		if main.get("autoplay") != null:
			main.set("autoplay", false)
	await check_pause()
	for result in ["lost", "won"]:
		await check_end(result)

	for message in errors:
		print("UI-FEHLER: ", message)
	var folder := OS.get_environment("SHOTS_DIR")
	if folder != "":
		var file := FileAccess.open(folder.path_join("gates.txt"), FileAccess.WRITE)
		for message in gates:
			file.store_line("BILD-FEHLER: " + message)
		file.close()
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
	analyze(image, name)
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
	check_mobile()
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
			elif rect.end.y > screen_size.y + 2.0 or rect.end.x > screen_size.x + 2.0:
				fail("Knopf '%s' ragt aus dem Bild (Menue zu lang: weniger Knoepfe oder kleinere Abstaende)" % control.text)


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


## Bildmessung ohne KI: findet uebersteuerte, verdeckte, zu dunkle oder fast einfarbige Bilder.
func analyze(image: Image, name: String) -> void:
	if name.begins_with("1-") or name.begins_with("3-") or name.begins_with("4-"):
		return # Menues liegen bewusst unter einer dunklen Flaeche; geprueft wird das laufende Spiel
	var small := image.duplicate() as Image
	small.resize(64, 36, Image.INTERPOLATE_BILINEAR)
	var total := 0.0
	var squares := 0.0
	var bright := 0
	var neon := 0
	var black := 0
	var bins := {}
	var centre := {}
	var count := 0
	var centre_count := 0
	for y in 36:
		for x in 64:
			var c := small.get_pixel(x, y)
			var luma := c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722
			total += luma
			squares += luma * luma
			if luma > 0.9:
				bright += 1
			if c.s > 0.85 and c.v > 0.85:
				neon += 1
			if luma < 0.02:
				black += 1
			count += 1
			var key := Vector3i(int(c.r * 4.0), int(c.g * 4.0), int(c.b * 4.0))
			bins[key] = bins.get(key, 0) + 1
			if x >= 19 and x < 45 and y >= 11 and y < 25:
				centre[key] = centre.get(key, 0) + 1
				centre_count += 1
	var mean := total / count
	var spread := sqrt(maxf(squares / count - mean * mean, 0.0))
	var top := 0
	for key in bins:
		top = maxi(top, bins[key])
	var centre_top := 0
	for key in centre:
		centre_top = maxi(centre_top, centre[key])
	var label := "Foto '%s'" % name
	if float(bright) / count > 0.2:
		gate("%s ist ueberbelichtet: %d%% des Bildes sind fast weiss. Licht herunter: World.build-Overrides sun_energy/ambient/exposure pruefen, Bodenfarbe dunkler, Glow aus." % [label, 100 * bright / count])
	if float(neon) / count > 0.12:
		gate("%s: %d%% des Bildes sind grelle Signalfarbe (z.B. ein riesiger Strahl oder Effekt). Effekte kleiner, halbtransparent und kuerzer machen." % [label, 100 * neon / count])
	if float(black) / count > 0.12 and mean > 0.07:
		gate("%s: %d%% des Bildes sind reines Schwarz, vermutlich ein falsch skaliertes Bedienelement oder eine fehlende Textur (z.B. ein riesiger Ring, ein Bild ohne Groesse). Groessen in Pixeln pruefen." % [label, 100 * black / count])
	if mean < 0.07:
		gate("%s ist fast schwarz (mittlere Helligkeit %.2f). Mehr Licht (ambient, sun_energy) oder helleren Himmel." % [label, mean])
	if spread < 0.05:
		gate("%s ist fast einfarbig (Kontrast %.2f): Es fehlt Licht und Schatten, Struktur oder Farbunterschied." % [label, spread])
	if float(top) / count > 0.5:
		gate("%s: eine einzige Farbe fuellt %d%% des Bildes. Ein Modell, ein Nebel oder der Boden verdeckt die Sicht; Modellhoehen (Models.make) und Kameraabstand pruefen." % [label, 100 * top / count])
	if float(centre_top) / centre_count > 0.6:
		gate("%s: die Bildmitte besteht zu %d%% aus einer Farbe. Etwas steht direkt vor der Kamera oder ist viel zu gross." % [label, 100 * centre_top / centre_count])


func gate(message: String) -> void:
	gates[message] = true
	errors["BILD: " + message] = true


## Last des laufenden Spiels (nur mit echtem Renderer messbar).
func measure(label: String) -> void:
	var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var primitives := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var nodes := root.get_tree().get_node_count()
	print("MESSUNG %s: %d Zeichenaufrufe, %d Dreiecke, %d Knoten" % [label, calls, primitives, nodes])
	if calls > 1200:
		gate("%s: %d Zeichenaufrufe pro Bild (Handy-Grenze 1200). Gleiche Objekte zusammenfassen (MultiMesh), weniger Einzelteile, Schatten sparsam." % [label, calls])
	if primitives > 900000:
		gate("%s: %d Dreiecke pro Bild (Handy-Grenze 900000). Einfachere Modelle, weniger Teile, FORMA-Modelle mit segs=12." % [label, primitives])
	if nodes > 3500:
		gate("%s: %d Knoten im Spiel (Grenze 3500). Gegner, Effekte und Geschosse nach Gebrauch freigeben." % [label, nodes])


## Handy-Tauglichkeit: Knoepfe gross genug, Text lesbar, nichts liegt uebereinander.
func check_mobile() -> void:
	var items := []
	for control in controls(main, []):
		if (control is Button or (control is Label and control.text.strip_edges() != "")) \
				and control.size.x > 1.0 and control.size.y > 1.0:
			items.append(control)
	items = items.filter(func(c): return not c.has_meta("toast"))
	for control in items:
		if control is Button:
			var rect: Rect2 = control.get_global_rect()
			if rect.size.y < 56.0 or rect.size.x < 56.0:
				fail("Knopf '%s' ist fuers Handy zu klein (mindestens 56x56 Pixel)" % control.text)
		elif control.get_theme_font_size("font_size") < 18:
			fail("Text '%s' ist fuers Handy zu klein (mindestens Schriftgroesse 18)" % control.text.left(20))
	for i in items.size():
		for j in range(i + 1, items.size()):
			var a: Control = items[i]
			var b: Control = items[j]
			if a is Label and b is Label:
				continue
			if a.is_ancestor_of(b) or b.is_ancestor_of(a) or layer_of(a) != layer_of(b):
				continue # ein Menue ueber dem Spiel darf die Spielanzeige verdecken
			var overlap := a.get_global_rect().intersection(b.get_global_rect())
			var smaller := minf(a.get_global_rect().get_area(), b.get_global_rect().get_area())
			if smaller > 0.0 and overlap.get_area() / smaller > 0.35:
				fail("Zwei Bedienelemente liegen uebereinander: '%s' und '%s'" % [str(a.get("text")).left(20), str(b.get("text")).left(20)])


func layer_of(node: Node) -> int:
	while node != null:
		if node is CanvasLayer:
			return node.layer
		node = node.get_parent()
	return 0
