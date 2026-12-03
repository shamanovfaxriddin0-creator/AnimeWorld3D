extends CharacterBody3D

const MOVE_SPEED := 2.15
const GRAVITY := 18.0
const MAX_HEALTH := 300
const MELEE_RANGE := 3.2
const SLAM_RANGE := 7.0

var frost_variant := false

var health := MAX_HEALTH
var player: Node3D
var target_refresh_timer := 0.0
var attack_cooldown := 2.0
var slam_cooldown := 6.0
var slam_windup := 0.0
var melee_windup := 0.0
var slam_duration := 1.25
var home_position := Vector3.ZERO
var is_dying := false
var animation_clock := 0.0
var body_material: StandardMaterial3D
var health_fill: ProgressBar
var boss_status: Label
var left_arm: Node3D
var right_arm: Node3D
var warning_ring: MeshInstance3D
var attack_motion_active := false
var boss_hud_layer: CanvasLayer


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
    add_to_group("bosses")
    if frost_variant:
        health = 500
    home_position = global_position
    _build_boss()
    _build_boss_hud()

func _physics_process(delta: float) -> void:
    if is_dying:
        return
    animation_clock += delta
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    slam_cooldown = maxf(0.0, slam_cooldown - delta)

    target_refresh_timer = maxf(0.0, target_refresh_timer - delta)
    if target_refresh_timer <= 0.0 or not is_instance_valid(player):
        _refresh_target()
        target_refresh_timer = 0.45

    if is_instance_valid(boss_hud_layer) and is_instance_valid(player):
        boss_hud_layer.visible = global_position.distance_to(player.global_position) <= 24.0

    if melee_windup > 0.0:
        melee_windup = maxf(0.0, melee_windup - delta)
        velocity.x = 0.0
        velocity.z = 0.0
        if melee_windup <= 0.0:
            _execute_melee_attack()
    elif slam_windup > 0.0:
        slam_windup = maxf(0.0, slam_windup - delta)
        velocity.x = 0.0
        velocity.z = 0.0
        if is_instance_valid(warning_ring):
            var progress := (slam_duration - slam_windup) / slam_duration
            warning_ring.scale = Vector3.ONE * (0.15 + clampf(progress, 0.0, 1.0) * 0.85)
        if slam_windup <= 0.0:
            _execute_slam()
    elif is_instance_valid(player):
        if player.global_position.distance_to(home_position) > 45.0:
            velocity.x = 0.0
            velocity.z = 0.0
        else:
            var offset := player.global_position - global_position
            offset.y = 0.0
            var distance := offset.length()
            if distance > MELEE_RANGE:
                var direction := offset.normalized()
                velocity.x = direction.x * MOVE_SPEED
                velocity.z = direction.z * MOVE_SPEED
                rotation.y = atan2(-direction.x, -direction.z)
            else:
                velocity.x = 0.0
                velocity.z = 0.0
                if attack_cooldown <= 0.0:
                    _melee_attack()
            if slam_cooldown <= 0.0 and distance <= (9.0 if frost_variant else SLAM_RANGE) and distance > MELEE_RANGE:
                _begin_slam()
    else:
        velocity.x = move_toward(velocity.x, 0.0, MOVE_SPEED * delta)
        velocity.z = move_toward(velocity.z, 0.0, MOVE_SPEED * delta)

    if not is_on_floor():
        velocity.y -= GRAVITY * delta
    move_and_slide()
    _animate_boss()

func _build_boss() -> void:
    body_material = StandardMaterial3D.new()
    body_material.albedo_color = Color(0.16, 0.48, 0.68) if frost_variant else Color(0.20, 0.10, 0.31)
    body_material.metallic = 0.32 if frost_variant else 0.22
    body_material.roughness = 0.62
    _make_capsule(0.72, 1.55, Vector3(0, 1.48, 0), body_material)
    _make_sphere(Vector3(0, 2.72, 0), Vector3(0.62, 0.66, 0.58), Color(0.68, 0.84, 0.92) if frost_variant else Color(0.68, 0.48, 0.38))
    _make_sphere(Vector3(0, 3.08, 0.02), Vector3(0.67, 0.30, 0.62), Color(0.06, 0.18, 0.28) if frost_variant else Color(0.075, 0.045, 0.12))
    _make_sphere(Vector3(-0.23, 2.78, -0.49), Vector3(0.09, 0.09, 0.045), Color(0.20, 0.92, 1.0) if frost_variant else Color(1.0, 0.10, 0.025))
    _make_sphere(Vector3(0.23, 2.78, -0.49), Vector3(0.09, 0.09, 0.045), Color(1.0, 0.10, 0.025))
    _make_sphere(Vector3(-0.43, 3.22, 0.02), Vector3(0.16, 0.43, 0.15), Color(0.30, 0.82, 1.0) if frost_variant else Color(0.78, 0.16, 0.08))
    _make_sphere(Vector3(0.43, 3.22, 0.02), Vector3(0.16, 0.43, 0.15), Color(0.78, 0.16, 0.08))

    left_arm = Node3D.new()
    left_arm.position = Vector3(-0.82, 2.10, 0)
    add_child(left_arm)
    _make_capsule(0.24, 1.18, Vector3(0, -0.46, 0), body_material, left_arm)
    right_arm = Node3D.new()
    right_arm.position = Vector3(0.82, 2.10, 0)
    add_child(right_arm)
    _make_capsule(0.24, 1.18, Vector3(0, -0.46, 0), body_material, right_arm)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.78
    shape.height = 3.7
    collision.shape = shape
    collision.position.y = 1.85
    add_child(collision)

