extends Node3D

const Models = preload("res://kit/models.gd")
const World = preload("res://kit/world.gd")
const Level = preload("res://kit/level.gd")
const Rig = preload("res://kit/rig.gd")
const Input3D: Script = preload("res://scripts/input3d.gd")
const HUD = preload("res://kit/hud.gd")
const Minimap = preload("res://kit/minimap.gd")
const Actors = preload("res://kit/actors.gd")
const FX3D = preload("res://kit/fx3d.gd")
const Sfx = preload("res://kit/sfx.gd")
const Save = preload("res://kit/save.gd")
const Ui = preload("res://kit/ui.gd")
const Settings = preload("res://kit/settings.gd")
const Menu = preload("res://kit/menu.gd")
const Perks = preload("res://kit/perks.gd")

var sim: Sim
var config: Dictionary
var rig: Rig
var input: Input3D
var hud: HUD
var minimap: Minimap
var enemy_nodes: Dictionary = {}
var music_player: AudioStreamPlayer
var _clock: float = 0.0
var _hint_timer: float = 0.0
var _showing_hint: bool = true
var _paused: bool = false
var _level_root: Node3D
var _settings: Object
var _level_index: int = 0
var _pause_column: VBoxContainer
var _end_column: VBoxContainer
var _active_particles: int = 0
var _vignette: ColorRect
var _low_health_warning: bool = false
var _low_health_timer: float = 0.0
var _hit_marker: TextureRect
var _hit_marker_timer: float = 0.0
const MAX_PARTICLES := 30
const HIT_MARKER_DURATION := 0.5

func _ready() -> void:
    randomize()
    var config_text = FileAccess.get_file_as_string("res://data/balance.json")
    config = JSON.parse_string(config_text)
    
    _level_root = Node3D.new()
    add_child(_level_root)
    
    rig = Rig.new()
    add_child(rig)
    rig.set_hero(Actors.make_hero())
    rig.set_viewmodel(Models.make("shooter/blaster", 0.45))
    
    input = Input3D.new(self, ["fire", "jump", "cam"], [KEY_SPACE], [], 15.0, 80.0)
    
    hud = HUD.new()
    add_child(hud)
    hud.add_bar("hp", Rect2(24, 24, 320, 26), Color("#58c46a"))
    hud.add_bar("boss", Rect2(24, 56, 320, 20), Color("#d040ff"))
    hud.add_text("boss_name", Vector2(24, 52), 20)
    hud.add_text("wave", Vector2(24, 80), 28)
    hud.add_text("kills", Vector2(24, 110), 28)
    hud.add_text("accuracy", Vector2(24, 140), 28)
    hud.add_text("perks", Vector2(24, 170), 24)
    hud.add_text("combo", Vector2(24, 200), 24)
    hud.add_pause(_pause)
    hud.add_hint("Stick: Bewegen  |  Wischen: Zielen  |  Tippen: Schiessen  |  V: Kamera")
    hud.crosshair(true)
    
    _vignette = ColorRect.new()
    _vignette.color = Color(1.0, 0.0, 0.0, 0.0)
    _vignette.anchors_preset = Control.PRESET_FULL_RECT
    _vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_vignette)
    
    _hit_marker = TextureRect.new()
    _hit_marker.texture = _make_arrow_texture()
    _hit_marker.custom_minimum_size = Vector2(48, 48)
    _hit_marker.set_anchors_preset(Control.PRESET_CENTER)
    _hit_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _hit_marker.modulate = Color(1.0, 0.2, 0.2, 0.0)
    add_child(_hit_marker)
    
    minimap = Minimap.new(config.arena_half)
    add_child(minimap)
    minimap.custom_minimum_size = Vector2(180, 180)
    minimap.size = Vector2(180, 180)
    minimap.position = Vector2(1080, 100)
    
    music_player = AudioStreamPlayer.new()
    if ResourceLoader.exists("res://assets/music/prisma.ogg"):
        var music_stream = load("res://assets/music/prisma.ogg")
        music_player.stream = music_stream
        music_player.loop = true
        music_player.volume_db = Settings.value("master") * -20.0
        add_child(music_player)
    else:
        music_player.queue_free()
        music_player = null
    
    _settings = Settings.new()
    _show_start()

