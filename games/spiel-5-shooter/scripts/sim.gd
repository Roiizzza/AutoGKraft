extends RefCounted
class_name Sim

const Spawner = preload("res://kit/spawner.gd")
const Nav = preload("res://kit/nav.gd")
const Collide = preload("res://kit/collide.gd")
const Steer = preload("res://kit/steer.gd")
const Perks = preload("res://kit/perks.gd")

var config: Dictionary
var player_pos: Vector2
var yaw: float
var hp: float
var stats: Dictionary
var wave: int
var enemies: Array[Dictionary]
var perk_choices: Array
var events: Array[Dictionary]
var score: int
var status: String
var time: float
var first_kill_done: bool
var shots_fired: int
var combo_count: int
var combo_timer: float
var _spawner: Object
var _nav: Object
var _rng: RandomNumberGenerator
var _next_enemy_id: int
var _enemy_hit_cooldown: float
var _level_index: int
var _kills_this_wave: int
var _boss_spawned: bool
var _pending_spawns: Array[Dictionary]
var walls: Array
var arena_half: float
var spawns: Array
var level_config: Dictionary

func _init(global_cfg: Dictionary):
    config = global_cfg
    _rng = RandomNumberGenerator.new()
    _rng.seed = global_cfg.get("seed", 12345)
    var level0 = config.levels[0]
    _spawner = Spawner.new(_rng.seed, config.spawn_interval, config.spawn_interval_min, 0.95)
    _nav = Nav.new(level0.arena_half, 1.0, level0.walls, 0.5)
    walls = level0.walls
    arena_half = level0.arena_half
    spawns = _convert_spawns(level0.spawns)
    level_config = level0
    _reset()

func setup_level(level_cfg: Dictionary) -> void:
    _spawner = Spawner.new(_rng.seed, config.spawn_interval, config.spawn_interval_min, 0.95)
    _nav = Nav.new(level_cfg.arena_half, 1.0, level_cfg.walls, 0.5)
    walls = level_cfg.walls
    arena_half = level_cfg.arena_half
    spawns = _convert_spawns(level_cfg.spawns)
    player_pos = Vector2(level_cfg.player_start.x, level_cfg.player_start.z)
    level_config = level_cfg
    _kills_this_wave = 0

func _reset():
    yaw = 0.0
    hp = config.player_hp_max
    stats = {
        "damage": config.damage,
        "fire_interval": config.fire_interval,
        "player_speed": config.player_speed,
        "hp_max": config.player_hp_max,
        "range": config.player_range,
        "active_perks": []
    }
    wave = 1
    enemies = []
    perk_choices = []
    events = []
    score = 0
    status = "playing"
    time = 0.0
    first_kill_done = false
    shots_fired = 0
    combo_count = 0
    combo_timer = 0.0
    _next_enemy_id = 1
    _enemy_hit_cooldown = 0.0
    _level_index = 0
    _kills_this_wave = 0
    _boss_spawned = false
    _pending_spawns = []

func step(delta: float) -> void:
    if status != "playing":
        return
    
    time += delta
    _enemy_hit_cooldown = max(0.0, _enemy_hit_cooldown - delta)
    
    if combo_timer > 0.0:
        combo_timer -= delta
        if combo_timer <= 0.0:
            combo_count = 0
    
    _move_player(delta)
    _shoot()
    _spawn_enemies(delta)
    _move_enemies(delta)
    _enemy_attack()
    _check_wave_progress()
    _check_win_loss()

func _move_player(delta: float) -> void:
    var input_dir = Vector2.ZERO
    # Input is set externally via move property
    # This is a placeholder - actual input comes from main.gd
    pass

func set_input(move: Vector2, new_yaw: float, fire: bool, sprint: bool) -> void:
    if status != "playing":
        return
    var speed = stats.player_speed
    if sprint:
        speed *= 1.3
    player_pos += move * speed * 0.016
    player_pos = Collide.push_out(player_pos, 0.5, walls, arena_half)
    yaw = new_yaw

func _shoot() -> void:
    # Shooting is triggered by main.gd via fire input
    pass

func shoot() -> void:
    if status != "playing":
        return
    shots_fired += 1
    var forward = Vector2(-sin(yaw), -cos(yaw))
    var origin = player_pos
    var circles = []
    for enemy in enemies:
        circles.append({"pos": enemy.pos, "radius": enemy.type.radius})
    var result = Collide.ray_cast(origin, forward, walls, circles, stats.range)
    
    var hit_pos = origin + forward * stats.range
    var hit_enemy_id = -1
    var hit_enemy_type = ""
    
    if result:
        hit_pos = origin + forward * result.t
        if result.index >= 0 and result.index < enemies.size():
            var enemy = enemies[result.index]
            enemy.hp -= stats.damage
            events.append({
                "t": "hit",
                "id": enemy.id,
                "pos": Vector3(hit_pos.x, 0.5, hit_pos.y),
                "dmg": stats.damage
            })
            if enemy.hp <= 0:
                _kill_enemy(enemy, hit_pos)
            hit_enemy_id = enemy.id
            hit_enemy_type = enemy.type.name
    
    if not first_kill_done:
        first_kill_done = true
        events.append({
            "t": "first_kill",
            "pos": Vector3(hit_pos.x, 0.5, hit_pos.y)
        })
    
    events.append({
        "t": "shot",
        "from": Vector3(player_pos.x, 1.0, player_pos.y),
        "to": Vector3(hit_pos.x, 0.5, hit_pos.y),
        "hit": hit_enemy_id >= 0,
        "enemy_id": hit_enemy_id,
        "enemy_type": hit_enemy_type
    })

