extends Node2D

const Ui = preload("res://kit/ui.gd")
const Sfx = preload("res://kit/sfx.gd")
const Fx = preload("res://kit/fx.gd")
const Save = preload("res://kit/save.gd")
const Sim = preload("res://scripts/sim.gd")
const Bot = preload("res://scripts/bot.gd")

var sim: Sim
var highscore: int = 0
var current_screen: Node
var game_hud: Node2D
var score_label: Label
var life_sprites: Array[Sprite2D] = []
var life_hit_timers: Array[float] = []
var shield_icon: Sprite2D
var shield_cooldown_timer: float = 0.0
var upgrade_icon_types: Array[Dictionary] = []
var textures: Dictionary = {}
var star_layers: Array[Dictionary] = []
var flame_frame: int = 0
var flame_timer: float = 0.0
var damaged_timer: float = 0.0
var boss_warning_timer: float = 0.0
var boss_warning_label: Label = null
var boss_warning_particle_timer: float = 0.0
var is_bot_mode: bool = false
var magnet_lines: Array[Dictionary] = []
var countdown_label: Label
var countdown_sequence: Array[String]
var countdown_index: int = 0
var in_countdown: bool = false
var countdown_timer: float = 0.0
var countdown_scale: float = 1.0
var wave_progress_bar: Control
var tooltip_label: Label = null
var tooltip_timer: float = 0.0
var hovered_upgrade_index: int = -1
var mouse_position: Vector2 = Vector2(0, 0)

func _ready() -> void:
	_load_textures()
	highscore = Save.read("highscore", 0)
	Sfx.muted = Save.read("muted", false)

	var config = _load_config()
	sim = Sim.new(config, false)
	sim.status = "menu"

	_init_stars()
	show_start_screen()

func _load_config() -> Dictionary:
	var file = FileAccess.open("res://data/balance.json", FileAccess.READ)
	if file:
		var text = file.get_as_text()
		file.close()
		var parsed = JSON.parse_string(text)
		if parsed:
			return parsed
	return {
		"lives": 3,
		"player_speed": 800,
		"player_width": 99,
		"fire_interval": 0.25,
		"laser_speed": 1200,
		"laser_width": 9,
		"meteor_big_hp": 3,
		"meteor_big_speed": 120,
		"meteor_big_spawn": 1.5,
		"meteor_big_score": 70,
		"meteor_med_hp": 2,
		"meteor_med_speed": 180,
		"meteor_med_score": 45,
		"meteor_small_hp": 1,
		"meteor_small_speed": 260,
		"meteor_small_score": 15,
		"comet_hp": 1,
		"comet_speed": 500,
		"comet_dx": 200,
		"comet_spawn": 5.0,
		"comet_score": 60,
		"mine_hp": 2,
		"mine_speed": 80,
		"mine_seek": 60,
		"mine_spawn": 8.0,
		"mine_score": 90,
		"crystal_chance": 0.3,
		"crystal_speed": 100,
		"crystal_score": 15,
		"upgrade_interval": 30.0,
		"boss_time": 180.0,
		"boss_hp": 150,
		"boss_speed": 50,
		"boss_score": 1200,
		"boss_pattern_a_interval": 2.0,
		"boss_pattern_b_interval": 4.0,
		"shield_cooldown": 10.0,
		"magnet_radius": 150.0
	}

func _load_textures() -> void:
	var sprite_names = [
		"background", "boss", "comet", "crystal", "enemy_bomber", "enemy_fighter",
		"flame", "laser_enemy", "laser_player", "meteor_big", "meteor_medium",
		"meteor_small", "mine", "player", "player_damaged", "powerup_bolt",
		"powerup_shield", "powerup_star", "shield"
	]
	for name in sprite_names:
		textures[name] = load("res://assets/sprites/" + name + ".png")

func _init_stars() -> void:
	for i in range(3):
		var layer = {
			"speed": [20.0, 50.0, 90.0][i],
			"stars": []
		}
		for j in range(80):
			layer.stars.append({
				"x": sim.rng.randf_range(0.0, 720.0),
				"y": sim.rng.randf_range(0.0, 1280.0),
				"size": sim.rng.randf_range(0.5, 1.5)
			})
		star_layers.append(layer)

	# Layer 3: 4th star layer - very slow (5px/s), larger stars (2px)
	var layer3 = {
		"speed": 5.0,
		"stars": []
	}
	for j in range(40):
		layer3.stars.append({
			"x": sim.rng.randf_range(0.0, 720.0),
			"y": sim.rng.randf_range(0.0, 1280.0),
			"size": sim.rng.randf_range(1.5, 2.5)
		})
	star_layers.append(layer3)

	# Layer 4: Fog clouds - large alpha circles, 30px/s
	var fog_layer = {
		"speed": 30.0,
		"clouds": []
	}
	for j in range(8):
		fog_layer.clouds.append({
			"x": sim.rng.randf_range(0.0, 720.0),
			"y": sim.rng.randf_range(0.0, 1280.0),
			"size": sim.rng.randf_range(100.0, 200.0),
			"alpha": sim.rng.randf_range(0.015, 0.04)
		})
	star_layers.append(fog_layer)

