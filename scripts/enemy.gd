extends CharacterBody3D

const MOVE_SPEED := 2.8
const GRAVITY := 18.0
var health := 60
var frost_variant := false
var fire_variant := false
var wind_variant := false
var attack_cooldown := 0.0
var attack_windup := 0.0
var is_attacking := false
var player: Node3D
var target_refresh_timer := 0.0
var animation_clock := 0.0
var hit_flash_timer := 0.0
var body_material: StandardMaterial3D
var left_arm: Node3D
var right_arm: Node3D
var health_fill: MeshInstance3D
var is_dying := false


func _refresh_target() -> void:
    var nearest: Node3D
    var nearest_distance := INF
    for candidate in get_tree().get_nodes_in_group("players"):
        var target := candidate as Node3D
        if not is_instance_valid(target):
            continue
        if target.has_meta("replicated_defeated") and bool(target.get_meta("replicated_defeated")):
            continue
        if target is CharacterBody3D and bool(target.get("is_defeated")):
            continue
        var distance := global_position.distance_squared_to(target.global_position)
        if distance < nearest_distance:
            nearest_distance = distance
            nearest = target
    player = nearest

func _ready() -> void:
    add_to_group("enemies")
    if frost_variant:
        health = 85
    elif fire_variant:
        health = 110
    elif wind_variant:
        health = 125
    _build_visual()

func _physics_process(delta: float) -> void:
    if is_dying:
        return
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    attack_windup = maxf(0.0, attack_windup - delta)
    hit_flash_timer = maxf(0.0, hit_flash_timer - delta)
    animation_clock += delta

    target_refresh_timer = maxf(0.0, target_refresh_timer - delta)
    if target_refresh_timer <= 0.0 or not is_instance_valid(player):
        _refresh_target()
        target_refresh_timer = 0.45

    var moving := false
    if is_instance_valid(player):
        var offset := player.global_position - global_position
        offset.y = 0.0
        if offset.length() > 1.8:
            var direction := offset.normalized()
            velocity.x = direction.x * MOVE_SPEED
            velocity.z = direction.z * MOVE_SPEED
            rotation.y = atan2(-direction.x, -direction.z)
            moving = true
        else:
            velocity.x = 0.0
            velocity.z = 0.0
            if attack_cooldown <= 0.0 and attack_windup <= 0.0 and not is_attacking:
                attack_windup = 0.38
                attack_cooldown = 1.4
                is_attacking = true
                _play_attack_windup()
    else:
        velocity.x = move_toward(velocity.x, 0.0, MOVE_SPEED * delta)
        velocity.z = move_toward(velocity.z, 0.0, MOVE_SPEED * delta)

    if attack_windup <= 0.0 and is_attacking:
        if is_instance_valid(player):
            var attack_offset := player.global_position - global_position
            attack_offset.y = 0.0
            if attack_offset.length() <= 2.6:
                NetworkManager.request_player_damage(player, self, 8, 2.6)
        _play_attack_motion()

    if not is_on_floor():
        velocity.y -= GRAVITY * delta
    move_and_slide()
    _animate_enemy(moving)

func take_damage(amount: int) -> void:
    if is_dying or amount <= 0:
        return
    health = maxi(0, health - amount)
    _update_health_bar()
    _play_hit_feedback()
    if health <= 0:
        _die()

func _play_hit_feedback() -> void:
    if not is_instance_valid(body_material):
        return
    body_material.albedo_color = Color(1.0, 0.72, 0.62)
    var flash := create_tween()
    var base_color := Color(0.20, 0.62, 0.82) if frost_variant else (Color(0.72, 0.20, 0.035) if fire_variant else (Color(0.22, 0.68, 0.82) if wind_variant else Color(0.55, 0.12, 0.10)))
    flash.tween_property(body_material, "albedo_color", base_color, 0.16)

func _build_visual() -> void:
    body_material = StandardMaterial3D.new()
    body_material.albedo_color = Color(0.20, 0.62, 0.82) if frost_variant else (Color(0.72, 0.20, 0.035) if fire_variant else (Color(0.22, 0.68, 0.82) if wind_variant else Color(0.55, 0.12, 0.10)))
    body_material.roughness = 0.72
    _make_capsule(0.36, 0.82, Vector3(0, 1.0, 0), body_material)
    _make_sphere(Vector3(0, 1.78, 0), Vector3(0.31, 0.34, 0.29), Color(0.83, 0.61, 0.45))
    _make_sphere(Vector3(0, 1.98, 0.02), Vector3(0.34, 0.22, 0.32), Color(0.72, 0.88, 0.96) if frost_variant else (Color(0.18, 0.045, 0.015) if fire_variant else (Color(0.10, 0.30, 0.38) if wind_variant else Color(0.12, 0.075, 0.07))))
    _make_sphere(Vector3(-0.12, 1.82, -0.26), Vector3(0.045, 0.06, 0.025), Color(0.55, 0.95, 1.0) if frost_variant else (Color(1.0, 0.48, 0.025) if fire_variant else (Color(0.5, 0.95, 1.0) if wind_variant else Color(0.95, 0.12, 0.04))))
    _make_sphere(Vector3(0.12, 1.82, -0.26), Vector3(0.045, 0.06, 0.025), Color(0.55, 0.95, 1.0) if frost_variant else (Color(1.0, 0.48, 0.025) if fire_variant else (Color(0.5, 0.95, 1.0) if wind_variant else Color(0.95, 0.12, 0.04))))

    left_arm = Node3D.new()
    left_arm.position = Vector3(-0.39, 1.40, 0)
    add_child(left_arm)
    _make_capsule(0.12, 0.62, Vector3(0, -0.28, 0), body_material, left_arm)

    right_arm = Node3D.new()
    right_arm.position = Vector3(0.39, 1.40, 0)
    add_child(right_arm)
    _make_capsule(0.12, 0.62, Vector3(0, -0.28, 0), body_material, right_arm)

    _make_capsule(0.15, 0.68, Vector3(-0.18, 0.34, 0), body_material)
    _make_capsule(0.15, 0.68, Vector3(0.18, 0.34, 0), body_material)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.4
    shape.height = 2.0
    collision.shape = shape
    collision.position.y = 1.0
    add_child(collision)

    _build_health_bar()

