extends Node3D
## Darstellung und Eingabe des 3D-Rennspiels. Steuerung: W/Pfeil hoch Gas, S Bremse/Rueckwaerts,
## A/D lenken, Esc Pause. Handy: linker Stick (X=Lenken, Y=Gas/Bremse analog), rechts Wischen=Kamera.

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

var balance: Dictionary
var tracks: Array
var vehicles: Array
var selected_track := 0
var selected_vehicle := 0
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
var _countdown_label: Label
var _countdown_time := 0.0
var _countdown_active := false
var _engine_sound_t := 0.0
var _hints_shown: Array[bool] = []
var _hint_timer := 0.0
var _sandstorm_particles_t := 0.0
var _sandstorm_shake_t := 0.0
var _drift_smoke_t := 0.0
var _base_fog := 0.006


func _ready() -> void:
	balance = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	tracks = balance["tracks"]
	vehicles = balance["vehicles"]
	_show_start()


func _build_race() -> void:
	var track_cfg: Dictionary = tracks[selected_track]
	var vehicle_cfg: Dictionary = vehicles[selected_vehicle]
	
	var upgrade_data: Dictionary = Save.read("upgrades", {"engine": 0, "tires": 0, "suspension": 0})
	var engine_level: int = upgrade_data.get("engine", 0)
	var tires_level: int = upgrade_data.get("tires", 0)
	var suspension_level: int = upgrade_data.get("suspension", 0)
	
	var max_speed: float = vehicle_cfg["max_speed"] * (1.0 + engine_level * 0.08)
	var accel: float = vehicle_cfg["accel"] * (1.0 + engine_level * 0.06)
	var turn_rate: float = vehicle_cfg["turn_rate"] * (1.0 + tires_level * 0.1)
	var offroad_factor: float = track_cfg["offroad_factor"] * (1.0 + suspension_level * 0.15)
	
	config = track_cfg.duplicate()
	config["max_speed"] = max_speed
	config["accel"] = accel
	config["turn_rate"] = turn_rate
	config["offroad_factor"] = offroad_factor
	
	sim = Sim.new(config)
	World.build(self, "wueste", {"fog_density": 0.006})
	_build_desert_sky()
	Level.ground(self, 400.0, Color("#c9a876"))
	Track.build(self, sim.centerline, float(config["road_width"]))
	_add_desert_decor()
	var finish := Models.make_sized("rennen/track-finish", Vector3(float(config["road_width"]) + 3.0, 6.0, 5.0))
	finish.position = Vector3(sim.centerline[0].x, 0.0, sim.centerline[0].y)
	finish.rotation.y = Sim._yaw_of(sim.tangents[0])
	add_child(finish)
	_car = Models.make(vehicle_cfg["model"], vehicle_cfg["scale"])
	add_child(_car)
	var car_shadow := _add_blob_shadow(_car, vehicle_cfg["scale"] * 2.0)
	var rival_shadows: Array[Node3D] = []
	for r: Dictionary in config["rivals"]:
		var node := Models.make(String(r["color"]), 1.3)
		add_child(node)
		var r_shadow := _add_blob_shadow(node, 2.6)
		rival_shadows.append(r_shadow)
		_rival_nodes.append(node)
	set_meta("car_shadow", car_shadow)
	set_meta("rival_shadows", rival_shadows)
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
	_update_hint()
	minimap = Minimap.new(80.0)
	minimap.polyline = sim.centerline
	hud.add_child(minimap)
	input = Input3D.new(hud, [], [], [])
	input.mouse_look = false
	_update_hint()


func _update_hint() -> void:
	if input and input.touch.enabled:
		hud.add_hint("Links: Lenk-Stick (X=Lenken, Y=Gas/Bremse)   Rechts: Wischen = Kamera   Oben rechts: Pause")
	else:
		hud.add_hint("W: Gas   S: Bremse   A/D: lenken   Esc: Pause")


