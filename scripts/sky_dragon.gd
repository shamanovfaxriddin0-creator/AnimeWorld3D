extends CharacterBody3D

const MAX_HEALTH := 800
const MOVE_SPEED := 3.0
var health := MAX_HEALTH
var player: CharacterBody3D
var attack_cooldown := 1.5
var wind_cooldown := 7.0
var wind_windup := 0.0
var is_dying := false
var home_position := Vector3.ZERO
var body_material: StandardMaterial3D
var health_fill: ProgressBar
var boss_status: Label
var hud_layer: CanvasLayer
var warning_ring: MeshInstance3D
var hover_clock := 0.0

func _ready() -> void:
    add_to_group("enemies")
    add_to_group("bosses")
    home_position = global_position
    _build_dragon()
    _build_hud()

func _physics_process(delta: float) -> void:
    if is_dying:
        return
    hover_clock += delta
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    wind_cooldown = maxf(0.0, wind_cooldown - delta)
    if not is_instance_valid(player):
        var players := get_tree().get_nodes_in_group("players")
        if not players.is_empty():
            player = players[0] as CharacterBody3D
    if is_instance_valid(hud_layer) and is_instance_valid(player):
        hud_layer.visible = global_position.distance_to(player.global_position) < 32.0
    global_position.y = home_position.y + sin(hover_clock * 1.4) * 0.65
    if wind_windup > 0.0:
        wind_windup = maxf(0.0, wind_windup - delta)
        if is_instance_valid(warning_ring):
            warning_ring.scale = Vector3.ONE * (0.18 + (1.0 - wind_windup / 1.8) * 0.82)
        if wind_windup <= 0.0:
            _release_wind_burst()
    elif is_instance_valid(player) and player.global_position.distance_to(home_position) < 52.0:
        var offset := player.global_position - global_position
        var distance := offset.length()
        if distance > 4.0:
            var direction := offset.normalized()
            velocity = direction * MOVE_SPEED
            rotation.y = atan2(-direction.x, -direction.z)
        else:
            velocity = Vector3.ZERO
            if attack_cooldown <= 0.0:
                NetworkManager.request_player_damage(player, self, 28, 4.5)
                attack_cooldown = 1.7
        if wind_cooldown <= 0.0 and distance < 15.0 and distance > 4.0:
            _begin_wind_burst()
    else:
        velocity = Vector3.ZERO
    move_and_slide()

func take_damage(amount: int) -> void:
    if is_dying:
        return
    health = maxi(0, health - amount)
    if is_instance_valid(health_fill):
        health_fill.value = health
    if is_instance_valid(boss_status):
        boss_status.text = "SKY DRAGON  |  %d / %d" % [health, MAX_HEALTH]
    if is_instance_valid(body_material):
        body_material.albedo_color = Color(0.85, 1.0, 1.0)
        var flash := create_tween()
        flash.tween_property(body_material, "albedo_color", Color(0.10, 0.35, 0.62), 0.18)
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
        boss_status.text = "SKY DRAGON  |  %d / %d" % [health, MAX_HEALTH]
    if defeated:
        _defeat(false)

func _begin_wind_burst() -> void:
    wind_cooldown = 9.0
    wind_windup = 1.8
    var ring := TorusMesh.new()
    ring.inner_radius = 10.5
    ring.outer_radius = 11.0
    warning_ring = MeshInstance3D.new()
    warning_ring.mesh = ring
    warning_ring.rotation_degrees.x = 90.0
    warning_ring.position.y = 0.15
    warning_ring.material_override = _mat(Color(0.35, 0.9, 1.0), Color(0.12, 0.72, 1.0))
    add_child(warning_ring)
    warning_ring.scale = Vector3.ONE * 0.18