func _process(delta: float) -> void:
	if hit_pause_timer > 0.0:
		hit_pause_timer -= delta
		if hit_pause_timer < 0.0:
			hit_pause_timer = 0.0
		_update_stars(delta)
		queue_redraw()
		return

	if (sim.status == "playing" or sim.countdown_active) and sim.status != "paused":
		if is_bot_mode:
			Bot.act(sim)
		else:
			_handle_keyboard_input(delta)
		sim.step(min(delta, 0.05))

	_update_flame(delta)
	_update_damaged(delta)
	_update_stars(delta)
	_handle_sim_requests(delta)
	_update_hud(delta)
	_update_magnet_lines(delta)

	_update_boss_warning(delta)
	_update_boss_warning_particles(delta)

	_update_countdown(delta)

	# Update stars on start screen too
	if sim.status == "menu" or sim.status == "paused":
		_update_stars(delta)

	var screen_name = current_screen.get_name() if current_screen else ""
	if sim.pending_upgrades.size() > 0:
		if screen_name != "UpgradeScreen":
			show_upgrade_screen()
	elif sim.status == "playing":
		if screen_name == "UpgradeScreen":
			show_game_hud()
		elif screen_name != "GameHUD" and screen_name != "PauseScreen":
			show_game_hud()
	elif sim.status == "won" and screen_name != "EndScreen":
		show_end_screen(true)
	elif sim.status == "lost" and screen_name != "EndScreen":
		show_end_screen(false)

	queue_redraw()

func _update_flame(delta: float) -> void:
	flame_timer += delta
	if flame_timer >= 0.08:
		flame_timer = 0.0
		flame_frame = (flame_frame + 1) % 2

func _handle_keyboard_input(delta: float) -> void:
	if not (sim.status == "playing" or in_countdown):
		return
	var move_speed = sim.cfg["player_speed"]
	var move_amount = move_speed * delta
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		sim.target_x -= move_amount
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		sim.target_x += move_amount
	sim.target_x = clamp(sim.target_x, sim.cfg["player_width"] / 2.0, 720.0 - sim.cfg["player_width"] / 2.0)

func _update_damaged(delta: float) -> void:
	if damaged_timer > 0.0:
		damaged_timer -= delta

func _update_magnet_lines(delta: float) -> void:
	if not sim.upgrades.has("player_magnet"):
		magnet_lines.clear()
		return

	var player_y = 1280.0 - 75.0
	var radius = sim.cfg["magnet_radius"]

	for line in magnet_lines:
		line.timer -= delta

	var new_lines: Array[Dictionary] = []
	for line in magnet_lines:
		if line.timer > 0.0:
			new_lines.append(line)
	magnet_lines = new_lines

	for entity in sim.entities:
		if entity.get("type") != "crystal":
			continue
		var dx = sim.player_x - entity.x
		var dy = player_y - entity.y
		var dist = sqrt(dx * dx + dy * dy)
		if dist < radius and dist > 1.0:
			magnet_lines.append({"x": entity.x, "y": entity.y, "timer": 0.1})

func _update_boss_warning(delta: float) -> void:
	var was_warning = boss_warning_timer > 0.0
	var is_warning = sim.boss_warned and not sim.boss_spawned
	var boss_low_hp = false
	var boss_in_entrance = false

	for entity in sim.entities:
		if entity.get("is_boss", false):
			var hp_ratio = entity.hp / entity.max_hp
			if hp_ratio < 0.3:
				boss_low_hp = true
			if entity.get("in_entrance", false):
				boss_in_entrance = true
			break

	if is_warning or boss_low_hp or boss_in_entrance:
		boss_warning_timer += delta
	else:
		boss_warning_timer = 0.0

	if (is_warning or boss_in_entrance) and not was_warning:
		_show_boss_warning_label()
	elif not is_warning and not boss_in_entrance and was_warning and not boss_low_hp:
		_hide_boss_warning_label()

	if boss_warning_label and boss_warning_label.is_inside_tree() and boss_warning_timer > 1.5 and not boss_in_entrance:
		_hide_boss_warning_label()