func _process(delta: float) -> void:
    _clock += delta
    
    if _showing_hint:
        _hint_timer += delta
        if _hint_timer >= 30.0:
            hud.add_hint("")
            _showing_hint = false
    
    if _hit_marker_timer > 0.0:
        _hit_marker_timer -= delta
        var alpha = clamp(_hit_marker_timer / HIT_MARKER_DURATION, 0.0, 1.0)
        _hit_marker.modulate = Color(1.0, 0.2, 0.2, alpha)
        if _hit_marker_timer <= 0.0:
            _hit_marker.modulate = Color(1.0, 0.2, 0.2, 0.0)
    
    if _paused or not sim or sim.status != "playing":
        if not _paused and sim and sim.perk_choices.size() > 0:
            _show_perk_menu()
        elif not _paused and sim and (sim.status == "won" or sim.status == "lost"):
            _show_end("Gewonnen!" if sim.status == "won" else "Verloren")
        return
    
    var move = input.move
    var look = input.take_look()
    var fire = input.fire
    var sprint = input.sprint
    var pause_pressed = input.pause_pressed
    var cam_pressed = input.cam_pressed
    
    if pause_pressed:
        _pause()
        return
    
    if cam_pressed:
        rig.toggle()
    
    sim.set_input(move, sim.yaw + look.x, fire, sprint)
    if fire:
        sim.shoot()
    
    sim.step(delta)
    
    _sync_enemies()
    _sync_player()
    _sync_hud()
    _sync_minimap()
    _play_events()

func _sync_enemies() -> void:
    var alive_ids = []
    for enemy in sim.enemies:
        alive_ids.append(enemy.id)
        var node = enemy_nodes.get(enemy.id)
        if not node:
            node = _make_enemy(enemy)
            enemy_nodes[enemy.id] = node
            _level_root.add_child(node)
        
        var target_pos = Vector3(enemy.pos.x, enemy.type.height * 0.5, enemy.pos.y)
        node.global_position = target_pos
        
        var pulse = 1.0 + sin(_clock * 8.0 + enemy.id) * 0.08
        node.scale = Vector3(pulse, pulse, pulse)
        
        if enemy.type.get("boss", false):
            hud.set_bar("boss", enemy.hp / enemy.type.hp)
            hud.set_text("boss_name", enemy.type.name)
    
    var to_remove = []
    for id in enemy_nodes:
        if id not in alive_ids:
            to_remove.append(id)
    for id in to_remove:
        var node = enemy_nodes[id]
        var tween = node.create_tween()
        tween.tween_property(node, "modulate:a", 0.0, 0.25)
        tween.tween_callback(Callable(self, "_on_enemy_faded").bind(id))

func _make_enemy(enemy: Dictionary) -> Node3D:
    var model_path = enemy.type.model
    var height = enemy.type.height
    var node: Node3D
    
    var name = model_path.replace("custom/", "")
    if model_path.begins_with("custom/"):
        node = Models.make(name, height)
    else:
        node = Models.make(model_path, height)
    
    if not node or node.get_class() == "Node3D" and node.get_child_count() == 0:
        push_error("FORMA-FEHLER: ", model_path)
        node = Actors.make_enemy(height)
    else:
        Models.tint(node, Color(enemy.type.color[0], enemy.type.color[1], enemy.type.color[2]))
    
    if enemy.type.fly:
        node.position.y = height * 0.5
    
    return node

func _sync_player() -> void:
    rig.update(sim.player_pos, sim.yaw, 0.016, 1.0)

