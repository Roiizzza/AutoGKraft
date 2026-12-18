extends Node3D

const Models = preload("res://kit/models.gd")
const World = preload("res://kit/world.gd")
const ChaseCam = preload("res://kit/chase_cam.gd")
const Input3d = preload("res://kit/input3d.gd")
const HUD = preload("res://kit/hud.gd")
const Fx3d = preload("res://kit/fx3d.gd")
const Sfx = preload("res://kit/sfx.gd")
const Save = preload("res://kit/save.gd")
const Ui = preload("res://kit/ui.gd")

var sim: Sim
var cam: ChaseCam
var input: Input3d
var hud: HUD
var selected_tool: String = "road"
var cursor_mesh: MeshInstance3D
var cursor_pos: Vector2i = Vector2i(6, 6)
var city_root: Node3D
var ground: MeshInstance3D
var tutorial_step: int = 0
var tutorial_active: bool = false
var game_started: bool = false
var difficulty: String = "normal"
var day_night_timer: float = 0.0
var is_day: bool = true
var grid_visible: bool = true
var grid_lines: Node3D
var last_income: float = 0.0
var income_flash_timer: float = 0.0
var income_flash_color: Color = Color.WHITE
var save_slot: String = "spiel8_save"
var current_screen: Control = null
var _prev_fire: bool = false
var _prev_alt_fire: bool = false
var _tool_buttons: Dictionary = {}
var _info_panel: Control = null
var _info_panel_pos: Vector2i = Vector2i(-1, -1)
var _tooltip_label: Label = null
var _tooltip_timer: float = 0.0

func _ready() -> void:
	randomize()
	World.build(self, "tag")
	city_root = Node3D.new()
	add_child(city_root)
	ground = _make_ground()
	add_child(ground)
	grid_lines = Node3D.new()
	add_child(grid_lines)
	_make_grid_lines()
	cam = ChaseCam.new()
	add_child(cam)
	cam.mode = "orbit"
	cam.distance = 22.0
	cam.orbit_pitch = 0.95
	input = Input3d.new(self)
	hud = HUD.new()
	add_child(hud)
	hud.visible = false
	_setup_hud()
	hud.add_pause(Callable(self, "_on_pause"))
	_set_pause_button_visible(false)
	_load_difficulty()
	_show_start_menu()

func _make_ground() -> MeshInstance3D:
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var sm: SurfaceTool = SurfaceTool.new()
	var am: ArrayMesh = ArrayMesh.new()
	var g: int = 12
	var cs: float = 2.0
	var half: float = g * cs * 0.5
	sm.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(g):
		for z in range(g):
			var px: float = (x * cs) - half + cs * 0.5
			var pz: float = (z * cs) - half + cs * 0.5
			var c: Color = Color(0.18, 0.22, 0.18) if (x + z) % 2 == 0 else Color(0.16, 0.20, 0.16)
			var y: float = 0.0
			sm.set_color(c)
			sm.add_vertex(Vector3(px - cs * 0.5, y, pz - cs * 0.5))
			sm.add_vertex(Vector3(px + cs * 0.5, y, pz - cs * 0.5))
			sm.add_vertex(Vector3(px + cs * 0.5, y, pz + cs * 0.5))
			sm.add_vertex(Vector3(px - cs * 0.5, y, pz - cs * 0.5))
			sm.add_vertex(Vector3(px + cs * 0.5, y, pz + cs * 0.5))
			sm.add_vertex(Vector3(px - cs * 0.5, y, pz + cs * 0.5))
	sm.commit(am)
	mesh.mesh = am
	return mesh

func _make_grid_lines() -> void:
	grid_lines.queue_free()
	grid_lines = Node3D.new()
	add_child(grid_lines)
	if not grid_visible:
		return
	var g: int = 12
	var cs: float = 2.0
	var half: float = g * cs * 0.5
	for i in range(g + 1):
		var offset: float = i * cs - half
		var line: MeshInstance3D = MeshInstance3D.new()
		var sm: SurfaceTool = SurfaceTool.new()
		var am: ArrayMesh = ArrayMesh.new()
		sm.begin(Mesh.PRIMITIVE_LINES)
		sm.set_color(Color(1, 1, 1, 0.15))
		sm.add_vertex(Vector3(-half, 0.02, offset))
		sm.add_vertex(Vector3(half, 0.02, offset))
		sm.add_vertex(Vector3(offset, 0.02, -half))
		sm.add_vertex(Vector3(offset, 0.02, half))
		sm.commit(am)
		line.mesh = am
		grid_lines.add_child(line)

func _setup_hud() -> void:
	hud.add_bar("pop", Rect2(20, 20, 300, 24), Color("#58c46a"))
	hud.add_text("money", Vector2(20, 56), 22)
	hud.add_text("pop_text", Vector2(20, 88), 22)
	hud.add_text("time", Vector2(20, 120), 22)
	hud.add_text("diff", Vector2(20, 152), 20)
	hud.add_text("income_rate", Vector2(20, 184), 18)

func _load_difficulty() -> void:
	difficulty = Save.read("difficulty", "normal")

func _save_difficulty() -> void:
	Save.store("difficulty", difficulty)

func _get_cfg() -> Dictionary:
	var json_text: String = FileAccess.get_file_as_string("res://games/spiel-8-aufbau/data/balance.json")
	var cfg: Dictionary
	if json_text.is_empty():
		push_error("Failed to load balance.json, using fallback")
		cfg = _get_fallback_cfg()
	else:
		cfg = JSON.parse_string(json_text)
	var diff: Dictionary = cfg["difficulties"][difficulty]
	for key in diff:
		cfg[key] = diff[key]
	return cfg