func _update_boss_warning_particles(delta: float) -> void:
	for entity in sim.entities:
		if entity.get("is_boss", false):
			var hp_ratio = entity.hp / entity.max_hp
			if hp_ratio < 0.3:
				boss_warning_particle_timer += delta
				var spawn_interval = 0.2
				while boss_warning_particle_timer >= spawn_interval:
					boss_warning_particle_timer -= spawn_interval
					var px = entity.x + sim.rng.randf_range(-entity.w / 4.0, entity.w / 4.0)
					var py = entity.y + sim.rng.randf_range(-entity.h / 4.0, entity.h / 4.0)
					_spawn_particles(Vector2(px, py), Color(1.0, 0.5, 0.0), 1, 0.8)
			else:
				boss_warning_particle_timer = 0.0
			break

func _update_countdown(delta: float) -> void:
	if not in_countdown:
		return
	countdown_timer += delta
	countdown_scale = lerp(countdown_scale, 1.0, delta * 10.0)
	if countdown_timer >= 0.7:
		countdown_timer = 0.0
		countdown_index += 1
		countdown_scale = 1.2
		if countdown_index >= countdown_sequence.size():
			_finish_countdown()
			return
		if is_instance_valid(countdown_label):
			countdown_label.text = countdown_sequence[countdown_index]
	if is_instance_valid(countdown_label):
		countdown_label.scale = Vector2(countdown_scale, countdown_scale)

func _show_boss_warning_label() -> void:
	if boss_warning_label and boss_warning_label.is_inside_tree():
		return
	var label = Label.new()
	label.text = "WARNUNG: BOSS NAHERT SICH"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = Vector2(360, 640)
	label.add_theme_font_size_override("font_size", 48)
	label.add_theme_color_override("font_color", Color.RED)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	label.z_index = 100
	add_child(label)
	boss_warning_label = label

func _hide_boss_warning_label() -> void:
	if boss_warning_label and boss_warning_label.is_inside_tree():
		boss_warning_label.queue_free()
		boss_warning_label = null

func _update_stars(delta: float) -> void:
	for layer in star_layers:
		if "clouds" in layer:
			for cloud in layer.clouds:
				cloud.y += layer.speed * delta
				if cloud.y > 1280.0:
					cloud.y -= 1280.0
					cloud.x = sim.rng.randf_range(0.0, 720.0)
		else:
			for star in layer.stars:
				star.y += layer.speed * delta
				if star.y > 1280.0:
					star.y -= 1280.0
					star.x = sim.rng.randf_range(0.0, 720.0)

func _handle_sim_requests(delta: float) -> void:
	for req in sim.particle_requests:
		var color = _parse_color(req["color"])
		var count = req["count"]
		var duration = req.get("duration", 0.6)
		_spawn_particles(Vector2(req["x"], req["y"]), color, count, duration)
	sim.particle_requests.clear()

	for shake in sim.screen_shake_requests:
		if game_hud and game_hud.is_inside_tree():
			Fx.shake(game_hud, shake)
	sim.screen_shake_requests.clear()

	for req in sim.float_text_requests:
		if current_screen and current_screen.is_inside_tree():
			_spawn_float_text(current_screen, Vector2(req["x"], req["y"]), req["text"])
	sim.float_text_requests.clear()

	for sound_req in sim.sound_requests:
		var sound_name = sound_req["name"]
		var volume_db = sound_req.get("volume_db", 0.0)
		Sfx.play(self, sound_name, volume_db)
		if sound_name == "lose":
			damaged_timer = 0.15
			var lost_life_idx = sim.lives
			if lost_life_idx >= 0 and lost_life_idx < life_hit_timers.size():
				life_hit_timers[lost_life_idx] = 0.5
				if lost_life_idx < life_sprites.size():
					var m = life_sprites[lost_life_idx].modulate
					life_sprites[lost_life_idx].modulate = Color(m.r, m.g, m.b, 0.3)
					life_sprites[lost_life_idx].visible = true
	sim.sound_requests.clear()

	for pause_dur in sim.hit_pause_requests:
		_apply_hit_pause(pause_dur)
	sim.hit_pause_requests.clear()

func _parse_color(name: String) -> Color:
	match name:
		"yellow": return Color.YELLOW
		"gray": return Color(0.5, 0.5, 0.5)
		"cyan": return Color.CYAN
		"orange": return Color(1.0, 0.5, 0.0)
		"red": return Color.RED
	return Color.WHITE

func _spawn_particles(position: Vector2, color: Color, amount: int, duration: float) -> void:
	var p := CPUParticles2D.new()
	p.position = position
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = duration
	p.spread = 180.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 320.0
	p.gravity = Vector2(0, 600)
	p.scale_amount_min = 5.0
	p.scale_amount_max = 11.0
	p.color = color
	p.z_index = 50
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

