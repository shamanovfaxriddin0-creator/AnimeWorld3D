extends CharacterBody3D

const MAX_HEALTH := 650
const MOVE_SPEED := 2.35
const GRAVITY := 18.0
var health := MAX_HEALTH
var player: CharacterBody3D
var attack_cooldown := 1.8
var burst_cooldown := 8.0
var burst_windup := 0.0
var is_dying := false
var home_position := Vector3.ZERO
var body_material: StandardMaterial3D
var health_fill: ProgressBar
var boss_status: Label
var hud_layer: CanvasLayer
var warning_ring: MeshInstance3D

func _ready() -> void:
    add_to_group("enemies")
    add_to_group("bosses")
    home_position = global_position
    _build_emperor()
    _build_hud()

func _physics_process(delta: float) -> void:
    if is_dying:
        return
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    burst_cooldown = maxf(0.0, burst_cooldown - delta)
    if not is_instance_valid(player):
        var players := get_tree().get_nodes_in_group("players")
        if not players.is_empty():
            player = players[0] as CharacterBody3D
    if is_instance_valid(hud_layer) and is_instance_valid(player):
        hud_layer.visible = global_position.distance_to(player.global_position) < 28.0
    if burst_windup > 0.0:
        burst_windup = maxf(0.0, burst_windup - delta)
        velocity.x = 0.0
        velocity.z = 0.0
        if is_instance_valid(warning_ring):
            var progress := 1.0 - burst_windup / 1.6
            warning_ring.scale = Vector3.ONE * (0.2 + progress * 0.8)
        if burst_windup <= 0.0:
            _fire_burst()
    elif is_instance_valid(player) and player.global_position.distance_to(home_position) < 48.0:
        var offset := player.global_position - global_position
        offset.y = 0.0
        var distance := offset.length()
        if distance > 3.6:
            var direction := offset.normalized()
            velocity.x = direction.x * MOVE_SPEED
            velocity.z = direction.z * MOVE_SPEED
            rotation.y = atan2(-direction.x, -direction.z)
        else:
            velocity.x = 0.0
            velocity.z = 0.0
            if attack_cooldown <= 0.0:
                attack_cooldown = 1.9
                NetworkManager.request_player_damage(player, self, 25, 4.0)
        if burst_cooldown <= 0.0 and distance < 11.0 and distance > 3.6:
            _begin_burst()
    else:
        velocity.x = move_toward(velocity.x, 0.0, MOVE_SPEED * delta)
        velocity.z = move_toward(velocity.z, 0.0, MOVE_SPEED * delta)
    if not is_on_floor():
        velocity.y -= GRAVITY * delta
    move_and_slide()

func take_damage(amount: int) -> void:
    if is_dying:
        return
    health = maxi(0, health - amount)
    if is_instance_valid(health_fill):
        health_fill.value = health
    if is_instance_valid(boss_status):
        boss_status.text = "FIRE EMPEROR  |  %d / %d" % [health, MAX_HEALTH]
    if is_instance_valid(body_material):
        body_material.albedo_color = Color(1.0, 0.82, 0.55)
        var flash := create_tween()
        flash.tween_property(body_material, "albedo_color", Color(0.42, 0.10, 0.045), 0.18)
    if health <= 0:
        _defeat()

func get_network_health() -> int:
    return health

func apply_network_state(current_health: int, defeated: bool) -> void:
    if is_dying:
        return
    health = clampi(current_health, 0, MAX_HEALTH)
    if is_instance_valid(health_fill):
        health_fill.value = health
    if is_instance_valid(boss_status):
        boss_status.text = "FIRE EMPEROR  |  %d / %d" % [health, MAX_HEALTH]
    if defeated:
        _defeat(false)

func _begin_burst() -> void:
    burst_cooldown = 9.0
    burst_windup = 1.6
    var ring_mesh := TorusMesh.new()
    ring_mesh.inner_radius = 8.2
    ring_mesh.outer_radius = 8.7
    warning_ring = MeshInstance3D.new()
    warning_ring.mesh = ring_mesh
    warning_ring.rotation_degrees.x = 90
    warning_ring.position = Vector3(0, 0.18, 0)
    warning_ring.material_override = _mat(Color(1.0, 0.28, 0.04), Color(1.0, 0.12, 0.0))
    add_child(warning_ring)
    warning_ring.scale = Vector3.ONE * 0.2