func _get_fallback_cfg() -> Dictionary:
	return {
		"grid": 12,
		"cell": 2.0,
		"money": 300,
		"pop_goal": 80,
		"time_limit": 600,
		"refund": 0.5,
		"order": ["road", "house", "shop", "tower", "park", "fountain", "remove"],
		"types": {
			"road": {"name": "Straße", "cost": 10, "model": "stadt/road-straight", "needs_road": false},
			"house": {"name": "Haus", "cost": 50, "model": "stadt/building-small-a", "pop": 5, "income": 1.5, "needs_road": true},
			"shop": {"name": "Laden", "cost": 120, "model": "stadt/building-small-c", "income": 8.0, "needs_road": true, "jobs_pop": 8},
			"tower": {"name": "Wohnturm", "cost": 220, "model": "stadt/building-small-b", "pop": 14, "income": 3.5, "needs_road": true},
			"park": {"name": "Park", "cost": 40, "model": "stadt/grass-trees", "bonus": 0.4, "needs_road": false},
			"fountain": {"name": "Brunnen", "cost": 90, "model": "stadt/pavement-fountain", "bonus": 0.6, "needs_road": true},
			"remove": {"name": "Abriss", "cost": 0, "model": "", "needs_road": false}
		},
		"difficulties": {
			"easy": {"money": 400, "pop_goal": 60, "time_limit": 900, "jobs_pop": 6, "income_mult": 1.25},
			"normal": {"money": 300, "pop_goal": 80, "time_limit": 600, "jobs_pop": 8, "income_mult": 1.0},
			"hard": {"money": 200, "pop_goal": 100, "time_limit": 450, "jobs_pop": 10, "income_mult": 0.85},
			"speedrun": {"money": 300, "pop_goal": 80, "time_limit": 180, "jobs_pop": 8, "income_mult": 1.0},
			"sparfuchs": {"money": 150, "pop_goal": 80, "time_limit": 600, "jobs_pop": 6, "income_mult": 1.0},
			"kein_abriss": {"money": 300, "pop_goal": 80, "time_limit": 600, "jobs_pop": 8, "income_mult": 1.0}
		},
		"tutorial_steps": [
			{"text": "Schritt 1/3: Baue Straße hier", "cell": [6, 6], "tool": "road"},
			{"text": "Schritt 2/3: Setze Haus daneben", "cell": [6, 5], "tool": "house"},
			{"text": "Schritt 3/3: Eröffne Laden (braucht 8 Ew.)", "cell": [6, 4], "tool": "shop"}
		]
	}

func _start_game() -> void:
	var cfg: Dictionary = _get_cfg()
	sim = Sim.new(cfg)
	game_started = true
	tutorial_active = Save.read("tutorial_done", false) == false
	tutorial_step = 0
	last_income = 0.0
	_hide_tooltip()
	_hide_building_info()
	_build_toolbar()
	_rebuild_city()
	_update_hud()
	_update_cursor()
	hud.visible = true
	_set_pause_button_visible(true)
	if tutorial_active:
		_show_tutorial_step(0)

func _build_toolbar() -> void:
	for key in _tool_buttons:
		if _tool_buttons[key].is_inside_tree():
			_tool_buttons[key].queue_free()
	_tool_buttons.clear()
	var names: Array = sim.cfg["order"]
	var x := 24.0
	for key: String in names:
		var tdata: Dictionary = sim.cfg["types"][key]
		var label: String = "%s %d" % [tdata["name"], int(tdata["cost"])]
		var color: String = "red" if key == "remove" else "blue"
		var b := Ui.button(hud, label, Rect2(x, 600, 150, 56), color)
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(func(k: String = key): _select_tool(k))
		b.mouse_entered.connect(func(k: String = key): _on_tool_hover_enter(k))
		b.mouse_exited.connect(func(): _on_tool_hover_exit())
		_tool_buttons[key] = b
		x += 158.0
	_refresh_toolbar()

func _on_tool_hover_enter(tool: String) -> void:
	if not sim:
		return
	var tdata: Dictionary = sim.cfg["types"][tool]
	var tooltip_text: String = ""
	if tool == "shop":
		var jobs_pop: int = sim.cfg.get("jobs_pop", 8)
		var base_income: float = tdata.get("income", 8.0)
		tooltip_text = "Einkommen: %.1f $/s bei %d Ew., aktuell %d Ew." % [base_income, jobs_pop, sim.score]
	elif tool == "house":
		tooltip_text = "Kosten: %d  +%d Ew., +%.1f $/s (braucht Straße)" % [tdata["cost"], tdata.get("pop", 0), tdata.get("income", 0.0)]
	elif tool == "tower":
		tooltip_text = "Kosten: %d  +%d Ew., +%.1f $/s (braucht Straße)" % [tdata["cost"], tdata.get("pop", 0), tdata.get("income", 0.0)]
	elif tool == "park":
		tooltip_text = "Kosten: %d  Bonus +%.0f%% auf Nachbarhäuser (keine Straße nötig)" % [tdata["cost"], tdata.get("bonus", 0.0) * 100]
	elif tool == "fountain":
		tooltip_text = "Kosten: %d  Bonus +%.0f%% auf Nachbarhäuser (braucht Straße)" % [tdata["cost"], tdata.get("bonus", 0.0) * 100]
	elif tool == "road":
		tooltip_text = "Kosten: %d  Verbindet Gebäude" % tdata["cost"]
	elif tool == "lamp":
		tooltip_text = "Kosten: %d  Upgrade für gerade Straße (nur optisch)" % tdata["cost"]
	elif tool == "remove":
		tooltip_text = "Abriss: 50%% Rückerstattung"
	if tooltip_text != "":
		_show_tooltip(tooltip_text)

func _on_tool_hover_exit() -> void:
	_hide_tooltip()

func _show_tooltip(text: String) -> void:
	if _tooltip_label:
		_tooltip_label.queue_free()
	_tooltip_label = Label.new()
	_tooltip_label.text = text
	_tooltip_label.add_theme_font_size_override("font_size", 18)
	_tooltip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tooltip_label.anchors_preset = Control.PRESET_CENTER_BOTTOM
	_tooltip_label.offset_left = -150
	_tooltip_label.offset_top = -80
	_tooltip_label.offset_right = 150
	_tooltip_label.offset_bottom = -10
	_tooltip_label.add_theme_color_override("font_color", Color.WHITE)
	var bg: Panel = Panel.new()
	bg.anchors_preset = Control.PRESET_FULL_RECT
	bg.offset_left = -8
	bg.offset_top = -4
	bg.offset_right = 8
	bg.offset_bottom = 4
	bg.add_theme_stylebox_override("panel", _make_panel_stylebox(Color(0.1, 0.1, 0.1, 0.9)))
	_tooltip_label.add_child(bg)
	_tooltip_label.move_child(bg, 0)
	hud.add_child(_tooltip_label)
	_tooltip_timer = 0.0