func _spawn_float_text(parent: Node, position: Vector2, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.position = position
	l.z_index = 60
	l.add_theme_font_size_override("font_size", 36)
	l.add_theme_color_override("font_color", Color.YELLOW)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	var tween := l.create_tween()
	tween.tween_property(l, "position", position + Vector2(0, -70), 1.5)
	tween.parallel().tween_property(l, "modulate:a", 0.0, 1.5)
	tween.tween_callback(l.queue_free)

var hit_pause_timer: float = 0.0

func _apply_hit_pause(duration: float) -> void:
	hit_pause_timer = max(hit_pause_timer, duration)

func _yield_hit_pause(duration: float) -> void:
	await get_tree().create_timer(duration, true).timeout

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_position = event.position
	elif event is InputEventScreenDrag:
		if sim.status == "playing" or in_countdown:
			sim.target_x = event.position.x
			sim.target_x = clamp(sim.target_x, sim.cfg["player_width"] / 2.0, 720.0 - sim.cfg["player_width"] / 2.0)
	elif event is InputEventScreenTouch and event.pressed:
		if sim.status == "playing" or in_countdown:
			sim.target_x = event.position.x
			sim.target_x = clamp(sim.target_x, sim.cfg["player_width"] / 2.0, 720.0 - sim.cfg["player_width"] / 2.0)
	elif event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			if sim.status == "playing":
				show_pause_screen()
			elif current_screen and current_screen.get_name() == "PauseScreen":
				_resume_game()

func _draw() -> void:
	var bg = textures["background"]
	if bg:
		for x in range(0, 720, 256):
			for y in range(0, 1280, 256):
				draw_texture(bg, Vector2(x, y))

	for i in range(star_layers.size()):
		var layer = star_layers[i]
		if i == 4:  # Fog clouds layer
			for cloud in layer.clouds:
				draw_circle(Vector2(cloud.x, cloud.y), cloud.size, Color(1.0, 1.0, 1.0, cloud.alpha))
		else:
			for star in layer.stars:
				draw_circle(Vector2(star.x, star.y), star.size, Color.WHITE)

	if sim.status == "playing" or sim.pending_upgrades.size() > 0 or in_countdown:
		_draw_entities()

	_draw_boss_warning()

	if sim.status == "playing" or in_countdown:
		_draw_upgrade_icons()

	if sim.status == "playing" or in_countdown:
		_draw_wave_progress_bar()

func _draw_entities() -> void:
	for entity in sim.entities:
		if entity["type"] == "crystal":
			_draw_entity(entity)

	for entity in sim.entities:
		if entity.get("is_enemy", false) or entity["type"] == "boss":
			_draw_entity(entity)

	for entity in sim.entities:
		if entity.get("is_player_laser", false) or entity.get("is_enemy_laser", false):
			_draw_entity(entity)

	_draw_player()

	# Boss health bar
	for entity in sim.entities:
		if entity.get("is_boss", false):
			var bar_w = 200.0
			var bar_h = 12.0
			var bar_x = entity.x - bar_w / 2.0
			var bar_y = entity.y - entity.h / 2.0 - 20.0
			var hp_ratio = entity.hp / entity.max_hp
			var bar_bg_color = Color.RED
			if hp_ratio < 0.3:
				var blink_period = 3.33
				var blink_on = fmod(boss_warning_timer, blink_period) < blink_period / 2.0
				if blink_on:
					bar_bg_color = Color(1.0, 0.0, 0.0, 1.0)
				else:
					bar_bg_color = Color(0.5, 0.0, 0.0, 1.0)
			draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), bar_bg_color, true)
			draw_rect(Rect2(bar_x, bar_y, bar_w * hp_ratio, bar_h), Color.GREEN, true)
			draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), Color.WHITE, false)

func _draw_entity(entity: Dictionary) -> void:
	var tex_name = entity["type"]
	var tex = textures.get(tex_name)
	if not tex:
		return

	var scale = 1.0
	var alpha = 1.0
	if entity["type"] == "boss":
		scale = 2.5
	elif entity["type"] == "crystal":
		var t = sim.game_time
		scale = 1.075 + 0.075 * sin(t * 4.0 * PI)
		alpha = 0.9 + 0.1 * sin(t * 4.0 * PI)

	var size = Vector2(entity["w"], entity["h"]) * scale
	var pos = Vector2(entity["x"], entity["y"]) - size / 2.0

	# Draw shadow for meteorites (ellipse, alpha 0.3, y+15px offset)
	if entity["type"] == "meteor_big" or entity["type"] == "meteor_medium" or entity["type"] == "meteor_small":
		var shadow_w = size.x * 0.7
		var shadow_h = size.y * 0.25
		draw_ellipse(Vector2(entity["x"], entity["y"] + 15.0), shadow_w / 2.0, shadow_h / 2.0, Color(0.0, 0.0, 0.0, 0.3))

	draw_texture_rect(tex, Rect2(pos, size), false, Color(1.0, 1.0, 1.0, alpha))

