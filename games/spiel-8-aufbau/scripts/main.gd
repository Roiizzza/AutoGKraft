extends Node3D
## Darstellung und Eingabe des Stadtbau-Spiels.
## Linksklick baut oder reisst ab, rechte Maustaste ziehen dreht die Ansicht, Mausrad zoomt,
## WASD verschiebt, Esc pausiert. Unten waehlst du das Gebaeude. Handy: Tippen, Knoepfe < > + -.

const Sim = preload("res://scripts/sim.gd")
const Ui = preload("res://kit/ui.gd")
const Sfx = preload("res://kit/sfx.gd")
const Save = preload("res://kit/save.gd")
const World = preload("res://kit/world.gd")
const Models = preload("res://kit/models.gd")
const ChaseCam = preload("res://kit/chase_cam.gd")
const Hud = preload("res://kit/hud.gd")
const Fx3d = preload("res://kit/fx3d.gd")

var config: Dictionary
var sim: Sim
var menu: VBoxContainer
var cam
var hud
var selected := "house"
var autoplay := false
var _tool_buttons := {}
var _cursor: MeshInstance3D
var _cursor_cell := Vector2i(-1, -1)
var _city: Node3D
var _built_version := -1
var _rotating := false
var _clock := 0.0
var _last_pop_toast := 0


func _ready() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	sim = Sim.new(config)
	World.build(self, "tag", {"fog_density": 0.0015})
	_build_ground()
	_city = Node3D.new()
	add_child(_city)
	cam = ChaseCam.new()
	add_child(cam)
	cam.mode = "orbit"
	cam.distance = 22.0
	cam.orbit_pitch = 0.95
	_build_cursor()
	hud = Hud.new()
	add_child(hud)
	hud.add_bar("pop", Rect2(24, 24, 320, 24), Color("#58c46a"))
	hud.add_text("money", Vector2(24, 54), 30)
	hud.add_text("pop", Vector2(24, 94), 26)
	hud.add_text("time", Vector2(24, 128), 22)
	hud.add_pause(_pause)
	hud.add_hint("Linksklick: bauen   Rechte Maustaste ziehen: drehen   Mausrad: zoomen   WASD: verschieben", 614.0)
	_build_toolbar()
	_build_view_buttons()
	_show_start()


func _world(c: Vector2i) -> Vector3:
	var cell := float(config["cell"])
	var half := sim.size() * cell / 2.0
	return Vector3(c.x * cell - half + cell / 2.0, 0.0, c.y * cell - half + cell / 2.0)


func _build_ground() -> void:
	var cell := float(config["cell"])
	for x in sim.size():
		for z in sim.size():
			var tile := Models.make_sized("stadt/grass", Vector3(cell, 0.1, cell))
			Models.tint(tile, Color(0.72, 0.92, 0.6))
			tile.position = _world(Vector2i(x, z)) + Vector3(0, -0.1, 0)
			add_child(tile)
	var base := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(300, 300)
	base.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#4f8a3c")
	base.material_override = mat
	base.position = Vector3(0, -0.12, 0)
	add_child(base)


func _build_cursor() -> void:
	_cursor = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(float(config["cell"]), float(config["cell"]))
	_cursor.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.3, 1.0, 0.3, 0.45)
	_cursor.material_override = mat
	_cursor.visible = false
	add_child(_cursor)


func _build_toolbar() -> void:
	var names: Array = config["order"] + ["abriss"]
	var x := 24.0
	for key: String in names:
		var label := "Abriss" if key == "abriss" else "%s %d" % [config["types"][key]["name"], int(config["types"][key]["cost"])]
		var b := Ui.button(hud, label, Rect2(x, 648, 170, 56), "blue" if key != "abriss" else "red")
		b.add_theme_font_size_override("font_size", 22)
		b.pressed.connect(func():
			selected = key
			_refresh_tools())
		_tool_buttons[key] = b
		x += 178.0
	_refresh_tools()


func _refresh_tools() -> void:
	for key: String in _tool_buttons:
		_tool_buttons[key].modulate = Color(1.25, 1.25, 0.9) if key == selected else Color(0.8, 0.8, 0.8)


