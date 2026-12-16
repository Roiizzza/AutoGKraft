extends Node3D

const Models = preload("res://kit/models.gd")
const World = preload("res://kit/world.gd")
const Level = preload("res://kit/level.gd")
const Rig = preload("res://kit/rig.gd")
const Input3d = preload("res://kit/input3d.gd")
const Hud = preload("res://kit/hud.gd")
const Fx3d = preload("res://kit/fx3d.gd")
const Sfx = preload("res://kit/sfx.gd")
const Save = preload("res://kit/save.gd")
const Ui = preload("res://kit/ui.gd")
const Actors = preload("res://kit/actors.gd")
const Settings = preload("res://kit/settings.gd")

var sim: Sim
var rig: Rig
var input: Input3d
var hud: Hud
var stage_nodes: Array[Node3D] = []
var coin_nodes: Array[Node3D] = []
var enemy_nodes: Array[Node3D] = []
var pickup_nodes: Array[Node3D] = []
var boss_node: Node3D = null
var boss_hp_bar: Control = null
var lightning_warn_node: Node3D = null
var wind_loop: AudioStreamPlayer3D = null
var clock: float = 0.0
var menu_open: bool = false
var selected_stage: int = 1
var unlocked_stages: int = 1
var daily_coins: int = 0
var daily_date: String = ""
var trail_color: Color = Color(0.5, 0.8, 1.0)
var yaw: float = 0.0
var prev_status: String = "playing"
var trail_timer: float = 0.0

func _ready() -> void:
	rig = Rig.new()
	add_child(rig)
	input = Input3d.new(self)
	hud = Hud.new()
	add_child(hud)
	_setup_hud()
	_setup_screen_flash()
	
	_load_save_data()
	_show_start()

func _setup_hud() -> void:
	hud.add_bar("time", Rect2(48, 24, 380, 18), Color("#44aaff"))
	hud.add_text("coins", Vector2(48, 50), 22)
	hud.set_text("coins", "0/12")
	hud.add_text("lives", Vector2(48, 78), 22)
	hud.set_text("lives", "Leben: 3")
	hud.add_text("stage", Vector2(48, 106), 20)
	hud.set_text("stage", "Etappe 1/3")
	hud.add_pause(Callable(self, "_show_pause"))
	
	for i in range(3):
		hud.add_text("pickup_icon_%d" % i, Vector2(120 + i * 40, 78), 22)
		hud.set_text("pickup_icon_%d" % i, "")
	
	hud.add_bar("pickup_wind", Rect2(120, 106, 100, 10), Color("#ffff00"))
	hud.set_bar("pickup_wind", 0.0)
	hud.add_bar("pickup_shield", Rect2(230, 106, 100, 10), Color("#0088ff"))
	hud.set_bar("pickup_shield", 0.0)

func _setup_screen_flash() -> void:
	var flash = ColorRect.new()
	flash.color = Color(1, 0, 0, 0)
	flash.anchors_preset = Control.PRESET_FULL_RECT
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.z_index = 1000
	add_child(flash)
	set_meta("screen_flash", flash)