func _draw_boss_warning() -> void:
	if boss_warning_timer <= 0.0:
		return
	if boss_warning_timer > 2.0:
		return

	var border_thickness = 4.0
	var blink_on = fmod(boss_warning_timer, 2.0) < 1.0
	if blink_on:
		var color = Color(1.0, 0.0, 0.0, 0.8)
		draw_rect(Rect2(0, 0, 720, border_thickness), color, true)
		draw_rect(Rect2(0, 1280 - border_thickness, 720, border_thickness), color, true)
		draw_rect(Rect2(0, 0, border_thickness, 1280), color, true)
		draw_rect(Rect2(720 - border_thickness, 0, border_thickness, 1280), color, true)

func _draw_wave_progress_bar() -> void:
	if not sim:
		return
	var boss_time = sim.cfg["boss_time"]
	var progress = clamp(sim.game_time / boss_time, 0.0, 1.0)
	
	var bar_x = 160.0
	var bar_y = 12.0
	var bar_w = 400.0
	var bar_h = 16.0
	
	# Background with boss area marked in red (last 15% of the bar)
	var boss_area_ratio = 0.85  # Boss phase starts at 85% of the time (153s), full bar is 180s
	var boss_area_x = bar_x + bar_w * boss_area_ratio
	var boss_area_w = bar_w * (1.0 - boss_area_ratio)
	
	# Normal background (gray)
	draw_rect(Rect2(bar_x, bar_y, boss_area_x - bar_x, bar_h), Color(0.3, 0.3, 0.3, 0.8), true)
	# Boss area background (red tint)
	draw_rect(Rect2(boss_area_x, bar_y, boss_area_w, bar_h), Color(0.5, 0.1, 0.1, 0.8), true)
	
	# Progress fill (gray to green gradient based on progress)
	var fill_w = bar_w * progress
	var fill_color = Color(0.5, 0.5, 0.5).lerp(Color(0.0, 1.0, 0.0), progress)
	draw_rect(Rect2(bar_x, bar_y, fill_w, bar_h), fill_color, true)
	
	# Border
	draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), Color(1.0, 1.0, 1.0, 0.5), false)
	
	# Boss marker line at 180s (end of bar)
	draw_rect(Rect2(bar_x + bar_w - 2, bar_y, 2, bar_h), Color(1.0, 0.0, 0.0, 1.0), true)

func _draw_player() -> void:
	var player_tex = textures["player"]
	var flame_tex = textures["flame"]
	var damaged_tex = textures["player_damaged"]
	var shield_tex = textures["shield"]

	var y = 1280.0 - 75.0
	var player_size = Vector2(99, 75)
	var pos = Vector2(sim.player_x, y) - player_size / 2.0

	var flame_size = Vector2(14, 31)
	var flame_pos = Vector2(sim.player_x, y + 40.0) - flame_size / 2.0
	var flame_rect = Rect2(flame_frame * 14, 0, 14, 31)
	draw_texture_rect_region(flame_tex, flame_rect, Rect2(flame_pos, flame_size))

	if sim.upgrades.has("player_magnet"):
		var magnet_color = Color(0.0, 1.0, 1.0, 0.15)
		draw_circle(Vector2(sim.player_x, y), sim.cfg["magnet_radius"], magnet_color, false)

	draw_texture_rect(player_tex, Rect2(pos, player_size), false)

	if damaged_timer > 0.0:
		draw_texture_rect(damaged_tex, Rect2(pos, player_size), false)

	if sim.shield_active:
		var shield_size = Vector2(133, 108)
		var shield_pos = Vector2(sim.player_x, y) - shield_size / 2.0
		draw_texture_rect(shield_tex, Rect2(shield_pos, shield_size), false)

	for line in magnet_lines:
		var alpha = line.timer / 0.1
		var line_color = Color(0.0, 1.0, 1.0, alpha * 0.5)
		draw_line(Vector2(line.x, line.y), Vector2(sim.player_x, y), line_color, 1.5)

func _draw_upgrade_icons() -> void:
	var base_x = 720.0 - 30.0 - 4 * 40.0
	var icon_size = 28.0
	var spacing = 40.0
	for i in range(upgrade_icon_types.size()):
		var data = upgrade_icon_types[i]
		var type_id = data["id"]
		var icon_name = data["icon"]
		var color = data["color"]
		var is_active = sim.upgrades.has(type_id)
		var draw_color = color if is_active else Color(0.5, 0.5, 0.5)
		var center = Vector2(base_x - i * spacing, 30.0 + icon_size / 2.0)
		
		var tex = textures.get(icon_name)
		if tex:
			var size = Vector2(icon_size, icon_size)
			var pos = center - size / 2.0
			draw_texture_rect(tex, Rect2(pos, size), false, draw_color)