func _add_desert_decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42 + selected_track * 100
	var n := sim.centerline.size()
	# Mehr Deko-Objekte: dichter und mehr Varianten
	for i in range(0, n, 3):
		var t := (sim.centerline[(i + 1) % n] - sim.centerline[i]).normalized()
		var normal := Vector2(-t.y, t.x)
		for side in [-1.0, 1.0]:
			if rng.randf() < 0.25:
				continue
			var p: Vector2 = sim.centerline[i] + normal * side * (float(config["road_width"]) / 2.0 + 5.0 + rng.randf_range(0.0, 15.0))
			var decor_type := rng.randi() % 8
			var decor: Node3D
			match decor_type:
				0:
					decor = Models.make("custom/kaktus", rng.randf_range(1.5, 3.5))
				1:
					decor = Models.make("custom/palme", rng.randf_range(2.0, 5.0))
				2:
					decor = Models.make("custom/ruine", rng.randf_range(2.0, 4.0))
				3:
					decor = Models.make("custom/felsbogen", rng.randf_range(3.0, 6.0))
				4:
					decor = Models.make("custom/fass", rng.randf_range(1.0, 1.8))
				5:
					decor = Models.make("custom/stein", rng.randf_range(1.5, 3.0))
				6:
					decor = Models.make("custom/haus", rng.randf_range(2.0, 3.0))
				7:
					decor = Models.make("custom/laterne", rng.randf_range(1.5, 2.5))
			if decor:
				decor.position = Vector3(p.x, 0.0, p.y)
				decor.rotation_degrees.y = rng.randf_range(0, 360)
				add_child(decor)
	# Zusätzliche Deko weiter weg für Tiefe
	for i in range(0, n, 6):
		var t := (sim.centerline[(i + 1) % n] - sim.centerline[i]).normalized()
		var normal := Vector2(-t.y, t.x)
		for side in [-1.0, 1.0]:
			if rng.randf() < 0.5:
				continue
			var p: Vector2 = sim.centerline[i] + normal * side * (float(config["road_width"]) / 2.0 + 25.0 + rng.randf_range(0.0, 20.0))
			var decor_type := rng.randi() % 4
			var decor: Node3D
			match decor_type:
				0:
					decor = Models.make("custom/kaktus", rng.randf_range(3.0, 5.0))
				1:
					decor = Models.make("custom/palme", rng.randf_range(4.0, 7.0))
				2:
					decor = Models.make("custom/ruine", rng.randf_range(3.5, 5.0))
				3:
					decor = Models.make("custom/felsbogen", rng.randf_range(5.0, 8.0))
			if decor:
				decor.position = Vector3(p.x, 0.0, p.y)
				decor.rotation_degrees.y = rng.randf_range(0, 360)
				add_child(decor)
	for side in [-1.0, 1.0]:
		var ramp := Models.make("custom/duenenrampe", 4.0)
		var t0 := sim.tangents[0]
		var n0 := Vector2(-t0.y, t0.x)
		ramp.position = Vector3(sim.centerline[0].x + n0.x * side * 18.0, 0.0, sim.centerline[0].y + n0.y * side * 18.0)
		ramp.rotation_degrees.y = rad_to_deg(Sim._yaw_of(t0)) + (90.0 if side > 0 else -90.0)
		add_child(ramp)


func _add_blob_shadow(vehicle: Node3D, radius: float) -> Node3D:
	var shadow := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(radius * 2.0, radius * 2.0)
	shadow.mesh = plane
	shadow.material_override = StandardMaterial3D.new()
	shadow.material_override.albedo_color = Color(0.0, 0.0, 0.0, 0.35)
	shadow.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	shadow.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.material_override.render_priority = -1
	shadow.position = Vector3(vehicle.position.x, 0.08, vehicle.position.z)
	shadow.rotation_degrees.x = -90.0
	add_child(shadow)
	return shadow


