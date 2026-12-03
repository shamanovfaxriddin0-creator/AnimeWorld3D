extends Node3D

var max_health := 420
var health := 420
var attack_timer := 2.0
var attack_clock := 0.0
var network_sync_timer := 0.0
var defeated := false
var target: Variant
var health_label: Label3D
var body_root: Node3D
var home_position := Vector3(58.0, -0.3, 20.0)

func _ready() -> void:
    add_to_group("enemies")
    home_position = global_position
    _build_beast()

func _process(delta: float) -> void:
    if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
        pass
    elif not multiplayer.is_server():
        if has_meta("network_target_position"):
            var target_position: Vector3 = get_meta("network_target_position")
            global_position = global_position.lerp(target_position, minf(delta * 12.0, 1.0))
        if has_meta("network_target_facing"):
            rotation.y = lerp_angle(rotation.y, float(get_meta("network_target_facing")), minf(delta * 12.0, 1.0))
        return
    if defeated:
        return
    if multiplayer.is_server():
        network_sync_timer -= delta
        if network_sync_timer <= 0.0:
            network_sync_timer = 0.1
            NetworkManager.broadcast_sea_beast_motion(global_position, rotation.y)
    if not is_instance_valid(target):
        for player in get_tree().get_nodes_in_group("players"):
            if is_instance_valid(player) and player.is_boating:
                target = player
                break
        if not is_instance_valid(target) and multiplayer.is_server():
            for peer_id in NetworkManager.remote_players.keys():
                var remote_avatar: Node3D = NetworkManager.remote_players[peer_id] as Node3D
                if is_instance_valid(remote_avatar) and bool(remote_avatar.get_meta("replicated_is_boating", false)):
                    target = remote_avatar
                    break
    if is_instance_valid(target) and target.has_meta("replicated_is_boating") and not bool(target.get_meta("replicated_is_boating")):
        target = null
    if not is_instance_valid(target) or not target.is_boating:
        target = null
        global_position = global_position.lerp(home_position, minf(1.0, delta * 0.6))
        return
    var target_point: Vector3 = target.global_position
    var flat_target := Vector3(target_point.x, global_position.y, target_point.z)
    var distance := global_position.distance_to(flat_target)
    if distance > 4.2:
        global_position = global_position.move_toward(flat_target, 4.5 * delta)
        look_at(flat_target, Vector3.UP)
    attack_timer -= delta
    if attack_timer <= 0.0 and distance <= 5.0:
        attack_timer = 2.6
        _attack_player()
    attack_clock += delta
    global_position.y = -1.85 + sin(attack_clock * 1.7) * 0.28
    if is_instance_valid(health_label):
        health_label.text = "SEA BEAST  %d / %d" % [health, max_health]

func take_damage(amount: int) -> void:
    if defeated or amount <= 0:
        return
    health = maxi(0, health - amount)
    if is_instance_valid(health_label):
        health_label.text = "SEA BEAST  %d / %d" % [health, max_health]
    if health <= 0:
        _defeat()

func get_network_health() -> int:
    return health

func apply_network_motion(world_position: Vector3, facing: float) -> void:
    if not world_position.is_finite() or not is_finite(facing):
        return
    set_meta("network_target_position", world_position)
    set_meta("network_target_facing", facing)

func apply_network_state(current_health: int, is_defeated: bool) -> void:
    health = clampi(current_health, 0, max_health)
    defeated = is_defeated or health <= 0
    if is_instance_valid(health_label):
        health_label.text = "SEA BEAST  %d / %d" % [health, max_health]
    if defeated:
        visible = false

func _attack_player() -> void:
    if not is_instance_valid(target):
        return
    if target.has_method("take_damage"):
        target.take_damage(20)
    elif multiplayer.is_server():
        for peer_id in NetworkManager.remote_players.keys():
            if NetworkManager.remote_players[peer_id] == target:
                NetworkManager._server_apply_player_damage(int(peer_id), target, String(name), 20, 5.0)
                break
        var wave := MeshInstance3D.new()
        var ring := TorusMesh.new()
        ring.inner_radius = 1.5
        ring.outer_radius = 2.0
        wave.mesh = ring
        wave.position = global_position + Vector3(0, 0.2, 0)
        wave.material_override = _mat(Color(0.15, 0.72, 0.92), Color(0.1, 0.55, 0.9))
        get_tree().current_scene.add_child(wave)
        var tween := wave.create_tween()
        tween.tween_property(wave, "scale", Vector3(2.2, 2.2, 2.2), 0.5)
        tween.tween_callback(wave.queue_free)

func _defeat() -> void:
    defeated = true
    if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
        if is_instance_valid(target):
            if target.has_method("gain_xp"):
                target.gain_xp(400)
            if target.has_method("add_coins"):
                target.add_coins(250)
            if target.has_method("add_item"):
                target.add_item("Sea Scale", 1)
    elif multiplayer.is_server():
        var reward_peer := int(get_meta("last_hit_peer_id", 1))
        NetworkManager.award_combat_reward(reward_peer, 400, 250, "Sea Scale", false)
    var tween := create_tween()
    tween.tween_property(self, "scale", Vector3.ZERO, 1.0)
    tween.tween_callback(queue_free)

func _build_beast() -> void:
    body_root = Node3D.new()
    add_child(body_root)
    var deep := _mat(Color(0.025, 0.16, 0.27), Color(0.02, 0.32, 0.5))
    var fin := _mat(Color(0.08, 0.48, 0.62), Color(0.03, 0.45, 0.72))
    var glow := _mat(Color(0.25, 0.95, 1.0), Color(0.2, 0.9, 1.0))
    _orb(Vector3(0, 0, 0), Vector3(1.6, 0.8, 2.4), deep)
    _orb(Vector3(0, 0.25, -2.0), Vector3(0.95, 0.75, 1.05), fin)
    _orb(Vector3(-0.48, 0.45, -2.75), Vector3(0.12, 0.12, 0.1), glow)
    _orb(Vector3(0.48, 0.45, -2.75), Vector3(0.12, 0.12, 0.1), glow)
    for side in [-1.0, 1.0]:
        _orb(Vector3(side * 1.45, 0.0, 0.2), Vector3(0.9, 0.12, 0.75), fin)
        _orb(Vector3(side * 0.6, 0.9, 1.2), Vector3(0.16, 0.85, 0.4), fin)
    for i in range(3):
        _orb(Vector3(0, 0.15, 2.0 + i * 1.05), Vector3(0.65 - i * 0.12, 0.48 - i * 0.08, 0.85), deep)
    health_label = Label3D.new()
    health_label.text = "SEA BEAST  420 / 420"
    health_label.position = Vector3(0, 2.0, 0)
    health_label.font_size = 42
    health_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    add_child(health_label)

func _orb(point: Vector3, dimensions: Vector3, material: Material) -> void:
    var part := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 1.0
    mesh.height = 2.0
    part.mesh = mesh
    part.position = point
    part.scale = dimensions
    part.material_override = material
    body_root.add_child(part)

func _mat(color: Color, emission_color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.emission_enabled = true
    material.emission = emission_color
    material.roughness = 0.3
    return material