func _update_hud(delta: float) -> void:
	if score_label and score_label.is_inside_tree():
		score_label.text = "Punkte: " + str(sim.score)
	for i in range(life_sprites.size()):
		var should_be_visible = i < sim.lives or life_hit_timers[i] > 0.0
		life_sprites[i].visible = should_be_visible
		if life_hit_timers[i] > 0.0:
			life_hit_timers[i] -= delta
			var t = 1.0 - life_hit_timers[i] / 0.5
			var m = life_sprites[i].modulate
			life_sprites[i].modulate = Color(m.r, m.g, m.b, lerp(0.3, 1.0, t))
		else:
			var m = life_sprites[i].modulate
			life_sprites[i].modulate = Color(m.r, m.g, m.b, 1.0)

	if shield_icon and shield_icon.is_inside_tree():
		if sim.upgrades.has("player_shield"):
			shield_icon.visible = true
			if sim.shield_cooldown_timer > 0.0:
				shield_cooldown_timer = sim.shield_cooldown_timer
				shield_icon.modulate = Color(0.5, 0.5, 0.5, 1.0)
			elif sim.shield_active:
				shield_icon.modulate = Color(1.0, 1.0, 1.0, 1.0)
			else:
				shield_icon.modulate = Color(1.0, 1.0, 1.0, 0.5)
		else:
			shield_icon.visible = false

	_update_upgrade_tooltip(delta)

func _update_upgrade_tooltip(delta: float) -> void:
	if not (sim.status == "playing" or in_countdown):
		_hide_tooltip()
		return

	var base_x = 720.0 - 30.0 - 4 * 40.0
	var icon_size = 28.0
	var spacing = 40.0
	var hover_index = -1

	for i in range(upgrade_icon_types.size()):
		var center = Vector2(base_x - i * spacing, 30.0 + icon_size / 2.0)
		var half_size = icon_size / 2.0
		var rect = Rect2(center.x - half_size, center.y - half_size, icon_size, icon_size)
		if rect.has_point(mouse_position):
			hover_index = i
			break

	if hover_index >= 0:
		if hovered_upgrade_index != hover_index:
			hovered_upgrade_index = hover_index
			tooltip_timer = 0.0
		tooltip_timer += delta
		if tooltip_timer >= 0.3:
			_show_tooltip(hover_index)
	else:
		if hovered_upgrade_index >= 0:
			hovered_upgrade_index = -1
			tooltip_timer = 0.0
		_hide_tooltip()

func _show_tooltip(index: int) -> void:
	if index < 0 or index >= upgrade_icon_types.size():
		return
	var data = upgrade_icon_types[index]
	var type_id = data["id"]
	var name = data["name"]
	var level = sim.upgrades.get(type_id, 0)
	if level == 0:
		return

	if tooltip_label and tooltip_label.is_inside_tree():
		tooltip_label.queue_free()

	var base_x = 720.0 - 30.0 - 4 * 40.0
	var icon_size = 28.0
	var spacing = 40.0
	var center = Vector2(base_x - index * spacing, 30.0 + icon_size / 2.0)

	tooltip_label = Label.new()
	tooltip_label.text = name + " (Stufe " + str(level) + ")"
	tooltip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tooltip_label.add_theme_font_size_override("font_size", 24)
	tooltip_label.add_theme_color_override("font_color", Color.WHITE)
	tooltip_label.add_theme_color_override("font_outline_color", Color.BLACK)
	tooltip_label.add_theme_constant_override("outline_size", 4)
	tooltip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	
	var text_size = tooltip_label.get_font().get_string_size(tooltip_label.text, tooltip_label.get_theme_font_size("font_size"))
	tooltip_label.custom_minimum_size = text_size + Vector2(16, 8)
	
	var pos_x = center.x - tooltip_label.custom_minimum_size.x / 2.0
	var pos_y = center.y - icon_size / 2.0 - tooltip_label.custom_minimum_size.y - 8.0
	pos_x = clamp(pos_x, 8.0, 720.0 - tooltip_label.custom_minimum_size.x - 8.0)
	pos_y = max(pos_y, 8.0)
	
	tooltip_label.position = Vector2(pos_x, pos_y)
	tooltip_label.z_index = 200
	
	if game_hud and game_hud.is_inside_tree():
		game_hud.add_child(tooltip_label)

func _hide_tooltip() -> void:
	if tooltip_label and tooltip_label.is_inside_tree():
		tooltip_label.queue_free()
		tooltip_label = null



func clear_screen() -> void:
	if current_screen:
		current_screen.queue_free()
		current_screen = null
	if game_hud and game_hud.is_inside_tree():
		game_hud.queue_free()
		game_hud = null
	_hide_boss_warning_label()
	_hide_tooltip()
	score_label = null
	life_sprites.clear()
	life_hit_timers.clear()
	shield_icon = null
	shield_cooldown_timer = 0.0
	upgrade_icon_types.clear()
	wave_progress_bar = null
	hovered_upgrade_index = -1
	tooltip_timer = 0.0