func _build_desert_sky() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#2a6bb8")
	sky_material.sky_horizon_color = Color("#e8c990")
	sky_material.ground_horizon_color = Color("#d4b88a")
	sky_material.ground_bottom_color = Color("#8a6f46")
	sky_material.energy_multiplier = 1.3
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color("#e8c990")
	env.fog_density = 0.006
	env.tonemap_exposure = 0.9
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#fff3d0")
	sun.light_energy = 1.3
	sun.rotation_degrees = Vector3(-65, -25, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)
	# Wolken-Layer (einfache Ebenen mit Transparenz, animiert)
	var cloud_layer_nodes: Array[MeshInstance3D] = []
	for i in range(4):
		var cloud := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(220.0, 100.0)
		cloud.mesh = plane
		cloud.material_override = StandardMaterial3D.new()
		cloud.material_override.albedo_color = Color(1.0, 1.0, 1.0, 0.25)
		cloud.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cloud.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
		cloud.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cloud.position = Vector3(0.0, 38.0 + i * 10.0, 0.0)
		cloud.rotation_degrees.x = -90.0
		cloud.set_meta("cloud_speed", Vector2(0.3 + i * 0.15, 0.1 + i * 0.05))
		cloud.set_meta("cloud_offset", Vector2(i * 0.5, i * 0.2))
		add_child(cloud)
		cloud_layer_nodes.append(cloud)
	set_meta("cloud_layers", cloud_layer_nodes)


func _show_start() -> void:
	var column: VBoxContainer = Ui.screen(self, "Wüsten-Rennen")
	
	# Hellerer Hintergrund mit Wüsten-Sky-Dome
	var screen_node: CanvasLayer = column.get_meta("screen")
	var shade: Node = screen_node.get_child(0)
	if shade is ColorRect:
		shade.color = Color(0.15, 0.12, 0.08, 0.75)
	
	# Wüsten-Hintergrundbild (Sky-Dome Vorschau)
	var bg_sky := WorldEnvironment.new()
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#2a6bb8")
	sky_mat.sky_horizon_color = Color("#e8c990")
	sky_mat.ground_horizon_color = Color("#d4b88a")
	sky_mat.ground_bottom_color = Color("#8a6f46")
	sky_mat.energy_multiplier = 1.5
	# Einfacher Hintergrund für Startbildschirm (ColorRect mit Farbverlauf)
	var bg_rect := ColorRect.new()
	bg_rect.color = Color(0.15, 0.12, 0.08, 1.0)
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_node.add_child(bg_rect)
	screen_node.move_child(bg_rect, 1)
	
	# ScrollContainer für mobile Bildschirme
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", column.get_meta("wide", false) and 14 or 24)
	scroll.add_child(content)
	
	# Streckenauswahl
	Ui.label(content, "Strecke:", Vector2.ZERO, 20)
	var track_col := VBoxContainer.new()
	track_col.add_theme_constant_override("separation", 2)
	content.add_child(track_col)
	for i in tracks.size():
		var t: Dictionary = tracks[i]
		var best_time: float = 0.0
		for v_idx in vehicles.size():
			var bt: float = float(Save.read("best_time_%d_%d" % [i, v_idx], 0.0))
			if bt > 0.0 and (best_time == 0.0 or bt < best_time):
				best_time = bt
		var track_text: String = str(t["name"])
		if best_time > 0.0:
			track_text += "  (%.1f s)" % best_time
		var btn := Ui.menu_button(track_col, track_text, "blue" if i == selected_track else "grey")
		btn.add_theme_font_size_override("font_size", 16)
		btn.custom_minimum_size = Vector2(500, 60)
		var idx := i
		btn.pressed.connect(func(): _select_track(idx))
	
	# Fahrzeugauswahl
	Ui.label(content, "Fahrzeug:", Vector2.ZERO, 20)
	var vehicle_col := VBoxContainer.new()
	vehicle_col.add_theme_constant_override("separation", 2)
	content.add_child(vehicle_col)
	for i in vehicles.size():
		var v: Dictionary = vehicles[i]
		var best_time: float = float(Save.read("best_time_%d_%d" % [selected_track, i], 0.0))
		var vehicle_text: String = str(v["name"])
		if best_time > 0.0:
			vehicle_text += "  (%.1f s)" % best_time
		var btn := Ui.menu_button(vehicle_col, vehicle_text, "blue" if i == selected_vehicle else "grey")
		btn.add_theme_font_size_override("font_size", 16)
		btn.custom_minimum_size = Vector2(500, 60)
		var idx := i
		btn.pressed.connect(func(): _select_vehicle(idx))
	
	# Upgrade-Symbole anzeigen
	_show_upgrades(content)
	
	# Start-Knopf
	var start_btn := Ui.menu_button(content, "Start", "green")
	start_btn.custom_minimum_size = Vector2(500, 60)
	start_btn.add_theme_font_size_override("font_size", 20)
	start_btn.pressed.connect(_start_race)
	
	# Bestzeit für aktuelle Auswahl
	var best: float = Save.read("best_time_%d_%d" % [selected_track, selected_vehicle], 0.0)
	if best > 0.0:
		Ui.label(content, "Bestzeit: %.1f s" % best, Vector2.ZERO, 20)
	
	menu = column


