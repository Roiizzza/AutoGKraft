extends RefCounted
## Einstellungen, dauerhaft gespeichert. Alle Spiele bekommen sie automatisch:
## World.build wendet sie an, Ui haengt "Einstellungen" an Start- und Pausenmenue (siehe menu.gd).
## Lesen: Settings.value("sens"). Schluessel: master, sfx, sens, fov, quality, fps, show_fps, shake, invert_y

const Save = preload("res://kit/save.gd")

const DEFAULTS := {
	"master": 1.0, "sfx": 1.0, "sens": 1.0, "fov": 75, "quality": "auto", "fps": 60,
	"show_fps": false, "shake": 1.0, "invert_y": false,
}
const QUALITY := ["niedrig", "mittel", "hoch"]


static func value(key: String) -> Variant:
	return Save.read("set_" + key, DEFAULTS[key])


static func put(key: String, v: Variant) -> void:
	Save.store("set_" + key, v)


## "auto" waehlt je nach Geraet: Handy und Browser mittel, Computer hoch.
static func quality() -> String:
	var q := str(value("quality"))
	if q in QUALITY:
		return q
	return "mittel" if (OS.has_feature("mobile") or OS.has_feature("web")) else "hoch"


## Wendet alles auf Fenster, Licht und Ton an. root: ein Knoten im Spielbaum.
static func apply(root: Node) -> void:
	if not root.is_inside_tree():
		root.tree_entered.connect(func(): apply(root), CONNECT_ONE_SHOT)
		return
	var q := quality()
	var viewport := root.get_viewport()
	viewport.scaling_3d_scale = {"niedrig": 0.6, "mittel": 0.85, "hoch": 1.0}[q]
	viewport.msaa_3d = {"niedrig": Viewport.MSAA_DISABLED, "mittel": Viewport.MSAA_2X, "hoch": Viewport.MSAA_4X}[q]
	Engine.max_fps = int(value("fps"))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(value("master")), 0.0001)))
	for node in root.get_tree().root.find_children("*", "", true, false):
		if node is DirectionalLight3D:
			node.shadow_enabled = q != "niedrig"
		elif node is WorldEnvironment and node.environment != null:
			node.environment.glow_enabled = q == "hoch"
			node.environment.fog_enabled = q != "niedrig" or node.environment.fog_density > 0.0
	_overlay(root)


## FPS- und Lastanzeige (Entwicklermenue oder Einstellung "FPS anzeigen").
static func _overlay(root: Node) -> void:
	var tree := root.get_tree()
	var old := tree.root.get_node_or_null("LastAnzeige")
	if not bool(value("show_fps")):
		if old != null:
			old.queue_free()
		return
	if old != null:
		return
	var layer := CanvasLayer.new()
	layer.name = "LastAnzeige"
	layer.layer = 100
	var label := Label.new()
	label.position = Vector2(8, 8)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	label.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(label)
	tree.root.add_child(layer)
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.process_mode = Node.PROCESS_MODE_ALWAYS
	timer.timeout.connect(func():
		label.text = "%d FPS | %d Aufrufe | %dk Dreiecke | %d Knoten" % [Engine.get_frames_per_second(),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
			tree.get_node_count()])
	layer.add_child(timer)