func _hide_tooltip() -> void:
	if _tooltip_label:
		_tooltip_label.queue_free()
		_tooltip_label = null

func _refresh_toolbar() -> void:
	for key: String in _tool_buttons:
		_tool_buttons[key].modulate = Color(1.25, 1.25, 0.9) if key == selected_tool else Color(0.8, 0.8, 0.8)

func _show_start_menu() -> void:
	_close_current_screen()
	_set_pause_button_visible(false)
	var best_easy: float = Save.read("best_time_easy", 0.0)
	var best_normal: float = Save.read("best_time_normal", 0.0)
	var best_hard: float = Save.read("best_time_hard", 0.0)
	var best_speedrun: float = Save.read("best_time_speedrun", 0.0)
	var best_sparfuchs: float = Save.read("best_time_sparfuchs", 0.0)
	var best_kein_abriss: float = Save.read("best_time_kein_abriss", 0.0)
	var lines: Array[String] = [
		"Baue eine Stadt auf 12x12 Feldern. Erreiche das Einwohnerziel vor Ablauf der Zeit.",
		"Einfach: " + (_format_time(best_easy) if best_easy > 0 else "--:--") + "  Normal: " + (_format_time(best_normal) if best_normal > 0 else "--:--") + "  Schwer: " + (_format_time(best_hard) if best_hard > 0 else "--:--"),
		"Speedrun: " + (_format_time(best_speedrun) if best_speedrun > 0 else "--:--") + "  Sparfuchs: " + (_format_time(best_sparfuchs) if best_sparfuchs > 0 else "--:--") + "  Kein Abriss: " + (_format_time(best_kein_abriss) if best_kein_abriss > 0 else "--:--"),
	]
	current_screen = Ui.info_screen(self, "Mini-Stadt", lines, "Start", Callable(self, "_on_start_normal"))
	var saved: Dictionary = Save.read(save_slot, {})
	if saved:
		Ui.menu_button(current_screen, "Fortsetzen", "yellow").pressed.connect(Callable(self, "_continue_game"))
	Ui.menu_button(current_screen, "Schwierigkeit", "blue").pressed.connect(Callable(self, "_show_difficulty_menu"))
	Ui.menu_button(current_screen, "Bestzeiten exportieren", "grey").pressed.connect(Callable(self, "_export_best_times"))

func _show_difficulty_menu() -> void:
	_close_current_screen()
	var lines: Array[String] = [
		"Wähle einen Schwierigkeitsgrad:",
		"Einfach: 400€, 60 Ew., 15 Min, Läden ab 6 Ew., +25%",
		"Normal: 300€, 80 Ew., 10 Min, Läden ab 8 Ew., Standard",
		"Schwer: 200€, 100 Ew., 7:30 Min, Läden ab 10 Ew., -15%",
		"Speedrun: 300€, 80 Ew., 3 Min, Standard",
		"Sparfuchs: 150€, 80 Ew., 10 Min, Läden ab 6 Ew.",
		"Kein Abriss: 300€, 80 Ew., 10 Min, kein Abriss",
	]
	current_screen = Ui.info_screen(self, "Schwierigkeit", lines, "Zurück", Callable(self, "_show_start_menu"))
	var diffs: Array[String] = ["easy", "normal", "hard", "speedrun", "sparfuchs", "kein_abriss"]
	var names: Array[String] = ["Einfach", "Normal", "Schwer", "Speedrun", "Sparfuchs", "Kein Abriss"]
	var colors: Array[String] = ["green", "blue", "red", "yellow", "grey", "purple"]
	for i in range(diffs.size()):
		Ui.menu_button(current_screen, names[i], colors[i]).pressed.connect(Callable(self, "_set_difficulty_" + diffs[i]))

func _set_difficulty_easy() -> void: _set_difficulty("easy")
func _set_difficulty_normal() -> void: _set_difficulty("normal")
func _set_difficulty_hard() -> void: _set_difficulty("hard")
func _set_difficulty_speedrun() -> void: _set_difficulty("speedrun")
func _set_difficulty_sparfuchs() -> void: _set_difficulty("sparfuchs")
func _set_difficulty_kein_abriss() -> void: _set_difficulty("kein_abriss")

func _set_difficulty(diff: String) -> void:
	difficulty = diff
	_save_difficulty()
	_show_difficulty_menu()

func _on_start_normal() -> void:
	_start_game()

func _continue_game() -> void:
	_close_current_screen()
	var saved: Dictionary = Save.read(save_slot, {})
	if not saved:
		_show_start_menu()
		return
	sim = Sim.new(saved["cfg"])
	sim.grid = saved["grid"]
	sim.money = saved["money"]
	sim.time = saved["time"]
	sim.status = saved["status"]
	sim.version = saved["version"]
	sim.score = saved["score"]
	sim.income = saved["income"]
	difficulty = saved["difficulty"]
	game_started = true
	tutorial_active = false
	_rebuild_city()
	_update_hud()
	_update_cursor()

func _save_and_quit() -> void:
	if not game_started or not sim:
		return
	var data: Dictionary = {
		"cfg": sim.cfg,
		"grid": sim.grid,
		"money": sim.money,
		"time": sim.time,
		"status": sim.status,
		"version": sim.version,
		"score": sim.score,
		"income": sim.income,
		"difficulty": difficulty
	}
	Save.store(save_slot, data)
	_close_current_screen()
	_show_start_menu()

func _on_pause() -> void:
	if not game_started or sim.status != "playing":
		return
	_show_pause_menu()

func _show_pause_menu() -> void:
	_hide_tooltip()
	_hide_building_info()
	_set_pause_button_visible(false)
	current_screen = Ui.screen(self, "Pause")
	Ui.menu_button(current_screen, "Weiter", "green").pressed.connect(Callable(self, "_resume_game"))
	Ui.menu_button(current_screen, "Neu starten", "blue").pressed.connect(Callable(self, "_restart_game"))
	Ui.menu_button(current_screen, "Speichern & Beenden", "yellow").pressed.connect(Callable(self, "_save_and_quit"))
	Ui.menu_button(current_screen, "Aufgeben", "red").pressed.connect(Callable(self, "_forfeit_game"))
	Ui.menu_button(current_screen, "Gitter " + ("aus" if grid_visible else "ein"), "grey").pressed.connect(Callable(self, "_toggle_grid"))