func _build_view_buttons() -> void:
	var defs := [["<", -0.3, 0.0, 0.0], [">", 0.3, 0.0, 0.0], ["+", 0.0, 0.0, 0.85], ["-", 0.0, 0.0, 1.18]]
	var x := 24.0
	for d in defs:
		var b := Ui.button(hud, d[0], Rect2(x, 170, 56, 56), "grey")
		b.pressed.connect(func():
			cam.orbit_by(d[1], d[2])
			if d[3] != 0.0:
				cam.zoom_by(d[3]))
		x += 62.0


func _show_start() -> void:
	menu = Ui.info_screen(self, "Mini-Stadt", ["Baue Straßen, Häuser, Läden und Türme.",
		"Gebäude brauchen eine Straße direkt daneben.", "Läden brauchen Einwohner. Parks und Brunnen machen Häuser besser.",
		"Erreiche %d Einwohner vor Ablauf der Zeit." % int(config["pop_goal"])], "Start", _start)
	var best: float = Save.read("best_time", 0.0)
	if best > 0.0:
		Ui.label(menu, "Bestzeit: %d s" % int(best), Vector2.ZERO, 26)


func _show_end(title: String) -> void:
	menu = Ui.screen(self, title)
	Ui.label(menu, "Einwohner: %d   Zeit: %d s" % [sim.score, int(sim.time)], Vector2.ZERO, 28)
	Ui.menu_button(menu, "Neu starten", "green").pressed.connect(_start)


func _start() -> void:
	_close_menu()
	sim = Sim.new(config)
	_built_version = -1
	_last_pop_toast = 0
	hud.toast("Baue los!")


func _pause() -> void:
	if menu != null:
		return
	menu = Ui.screen(self, "Pause")
	Ui.menu_button(menu, "Weiter", "green").pressed.connect(_close_menu)
	Ui.menu_button(menu, "Neu starten", "yellow").pressed.connect(_start)


func _close_menu() -> void:
	if menu != null:
		menu.get_meta("screen").queue_free()
		menu = null


## Zelle unter der Maus: Strahl von der Kamera auf die Bodenebene.
func _cell_under(pos: Vector2) -> Vector2i:
	var from: Vector3 = cam.camera.project_ray_origin(pos)
	var dir: Vector3 = cam.camera.project_ray_normal(pos)
	if absf(dir.y) < 0.0001:
		return Vector2i(-1, -1)
	var t := -from.y / dir.y
	if t < 0.0:
		return Vector2i(-1, -1)
	var hit := from + dir * t
	var cell := float(config["cell"])
	var half := sim.size() * cell / 2.0
	var c := Vector2i(int(floor((hit.x + half) / cell)), int(floor((hit.z + half) / cell)))
	return c if sim.inside(c) else Vector2i(-1, -1)