func _select_track(idx: int) -> void:
	selected_track = idx
	_show_start()


func _select_vehicle(idx: int) -> void:
	selected_vehicle = idx
	_show_start()


func _show_upgrades(column: VBoxContainer) -> void:
	var upgrade_data: Dictionary = Save.read("upgrades", {"engine": 0, "tires": 0, "suspension": 0})
	var icons: Dictionary = {"engine": "[M]", "tires": "[R]", "suspension": "[F]"}
	var names: Dictionary = {"engine": "Motor", "tires": "Reifen", "suspension": "Federung"}
	
	Ui.label(column, "Upgrades:", Vector2.ZERO, 20)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	
	for key in ["engine", "tires", "suspension"]:
		var level: int = upgrade_data.get(key, 0)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 1)
		row.add_child(box)
		
		var icon_label := Ui.label(box, icons[key], Vector2.ZERO, 20)
		icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		
		var name_label := Ui.label(box, names[key], Vector2.ZERO, 18)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.add_theme_color_override("font_color", Color("#cccccc"))
		
		var level_text := ""
		for j in range(3):
			level_text += "[*]" if j < level else "[ ]"
			if j < 2:
				level_text += " "
		var level_label := Ui.label(box, level_text, Vector2.ZERO, 18)
		level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		level_label.add_theme_color_override("font_color", Color("#ffb13d") if level > 0 else Color("#666666"))


func _clear_race() -> void:
	if _car != null:
		_car.queue_free()
		_car = null
	for n in _rival_nodes:
		if n != null:
			n.queue_free()
	_rival_nodes.clear()
	if cam != null:
		cam.queue_free()
		cam = null
	if hud != null:
		hud.queue_free()
		hud = null
	if minimap != null:
		minimap.queue_free()
		minimap = null
	input = null
	# Remove finish line and decorations (all MeshInstance3D children except ground)
	for child in get_children():
		if child is MeshInstance3D or child is Node3D:
			if child != _car and child not in _rival_nodes and child != cam:
				# Keep the ground (Level.ground creates a StaticBody3D)
				if not (child is StaticBody3D):
					child.queue_free()


func _start_race() -> void:
	_close_menu()
	_clear_race()
	_build_race()
	_start_countdown()


func _start_countdown() -> void:
	sim.countdown_time = 3.0
	_countdown_active = true
	_hints_shown = []
	_hint_timer = 0.0
	_countdown_label = Ui.label(hud, "3", Vector2(0, -100), 120)
	_countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown_label.set_anchors_preset(Control.PRESET_CENTER)
	_countdown_label.position = Vector2(640, 360)
	Sfx.play(self, "confirm", -6.0)


func _update_countdown(dt: float) -> void:
	if not _countdown_active:
		return
	var num: int = int(ceil(sim.countdown_time))
	if num > 0:
		_countdown_label.text = str(num)
	else:
		_countdown_label.text = "LOS!"
		_countdown_label.add_theme_font_size_override("font_size", 100)
	if sim.countdown_time <= 0.0:
		_countdown_active = false
		_countdown_label.queue_free()
		_countdown_label = null
		hud.toast("Los!")
		Sfx.play(self, "powerup", -3.0)


