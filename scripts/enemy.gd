extends CharacterBody3D

const MOVE_SPEED := 2.8
const GRAVITY := 18.0
var health := 60
var attack_cooldown := 0.0
var player: CharacterBody3D

func _ready() -> void:
    add_to_group("enemies")
    _build_visual()

func _physics_process(delta: float) -> void:
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    if not is_instance_valid(player):
        var players := get_tree().get_nodes_in_group("players")
        if not players.is_empty():
            player = players[0] as CharacterBody3D

    if is_instance_valid(player):
        var offset := player.global_position - global_position
        offset.y = 0.0
        if offset.length() > 1.8:
            var direction := offset.normalized()
            velocity.x = direction.x * MOVE_SPEED
            velocity.z = direction.z * MOVE_SPEED
            rotation.y = atan2(-direction.x, -direction.z)
        else:
            velocity.x = 0.0
            velocity.z = 0.0
            if attack_cooldown <= 0.0 and player.has_method("take_damage"):
                player.take_damage(8)
                attack_cooldown = 1.4

    if not is_on_floor():
        velocity.y -= GRAVITY * delta
    move_and_slide()

func take_damage(amount: int) -> void:
    health -= amount
    print("Enemy hit! HP: ", maxi(health, 0))
    if health <= 0:
        queue_free()

func _build_visual() -> void:
    var visual := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = 0.48
    mesh.height = 1.9
    visual.mesh = mesh
    visual.position.y = 0.95
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.72, 0.16, 0.12)
    material.roughness = 0.72
    visual.material_override = material
    add_child(visual)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.48
    shape.height = 1.9
    collision.shape = shape
    collision.position.y = 0.95
    add_child(collision)