func _fire_burst() -> void:
    if is_instance_valid(warning_ring):
        warning_ring.queue_free()
    var blast := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 1.0
    sphere.height = 2.0
    blast.mesh = sphere
    blast.position = Vector3(0, 1.0, 0)
    blast.material_override = _mat(Color(1.0, 0.28, 0.035, 0.42), Color(1.0, 0.12, 0.0))
    add_child(blast)
    var tween := blast.create_tween()
    tween.tween_property(blast, "scale", Vector3(8.5, 3.0, 8.5), 0.45)
    tween.tween_callback(blast.queue_free)
    if is_instance_valid(player) and global_position.distance_to(player.global_position) <= 8.5:
        NetworkManager.request_player_damage(player, self, 38, 9.0)

func _defeat(grant_reward: bool = true) -> void:
    if is_dying:
        return
    is_dying = true
    if grant_reward:
        if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
            if is_instance_valid(player):
                player.gain_xp(650)
                player.add_coins(450)
                player.add_item("Flame Core", 1)
        elif multiplayer.is_server():
            NetworkManager.award_boss_party_reward(String(name), int(get_meta("last_hit_peer_id", 1)), 650, 450, "Flame Core")
    if is_instance_valid(hud_layer):
        hud_layer.queue_free()
    var tween := create_tween()
    tween.tween_property(self, "scale", Vector3.ZERO, 1.1)
    tween.tween_callback(queue_free)

func _build_emperor() -> void:
    body_material = _mat(Color(0.42, 0.10, 0.045), Color(0.85, 0.12, 0.015))
    _capsule(0.78, 1.7, Vector3(0, 1.55, 0), body_material)
    _orb(Vector3(0, 2.85, 0), Vector3(0.65, 0.68, 0.58), Color(0.30, 0.075, 0.035))
    _orb(Vector3(0, 3.23, 0.02), Vector3(0.72, 0.25, 0.63), Color(0.08, 0.035, 0.025))
    _orb(Vector3(-0.24, 2.88, -0.49), Vector3(0.10, 0.10, 0.05), Color(1.0, 0.25, 0.015))
    _orb(Vector3(0.24, 2.88, -0.49), Vector3(0.10, 0.10, 0.05), Color(1.0, 0.25, 0.015))
    for side in [-1.0, 1.0]:
        _orb(Vector3(side * 0.48, 3.35, 0.0), Vector3(0.18, 0.48, 0.17), Color(0.95, 0.20, 0.025))
        _capsule(0.25, 1.2, Vector3(side * 0.86, 2.1, 0), body_material)
    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.82
    shape.height = 3.8
    collision.shape = shape
    collision.position.y = 1.9
    add_child(collision)

func _build_hud() -> void:
    hud_layer = CanvasLayer.new()
    hud_layer.layer = 6
    hud_layer.visible = false
    get_tree().current_scene.add_child(hud_layer)
    var panel := PanelContainer.new()
    panel.anchor_left = 0.5
    panel.anchor_right = 0.5
    panel.offset_left = -190
    panel.offset_right = 190
    panel.offset_top = 92
    panel.offset_bottom = 152
    hud_layer.add_child(panel)
    var stack := VBoxContainer.new()
    panel.add_child(stack)
    boss_status = Label.new()
    boss_status.text = "FIRE EMPEROR  |  650 / 650"
    boss_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    stack.add_child(boss_status)
    health_fill = ProgressBar.new()
    health_fill.custom_minimum_size = Vector2(350, 18)
    health_fill.max_value = MAX_HEALTH
    health_fill.value = health
    health_fill.show_percentage = false
    stack.add_child(health_fill)

func _capsule(radius: float, height: float, point: Vector3, material: Material) -> void:
    var part := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = height
    part.mesh = mesh
    part.position = point
    part.material_override = material
    add_child(part)

func _orb(point: Vector3, dimensions: Vector3, color: Color) -> void:
    var part := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    part.mesh = mesh
    part.position = point
    part.scale = dimensions * 2.0
    part.material_override = _mat(color, color * 0.5)
    add_child(part)

func _mat(color: Color, glow: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.emission_enabled = true
    material.emission = glow
    material.roughness = 0.38
    return material