func _close_current_screen() -> void:
	if current_screen:
		current_screen.queue_free()
		current_screen = null
	_hide_tooltip()
	_set_pause_button_visible(false)

func _resume_game() -> void:
	_close_current_screen()
	_set_pause_button_visible(true)

func _restart_game() -> void:
	_close_current_screen()
	_start_game()

func _forfeit_game() -> void:
	_close_current_screen()
	if sim:
		sim.status = "lost"
		sim.events.append({"t": "lose"})
		_on_game_end()

func _toggle_grid() -> void:
	grid_visible = not grid_visible
	_make_grid_lines()
	_show_pause_menu()

func _export_best_times() -> void:
	var best_easy: float = Save.read("best_time_easy", 0.0)
	var best_normal: float = Save.read("best_time_normal", 0.0)
	var best_hard: float = Save.read("best_time_hard", 0.0)
	var best_speedrun: float = Save.read("best_time_speedrun", 0.0)
	var best_sparfuchs: float = Save.read("best_time_sparfuchs", 0.0)
	var best_kein_abriss: float = Save.read("best_time_kein_abriss", 0.0)
	var text: String = "Easy: " + (_format_time(best_easy) if best_easy > 0 else "--:--") + ", "
	text += "Normal: " + (_format_time(best_normal) if best_normal > 0 else "--:--") + ", "
	text += "Hard: " + (_format_time(best_hard) if best_hard > 0 else "--:--") + ", "
	text += "Speedrun: " + (_format_time(best_speedrun) if best_speedrun > 0 else "--:--") + ", "
	text += "Sparfuchs: " + (_format_time(best_sparfuchs) if best_sparfuchs > 0 else "--:--") + ", "
	text += "Kein Abriss: " + (_format_time(best_kein_abriss) if best_kein_abriss > 0 else "--:--")
	DisplayServer.clipboard_set(text)
	hud.toast("Bestzeiten kopiert!")

func _format_time(t: float) -> String:
	var m: int = int(t / 60)
	var s: int = int(t) % 60
	return "%02d:%02d" % [m, s]

func _set_pause_button_visible(visible: bool) -> void:
	for child in hud.get_children():
		if child.name.begins_with("PauseButton") or child.name == "Pause":
			child.visible = visible
			return

func _process(delta: float) -> void:
	if not game_started or not sim:
		return
	if sim.status == "playing" and current_screen == null:
		sim.step(delta)
		_play_events()
		_update_hud()
		_update_cursor()
		_update_day_night(delta)
		_update_income_flash(delta)
	elif (sim.status == "won" or sim.status == "lost") and current_screen == null:
		if sim.status == "won":
			_on_win()
		else:
			_on_lose()
	if input.pause_pressed and current_screen == null:
		_on_pause()

func _play_events() -> void:
	for ev in sim.events:
		match ev["t"]:
			"build":
				_on_build(ev)
			"remove":
				_on_remove(ev)
			"deny":
				_on_deny(ev)
			"milestone":
				_on_milestone(ev)
			"win":
				_on_win()
			"lose":
				_on_lose()
			"lamp_upgrade":
				_on_lamp_upgrade(ev)
			"lamp_remove":
				_on_lamp_remove(ev)
			"income_collect":
				_on_income_collect(ev)
	sim.events.clear()

func _on_build(ev: Dictionary) -> void:
	var pos: Vector2i = ev["pos"]
	var typ: String = ev["type"]
	var tdata: Dictionary = sim.cfg["types"][typ]
	var world_pos: Vector3 = _cell_to_world(pos)
	if typ == "road":
		Sfx.play(self, "city_placement_a")
		Fx3d.ring(self, world_pos, Color.WHITE, 0.3)
		Fx3d.burst(self, world_pos, Color.YELLOW, 12)
	elif typ == "house":
		Sfx.play(self, "city_placement_b")
		Fx3d.ring(self, world_pos, Color("#58c46a"), 0.3)
		Fx3d.burst(self, world_pos, Color("#58c46a"), 15)
		Fx3d.float_text(self, world_pos + Vector3(0, 1.5, 0), "+5 Ew.", Color("#58c46a"))
	elif typ == "shop":
		Sfx.play(self, "city_placement_b")
		Fx3d.ring(self, world_pos, Color("#4a90d9"), 0.3)
		Fx3d.burst(self, world_pos, Color("#4a90d9"), 15)
		Fx3d.float_text(self, world_pos + Vector3(0, 1.5, 0), "+8 $/s", Color("#4a90d9"))
	elif typ == "tower":
		Sfx.play(self, "powerup")
		Sfx.play(self, "city_placement_b")
		Fx3d.ring(self, world_pos, Color("#ffd700"), 0.3)
		Fx3d.burst(self, world_pos, Color("#ffd700"), 20)
		Fx3d.float_text(self, world_pos + Vector3(0, 2.5, 0), "+14 Ew.", Color("#ffd700"))
	elif typ == "park" or typ == "fountain":
		Sfx.play(self, "city_placement_a")
		Fx3d.ring(self, world_pos, Color.CYAN, 0.3)
		Fx3d.burst(self, world_pos, Color("#58c46a"), 12)
		Fx3d.float_text(self, world_pos + Vector3(0, 1.0, 0), "Bonus!", Color.CYAN)
	if tutorial_active:
		_tutorial_next()

func _on_remove(ev: Dictionary) -> void:
	var pos: Vector2i = ev["pos"]
	var typ: String = ev["type"]
	var world_pos: Vector3 = _cell_to_world(pos)
	Sfx.play(self, "city_removal_a")
	Fx3d.burst(self, world_pos, Color.GRAY, 10)

func _on_lamp_upgrade(ev: Dictionary) -> void:
	var pos: Vector2i = ev["pos"]
	var world_pos: Vector3 = _cell_to_world(pos)
	Sfx.play(self, "powerup")
	Fx3d.ring(self, world_pos, Color.GOLD, 0.4)
	Fx3d.burst(self, world_pos, Color.GOLD, 15)
	Fx3d.float_text(self, world_pos + Vector3(0, 1.5, 0), "Laterne!", Color.GOLD)
	_rebuild_city()

