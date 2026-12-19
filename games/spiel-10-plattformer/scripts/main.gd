extends Node3D
## Darstellung und Eingabe: Schwebende Gaerten (3D-Plattformer, Querformat 1280x720).
## Steuerung: WASD/Pfeile, Maus (Umsehen), Leertaste (Springen), Shift (Rennen), Esc (Pause).
## Handy: Touch-Stick (links), Sprung-Button (rechts), Pause/Kamera (oben).

const Sim = preload("res://scripts/sim.gd")
const Ui = preload("res://kit/ui.gd")
const Sfx = preload("res://kit/sfx.gd")
const Save = preload("res://kit/save.gd")
const World = preload("res://kit/world.gd")
const Level = preload("res://kit/level.gd")
const Rig = preload("res://kit/rig.gd")
const Models = preload("res://kit/models.gd")
const Hud = preload("res://kit/hud.gd")
const Input3D = preload("res://kit/input3d.gd")
const Fx3d = preload("res://kit/fx3d.gd")
const Actors = preload("res://kit/actors.gd")

var config: Dictionary
var sim: Sim
var menu: VBoxContainer
var rig
var hud
var input
var look_yaw := 0.0
var look_pitch := -0.25
var autoplay := false
var _clock := 0.0
var _plat_nodes: Array[Node3D] = []
var _pollen_nodes: MultiMeshInstance3D
var _pollen_multimesh: MultiMesh
var _pollen_positions: Array[Vector3] = []
var _guardian_nodes: Array[Node3D] = []
var _pickup_nodes: Array[Node3D] = []
var _wind_ring_tracers: Array[Node3D] = []
var _flag: Node3D
var _moving := false
var _phase := 0
var _hint_shown := false
var _last_guardian_anim: Array[float] = []

func _ready() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	World.build(self, "tag", {"fog_density": 0.002, "sun_energy": 1.3, "ambient": 0.45})
	_build_level()
	rig = Rig.new()
	add_child(rig)
	rig.third_person = true
	rig.set_hero(Models.make("plattformer/character", 1.1))
	rig.set_viewmodel(Node3D.new())
	hud = Hud.new()
	add_child(hud)
	hud.add_bar("time", Rect2(24, 24, 320, 22), Color("#4fa3ff"))
	hud.add_text("pollen", Vector2(24, 54), 30)
	hud.add_text("lives", Vector2(24, 94), 24)
	hud.add_pause(_pause)
	hud.add_hint("Ziehe zum Laufen, tippe rechts zum Springen   Blühende Plattformen = Boost   Windringe = Hoch")
	# Kamera-Button direkt ueber Ui
	var cam_btn := Ui.button(self, "CAM", Rect2(1150, 24, 56, 56), "grey")
	cam_btn.pressed.connect(rig.toggle)
	input = Input3D.new(hud, ["jump", "cam"], [], [KEY_SPACE])
	sim = Sim.new(config)
	_show_start()

