extends Node3D

var rider: Variant
var speed := 0.0
var heading := 0.0
var max_speed := 11.0
var acceleration := 7.0
var hull: MeshInstance3D
var wake_clock := 0.0

func _ready() -> void:
    add_to_group("boats")
    _build_boat()

func interact(player: Variant) -> void:
    if is_instance_valid(rider) and rider != player:
        return
    if is_instance_valid(rider) and rider == player:
        player.is_boating = false
        player.active_boat = null
        player.global_position = global_position + Vector3(-4.0, 1.85, 0)
        rider = null
        speed = 0.0
        return
    rider = player
    player.active_boat = self
    player.is_boating = true
    player.global_position = global_position + Vector3(0, 0.28, 0)
    player.velocity = Vector3.ZERO

func drive(direction: Vector3, delta: float) -> void:
    if not is_instance_valid(rider):
        speed = move_toward(speed, 0.0, acceleration * delta)
        return
    if direction.length() > 0.05:
        var desired_heading := atan2(-direction.x, -direction.z)
        heading = lerp_angle(heading, desired_heading, minf(1.0, delta * 2.8))
        speed = move_toward(speed, max_speed, acceleration * delta)
    else:
        speed = move_toward(speed, 0.0, acceleration * 0.45 * delta)
    rotation.y = heading
    global_position += -global_transform.basis.z * speed * delta
    global_position.y = -1.85 + sin(Time.get_ticks_msec() * 0.0018) * 0.12
    wake_clock += delta
    if is_instance_valid(rider):
        rider.global_position = global_position + Vector3(0, 0.28, 0)
        rider.velocity = Vector3.ZERO

func _build_boat() -> void:
    var wood := _mat(Color(0.34, 0.16, 0.075), 0.0)
    var trim := _mat(Color(0.82, 0.57, 0.22), 0.0)
    var sail := _mat(Color(0.88, 0.92, 0.96), 0.0)
    _box(Vector3(0, 0, 0), Vector3(2.8, 0.55, 5.0), wood)
    _box(Vector3(0, 0.28, -1.8), Vector3(2.2, 0.12, 0.25), trim)
    _box(Vector3(0, 0.28, 1.8), Vector3(2.2, 0.12, 0.25), trim)
    var mast := MeshInstance3D.new()
    var mast_mesh := CylinderMesh.new()
    mast_mesh.top_radius = 0.07
    mast_mesh.bottom_radius = 0.11
    mast_mesh.height = 4.2
    mast.mesh = mast_mesh
    mast.position = Vector3(0, 2.25, 0)
    mast.material_override = trim
    add_child(mast)
    var sail_mesh := PlaneMesh.new()
    sail_mesh.size = Vector2(2.5, 2.8)
    var sail_node := MeshInstance3D.new()
    sail_node.mesh = sail_mesh
    sail_node.position = Vector3(0, 2.45, -0.08)
    sail_node.rotation = Vector3(deg_to_rad(90), PI, 0)
    sail_node.material_override = sail
    add_child(sail_node)
    _box(Vector3(0, 0.52, 1.1), Vector3(1.0, 0.65, 0.8), wood)

func _box(point: Vector3, dimensions: Vector3, material: Material) -> void:
    var part := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    part.mesh = mesh
    part.position = point
    part.material_override = material
    add_child(part)

func _mat(color: Color, metallic_value: float) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = metallic_value
    material.roughness = 0.7
    return material
