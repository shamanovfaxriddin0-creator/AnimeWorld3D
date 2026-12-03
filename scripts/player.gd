extends CharacterBody3D

const MOVE_SPEED := 7.0
const JUMP_SPEED := 6.0
const GRAVITY := 18.0
const MOBILE_CONTROLS = preload("res://scripts/mobile_controls.gd")

var attack_timer := 0.0
var power_timer := 0.0
var energy := 100
var health := 100
var mobile_controls: CanvasLayer

func _ready() -> void:
    add_to_group("players")
    _build_body()
    _build_camera()
    _build_mobile_controls()

func _physics_process(delta: float) -> void:
    attack_timer = maxf(0.0, attack_timer - delta)
    power_timer = maxf(0.0, power_timer - delta)

    var x_axis := Input.get_axis("ui_left", "ui_right")
    var z_axis := Input.get_axis("ui_up", "ui_down")
    if Input.is_key_pressed(KEY_A): x_axis -= 1.0
    if Input.is_key_pressed(KEY_D): x_axis += 1.0
    if Input.is_key_pressed(KEY_W): z_axis -= 1.0
    if Input.is_key_pressed(KEY_S): z_axis += 1.0

    var move_dir := Vector3(x_axis, 0, z_axis).normalized()
    if move_dir.length() > 0.01:
        velocity.x = move_dir.x * MOVE_SPEED
        velocity.z = move_dir.z * MOVE_SPEED
        rotation.y = atan2(-move_dir.x, -move_dir.z)
    else:
        velocity.x = move_toward(velocity.x, 0, MOVE_SPEED * 5.0 * delta)
        velocity.z = move_toward(velocity.z, 0, MOVE_SPEED * 5.0 * delta)

    if not is_on_floor():
        velocity.y -= GRAVITY * delta
    elif Input.is_action_just_pressed("ui_accept"):
        velocity.y = JUMP_SPEED

    if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_J):
        _basic_attack()
    if Input.is_key_pressed(KEY_E):
        _elemental_burst()

    move_and_slide()

func _build_mobile_controls() -> void:
    mobile_controls = MOBILE_CONTROLS.new()
    add_child(mobile_controls)
    mobile_controls.attack_pressed.connect(_basic_attack)
    mobile_controls.power_pressed.connect(_elemental_burst)
    mobile_controls.jump_pressed.connect(_jump)

func _jump() -> void:
    if is_on_floor():
        velocity.y = JUMP_SPEED

func _build_body() -> void:
    var visual := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.5
    capsule.height = 2.0
    visual.mesh = capsule
    visual.position.y = 1.0
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.16, 0.30, 0.78)
    visual.material_override = material
    add_child(visual)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.5
    shape.height = 2.0
    collision.shape = shape
    collision.position.y = 1.0
    add_child(collision)

func _build_camera() -> void:
    var pivot := Node3D.new()
    pivot.position = Vector3(0, 2.0, 0)
    add_child(pivot)

    var camera := Camera3D.new()
    camera.position = Vector3(0, 3.5, 7.5)
    camera.rotation_degrees = Vector3(-18, 0, 0)
    camera.current = true
    pivot.add_child(camera)

func _basic_attack() -> void:
    if attack_timer > 0: return
    attack_timer = 0.6
    _damage_enemies(18, 3.0, 0.35)

func _elemental_burst() -> void:
    if power_timer > 0 or energy < 20: return
    power_timer = 2.5
    energy -= 20
    _damage_enemies(32, 6.0, -1.0)
    print("Flame Burst! Energy: ", energy)

func _damage_enemies(amount: int, radius: float, front_dot: float) -> void:
    for enemy in get_tree().get_nodes_in_group("enemies"):
        if not is_instance_valid(enemy):
            continue
        var offset: Vector3 = enemy.global_position - global_position
        var distance := offset.length()
        if distance > radius:
            continue
        if front_dot >= 0.0:
            var forward := -global_transform.basis.z
            if forward.dot(offset.normalized()) < front_dot:
                continue
        if enemy.has_method("take_damage"):
            enemy.take_damage(amount)

func take_damage(amount: int) -> void:
    health = maxi(0, health - amount)
    print("Player HP: ", health)
    if health == 0:
        print("You were defeated!")
