extends Node3D
## Darstellung und Eingabe von Wolken-Springer (3D-Plattformer, 3 Stages).
## Steuerung: WASD/Pfeile, Maus (Umsehen), Leertaste (Springen), Shift (Rennen), Esc (Pause).
## Touch: Virtueller Stick, Sprung-Knopf, Wischen für Kamera.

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
var _checkpoint_nodes: Array[Node3D] = []
var _coin_nodes: Array[Node3D] = []
var _flag: Node3D
var _enemy_nodes: Array[Node3D] = []
var _pickup_nodes: Array[Node3D] = []
var _boss_node: Node3D
var _moving := false
var _current_stage: int = 1
var _tutorial_arrows: Array[Node3D] = []
var _hint_shown: bool = false
var _boss_bar_id: String = ""
var _trail_color: Color = Color("#00ffff")


func _ready() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	rig = Rig.new()
	add_child(rig)
	rig.third_person = true
	rig.set_hero(Models.make("custom/windgeist", 1.0))
	rig.set_viewmodel(Node3D.new())
	hud = Hud.new()
	add_child(hud)
	hud.add_bar("time", Rect2(24, 24, 320, 22), Color("#4fa3ff"))
	hud.add_text("coins", Vector2(24, 54), 30)
	hud.add_text("lives", Vector2(24, 94), 24)
	hud.add_text("stage", Vector2(24, 134), 22)
	hud.add_pause(_pause)
	hud.add_hint("Stick: laufen | Tippen: springen | Wischen: Kamera")
	input = Input3D.new(hud, ["jump", "cam"], [], [KEY_SPACE])
	sim = Sim.new(config)
	_load_stage(1)
	_show_start()


func _load_stage(stage_num: int) -> void:
	_current_stage = stage_num
	_clear_level()
	var stage_cfg: Dictionary = config["stages"][stage_num - 1]
	World.build(self, String(stage_cfg["world_tag"]), {"fog_density": float(stage_cfg["fog_density"]), "ambient": float(stage_cfg["ambient"])})
	_build_level(stage_cfg)
	sim = Sim.new(config)
	sim._load_stage(stage_num)
	look_yaw = 0.0
	look_pitch = -0.25
	_tutorial_arrows.clear()
	_hint_shown = false
	_boss_bar_id = ""


func _clear_level() -> void:
	for n in _plat_nodes:
		if n and n.is_inside_tree():
			n.queue_free()
	for n in _checkpoint_nodes:
		if n and n.is_inside_tree():
			n.queue_free()
	for n in _coin_nodes:
		if n and n.is_inside_tree():
			n.queue_free()
	for n in _enemy_nodes:
		if n and n.is_inside_tree():
			n.queue_free()
	for n in _pickup_nodes:
		if n and n.is_inside_tree():
			n.queue_free()
	if _flag and _flag.is_inside_tree():
		_flag.queue_free()
	if _boss_node and _boss_node.is_inside_tree():
		_boss_node.queue_free()
	for n in _tutorial_arrows:
		if n and n.is_inside_tree():
			n.queue_free()
	_plat_nodes.clear()
	_checkpoint_nodes.clear()
	_coin_nodes.clear()
	_enemy_nodes.clear()
	_pickup_nodes.clear()
	_flag = null
	_boss_node = null
	_tutorial_arrows.clear()