func _make_capsule(radius: float, height: float, point: Vector3, material: Material, parent: Node3D = null) -> void:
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

func _make_sphere(point: Vector3, size: Vector3, color: Color) -> void:
    var visual := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    visual.mesh = mesh
    visual.position = point
    visual.scale = size * 2.0
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.58
    visual.material_override = material
    add_child(visual)

func _build_boss_hud() -> void:
    boss_hud_layer = CanvasLayer.new()
    boss_hud_layer.layer = 5
    boss_hud_layer.visible = false
    get_tree().current_scene.add_child(boss_hud_layer)
    var panel := PanelContainer.new()
    panel.anchor_left = 0.5
    panel.anchor_right = 0.5
    panel.offset_left = -190
    panel.offset_right = 190
    panel.offset_top = 18
    panel.offset_bottom = 78
    boss_hud_layer.add_child(panel)
    var stack := VBoxContainer.new()
    panel.add_child(stack)
    boss_status = Label.new()
    boss_status.text = "FROST EMPEROR  |  500 / 500" if frost_variant else "ISLAND OVERLORD  |  300 / 300"
    boss_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    stack.add_child(boss_status)
    health_fill = ProgressBar.new()
    health_fill.custom_minimum_size = Vector2(350, 18)
    health_fill.max_value = 500 if frost_variant else MAX_HEALTH
    health_fill.value = health
    health_fill.show_percentage = false
    stack.add_child(health_fill)

func _update_boss_hud() -> void:
    if is_instance_valid(health_fill):
        health_fill.value = health
    if is_instance_valid(boss_status):
        boss_status.text = "%s  |  %d / %d" % ["FROST EMPEROR" if frost_variant else "ISLAND OVERLORD", health, 500 if frost_variant else MAX_HEALTH]

func _melee_attack() -> void:
    attack_cooldown = 2.0
    melee_windup = 0.62 if frost_variant else 0.48
    _play_melee_windup()

func _execute_melee_attack() -> void:
    if is_instance_valid(player):
        var offset := player.global_position - global_position
        offset.y = 0.0
        if offset.length() <= 4.0:
            NetworkManager.request_player_damage(player, self, 22 if frost_variant else 16, 4.0)
    _play_attack_motion()

func _play_melee_windup() -> void:
    if not is_instance_valid(right_arm) or not is_instance_valid(left_arm):
        return
    attack_motion_active = true
    var tween := create_tween()
    tween.set_parallel(true)
    tween.tween_property(right_arm, "rotation:x", -1.05, 0.22)
    tween.tween_property(left_arm, "rotation:x", 0.35, 0.22)

func _begin_slam() -> void:
    slam_cooldown = 10.0 if frost_variant else 8.0
    slam_duration = 1.8 if frost_variant else 1.25
    slam_windup = slam_duration
    velocity = Vector3.ZERO
    warning_ring = MeshInstance3D.new()
    var ring_mesh := TorusMesh.new()
    ring_mesh.inner_radius = 8.5 if frost_variant else 6.6
    ring_mesh.outer_radius = 9.0 if frost_variant else 7.0
    warning_ring.mesh = ring_mesh
    warning_ring.rotation_degrees.x = 90
    warning_ring.position = Vector3(0, 0.10, 0)
    var warning_material := StandardMaterial3D.new()
    warning_material.albedo_color = Color(0.25, 0.82, 1.0, 0.75) if frost_variant else Color(1.0, 0.18, 0.025, 0.75)
    warning_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    warning_material.emission_enabled = true
    warning_material.emission = Color(0.08, 0.55, 1.0) if frost_variant else Color(1.0, 0.08, 0.01)
    warning_ring.material_override = warning_material
    warning_ring.scale = Vector3.ONE * 0.15
    add_child(warning_ring)

