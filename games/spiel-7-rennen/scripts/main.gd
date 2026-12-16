extends Node3D
## Darstellung und Eingabe des 3D-Rennspiels. Steuerung: W/Pfeil hoch Gas, S Bremse/Rueckwaerts,
## A/D lenken, Esc Pause. Handy: Stick (links/rechts lenkt, Gas automatisch, nach unten bremst).

const Sim = preload("res://scripts/sim.gd")
const Ui = preload("res://kit/ui.gd")
const Sfx = preload("res://kit/sfx.gd")
const Save = preload("res://kit/save.gd")
const World = preload("res://kit/world.gd")
const Level = preload("res://kit/level.gd")
const Track = preload("res://kit/track.gd")
const ChaseCam = preload("res://kit/chase_cam.gd")
const Models = preload("res://kit/models.gd")
const Hud = preload("res://kit/hud.gd")
const Minimap = preload("res://kit/minimap.gd")
const Input3D = preload("res://kit/input3d.gd")
const Fx3d = preload("res://kit/fx3d.gd")

var config: Dictionary
var sim: Sim
var menu: VBoxContainer
var cam
var hud
var input
var minimap
var autoplay := false
var _car: Node3D
var _rival_nodes: Array[Node3D] = []
var _clock := 0.0
var _smoke_t := 0.0
var _motor_t := 0.0
var _hud_visible := true
var _track_index: int = 0
var _track_cfg: Dictionary
var _hint_index: int = 0
var _hints: Array = [
	"Lenke mit dem Stick oder A/D",
	"Gas gibt das Auto automatisch",
	"Boost: Leertaste / Tippe rechts",
	"Vermeide den Sand am Streckenrand",
	"Sandsturm ab Runde 2: Gegenlenken!"
]
var _storm_active: bool = false
var _storm_timer: float = 0.0
var _storm_particles_t: float = 0.0


func _ready() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	_show_start()


func _add_clouds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 12:
		var cloud := Models.make("plattformer/cloud", rng.randf_range(6.0, 10.0))
		cloud.position = Vector3(rng.randf_range(-200.0, 200.0), rng.randf_range(35.0, 55.0), rng.randf_range(-200.0, 200.0))
		cloud.rotation.y = deg_to_rad(rng.randf_range(0.0, 360.0))
		cloud.rotation.x = deg_to_rad(rng.randf_range(-15.0, 15.0))
		add_child(cloud)

func _show_track_select() -> void:
	_set_hud_visible(false)
	menu = Ui.screen(self, "Strecke wählen")
	var tracks: Array = config["tracks"]
	var track_infos: Array = [
		{"desc": "Weite Dünen, weicher Sand. Viele Offroad-Zonen, lange Geraden für Boost.", "length": "~900 m"},
		{"desc": "Enge Felswände, harter Boden. Scharfe Kurven, Windböen in Engpässen.", "length": "~750 m"},
		{"desc": "Palmen, Wasser, fester Sand. Wechselnd fester/loser Sand, Sprungschanzen.", "length": "~800 m"}
	]
	for i in tracks.size():
		var t: Dictionary = tracks[i]
		var info: Dictionary = track_infos[i]
		var card := HBoxContainer.new()
		card.add_theme_constant_override("separation", 16)
		card.custom_minimum_size = Vector2(500, 120)
		menu.add_child(card)
		
		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 4)
		vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_child(vbox)
		
		var name_label := Ui.label(vbox, t["name"], Vector2.ZERO, 32)
		name_label.add_theme_color_override("font_color", Color("#ffd86b"))
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		
		var desc_label := Ui.label(vbox, info["desc"], Vector2.ZERO, 20)
		desc_label.add_theme_color_override("font_color", Color("#b8c8d8"))
		desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_label.custom_minimum_size.x = 320
		
		var stats_label := Ui.label(vbox, "Länge: %s   %d Runden   Zeitlimit: %d s" % [info["length"], int(t["laps"]), int(t["time_limit"])], Vector2.ZERO, 18)
		stats_label.add_theme_color_override("font_color", Color("#98a8b8"))
		stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		
		var btn := Ui.button(card, "Wählen", Rect2(0, 0, 120, 60), "blue")
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var idx: int = i
		btn.pressed.connect(_on_track_selected.bind(idx))
	
	Ui.menu_button(menu, "Zurück", "grey").pressed.connect(_show_start)