func _sync_hud() -> void:
    hud.set_bar("hp", sim.hp / sim.stats.hp_max)
    hud.set_text("wave", "Welle: %d" % sim.wave)
    hud.set_text("kills", "Abschüsse: %d / %d" % [sim.score, config.kills_to_win])
    var acc = 0.0
    if sim.shots_fired > 0:
        acc = (sim.score / sim.shots_fired) * 100.0
    hud.set_text("accuracy", "Trefferquote: %.0f%%" % acc)
    
    var perk_names = sim.stats.active_perks
    if perk_names.size() > 0:
        hud.set_text("perks", "Aktiv: " + ", ".join(perk_names))
    else:
        hud.set_text("perks", "")
    
    if sim.combo_count >= 2:
        hud.set_text("combo", "Combo x%d" % sim.combo_count)
    else:
        hud.set_text("combo", "")
    
    var hp_ratio = sim.hp / sim.stats.hp_max
    if hp_ratio < 0.3 and sim.status == "playing":
        if not _low_health_warning:
            _low_health_warning = true
            _start_low_health_pulse()
        _low_health_timer += 0.016
        if _low_health_timer >= 1.0:
            _low_health_timer = 0.0
            Sfx.play(self, "drop", -10)
    else:
        if _low_health_warning:
            _low_health_warning = false
            _stop_low_health_pulse()

func _sync_minimap() -> void:
    var dots = []
    for enemy in sim.enemies:
        var col = Color.RED
        if enemy.type.get("boss", false):
            col = Color.PURPLE
        dots.append({"pos": Vector2(enemy.pos.x, enemy.pos.y), "color": col})
    minimap.set_data(sim.player_pos, sim.yaw, sim.walls, dots)

func _play_events() -> void:
    for event in sim.events:
        match event.t:
            "shot":
                FX3D.tracer(self, event.from, event.to, Color.CYAN)
                rig.kick(0.08)
                _animate_viewmodel_kick()
                Sfx.play(self, "blaster", -6)
            "hit":
                _burst_limited(event.pos, Color(event.type[0], event.type[1], event.type[2]) if event.type else Color.YELLOW, 8)
                FX3D.float_text(self, event.pos + Vector3(0, 1, 0), "%d" % event.dmg, Color.YELLOW)
                Sfx.play(self, "enemy_hurt", -5)
            "kill":
                if event.type == "Prismatiker":
                    rig.shake(0.4)
                    Engine.time_scale = 0.2
                    get_tree().create_timer(0.6).timeout.connect(_on_boss_death_end)
                    _explosion_limited(event.pos, Color.WHITE, 60)
                    FX3D.ring(self, Vector3(event.pos.x, 0.05, event.pos.z), Color.WHITE, 8.0)
                    hud.toast("PRISMATIKER BESIEGT!", 3.0)
                    hud.set_text("boss_name", "")
                    Sfx.play(self, "lose", 0)
                else:
                    var scale = 1.0
                    var volume = -4
                    var exp_amount = 20
                    if not sim.first_kill_done:
                        scale = 2.0
                        volume = 0
                        exp_amount = 30
                    _explosion_limited(event.pos, Color("#ff8a3d"), exp_amount)
                    rig.shake(0.15 if scale > 1.0 else 0.08)
                    Sfx.play(self, "enemy_destroy", volume)
            "hurt":
                hud.hurt()
                _animate_vignette()
                rig.shake(0.05)
                Sfx.play(self, "drop", -3)
                if event.enemy_pos:
                    _show_hit_marker(event.enemy_pos)
            "wave":
                hud.toast("Welle %d!" % event.n, 2.0)
                FX3D.ring(self, Vector3(sim.player_pos.x, 0.1, sim.player_pos.y), Color.GOLD, 5.0)
                Sfx.play(self, "powerup", -5)
            "perk":
                hud.toast(event.name, 2.0)
                FX3D.ring(self, Vector3(sim.player_pos.x, 0.1, sim.player_pos.y), Color.CYAN, 3.0)
                Sfx.play(self, "confirm", -6)
            "combo":
                if event.count >= 3:
                    hud.toast("Combo x%d!" % event.count, 1.5)
                    FX3D.ring(self, Vector3(sim.player_pos.x, 0.1, sim.player_pos.y), Color.CYAN, 4.0)
                    Sfx.play(self, "powerup", -8)
            "first_kill":
                rig.shake(0.15)
                _explosion_limited(event.pos, Color("#ff8a3d"), 30)
                Sfx.play(self, "enemy_destroy", 0)
            "boss":
                rig.shake(0.3)
                _explosion_limited(event.pos, Color.WHITE, 30)
                Engine.time_scale = 0.3
                get_tree().create_timer(0.5).timeout.connect(_on_boss_intro_end)
                hud.toast("BOSS: %s" % event.name, 3.0)
                Sfx.play(self, "break", -2)
            "level_complete":
                hud.toast("Level abgeschlossen!", 2.0)
                Sfx.play(self, "confirm", -6)
            "spawn_soon":
                var color = Color.WHITE
                if event.color:
                    color = Color(event.color[0], event.color[1], event.color[2])
                FX3D.ring(self, event.pos, color, 2.0)
                Sfx.play(self, "pluck", -8)
     
    sim.events.clear()