func _build_level() -> void:
	# 1. Plattformen (55 Stueck)
	for i in config["platforms"].size():
		var p: Dictionary = config["platforms"][i]
		var kind: String = String(p["kind"])
		var size: Vector3
		var model_path: String
		var tint_color: Color = Color.WHITE
		
		match kind:
			"static":
				size = Vector3(float(p["w"]), 0.55, float(p["d"]))
				model_path = "plattformer/platform"
				if float(p["w"]) >= 5 and float(p["d"]) >= 5:
					model_path = "plattformer/platform-large"
				elif float(p["w"]) >= 3 and float(p["d"]) >= 3:
					model_path = "plattformer/platform-medium"
			"slide":
				size = Vector3(float(p["w"]), 0.55, float(p["d"]))
				model_path = "plattformer/platform-medium"
			"lift":
				size = Vector3(float(p["w"]), 0.55, float(p["d"]))
				model_path = "plattformer/platform-medium"
			"falling":
				size = Vector3(float(p["w"]), 0.55, float(p["d"]))
				model_path = "plattformer/platform-falling"
			"bloom":
				size = Vector3(float(p["w"]), 0.55, float(p["d"]))
				model_path = "plattformer/platform-medium"
				tint_color = Color("#ffb347") # Pastell-Orange
			"wind_ring":
				size = Vector3(float(p["w"]), 0.1, float(p["d"])) # duenner Ring
				model_path = "plattformer/platform-medium" # unsichtbar, nur Tracer
				tint_color = Color(0, 0, 0, 0) # voll transparent
			"wither":
				size = Vector3(float(p["w"]), 0.55, float(p["d"]))
				model_path = "plattformer/platform-medium"
				tint_color = Color("#8b5e3c") # Braun
		
		var node := Models.make_sized(String(p["model"]), size)
		if kind == "wind_ring":
			node.visible = false # nur Tracer sichtbar
		Models.tint(node, tint_color)
		add_child(node)
		_plat_nodes.append(node)
	
	# Windring-Previews (dauerhafte Ring-Meshes)
	for i in config["platforms"].size():
		var p: Dictionary = config["platforms"][i]
		if String(p["kind"]) == "wind_ring":
			var radius: float = float(p.get("radius", 1.5))
			var m := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = radius * 0.9
			torus.outer_radius = radius
			m.mesh = torus
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color(0.6, 0.8, 1.0, 0.4)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.material_override = mat
			m.position = platform_pos(i) + Vector3(0, 0.1, 0)
			m.rotation.x = PI / 2.0
			add_child(m)
			_wind_ring_tracers.append(m)
	
	# 2. Pollen als MultiMesh (83 Stueck)
	var coin_holder := Models.make("plattformer/coin", 0.6)
	var coin_mesh: Mesh
	for child in coin_holder.get_children():
		if child is MeshInstance3D:
			coin_mesh = (child as MeshInstance3D).mesh
			break
	if coin_mesh:
		_pollen_multimesh = MultiMesh.new()
		_pollen_multimesh.mesh = coin_mesh
		_pollen_multimesh.instance_count = config["pollen"].size()
		_pollen_multimesh.use_colors = true
		_pollen_nodes = MultiMeshInstance3D.new()
		_pollen_nodes.multimesh = _pollen_multimesh
		add_child(_pollen_nodes)
	_pollen_positions.clear()
	for c: Dictionary in config["pollen"]:
		var pos := Vector3(float(c["x"]), float(c["y"]), float(c["z"]))
		_pollen_positions.append(pos)
	coin_holder.queue_free()
	
	# 3. Wächter (13 Stueck) - FORMA Modelle
	for gi in config["guardians"].size():
		var g: Dictionary = config["guardians"][gi]
		var gtype: String = String(g["type"])
		var node: Node3D
		match gtype:
			"root_walker":
				node = Models.make("custom/guardian_root", 0.9)
				Models.tint(node, Color(0.55, 0.37, 0.24))
			"bloom_drone":
				node = Models.make("custom/guardian_bloom", 0.7)
				Models.tint(node, Color(1.0, 0.8, 0.4))
			"wind_spirit":
				node = Models.make("custom/guardian_wind", 1.2)
				Models.tint(node, Color(0.66, 0.82, 0.9, 0.4))
		node.position = Vector3.ZERO
		add_child(node)
		_guardian_nodes.append(node)
		_last_guardian_anim.append(0.0)
	
	# 4. Pickups (15 Stueck)
	for pi in config["pickups"].size():
		var pk: Dictionary = config["pickups"][pi]
		var ptype: String = String(pk["type"])
		var node: Node3D
		match ptype:
			"pollen_bonus":
				node = Models.make("plattformer/block-coin", 0.8)
				Models.tint(node, Color("#ffd23d"))
			"double_jump":
				node = Models.make("custom/powerup_wings", 0.6)
				Models.tint(node, Color("#ffffff", 0.8))
			"speed_boost":
				node = Models.make("plattformer/coin", 0.7)
				Models.tint(node, Color("#00ff88"))
			"shield":
				node = Models.make("plattformer/brick", 0.6)
				Models.tint(node, Color("#4fa3ff"))
		node.position = Vector3.ZERO
		add_child(node)
		_pickup_nodes.append(node)
	
	# 5. Fahne auf Goal-Plattform (Index 54, 5x5)
	var goal: Dictionary = config["goal"]
	_flag = Models.make("plattformer/flag", 2.2)
	_flag.position = Vector3(float(goal["x"]), float(goal["y"]), float(goal["z"]))
	add_child(_flag)
	
	# 6. Deko pro Etappe (Wolken, Graeser)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var props: Array = []
	# Wolken ueber dem ganzen Level
	for i in 20:
		props.append({"model": "plattformer/cloud", "x": rng.randf_range(-30, 30), "y": rng.randf_range(-25, -10),
			"z": rng.randf_range(-180, 20), "h": rng.randf_range(4, 7), "ry": rng.randf_range(0, 360)})
	# Graeser auf statischen Plattformen Etappe 1 (0-21)
	for i in min(22, config["platforms"].size()):
		var p: Dictionary = config["platforms"][i]
		if String(p["kind"]) == "static" and rng.randf() < 0.6:
			props.append({"model": "plattformer/grass", "x": float(p["x"]) + float(p["w"]) * 0.3, "y": float(p["y"]),
				"z": float(p["z"]) + float(p["d"]) * 0.3, "h": 0.35, "ry": rng.randf_range(0, 360)})
	# Baeume/Steine Etappe 2 (22-39)
	for i in range(22, min(40, config["platforms"].size())):
		var p: Dictionary = config["platforms"][i]
		if String(p["kind"]) == "static" and rng.randf() < 0.4:
			props.append({"model": "plattformer/grass-small", "x": float(p["x"]) + rng.randf_range(-1, 1), "y": float(p["y"]),
				"z": float(p["z"]) + rng.randf_range(-1, 1), "h": 0.5, "ry": rng.randf_range(0, 360)})
	# Kristalle Etappe 3 (40-54)
	for i in range(40, min(55, config["platforms"].size())):
		var p: Dictionary = config["platforms"][i]
		if String(p["kind"]) == "static" and rng.randf() < 0.3:
			props.append({"model": "plattformer/brick", "x": float(p["x"]) + rng.randf_range(-1.5, 1.5), "y": float(p["y"]),
				"z": float(p["z"]) + rng.randf_range(-1.5, 1.5), "h": 0.6, "ry": rng.randf_range(0, 360)})
	Level.props(self, props)