func _flash_screen(color: Color, duration: float = 0.1) -> void:
	var flash = get_meta("screen_flash")
	if not flash:
		return
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(flash, "color", Color(color.r, color.g, color.b, 0.4), duration * 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(flash, "color", Color(color.r, color.g, color.b, 0.0), duration * 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _load_save_data() -> void:
	unlocked_stages = Save.read("unlocked", 1)
	daily_coins = Save.read("daily_coins", 0)
	daily_date = Save.read("daily_date", "")
	var today = Time.get_date_string_from_system()
	if daily_date != today:
		daily_coins = 0
		daily_date = today
		Save.store("daily_coins", 0)
		Save.store("daily_date", today)
	trail_color = Color(
		Save.read("trail_r", 0.5),
		Save.read("trail_g", 0.8),
		Save.read("trail_b", 1.0)
	)

func _show_start() -> void:
	menu_open = true
	var best_lines = []
	for i in range(3):
		var coins = Save.read("best_coins_%d" % (i+1), 0)
		var time_s = Save.read("best_time_%d" % (i+1), 999)
		var minutes = int(time_s / 60)
		var seconds = time_s % 60
		var time_str = "%dm %02ds" % [minutes, seconds]
		best_lines.append("Etappe %d: %d Kristalle, Bestzeit %s" % [i+1, coins, time_str])
	var daily_str = "Tagesziel: Sammle 50 Kristalle heute (%d/50)" % daily_coins
	var lines = [
		"Ein 3D-Plattformer: Springe als Windgeist ueber schwebende Inseln",
		"Sammle Windkristalle, nutze Power-Ups, meide Sturmwolken",
		"Drei Etappen: Sanfte Brise -> Sturmfront -> Donnergipfel",
		daily_str
	] + best_lines
	
	var column = Ui.screen(self, "Wolken-Springer")
	for line in lines:
		var l = Ui.label(column, line, Vector2.ZERO, 24)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = 500
	
	var screen = column.get_meta("screen")
	Ui.menu_button(column, "Start", "green").pressed.connect(func(): screen.queue_free(); _start_game(1))
	Ui.menu_button(column, "Etappe wählen", "blue").pressed.connect(func(): screen.queue_free(); _show_stage_select())
	Ui.menu_button(column, "Einstellungen", "blue").pressed.connect(func(): screen.queue_free(); _show_settings())

func _show_stage_select() -> void:
	var column = Ui.screen(self, "Etappe wählen")
	var l = Ui.label(column, "Wähle eine freigeschaltete Etappe", Vector2.ZERO, 24)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 500
	
	var screen = column.get_meta("screen")
	for i in range(3):
		var stage_idx = i + 1
		var enabled = stage_idx <= unlocked_stages
		var btn = Ui.menu_button(column, "Etappe %d" % stage_idx, "blue" if enabled else "grey")
		if enabled:
			btn.pressed.connect(Callable(self, "_on_stage_selected").bind(screen, stage_idx))
		else:
			btn.disabled = true
	Ui.menu_button(column, "Zurück", "red").pressed.connect(Callable(self, "_on_back_to_start").bind(screen))

func _show_settings() -> void:
	var column = Ui.screen(self, "Einstellungen")
	var l = Ui.label(column, "Lautstärke, Empfindlichkeit, Grafik im Pause-Menü", Vector2.ZERO, 24)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 500
	
	var screen = column.get_meta("screen")
	Ui.menu_button(column, "Zurück", "red").pressed.connect(Callable(self, "_on_back_to_start").bind(screen))

func _start_game(stage: int) -> void:
	selected_stage = stage
	menu_open = false
	_load_stage(stage)
	rig.set_hero(Models.make("custom/windgeist", 1.0))
	rig.third_person = true
	rig.kick(0.0)
	_setup_wind_loop()
	
	var hero = rig.hero()
	if hero:
		Fx3d.tracer(self, hero.global_position, hero.global_position + Vector3(0, 2, 0), trail_color)

func _load_stage(stage: int) -> void:
	for node in stage_nodes:
		node.queue_free()
	stage_nodes.clear()
	coin_nodes.clear()
	enemy_nodes.clear()
	pickup_nodes.clear()
	if boss_node:
		boss_node.queue_free()
		boss_node = null
	if boss_hp_bar:
		boss_hp_bar.queue_free()
		boss_hp_bar = null
	if lightning_warn_node:
		lightning_warn_node.queue_free()
		lightning_warn_node = null
	
	sim = Sim.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json")))
	sim.stage = stage
	sim._load_stage(stage)
	prev_status = "playing"
	menu_open = false
	
	var stage_cfg = sim.stage_cfg
	World.build(self, stage_cfg.world_tag, {
		"fog_density": stage_cfg.fog_density,
		"ambient": stage_cfg.ambient,
		"sun_energy": 1.4
	})
	
	_build_level(stage_cfg)
	_update_hud_stage()
	hud.set_bar("time", 1.0)
	hud.toast("Etappe %d: %s" % [stage, stage_cfg.name], 2.0)

func _build_level(cfg: Dictionary) -> void:
	var walls = []
	var max_x = 0.0
	var max_z = 0.0
	for idx in range(cfg.platforms.size()):
		var pf = cfg.platforms[idx]
		if pf.kind != "falling" or sim.platform_states[idx] != 2:
			walls.append({"x": pf.x, "z": pf.z, "w": pf.w, "d": pf.d})
			max_x = max(max_x, abs(pf.x) + pf.w * 0.5)
			max_z = max(max_z, abs(pf.z) + pf.d * 0.5)
	var arena_half = max(max_x, max_z) + 10.0
	Level.build(self, {"walls": walls, "arena_half": arena_half, "wall_height": 5.0})
	
	var cloud_seed = sim.stage * 1000 + 42
	var rng = RandomNumberGenerator.new()
	rng.seed = cloud_seed
	var clouds = []
	for i in range(15):
		var cx = rng.randi_range(-int(arena_half), int(arena_half))
		var cz = rng.randi_range(-int(arena_half), int(arena_half))
		var cy = rng.randi_range(8, 18)
		var scale = rng.randi_range(3, 8) * 0.1
		clouds.append({"model": "plattformer/cloud", "x": cx, "y": cy, "z": cz, "scale": Vector3(scale, scale * 0.6, scale)})
	Level.props(self, clouds)
	
	for i in range(cfg.platforms.size()):
		var pf = cfg.platforms[i]
		var pp = sim.platform_pos(i)
		var py = sim.platform_y(i)
		var model_name = pf.model
		var node = Models.make(model_name, max(pf.w, pf.d))
		node.position = Vector3(pp.x, py, pp.y)
		node.scale = Vector3(pf.w / 2.0, 0.3, pf.d / 2.0)
		if pf.kind == "falling":
			Models.tint(node, Color(0.8, 0.6, 0.4))
		elif pf.get("checkpoint", false):
			Models.tint(node, Color(0.4, 0.8, 1.0))
		add_child(node)
		stage_nodes.append(node)
		
		if pf.get("checkpoint", false):
			var cp = Models.make("custom/rastplatz", 1.0)
			cp.position = Vector3(pp.x, py + 0.5, pp.y)
			add_child(cp)
			stage_nodes.append(cp)
	
	for i in range(cfg.coins.size()):
		var coin = cfg.coins[i]
		var node = Models.make("custom/windkristall", 0.5)
		node.position = Vector3(coin.x, coin.y, coin.z)
		add_child(node)
		coin_nodes.append(node)
	
	for e in cfg.enemies:
		var pf = cfg.platforms[e.index]
		var pp = sim.platform_pos(e.index)
		var py = sim.platform_y(e.index)
		var node = Models.make("custom/sturmwolke", 1.0)
		node.position = Vector3(pp.x, py + 1.0, pp.y)
		add_child(node)
		enemy_nodes.append(node)
	
	for i in range(cfg.pickups.size()):
		var pu = cfg.pickups[i]
		var pf = cfg.platforms[pu.index]
		var pp = sim.platform_pos(pu.index)
		var py = sim.platform_y(pu.index)
		var color = Color(1, 1, 0)
		if pu.type == "shield":
			color = Color(0, 0.5, 1)
		elif pu.type == "time_bonus":
			color = Color(0, 1, 0)
		var node = Models.make("plattformer/coin", 0.6)
		Models.tint(node, color)
		node.position = Vector3(pp.x, py + 1.5, pp.y)
		add_child(node)
		pickup_nodes.append(node)
	
	if cfg.boss:
		var pf = cfg.platforms[cfg.boss.spawn_platform]
		var pp = sim.platform_pos(cfg.boss.spawn_platform)
		var py = sim.platform_y(cfg.boss.spawn_platform)
		boss_node = Models.make("custom/bosswolke", 1.2)
		boss_node.position = Vector3(pp.x, py + 2.0, pp.y)
		add_child(boss_node)
		hud.add_bar("boss", Rect2(340, 660, 600, 22), Color("#c03030"))
		hud.set_bar("boss", 1.0)

func _process(delta: float) -> void:
	clock += delta
	
	hud.visible = not menu_open
	
	if menu_open:
		if wind_loop and wind_loop.playing:
			wind_loop.stop()
		return
	elif wind_loop and not wind_loop.playing:
		wind_loop.play()
	
	if input.pause_pressed:
		_show_pause()
		return
	
	if not sim:
		return
	
	var move = input.move
	sim.move_input = Vector2(move.x, -move.y)
	yaw += input.take_look().x
	sim.yaw = yaw
	sim.sprint = input.sprint
	if input.jump_pressed:
		sim.jump_request = true
	
	sim.step(delta)
	_play_events()
	
	if sim.status != prev_status:
		if sim.status == "won":
			if sim.stage == 3:
				_show_game_win()
			else:
				_show_stage_win(sim.stage)
		elif sim.status == "lost":
			_show_game_over()
		prev_status = sim.status
	
	_update_visuals(delta)
	_update_hud()

func _play_events() -> void:
	for ev in sim.events:
		match ev.t:
			"jump":
				Sfx.play(self, "plat_jump", -4)
				var hero = rig.hero()
				if hero:
					Fx3d.ring(self, hero.global_position, Color(0.8, 0.9, 1.0), 1.0)
			"land":
				Sfx.play(self, "plat_land", -6)
				rig.kick(0.06)
				var hero = rig.hero()
				if hero:
					Fx3d.ring(self, hero.global_position, Color(0.6, 0.8, 1.0), 1.0)
			"coin":
				Sfx.play(self, "plat_coin", -3)
				var coin_node = coin_nodes[ev.index] if ev.index < coin_nodes.size() else null
				if coin_node:
					Fx3d.burst(self, coin_node.global_position, Color(1, 0.9, 0.3), 12)
					Fx3d.float_text(self, coin_node.global_position + Vector3(0, 1, 0), "+1", Color(1, 1, 0.3))
					coin_node.queue_free()
					coin_nodes[ev.index] = null
			"pickup":
				Sfx.play(self, "powerup", -2)
				var color = Color(1, 1, 0)
				if ev.type == "shield":
					color = Color(0, 0.5, 1)
				elif ev.type == "time_bonus":
					color = Color(0, 1, 0)
				var hero = rig.hero()
				if hero:
					Fx3d.ring(self, hero.global_position, color, 1.5)
					hud.toast("%s!" % {"wind_gust": "Windschub", "shield": "Schild", "time_bonus": "Zeitbonus"}[ev.type], 2.0)
			"hit":
				Sfx.play(self, "drop", -5)
				hud.hurt()
				rig.shake(0.1)
			"respawn":
				hud.toast("Respawn!", 1.5)
			"checkpoint_reached":
				Sfx.play(self, "powerup", -3)
				var hero = rig.hero()
				if hero:
					Fx3d.burst(self, hero.global_position, Color(0.2, 0.8, 1.0), 20)
					hud.toast("Rastplatz erreicht!", 2.0)
				rig.kick(0.1)
				_checkpoint_zoom()
			"enemy_defeated":
				Sfx.play(self, "enemy_hurt", -3)
				var idx = ev.index if ev.index is int else -1
				var enemy_node = enemy_nodes[idx] if idx >= 0 and idx < enemy_nodes.size() else null
				if enemy_node:
					Fx3d.burst(self, enemy_node.global_position, Color(0.7, 0.7, 0.8), 15)
					Actors.flash(enemy_node)
					get_tree().create_timer(0.3).timeout.connect(func(): 
						if enemy_node.is_inside_tree():
							enemy_node.queue_free()
						enemy_nodes[idx] = null
					)
			"boss_hit":
				Sfx.play(self, "hit", -3)
				if boss_node:
					Actors.flash(boss_node)
			"phase_change":
				hud.toast("Phase %d!" % ev.phase, 2.0)
				if boss_node:
					if ev.phase == 2:
						Fx3d.burst(self, boss_node.global_position, Color(1, 0.6, 0), 20)
						rig.shake(0.15)
						Models.tint(boss_node, Color(1, 0.6, 0))
					if ev.phase == 3:
						Fx3d.burst(self, boss_node.global_position, Color(1, 0.2, 0.2), 25)
						rig.shake(0.2)
						Models.tint(boss_node, Color(1, 0.0, 0.0))
						_increase_boss_emissive()
			"lightning_warn":
				Fx3d.tracer(self, Vector3(ev.pos.x, 0, ev.pos.y), Vector3(ev.pos.x, 10, ev.pos.y), Color(1, 0.3, 0.3))
				Sfx.play(self, "blaster", -10)
				_flash_screen(Color(1, 0.2, 0.2), 0.2)
			"boss_lightning_warn":
				var from_pos = Vector3(ev.from.x, sim.platform_y(sim.stage_cfg.boss.spawn_platform) + 2.0, ev.from.y)
				var to_pos = Vector3(ev.to.x, sim.platform_y(sim.stage_cfg.boss.spawn_platform) + 2.0, ev.to.y)
				Fx3d.tracer(self, from_pos, to_pos, Color(1, 0.2, 0.2))
				Sfx.play(self, "blaster", -8)
			"lightning_strike":
				if sim.boss and not sim.boss.defeated and sim.boss.phase == 3:
					Fx3d.tracer(self, Vector3(ev.pos.x, 0, ev.pos.y), Vector3(ev.pos.x, 12, ev.pos.y), Color(1, 0.3, 0.3))
				Sfx.play(self, "blaster", -3)
				Sfx.play(self, "enemy_attack", -6)
				Fx3d.explosion(self, Vector3(ev.pos.x, 1, ev.pos.y), Color("#ff8a3d"))
				rig.shake(0.2)
			"tutorial_done":
				if ev.step == 3:
					hud.add_hint("Stick: laufen | Tippen: springen | Wischen: Kamera", 15.0)
				else:
					hud.toast("Springen!", 1.0)
					var next_idx = sim.standing + 1
					if next_idx < sim.stage_cfg.platforms.size():
						var pp = sim.platform_pos(next_idx)
						Fx3d.tracer(self, Vector3(sim.player_pos.x, sim.player_y, sim.player_pos.y), Vector3(pp.x, sim.player_y + 2, pp.y), Color(0, 1, 0.5))
			"stage_complete":
				_show_stage_win(ev.stage)
				prev_status = sim.status
			"game_complete":
				_show_game_win()
				prev_status = sim.status
			"game_over":
				_show_game_over()
				prev_status = sim.status
			"not_enough_coins":
				hud.toast("Nicht genug Kristalle! Benötigt: %d, Gesammelt: %d" % [ev.needed, ev.have], 3.0)
			"shield_block":
				hud.toast("Schild aktiv!", 1.0)
				var hero = rig.hero()
				if hero:
					Fx3d.ring(self, hero.global_position, Color(0, 0.5, 1), 2.0)
			"perfect_land":
				Sfx.play(self, "powerup", -2)
				var hero = rig.hero()
				if hero:
					Fx3d.burst(self, hero.global_position, Color(1.0, 0.9, 0.3), 20)
					Fx3d.float_text(self, hero.global_position + Vector3(0, 1.5, 0), "Perfekt!", Color(1, 0.9, 0.3))
					hud.toast("Perfekt!", 1.0)
				if sim and sim.stage_cfg.coins.size() > 0:
					var bonus_added = false
					for i in range(sim.coins_taken.size()):
						if not sim.coins_taken[i]:
							sim.coins_taken[i] = true
							sim.score += 1
							sim.events.append({"t": "coin", "index": i})
							bonus_added = true
							break
					if not bonus_added:
						sim.score += 1
			"boss_gust":
				Sfx.play(self, "enemy_attack", -3)
				rig.shake(0.15)
			"boss_charge_impact":
				rig.shake(0.1)

func _update_visuals(delta: float) -> void:
	if not sim:
		return
	
	var move_dir = Vector2.ZERO
	if sim.move_input.length() > 0.1:
		var forward = Vector2(-sin(sim.yaw), -cos(sim.yaw))
		var right = Vector2(cos(sim.yaw), -sin(sim.yaw))
		move_dir = (forward * sim.move_input.y + right * sim.move_input.x).normalized()
	
	var speed = sim.cfg.player_speed
	if sim.sprint:
		speed *= sim.cfg.sprint_factor
	
	var look_ahead_offset = Vector2.ZERO
	if sim.sprint and speed > 4.0 and move_dir != Vector2.ZERO:
		look_ahead_offset = move_dir * 2.0
	
	var cam_pos = Vector2(sim.player_pos.x + look_ahead_offset.x, sim.player_pos.y + look_ahead_offset.y)
	rig.update(cam_pos, sim.yaw, delta, sim.player_y)
	
	if sim.coyote_timer > 0.0 and sim.coyote_timer < 0.15 and not sim.on_ground:
		var hero = rig.hero()
		if hero:
			var feet_pos = hero.global_position - Vector3(0, 0.5, 0)
			Fx3d.ring(self, feet_pos, Color(1.0, 0.8, 0.2), 0.6)
	
	if daily_coins >= 50 and sim.on_ground and sim.move_input.length() > 0.1:
		trail_timer += delta
		if trail_timer >= 0.15:
			trail_timer = 0.0
			var hero = rig.hero()
			if hero:
				var feet_pos = hero.global_position - Vector3(0, 0.5, 0)
				Fx3d.tracer(self, feet_pos, feet_pos + Vector3(0, 1.5, 0), trail_color)
	
	if sim.sprint and sim.on_ground and sim.move_input.length() > 0.1:
		trail_timer += delta
		if trail_timer >= 0.3:
			trail_timer = 0.0
			var hero = rig.hero()
			if hero:
				var feet_pos = hero.global_position - Vector3(0, 0.5, 0)
				Fx3d.ring(self, feet_pos, trail_color, 0.8)
	
	for i in range(coin_nodes.size()):
		if coin_nodes[i]:
			var coin_pos = coin_nodes[i].global_position
			var hero = rig.hero()
			if hero:
				var dist = hero.global_position.distance_to(coin_pos)
				if dist < 2.5:
					var dir = (hero.global_position - coin_pos).normalized()
					coin_nodes[i].position.x += dir.x * 0.15 * delta * 60.0
					coin_nodes[i].position.z += dir.z * 0.15 * delta * 60.0
			coin_nodes[i].rotation.y = clock * 3.0
			coin_nodes[i].position.y = sim.stage_cfg.coins[i].y + sin(clock * 2.0 + i) * 0.1
	
	for i in range(sim.stage_cfg.platforms.size()):
		if i < stage_nodes.size() and stage_nodes[i]:
			var pf = sim.stage_cfg.platforms[i]
			var pp = sim.platform_pos(i)
			var py = sim.platform_y(i)
			if pf.kind == "falling" and sim.platform_states[i] == 1:
				var shake = sin(clock * 20.0) * 0.05
				stage_nodes[i].position = Vector3(pp.x + shake, py, pp.y)
				var fall_progress = clampf(sim.platform_offsets[i] / sim.cfg.fall_delay, 0.0, 1.0)
				var red_amount = lerpf(0.6, 1.0, fall_progress)
				Models.tint(stage_nodes[i], Color(red_amount, 0.6 * (1.0 - fall_progress), 0.4 * (1.0 - fall_progress)))
			else:
				stage_nodes[i].position = Vector3(pp.x, py, pp.y)
				if pf.kind == "falling":
					Models.tint(stage_nodes[i], Color(0.8, 0.6, 0.4))
	
	for i in range(coin_nodes.size()):
		if coin_nodes[i]:
			coin_nodes[i].rotation.y = clock * 3.0
			coin_nodes[i].position.y = sim.stage_cfg.coins[i].y + sin(clock * 2.0 + i) * 0.1
	
	for i in range(enemy_nodes.size()):
		if i < sim.enemies.size():
			var e = sim.enemies[i]
			if not e.defeated:
				if not enemy_nodes[i]:
					var pf = sim.stage_cfg.platforms[e.platform_index]
					var pp = sim.platform_pos(e.platform_index)
					var py = sim.platform_y(e.platform_index)
					var node = Models.make("custom/sturmwolke", 1.0)
					node.position = Vector3(pp.x, py + 1.0, pp.y)
					add_child(node)
					enemy_nodes[i] = node
				enemy_nodes[i].position = Vector3(e.pos.x, sim.platform_y(e.platform_index) + 1.0, e.pos.y)
				enemy_nodes[i].rotation.y = atan2(e.pos.x - sim.player_pos.x, e.pos.y - sim.player_pos.y)
				enemy_nodes[i].visible = true
			elif enemy_nodes[i]:
				enemy_nodes[i].visible = false
	
	for i in range(pickup_nodes.size()):
		if pickup_nodes[i] and i < sim.pickups_taken.size():
			pickup_nodes[i].visible = not sim.pickups_taken[i]
			if pickup_nodes[i].visible:
				pickup_nodes[i].rotation.y = clock * 2.0
				pickup_nodes[i].position.y = sim.platform_y(sim.stage_cfg.pickups[i].index) + 1.5 + sin(clock * 3.0 + i) * 0.2
	
	if boss_node and sim.boss and not sim.boss.defeated:
		boss_node.position = Vector3(sim.boss.pos.x, sim.platform_y(sim.stage_cfg.boss.spawn_platform) + 2.0, sim.boss.pos.y)
		boss_node.rotation.y = clock * 0.5
		hud.set_bar("boss", sim.boss.hp / sim.boss.max_hp)

func _increase_boss_emissive() -> void:
	if not boss_node:
		return
	var mesh_instances = boss_node.find_children("*", "MeshInstance3D", true, false)
	for mi in mesh_instances:
		for i in range(mi.get_surface_count()):
			var mat = mi.get_surface_override_material(i)
			if mat and mat is StandardMaterial3D:
				mat.emissive_energy = 1.0
			elif mi.mesh and mi.mesh.get_surface_count() > i:
				var surf_mat = mi.mesh.surface_get_material(i)
				if surf_mat and surf_mat is StandardMaterial3D:
					var new_mat = surf_mat.duplicate()
					new_mat.emissive_energy = 1.0
					mi.set_surface_override_material(i, new_mat)

func _checkpoint_zoom() -> void:
	if not rig or not rig._arm:
		return
	var original_length = rig._arm.spring_length
	var target_length = original_length * 0.85
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(rig._arm, "spring_length", target_length, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(rig._arm, "spring_length", original_length, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _update_hud() -> void:
	if not sim:
		return
	var coins_collected = 0
	for taken in sim.coins_taken:
		if taken:
			coins_collected += 1
	hud.set_text("coins", "%d/%d" % [coins_collected, sim.stage_cfg.coins_needed])
	hud.set_text("lives", "Leben: %d" % sim.lives)
	hud.set_bar("time", sim.time_left / sim.stage_cfg.time_limit)
	
	hud.set_bar("pickup_wind", sim.wind_gust_timer / 5.0)
	hud.set_bar("pickup_shield", sim.shield_timer / 10.0)

func _update_hud_stage() -> void:
	if not sim:
		return
	hud.set_text("stage", "Etappe %d/3" % sim.stage)

func _show_pause() -> void:
	menu_open = true
	var column = Ui.screen(self, "Pause")
	var label = Ui.label(column, "Spiel pausiert", Vector2.ZERO, 24)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size.x = 500
	var screen = column.get_meta("screen")
	Ui.menu_button(column, "Weiter", "green").pressed.connect(func(): screen.queue_free(); _resume_game())
	Ui.menu_button(column, "Neu starten", "blue").pressed.connect(func(): screen.queue_free(); _restart_stage())
	Ui.menu_button(column, "Hauptmenü", "red").pressed.connect(func(): screen.queue_free(); _quit_to_menu())

func _resume_game() -> void:
	menu_open = false

func _restart_stage() -> void:
	menu_open = false
	_load_stage(sim.stage)

func _on_stage_selected(screen: CanvasLayer, stage: int) -> void:
	screen.queue_free()
	_start_game(stage)

func _on_back_to_start(screen: CanvasLayer) -> void:
	screen.queue_free()
	_show_start()

func _on_restart_stage(screen: CanvasLayer, stage: int) -> void:
	screen.queue_free()
	_load_stage(stage)

func _on_next_stage(screen: CanvasLayer, stage: int) -> void:
	screen.queue_free()
	_load_stage(stage)

func _on_stage_select(screen: CanvasLayer) -> void:
	screen.queue_free()
	_show_stage_select()

func _on_quit_to_menu(screen: CanvasLayer) -> void:
	screen.queue_free()
	_quit_to_menu()

func _quit_to_menu() -> void:
	menu_open = true
	_stop_wind_loop()
	for node in stage_nodes:
		node.queue_free()
	stage_nodes.clear()
	if sim:
		sim = null
	_show_start()

func _setup_wind_loop() -> void:
	if wind_loop:
		wind_loop.queue_free()
	wind_loop = AudioStreamPlayer3D.new()
	var path = "res://assets/sounds/walking.ogg"
	if ResourceLoader.exists(path):
		var stream = load(path)
		if stream is AudioStream:
			stream.loop = true
		wind_loop.stream = stream
		var master_vol = float(Settings.value("master"))
		wind_loop.volume_db = -10.0 + linear_to_db(maxf(master_vol, 0.0001))
		rig.add_child(wind_loop)
		wind_loop.play()

func _stop_wind_loop() -> void:
	if wind_loop:
		wind_loop.stop()
		wind_loop.queue_free()
		wind_loop = null

func _show_stage_win(stage: int) -> void:
	menu_open = true
	var coins_collected = 0
	for taken in sim.coins_taken:
		if taken:
			coins_collected += 1
	var time_used = sim.stage_cfg.time_limit - sim.time_left
	var best_coins = Save.read("best_coins_%d" % stage, 0)
	var best_time = Save.read("best_time_%d" % stage, 999)
	var new_best_coins = max(best_coins, coins_collected)
	var new_best_time = min(best_time, time_used) if time_used > 0 else best_time
	
	Save.store("best_coins_%d" % stage, new_best_coins)
	Save.store("best_time_%d" % stage, new_best_time)
	
	if stage < 3:
		var next_unlocked = max(unlocked_stages, stage + 1)
		if next_unlocked > unlocked_stages:
			unlocked_stages = next_unlocked
			Save.store("unlocked", unlocked_stages)
	
	daily_coins += coins_collected
	Save.store("daily_coins", daily_coins)
	Save.store("daily_date", daily_date)
	
	var close_text = ""
	if coins_collected < sim.stage_cfg.coins_needed:
		close_text = "Nur %d Kristalle fehlten!" % (sim.stage_cfg.coins_needed - coins_collected)
	elif time_used > sim.stage_cfg.time_limit - 1:
		close_text = "Nur %.1f s zu langsam!" % (sim.stage_cfg.time_limit - time_used)
	
	var column = Ui.screen(self, "Gipfel erreicht!")
	var screen = column.get_meta("screen")
	var lines = [
		"Gipfel erreicht!",
		"Kristalle: %d/%d" % [coins_collected, sim.stage_cfg.coins_needed],
		"Zeit: %ds" % time_used,
		"Bestwert: %d  Bestzeit: %ds" % [new_best_coins, new_best_time]
	]
	if close_text:
		lines.append(close_text)
	for line in lines:
		var l = Ui.label(column, line, Vector2.ZERO, 24)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = 500
	
	var btn_restart = Ui.menu_button(column, "Neu starten", "green")
	btn_restart.name = "btn_restart"
	btn_restart.pressed.connect(Callable(self, "_on_restart_stage").bind(screen, stage))
	if stage < 3:
		Ui.menu_button(column, "Nächste Etappe", "blue").pressed.connect(Callable(self, "_on_next_stage").bind(screen, stage + 1))
	else:
		Ui.menu_button(column, "Etappe wählen", "yellow").pressed.connect(Callable(self, "_on_stage_select").bind(screen))
	Ui.menu_button(column, "Hauptmenü", "red").pressed.connect(Callable(self, "_on_quit_to_menu").bind(screen))

func _show_game_win() -> void:
	menu_open = true
	var coins_collected = 0
	for taken in sim.coins_taken:
		if taken:
			coins_collected += 1
	var time_used = sim.stage_cfg.time_limit - sim.time_left
	var best_coins = Save.read("best_coins_3", 0)
	var best_time = Save.read("best_time_3", 999)
	var new_best_coins = max(best_coins, coins_collected)
	var new_best_time = min(best_time, time_used) if time_used > 0 else best_time
	
	Save.store("best_coins_3", new_best_coins)
	Save.store("best_time_3", new_best_time)
	Save.store("unlocked", 3)
	
	daily_coins += coins_collected
	Save.store("daily_coins", daily_coins)
	Save.store("daily_date", daily_date)
	
	var column = Ui.screen(self, "Sieg!")
	var screen = column.get_meta("screen")
	var lines = [
		"Du hast den Donnergipfel bezwungen!",
		"Kristalle: %d/%d" % [coins_collected, sim.stage_cfg.coins_needed],
		"Zeit: %ds" % time_used,
		"Bestwert: %d  Bestzeit: %ds" % [new_best_coins, new_best_time],
		"Alle Etappen freigeschaltet!"
	]
	for line in lines:
		var l = Ui.label(column, line, Vector2.ZERO, 24)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = 500
	
	var btn_restart = Ui.menu_button(column, "Neu starten", "green")
	btn_restart.name = "btn_restart"
	btn_restart.pressed.connect(Callable(self, "_on_restart_stage").bind(screen, 1))
	Ui.menu_button(column, "Etappe wählen", "yellow").pressed.connect(Callable(self, "_on_stage_select").bind(screen))
	Ui.menu_button(column, "Hauptmenü", "red").pressed.connect(Callable(self, "_on_quit_to_menu").bind(screen))

func _show_game_over() -> void:
	menu_open = true
	var coins_collected = 0
	for taken in sim.coins_taken:
		if taken:
			coins_collected += 1
	var time_used = sim.stage_cfg.time_limit - sim.time_left
	
	var column = Ui.screen(self, "Verloren")
	var screen = column.get_meta("screen")
	var lines = [
		"Abgestürzt",
		"Kristalle: %d/%d" % [coins_collected, sim.stage_cfg.coins_needed],
		"Zeit: %ds" % time_used,
		"Etappe %d nicht geschafft" % sim.stage
	]
	for line in lines:
		var l = Ui.label(column, line, Vector2.ZERO, 24)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = 500
	
	var btn_restart = Ui.menu_button(column, "Neu starten", "green")
	btn_restart.name = "btn_restart"
	btn_restart.pressed.connect(Callable(self, "_on_restart_stage").bind(screen, sim.stage))
	Ui.menu_button(column, "Etappe wählen", "yellow").pressed.connect(Callable(self, "_on_stage_select").bind(screen))
	Ui.menu_button(column, "Hauptmenü", "red").pressed.connect(Callable(self, "_on_quit_to_menu").bind(screen))

func _notification(what: int) -> void:
	if what == 4018:  # NOTIFICATION_WM_FOCUS_OUT
		if not menu_open and sim and sim.status == "playing":
			_show_pause()