func _animate_viewmodel_kick() -> void:
    var vm = rig._viewmodel
    if not vm:
        return
    var tween = vm.create_tween()
    tween.tween_property(vm, "position:z", vm.position.z - 0.05, 0.025).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    tween.tween_property(vm, "position:z", vm.position.z, 0.025).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _start_game(level_index: int = 0) -> void:
    _level_root.queue_free()
    _level_root = Node3D.new()
    add_child(_level_root)
    
    _level_index = level_index
    sim = Sim.new(config)
    sim.setup_level(config.levels[level_index])
    
    var level_tag = config.levels[level_index].world_tag
    var overrides = {"sun_energy": 1.3, "ambient": 0.5, "ground_color": Color("#1a1a2e")} if level_tag == "tag" else {"sun_energy": 1.0, "ambient": 0.4, "ground_color": Color("#1a1a2e")}
    World.build(self, level_tag, overrides)
    Level.build(self, config.levels[level_index])
    _scatter_props(level_index)
    
    rig.set_hero(Actors.make_hero())
    rig.set_viewmodel(Models.make("shooter/blaster", 0.45))
    
    enemy_nodes.clear()
    hud.set_bar("hp", sim.hp / sim.stats.hp_max)
    hud.set_bar("boss", 0.0)
    hud.set_text("boss_name", "")
    hud.set_text("wave", "Welle: 1")
    hud.set_text("kills", "Abschüsse: 0 / 40")
    hud.set_text("accuracy", "Trefferquote: 0%")
    hud.set_text("perks", "")
    hud.set_text("combo", "")
    
    _clock = 0.0
    _hint_timer = 0.0
    _showing_hint = true
    _active_particles = 0
    _low_health_warning = false
    _low_health_timer = 0.0
    _stop_low_health_pulse()
    hud.add_hint("Stick: Bewegen  |  Wischen: Zielen  |  Tippen: Schiessen  |  V: Kamera (1./3. Person)")
    
    if music_player:
        music_player.play()

func _scatter_props(level_index: int) -> void:
    var rng = RandomNumberGenerator.new()
    rng.seed = 7 if level_index == 0 else 13
    
    var level_cfg = config.levels[level_index]
    var arena_half = level_cfg.arena_half
    
    if level_index == 0:
        _scatter_multimesh("shooter/grass", 15, arena_half, rng, 0.0, 0.8, 1.2)
        _scatter_multimesh("plattformer/grass-small", 15, arena_half, rng, 0.0, 0.8, 1.2)
    else:
        _scatter_multimesh("stadt/grass-trees", 10, arena_half, rng, 0.0, 0.8, 1.5)
        _scatter_multimesh("shooter/cloud", 10, arena_half, rng, 3.0, 6.0, 0.8, 1.5)