func _on_track_selected(track_index: int) -> void:
	_track_index = track_index
	_track_cfg = config["tracks"][_track_index]
	_close_menu()
	_start_race()
	_build_track()

func _build_track() -> void:
	var world_name: String = "tag"
	var overrides: Dictionary = {}
	match _track_cfg["name"]:
		"Canyon":
			world_name = "abend"
			overrides = {"fog_density": 0.0, "sun_energy": 1.0, "ambient": 0.4}
		"Oase":
			world_name = "tag"
			overrides = {"fog_density": 0.002, "sun_energy": 1.2, "ambient": 0.5}
		_:
			world_name = "tag"
			overrides = {"fog_density": 0.002, "sun_energy": 1.3, "ambient": 0.5}
	World.build(self, world_name, overrides)
	Level.ground(self, 400.0, Color("#c9b896"))
	_add_clouds()
	Track.build(self, sim.centerline, float(_track_cfg["road_width"]))
	Track.trees(self, sim.centerline, float(_track_cfg["road_width"]) / 2.0 + 4.0, "stadt/grass-trees-tall", 3.5, 5, 3)
	_add_track_deco()
	_add_boost_barrels()
	var finish := Models.make_sized("rennen/track-finish", Vector3(float(_track_cfg["road_width"]) + 3.0, 6.0, 5.0))
	finish.position = Vector3(sim.centerline[0].x, 0.0, sim.centerline[0].y)
	finish.rotation.y = Sim._yaw_of(sim.tangents[0])
	add_child(finish)