func _execute_slam() -> void:
    if is_instance_valid(warning_ring):
        warning_ring.queue_free()
    var slam_radius := 9.0 if frost_variant else 7.0
    for candidate in get_tree().get_nodes_in_group("players"):
        var target := candidate as Node3D
        if not is_instance_valid(target):
            continue
        if target.has_meta("replicated_defeated") and bool(target.get_meta("replicated_defeated")):
            continue
        if target is CharacterBody3D and bool(target.get("is_defeated")):
            continue
        var offset := target.global_position - global_position
        offset.y = 0.0
        if offset.length() <= slam_radius:
            NetworkManager.request_player_damage(target, self, 36 if frost_variant else 28, 9.5 if frost_variant else 7.5)
    var shockwave := MeshInstance3D.new()
    var mesh := TorusMesh.new()
    mesh.inner_radius = 0.7
    mesh.outer_radius = 1.0
    shockwave.mesh = mesh
    shockwave.rotation_degrees.x = 90
    shockwave.global_position = global_position + Vector3(0, 0.15, 0)
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.30, 0.82, 1.0) if frost_variant else Color(1.0, 0.30, 0.06)
    mat.emission_enabled = true
    mat.emission = Color(0.08, 0.55, 1.0) if frost_variant else Color(1.0, 0.12, 0.015)
    shockwave.material_override = mat
    get_tree().current_scene.add_child(shockwave)
    var tween := shockwave.create_tween()
    var shockwave_radius := 9.0 if frost_variant else 7.0
    tween.tween_property(shockwave, "scale", Vector3.ONE * shockwave_radius, 0.42)
    tween.tween_callback(shockwave.queue_free)

func _play_attack_motion() -> void:
    if not is_instance_valid(right_arm):
        return
    attack_motion_active = true
    var tween := create_tween()
    tween.tween_property(right_arm, "rotation:x", -0.95, 0.18)
    tween.tween_property(right_arm, "rotation:x", 0.0, 0.32)
    tween.tween_callback(func(): attack_motion_active = false)

func _animate_boss() -> void:
    var swing := sin(animation_clock * 5.0) * 0.22 if Vector2(velocity.x, velocity.z).length() > 0.2 else 0.0
    if is_instance_valid(left_arm) and not attack_motion_active:
        left_arm.rotation.x = lerpf(left_arm.rotation.x, swing, 0.12)
    if is_instance_valid(right_arm) and slam_windup <= 0.0 and melee_windup <= 0.0 and not attack_motion_active:
        right_arm.rotation.x = lerpf(right_arm.rotation.x, -swing, 0.12)

func take_damage(amount: int) -> void:
    if is_dying or amount <= 0:
        return
    health = maxi(0, health - amount)
    _update_boss_hud()
    _play_hit_feedback()
    if health <= 0:
        _die()

func _play_hit_feedback() -> void:
    if not is_instance_valid(body_material):
        return
    body_material.albedo_color = Color(0.95, 0.42, 0.24)
    var flash := create_tween()
    var base_color := Color(0.16, 0.48, 0.68) if frost_variant else Color(0.20, 0.10, 0.31)
    flash.tween_property(body_material, "albedo_color", base_color, 0.18)

func get_network_health() -> int:
    return health

func apply_network_state(current_health: int, defeated: bool) -> void:
    if is_dying:
        return
    var previous_health := health
    health = clampi(current_health, 0, 500 if frost_variant else MAX_HEALTH)
    if health < previous_health:
        _play_hit_feedback()
    _update_boss_hud()
    if defeated:
        _die(false)

func _show_victory_ui() -> void:
    var layer := get_tree().current_scene
    if not is_instance_valid(layer):
        return
    var ui_layer := CanvasLayer.new()
    ui_layer.layer = 8
    layer.add_child(ui_layer)
    var panel := PanelContainer.new()
    panel.anchor_left = 0.5
    panel.anchor_top = 0.5
    panel.anchor_right = 0.5
    panel.anchor_bottom = 0.5
    panel.offset_left = -190
    panel.offset_top = -78
    panel.offset_right = 190
    panel.offset_bottom = 78
    ui_layer.add_child(panel)
    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation", 8)
    panel.add_child(stack)
    var title := Label.new()
    title.text = "VICTORY!"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 28)
    stack.add_child(title)
    var reward := Label.new()
    reward.text = "FROST EMPEROR DEFEATED" if frost_variant else "ISLAND OVERLORD DEFEATED"
    reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    stack.add_child(reward)
    var loot := Label.new()
    loot.text = "+500 XP   +300 COINS   FROST CROWN" if frost_variant else "+250 XP   +150 COINS   OVERLORD CORE"
    loot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    stack.add_child(loot)

func _die(grant_reward: bool = true) -> void:
    if is_dying:
        return
    is_dying = true
    velocity = Vector3.ZERO
    if is_instance_valid(boss_hud_layer):
        boss_hud_layer.visible = false
    _show_victory_ui()
    if grant_reward:
        var reward_xp := 500 if frost_variant else 250
        var reward_coins := 300 if frost_variant else 150
        var reward_item := "Frost Crown" if frost_variant else "Overlord Core"
        if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
            if is_instance_valid(player):
                player.gain_xp(reward_xp)
                player.add_coins(reward_coins)
                player.add_item(reward_item, 1)
        elif multiplayer.is_server():
            NetworkManager.award_boss_party_reward(String(name), int(get_meta("last_hit_peer_id", 1)), reward_xp, reward_coins, reward_item)
    var tween := create_tween()
    tween.set_parallel(true)
    tween.tween_property(self, "scale", Vector3(0.1, 0.1, 0.1), 0.7)
    tween.tween_property(self, "position:y", position.y + 1.5, 0.7)
    tween.chain().tween_callback(queue_free)
