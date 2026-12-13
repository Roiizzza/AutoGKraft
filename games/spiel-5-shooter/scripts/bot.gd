extends RefCounted
class_name Bot

const Collide = preload("res://kit/collide.gd")

static func act(sim: Sim) -> void:
    if sim.perk_choices.size() > 0:
        sim.choose_perk(0)
    if sim.status != "playing":
        return
    
    var rng = RandomNumberGenerator.new()
    rng.seed = sim._rng.seed + sim.score * 17 + sim.time * 100
    
    var player_pos = sim.player_pos
    var yaw = sim.yaw
    var best_enemy = null
    var best_dist = 1e9
    
    for enemy in sim.enemies:
        var dist = (enemy.pos - player_pos).length()
        if enemy.type.get("boss", false):
            dist *= 0.1
        if dist < best_dist:
            best_dist = dist
            best_enemy = enemy
    
    var move = Vector2.ZERO
    var target_yaw = yaw
    var fire = false
    var sprint = false
    var forward = Vector2(-sin(yaw), -cos(yaw))
    var right = Vector2(cos(yaw), -sin(yaw))
    
    if best_enemy:
        var to_enemy = (best_enemy.pos - player_pos).normalized()
        
        var dot_f = to_enemy.dot(forward)
        var dot_r = to_enemy.dot(right)
        
        target_yaw = atan2(-to_enemy.x, -to_enemy.y)
        
        if dot_f > 0.7:
            fire = true
        
        if best_enemy.type.get("boss", false):
            if best_dist < 10.0:
                move = -forward * 0.5 + right * (1.0 if rng.randi() % 2 == 0 else -1.0) * 0.8
                sprint = true
            elif best_dist > 14.0:
                move = forward * 0.8
            else:
                move = right * (1.0 if rng.randi() % 2 == 0 else -1.0) * 0.8
        else:
            if best_dist > 8.0:
                move = forward * 0.9
            elif best_dist < 4.0:
                move = -forward * 0.5 + right * (1.0 if rng.randi() % 2 == 0 else -1.0) * 0.5
            else:
                move = right * (1.0 if rng.randi() % 2 == 0 else -1.0) * 0.6
    else:
        move = forward * 0.3
    
    var walls = sim.walls
    var half = sim.arena_half
    var next_pos = player_pos + move * sim.stats.player_speed * 0.016
    next_pos = Collide.push_out(next_pos, 0.5, walls, half)
    move = (next_pos - player_pos) / (sim.stats.player_speed * 0.016)
    move = move.clamp(Vector2(-1, -1), Vector2(1, 1))
    
    sim.set_input(move, target_yaw, fire, sprint)
    if fire:
        sim.shoot()