func _add_track_deco() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var n := sim.centerline.size()
	var road_w := float(_track_cfg["road_width"])
	
	var kaktus_mesh := Models.make("custom/kaktus", 2.5)
	var palme_mesh := Models.make("custom/palme", 4.0)
	var felsbogen_mesh := Models.make("custom/felsbogen", 3.0)
	var ruine_mesh := Models.make("custom/ruine", 3.0)
	var rampe_mesh := Models.make("custom/duenenrampe", 0.5)
	
	var kaktus_multimesh := MultiMesh.new()
	var palme_multimesh := MultiMesh.new()
	var felsbogen_multimesh := MultiMesh.new()
	var ruine_multimesh := MultiMesh.new()
	var rampe_multimesh := MultiMesh.new()
	
	for mm in [kaktus_multimesh, palme_multimesh, felsbogen_multimesh, ruine_multimesh, rampe_multimesh]:
		mm.transform_format = MultiMesh.TRANSFORM_3D
	
	match _track_cfg["name"]:
		"Dünen-Meer":
			var kaktus_positions: Array[Transform3D] = []
			for i in range(0, n, max(1, int(n / 80))):
				var t := (sim.centerline[(i + 1) % n] - sim.centerline[i]).normalized()
				var normal := Vector2(-t.y, t.x)
				for side in [-1.0, 1.0]:
					if kaktus_positions.size() >= 80:
						break
					if rng.randf() < 0.3:
						continue
					var p: Vector2 = sim.centerline[i] + normal * side * (road_w / 2.0 + 4.0 + rng.randf_range(0.0, 12.0))
					var tr := Transform3D.IDENTITY
					tr.basis = Basis(Vector3.UP, rng.randf_range(0, TAU))
					tr.origin = Vector3(p.x, 0.0, p.y)
					var scale := rng.randf_range(0.6, 1.4)
					tr.basis = tr.basis.scaled(Vector3(scale, scale, scale))
					kaktus_positions.append(tr)
				if kaktus_positions.size() >= 80:
					break
			kaktus_multimesh.mesh = kaktus_mesh.get_child(0).get_child(0).mesh.duplicate() if kaktus_mesh.get_child(0).get_child(0) is MeshInstance3D else BoxMesh.new()
			if kaktus_mesh.get_child(0).get_child(0) is MeshInstance3D:
				kaktus_multimesh.mesh = (kaktus_mesh.get_child(0).get_child(0) as MeshInstance3D).mesh
				kaktus_multimesh.mesh.surface_set_material(0, (kaktus_mesh.get_child(0).get_child(0) as MeshInstance3D).material_override)
			kaktus_multimesh.instance_count = kaktus_positions.size()
			for idx in range(kaktus_positions.size()):
				kaktus_multimesh.set_instance_transform(idx, kaktus_positions[idx])
			var kaktus_mi := MultiMeshInstance3D.new()
			kaktus_mi.multimesh = kaktus_multimesh
			add_child(kaktus_mi)
			
		"Canyon":
			var felsbogen_positions: Array[Transform3D] = []
			var ruine_positions_canyon: Array[Transform3D] = []
			for i in range(0, n, max(1, int(n / 4))):
				if felsbogen_positions.size() >= 4:
					break
				if i + 16 >= n:
					continue
				var t := (sim.centerline[(i + 1) % n] - sim.centerline[i]).normalized()
				var normal := Vector2(-t.y, t.x)
				var p := sim.centerline[i] + normal * 1.0 * (road_w / 2.0 + 6.0)
				var tr := Transform3D.IDENTITY
				tr.basis = Basis(Vector3.UP, Sim._yaw_of(t))
				tr.origin = Vector3(p.x, 0.0, p.y)
				felsbogen_positions.append(tr)
			for i in range(0, n, max(1, int(n / 6))):
				if ruine_positions_canyon.size() >= 6:
					break
				var t := (sim.centerline[(i + 1) % n] - sim.centerline[i]).normalized()
				var normal := Vector2(-t.y, t.x)
				var p: Vector2 = sim.centerline[i] + normal * 1.0 * (road_w / 2.0 + 10.0)
				var tr := Transform3D.IDENTITY
				tr.basis = Basis(Vector3.UP, rng.randf_range(0, TAU))
				tr.origin = Vector3(p.x, 0.0, p.y)
				ruine_positions_canyon.append(tr)
			
			felsbogen_multimesh.mesh = felsbogen_mesh.get_child(0).get_child(0).mesh.duplicate() if felsbogen_mesh.get_child(0).get_child(0) is MeshInstance3D else BoxMesh.new()
			if felsbogen_mesh.get_child(0).get_child(0) is MeshInstance3D:
				felsbogen_multimesh.mesh = (felsbogen_mesh.get_child(0).get_child(0) as MeshInstance3D).mesh
				felsbogen_multimesh.mesh.surface_set_material(0, (felsbogen_mesh.get_child(0).get_child(0) as MeshInstance3D).material_override)
			felsbogen_multimesh.instance_count = felsbogen_positions.size()
			for idx in range(felsbogen_positions.size()):
				felsbogen_multimesh.set_instance_transform(idx, felsbogen_positions[idx])
			var felsbogen_mi := MultiMeshInstance3D.new()
			felsbogen_mi.multimesh = felsbogen_multimesh
			add_child(felsbogen_mi)
			
			ruine_multimesh.mesh = ruine_mesh.get_child(0).get_child(0).mesh.duplicate() if ruine_mesh.get_child(0).get_child(0) is MeshInstance3D else BoxMesh.new()
			if ruine_mesh.get_child(0).get_child(0) is MeshInstance3D:
				ruine_multimesh.mesh = (ruine_mesh.get_child(0).get_child(0) as MeshInstance3D).mesh
				ruine_multimesh.mesh.surface_set_material(0, (ruine_mesh.get_child(0).get_child(0) as MeshInstance3D).material_override)
			ruine_multimesh.instance_count = ruine_positions_canyon.size()
			for idx in range(ruine_positions_canyon.size()):
				ruine_multimesh.set_instance_transform(idx, ruine_positions_canyon[idx])
			var ruine_mi := MultiMeshInstance3D.new()
			ruine_mi.multimesh = ruine_multimesh
			add_child(ruine_mi)
			
		"Oase":
			var palme_positions: Array[Transform3D] = []
			for i in range(0, n, max(1, int(n / 30))):
				if palme_positions.size() >= 30:
					break
				if rng.randf() < 0.4:
					continue
				var t := (sim.centerline[(i + 1) % n] - sim.centerline[i]).normalized()
				var normal := Vector2(-t.y, t.x)
				for side in [-1.0, 1.0]:
					if palme_positions.size() >= 30:
						break
					var p: Vector2 = sim.centerline[i] + normal * side * (road_w / 2.0 + 5.0 + rng.randf_range(0.0, 8.0))
					var tr := Transform3D.IDENTITY
					tr.basis = Basis(Vector3.UP, rng.randf_range(0, TAU))
					tr.origin = Vector3(p.x, 0.0, p.y)
					palme_positions.append(tr)
				if palme_positions.size() >= 30:
					break
			
			var rampe_positions: Array[Transform3D] = []
			for jump_idx in _track_cfg["jumps"]:
				if jump_idx < n:
					var t := (sim.centerline[(jump_idx + 1) % n] - sim.centerline[jump_idx]).normalized()
					var p := sim.centerline[jump_idx]
					var tr := Transform3D.IDENTITY
					tr.basis = Basis(Vector3.UP, Sim._yaw_of(t))
					tr.origin = Vector3(p.x, 0.0, p.y)
					rampe_positions.append(tr)
			
			var ruine_positions_oase: Array[Transform3D] = []
			for i in range(0, n, max(1, int(n / 6))):
				if ruine_positions_oase.size() >= 6:
					break
				var t := (sim.centerline[(i + 1) % n] - sim.centerline[i]).normalized()
				var normal := Vector2(-t.y, t.x)
				var p := sim.centerline[i] + normal * 1.0 * (road_w / 2.0 + 12.0)
				var tr := Transform3D.IDENTITY
				tr.basis = Basis(Vector3.UP, rng.randf_range(0, TAU))
				tr.origin = Vector3(p.x, 0.0, p.y)
				ruine_positions_oase.append(tr)
			
			palme_multimesh.mesh = palme_mesh.get_child(0).get_child(0).mesh.duplicate() if palme_mesh.get_child(0).get_child(0) is MeshInstance3D else BoxMesh.new()
			if palme_mesh.get_child(0).get_child(0) is MeshInstance3D:
				palme_multimesh.mesh = (palme_mesh.get_child(0).get_child(0) as MeshInstance3D).mesh
				palme_multimesh.mesh.surface_set_material(0, (palme_mesh.get_child(0).get_child(0) as MeshInstance3D).material_override)
			palme_multimesh.instance_count = palme_positions.size()
			for idx in range(palme_positions.size()):
				palme_multimesh.set_instance_transform(idx, palme_positions[idx])
			var palme_mi := MultiMeshInstance3D.new()
			palme_mi.multimesh = palme_multimesh
			add_child(palme_mi)
			
			rampe_multimesh.mesh = rampe_mesh.get_child(0).get_child(0).mesh.duplicate() if rampe_mesh.get_child(0).get_child(0) is MeshInstance3D else BoxMesh.new()
			if rampe_mesh.get_child(0).get_child(0) is MeshInstance3D:
				rampe_multimesh.mesh = (rampe_mesh.get_child(0).get_child(0) as MeshInstance3D).mesh
				rampe_multimesh.mesh.surface_set_material(0, (rampe_mesh.get_child(0).get_child(0) as MeshInstance3D).material_override)
			rampe_multimesh.instance_count = rampe_positions.size()
			for idx in range(rampe_positions.size()):
				rampe_multimesh.set_instance_transform(idx, rampe_positions[idx])
			var rampe_mi := MultiMeshInstance3D.new()
			rampe_mi.multimesh = rampe_multimesh
			add_child(rampe_mi)
			
			ruine_multimesh.instance_count = ruine_positions_oase.size()
			for idx in range(ruine_positions_oase.size()):
				ruine_multimesh.set_instance_transform(idx, ruine_positions_oase[idx])
			var ruine_mi2 := MultiMeshInstance3D.new()
			ruine_mi2.multimesh = ruine_multimesh
			add_child(ruine_mi2)