func _on_lamp_remove(ev: Dictionary) -> void:
	var pos: Vector2i = ev["pos"]
	var world_pos: Vector3 = _cell_to_world(pos)
	Sfx.play(self, "city_removal_a")
	Fx3d.burst(self, world_pos, Color.GRAY, 10)
	_rebuild_city()

func _on_income_collect(ev: Dictionary) -> void:
	var amount: int = ev["amount"]
	var world_center: Vector3 = _cell_to_world(Vector2i(6, 6))
	Fx3d.float_text(self, world_center + Vector3(0, 3.0, 0), "+%d $" % amount, Color.GOLD)
	Fx3d.ring(self, world_center, Color.GOLD, 1.2)
	Sfx.play(self, "pluck", -10)

func _on_deny(ev: Dictionary) -> void:
	var reason: String = ev["reason"]
	var messages: Dictionary = {
		"out_of_bounds": "Außerhalb des Gitters",
		"occupied": "Zelle belegt",
		"no_money": "Nicht genug Geld",
		"needs_road": "Benötigt Straßenanschluss",
		"not_enough_pop": "Nicht genug Einwohner für Laden"
	}
	var msg: String = messages.get(reason, "Geht nicht")
	hud.toast(msg)
	Sfx.play(self, "error", -6)

func _on_milestone(ev: Dictionary) -> void:
	var world_center: Vector3 = _cell_to_world(Vector2i(6, 6))
	hud.toast("+10 Einwohner!")
	Sfx.play(self, "powerup")
	Fx3d.ring(self, world_center, Color("#58c46a"), 1.0)
	cam.shake(0.15)

func _on_win() -> void:
	_close_current_screen()
	_set_pause_button_visible(false)
	var best_key: String = "best_time_" + difficulty
	var best: float = Save.read(best_key, 0.0)
	if best == 0.0 or sim.time < best:
		Save.store(best_key, sim.time)
		best = sim.time
	var stats: Dictionary = _get_city_stats()
	var lines: Array[String] = [
		"Stadt geschafft in %s!" % _format_time(sim.time),
		"Einwohner: %d  Bestzeit: %s" % [sim.score, _format_time(best)],
		"Häuser: %d  Läden: %d  Türme: %d" % [stats.houses, stats.shops, stats.towers],
		"Parks: %d  Brunnen: %d  Straßen: %d  Geld: %d" % [stats.parks, stats.fountains, stats.roads, sim.money],
	]
	current_screen = Ui.info_screen(self, "Sieg", lines, "Neu starten", Callable(self, "_restart_game"))
	Ui.menu_button(current_screen, "Startmenü", "blue").pressed.connect(Callable(self, "_show_start_menu"))
	for i in range(60):
		var angle: float = randf() * TAU
		var radius: float = randf_range(2.0, 8.0)
		var pos: Vector3 = Vector3(cos(angle) * radius, randf_range(1.0, 5.0), sin(angle) * radius)
		Fx3d.burst(self, pos, [Color.GOLD, Color("#58c46a"), Color("#4a90d9"), Color.CYAN].pick_random(), 1)

func _on_lose() -> void:
	_close_current_screen()
	_set_pause_button_visible(false)
	var lines: Array[String] = [
		"Zeit abgelaufen!",
		"Einwohner: %d / %d  Geld: %d" % [sim.score, sim.cfg["pop_goal"], sim.money],
	]
	current_screen = Ui.info_screen(self, "Niederlage", lines, "Neu starten", Callable(self, "_restart_game"))
	Ui.menu_button(current_screen, "Startmenü", "blue").pressed.connect(Callable(self, "_show_start_menu"))
	Fx3d.ring(self, _cell_to_world(Vector2i(6, 6)), Color.RED, 1.5)
	Sfx.play(self, "lose")

func _get_city_stats() -> Dictionary:
	var stats: Dictionary = {"houses": 0, "shops": 0, "towers": 0, "parks": 0, "fountains": 0, "roads": 0}
	for x in range(sim.cfg["grid"]):
		for z in range(sim.cfg["grid"]):
			var typ: String = sim.grid[x][z]
			match typ:
				"house": stats.houses += 1
				"shop": stats.shops += 1
				"tower": stats.towers += 1
				"park": stats.parks += 1
				"fountain": stats.fountains += 1
				"road": stats.roads += 1
	return stats

func _rebuild_city() -> void:
	for child in city_root.get_children():
		child.queue_free()
	var g: int = sim.cfg["grid"]
	var cs: float = sim.cfg["cell"]
	var half: float = g * cs * 0.5
	var house_models: Array[String] = ["stadt/building-small-a", "stadt/building-small-b", "stadt/building-small-c", "stadt/building-small-d"]
	for x in range(g):
		for z in range(g):
			var typ: String = sim.grid[x][z]
			if typ == "":
				continue
			var tdata: Dictionary = sim.cfg["types"][typ] if sim.cfg["types"].has(typ) else {}
			if typ == "road_lamp":
				var model_path: String = "stadt/road-straight-lightposts"
				var inst: Node3D = Models.make(model_path, 1.0)
				if not inst:
					continue
				var wx: float = (x * cs) - half + cs * 0.5
				var wz: float = (z * cs) - half + cs * 0.5
				inst.position = Vector3(wx, 0.0, wz)
				inst.rotation.y = _road_rotation(x, z)
				city_root.add_child(inst)
				continue
			if not tdata.has("model") or tdata["model"] == "":
				continue
			var model_path: String = tdata["model"]
			if typ == "road":
				model_path = _road_tile(x, z)
				if randf() < 0.3 and _is_main_road(x, z):
					model_path = "stadt/road-straight-lightposts"
			elif typ == "house":
				var variant: int = sim._house_variants[x][z]
				model_path = house_models[variant % 4]
			var inst: Node3D = Models.make(model_path, 1.0)
			if not inst:
				continue
			var wx: float = (x * cs) - half + cs * 0.5
			var wz: float = (z * cs) - half + cs * 0.5
			inst.position = Vector3(wx, 0.0, wz)
			if typ == "road":
				inst.rotation.y = _road_rotation(x, z)
			if not _has_road_connection(x, z) and tdata.get("needs_road", false):
				Models.tint(inst, Color(0.5, 0.5, 0.5, 1.0))
			city_root.add_child(inst)

