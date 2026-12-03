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
var health_bar: ProgressBar
var energy_bar: ProgressBar
var status_label: Label

func _ready() -> void:
    add_to_group("players")
    _build_body()
    _build_camera()
    _build_mobile_controls()
    _build_status_hud()

func _physics_process(delta: float) -> void:
    attack_timer = maxf(0.0, attack_timer - delta)
    _update_status_hud()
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
    _spawn_attack_effect()
    _damage_enemies(18, 3.0, 0.35)

func _elemental_burst() -> void:
    if power_timer > 0 or energy < 20: return
    power_timer = 2.5
    energy -= 20
    _spawn_burst_effect()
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

func _build_status_hud() -> void:
    var layer := CanvasLayer.new()
    layer.name = "PlayerStatusHUD"
    add_child(layer)

    var panel := PanelContainer.new()
    panel.position = Vector2(20, 54)
    panel.custom_minimum_size = Vector2(220, 76)
    layer.add_child(panel)

    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation", 5)
    panel.add_child(stack)

    var title := Label.new()
    title.text = "ADVENTURER"
    title.add_theme_font_size_override("font_size", 14)
    stack.add_child(title)

    health_bar = ProgressBar.new()
    health_bar.custom_minimum_size = Vector2(200, 16)
    health_bar.max_value = 100
    health_bar.value = health
    health_bar.show_percentage = false
    stack.add_child(health_bar)

    energy_bar = ProgressBar.new()
    energy_bar.custom_minimum_size = Vector2(200, 12)
    energy_bar.max_value = 100
    energy_bar.value = energy
    energy_bar.show_percentage = false
    stack.add_child(energy_bar)

    status_label = Label.new()
    status_label.text = "HP 100  |  ENERGY 100"
    status_label.add_theme_font_size_override("font_size", 12)
    layer.add_child(status_label)
    status_label.position = Vector2(24, 138)

func _update_status_hud() -> void:
    if is_instance_valid(health_bar):
        health_bar.value = health
    if is_instance_valid(energy_bar):
        energy_bar.value = energy
    if is_instance_valid(status_label):
        status_label.text = "HP %d  |  ENERGY %d" % [health, energy]

func _spawn_attack_effect() -> void:
    var slash := MeshInstance3D.new()
    var ring := TorusMesh.new()
    ring.inner_radius = 0.55
    ring.outer_radius = 0.72
    slash.mesh = ring
    slash.rotation_degrees.x = 90
    slash.position = global_position + Vector3(0, 1.0, 0) - global_transform.basis.z * 1.35
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.35, 0.82, 1.0)
    material.emission_enabled = true
    material.emission = Color(0.12, 0.55, 1.0)
    slash.material_override = material
    get_tree().current_scene.add_child(slash)
    var tween := slash.create_tween()
    tween.tween_property(slash, "scale", Vector3(1.8, 1.8, 1.8), 0.22)
    tween.tween_callback(slash.queue_free)

func _spawn_burst_effect() -> void:
    var burst := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 1.0
    sphere.height = 2.0
    burst.mesh = sphere
    burst.position = global_position + Vector3(0, 1.0, 0)
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(1.0, 0.28, 0.045, 0.42)
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.emission_enabled = true
    material.emission = Color(1.0, 0.16, 0.015)
    burst.material_override = material
    get_tree().current_scene.add_child(burst)
    var tween := burst.create_tween()
    tween.tween_property(burst, "scale", Vector3(6.0, 6.0, 6.0), 0.35)
    tween.tween_callback(burst.queue_free)