func platform_pos(i: int) -> Vector3:
	if i < 0 or i >= config["platforms"].size():
		return Vector3.ZERO
	var p: Dictionary = config["platforms"][i]
	return Vector3(float(p["x"]), float(p["y"]), float(p["z"]))

func _show_start() -> void:
	input.capture(false)
	var best: int = Save.read("best_pollen", 0)
	var lines: Array[String] = [
		"Ziehe zum Laufen, tippe rechts zum Springen",
		"Sammle 45 Pollen und erreiche die Gipfel-Fahne",
		"Blühende Plattformen katapultieren dich hoch",
		"Windringe geben vertikalen Boost"
	]
	menu = Ui.info_screen(self, "Schwebende Gärten", lines, "Start", _start)
	if best > 0:
		Ui.label(menu, "Bestwert: %d Pollen" % best, Vector2(0, 120), 26)
	if Save.read("skin_unlocked", false):
		hud.toast("Spezial-Look verfügbar!")

func _show_end(title: String) -> void:
	input.capture(false)
	var phase_reached: int = _phase + 1
	menu = Ui.screen(self, title)
	Ui.label(menu, "Pollen: %d   Zeit: %d s   Etappen: %d/3" % [sim.score, int(sim.time), phase_reached], Vector2.ZERO, 28)
	if sim.status == "won":
		var best: int = max(sim.score, Save.read("best_pollen", 0))
		Save.store("best_pollen", best)
		Ui.label(menu, "Bestwert: %d" % best, Vector2(0, 40), 24)
		if sim.score >= 60 and not Save.read("skin_unlocked", false):
			Save.store("skin_unlocked", true)
			hud.toast("Neuer Look freigeschaltet!")
	Ui.label(menu, "Maximal möglich: 83 Pollen", Vector2(0, 70), 20)
	Ui.menu_button(menu, "Neu starten", "green").pressed.connect(_start)