func _scatter_multimesh(model_path: String, count: int, arena_half: float, rng: RandomNumberGenerator, y_min: float = 0.0, y_max: float = 0.0, scale_min: float = 0.8, scale_max: float = 1.2) -> void:
    var inst = Models.make(model_path, 1.0)
    var mesh_instance: MeshInstance3D = null
    for child in inst.get_children():
        if child is MeshInstance3D:
            mesh_instance = child
            break
    if not mesh_instance or not mesh_instance.mesh:
        return
    var base_mesh = mesh_instance.mesh
    
    var multimesh = MultiMesh.new()
    multimesh.mesh = base_mesh
    multimesh.instance_count = count
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.color_format = 0
    multimesh.use_colors = false
    
    var multimesh_instance = MultiMeshInstance3D.new()
    multimesh_instance.multimesh = multimesh
    _level_root.add_child(multimesh_instance)
    
    for i in range(count):
        var x = rng.randi_range(-int(arena_half) + 2, int(arena_half) - 2)
        var z = rng.randi_range(-int(arena_half) + 2, int(arena_half) - 2)
        var y = y_min
        if y_max > y_min:
            y = rng.randf_range(y_min, y_max)
        var ry = rng.randi_range(0, 360)
        var s = rng.randf_range(scale_min, scale_max)
        
        var transform = Transform3D()
        transform.basis = Basis().rotated(Vector3.UP, deg_to_rad(ry))
        transform.origin = Vector3(x, y, z)
        transform.basis = transform.basis.scaled(Vector3(s, s, s))
        
        multimesh.set_instance_transform(i, transform)

func _burst_limited(pos: Vector3, color: Color, amount: int = 8) -> void:
    var allowed = min(amount, MAX_PARTICLES - _active_particles)
    if allowed <= 0:
        return
    _active_particles += allowed
    FX3D.burst(self, pos, color, allowed)
    get_tree().create_timer(1.0).timeout.connect(_on_particles_freed.bind(allowed))

func _explosion_limited(pos: Vector3, color: Color, amount: int = 30) -> void:
    var allowed = min(amount, MAX_PARTICLES - _active_particles)
    if allowed <= 0:
        return
    _active_particles += allowed
    FX3D.burst(self, pos, color, allowed)
    FX3D.ring(self, Vector3(pos.x, 0.05, pos.z), color, 3.0)
    var light = OmniLight3D.new()
    light.position = pos
    light.light_color = color
    light.light_energy = 4.0
    light.omni_range = 8.0
    add_child(light)
    var tween = light.create_tween()
    tween.tween_property(light, "light_energy", 0.0, 0.3)
    tween.tween_callback(light.queue_free)
    get_tree().create_timer(1.0).timeout.connect(_on_particles_freed.bind(allowed))

func _on_particles_freed(count: int) -> void:
    _active_particles = max(0, _active_particles - count)

func _on_enemy_faded(id: int) -> void:
    var node = enemy_nodes.get(id)
    if node:
        node.queue_free()
    enemy_nodes.erase(id)

func _on_boss_intro_end() -> void:
    Engine.time_scale = 1.0

func _on_boss_death_end() -> void:
    Engine.time_scale = 1.0