func _road_tile(x: int, z: int) -> String:
	var g: int = sim.cfg["grid"]
	var neighbors: Array[Vector2i] = []
	var dirs: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
	for d in dirs:
		var nx: int = x + d.x
		var nz: int = z + d.y
		if nx >= 0 and nx < g and nz >= 0 and nz < g:
			var ntyp: String = sim.grid[nx][nz]
			if ntyp == "road" or ntyp == "road_lamp":
				neighbors.append(d)
	var count: int = neighbors.size()
	if count >= 3:
		return "stadt/road-intersection"
	elif count == 2:
		var n1: Vector2i = neighbors[0]
		var n2: Vector2i = neighbors[1]
		if n1.x == -n2.x and n1.y == -n2.y:
			return "stadt/road-straight"
		else:
			return "stadt/road-corner"
	elif count == 1:
		return "stadt/road-split"
	return "stadt/road-straight"

func _road_rotation(x: int, z: int) -> float:
	var g: int = sim.cfg["grid"]
	var neighbors: Array[Vector2i] = []
	var dirs: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
	for d in dirs:
		var nx: int = x + d.x
		var nz: int = z + d.y
		if nx >= 0 and nx < g and nz >= 0 and nz < g:
			var ntyp: String = sim.grid[nx][nz]
			if ntyp == "road" or ntyp == "road_lamp":
				neighbors.append(d)
	if neighbors.size() == 2:
		var n1: Vector2i = neighbors[0]
		var n2: Vector2i = neighbors[1]
		if n1.x == -n2.x and n1.y == -n2.y:
			if n1.x != 0:
				return PI * 0.5
			return 0.0
		var dir: Vector2i = n1 + n2
		if dir == Vector2i(-1, -1):
			return 0.0
		elif dir == Vector2i(1, -1):
			return PI * 0.5
		elif dir == Vector2i(1, 1):
			return PI
		elif dir == Vector2i(-1, 1):
			return -PI * 0.5
	elif neighbors.size() == 1:
		var n: Vector2i = neighbors[0]
		if n == Vector2i(-1, 0):
			return PI
		elif n == Vector2i(1, 0):
			return 0.0
		elif n == Vector2i(0, -1):
			return -PI * 0.5
		elif n == Vector2i(0, 1):
			return PI * 0.5
	return 0.0

func _is_main_road(x: int, z: int) -> bool:
	return z == int(sim.cfg["grid"] / 2)

func _is_straight_road(x: int, z: int) -> bool:
	var g: int = sim.cfg["grid"]
	var neighbors: Array[Vector2i] = []
	var dirs: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
	for d in dirs:
		var nx: int = x + d.x
		var nz: int = z + d.y
		if nx >= 0 and nx < g and nz >= 0 and nz < g:
			var ntyp: String = sim.grid[nx][nz]
			if ntyp == "road" or ntyp == "road_lamp":
				neighbors.append(d)
	var count: int = neighbors.size()
	if count == 2:
		var n1: Vector2i = neighbors[0]
		var n2: Vector2i = neighbors[1]
		if n1.x == -n2.x and n1.y == -n2.y:
			return true
	return false

func _has_road_connection(x: int, z: int) -> bool:
	var g: int = sim.cfg["grid"]
	var dirs: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
	for d in dirs:
		var nx: int = x + d.x
		var nz: int = z + d.y
		if nx >= 0 and nx < g and nz >= 0 and nz < g:
			var ntyp: String = sim.grid[nx][nz]
			if ntyp == "road" or ntyp == "road_lamp":
				return true
	return false

func _cell_to_world(pos: Vector2i) -> Vector3:
	var g: int = sim.cfg["grid"]
	var cs: float = sim.cfg["cell"]
	var half: float = g * cs * 0.5
	var wx: float = (pos.x * cs) - half + cs * 0.5
	var wz: float = (pos.y * cs) - half + cs * 0.5
	return Vector3(wx, 0.0, wz)