func show_start_screen() -> void:
	clear_screen()
	var screen = Ui.screen(self, "Meteor-Sturm")
	screen.name = "StartScreen"
	current_screen = screen

	Ui.label(screen, "METEOR-STURM", Vector2(360, 150), 64).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint_label = Label.new()
	hint_label.text = "Ziehen zum Steuern,\nSchiff schießt automatisch"
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_size_override("font_size", 28)
	hint_label.add_theme_color_override("font_outline_color", Color.BLACK)
	hint_label.add_theme_constant_override("outline_size", 6)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	screen.add_child(hint_label)
	var start_btn = Ui.menu_button(screen, "Start", "green")
	start_btn.pressed.connect(_start_game.bind())
	start_btn.pressed.connect(func(): Sfx.play(self, "back"))
	Ui.label(screen, "Highscore: " + str(highscore), Vector2(360, 1100), 36).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _start_game() -> void:
	Sfx.play(self, "click")
	clear_screen()
	_new_game()
	show_game_hud()
	show_countdown_overlay()

func _new_game() -> void:
	var config = _load_config()
	sim = Sim.new(config, false)
	sim.status = "menu"

func show_countdown_overlay() -> void:
	var layer = CanvasLayer.new()
	layer.layer = 10
	layer.name = "CountdownOverlay"
	add_child(layer)

	countdown_label = Label.new()
	countdown_label.text = "3"
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	countdown_label.position = Vector2(360, 640)
	countdown_label.add_theme_font_size_override("font_size", 60)
	countdown_label.add_theme_color_override("font_color", Color.WHITE)
	countdown_label.add_theme_color_override("font_outline_color", Color.BLACK)
	countdown_label.add_theme_constant_override("outline_size", 6)
	countdown_label.z_index = 100
	layer.add_child(countdown_label)

	countdown_sequence = ["3", "2", "1", "LOS!"]
	countdown_index = 0
	countdown_timer = 0.0
	countdown_scale = 1.0
	in_countdown = true
	sim.countdown_active = true

func _finish_countdown() -> void:
	sim.countdown_active = false
	sim.status = "playing"
	in_countdown = false
	if is_instance_valid(countdown_label):
		countdown_label.get_parent().queue_free()
	countdown_label = null

func show_game_hud() -> void:
	clear_screen()
	game_hud = Node2D.new()
	game_hud.name = "GameHUD"
	add_child(game_hud)
	current_screen = game_hud

	score_label = Ui.label(game_hud, "Punkte: 0", Vector2(24, 24), 36)

	var life_tex = textures["player"]
	if life_tex:
		for i in range(3):
			var sprite = Sprite2D.new()
			sprite.texture = life_tex
			sprite.position = Vector2(720.0 - 30.0 - i * 40.0, 30.0)
			sprite.scale = Vector2(0.3, 0.3)
			game_hud.add_child(sprite)
			life_sprites.append(sprite)
			life_hit_timers.append(0.0)

	var shield_tex = textures["shield"]
	if shield_tex:
		shield_icon = Sprite2D.new()
		shield_icon.texture = shield_tex
		shield_icon.position = Vector2(720.0 - 30.0 - 3 * 40.0, 30.0)
		shield_icon.scale = Vector2(0.15, 0.15)
		game_hud.add_child(shield_icon)
		shield_icon.visible = false

	_create_upgrade_icons()

	wave_progress_bar = Control.new()
	wave_progress_bar.name = "WaveProgressBar"
	wave_progress_bar.position = Vector2(160, 12)
	wave_progress_bar.set_custom_minimum_size(Vector2(400, 16))
	game_hud.add_child(wave_progress_bar)

	Ui.button(game_hud, "II", Rect2(672, 0, 48, 48), "grey").pressed.connect(show_pause_screen)

func _create_upgrade_icons() -> void:
	upgrade_icon_types.clear()
	var upgrade_data = [
		{"id": "player_double_shot", "icon": "powerup_bolt", "color": Color.YELLOW, "name": "Doppelschuss"},
		{"id": "player_spread", "icon": "powerup_bolt", "color": Color.CYAN, "name": "Breitenschuss"},
		{"id": "player_pierce", "icon": "powerup_bolt", "color": Color(1.0, 0.5, 0.0), "name": "Durchschlag"},
		{"id": "player_fire_rate", "icon": "powerup_bolt", "color": Color.GREEN, "name": "Schnelleres Feuer"},
		{"id": "player_magnet", "icon": "powerup_star", "color": Color.CYAN, "name": "Magnet"},
	]
	for data in upgrade_data:
		upgrade_icon_types.append(data)