func _animate_vignette() -> void:
    var tween = _vignette.create_tween()
    tween.tween_property(_vignette, "modulate:a", 0.4, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    tween.tween_property(_vignette, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _show_hit_marker(enemy_pos: Vector3) -> void:
    var dir_2d = Vector2(enemy_pos.x - sim.player_pos.x, enemy_pos.z - sim.player_pos.y).normalized()
    var angle = atan2(dir_2d.x, -dir_2d.y)
    _hit_marker.rotation = angle
    var margin = 180.0
    var center = get_viewport().get_visible_rect().size * 0.5
    var offset = Vector2(-sin(angle), -cos(angle)) * (center - Vector2(margin, margin))
    _hit_marker.position = center + offset
    _hit_marker_timer = HIT_MARKER_DURATION
    _hit_marker.modulate = Color(1.0, 0.2, 0.2, 1.0)

func _make_arrow_texture() -> Texture2D:
    var img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
    var center = Vector2(32, 32)
    var color = Color(1.0, 0.2, 0.2, 1.0)
    for x in range(64):
        for y in range(64):
            var v = Vector2(x, y) - center
            var dist = v.length()
            var a = atan2(v.x, -v.y)
            var arrow_width = 12.0
            var arrow_length = 28.0
            if dist < arrow_length and abs(v.rotated(-a).x) < arrow_width * (1.0 - dist / arrow_length):
                img.set_pixel(x, y, color)
    var tex = ImageTexture.create_from_image(img)
    return tex

func _start_low_health_pulse() -> void:
    _vignette.modulate = Color(1.0, 0.0, 0.0, 0.0)
    var tween = _vignette.create_tween()
    tween.set_loops()
    tween.tween_property(_vignette, "modulate:a", 0.3, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    tween.tween_property(_vignette, "modulate:a", 0.1, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _stop_low_health_pulse() -> void:
    var tween = _vignette.create_tween()
    tween.tween_property(_vignette, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _show_start() -> void:
    _paused = true
    hud.visible = false
    minimap.visible = false
    var best = Save.read("best", 0)
    var lines = [
        "Arena-Shooter: Überlebe Wellen von Gegnern",
        "Erreiche 40 Abschüsse für den Sieg",
        "Bestwert: %d Abschüsse" % best
    ]
    Ui.info_screen(self, "PRISMA ARENA", lines, "Start", _on_start_pressed)
    hud.add_hint("Stick: Bewegen  |  Wischen: Zielen  |  Tippen: Schiessen  |  V: Kamera (1./3. Person)")

func _on_start_pressed() -> void:
    _paused = false
    hud.visible = true
    minimap.visible = true
    _start_game(0)

func _pause() -> void:
    _paused = true
    _pause_column = Ui.screen(self, "Pause")
    Ui.menu_button(_pause_column, "Weiter", "green").pressed.connect(_on_resume)
    Ui.menu_button(_pause_column, "Neu starten", "yellow").pressed.connect(_on_restart)
    Ui.menu_button(_pause_column, "Hauptmenü", "grey").pressed.connect(_on_main_menu)
    Ui.menu_button(_pause_column, "Ton: %s" % ("Ein" if not Sfx.muted else "Aus"), "grey").pressed.connect(_on_toggle_mute)
    Ui.menu_button(_pause_column, "Einstellungen", "grey").pressed.connect(_on_settings)
    var hint = Ui.label(_pause_column, "Entwicklermenü: F1", Vector2.ZERO, 20)
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.add_theme_color_override("font_color", Color("#888888"))

func _on_resume() -> void:
    if _pause_column:
        _pause_column.get_meta("screen").queue_free()
        _pause_column = null
    _paused = false

func _on_restart() -> void:
    if _pause_column:
        _pause_column.get_meta("screen").queue_free()
        _pause_column = null
    if _end_column:
        _end_column.get_meta("screen").queue_free()
        _end_column = null
    _paused = false
    hud.visible = true
    minimap.visible = true
    _start_game(1 if _level_index == 0 else 0)

func _on_main_menu() -> void:
    if _pause_column:
        _pause_column.get_meta("screen").queue_free()
        _pause_column = null
    if _end_column:
        _end_column.get_meta("screen").queue_free()
        _end_column = null
    sim = null
    if music_player:
        music_player.stop()
    _show_start()

func _on_toggle_mute() -> void:
    Sfx.muted = not Sfx.muted
    if music_player:
        music_player.volume_db = Settings.value("master") * -20.0 if not Sfx.muted else -80.0
    _pause()

func _on_settings() -> void:
    if _pause_column:
        _pause_column.get_meta("screen").queue_free()
        _pause_column = null
    Menu.settings_screen(self)


func _show_perk_menu() -> void:
    _paused = true
    var column = Ui.screen(self, "Verbesserung wählen")
    for i in range(sim.perk_choices.size()):
        var perk = sim.perk_choices[i]
        _make_perk_card(column, perk, i)
    _make_perk_card(column, {"name": "Abbrechen", "text": "Keine Verbesserung wählen", "id": "cancel"}, -1, "grey")

func _make_perk_card(column: VBoxContainer, perk: Dictionary, index: int, color := "blue") -> void:
    var card = Ui.button(column, "", Rect2(0, 0, 500, 120), color)
    card.mouse_filter = Control.MOUSE_FILTER_PASS
    
    var perk_color = Color("#888888")
    if index >= 0 and perk.has("id"):
        match perk.id:
            "dmg": perk_color = Color("#ff6b35")
            "fir": perk_color = Color("#ffcc00")
            "spd": perk_color = Color("#58c46a")
            "hp": perk_color = Color("#40a0ff")
            "rng": perk_color = Color("#00ffe1")
    
    var color_strip = ColorRect.new()
    color_strip.color = perk_color
    color_strip.custom_minimum_size = Vector2(8, 120)
    color_strip.position = Vector2(0, 0)
    color_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
    card.add_child(color_strip)
    
    var label_name = Label.new()
    label_name.text = perk.name
    label_name.add_theme_font_size_override("font_size", 28)
    label_name.add_theme_color_override("font_color", Color("#10202c"))
    label_name.add_theme_color_override("font_outline_color", Color.BLACK)
    label_name.add_theme_constant_override("outline_size", 4)
    label_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    label_name.vertical_alignment = VERTICAL_ALIGNMENT_TOP
    label_name.custom_minimum_size = Vector2(460, 40)
    card.add_child(label_name)
    label_name.position = Vector2(20, 12)
    
    var label_desc = Label.new()
    label_desc.text = perk.text
    label_desc.add_theme_font_size_override("font_size", 20)
    label_desc.add_theme_color_override("font_color", Color("#304050"))
    label_desc.add_theme_color_override("font_outline_color", Color.BLACK)
    label_desc.add_theme_constant_override("outline_size", 2)
    label_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    label_desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
    label_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label_desc.custom_minimum_size = Vector2(460, 60)
    card.add_child(label_desc)
    label_desc.position = Vector2(20, 56)
    
    if index >= 0:
        card.pressed.connect(Callable(self, "_on_perk_chosen").bind(index))
    else:
        card.pressed.connect(_on_resume)

func _on_perk_chosen(index: int) -> void:
    sim.choose_perk(index)
    _paused = false

func _show_end(title: String) -> void:
    _paused = true
    hud.visible = false
    minimap.visible = false
    if music_player:
        music_player.stop()
    
    var best = Save.read("best", 0)
    if sim.status == "won" and sim.score > best:
        Save.store("best", sim.score)
        best = sim.score
    
    var minutes = int(sim.time) / 60
    var seconds = int(sim.time) % 60
    var acc = 0.0
    if sim.shots_fired > 0:
        acc = (sim.score / sim.shots_fired) * 100.0
    
    var lines = [
        "Abschüsse: %d / %d" % [sim.score, config.kills_to_win],
        "Welle: %d" % sim.wave,
        "Zeit: %02d:%02d" % [minutes, seconds],
        "Trefferquote: %.0f%%" % acc,
        "Bestwert: %d" % best
    ]
    
    _end_column = Ui.screen(self, title)
    for line in lines:
        Ui.label(_end_column, line, Vector2.ZERO, 28).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    
    if sim.status == "won" and _level_index == 0:
        var continue_btn = Ui.menu_button(_end_column, "Weiter zur Kathedrale", "green")
        continue_btn.pressed.connect(func(): _on_continue_to_level(1))
    
    var btn = Ui.menu_button(_end_column, "Neu starten", "green")
    btn.name = "RestartButton"
    btn.pressed.connect(_on_restart)

func _on_continue_to_level(level_index: int) -> void:
    if _end_column:
        _end_column.get_meta("screen").queue_free()
        _end_column = null
    _paused = false
    hud.visible = true
    minimap.visible = true
    _start_game(level_index)