func _start() -> void:
	_close_menu()
	sim = Sim.new(config)
	look_yaw = 0.0
	look_pitch = -0.25
	_phase = 0
	_hint_shown = true
	# Skin anwenden
	if Save.read("skin_unlocked", false):
		Models.tint(rig.hero(), Color("#ffd700"))
	hud.toast("Los!")

func _pause() -> void:
	if menu != null:
		return
	input.capture(false)
	menu = Ui.screen(self, "Pause")
	Ui.menu_button(menu, "Weiter", "green").pressed.connect(_close_menu)
	Ui.menu_button(menu, "Neu starten", "yellow").pressed.connect(_start)
	Ui.menu_button(menu, "Beenden", "red").pressed.connect(func(): get_tree().quit())

func _close_menu() -> void:
	if menu != null:
		menu.get_meta("screen").queue_free()
		menu = null
	input.capture(true)

func _unhandled_input(event: InputEvent) -> void:
	if menu == null:
		input.event(event)

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_clock += dt
	if menu == null:
		_gather_input()
		sim.step(dt)
		_play_events()
		if sim.status != "playing":
			Sfx.play(self, "confirm" if sim.status == "won" else "lose")
			_show_end("Geschafft!" if sim.status == "won" else "Verloren")
	input.end_frame()
	rig.pitch = look_pitch
	rig.update(sim.player_pos, sim.yaw, dt, sim.player_y)
	_animate()
	_update_view()

func _gather_input() -> void:
	if autoplay:
		look_yaw = sim.yaw
		return
	input.poll()
	var look: Vector2 = input.take_look()
	look_yaw -= look.x
	look_pitch = clampf(look_pitch - look.y, -1.2, 1.2)
	if input.cam_pressed:
		rig.toggle()
	if input.pause_pressed:
		_pause()
	sim.move = input.move
	sim.yaw = look_yaw
	sim.sprint = input.sprint
	if input.jump_pressed:
		sim.jump_request = true
	_moving = input.move.length() > 0.1

func _play_events() -> void:
	for e: Dictionary in sim.events:
		var feet := Vector3(sim.player_pos.x, sim.player_y, sim.player_pos.y)
		match String(e["t"]):
			"jump":
				Sfx.play(self, "jump_a", -6.0)
			"land":
				Sfx.play(self, "plat_land", -6.0)
				Fx3d.ring(self, feet + Vector3(0, 0.05, 0), Color(1, 1, 1, 0.6), 0.8)
			"pollen":
				var c: Dictionary = config["pollen"][e["i"]]
				var pos := Vector3(float(c["x"]), float(c["y"]), float(c["z"]))
				Fx3d.burst(self, pos, Color("#ffd23d"), 8)
				Fx3d.float_text(self, pos + Vector3(0, 0.5, 0), "+1", Color("#ffd23d"))
				Sfx.play(self, "plat_coin")
				rig.shake(0.03)
			"bloom":
				Fx3d.explosion(self, feet + Vector3(0, 0.5, 0), Color("#ffb347"))
				Sfx.play(self, "powerup", -4.0)
				hud.toast("Boost!", Color("#ffb347"))
				rig.kick(0.15)
			"wind_boost":
				Fx3d.tracer(self, feet, feet + Vector3(0, 5, 0), Color(0.6, 0.8, 1.0))
				Sfx.play(self, "jump_b", -4.0)
				hud.toast("Wind!", Color(0.6, 0.8, 1.0))
				rig.kick(0.1)
			"guardian_defeat":
				var gtype: String = String(e["type"])
				var bonus: int = int(e["bonus"])
				Fx3d.burst(self, feet + Vector3(0, 1, 0), Color("#00ff88"), 15)
				Sfx.play(self, "enemy_destroy", -4.0)
				hud.toast("+%d Pollen" % bonus, Color("#00ff88"))
				rig.shake(0.05)
			"hit":
				Sfx.play(self, "hit", -6.0)
				hud.hurt()
				rig.shake(0.08)
			"fall":
				Sfx.play(self, "plat_fall")
				hud.hurt()
			"respawn":
				hud.toast("Weiter geht's!")
			"goal":
				Fx3d.explosion(self, feet + Vector3(0, 1, 0), Color("#ffd23d"))
				Sfx.play(self, "confirm", -4.0)
			"pickup":
				var ptype: String = String(e["type"])
				var amount: int = int(e.get("amount", 0))
				var colors := {"pollen_bonus": Color("#ffd23d"), "double_jump": Color("#ffffff"), "speed_boost": Color("#00ff88"), "shield": Color("#4fa3ff")}
				var names := {"pollen_bonus": "Pollen +%d" % amount, "double_jump": "Doppelsprung!", "speed_boost": "Tempo!", "shield": "Schild!"}
				Fx3d.burst(self, feet + Vector3(0, 1, 0), colors.get(ptype, Color.WHITE), 12)
				Fx3d.float_text(self, feet + Vector3(0, 1.5, 0), names.get(ptype, "Pickup"), colors.get(ptype, Color.WHITE))
				Sfx.play(self, "powerup")
			"shield_block":
				Fx3d.ring(self, feet + Vector3(0, 1, 0), Color("#4fa3ff", 0.6), 1.5)
				Sfx.play(self, "enemy_hurt", -8.0)
			"checkpoint":
				Fx3d.ring(self, feet + Vector3(0, 0.1, 0), Color("#00ff88"), 1.2)
				Sfx.play(self, "plat_coin", -4.0)
				rig.kick(0.08)
				hud.toast("Rastplatz!")
			"wind_spirit_touch":
				Fx3d.ring(self, feet + Vector3(0, 1, 0), Color(0.6, 0.8, 1.0, 0.6), 1.5)
				Sfx.play(self, "pluck", -6.0)
	sim.events.clear()