func show_pause_screen() -> void:
	Sfx.play(self, "back")
	sim.status = "paused"
	clear_screen()
	var screen = Ui.screen(self, "Pause")
	screen.name = "PauseScreen"
	current_screen = screen

	var resume_btn = Ui.menu_button(screen, "Weiter", "green")
	resume_btn.pressed.connect(_resume_game)
	resume_btn.pressed.connect(func(): Sfx.play(self, "back"))

	var restart_btn = Ui.menu_button(screen, "Neu starten", "yellow")
	restart_btn.pressed.connect(_restart_game)
	restart_btn.pressed.connect(func(): Sfx.play(self, "back"))

	var mute_text = "Sound: Aus" if Sfx.muted else "Sound: Ein"
	var mute_btn = Ui.menu_button(screen, mute_text, "yellow")
	mute_btn.pressed.connect(_toggle_mute.bind(mute_btn))
	mute_btn.pressed.connect(func(): Sfx.play(self, "click"))

func _resume_game() -> void:
	sim.status = "playing"
	show_game_hud()

func _toggle_mute(btn: Button) -> void:
	Sfx.muted = not Sfx.muted
	Save.store("muted", Sfx.muted)
	btn.text = "Sound: Aus" if Sfx.muted else "Sound: Ein"

func show_upgrade_screen() -> void:
	clear_screen()
	var screen = Ui.screen(self, "Upgrade wählen")
	screen.name = "UpgradeScreen"
	current_screen = screen

	Ui.label(screen, "Upgrade wählen", Vector2(360, 150), 48).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var choices = sim.get_upgrade_choices()
	for i in range(choices.size()):
		var choice = choices[i]
		var y = 300 + i * 220
		var btn = Ui.button(screen, choice["name"], Rect2(110, y, 500, 180), "blue")
		btn.pressed.connect(sim.apply_upgrade.bind(i))
		btn.pressed.connect(func(): _on_upgrade_button_pressed(btn, choice))

		var icon_tex = textures.get(choice["icon"])
		if icon_tex:
			var icon = Sprite2D.new()
			icon.texture = icon_tex
			icon.position = Vector2(50, 90)
			icon.scale = Vector2(2.0, 2.0)
			btn.add_child(icon)

		Ui.label(btn, choice["desc"], Vector2(120, 90), 24).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

func _on_upgrade_button_pressed(btn: Button, choice: Dictionary) -> void:
	var tween = btn.create_tween()
	tween.tween_property(btn, "scale", Vector2(1.05, 1.05), 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	
	var icon_color = _get_upgrade_icon_color(choice["icon"])
	Fx.burst(self, Vector2(btn.position.x + 250, btn.position.y + 90), icon_color, 8)
	
	Sfx.play(self, "powerup")

func _get_upgrade_icon_color(icon_name: String) -> Color:
	match icon_name:
		"powerup_bolt":
			return Color.YELLOW
		"powerup_shield":
			return Color.CYAN
		"powerup_star":
			return Color(1.0, 0.8, 0.0)
	return Color.WHITE

func show_end_screen(is_win: bool) -> void:
	clear_screen()
	var title = "Gewonnen!" if is_win else "Verloren!"
	var btn_color = "green" if is_win else "red"
	var screen = Ui.screen(self, "")
	screen.name = "EndScreen"
	current_screen = screen

	Ui.label(screen, title, Vector2(360, 100), 72).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.label(screen, "Punkte: " + str(sim.score), Vector2(360, 200), 48).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hs = max(highscore, sim.score) if is_win else highscore
	Ui.label(screen, "Rekord: " + str(hs), Vector2(360, 270), 36).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var minutes = int(sim.game_time) / 60
	var seconds = int(sim.game_time) % 60
	var time_str = str(minutes) + ":" + str(seconds).pad_zeros(2)
	Ui.label(screen, "Zeit: " + time_str, Vector2(360, 330), 36).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.label(screen, "Upgrades: " + str(sim.upgrades_taken), Vector2(360, 380), 36).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.label(screen, "Kristalle: " + str(sim.crystals_collected), Vector2(360, 430), 36).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var restart_btn = Ui.menu_button(screen, "Neu starten", btn_color)
	restart_btn.pressed.connect(_restart_game)
	restart_btn.pressed.connect(func(): Sfx.play(self, "back"))

	if sim.score > highscore:
		highscore = sim.score
		Save.store("highscore", highscore)

func _restart_game() -> void:
	_new_game()
	sim.status = "playing"

func _cleanup() -> void:
	for child in get_children():
		if child != current_screen:
			child.queue_free()
	if current_screen:
		current_screen.queue_free()
		current_screen = null
	textures.clear()
	star_layers.clear()
	life_sprites.clear()
	score_label = null
	game_hud = null

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_cleanup()
		get_tree().quit()