func _add_boost_barrels() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for b in _track_cfg["boosts"]:
		var bi: int = b
		if bi < sim.centerline.size():
			var t := sim.tangents[bi]
			var normal := Vector2(-t.y, t.x)
			var p := sim.centerline[bi] + normal * 2.5
			var fass := Models.make("custom/fass", 1.0)
			fass.position = Vector3(p.x, 0.0, p.y)
			fass.rotation_degrees.y = rng.randf_range(0, 360)
			add_child(fass)

func _start_race() -> void:
	for n in _rival_nodes:
		n.queue_free()
	_rival_nodes.clear()
	sim = Sim.new(config, _track_index)
	_car = Models.make("rennen/vehicle-truck-red", 1.3)
	add_child(_car)
	for r: Dictionary in _track_cfg["rivals"]:
		var node := Models.make(String(r["color"]), 1.3)
		add_child(node)
		_rival_nodes.append(node)
	cam = ChaseCam.new()
	add_child(cam)
	cam.mode = "chase"
	cam.distance = 7.5
	cam.height = 3.2
	hud = Hud.new()
	add_child(hud)
	hud.add_bar("boost", Rect2(24, 24, 260, 20), Color("#ffb13d"))
	hud.add_text("speed", Vector2(24, 50), 34)
	hud.add_text("lap", Vector2(24, 94), 26)
	hud.add_text("place", Vector2(24, 128), 26)
	hud.add_text("time", Vector2(1010, 24), 26)
	hud.add_pause(_pause)
	hud.add_hint("W: Gas   S: Bremse   A/D: lenken   Esc: Pause")
	minimap = Minimap.new(80.0)
	minimap.polyline = sim.centerline
	hud.add_child(minimap)
	input = Input3D.new(hud, [], [], [])
	input.mouse_look = false
	_set_hud_visible(true)
	hud.toast("Los!")