func _show_building_info(pos: Vector2i) -> void:
	var info: Dictionary = sim.get_building_info(pos)
	if info.is_empty():
		_hide_building_info()
		return
	_info_panel_pos = pos
	if _info_panel:
		_info_panel.queue_free()
	_info_panel = Control.new()
	_info_panel.name = "BuildingInfoPanel"
	_info_panel.anchors_preset = Control.PRESET_TOP_RIGHT
	_info_panel.offset_left = 10
	_info_panel.offset_top = 100
	_info_panel.offset_right = 310
	_info_panel.offset_bottom = 300
	add_child(_info_panel)
	var bg: Panel = Panel.new()
	bg.anchors_preset = Control.PRESET_FULL_RECT
	bg.offset_left = 0
	bg.offset_top = 0
	bg.offset_right = 0
	bg.offset_bottom = 0
	bg.add_theme_stylebox_override("panel", _make_panel_stylebox(Color(0.1, 0.1, 0.1, 0.9)))
	_info_panel.add_child(bg)
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.anchors_preset = Control.PRESET_FULL_RECT
	vbox.offset_left = 8
	vbox.offset_top = 8
	vbox.offset_right = -8
	vbox.offset_bottom = -8
	_info_panel.add_child(vbox)
	var title: Label = Label.new()
	title.text = info["name"]
	title.add_theme_font_size_override("font_size", 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vbox.add_child(title)
	var sep: HSeparator = HSeparator.new()
	vbox.add_child(sep)
	var has_road: bool = info["has_road"]
	var road_color: Color = Color("#58c46a") if has_road else Color("#ff4444")
	var road_text: String = "Straßenanschluss: %s" % ("Ja" if has_road else "Nein")
	var road_label: Label = Label.new()
	road_label.text = road_text
	road_label.add_theme_font_size_override("font_size", 18)
	road_label.add_theme_color_override("font_color", road_color)
	vbox.add_child(road_label)
	if info.has("pop") and info["pop"] > 0:
		var pop_label: Label = Label.new()
		pop_label.text = "Einwohner: %d" % info["pop"]
		pop_label.add_theme_font_size_override("font_size", 18)
		vbox.add_child(pop_label)
	if info.has("income") and info["income"] > 0:
		var income_label: Label = Label.new()
		income_label.text = "Einkommen: %.1f $/s" % info["income"]
		income_label.add_theme_font_size_override("font_size", 18)
		vbox.add_child(income_label)
	if info.has("bonus") and info["bonus"] > 0:
		var bonus_label: Label = Label.new()
		bonus_label.text = "Bonus: +%.0f%%" % (info["bonus"] * 100)
		bonus_label.add_theme_font_size_override("font_size", 18)
		vbox.add_child(bonus_label)
	if info["type"] == "shop":
		var jobs_pop: int = sim.cfg.get("jobs_pop", 8)
		var utilization: float = 0.0
		if jobs_pop > 0:
			utilization = float(sim.score) / float(jobs_pop)
		utilization = min(1.0, utilization)
		var util_label: Label = Label.new()
		util_label.text = "Auslastung: %d / %d Ew. (%.0f%%)" % [sim.score, jobs_pop, utilization * 100]
		util_label.add_theme_font_size_override("font_size", 18)
		util_label.add_theme_color_override("font_color", Color("#ffd700"))
		vbox.add_child(util_label)
	var close_btn: Button = Button.new()
	close_btn.text = "Schließen"
	close_btn.add_theme_font_size_override("font_size", 18)
	close_btn.pressed.connect(Callable(self, "_hide_building_info"))
	vbox.add_child(close_btn)

func _make_panel_stylebox(color: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = color
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	return sb

func _hide_building_info() -> void:
	if _info_panel:
		_info_panel.queue_free()
		_info_panel = null
	_info_panel_pos = Vector2i(-1, -1)

func _update_hud() -> void:
	var pop_max: int = sim.cfg["pop_goal"]
	hud.set_bar("pop", sim.score, pop_max)
	var money_text: String = "Geld: %d  Einkommen: %.1f $/s" % [sim.money, sim.income]
	hud.set_text("money", money_text)
	hud.set_text("pop_text", "Einwohner: %d / %d" % [sim.score, pop_max])
	var time_left: float = max(0.0, sim.cfg["time_limit"] - sim.time)
	hud.set_text("time", "Zeit: %s" % _format_time(time_left))
	hud.set_text("diff", "Modus: %s" % difficulty.capitalize())
	var pop_per_sec: float = _calc_pop_per_sec()
	hud.set_text("income_rate", "Einwohner-Zuwachs: %.1f/s" % pop_per_sec)
	if sim.income > last_income:
		income_flash_timer = 1.0
		income_flash_color = Color("#58c46a")
	elif sim.income < last_income:
		income_flash_timer = 1.0
		income_flash_color = Color.RED
	last_income = sim.income

func _calc_pop_per_sec() -> float:
	var total: float = 0.0
	var g: int = sim.cfg["grid"]
	var income_mult: float = sim.cfg.get("income_mult", 1.0)
	var bonus_grid: Array = []
	for x in range(g):
		bonus_grid.append([])
		for z in range(g):
			bonus_grid[x].append(0.0)
	for x in range(g):
		for z in range(g):
			var typ: String = sim.grid[x][z]
			if typ == "":
				continue
			var tdata: Dictionary = sim.cfg["types"][typ]
			if tdata.has("bonus"):
				var bonus: float = tdata["bonus"]
				var dirs: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
				for d in dirs:
					var nx: int = x + d.x
					var nz: int = z + d.y
					if nx >= 0 and nx < g and nz >= 0 and nz < g:
						bonus_grid[nx][nz] += bonus
	for x in range(g):
		for z in range(g):
			var typ: String = sim.grid[x][z]
			if typ == "":
				continue
			var tdata: Dictionary = sim.cfg["types"][typ]
			var has_road: bool = not tdata.get("needs_road", false) or sim._has_road_neighbor(x, z)
			if not has_road:
				continue
			if tdata.has("pop"):
				var bonus: float = bonus_grid[x][z]
				total += tdata["pop"] * income_mult * (1.0 + bonus) * 0.1
	return total

func _update_income_flash(delta: float) -> void:
	if income_flash_timer > 0.0:
		income_flash_timer -= delta

func _update_cursor() -> void:
	var can_place: bool = false
	if selected_tool == "remove":
		can_place = sim.grid[cursor_pos.x][cursor_pos.y] != "" and sim.grid[cursor_pos.x][cursor_pos.y] != "road"
	elif selected_tool == "lamp":
		var tdata: Dictionary = sim.cfg["types"]["lamp"]
		var cost: int = tdata["cost"]
		if cost <= sim.money:
			if cursor_pos.x >= 0 and cursor_pos.x < sim.cfg["grid"] and cursor_pos.y >= 0 and cursor_pos.y < sim.cfg["grid"]:
				if sim.grid[cursor_pos.x][cursor_pos.y] == "road" and sim._is_straight_road(cursor_pos.x, cursor_pos.y):
					can_place = true
	else:
		var tdata: Dictionary = sim.cfg["types"][selected_tool]
		var cost: int = tdata["cost"]
		if cost <= sim.money:
			if cursor_pos.x >= 0 and cursor_pos.x < sim.cfg["grid"] and cursor_pos.y >= 0 and cursor_pos.y < sim.cfg["grid"]:
				if sim.grid[cursor_pos.x][cursor_pos.y] == "":
					if selected_tool == "shop":
						var jobs_pop: int = sim.cfg.get("jobs_pop", 8)
						can_place = sim.score >= jobs_pop and sim._has_road_neighbor(cursor_pos.x, cursor_pos.y)
					elif tdata.get("needs_road", false):
						can_place = sim._has_road_neighbor(cursor_pos.x, cursor_pos.y)
					else:
						can_place = true
	var color: Color = Color("#58c46a", 0.8) if can_place else Color("#ff4444", 0.8)
	if cursor_mesh:
		Models.tint(cursor_mesh, color)

func _update_day_night(delta: float) -> void:
	day_night_timer += delta
	if day_night_timer >= 60.0:
		day_night_timer = 0.0
		is_day = not is_day
		World.build(self, "nacht" if not is_day else "tag")

func _physics_process(delta: float) -> void:
	if not game_started or not sim or sim.status != "playing":
		return
	var look: Vector2 = input.take_look()
	if look != Vector2():
		cursor_pos = Vector2i(int(look.x), int(look.y))
		_update_cursor()
	var fire_now: bool = input.fire
	if fire_now and not _prev_fire:
		if selected_tool == "remove":
			sim.remove(cursor_pos)
		else:
			sim.place(cursor_pos, selected_tool)
	_prev_fire = fire_now
	var alt_fire_now: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or (input.cam_pressed if input else false)
	if alt_fire_now and not _prev_alt_fire:
		if cursor_pos.x >= 0 and cursor_pos.x < sim.cfg["grid"] and cursor_pos.y >= 0 and cursor_pos.y < sim.cfg["grid"]:
			var typ: String = sim.grid[cursor_pos.x][cursor_pos.y]
			if typ != "" and typ != "road" and typ != "road_lamp":
				_show_building_info(cursor_pos)
			else:
				_hide_building_info()
	_prev_alt_fire = alt_fire_now
	if Input.is_key_pressed(KEY_1):
		_select_tool("road")
	elif Input.is_key_pressed(KEY_2):
		_select_tool("house")
	elif Input.is_key_pressed(KEY_3):
		_select_tool("shop")
	elif Input.is_key_pressed(KEY_4):
		_select_tool("tower")
	elif Input.is_key_pressed(KEY_5):
		_select_tool("park")
	elif Input.is_key_pressed(KEY_6):
		_select_tool("fountain")
	elif Input.is_key_pressed(KEY_7):
		_select_tool("lamp")
	elif Input.is_key_pressed(KEY_8):
		_select_tool("remove")
	elif Input.is_key_pressed(KEY_0) or Input.is_key_pressed(KEY_BACKSPACE):
		sim.undo()

func _select_tool(tool: String) -> void:
	selected_tool = tool
	if tool == "remove":
		_setup_remove_cursor()
	else:
		_setup_building_cursor(tool)
	_update_cursor()
	_refresh_toolbar()

func _setup_building_cursor(tool: String) -> void:
	if cursor_mesh:
		cursor_mesh.queue_free()
	if tool == "lamp":
		cursor_mesh = Models.make("stadt/road-straight-lightposts", 1.0)
	else:
		var tdata: Dictionary = sim.cfg["types"][tool]
		if not tdata.has("model") or tdata["model"] == "":
			cursor_mesh = MeshInstance3D.new()
			var sm: SurfaceTool = SurfaceTool.new()
			var am: ArrayMesh = ArrayMesh.new()
			sm.begin(Mesh.PRIMITIVE_TRIANGLES)
			sm.add_vertex(Vector3(-0.5, 0, -0.5))
			sm.add_vertex(Vector3(0.5, 0, -0.5))
			sm.add_vertex(Vector3(0.5, 0, 0.5))
			sm.add_vertex(Vector3(-0.5, 0, -0.5))
			sm.add_vertex(Vector3(0.5, 0, 0.5))
			sm.add_vertex(Vector3(-0.5, 0, 0.5))
			sm.commit(am)
			cursor_mesh.mesh = am
		elif tool == "house":
			var house_models: Array[String] = ["stadt/building-small-a", "stadt/building-small-b", "stadt/building-small-c", "stadt/building-small-d"]
			var variant: int = randi() % 4
			cursor_mesh = Models.make(house_models[variant], 1.0)
		else:
			cursor_mesh = Models.make(tdata["model"], 1.0)
	cursor_mesh.position = _cell_to_world(cursor_pos) + Vector3(0, 0.08, 0)
	add_child(cursor_mesh)

func _setup_remove_cursor() -> void:
	if cursor_mesh:
		cursor_mesh.queue_free()
	cursor_mesh = MeshInstance3D.new()
	var sm: SurfaceTool = SurfaceTool.new()
	var am: ArrayMesh = ArrayMesh.new()
	sm.begin(Mesh.PRIMITIVE_LINES)
	sm.set_color(Color.RED)
	var s: float = 0.9
	sm.add_vertex(Vector3(-s, 0.08, -s))
	sm.add_vertex(Vector3(s, 0.08, s))
	sm.add_vertex(Vector3(s, 0.08, -s))
	sm.add_vertex(Vector3(-s, 0.08, s))
	sm.commit(am)
	cursor_mesh.mesh = am
	cursor_mesh.position = _cell_to_world(cursor_pos)
	add_child(cursor_mesh)

func _show_tutorial_step(step: int) -> void:
	if step >= 3:
		tutorial_active = false
		Save.store("tutorial_done", true)
		return
	tutorial_step = step
	var step_data: Dictionary = sim.cfg["tutorial_steps"][step]
	var target_cell: Vector2i = Vector2i(step_data["cell"][0], step_data["cell"][1])
	var target_pos: Vector3 = _cell_to_world(target_cell)
	hud.add_hint(step_data["text"])
	if step == 2:
		_highlight_tool_button("shop")

func _highlight_tool_button(tool: String) -> void:
	var idx: int = sim.cfg["order"].find(tool)
	if idx >= 0:
		var btn_path: String = "Toolbar/Tool%d" % idx
		var btn: Button = get_node_or_null(btn_path)
		if btn:
			var tween: Tween = create_tween()
			tween.tween_property(btn, "modulate:r", 1.5, 0.2).set_loops(3)
			tween.tween_property(btn, "modulate:g", 1.5, 0.2).set_loops(3)
			tween.tween_property(btn, "modulate:b", 0.5, 0.2).set_loops(3)

func _tutorial_next() -> void:
	if not tutorial_active:
		return
	tutorial_step += 1
	if tutorial_step >= 3:
		tutorial_active = false
		Save.store("tutorial_done", true)
	else:
		_show_tutorial_step(tutorial_step)

func _on_game_end() -> void:
	game_started = false
	tutorial_active = false
	if cursor_mesh:
		cursor_mesh.queue_free()
		cursor_mesh = null
	_hide_building_info()
	_hide_tooltip()
	_set_pause_button_visible(false)
	hud.visible = false