func _make_capsule(radius: float, height: float, point: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
    var visual := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = height
    visual.mesh = mesh
    visual.position = point
    visual.material_override = material
    if parent == null:
        add_child(visual)
    else:
        parent.add_child(visual)
    return visual

func _make_sphere(point: Vector3, size: Vector3, color: Color) -> void:
    var visual := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    visual.mesh = mesh
    visual.position = point
    visual.scale = size * 2.0
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    visual.material_override = material
    add_child(visual)

func _build_health_bar() -> void:
    var bar_root := Node3D.new()
    bar_root.name = "EnemyHealthBar"
    bar_root.position = Vector3(0, 2.35, 0)
    add_child(bar_root)

    var background := MeshInstance3D.new()
    var bg_mesh := BoxMesh.new()
    bg_mesh.size = Vector3(0.9, 0.10, 0.05)
    background.mesh = bg_mesh
    var bg_mat := StandardMaterial3D.new()
    bg_mat.albedo_color = Color(0.12, 0.08, 0.08)
    background.material_override = bg_mat
    bar_root.add_child(background)

    health_fill = MeshInstance3D.new()
    var fill_mesh := BoxMesh.new()
    fill_mesh.size = Vector3(0.86, 0.065, 0.06)
    health_fill.mesh = fill_mesh
    health_fill.position.z = -0.035
    var fill_mat := StandardMaterial3D.new()
    fill_mat.albedo_color = Color(0.20, 0.78, 1.0) if frost_variant else (Color(1.0, 0.42, 0.06) if fire_variant else (Color(0.15, 0.82, 1.0) if wind_variant else Color(0.88, 0.12, 0.08)))
    health_fill.material_override = fill_mat
    bar_root.add_child(health_fill)

func _update_health_bar() -> void:
    if is_instance_valid(health_fill):
        var ratio := float(health) / (85.0 if frost_variant else (110.0 if fire_variant else (125.0 if wind_variant else 60.0)))
        health_fill.scale.x = maxf(0.001, ratio)
        health_fill.position.x = -0.43 * (1.0 - ratio)

func _animate_enemy(moving: bool) -> void:
    if is_attacking:
        return
    var swing := sin(animation_clock * 9.0) * 0.5 if moving else 0.0
    if is_instance_valid(left_arm):
        left_arm.rotation.x = lerpf(left_arm.rotation.x, swing, 0.18)
    if is_instance_valid(right_arm):
        right_arm.rotation.x = lerpf(right_arm.rotation.x, -swing, 0.18)

func _play_attack_windup() -> void:
    if not is_instance_valid(right_arm) or not is_instance_valid(left_arm):
        is_attacking = false
        return
    var tween := create_tween()
    tween.set_parallel(true)
    tween.tween_property(right_arm, "rotation:x", -0.95, 0.20)
    tween.tween_property(left_arm, "rotation:x", 0.28, 0.20)

func _play_attack_motion() -> void:
    if not is_instance_valid(right_arm) or not is_instance_valid(left_arm):
        is_attacking = false
        return
    var tween := create_tween()
    tween.tween_property(right_arm, "rotation:x", 0.75, 0.10)
    tween.parallel().tween_property(left_arm, "rotation:x", -0.35, 0.10)
    tween.tween_property(right_arm, "rotation:x", 0.0, 0.16)
    tween.parallel().tween_property(left_arm, "rotation:x", 0.0, 0.16)
    tween.tween_callback(func(): is_attacking = false)

func get_network_health() -> int:
    return health

func apply_network_state(current_health: int, defeated: bool) -> void:
    if is_dying:
        return
    var previous_health := health
    health = clampi(current_health, 0, 125)
    if health < previous_health:
        _play_hit_feedback()
    _update_health_bar()
    if defeated:
        _die(false)

func _die(grant_reward: bool = true) -> void:
    if is_dying:
        return
    is_dying = true
    velocity = Vector3.ZERO
    if grant_reward:
        if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
            if is_instance_valid(player):
                if player.has_method("on_raider_defeated"):
                    player.on_raider_defeated()
                if player.has_method("gain_xp"):
                    player.gain_xp(25)
                if player.has_method("add_coins"):
                    player.add_coins(5)
                if randf() < 0.35 and player.has_method("add_item"):
                    player.add_item("Small Potion", 1)
        elif multiplayer.is_server():
            var reward_peer := int(get_meta("last_hit_peer_id", 1))
            var potion := "Small Potion" if randf() < 0.35 else ""
            NetworkManager.award_combat_reward(reward_peer, 25, 5, potion)
    var tween := create_tween()
    tween.set_parallel(true)
    tween.tween_property(self, "scale", Vector3(0.1, 0.1, 0.1), 0.28)
    tween.tween_property(self, "position:y", position.y + 0.5, 0.28)
    tween.chain().tween_callback(queue_free)