func _show_start() -> void:
	_set_hud_visible(false)
	var upgrades: Dictionary = Save.read("upgrades", {"reifen": 0, "motor": 0, "federung": 0})
	var track_names: Array = ["Dünen-Meer", "Canyon", "Oase"]
	var lines: Array = []
	for i in 3:
		var t: float = float(Save.read("best_time_track_%d" % i, 0.0))
		if t > 0.0:
			lines.append("%s: %.1f s" % [track_names[i], t])
		else:
			lines.append("%s: --" % track_names[i])
	var upgrade_symbols: Array = []
	for key in ["reifen", "motor", "federung"]:
		upgrade_symbols.append("✓" if upgrades[key] == 1 else "X")
	lines.append("Upgrades: Reifen %s  Motor %s  Federung %s" % upgrade_symbols)
	menu = Ui.info_screen(self, "Wüsten-Rally", lines, "Start", _start_track_0)
	Ui.menu_button(menu, "Streckenwahl", "blue").pressed.connect(_show_track_select)
	Ui.menu_button(menu, "Beenden", "grey").pressed.connect(_quit_game)

func _start_track_0() -> void:
	_on_track_selected(0)

func _quit_game() -> void:
	get_tree().quit()


func _set_hud_visible(visible: bool) -> void:
	_hud_visible = visible
	if hud != null:
		hud.visible = visible

func _show_end(title: String) -> void:
	_set_hud_visible(false)
	for n in _rival_nodes:
		n.visible = false
	if _car != null:
		_car.visible = false
	menu = Ui.screen(self, title)
	var offroad_pct: float = 0.0
	if sim.time > 0.0:
		offroad_pct = sim.offroad_time / sim.time * 100.0
	var time_ms: int = int(sim.time * 1000)
	Ui.label(menu, "Runden: %d   Zeit: %d ms   Platz %d" % [sim.score, time_ms, sim.place], Vector2.ZERO, 26)
	Ui.label(menu, "Boosts genutzt: %d   Offroad: %.1f%%" % [sim.boosts_used, offroad_pct], Vector2.ZERO, 22)
	if sim.status == "won":
		Ui.menu_button(menu, "Neu starten", "green").pressed.connect(_start)
		if _track_index < config["tracks"].size() - 1:
			Ui.menu_button(menu, "Nächstes Rennen", "blue").pressed.connect(_next_track)
		Ui.menu_button(menu, "Upgrades", "yellow").pressed.connect(_show_upgrades)
		Ui.menu_button(menu, "Menü", "gray").pressed.connect(_show_track_select)
	else:
		var time_limit: float = float(_track_cfg["time_limit"])
		if time_limit - sim.time <= 3.0:
			hud.toast("Nur %.1f s fehlten!" % (time_limit - sim.time), 2.0)
			Sfx.play(self, "pluck")
		Ui.menu_button(menu, "Neu versuchen", "green").pressed.connect(_start)
		Ui.menu_button(menu, "Menü", "gray").pressed.connect(_show_track_select)

func _next_track() -> void:
	_close_menu()
	_on_track_selected(_track_index + 1)