func _update_engine_sound(dt: float) -> void:
	var throttle := maxf(0.0, sim.move.y)
	var speed_ratio := clampf(sim.speed / float(config["max_speed"]), 0.0, 1.0)
	var load := speed_ratio * throttle
	
	# Boost erhöht Last stark
	if sim.boost_left > 0.0:
		load = min(1.0, load + 0.5)
	
	# Im Leerlauf (kein Gas, niedrige Geschwindigkeit) leiser
	if throttle <= 0.05 and sim.speed < 8.0:
		load *= 0.3
	
	if load > 0.05 and sim.speed > 3.0:
		_engine_sound_t -= dt * (1.0 + load * 3.0)
		if _engine_sound_t <= 0.0:
			var interval: float = lerpf(0.6, 0.08, load)
			_engine_sound_t = interval
			var vol: float = -22.0 + load * 10.0
			Sfx.play(self, "blaster_repeater", vol)


func _update_hints(dt: float) -> void:
	_hint_timer += dt
	var hints := [
		"Lenken: A/D oder linker Stick",
		"Gas ist automatisch",
		"Leertaste oder rechter Stick: Boost",
		"Sand meiden: langsamer!",
		"Achtung: Sandsturm ab Runde 2"
	]
	for i in hints.size():
		if i >= _hints_shown.size():
			_hints_shown.append(false)
		if not _hints_shown[i] and _hint_timer >= float(i + 1) * 5.0:
			_hints_shown[i] = true
			hud.toast(hints[i], 3.0)


func _show_end(title: String) -> void:
	if hud != null:
		hud._toast.text = ""
		hud._toast.modulate.a = 0.0
		hud.visible = false
	if minimap != null:
		minimap.visible = false
	menu = Ui.screen(self, title)
	# Konsistente Rundenanzeige: sim.score ist die Anzahl geschaffter Runden
	Ui.label(menu, "Runden: %d / %d   Zeit: %.1f s   Platz %d" % [sim.score, int(config["laps"]), sim.time, sim.place], Vector2.ZERO, 28)
	
	# Volle Statistik in zwei Spalten
	var boosts_used := sim.boosts_used
	var offroad_pct := 0.0
	if sim.total_frames > 0:
		offroad_pct = float(sim.offroad_frames) / float(sim.total_frames) * 100.0
	
	var best_key := "best_time_%d_%d" % [selected_track, selected_vehicle]
	var best_time: float = Save.read(best_key, 0.0)
	var diff_text := ""
	if best_time > 0.0:
		var diff := sim.time - best_time
		if diff < 0:
			diff_text = "NEUE BESTZEIT! (%.1f s schneller)" % abs(diff)
		else:
			diff_text = "Bestzeit: %.1f s  (+%.1f s)" % [best_time, diff]
	else:
		diff_text = "Erste Bestzeit!"
	
	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 40)
	menu.add_child(stats_row)
	
	# Linke Spalte
	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 8)
	stats_row.add_child(left_col)
	Ui.label(left_col, "FAHRLEISTUNG", Vector2.ZERO, 20).add_theme_color_override("font_color", Color("#ffb13d"))
	Ui.label(left_col, "Boosts genutzt: %d" % boosts_used, Vector2.ZERO, 22)
	Ui.label(left_col, "Offroad-Anteil: %.1f%%" % offroad_pct, Vector2.ZERO, 22)
	Ui.label(left_col, "Rundenzeit: %.1f s" % (sim.time / max(1, sim.score)), Vector2.ZERO, 22)
	
	# Rechte Spalte
	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 8)
	stats_row.add_child(right_col)
	Ui.label(right_col, "BESTZEITEN", Vector2.ZERO, 20).add_theme_color_override("font_color", Color("#4fa3ff"))
	Ui.label(right_col, diff_text, Vector2.ZERO, 22)
	var track_best: float = 0.0
	for v_idx in vehicles.size():
		var bt: float = float(Save.read("best_time_%d_%d" % [selected_track, v_idx], 0.0))
		if bt > 0.0 and (track_best == 0.0 or bt < track_best):
			track_best = bt
	if track_best > 0.0:
		Ui.label(right_col, "Streckenrekord: %.1f s" % track_best, Vector2.ZERO, 22)
	Ui.label(right_col, "Platz: %d / %d" % [sim.place, sim.rivals.size() + 1], Vector2.ZERO, 22)
	
	Ui.menu_button(menu, "Neu starten", "green").pressed.connect(_start_race)
	Ui.menu_button(menu, "Strecke wählen", "yellow").pressed.connect(_show_start)