func _build_level(stage_cfg: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = stage_cfg["name"].hash()

	for p: Dictionary in stage_cfg["platforms"]:
		var size := Vector3(float(p["w"]), 0.55, float(p["d"]))
		var node := Models.make_sized(String(p["model"]), size)
		if String(p["kind"]) == "falling":
			Models.tint(node, Color(0.7, 0.7, 0.8))
		elif String(p["kind"]) == "slide":
			Models.tint(node, Color(0.6, 0.8, 1.0))
		elif String(p["kind"]) == "lift":
			Models.tint(node, Color(0.8, 1.0, 0.7))
		elif String(p["kind"]) == "rotating":
			Models.tint(node, Color(1.0, 0.9, 0.6))
		add_child(node)
		_plat_nodes.append(node)
		if p.get("checkpoint", false):
			var checkpoint := Models.make("custom/rastplatz", 1.0)
			checkpoint.position = Vector3(float(p["x"]), float(p["y"]), float(p["z"]))
			add_child(checkpoint)
			_checkpoint_nodes.append(checkpoint)

	var props: Array = []
	for i in 20:
		props.append({"model": "plattformer/cloud", "x": rng.randf_range(-30, 30), "y": rng.randf_range(-25, -10),
			"z": rng.randf_range(-50, 50), "h": rng.randf_range(4, 8), "ry": rng.randf_range(0, 360)})
	for p: Dictionary in stage_cfg["platforms"]:
		if String(p["kind"]) == "static" and rng.randf() < 0.6:
			props.append({"model": "plattformer/grass", "x": float(p["x"]) + float(p["w"]) * 0.3, "y": float(p["y"]),
				"z": float(p["z"]) + float(p["d"]) * 0.3, "h": 0.35, "ry": rng.randf_range(0, 360)})
	Level.props(self, props)

	for c: Dictionary in stage_cfg["coins"]:
		var coin := Models.make("custom/windkristall", 0.5)
		coin.position = Vector3(float(c["x"]), float(c["y"]), float(c["z"]))
		add_child(coin)
		_coin_nodes.append(coin)

	for ei in stage_cfg["enemies"].size():
		var e: Dictionary = stage_cfg["enemies"][ei]
		var plat_idx: int = e["platform"]
		var plat_y: float = float(stage_cfg["platforms"][plat_idx]["y"])
		var path: Array = e["path"]
		var enemy_pos: Vector3 = Vector3(float(path[0]["x"]), plat_y + 0.5, float(path[0]["z"]))
		var enemy := Models.make("custom/sturmwolke", 1.0)
		enemy.position = enemy_pos
		add_child(enemy)
		_enemy_nodes.append(enemy)

	for pi in stage_cfg["pickups"].size():
		var p: Dictionary = stage_cfg["pickups"][pi]
		var plat_idx: int = p["platform"]
		var plat_pos: Vector3 = Vector3(float(stage_cfg["platforms"][plat_idx]["x"]), float(stage_cfg["platforms"][plat_idx]["y"]), float(stage_cfg["platforms"][plat_idx]["z"]))
		var pickup_pos: Vector3 = plat_pos + Vector3(float(p["offset"]["x"]), float(p["offset"]["y"]), float(p["offset"]["z"]))
		var pickup := Models.make("custom/windkristall", 0.5)
		pickup.position = pickup_pos
		match String(p["type"]):
			"wind_gust":
				Models.tint(pickup, Color("#ffeb3b"))
			"shield":
				Models.tint(pickup, Color("#2196f3"))
			"time_bonus":
				Models.tint(pickup, Color("#4caf50"))
		add_child(pickup)
		_pickup_nodes.append(pickup)

	var goal: Dictionary = stage_cfg["goal"]
	_flag = Models.make("plattformer/flag", 2.2)
	_flag.position = Vector3(float(goal["x"]), float(goal["y"]), float(goal["z"]))
	add_child(_flag)

	if stage_cfg.has("boss"):
		var boss_pos: Vector3 = Vector3(float(goal["x"]), float(goal["y"]) + 3.0, float(goal["z"]))
		_boss_node = Models.make("custom/bosswolke", 1.2)
		_boss_node.position = boss_pos
		add_child(_boss_node)
		_boss_bar_id = "boss"
		hud.add_bar("boss", Rect2(340, 660, 600, 22), Color("#c03030"))

	_build_tutorial_arrows(stage_cfg)


func _build_tutorial_arrows(stage_cfg: Dictionary) -> void:
	var plats: Array = stage_cfg["platforms"]
	for i in range(min(3, plats.size() - 1)):
		var p1: Vector3 = Vector3(float(plats[i]["x"]), float(plats[i]["y"]), float(plats[i]["z"]))
		var p2: Vector3 = Vector3(float(plats[i + 1]["x"]), float(plats[i + 1]["y"]), float(plats[i + 1]["z"]))
		var mid: Vector3 = (p1 + p2) * 0.5
		mid.y += 1.5
		Fx3d.tracer(self, p1 + Vector3(0, 0.5, 0), p2 + Vector3(0, 0.5, 0), Color("#00ffff"))


func _show_start() -> void:
	input.capture(false)
	var stage_cfg: Dictionary = config["stages"][_current_stage - 1]
	var lines: Array[String] = [
		"WASD: laufen    Maus: umsehen",
		"Leertaste: springen (auch kurz nach Kante)",
		"Sammle %d Windkristalle und erreiche die Fahne." % int(stage_cfg["coins_needed"]),
		"Fällst du, geht es zum letzten Rastplatz."
	]
	menu = Ui.info_screen(self, "Wolken-Springer", lines, "Start", _start)
	menu.get_meta("screen").set("size", Vector2(1280, 720))

	for s in range(3):
		var best_coins: int = Save.read("best_coins_%d" % (s + 1), 0)
		var best_time: int = Save.read("best_time_%d" % (s + 1), 999)
		if best_coins > 0 or best_time < 999:
			var time_str: String = str(best_time) if best_time < 999 else "---"
			var line: String = "Etappe " + str(s + 1) + ": " + str(best_coins) + " Kristalle, " + time_str + "s"
			Ui.label(menu, line, Vector2.ZERO, 22)

	var unlocked: int = Save.read("unlocked", 1)
	if unlocked > 1:
		Ui.menu_button(menu, "Etappe wählen", "yellow").pressed.connect(_show_stage_select)

	var daily_coins: int = Save.read("daily_coins", 0)
	var daily_date: String = Save.read("daily_date", "")
	var dt: Dictionary = Time.get_datetime_dict_from_system()
	var today: String = "%04d-%02d-%02d" % [dt["year"], dt["month"], dt["day"]]
	if daily_date != today:
		daily_coins = 0
		Save.store("daily_date", today)
	Ui.label(menu, "Tagesziel: Sammle 50 Kristalle heute (%d/50)" % daily_coins, Vector2.ZERO, 20)


func _show_stage_select() -> void:
	if menu != null:
		menu.get_meta("screen").queue_free()
	menu = Ui.screen(self, "Etappe wählen")
	var unlocked: int = Save.read("unlocked", 1)
	for s in 3:
		var locked: bool = (s + 1) > unlocked
		var btn = Ui.menu_button(menu, "Etappe %d" % (s + 1), "green" if not locked else "gray")
		if locked:
			btn.disabled = true
		else:
			var stage_num: int = s + 1
			btn.pressed.connect(_on_stage_selected.bind(stage_num))
	Ui.menu_button(menu, "Zurück", "gray").pressed.connect(_show_start)


func _on_stage_selected(stage_num: int) -> void:
	_close_menu()
	_load_stage(stage_num)
	hud.toast("Etappe %d" % stage_num)


func _show_end(title: String) -> void:
	input.capture(false)
	menu = Ui.screen(self, title)
	var stage_cfg: Dictionary = config["stages"][_current_stage - 1]
	var stats: String = "Kristalle: %d/%d   Zeit: %ds   Bestwert: %d   Bestzeit: %ds" % [
		sim.score, int(stage_cfg["coins_needed"]), int(sim.time),
		Save.read("best_coins_%d" % _current_stage, 0),
		Save.read("best_time_%d" % _current_stage, 999)
	]
	Ui.label(menu, stats, Vector2.ZERO, 26)

	if sim.status == "lost":
		var needed: int = int(stage_cfg["coins_needed"]) - sim.score
		if needed > 0 and needed <= 3:
			Ui.label(menu, "Nur %d Kristalle fehlten!" % needed, Vector2.ZERO, 24)
		elif sim.time >= float(stage_cfg["time_limit"]) - 2.0:
			Ui.label(menu, "Nur %.1f s zu langsam!" % (float(stage_cfg["time_limit"]) - sim.time), Vector2.ZERO, 24)

	Ui.menu_button(menu, "Neu starten", "green").pressed.connect(_restart_same_stage)
	Ui.menu_button(menu, "Etappe wählen", "yellow").pressed.connect(_show_stage_select)

	if sim.status == "won":
		Save.store("best_coins_%d" % _current_stage, max(sim.score, Save.read("best_coins_%d" % _current_stage, 0)))
		Save.store("best_time_%d" % _current_stage, min(int(sim.time), Save.read("best_time_%d" % _current_stage, 999)))
		var unlocked: int = Save.read("unlocked", 1)
		if _current_stage >= unlocked:
			Save.store("unlocked", _current_stage + 1)
		var daily_coins: int = Save.read("daily_coins", 0)
		Save.store("daily_coins", daily_coins + sim.score)


func _restart_same_stage() -> void:
	_close_menu()
	_load_stage(_current_stage)
	hud.toast("Neu starten!")
	input.capture(true)


func _start() -> void:
	_close_menu()
	sim = Sim.new(config)
	sim._load_stage(_current_stage)
	look_yaw = 0.0
	look_pitch = -0.25
	hud.toast("Los!")


func _pause() -> void:
	if menu != null:
		return
	input.capture(false)
	menu = Ui.screen(self, "Pause")
	Ui.menu_button(menu, "Weiter", "green").pressed.connect(_close_menu)
	Ui.menu_button(menu, "Neu starten", "yellow").pressed.connect(_restart_same_stage)
	Ui.menu_button(menu, "Etappe wählen", "gray").pressed.connect(_show_stage_select)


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
			_show_end("Gipfel erreicht!" if sim.status == "won" else "Abgestürzt")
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
				var jump_snd: String = "plat_jump_%s" % ["a", "b", "c"][randi() % 3]
				Sfx.play(self, jump_snd, -4.0)
				Fx3d.ring(self, feet + Vector3(0, 0.05, 0), Color(1, 1, 1, 0.6), 1.0)
			"land":
				Sfx.play(self, "plat_land", -6.0)
				Fx3d.ring(self, feet + Vector3(0, 0.05, 0), Color(1, 1, 1, 0.6), 1.0)
				rig.kick(0.06)
			"coin":
				var c: Dictionary = config["stages"][_current_stage - 1]["coins"][e["i"]]
				var pos := Vector3(float(c["x"]), float(c["y"]), float(c["z"]))
				Fx3d.burst(self, pos, Color("#ffd23d"), 12)
				Fx3d.float_text(self, pos + Vector3(0, 0.5, 0), "+1", Color("#ffd23d"))
				Sfx.play(self, "plat_coin", -3.0)
			"fall":
				Sfx.play(self, "plat_fall")
				hud.hurt()
			"respawn":
				hud.toast("Weiter geht's!")
				Fx3d.burst(self, feet, Color("#00ffff"), 10)
			"goal":
				Fx3d.explosion(self, feet + Vector3(0, 1, 0), Color("#ffd23d"))
			"goal_blocked":
				hud.toast("Noch %d Kristalle nötig!" % (e["needed"] - e["have"]))
			"hit":
				hud.hurt()
				rig.shake(0.1)
				Sfx.play(self, "drop", -5.0)
			"enemy_defeated":
				var ep: Vector2 = e["pos"]
				var pos3d: Vector3 = Vector3(ep.x, sim.player_y, ep.y)
				Fx3d.burst(self, pos3d, Color("#ffffff"), 15)
				Sfx.play(self, "enemy_hurt", -3.0)
				Fx3d.float_text(self, pos3d + Vector3(0, 1, 0), "+1", Color("#ffffff"))
			"pickup":
				var pp: Vector2 = e["pos"]
				var pos3d: Vector3 = Vector3(pp.x, sim.player_y, pp.y)
				var ptype: String = String(e["type"])
				match ptype:
					"wind_gust":
						hud.toast("Windschub!")
						Fx3d.ring(self, pos3d, Color("#ffeb3b"), 1.5)
					"shield":
						hud.toast("Schild aktiv!")
						Fx3d.ring(self, pos3d, Color("#2196f3"), 1.5)
					"time_bonus":
						hud.toast("Zeitbonus +30s!")
						Fx3d.ring(self, pos3d, Color("#4caf50"), 1.5)
				Sfx.play(self, "powerup", -2.0)
			"boss_hit":
				var hp: float = e["hp"]
				if _boss_bar_id != "":
					var max_hp: float = float(config["stages"][_current_stage - 1]["boss"]["hp"])
					hud.set_bar("boss", hp / max_hp)
			"phase_change":
				var phase: int = e["phase"]
				hud.toast("Phase %d!" % phase)
				if phase == 2:
					rig.distance = 5.5
				elif phase == 3:
					rig.distance = 5.0
			"lightning_warn":
				var lp: Vector2 = e["pos"]
				var pos3d: Vector3 = Vector3(lp.x, sim.player_y + 2.0, lp.y)
				Fx3d.tracer(self, pos3d + Vector3(0, 10, 0), pos3d, Color("#ff6600"))
				Sfx.play(self, "blaster", -10.0)
			"lightning_strike":
				var lp: Vector2 = e["pos"]
				var pos3d: Vector3 = Vector3(lp.x, sim.player_y, lp.y)
				Fx3d.explosion(self, pos3d, Color("#ff6600"))
				rig.shake(0.2)
				Sfx.play(self, "blaster")
			"boss_wind_gust":
				rig.shake(0.15)
			"shield_block":
				Fx3d.ring(self, feet, Color("#2196f3"), 1.0)
				Sfx.play(self, "powerup", -6.0)
			"tutorial_done":
				if not _hint_shown:
					_hint_shown = true
					hud.add_hint("Stick: laufen | Tippen: springen | Wischen: Kamera")
		sim.events.clear()


func _animate() -> void:
	var animation := "jump" if not sim.on_ground else ("walk" if (_moving or autoplay and sim.move.length() > 0.1) else "idle")
	Models.play(rig.hero(), animation)
	rig.hero().rotation.y = 0.0 if not autoplay else 0.0

	for coin in _coin_nodes:
		if coin and coin.is_inside_tree():
			coin.rotation.y = _clock * 3.0

	for cp in _checkpoint_nodes:
		if cp and cp.is_inside_tree():
			cp.rotation.y = _clock * 1.0

	if _flag and _flag.is_inside_tree():
		_flag.rotation.y = sin(_clock * 2.0) * 0.2

	for ei in _enemy_nodes.size():
		if ei < sim._enemy_positions.size():
			var epos: Vector3 = sim._enemy_positions[ei]
			var node: Node3D = _enemy_nodes[ei]
			if node and node.is_inside_tree():
				node.position = epos
				node.rotation.y = _clock * 1.0

	for pi in _pickup_nodes.size():
		if pi < sim._pickup_taken.size() and not sim._pickup_taken[pi]:
			var node: Node3D = _pickup_nodes[pi]
			if node and node.is_inside_tree():
				node.rotation.y = _clock * 4.0
				node.position.y += sin(_clock * 4.0) * 0.02

	if _boss_node and _boss_node.is_inside_tree() and sim._boss_hp > 0.0:
		_boss_node.position = sim._boss_position
		_boss_node.rotation.y = _clock * 0.5
		var hp_ratio: float = sim._boss_hp / float(config["stages"][_current_stage - 1]["boss"]["hp"])
		var r: float = lerpf(1.0, 0.5, 1.0 - hp_ratio)
		var g: float = lerpf(0.6, 0.0, 1.0 - hp_ratio)
		Models.tint(_boss_node, Color(r, g, 0.0))


func _update_view() -> void:
	for i in _plat_nodes.size():
		if i < sim._stage_cfg["platforms"].size():
			var p: Vector3 = sim.platform_pos(i)
			var node := _plat_nodes[i]
			node.visible = sim.platform_alive(i)
			node.position = Vector3(p.x, p.y - 0.55, p.z)
			if sim.platform_state(i) == 1:
				node.position.x += sin(_clock * 60.0) * 0.05

	for n in _checkpoint_nodes:
		n.rotation.y = _clock * 1.0

	for i in _coin_nodes.size():
		_coin_nodes[i].visible = not sim.coins_taken[i]

	if _boss_bar_id != "" and sim._boss_hp > 0.0:
		var max_hp: float = float(config["stages"][_current_stage - 1]["boss"]["hp"])
		hud.set_bar("boss", sim._boss_hp / max_hp)
	elif _boss_bar_id != "":
		hud.set_bar("boss", 0.0)

	hud.set_bar("time", 1.0 - sim.time / float(config["stages"][_current_stage - 1]["time_limit"]))
	hud.set_text("coins", "Kristalle %d / %d" % [sim.score, int(config["stages"][_current_stage - 1]["coins_needed"])])
	hud.set_text("lives", "Leben: %d" % sim.lives)
	hud.set_text("stage", "Etappe %d/3" % _current_stage)