func _show_upgrades() -> void:
	_close_menu()
	var upgrades: Dictionary = Save.read("upgrades", {"reifen": 0, "motor": 0, "federung": 0})
	var wins: int = int(Save.read("wins", 0))
	menu = Ui.screen(self, "Upgrades (Siege: %d)" % wins)
	var items: Array = [
		{"name": "Bessere Reifen", "cost": 1, "effect": "Offroad-Faktor +0.15 (max 0.7)", "key": "reifen"},
		{"name": "Stärkerer Motor", "cost": 2, "effect": "Max-Speed +15%, Boost +15%", "key": "motor"},
		{"name": "Sport-Federung", "cost": 3, "effect": "Lenkrate +20%, Luftwiderstand -10%", "key": "federung"}
	]
	for item in items:
		var card := HBoxContainer.new()
		card.add_theme_constant_override("separation", 16)
		card.custom_minimum_size = Vector2(500, 80)
		menu.add_child(card)
		
		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 2)
		vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_child(vbox)
		
		var name_label := Ui.label(vbox, item["name"], Vector2.ZERO, 28)
		name_label.add_theme_color_override("font_color", Color("#ffd86b"))
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		
		var effect_label := Ui.label(vbox, item["effect"], Vector2.ZERO, 18)
		effect_label.add_theme_color_override("font_color", Color("#b8c8d8"))
		effect_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		
		var cost_label := Ui.label(vbox, "Kosten: %d Sieg(e)" % item["cost"], Vector2.ZERO, 18)
		cost_label.add_theme_color_override("font_color", Color("#98a8b8"))
		cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		
		var can_buy: bool = upgrades[item["key"]] == 0 and wins >= item["cost"]
		var btn_text: String = "Gekauft" if upgrades[item["key"]] == 1 else ("Kaufen (%d)" % item["cost"])
		var btn := Ui.button(card, btn_text, Rect2(0, 0, 140, 60), "green" if can_buy else "grey")
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.disabled = not can_buy
		var key: String = item["key"]
		var cost: int = item["cost"]
		btn.pressed.connect(func(): _buy_upgrade(key, cost))
	
	Ui.menu_button(menu, "Später", "grey").pressed.connect(_show_track_select)

func _buy_upgrade(key: String, cost: int) -> void:
	var upgrades: Dictionary = Save.read("upgrades", {"reifen": 0, "motor": 0, "federung": 0})
	var wins: int = int(Save.read("wins", 0))
	if upgrades[key] == 0 and wins >= cost:
		upgrades[key] = 1
		Save.store("upgrades", upgrades)
		Save.store("wins", wins - cost)
		_show_upgrades()

func _start() -> void:
	_close_menu()
	_start_race()


func _pause() -> void:
	if menu != null:
		return
	_set_hud_visible(false)
	menu = Ui.screen(self, "Pausiert")
	Ui.menu_button(menu, "Weiter", "green").pressed.connect(_close_menu)
	Ui.menu_button(menu, "Neu starten", "yellow").pressed.connect(_start)
	Ui.menu_button(menu, "Einstellungen", "grey").pressed.connect(_open_settings)


func _close_menu() -> void:
	if menu != null:
		menu.get_meta("screen").queue_free()
		menu = null
	_set_hud_visible(true)
	if _car != null:
		_car.visible = true
	for n in _rival_nodes:
		n.visible = true

func _open_settings() -> void:
	var Menu = preload("res://kit/menu.gd")
	Menu.settings_screen(self)


func _unhandled_input(event: InputEvent) -> void:
	if menu == null:
		input.event(event)


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_clock += dt
	if menu == null and sim != null:
		if not autoplay and input != null:
			input.poll()
			var gas: float = input.move.y
			if input.touch.enabled:
				gas = 1.0 if input.move.y > -0.3 else -1.0
			sim.move = Vector2(input.move.x, gas)
			if input.pause_pressed:
				_pause()
		sim.step(dt)
		_play_events()
		_motor_sound(dt)
		_update_hints(dt)
		_update_sandstorm(dt)
		if sim.status != "playing":
			Sfx.play(self, "confirm" if sim.status == "won" else "lose")
			if sim.status == "won":
				var best_key: String = "best_time_track_%d" % _track_index
				var best: float = float(Save.read(best_key, 0.0))
				if best == 0.0 or sim.time < best:
					Save.store(best_key, snappedf(sim.time, 0.1))
				var wins: int = int(Save.read("wins", 0))
				Save.store("wins", wins + 1)
			_show_end("Ziel!" if sim.status == "won" else "Zeit abgelaufen")
	if input != null:
		input.end_frame()
	if sim != null:
		_update_view(dt)