func _release_wind_burst() -> void:
    if is_instance_valid(warning_ring):
        warning_ring.queue_free()
    var blast := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 1.0
    sphere.height = 2.0
    blast.mesh = sphere
    blast.position.y = 1.0
    blast.material_override = _mat(Color(0.35, 0.88, 1.0, 0.4), Color(0.12, 0.72, 1.0))
    add_child(blast)
    var tween := blast.create_tween()
    tween.tween_property(blast, "scale", Vector3(11.0, 3.0, 11.0), 0.5)
    tween.tween_callback(blast.queue_free)
    if is_instance_valid(player) and global_position.distance_to(player.global_position) <= 11.0:
        NetworkManager.request_player_damage(player, self, 42, 11.5)

func _defeat(grant_reward: bool = true) -> void:
    if is_dying:
        return
    is_dying = true
    if grant_reward:
        if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
            if is_instance_valid(player):
                player.gain_xp(800)
                player.add_coins(600)
                player.add_item("Sky Core", 1)
        elif multiplayer.is_server():
            NetworkManager.award_boss_party_reward(String(name), int(get_meta("last_hit_peer_id", 1)), 800, 600, "Sky Core")
    if is_instance_valid(hud_layer):
        hud_layer.queue_free()
    var tween := create_tween()
    tween.tween_property(self, "scale", Vector3.ZERO, 1.2)
    tween.tween_callback(queue_free)

func _build_dragon() -> void:
    body_material = _mat(Color(0.10, 0.35, 0.62), Color(0.08, 0.55, 0.9))
    _orb(Vector3(0, 1.7, 0), Vector3(0.95, 0.7, 1.45), body_material)
    _orb(Vector3(0, 2.05, -1.05), Vector3(0.72, 0.62, 0.72), body_material)
    _orb(Vector3(0, 1.9, -1.68), Vector3(0.52, 0.3, 0.55), _mat(Color(0.16, 0.48, 0.72), Color(0.08, 0.5, 0.9)))
    _orb(Vector3(-0.28, 2.18, -1.62), Vector3(0.10, 0.10, 0.08), _mat(Color(0.8, 1.0, 1.0), Color(0.4, 0.9, 1.0)))
    _orb(Vector3(0.28, 2.18, -1.62), Vector3(0.10, 0.10, 0.08), _mat(Color(0.8, 1.0, 1.0), Color(0.4, 0.9, 1.0)))
    for side in [-1.0, 1.0]:
        var wing := MeshInstance3D.new()
        var wing_mesh := PrismMesh.new()
        wing_mesh.size = Vector3(2.8, 0.16, 2.0)
        wing.mesh = wing_mesh
        wing.position = Vector3(side * 1.45, 1.85, 0.1)
        wing.rotation.z = side * -0.25
        wing.material_override = _mat(Color(0.18, 0.62, 0.82), Color(0.08, 0.45, 0.8))
        add_child(wing)
        _orb(Vector3(side * 0.42, 2.6, 0.75), Vector3(0.18, 0.7, 0.18), body_material)
    for i in range(4):
        _orb(Vector3(0, 1.55, 1.25 + i * 0.48), Vector3(0.18 - i * 0.025, 0.18 - i * 0.02, 0.3), body_material)
    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 1.0
    shape.height = 3.8
    collision.shape = shape
    collision.position.y = 1.8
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
    boss_status.text = "SKY DRAGON  |  800 / 800"
    boss_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    stack.add_child(boss_status)
    health_fill = ProgressBar.new()
    health_fill.custom_minimum_size = Vector2(350, 18)
    health_fill.max_value = MAX_HEALTH
    health_fill.value = health
    health_fill.show_percentage = false
    stack.add_child(health_fill)

func _orb(point: Vector3, dimensions: Vector3, material: Material) -> void:
    var part := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    part.mesh = mesh
    part.position = point
    part.scale = dimensions * 2.0
    part.material_override = material
    add_child(part)

func _mat(color: Color, glow: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.emission_enabled = true
    material.emission = glow
    material.roughness = 0.35
    return material