func _unhandled_input(event: InputEvent) -> void:
	if menu != null:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_act_on(_cell_under(event.position))
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_rotating = event.pressed
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			cam.zoom_by(0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			cam.zoom_by(1.1)
	elif event is InputEventMouseMotion:
		_cursor_cell = _cell_under(event.position)
		if _rotating:
			cam.orbit_by(-event.relative.x * 0.01, event.relative.y * 0.006)
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_pause()


func _act_on(c: Vector2i) -> void:
	if not sim.inside(c):
		return
	if selected == "abriss":
		sim.remove(c)
	else:
		sim.place(c, selected)


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_clock += dt
	if menu == null:
		if not autoplay:
			_pan(dt)
		sim.step(dt)
		_play_events()
		if sim.status != "playing":
			Sfx.play(self, "confirm" if sim.status == "won" else "lose")
			if sim.status == "won" and (float(Save.read("best_time", 0.0)) == 0.0 or sim.time < float(Save.read("best_time", 0.0))):
				Save.store("best_time", snappedf(sim.time, 1.0))
			_show_end("Stadt geschafft!" if sim.status == "won" else "Zeit abgelaufen")
	if _built_version != sim.version:
		_rebuild_city()
	cam.follow(Vector3.ZERO, 0.0, dt)
	_update_cursor()
	_update_hud()


func _pan(dt: float) -> void:
	var v := Vector3.ZERO
	v.x = float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
	v.z = float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
	if v != Vector3.ZERO:
		var turn := Basis(Vector3.UP, cam.orbit_yaw)
		cam.pan(turn * v.normalized() * 12.0 * dt)


func _play_events() -> void:
	for e: Dictionary in sim.events:
		match e["t"]:
			"build":
				var p := _world(e["cell"])
				Fx3d.ring(self, p + Vector3(0, 0.05, 0), Color("#ffffff"), 1.6)
				Fx3d.burst(self, p + Vector3(0, 0.6, 0), Color("#ffd86b"), 10)
				Sfx.play(self, "city_placement-a" if e["type"] != "road" else "city_placement-b", -4.0)
			"remove":
				Fx3d.burst(self, _world(e["cell"]) + Vector3(0, 0.6, 0), Color("#c9c9c9"), 12)
				Sfx.play(self, "city_removal-a", -4.0)
			"deny":
				Sfx.play(self, "error", -8.0)
				hud.toast("Geht nicht", 0.6)
			"milestone":
				hud.toast("%d Einwohner!" % e["pop"])
				Sfx.play(self, "powerup")
	sim.events.clear()


## Bei jeder Aenderung die Stadt neu aufbauen; Strassen drehen sich nach ihren Nachbarn.
func _rebuild_city() -> void:
	_built_version = sim.version
	for child in _city.get_children():
		child.queue_free()
	var scale := float(config["cell"])
	for x in sim.size():
		for z in sim.size():
			var c := Vector2i(x, z)
			var type := sim.type_at(c)
			if type == "":
				continue
			var node: Node3D
			if type == "road":
				node = _road_tile(c)
			else:
				node = Models.make(String(config["types"][type]["model"]), 0.0, scale)
				if type in ["house", "shop", "tower"]:
					var active: bool = sim.has_road_next_to(c)
					if not active:
						Models.tint(node, Color(0.55, 0.55, 0.55))
			node.position = _world(c)
			_city.add_child(node)


func _road_tile(c: Vector2i) -> Node3D:
	var n: bool = sim.type_at(c + Vector2i(0, -1)) == "road"
	var e: bool = sim.type_at(c + Vector2i(1, 0)) == "road"
	var s: bool = sim.type_at(c + Vector2i(0, 1)) == "road"
	var w: bool = sim.type_at(c + Vector2i(-1, 0)) == "road"
	var count := int(n) + int(e) + int(s) + int(w)
	var model := "stadt/road-straight"
	var turns := 0 # Vierteldrehungen
	if count == 4:
		model = "stadt/road-intersection"
	elif count == 3:
		model = "stadt/road-split"
		turns = 0 if not n else (1 if not w else (2 if not s else 3))
	elif count == 2 and not ((n and s) or (e and w)):
		model = "stadt/road-corner"
		if w and s:
			turns = 0
		elif s and e:
			turns = 1
		elif e and n:
			turns = 2
		else:
			turns = 3
	else:
		turns = 1 if (e or w) and not (n or s) else 0
	var node := Models.make(model, 0.0, float(config["cell"]))
	node.rotation_degrees.y = turns * 90.0
	return node


func _update_cursor() -> void:
	_cursor.visible = menu == null and sim.inside(_cursor_cell)
	if _cursor.visible:
		_cursor.position = _world(_cursor_cell) + Vector3(0, 0.08, 0)
		var free := sim.type_at(_cursor_cell) == ""
		var ok := (selected == "abriss" and not free) or (selected != "abriss" and free and sim.money >= sim.cost_of(selected))
		(_cursor.material_override as StandardMaterial3D).albedo_color = Color(0.3, 1.0, 0.3, 0.45) if ok else Color(1.0, 0.3, 0.3, 0.45)


func _update_hud() -> void:
	hud.set_bar("pop", float(sim.score) / float(config["pop_goal"]))
	hud.set_text("money", "Geld %d  (+%.1f/s)" % [int(sim.money), sim.income])
	hud.set_text("pop", "Einwohner %d / %d" % [sim.score, int(config["pop_goal"])])
	hud.set_text("time", "Zeit %d s" % int(maxf(0.0, float(config["time_limit"]) - sim.time)))