func _update_hints(dt: float) -> void:
	if sim.time < 30.0 and _hint_index < _hints.size():
		var hint_time: float = _hint_index * 7.5
		if sim.time >= hint_time:
			hud.add_hint(_hints[_hint_index])
			_hint_index += 1
	elif sim.time >= 30.0:
		hud.add_hint("")

func _update_sandstorm(dt: float) -> void:
	var sandstorm_wave: int = int(_track_cfg["sandstorm_wave"])
	if sandstorm_wave > 0 and sim.score >= sandstorm_wave - 1 and not _storm_active:
		_storm_active = true
		_storm_timer = 30.0
		hud.toast("Sandsturm! Gegenlenken!", 3.0)
		Sfx.play(self, "blaster", -20.0)
	if _storm_active:
		_storm_timer -= dt
		_storm_particles_t -= dt
		if _storm_particles_t <= 0.0:
			_storm_particles_t = 0.05
			var rng := RandomNumberGenerator.new()
			rng.seed = int(_clock * 1000)
			var pos := _car.position + Vector3(rng.randf_range(-10.0, 10.0), rng.randf_range(0.5, 3.0), rng.randf_range(-10.0, 10.0))
			Fx3d.burst(self, pos, Color("#d9c49e"), 3)
		if _storm_timer <= 0.0:
			_storm_active = false


func _play_events() -> void:
	for e: Dictionary in sim.events:
		match e["t"]:
			"lap":
				hud.toast("Runde %d / %d" % [e["n"], int(_track_cfg["laps"])])
				Sfx.play(self, "confirm")
			"boost":
				cam.shake(0.18)
				Sfx.play(self, "powerup")
				Fx3d.burst(self, _car.position + Vector3(0, 0.5, 0), Color("#ffb13d"), 12)
	sim.events.clear()


func _motor_sound(dt: float) -> void:
	_motor_t -= dt
	if sim.speed > 10.0 and _motor_t <= 0.0:
		_motor_t = 0.3
		Sfx.play(self, "blaster_repeater", -10.0)

func _update_view(dt: float) -> void:
	var car_y: float = sim.jump_offset_y
	_car.position = Vector3(sim.player_pos.x, car_y, sim.player_pos.y)
	_car.rotation.y = sim.yaw
	_car.rotation.z = lerpf(_car.rotation.z, -sim.move.x * 0.12 * clampf(sim.speed / 20.0, 0.0, 1.0), dt * 6.0)
	for i in _rival_nodes.size():
		var r: Dictionary = sim.rivals[i]
		_rival_nodes[i].position = Vector3(r["pos"].x, 0.0, r["pos"].y)
		_rival_nodes[i].rotation.y = r["yaw"]
	cam.fov = 70.0 + (8.0 if sim.boost_left > 0.0 else 0.0)
	cam.follow(Vector3(sim.player_pos.x, car_y, sim.player_pos.y), sim.yaw, dt)
	_smoke_t -= dt
	if (sim.offroad and sim.speed > 5.0 or sim.boost_left > 0.0) and _smoke_t <= 0.0:
		_smoke_t = 0.08
		Fx3d.burst(self, _car.position + Vector3(0, 0.3, 0), Color("#a58a5c") if sim.offroad else Color("#ffb13d"), 5)
	hud.set_bar("boost", sim.boost_left / float(_track_cfg["boost_time"]))
	hud.set_text("speed", "%d km/h" % int(absf(sim.speed) * 3.6))
	hud.set_text("lap", "Runde %d / %d" % [mini(sim.score + 1, int(_track_cfg["laps"])), int(_track_cfg["laps"])])
	hud.set_text("place", "Platz %d / %d" % [sim.place, sim.rivals.size() + 1])
	hud.set_text("time", "%d s" % int(maxf(0.0, float(_track_cfg["time_limit"]) - sim.time)))
	var dots: Array = [{"pos": sim.player_pos, "color": Color("#ff4d4d")}]
	for r: Dictionary in sim.rivals:
		dots.append({"pos": r["pos"], "color": Color("#9cf06a")})
	minimap.set_data(sim.player_pos, sim.yaw, [], dots)