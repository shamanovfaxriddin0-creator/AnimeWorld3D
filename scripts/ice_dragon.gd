extends Node3D

var owner_player: Node3D
var lifetime := 25.0
var attack_timer := 1.0
var orbit_clock := 0.0
var body_root: Node3D

func _ready() -> void:
    _build_dragon()

func _process(delta: float) -> void:
    if not is_instance_valid(owner_player):
        queue_free()
        return
    lifetime -= delta
    orbit_clock += delta
    if lifetime <= 0.0:
        queue_free()
        return
    var behind := -owner_player.global_transform.basis.z
    var side := owner_player.global_transform.basis.x
    var target := owner_player.global_position - behind * 2.6 + side * sin(orbit_clock * 0.8) * 1.0 + Vector3(0, 2.2 + sin(orbit_clock * 2.0) * 0.22, 0)
    global_position = global_position.lerp(target, minf(1.0, delta * 4.0))
    look_at(owner_player.global_position + Vector3(0, 1.5, 0), Vector3.UP)
    if is_instance_valid(body_root):
        body_root.rotation.z = sin(orbit_clock * 3.0) * 0.08
    attack_timer -= delta
    if attack_timer <= 0.0:
        attack_timer = 2.4
        _attack_nearest_enemy()

func _build_dragon() -> void:
    body_root = Node3D.new()
    add_child(body_root)
    var ice := _material(Color(0.25, 0.78, 0.96), Color(0.12, 0.68, 1.0))
    var pale := _material(Color(0.72, 0.94, 1.0), Color(0.35, 0.82, 1.0))
    var dark := _material(Color(0.035, 0.16, 0.28), Color(0.02, 0.35, 0.65))
    var eyes := _material(Color(0.1, 0.95, 1.0), Color(0.1, 0.95, 1.0))
    _orb(body_root, Vector3(0, 0, 0), Vector3(0.42, 0.34, 0.72), ice)
    _orb(body_root, Vector3(0, 0.12, -0.68), Vector3(0.34, 0.31, 0.36), pale)
    _orb(body_root, Vector3(-0.19, 0.36, -0.82), Vector3(0.07, 0.25, 0.08), dark)
    _orb(body_root, Vector3(0.19, 0.36, -0.82), Vector3(0.07, 0.25, 0.08), dark)
    _orb(body_root, Vector3(-0.14, 0.18, -0.98), Vector3(0.045, 0.045, 0.035), eyes)
    _orb(body_root, Vector3(0.14, 0.18, -0.98), Vector3(0.045, 0.045, 0.035), eyes)
    for side in [-1.0, 1.0]:
        _orb(body_root, Vector3(side * 0.58, 0.12, 0.05), Vector3(0.62, 0.055, 0.34), pale)
        _orb(body_root, Vector3(side * 0.38, -0.05, 0.52), Vector3(0.12, 0.12, 0.52), ice)
    _orb(body_root, Vector3(0, -0.02, 0.92), Vector3(0.14, 0.14, 0.62), ice)

func _attack_nearest_enemy() -> void:
    var nearest: Node3D
    var best_distance := 13.0
    for enemy in get_tree().get_nodes_in_group("enemies"):
        if not is_instance_valid(enemy):
            continue
        var distance := global_position.distance_to(enemy.global_position)
        if distance < best_distance:
            best_distance = distance
            nearest = enemy
    if is_instance_valid(nearest) and nearest.has_method("take_damage"):
        nearest.take_damage(35)
        _ice_bolt(nearest.global_position + Vector3(0, 1.0, 0))

func _ice_bolt(target: Vector3) -> void:
    var bolt := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.16
    sphere.height = 0.32
    bolt.mesh = sphere
    bolt.material_override = _material(Color(0.35, 0.9, 1.0), Color(0.2, 0.8, 1.0))
    get_tree().current_scene.add_child(bolt)
    bolt.global_position = global_position
    var tween := bolt.create_tween()
    tween.tween_property(bolt, "global_position", target, 0.22)
    tween.tween_callback(bolt.queue_free)

func _orb(parent: Node3D, position: Vector3, dimensions: Vector3, material: Material) -> void:
    var part := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 1.0
    mesh.height = 2.0
    part.mesh = mesh
    part.position = position
    part.scale = dimensions
    part.material_override = material
    parent.add_child(part)

func _material(color: Color, glow: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.emission_enabled = true
    material.emission = glow
    material.metallic = 0.28
    material.roughness = 0.24
    return material