func _pause() -> void:
	if menu != null:
		return
	# HUD-Elemente ausblenden
	if hud != null:
		hud._toast.text = ""
		hud._toast.modulate.a = 0.0
		hud.visible = false
	if minimap != null:
		minimap.visible = false
	if input and input.touch:
		input.touch.enabled = false
	menu = Ui.screen(self, "Pause")
	Ui.menu_button(menu, "Weiter", "green").pressed.connect(_close_menu)
	Ui.menu_button(menu, "Neu starten", "yellow").pressed.connect(_start_race)
	Ui.menu_button(menu, "Strecke wählen", "blue").pressed.connect(_show_start)
	# Grössere, kontrastreichere Texte
	for child in menu.get_children():
		if child is Label:
			child.add_theme_font_size_override("font_size", 32)
			child.add_theme_color_override("font_color", Color("#ffffff"))


func _close_menu() -> void:
	if menu != null:
		if input and input.touch:
			input.touch.enabled = true
		menu.get_meta("screen").queue_free()
		menu = null
	# HUD-Elemente wieder einblenden
	if hud != null:
		hud.visible = true
	if minimap != null:
		minimap.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if menu == null:
		input.event(event)


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_clock += dt
	if menu == null:
		if _countdown_active:
			_update_countdown(dt)
			sim.step(dt)
			if sim.status != "playing":
				_countdown_active = false
				if _countdown_label != null:
					_countdown_label.queue_free()
					_countdown_label = null
		else:
			if not autoplay and input != null:
				input.poll()
				sim.move = Vector2(input.move.x, input.move.y)
				if input.pause_pressed:
					_pause()
			sim.step(dt)
			_play_events()
			if sim.status != "playing":
				Sfx.play(self, "confirm" if sim.status == "won" else "lose")
				var best_key := "best_time_%d_%d" % [selected_track, selected_vehicle]
				if sim.status == "won" and (float(Save.read(best_key, 0.0)) == 0.0 or sim.time < float(Save.read(best_key, 0.0))):
					Save.store(best_key, snappedf(sim.time, 0.1))
				_show_end("Ziel!" if sim.status == "won" else "Zeit abgelaufen")
			input.end_frame()
			_update_view(dt)
			_update_engine_sound(dt)
			_update_hints(dt)
	elif input != null:
		input.end_frame()


func _play_events() -> void:
	for e: Dictionary in sim.events:
		match e["t"]:
			"lap":
				hud.toast("Runde %d beendet" % e["n"])
				Sfx.play(self, "confirm")
			"boost":
				cam.shake(0.15)
				Sfx.play(self, "powerup")
				hud.toast("Boost!", 0.8)
			"sandstorm_start":
				World.build(self, "nebel", {"fog_density": e["fog"], "fog_color": Color("#d9c49e")})
				hud.toast("Sandsturm! Gegenlenken!", 3.0)
				Sfx.play(self, "blaster", -20.0)
			"sandstorm_end":
				World.build(self, "wueste", {"fog_density": _base_fog})
	sim.events.clear()