func _animate() -> void:
	# Spieler-Animation
	var animation := "jump" if not sim.on_ground else ("walk" if (_moving or autoplay and sim.move.length() > 0.1) else "idle")
	Models.play(rig.hero(), animation)
	
	# Wächter-Animationen
	for gi in _guardian_nodes.size():
		if gi >= sim._guardians.size() or sim._guardian_dead[gi]:
			_guardian_nodes[gi].visible = false
			continue
		var g: Dictionary = sim._guardians[gi]
		var gtype: String = String(g["type"])
		var pos: Vector3 = sim._guardian_pos[gi]
		_guardian_nodes[gi].position = pos
		_guardian_nodes[gi].visible = true
		_last_guardian_anim[gi] += 1.0 / 60.0 # approximate
		match gtype:
			"root_walker":
				Models.play(_guardian_nodes[gi], "walk")
				# Drehung in Laufrichtung
				if sim._guardian_patrol_dir[gi] > 0:
					_guardian_nodes[gi].rotation.y = -PI / 2
				else:
					_guardian_nodes[gi].rotation.y = PI / 2
			"bloom_drone":
				Models.play(_guardian_nodes[gi], "idle")
				_guardian_nodes[gi].rotation.y = _last_guardian_anim[gi] * 0.5
				# Schwebe-Offset
				_guardian_nodes[gi].position.y += sin(_clock * 3.0) * 0.15
			"wind_spirit":
				Models.play(_guardian_nodes[gi], "idle")
				_guardian_nodes[gi].rotation.y = _last_guardian_anim[gi] * 1.0
				_guardian_nodes[gi].position.y += sin(_clock * 2.0) * 0.2
	
	# Pickup-Animationen (Drehen, Schweben)
	for pi in _pickup_nodes.size():
		if pi >= sim._pickups.size() or sim._pickup_taken[pi]:
			_pickup_nodes[pi].visible = false
			continue
		var pk: Dictionary = sim._pickups[pi]
		var plat_idx: int = int(pk["platform"])
		if plat_idx < 0 or plat_idx >= config["platforms"].size():
			_pickup_nodes[pi].visible = false
			continue
		var offset: Dictionary = pk["offset"]
		var base_pos: Vector3 = platform_pos(plat_idx)
		var pos: Vector3 = base_pos + Vector3(float(offset["x"]), float(offset["y"]), float(offset["z"]))
		_pickup_nodes[pi].position = pos + Vector3(0, sin(_clock * 2.0 + pi) * 0.15, 0)
		_pickup_nodes[pi].rotation.y = _clock * 2.0
		_pickup_nodes[pi].visible = true
	
	# Windring-Tracer pulsieren
	for ti in _wind_ring_tracers.size():
		var tracer := _wind_ring_tracers[ti]
		tracer.scale = Vector3.ONE * (1.0 + sin(_clock * 2.0 + ti) * 0.1)
	
	# Fahne wehen
	if _flag:
		_flag.rotation.y = sin(_clock * 2.0) * 0.2