func _kill_enemy(enemy: Dictionary, pos: Vector2) -> void:
    enemies.erase(enemy)
    score += 1
    _kills_this_wave += 1
    combo_count += 1
    combo_timer = 2.0
    if combo_count >= 2:
        events.append({
            "t": "combo",
            "count": combo_count
        })
    events.append({
        "t": "kill",
        "id": enemy.id,
        "pos": Vector3(pos.x, enemy.type.height * 0.5, pos.y),
        "type": enemy.type.name
    })
    if enemy.type.get("boss", false):
        _boss_spawned = false

func _spawn_enemies(delta: float) -> void:
    _process_pending_spawns(delta)
    
    if _boss_spawned and score >= config.boss_at:
        return
    
    if score >= config.boss_at and not _boss_spawned:
        _spawn_boss()
        return
    
    var due = _spawner.due(delta, enemies.size(), config.max_alive, wave)
    for i in range(due):
        var point = _spawner.point(spawns)
        if point:
            var type = _spawner.pick_type(config.enemy_types, wave)
            if type:
                _queue_spawn(point, type)

func _queue_spawn(point: Vector2, type: Dictionary) -> void:
    var spawn_data = {
        "id": _next_enemy_id,
        "type": type,
        "pos": point,
        "hp": type.hp,
        "cd": 0.0,
        "wp": 0,
        "timer": 0.8
    }
    _next_enemy_id += 1
    _pending_spawns.append(spawn_data)
    events.append({
        "t": "spawn_soon",
        "pos": Vector3(point.x, type.height * 0.5, point.y),
        "enemy_type": type.name,
        "color": type.color
    })

func _process_pending_spawns(delta: float) -> void:
    var to_spawn = []
    for spawn in _pending_spawns:
        spawn.timer -= delta
        if spawn.timer <= 0.0:
            to_spawn.append(spawn)
    
    for spawn in to_spawn:
        _pending_spawns.erase(spawn)
        var enemy = {
            "id": spawn.id,
            "type": spawn.type,
            "pos": spawn.pos,
            "hp": spawn.hp,
            "cd": 0.0,
            "wp": 0
        }
        enemies.append(enemy)

func _spawn_boss() -> void:
    var boss_type = config.enemy_types[-1]
    var point = _spawner.point(spawns)
    if not point:
        point = {"x": 0, "y": -arena_half + 3}
    var enemy = {
        "id": _next_enemy_id,
        "type": boss_type,
        "pos": Vector2(point.x, point.y),
        "hp": boss_type.hp,
        "cd": 0.0,
        "wp": 0
    }
    _next_enemy_id += 1
    enemies.append(enemy)
    _boss_spawned = true
    events.append({
        "t": "boss",
        "pos": Vector3(point.x, boss_type.height * 0.5, point.y),
        "name": boss_type.name
    })

func _move_enemies(delta: float) -> void:
    var enemy_positions = []
    for e in enemies:
        enemy_positions.append(e.pos)
    
    for enemy in enemies:
        var enemy_type = enemy.type
        var target_pos = player_pos
        var dir = (target_pos - enemy.pos).normalized()
        
        if enemy_type.fly:
            enemy.pos += dir * enemy_type.speed * delta
        else:
            var next_pos = _nav.step_toward(enemy.pos, target_pos)
            var move_dir = (next_pos - enemy.pos).normalized()
            var separate = Steer.separate(enemy.pos, enemy_positions, enemy_type.radius * 2.0)
            move_dir = (move_dir + separate * 0.5).normalized()
            enemy.pos += move_dir * enemy_type.speed * (1.0 + (wave - 1) * config.wave_speed_bonus) * delta
            enemy.pos = Collide.push_out(enemy.pos, enemy_type.radius, walls, arena_half)

func _enemy_attack() -> void:
    if _enemy_hit_cooldown > 0.0:
        return
    
    for enemy in enemies:
        var dist = (enemy.pos - player_pos).length()
        if dist <= enemy.type.radius + 0.6:
            hp -= enemy.type.damage
            _enemy_hit_cooldown = config.enemy_hit_interval
            events.append({
                "t": "hurt",
                "pos": Vector3(player_pos.x, 1.0, player_pos.y),
                "enemy_pos": Vector3(enemy.pos.x, enemy.type.height * 0.5, enemy.pos.y)
            })
            break

func _check_wave_progress() -> void:
    if _kills_this_wave >= config.kills_per_wave:
        wave += 1
        _kills_this_wave = 0
        _perk_choices()
        events.append({
            "t": "wave",
            "n": wave
        })

func _perk_choices() -> void:
    perk_choices = Perks.pick(config.perks, 3, _rng)
    events.append({"t": "perk_available"})

func choose_perk(index: int) -> void:
    if index < 0 or index >= perk_choices.size():
        return
    var perk = perk_choices[index]
    Perks.apply(stats, perk)
    stats.active_perks.append(perk.name)
    events.append({
        "t": "perk",
        "name": perk.name
    })
    perk_choices = []
    status = "playing"

func _check_win_loss() -> void:
    if hp <= 0:
        status = "lost"
    elif score >= config.kills_to_win:
        status = "won"

func _convert_spawns(spawns_data: Array) -> Array:
    var result: Array = []
    for s in spawns_data:
        if s is Array:
            result.append(s)
        else:
            result.append([float(s.x), float(s.z)])
    return result