func _update_view(dt: float) -> void:
	_car.position = Vector3(sim.player_pos.x, 0.0, sim.player_pos.y)
	_car.rotation.y = sim.yaw
	_car.rotation.z = lerpf(_car.rotation.z, -sim.move.x * 0.12 * clampf(sim.speed / 20.0, 0.0, 1.0), dt * 6.0)
	for i in _rival_nodes.size():
		var r: Dictionary = sim.rivals[i]
		_rival_nodes[i].position = Vector3(r["pos"].x, 0.0, r["pos"].y)
		_rival_nodes[i].rotation.y = r["yaw"]
	cam.fov = 70.0 + (8.0 if sim.boost_left > 0.0 else 0.0)
	cam.follow(Vector3(sim.player_pos.x, 0.0, sim.player_pos.y), sim.yaw, dt)
	_smoke_t -= dt
	if (sim.offroad and sim.speed > 5.0 or sim.boost_left > 0.0) and _smoke_t <= 0.0:
		_smoke_t = 0.08
		Fx3d.burst(self, _car.position + Vector3(0, 0.3, 0), Color("#d4b88a") if sim.offroad else Color("#ffb13d"), 5)
	# Drift-Staubwolken bei starkem Lenken und hoher Geschwindigkeit (seitliche G-Kraft)
	var drift_amount := absf(sim.move.x) * clampf(sim.speed / 15.0, 0.0, 1.0)
	if drift_amount > 0.6 and not sim.offroad and sim.speed > 12.0:
		_drift_smoke_t -= dt
		if _drift_smoke_t <= 0.0:
			_drift_smoke_t = 0.06
			var right_dir := Vector3(-sin(sim.yaw), 0.0, -cos(sim.yaw))
			var dust_pos := _car.position + right_dir * 1.5 + Vector3(0, 0.2, 0)
			Fx3d.burst(self, dust_pos, Color("#e8d4b8"), 4)
	# Sandsturm-Effekte: Partikel und Kamera-Shake
	if sim.sandstorm_active:
		_sandstorm_particles_t -= dt
		if _sandstorm_particles_t <= 0.0:
			_sandstorm_particles_t = 0.05
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(_clock * 1000)
			var pos := _car.position + Vector3(rng.randf_range(-8.0, 8.0), rng.randf_range(0.5, 3.0), rng.randf_range(-8.0, 8.0))
			Fx3d.burst(self, pos, Color("#e8d4b8"), 3)
		_sandstorm_shake_t -= dt
		if _sandstorm_shake_t <= 0.0:
			_sandstorm_shake_t = 0.1
			cam.shake(0.02)
	hud.set_bar("boost", sim.boost_left / float(config["boost_time"]))
	hud.set_text("speed", "%d km/h" % int(absf(sim.speed) * 3.6))
	hud.set_text("lap", "Runde %d / %d" % [max(1, sim.score), int(config["laps"])])
	hud.set_text("place", "Platz %d / %d" % [sim.place, sim.rivals.size() + 1])
	hud.set_text("time", "%d s" % int(maxf(0.0, float(config["time_limit"]) - sim.time)))
	var dots: Array = [{"pos": sim.player_pos, "color": Color("#ff4d4d")}]
	for r: Dictionary in sim.rivals:
		var rtype: String = r.get("type", "technician")
		var rcolor: Color
		match rtype:
			"raser":
				rcolor = Color("#ff4d4d")
			"technician":
				rcolor = Color("#4fa3ff")
			"blocker":
				rcolor = Color("#ffb13d")
			_:
				rcolor = Color("#9cf06a")
		dots.append({"pos": r["pos"], "color": rcolor})
	minimap.set_data(sim.player_pos, sim.yaw, [], dots)
	# Wolken-Animation
	var cloud_layers: Array = get_meta("cloud_layers", [])
	for cloud in cloud_layers:
		if cloud != null and cloud.is_inside_tree():
			var speed: Vector2 = cloud.get_meta("cloud_speed", Vector2.ZERO)
			var offset: Vector2 = cloud.get_meta("cloud_offset", Vector2.ZERO)
			offset += speed * dt
			cloud.set_meta("cloud_offset", offset)
			cloud.position.x = offset.x * 50.0
			cloud.position.z = offset.y * 30.0
			# Loop position
			if cloud.position.x > 100.0:
				cloud.position.x = -100.0
			if cloud.position.x < -100.0:
				cloud.position.x = 100.0
	# Blob-Shadows aktualisieren
	var car_shadow: Node3D = get_meta("car_shadow", null)
	if car_shadow != null and car_shadow.is_inside_tree():
		car_shadow.position = Vector3(_car.position.x, 0.08, _car.position.z)
	var rival_shadows: Array = get_meta("rival_shadows", [])
	for i in rival_shadows.size():
		if i < _rival_nodes.size():
			var shadow: Node3D = rival_shadows[i]
			var vehicle: Node3D = _rival_nodes[i]
			if shadow != null and shadow.is_inside_tree() and vehicle != null:
				shadow.position = Vector3(vehicle.position.x, 0.08, vehicle.position.z)