func _update_view() -> void:
	# Plattformen
	for i in _plat_nodes.size():
		var p: Vector3 = sim.platform_pos(i)
		var node := _plat_nodes[i]
		node.visible = sim.platform_alive(i)
		node.position = Vector3(p.x, p.y - 0.275, p.z) # Zentrum auf Oberflaeche
		var state: int = sim.platform_state(i)
		if state == 1: # wackelt (falling)
			node.position.x += sin(_clock * 60.0) * 0.05
		elif state == 3: # verfaellt (wither)
			node.modulate.a = 0.3
	
	# Pollen MultiMesh
	if _pollen_multimesh and _pollen_positions.size() == _pollen_multimesh.instance_count:
		for i in _pollen_positions.size():
			if i < sim.pollen_taken.size() and sim.pollen_taken[i]:
				_pollen_multimesh.set_instance_transform(i, Transform3D.IDENTITY.translated(Vector3(0, -100, 0)))
			else:
				var pos := _pollen_positions[i]
				var xform := Transform3D.IDENTITY.translated(pos + Vector3(0, sin(_clock * 3.0 + i * 0.1) * 0.1, 0))
				xform.basis = Basis(Vector3(0, 1, 0), _clock * 3.0)
				_pollen_multimesh.set_instance_transform(i, xform)
	
	# HUD
	var needed: int = int(config["coins_needed"])
	hud.set_bar("time", 1.0 - sim.time / float(config["time_limit"]))
	hud.set_text("pollen", "Pollen %d/%d" % [sim.score, needed])
	hud.set_text("lives", "Leben %d" % sim.lives)
	
	# Etappen-Wechsel bei Index 22/40
	var new_phase: int = 0
	if sim.last_standing >= 40:
		new_phase = 2
	elif sim.last_standing >= 22:
		new_phase = 1
	if new_phase != _phase:
		_phase = new_phase
		match _phase:
			1:
				World.build(self, "abend", {"fog_density": 0.003, "sun_energy": 1.0, "ambient": 0.4})
				hud.toast("Etappe 2: Abenddämmerung")
			2:
				World.build(self, "nacht", {"fog_density": 0.005, "sun_energy": 0.6, "ambient": 0.25})
				hud.toast("Etappe 3: Nacht")
	
	# Hint nach 35s ausblenden
	if _hint_shown and sim.time > 35.0:
		hud.add_hint("")
		_hint_shown = false
	
	# Pickup-Einsammeln prüfen (Abstand)
	for pi in _pickup_nodes.size():
		if pi >= sim._pickups.size() or sim._pickup_taken[pi]:
			continue
		var pk: Dictionary = sim._pickups[pi]
		var plat_idx: int = int(pk["platform"])
		var offset: Dictionary = pk["offset"]
		var base_pos: Vector3 = platform_pos(plat_idx)
		var pickup_pos: Vector3 = base_pos + Vector3(float(offset["x"]), float(offset["y"]), float(offset["z"]))
		var d := Vector3(sim.player_pos.x - pickup_pos.x, sim.player_y + 0.5 - pickup_pos.y, sim.player_pos.y - pickup_pos.z)
		if d.length() < 1.0:
			sim.collect_pickup(pi)
	
	# Windring-Trigger prüfen
	for i in config["platforms"].size():
		var p: Dictionary = config["platforms"][i]
		if String(p["kind"]) == "wind_ring" and sim.platform_alive(i):
			var c := platform_pos(i)
			var rad: float = float(p.get("radius", 1.5))
			var d2d := Vector2(sim.player_pos.x - c.x, sim.player_pos.y - c.z)
			if d2d.length() <= rad and sim.player_y >= c.y - 0.5 and sim.player_y <= c.y + 3.0:
				sim.trigger_wind_ring(i)