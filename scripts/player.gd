extends CharacterBody3D

const MOVE_SPEED := 7.0
const SPRINT_SPEED := 10.5
const ENERGY_REGEN_PER_SECOND := 16.0
const SPRINT_ENERGY_PER_SECOND := 7.0
const DASH_COST := 18
const DASH_SPEED := 17.0
const DASH_DURATION := 0.18
const DASH_COOLDOWN := 1.0
const JUMP_SPEED := 6.0
const GRAVITY := 18.0
const MOBILE_CONTROLS = preload("res://scripts/mobile_controls.gd")
const ICE_DRAGON_SCRIPT = preload("res://scripts/ice_dragon.gd")
const SAVE_PATH := "user://animeworld_save.json"
const SAVE_BACKUP_PATH := "user://animeworld_save.backup.json"
const SAVE_VERSION := 1
const MAX_SAVED_COINS := 100000000
const MAX_SAVED_LEVEL := 999
const MAX_SAVED_ITEM_COUNT := 9999
const ALLOWED_SAVE_ITEMS := ["Small Potion", "Sea Scale", "Frost Crown", "Overlord Core", "Flame Core", "Sky Core"]

var _key_states: Dictionary = {}
var attack_timer := 0.0
var dash_timer := 0.0
var dash_cooldown := 0.0
var dash_direction := Vector3.ZERO
var sprinting := false
var mobile_sprinting := false
var energy_fraction := 0.0
var combo_window := 0.0
var combo_step := 0
var sword_root: Node3D
var sword_blade: MeshInstance3D
var sword_guard: MeshInstance3D
var heavy_blade_unlocked := false
var equipped_weapon := 0
var buy_weapon_button: Button
var equip_weapon_button: Button
var power_timer := 0.0
var energy := 100
var max_energy := 100
var health := 100
var max_health := 100
var level := 1
var xp := 0
var coins := 0
var inventory := {"Small Potion": 2}
var inventory_panel: PanelContainer
var inventory_label: Label
var potion_button: Button
var core_button: Button
var nova_button: Button
var overlord_nova_unlocked := false
var nova_cooldown := 0.0
var frost_nova_unlocked := false
var fire_nova_unlocked := false
var fire_nova_cooldown := 0.0
var fire_button: Button
var flame_core_button: Button
var sky_nova_unlocked := false
var sky_nova_cooldown := 0.0
var sky_button: Button
var sky_core_button: Button
var frost_nova_cooldown := 0.0
var frost_button: Button
var dragon_button: Button
var dragon_cooldown := 0.0
var active_ice_dragon: Variant
var is_boating := false
var active_boat: Node3D
var xp_bar: ProgressBar
var mobile_controls: CanvasLayer
var health_bar: ProgressBar
var energy_bar: ProgressBar
var status_label: Label
var combo_label: Label
var left_arm_pivot: Node3D
var right_arm_pivot: Node3D
var left_leg_pivot: Node3D
var right_leg_pivot: Node3D
var animation_clock := 0.0
var save_elapsed := 0.0
var is_defeated := false
var damage_overlay: ColorRect
var damage_flash_tween: Tween
var respawn_timer := 0.0
const RESPAWN_DELAY := 4.0
const STARTER_RESPAWN_POSITION := Vector3(0.0, 1.2, 0.0)
var camera_pivot: Node3D
var quest_label: Label
var island_quest_stage := 0
var island_quest_progress := 0
const CAMERA_TOUCH_SENSITIVITY := 0.006
const CAMERA_MOUSE_SENSITIVITY := 0.0035
const CAMERA_MIN_PITCH := -0.95
const CAMERA_MAX_PITCH := -0.08

func _ready() -> void:
    add_to_group("players")
    _load_game()
    _build_body()
    _build_camera()
    _build_mobile_controls()
    _build_status_hud()
    _refresh_inventory_ui()

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
        _save_game()

func _physics_process(delta: float) -> void:
    if is_defeated:
        respawn_timer = maxf(0.0, respawn_timer - delta)
        velocity = Vector3.ZERO
        _update_status_hud()
        if respawn_timer <= 0.0:
            _respawn_player()
        return
    save_elapsed += delta
    if save_elapsed >= 10.0:
        save_elapsed = 0.0
        _save_game()
    attack_timer = maxf(0.0, attack_timer - delta)
    dash_timer = maxf(0.0, dash_timer - delta)
    dash_cooldown = maxf(0.0, dash_cooldown - delta)
    var local_energy_authority := multiplayer.multiplayer_peer is OfflineMultiplayerPeer or multiplayer.is_server()
    if local_energy_authority:
        if sprinting and energy > 0:
            energy_fraction -= SPRINT_ENERGY_PER_SECOND * delta
        elif not sprinting and power_timer <= 0.0 and energy < max_energy:
            energy_fraction += ENERGY_REGEN_PER_SECOND * delta
        while energy_fraction >= 1.0 and energy < max_energy:
            energy += 1
            energy_fraction -= 1.0
        while energy_fraction <= -1.0 and energy > 0:
            energy -= 1
            energy_fraction += 1.0
        if energy <= 0 or energy >= max_energy:
            energy_fraction = 0.0
    _update_status_hud()
    _animate_character(delta)
    if is_instance_valid(camera_pivot):
        camera_pivot.global_position = global_position + Vector3(0, 2.0, 0)
    power_timer = maxf(0.0, power_timer - delta)
    nova_cooldown = maxf(0.0, nova_cooldown - delta)
    frost_nova_cooldown = maxf(0.0, frost_nova_cooldown - delta)
    fire_nova_cooldown = maxf(0.0, fire_nova_cooldown - delta)
    sky_nova_cooldown = maxf(0.0, sky_nova_cooldown - delta)
    dragon_cooldown = maxf(0.0, dragon_cooldown - delta)
    combo_window = maxf(0.0, combo_window - delta)
    if combo_window <= 0.0:
        combo_step = 0
        if is_instance_valid(combo_label):
            combo_label.visible = false

    var x_axis := Input.get_axis("ui_left", "ui_right")
    var z_axis := Input.get_axis("ui_up", "ui_down")
    if Input.is_key_pressed(KEY_A): x_axis -= 1.0
    if Input.is_key_pressed(KEY_D): x_axis += 1.0
    if Input.is_key_pressed(KEY_W): z_axis -= 1.0
    if Input.is_key_pressed(KEY_S): z_axis += 1.0

    var camera_basis := camera_pivot.global_transform.basis if is_instance_valid(camera_pivot) else global_transform.basis
    var camera_right := Vector3(camera_basis.x.x, 0.0, camera_basis.x.z).normalized()
    var camera_forward := Vector3(camera_basis.z.x, 0.0, camera_basis.z.z).normalized()
    var move_dir := (camera_right * x_axis + camera_forward * z_axis).normalized()
    var current_speed := SPRINT_SPEED if sprinting and energy > 0 else MOVE_SPEED
    if is_boating and is_instance_valid(active_boat):
        if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
            active_boat.drive(move_dir, delta)
        elif has_node("/root/NetworkManager"):
            NetworkManager.submit_boat_input(move_dir)
        velocity = Vector3.ZERO
    else:
        if dash_timer > 0.0:
            velocity.x = dash_direction.x * DASH_SPEED
            velocity.z = dash_direction.z * DASH_SPEED
        elif move_dir.length() > 0.01:
            velocity.x = move_dir.x * current_speed
            velocity.z = move_dir.z * current_speed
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
    if _key_just_pressed(KEY_I):
        _toggle_inventory()
    if _key_just_pressed(KEY_F):
        _interact_nearby()
    if _key_just_pressed(KEY_K):
        _switch_weapon()
    if _key_just_pressed(KEY_R):
        _overlord_nova()
    if _key_just_pressed(KEY_T):
        _ice_nova()
    if _key_just_pressed(KEY_Y):
        _fire_nova()
    if _key_just_pressed(KEY_U):
        _sky_nova()
    if _key_just_pressed(KEY_G):
        _summon_ice_dragon()
    sprinting = Input.is_key_pressed(KEY_SHIFT) or mobile_sprinting
    if _key_just_pressed(KEY_Q):
        _dash()

    if not is_boating:
        move_and_slide()

func _key_just_pressed(keycode: int) -> bool:
    var key_name := str(keycode)
    var pressed := Input.is_key_pressed(keycode)
    var was_pressed: bool = _key_states.get(key_name, false)
    _key_states[key_name] = pressed
    return pressed and not was_pressed

func _key_just_released(keycode: int) -> bool:
    var key_name := str(keycode)
    var pressed := Input.is_key_pressed(keycode)
    var was_pressed: bool = _key_states.get(key_name, false)
    _key_states[key_name] = pressed
    return was_pressed and not pressed

func _build_mobile_controls() -> void:
    mobile_controls = MOBILE_CONTROLS.new()
    add_child(mobile_controls)
    mobile_controls.attack_pressed.connect(_basic_attack)
    mobile_controls.power_pressed.connect(_elemental_burst)
    mobile_controls.jump_pressed.connect(_jump)
    mobile_controls.weapon_switch_pressed.connect(_switch_weapon)
    mobile_controls.nova_pressed.connect(_overlord_nova)
    mobile_controls.dash_pressed.connect(_dash)
    mobile_controls.sprint_changed.connect(_set_sprinting)
    mobile_controls.camera_dragged.connect(_rotate_camera)
    mobile_controls.interact_pressed.connect(_interact_nearby)

func _interact_nearby() -> void:
    if is_boating and is_instance_valid(active_boat):
        active_boat.interact(self)
        return
    var closest_boat: Node3D
    var boat_distance := 5.5
    for boat in get_tree().get_nodes_in_group("boats"):
        if not is_instance_valid(boat):
            continue
        var distance := global_position.distance_to(boat.global_position)
        if distance <= boat_distance:
            boat_distance = distance
            closest_boat = boat
    if is_instance_valid(closest_boat):
        closest_boat.interact(self)
        return
    var closest_npc: Node3D
    var closest_distance := 5.0
    for npc in get_tree().get_nodes_in_group("quest_npcs"):
        if not is_instance_valid(npc):
            continue
        var distance := global_position.distance_to(npc.global_position)
        if distance <= closest_distance:
            closest_distance = distance
            closest_npc = npc
    if is_instance_valid(closest_npc) and closest_npc.has_method("interact"):
        closest_npc.interact(self)

func accept_island_quest() -> void:
    if island_quest_stage != 0:
        return
    island_quest_stage = 1
    island_quest_progress = 0
    _update_quest_ui()
    _save_game()

func on_raider_defeated() -> void:
    if island_quest_stage != 1 or island_quest_progress >= 3:
        return
    island_quest_progress += 1
    _update_quest_ui()
    _save_game()

func complete_island_quest() -> void:
    if island_quest_stage != 1 or island_quest_progress < 3:
        return
    island_quest_stage = 2
    if multiplayer.multiplayer_peer is OfflineMultiplayerPeer or multiplayer.is_server():
        gain_xp(100)
        add_coins(75)
    else:
        _apply_xp(100)
        _apply_coins(75)
    _update_quest_ui()
    _save_game()

func _update_quest_ui() -> void:
    if not is_instance_valid(quest_label):
        return
    if island_quest_stage == 0:
        quest_label.text = "ISLAND QUEST\nTalk to the Island Guide"
    elif island_quest_stage == 1:
        quest_label.text = "ISLAND QUEST\nDefeat Raiders: %d/3" % island_quest_progress
    else:
        quest_label.text = "QUEST COMPLETE\nIsland protected!  +100 XP  +75 Coins"

func _jump() -> void:
    if is_on_floor():
        velocity.y = JUMP_SPEED

func _set_sprinting(active: bool) -> void:
    mobile_sprinting = active
    sprinting = Input.is_key_pressed(KEY_SHIFT) or mobile_sprinting

func _dash() -> void:
    if not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer) and not multiplayer.is_server():
        NetworkManager.request_server_dash()
        return
    if dash_cooldown > 0.0 or energy < DASH_COST:
        return
    var input_x := Input.get_axis("ui_left", "ui_right")
    var input_z := Input.get_axis("ui_up", "ui_down")
    if Input.is_key_pressed(KEY_A): input_x -= 1.0
    if Input.is_key_pressed(KEY_D): input_x += 1.0
    if Input.is_key_pressed(KEY_W): input_z -= 1.0
    if Input.is_key_pressed(KEY_S): input_z += 1.0
    var camera_basis := camera_pivot.global_transform.basis if is_instance_valid(camera_pivot) else global_transform.basis
    var camera_right := Vector3(camera_basis.x.x, 0.0, camera_basis.x.z).normalized()
    var camera_forward := Vector3(camera_basis.z.x, 0.0, camera_basis.z.z).normalized()
    var direction := (camera_right * input_x + camera_forward * input_z).normalized()
    if direction.length() < 0.01:
        direction = -global_transform.basis.z
    dash_direction = direction.normalized()
    rotation.y = atan2(-dash_direction.x, -dash_direction.z)
    dash_timer = DASH_DURATION
    dash_cooldown = DASH_COOLDOWN
    energy -= DASH_COST
    _update_status_hud()
    _save_game()

func apply_server_dash(direction: Vector3, current_energy: int) -> void:
    if direction.is_finite() and direction.length() > 0.01:
        dash_direction = direction.normalized()
        rotation.y = atan2(-dash_direction.x, -dash_direction.z)
        dash_timer = DASH_DURATION
        dash_cooldown = DASH_COOLDOWN
    apply_server_energy(current_energy)

func _build_body() -> void:
    var outfit := Color(0.10, 0.22, 0.62)
    var trim := Color(0.92, 0.72, 0.24)
    var skin := Color(0.91, 0.67, 0.49)
    var hair := Color(0.10, 0.075, 0.16)

    _make_capsule(self, 0.38, 0.92, Vector3(0, 1.05, 0), outfit)
    _make_sphere(self, Vector3(0, 1.82, 0), Vector3(0.34, 0.38, 0.31), skin)
    _make_sphere(self, Vector3(0, 2.02, 0.015), Vector3(0.36, 0.25, 0.34), hair)
    _make_sphere(self, Vector3(-0.23, 2.12, -0.13), Vector3(0.17, 0.22, 0.16), hair)
    _make_sphere(self, Vector3(0.02, 2.18, -0.18), Vector3(0.17, 0.23, 0.16), hair)
    _make_sphere(self, Vector3(0.24, 2.10, -0.10), Vector3(0.16, 0.20, 0.15), hair)

    var eye_color := Color(0.08, 0.12, 0.20)
    _make_sphere(self, Vector3(-0.12, 1.86, -0.285), Vector3(0.045, 0.065, 0.025), eye_color)
    _make_sphere(self, Vector3(0.12, 1.86, -0.285), Vector3(0.045, 0.065, 0.025), eye_color)
    _make_sphere(self, Vector3(0, 1.58, -0.01), Vector3(0.43, 0.08, 0.37), trim)

    left_arm_pivot = Node3D.new()
    left_arm_pivot.position = Vector3(-0.43, 1.42, 0)
    add_child(left_arm_pivot)
    _make_capsule(left_arm_pivot, 0.13, 0.68, Vector3(0, -0.30, 0), outfit)
    _make_sphere(left_arm_pivot, Vector3(0, -0.66, 0), Vector3(0.14, 0.14, 0.14), skin)

    right_arm_pivot = Node3D.new()
    right_arm_pivot.position = Vector3(0.43, 1.42, 0)
    add_child(right_arm_pivot)
    _make_capsule(right_arm_pivot, 0.13, 0.68, Vector3(0, -0.30, 0), outfit)
    _make_sphere(right_arm_pivot, Vector3(0, -0.66, 0), Vector3(0.14, 0.14, 0.14), skin)
    _build_sword()

    left_leg_pivot = Node3D.new()
    left_leg_pivot.position = Vector3(-0.19, 0.72, 0)
    add_child(left_leg_pivot)
    _make_capsule(left_leg_pivot, 0.16, 0.72, Vector3(0, -0.32, 0), Color(0.12, 0.14, 0.23))
    _make_sphere(left_leg_pivot, Vector3(0, -0.67, -0.07), Vector3(0.18, 0.12, 0.27), Color(0.08, 0.09, 0.13))

    right_leg_pivot = Node3D.new()
    right_leg_pivot.position = Vector3(0.19, 0.72, 0)
    add_child(right_leg_pivot)
    _make_capsule(right_leg_pivot, 0.16, 0.72, Vector3(0, -0.32, 0), Color(0.12, 0.14, 0.23))
    _make_sphere(right_leg_pivot, Vector3(0, -0.67, -0.07), Vector3(0.18, 0.12, 0.27), Color(0.08, 0.09, 0.13))

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.42
    shape.height = 2.15
    collision.shape = shape
    collision.position.y = 1.05
    add_child(collision)

func _make_capsule(parent: Node3D, radius: float, height: float, point: Vector3, color: Color) -> MeshInstance3D:
    var visual := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = height
    visual.mesh = mesh
    visual.position = point
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.72
    visual.material_override = material
    parent.add_child(visual)
    return visual

func _make_sphere(parent: Node3D, point: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var visual := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 0.5
    mesh.height = 1.0
    visual.mesh = mesh
    visual.position = point
    visual.scale = size * 2.0
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.68
    visual.material_override = material
    parent.add_child(visual)
    return visual

func _animate_character(delta: float) -> void:
    animation_clock += delta
    var horizontal_speed := Vector2(velocity.x, velocity.z).length()
    var moving := horizontal_speed > 0.25 and is_on_floor()
    var blend := clampf(horizontal_speed / MOVE_SPEED, 0.0, 1.0)
    var swing := sin(animation_clock * 10.0) * 0.62 * blend
    if is_instance_valid(left_arm_pivot):
        left_arm_pivot.rotation.x = lerpf(left_arm_pivot.rotation.x, swing, delta * 12.0)
    if is_instance_valid(right_arm_pivot):
        right_arm_pivot.rotation.x = lerpf(right_arm_pivot.rotation.x, -swing, delta * 12.0)
    if is_instance_valid(left_leg_pivot):
        left_leg_pivot.rotation.x = lerpf(left_leg_pivot.rotation.x, -swing, delta * 12.0)
    if is_instance_valid(right_leg_pivot):
        right_leg_pivot.rotation.x = lerpf(right_leg_pivot.rotation.x, swing, delta * 12.0)
    if not moving:
        if is_instance_valid(left_arm_pivot):
            left_arm_pivot.rotation.x = lerpf(left_arm_pivot.rotation.x, 0.0, delta * 8.0)
        if is_instance_valid(right_arm_pivot):
            right_arm_pivot.rotation.x = lerpf(right_arm_pivot.rotation.x, 0.0, delta * 8.0)

func _build_camera() -> void:
    camera_pivot = Node3D.new()
    camera_pivot.name = "CameraPivot"
    camera_pivot.position = Vector3(0, 2.0, 0)
    camera_pivot.rotation.x = deg_to_rad(-18.0)
    add_child(camera_pivot)
    camera_pivot.top_level = true
    camera_pivot.global_position = global_position + Vector3(0, 2.0, 0)

    var camera := Camera3D.new()
    camera.position = Vector3(0, 3.5, 7.5)
    camera.current = true
    camera_pivot.add_child(camera)

func _rotate_camera(relative: Vector2) -> void:
    if not is_instance_valid(camera_pivot):
        return
    camera_pivot.rotation.y -= relative.x * CAMERA_TOUCH_SENSITIVITY
    camera_pivot.rotation.x = clampf(
        camera_pivot.rotation.x - relative.y * CAMERA_TOUCH_SENSITIVITY,
        CAMERA_MIN_PITCH,
        CAMERA_MAX_PITCH
    )

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
        var motion := event as InputEventMouseMotion
        _rotate_camera(motion.relative / CAMERA_TOUCH_SENSITIVITY * CAMERA_MOUSE_SENSITIVITY)


func _build_sword() -> void:
    sword_root = Node3D.new()
    sword_root.name = "WeaponVisual"
    sword_root.position = Vector3(0.02, -0.70, -0.10)
    sword_root.rotation_degrees.z = -12
    right_arm_pivot.add_child(sword_root)

    sword_blade = MeshInstance3D.new()
    var blade_mesh := BoxMesh.new()
    blade_mesh.size = Vector3(0.10, 0.92, 0.055)
    sword_blade.mesh = blade_mesh
    sword_blade.position = Vector3(0, -0.52, -0.02)
    var blade_material := StandardMaterial3D.new()
    blade_material.metallic = 0.82
    blade_material.roughness = 0.22
    blade_material.emission_enabled = true
    sword_blade.material_override = blade_material
    sword_root.add_child(sword_blade)

    sword_guard = MeshInstance3D.new()
    var guard_mesh := BoxMesh.new()
    guard_mesh.size = Vector3(0.34, 0.075, 0.10)
    sword_guard.mesh = guard_mesh
    sword_guard.position = Vector3(0, -0.06, -0.02)
    var gold := StandardMaterial3D.new()
    gold.albedo_color = Color(0.95, 0.68, 0.18)
    gold.metallic = 0.72
    gold.roughness = 0.28
    sword_guard.material_override = gold
    sword_root.add_child(sword_guard)

    var grip := MeshInstance3D.new()
    var grip_mesh := CylinderMesh.new()
    grip_mesh.top_radius = 0.045
    grip_mesh.bottom_radius = 0.045
    grip_mesh.height = 0.28
    grip.mesh = grip_mesh
    grip.position = Vector3(0, 0.13, -0.02)
    var grip_material := StandardMaterial3D.new()
    grip_material.albedo_color = Color(0.16, 0.08, 0.045)
    grip.material_override = grip_material
    sword_root.add_child(grip)
    _refresh_weapon_visual()

func _refresh_weapon_visual() -> void:
    if not is_instance_valid(sword_blade) or not is_instance_valid(sword_guard):
        return
    var blade_mesh := sword_blade.mesh as BoxMesh
    var guard_mesh := sword_guard.mesh as BoxMesh
    var blade_material := sword_blade.material_override as StandardMaterial3D
    if equipped_weapon == 1:
        sword_root.name = "HeavyBlade"
        blade_mesh.size = Vector3(0.17, 1.18, 0.075)
        sword_blade.position = Vector3(0, -0.64, -0.02)
        blade_material.albedo_color = Color(0.78, 0.34, 0.20)
        blade_material.emission = Color(0.52, 0.10, 0.035)
        guard_mesh.size = Vector3(0.44, 0.10, 0.12)
    else:
        sword_root.name = "StarterSword"
        blade_mesh.size = Vector3(0.10, 0.92, 0.055)
        sword_blade.position = Vector3(0, -0.52, -0.02)
        blade_material.albedo_color = Color(0.72, 0.86, 1.0)
        blade_material.emission = Color(0.12, 0.28, 0.48)
        guard_mesh.size = Vector3(0.34, 0.075, 0.10)

func _can_spend_progression_locally() -> bool:
    if multiplayer.multiplayer_peer is OfflineMultiplayerPeer or multiplayer.is_server():
        return true
    print("Shop and item use are temporarily host-only in multiplayer until server-side inventory transactions are implemented.")
    return false

func _purchase_heavy_blade() -> void:
    if not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer) and not multiplayer.is_server():
        if has_node("/root/NetworkManager"):
            NetworkManager.request_heavy_blade_purchase()
        return
    if not _can_spend_progression_locally():
        return
    if heavy_blade_unlocked:
        return
    if coins < 100:
        print("You need 100 coins to buy the Heavy Blade.")
        return
    coins -= 100
    heavy_blade_unlocked = true
    equipped_weapon = 1
    _refresh_weapon_visual()
    _update_status_hud()
    _save_game()
    print("Heavy Blade unlocked and equipped!")

func apply_server_heavy_blade_purchase(new_coin_balance: int) -> void:
    if new_coin_balance < 0 or new_coin_balance > MAX_SAVED_COINS:
        return
    coins = new_coin_balance
    heavy_blade_unlocked = true
    equipped_weapon = 1
    _refresh_weapon_visual()
    _update_status_hud()
    _save_game()
    print("Heavy Blade purchased from the host server!")

func _switch_weapon() -> void:
    if not heavy_blade_unlocked:
        print("Unlock the Heavy Blade first.")
        return
    equipped_weapon = 1 - equipped_weapon
    _refresh_weapon_visual()
    _update_status_hud()
    _save_game()
    print("Equipped: ", "Heavy Blade" if equipped_weapon == 1 else "Starter Sword")

func _update_combo_feedback() -> void:
    if not is_instance_valid(combo_label):
        return
    combo_label.visible = true
    combo_label.text = "COMBO  %d / 3" % combo_step
    combo_label.add_theme_color_override("font_color", Color(1.0, 0.36, 0.18) if combo_step == 3 else Color(1.0, 0.82, 0.30))
    combo_label.scale = Vector2.ONE * (1.18 if combo_step == 3 else 1.0)
    var tween := create_tween()
    tween.tween_property(combo_label, "scale", Vector2.ONE, 0.12)

func _basic_attack() -> void:
    if attack_timer > 0:
        return
    if combo_window <= 0.0:
        combo_step = 0
    combo_step = (combo_step % 3) + 1
    combo_window = 1.15
    _update_combo_feedback()
    attack_timer = 0.48 if equipped_weapon == 0 else 0.68
    var damage := 16 if equipped_weapon == 0 else 24
    var radius := 3.0 if equipped_weapon == 0 else 3.4
    if combo_step == 2:
        damage = 20 if equipped_weapon == 0 else 30
        radius = 3.3 if equipped_weapon == 0 else 3.8
    elif combo_step == 3:
        damage = 28 if equipped_weapon == 0 else 42
        radius = 3.8 if equipped_weapon == 0 else 4.3
    _play_sword_swing(combo_step)
    _spawn_attack_effect(combo_step)
    _damage_enemies(damage, radius, 0.25)
    print("Sword combo ", combo_step, " | Damage: ", damage)

func _play_sword_swing(step: int) -> void:
    if not is_instance_valid(sword_root):
        return
    var target := -1.05 if step == 1 else (0.72 if step == 2 else -1.42)
    if equipped_weapon == 1:
        target *= 0.82
    var tween := create_tween()
    tween.tween_property(sword_root, "rotation:z", target, 0.12)
    tween.tween_property(sword_root, "rotation:z", deg_to_rad(-12.0), 0.24)

func _elemental_burst() -> void:
    if power_timer > 0 or energy < 20: return
    power_timer = 2.5
    energy -= 20
    _spawn_burst_effect()
    _damage_enemies(32, 6.0, -1.0)
    print("Flame Burst! Energy: ", energy)

func _damage_enemies(amount: int, radius: float, front_dot: float, network_ability: String = "") -> void:
    if not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer) and not multiplayer.is_server() and not network_ability.is_empty():
        NetworkManager.request_elemental_ability(network_ability)
        return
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
            if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
                enemy.take_damage(amount)
            elif enemy.has_method("get_network_health"):
                NetworkManager.request_enemy_damage(enemy, amount, radius, front_dot)

func gain_xp(amount: int) -> void:
    if amount <= 0 or (not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer) and not multiplayer.is_server()):
        return
    _apply_xp(amount)

func _apply_xp(amount: int) -> void:
    if amount <= 0:
        return
    xp += amount
    var required := _xp_to_next_level()
    while xp >= required:
        xp -= required
        level += 1
        max_health += 15
        max_energy += 10
        health = max_health
        energy = max_energy
        print("LEVEL UP! Level ", level)
        required = _xp_to_next_level()
    _update_status_hud()
    _save_game()

func _xp_to_next_level() -> int:
    return 100 + (level - 1) * 50

func add_coins(amount: int) -> void:
    if amount <= 0 or (not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer) and not multiplayer.is_server()):
        return
    _apply_coins(amount)

func _apply_coins(amount: int) -> void:
    if amount <= 0:
        return
    coins += amount
    _update_status_hud()
    _save_game()

func apply_authoritative_combat_reward(reward_xp: int, reward_coins: int, reward_item: String, counts_as_raider: bool = true) -> void:
    if reward_xp < 0 or reward_coins < 0 or reward_xp > 1000 or reward_coins > 1000:
        return
    _apply_xp(reward_xp)
    _apply_coins(reward_coins)
    if not reward_item.is_empty():
        add_item(reward_item, 1, true)
    if counts_as_raider:
        on_raider_defeated()

func use_small_potion() -> void:
    if not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer) and not multiplayer.is_server():
        if health < max_health and int(inventory.get("Small Potion", 0)) > 0 and has_node("/root/NetworkManager"):
            NetworkManager.request_small_potion_use()
        return
    if not _can_spend_progression_locally():
        return
    var count := int(inventory.get("Small Potion", 0))
    if count <= 0 or health >= max_health:
        return
    inventory["Small Potion"] = count - 1
    health = mini(max_health, health + 40)
    if int(inventory["Small Potion"]) <= 0:
        inventory.erase("Small Potion")
    _refresh_inventory_ui()
    _update_status_hud()
    _save_game()
    print("Small Potion used. HP: ", health)

func apply_server_potion_use(new_count: int, new_health: int) -> void:
    if new_count < 0 or new_count > MAX_SAVED_ITEM_COUNT:
        return
    var local_count := int(inventory.get("Small Potion", 0))
    if local_count > 0:
        inventory["Small Potion"] = local_count - 1
        if int(inventory["Small Potion"]) <= 0:
            inventory.erase("Small Potion")
    health = clampi(new_health, 0, max_health)
    _refresh_inventory_ui()
    _update_status_hud()
    _save_game()
    print("Host approved Small Potion use. HP: ", health)

func _unlock_overlord_nova() -> void:
    if not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer) and not multiplayer.is_server():
        if not overlord_nova_unlocked and int(inventory.get("Overlord Core", 0)) > 0 and has_node("/root/NetworkManager"):
            NetworkManager.request_ability_unlock("overlord_nova_unlocked", "Overlord Core")
        return
    if not _can_spend_progression_locally():
        return
    if overlord_nova_unlocked:
        return
    var cores := int(inventory.get("Overlord Core", 0))
    if cores < 1:
        return
    inventory["Overlord Core"] = cores - 1
    if int(inventory["Overlord Core"]) <= 0:
        inventory.erase("Overlord Core")
    overlord_nova_unlocked = true
    _refresh_inventory_ui()
    _update_status_hud()
    _save_game()
    print("Overlord Nova unlocked! Press R or use the HUD button.")

func apply_server_ability_unlock(ability_name: String, item_name: String) -> void:
    var expected_item := ""
    match ability_name:
        "overlord_nova_unlocked":
            expected_item = "Overlord Core"
        "frost_nova_unlocked":
            expected_item = "Frost Crown"
        "fire_nova_unlocked":
            expected_item = "Flame Core"
        "sky_nova_unlocked":
            expected_item = "Sky Core"
        _:
            return
    if item_name != expected_item:
        return
    var item_count := int(inventory.get(item_name, 0))
    if item_count > 0:
        inventory[item_name] = item_count - 1
        if int(inventory[item_name]) <= 0:
            inventory.erase(item_name)
    match ability_name:
        "overlord_nova_unlocked":
            overlord_nova_unlocked = true
        "frost_nova_unlocked":
            frost_nova_unlocked = true
        "fire_nova_unlocked":
            fire_nova_unlocked = true
        "sky_nova_unlocked":
            sky_nova_unlocked = true
    _refresh_inventory_ui()
    _update_status_hud()
    _save_game()
    print("Host approved ability unlock: ", ability_name)

func _summon_ice_dragon() -> void:
    if not frost_nova_unlocked or dragon_cooldown > 0.0 or is_instance_valid(active_ice_dragon):
        return
    active_ice_dragon = ICE_DRAGON_SCRIPT.new()
    active_ice_dragon.owner_player = self
    get_tree().current_scene.add_child(active_ice_dragon)
    active_ice_dragon.global_position = global_position + Vector3(0, 2.2, 2.6)
    dragon_cooldown = 45.0
    _update_status_hud()
    print("ICE DRAGON SUMMONED! It will fight beside you for 25 seconds.")

func _frost_button_pressed() -> void:
    if frost_nova_unlocked:
        _ice_nova()
    else:
        _unlock_frost_nova()

func _unlock_frost_nova() -> void:
    if not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer) and not multiplayer.is_server():
        if not frost_nova_unlocked and int(inventory.get("Frost Crown", 0)) > 0 and has_node("/root/NetworkManager"):
            NetworkManager.request_ability_unlock("frost_nova_unlocked", "Frost Crown")
        return
    if not _can_spend_progression_locally():
        return
    if frost_nova_unlocked:
        return
    var crowns := int(inventory.get("Frost Crown", 0))
    if crowns < 1:
        return
    inventory["Frost Crown"] = crowns - 1
    if int(inventory["Frost Crown"]) <= 0:
        inventory.erase("Frost Crown")
    frost_nova_unlocked = true
    _refresh_inventory_ui()
    _update_status_hud()
    _save_game()
    print("Glacier Nova unlocked! Press T or use the HUD button.")

func _unlock_sky_nova() -> void:
    if not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer) and not multiplayer.is_server():
        if not sky_nova_unlocked and int(inventory.get("Sky Core", 0)) > 0 and has_node("/root/NetworkManager"):
            NetworkManager.request_ability_unlock("sky_nova_unlocked", "Sky Core")
        return
    if not _can_spend_progression_locally():
        return
    if sky_nova_unlocked or int(inventory.get("Sky Core", 0)) < 1:
        return
    inventory["Sky Core"] = int(inventory["Sky Core"]) - 1
    if int(inventory["Sky Core"]) <= 0:
        inventory.erase("Sky Core")
    sky_nova_unlocked = true
    _refresh_inventory_ui()
    _update_status_hud()
    _save_game()
    print("SKY NOVA UNLOCKED! Press U or use the HUD button.")

func _sky_nova() -> void:
    if not sky_nova_unlocked or sky_nova_cooldown > 0.0 or energy < 60:
        return
    energy -= 60
    sky_nova_cooldown = 17.0
    _spawn_sky_nova_effect()
    _damage_enemies(135, 10.0, -1.0, "sky_nova_unlocked")
    _update_status_hud()
    _save_game()
    print("SKY NOVA! 135 wind damage in a 10m radius.")

func _spawn_sky_nova_effect() -> void:
    var nova := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 1.0
    sphere.height = 2.0
    nova.mesh = sphere
    nova.position = global_position + Vector3(0, 1.0, 0)
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.3, 0.86, 1.0, 0.38)
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.emission_enabled = true
    material.emission = Color(0.12, 0.68, 1.0)
    nova.material_override = material
    get_tree().current_scene.add_child(nova)
    var tween := nova.create_tween()
    tween.tween_property(nova, "scale", Vector3(10.0, 10.0, 10.0), 0.6)
    tween.tween_callback(nova.queue_free)

func _unlock_fire_nova() -> void:
    if not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer) and not multiplayer.is_server():
        if not fire_nova_unlocked and int(inventory.get("Flame Core", 0)) > 0 and has_node("/root/NetworkManager"):
            NetworkManager.request_ability_unlock("fire_nova_unlocked", "Flame Core")
        return
    if not _can_spend_progression_locally():
        return
    if fire_nova_unlocked or int(inventory.get("Flame Core", 0)) < 1:
        return
    inventory["Flame Core"] = int(inventory["Flame Core"]) - 1
    if int(inventory["Flame Core"]) <= 0:
        inventory.erase("Flame Core")
    fire_nova_unlocked = true
    _refresh_inventory_ui()
    _update_status_hud()
    _save_game()
    print("FIRE NOVA UNLOCKED!")

func _fire_nova() -> void:
    if not fire_nova_unlocked or fire_nova_cooldown > 0.0 or energy < 50:
        return
    energy -= 50
    fire_nova_cooldown = 15.0
    _spawn_fire_nova_effect()
    _damage_enemies(115, 9.0, -1.0, "fire_nova_unlocked")
    _update_status_hud()
    _save_game()
    print("FIRE NOVA! 115 fire damage in a 9m radius.")

func _spawn_fire_nova_effect() -> void:
    var nova := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 1.0
    sphere.height = 2.0
    nova.mesh = sphere
    nova.position = global_position + Vector3(0, 1.0, 0)
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(1.0, 0.24, 0.025, 0.42)
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.emission_enabled = true
    material.emission = Color(1.0, 0.12, 0.0)
    nova.material_override = material
    get_tree().current_scene.add_child(nova)
    var tween := nova.create_tween()
    tween.tween_property(nova, "scale", Vector3(9.0, 9.0, 9.0), 0.5)
    tween.tween_callback(nova.queue_free)

func _ice_nova() -> void:
    if not frost_nova_unlocked or frost_nova_cooldown > 0.0 or energy < 45:
        return
    energy -= 45
    frost_nova_cooldown = 14.0
    _spawn_ice_nova_effect()
    _damage_enemies(95, 8.0, -1.0, "frost_nova_unlocked")
    _update_status_hud()
    _save_game()
    print("GLACIER NOVA! 95 ice damage in an 8m radius.")

func _spawn_ice_nova_effect() -> void:
    var nova := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 1.0
    sphere.height = 2.0
    nova.mesh = sphere
    nova.position = global_position + Vector3(0, 1.0, 0)
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.25, 0.82, 1.0, 0.38)
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.emission_enabled = true
    material.emission = Color(0.12, 0.72, 1.0)
    nova.material_override = material
    get_tree().current_scene.add_child(nova)
    var tween := nova.create_tween()
    tween.tween_property(nova, "scale", Vector3(8.0, 8.0, 8.0), 0.55)
    tween.tween_callback(nova.queue_free)

func _overlord_nova() -> void:
    if not overlord_nova_unlocked or nova_cooldown > 0.0 or energy < 40:
        return
    energy -= 40
    nova_cooldown = 12.0
    _spawn_nova_effect()
    _damage_enemies(70, 8.0, -1.0, "overlord_nova_unlocked")
    _update_status_hud()
    print("OVERLORD NOVA! 70 damage in an 8m radius.")

func add_item(item_name: String, amount: int = 1, authoritative: bool = false) -> void:
    if not ALLOWED_SAVE_ITEMS.has(item_name):
        push_warning("Rejected unknown inventory item: %s" % item_name)
        return
    if amount <= 0 or amount > MAX_SAVED_ITEM_COUNT:
        return
    if not authoritative and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer) and not multiplayer.is_server():
        return
    var current_count := int(inventory.get(item_name, 0))
    if current_count < 0 or current_count > MAX_SAVED_ITEM_COUNT - amount:
        return
    inventory[item_name] = current_count + amount
    _refresh_inventory_ui()
    _save_game()

func _toggle_inventory() -> void:
    if is_instance_valid(inventory_panel):
        inventory_panel.visible = not inventory_panel.visible

func _refresh_inventory_ui() -> void:
    if not is_instance_valid(inventory_label):
        return
    var lines := ["INVENTORY"]
    for item_name in inventory.keys():
        lines.append("%s  x%d" % [item_name, int(inventory[item_name])])
    if inventory.size() == 0:
        lines.append("Empty")
    inventory_label.text = "\n".join(lines)
    if is_instance_valid(potion_button):
        potion_button.disabled = int(inventory.get("Small Potion", 0)) <= 0 or health >= max_health
    if is_instance_valid(core_button):
        core_button.disabled = overlord_nova_unlocked or int(inventory.get("Overlord Core", 0)) < 1
        core_button.text = "OVERLORD NOVA UNLOCKED" if overlord_nova_unlocked else "USE CORE: UNLOCK NOVA"
    if is_instance_valid(nova_button):
        nova_button.disabled = not overlord_nova_unlocked or nova_cooldown > 0.0 or energy < 40
        nova_button.text = "OVERLORD NOVA [R]  %.0fs" % nova_cooldown if nova_cooldown > 0.0 else "OVERLORD NOVA [R]"
    if is_instance_valid(flame_core_button):
        flame_core_button.disabled = fire_nova_unlocked or int(inventory.get("Flame Core", 0)) < 1
        flame_core_button.text = "FIRE NOVA UNLOCKED" if fire_nova_unlocked else "USE FLAME CORE: UNLOCK FIRE"
    if is_instance_valid(sky_core_button):
        sky_core_button.disabled = sky_nova_unlocked or int(inventory.get("Sky Core", 0)) < 1
        sky_core_button.text = "SKY NOVA UNLOCKED" if sky_nova_unlocked else "USE SKY CORE: UNLOCK SKY NOVA"

func apply_server_health(current_health: int) -> void:
    var safe_health := clampi(current_health, 0, max_health)
    health = safe_health
    if health <= 0 and not is_defeated:
        is_defeated = true
        respawn_timer = RESPAWN_DELAY
        velocity = Vector3.ZERO
        sprinting = false
    elif health > 0:
        is_defeated = false
        respawn_timer = 0.0
    _update_status_hud()
    _save_game()

func apply_server_energy(current_energy: int) -> void:
    energy = clampi(current_energy, 0, max_energy)
    energy_fraction = 0.0
    _update_status_hud()

func _show_damage_feedback() -> void:
    if not is_instance_valid(damage_overlay):
        var feedback_layer := CanvasLayer.new()
        feedback_layer.layer = 20
        add_child(feedback_layer)
        damage_overlay = ColorRect.new()
        damage_overlay.name = "DamageFeedback"
        damage_overlay.color = Color(0.82, 0.025, 0.025, 0.0)
        damage_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        damage_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
        feedback_layer.add_child(damage_overlay)
    if is_instance_valid(damage_flash_tween) and damage_flash_tween.is_running():
        damage_flash_tween.kill()
    damage_overlay.color = Color(0.82, 0.025, 0.025, 0.24)
    damage_flash_tween = create_tween()
    damage_flash_tween.tween_property(damage_overlay, "color", Color(0.82, 0.025, 0.025, 0.0), 0.38)

func take_damage(amount: int) -> void:
    if amount <= 0 or is_defeated:
        return
    _show_damage_feedback()
    health = maxi(0, health - amount)
    _update_status_hud()
    print("Player HP: ", health)
    if health == 0:
        is_defeated = true
        respawn_timer = RESPAWN_DELAY
        velocity = Vector3.ZERO
        sprinting = false
        print("You were defeated! Respawning in %.0f seconds..." % RESPAWN_DELAY)
    _save_game()

func _respawn_player() -> void:
    is_defeated = false
    health = max_health
    energy = max_energy
    energy_fraction = 0.0
    velocity = Vector3.ZERO
    if is_boating and is_instance_valid(active_boat):
        active_boat.interact(self)
    is_boating = false
    active_boat = null
    global_position = STARTER_RESPAWN_POSITION
    _update_status_hud()
    _save_game()
    print("You have respawned at Starter Island!")

func _save_game() -> void:
    var data := {
        "version": SAVE_VERSION,
        "level": level,
        "xp": xp,
        "coins": coins,
        "health": health,
        "max_health": max_health,
        "energy": energy,
        "max_energy": max_energy,
        "inventory": inventory,
        "heavy_blade_unlocked": heavy_blade_unlocked,
        "equipped_weapon": equipped_weapon,
        "overlord_nova_unlocked": overlord_nova_unlocked,
        "frost_nova_unlocked": frost_nova_unlocked,
        "fire_nova_unlocked": fire_nova_unlocked,
        "sky_nova_unlocked": sky_nova_unlocked,
        "island_quest_stage": island_quest_stage,
        "island_quest_progress": island_quest_progress
    }
    if FileAccess.file_exists(SAVE_PATH):
        var previous := FileAccess.open(SAVE_PATH, FileAccess.READ)
        if previous != null:
            var previous_text := previous.get_as_text()
            previous.close()
            var previous_data: Variant = JSON.parse_string(previous_text)
            if typeof(previous_data) == TYPE_DICTIONARY and int(previous_data.get("version", 0)) == SAVE_VERSION:
                var backup := FileAccess.open(SAVE_BACKUP_PATH, FileAccess.WRITE)
                if backup != null:
                    backup.store_string(previous_text)
                    backup.close()
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_warning("Could not open save file for writing.")
        return
    file.store_string(JSON.stringify(data))
    file.close()

func _read_save_dictionary(path: String) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {}
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return {}
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    if typeof(parsed) != TYPE_DICTIONARY:
        return {}
    var data: Dictionary = parsed
    if int(data.get("version", 0)) != SAVE_VERSION:
        return {}
    return data

func _load_game() -> void:
    var data := _read_save_dictionary(SAVE_PATH)
    if data.is_empty():
        data = _read_save_dictionary(SAVE_BACKUP_PATH)
        if not data.is_empty():
            push_warning("Primary save was invalid; restored the previous backup.")
    if data.is_empty():
        return

    level = clampi(int(data.get("level", 1)), 1, MAX_SAVED_LEVEL)
    max_health = 100 + (level - 1) * 15
    max_energy = 100 + (level - 1) * 10
    health = clampi(int(data.get("health", max_health)), 0, max_health)
    if health <= 0:
        health = max_health
    energy = clampi(int(data.get("energy", max_energy)), 0, max_energy)
    coins = clampi(int(data.get("coins", 0)), 0, MAX_SAVED_COINS)
    xp = clampi(int(data.get("xp", 0)), 0, _xp_to_next_level() - 1)
    heavy_blade_unlocked = bool(data.get("heavy_blade_unlocked", false))
    equipped_weapon = 1 if heavy_blade_unlocked and int(data.get("equipped_weapon", 0)) == 1 else 0
    overlord_nova_unlocked = bool(data.get("overlord_nova_unlocked", false))
    frost_nova_unlocked = bool(data.get("frost_nova_unlocked", false))
    fire_nova_unlocked = bool(data.get("fire_nova_unlocked", false))
    sky_nova_unlocked = bool(data.get("sky_nova_unlocked", false))
    island_quest_stage = clampi(int(data.get("island_quest_stage", 0)), 0, 2)
    island_quest_progress = clampi(int(data.get("island_quest_progress", 0)), 0, 3)

    var saved_inventory: Variant = data.get("inventory", {"Small Potion": 2})
    inventory.clear()
    if typeof(saved_inventory) == TYPE_DICTIONARY:
        for item_name in saved_inventory.keys():
            var safe_name := str(item_name)
            if not ALLOWED_SAVE_ITEMS.has(safe_name):
                continue
            var raw_amount: Variant = saved_inventory[item_name]
            if typeof(raw_amount) != TYPE_INT and typeof(raw_amount) != TYPE_FLOAT:
                continue
            var amount := clampi(int(raw_amount), 0, MAX_SAVED_ITEM_COUNT)
            if amount > 0:
                inventory[safe_name] = amount

func _build_status_hud() -> void:
    var layer := CanvasLayer.new()
    layer.name = "PlayerStatusHUD"
    add_child(layer)

    var panel := PanelContainer.new()
    panel.position = Vector2(20, 54)
    panel.custom_minimum_size = Vector2(240, 112)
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
    health_bar.max_value = max_health
    health_bar.value = health
    health_bar.show_percentage = false
    stack.add_child(health_bar)

    energy_bar = ProgressBar.new()
    energy_bar.custom_minimum_size = Vector2(200, 12)
    energy_bar.max_value = max_energy
    energy_bar.value = energy
    energy_bar.show_percentage = false
    stack.add_child(energy_bar)

    status_label = Label.new()
    status_label.text = "HP 100  |  ENERGY 100"
    status_label.add_theme_font_size_override("font_size", 12)
    layer.add_child(status_label)
    status_label.position = Vector2(24, 170)

    xp_bar = ProgressBar.new()
    xp_bar.position = Vector2(20, 194)
    xp_bar.custom_minimum_size = Vector2(240, 12)
    xp_bar.max_value = _xp_to_next_level()
    xp_bar.value = xp
    xp_bar.show_percentage = false
    layer.add_child(xp_bar)

    combo_label = Label.new()
    combo_label.anchor_left = 0.5
    combo_label.anchor_right = 0.5
    combo_label.offset_left = -110
    combo_label.offset_right = 110
    combo_label.offset_top = 112
    combo_label.offset_bottom = 148
    combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    combo_label.add_theme_font_size_override("font_size", 23)
    combo_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.30))
    combo_label.add_theme_color_override("font_shadow_color", Color(0.04, 0.025, 0.08, 0.9))
    combo_label.add_theme_constant_override("shadow_offset_x", 2)
    combo_label.add_theme_constant_override("shadow_offset_y", 2)
    combo_label.visible = false
    layer.add_child(combo_label)

    quest_label = Label.new()
    quest_label.anchor_left = 1.0
    quest_label.anchor_right = 1.0
    quest_label.offset_left = -270
    quest_label.offset_right = -18
    quest_label.offset_top = 54
    quest_label.offset_bottom = 122
    quest_label.add_theme_font_size_override("font_size", 15)
    quest_label.add_theme_color_override("font_color", Color(1.0, 0.91, 0.63))
    quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    layer.add_child(quest_label)
    _update_quest_ui()

    var inventory_button := Button.new()
    inventory_button.text = "INVENTORY [I]"
    inventory_button.position = Vector2(20, 216)
    inventory_button.pressed.connect(_toggle_inventory)
    layer.add_child(inventory_button)

    buy_weapon_button = Button.new()
    buy_weapon_button.text = "BUY HEAVY BLADE (100 COINS)"
    buy_weapon_button.position = Vector2(270, 216)
    buy_weapon_button.pressed.connect(_purchase_heavy_blade)
    layer.add_child(buy_weapon_button)

    equip_weapon_button = Button.new()
    equip_weapon_button.text = "SWITCH WEAPON [K]"
    equip_weapon_button.position = Vector2(270, 254)
    equip_weapon_button.pressed.connect(_switch_weapon)
    layer.add_child(equip_weapon_button)

    inventory_panel = PanelContainer.new()
    nova_button = Button.new()
    nova_button.text = "OVERLORD NOVA [R]"
    nova_button.position = Vector2(20, 254)
    nova_button.pressed.connect(_overlord_nova)
    layer.add_child(nova_button)

    inventory_panel.position = Vector2(20, 294)
    inventory_panel.custom_minimum_size = Vector2(220, 130)
    inventory_panel.visible = false
    layer.add_child(inventory_panel)
    inventory_label = Label.new()
    var inventory_stack := VBoxContainer.new()
    inventory_panel.add_child(inventory_stack)
    inventory_stack.add_child(inventory_label)
    potion_button = Button.new()
    potion_button.text = "USE SMALL POTION (+40 HP)"
    potion_button.pressed.connect(use_small_potion)
    inventory_stack.add_child(potion_button)
    core_button = Button.new()
    core_button.text = "USE CORE: UNLOCK NOVA"
    core_button.pressed.connect(_unlock_overlord_nova)
    inventory_stack.add_child(core_button)
    flame_core_button = Button.new()
    flame_core_button.text = "USE FLAME CORE: UNLOCK FIRE"
    flame_core_button.pressed.connect(_unlock_fire_nova)
    inventory_stack.add_child(flame_core_button)
    sky_core_button = Button.new()
    sky_core_button.text = "USE SKY CORE: UNLOCK SKY NOVA"
    sky_core_button.pressed.connect(_unlock_sky_nova)
    inventory_stack.add_child(sky_core_button)
    frost_button = Button.new()
    frost_button.text = "USE FROST CROWN: UNLOCK ICE"
    frost_button.pressed.connect(_frost_button_pressed)
    frost_button.position = Vector2(270, 294)
    frost_button.custom_minimum_size = Vector2(220, 36)
    layer.add_child(frost_button)
    dragon_button = Button.new()
    dragon_button.text = "SUMMON ICE DRAGON [G]"
    dragon_button.position = Vector2(20, 294)
    dragon_button.custom_minimum_size = Vector2(220, 36)
    dragon_button.pressed.connect(_summon_ice_dragon)
    layer.add_child(dragon_button)
    fire_button = Button.new()
    fire_button.text = "FIRE NOVA [Y]"
    fire_button.position = Vector2(20, 334)
    fire_button.custom_minimum_size = Vector2(220, 36)
    fire_button.pressed.connect(_fire_nova)
    layer.add_child(fire_button)
    sky_button = Button.new()
    sky_button.text = "SKY NOVA [U]"
    sky_button.position = Vector2(270, 374)
    sky_button.custom_minimum_size = Vector2(220, 36)
    sky_button.pressed.connect(_sky_nova)
    layer.add_child(sky_button)
    _layout_ability_buttons()
    get_viewport().size_changed.connect(_layout_ability_buttons)

func _layout_ability_buttons() -> void:
    var viewport_width := get_viewport().get_visible_rect().size.x
    if viewport_width < 520.0:
        if is_instance_valid(dragon_button):
            dragon_button.position = Vector2(20, 294)
        if is_instance_valid(frost_button):
            frost_button.position = Vector2(20, 334)
        if is_instance_valid(fire_button):
            fire_button.position = Vector2(20, 374)
        if is_instance_valid(sky_button):
            sky_button.position = Vector2(20, 414)
    else:
        var right_x := viewport_width - 240.0
        if is_instance_valid(dragon_button):
            dragon_button.position = Vector2(20, 294)
        if is_instance_valid(frost_button):
            frost_button.position = Vector2(right_x, 294)
        if is_instance_valid(fire_button):
            fire_button.position = Vector2(20, 334)
        if is_instance_valid(sky_button):
            sky_button.position = Vector2(right_x, 334)

func _update_status_hud() -> void:
    if is_instance_valid(health_bar):
        health_bar.max_value = max_health
        health_bar.value = health
    if is_instance_valid(energy_bar):
        energy_bar.max_value = max_energy
        energy_bar.value = energy
    if is_instance_valid(status_label):
        var weapon_name := "Heavy Blade" if equipped_weapon == 1 else "Starter Sword"
        status_label.text = "LV %d  |  HP %d/%d  |  EN %d/%d  |  COINS %d  |  %s" % [level, health, max_health, energy, max_energy, coins, weapon_name]
    if is_instance_valid(xp_bar):
        xp_bar.max_value = _xp_to_next_level()
        xp_bar.value = xp
    if is_instance_valid(potion_button):
        potion_button.disabled = int(inventory.get("Small Potion", 0)) <= 0 or health >= max_health
    if is_instance_valid(core_button):
        core_button.disabled = overlord_nova_unlocked or int(inventory.get("Overlord Core", 0)) < 1
        core_button.text = "OVERLORD NOVA UNLOCKED" if overlord_nova_unlocked else "USE CORE: UNLOCK NOVA"
    if is_instance_valid(nova_button):
        nova_button.disabled = not overlord_nova_unlocked or nova_cooldown > 0.0 or energy < 40
        nova_button.text = "OVERLORD NOVA [R]  %.0fs" % nova_cooldown if nova_cooldown > 0.0 else "OVERLORD NOVA [R]"
    if is_instance_valid(frost_button):
        frost_button.disabled = (not frost_nova_unlocked and int(inventory.get("Frost Crown", 0)) < 1) or (frost_nova_unlocked and (frost_nova_cooldown > 0.0 or energy < 45))
        frost_button.text = "GLACIER NOVA [T]  %.0fs" % frost_nova_cooldown if frost_nova_cooldown > 0.0 else ("GLACIER NOVA UNLOCKED [T]" if frost_nova_unlocked else "USE FROST CROWN: UNLOCK ICE")
    if is_instance_valid(dragon_button):
        dragon_button.disabled = not frost_nova_unlocked or dragon_cooldown > 0.0 or is_instance_valid(active_ice_dragon)
        dragon_button.text = "ICE DRAGON [G]  %.0fs" % dragon_cooldown if dragon_cooldown > 0.0 else ("ICE DRAGON ACTIVE" if is_instance_valid(active_ice_dragon) else "SUMMON ICE DRAGON [G]")
    if is_instance_valid(flame_core_button):
        flame_core_button.disabled = fire_nova_unlocked or int(inventory.get("Flame Core", 0)) < 1
        flame_core_button.text = "FIRE NOVA UNLOCKED" if fire_nova_unlocked else "USE FLAME CORE: UNLOCK FIRE"
    if is_instance_valid(fire_button):
        fire_button.disabled = not fire_nova_unlocked or fire_nova_cooldown > 0.0 or energy < 50
        fire_button.text = "FIRE NOVA [Y]  %.0fs" % fire_nova_cooldown if fire_nova_cooldown > 0.0 else ("FIRE NOVA UNLOCKED [Y]" if fire_nova_unlocked else "FIRE NOVA LOCKED")
    if is_instance_valid(sky_core_button):
        sky_core_button.disabled = sky_nova_unlocked or int(inventory.get("Sky Core", 0)) < 1
        sky_core_button.text = "SKY NOVA UNLOCKED" if sky_nova_unlocked else "USE SKY CORE: UNLOCK SKY NOVA"
    if is_instance_valid(sky_button):
        sky_button.disabled = not sky_nova_unlocked or sky_nova_cooldown > 0.0 or energy < 60
        sky_button.text = "SKY NOVA [U]  %.0fs" % sky_nova_cooldown if sky_nova_cooldown > 0.0 else ("SKY NOVA UNLOCKED [U]" if sky_nova_unlocked else "SKY NOVA LOCKED")
    if is_instance_valid(buy_weapon_button):
        buy_weapon_button.disabled = heavy_blade_unlocked or coins < 100
        buy_weapon_button.text = "HEAVY BLADE UNLOCKED" if heavy_blade_unlocked else "BUY HEAVY BLADE (100 COINS)"
    if is_instance_valid(equip_weapon_button):
        equip_weapon_button.disabled = not heavy_blade_unlocked

func _spawn_attack_effect(step: int = 1) -> void:
    var slash := MeshInstance3D.new()
    var ring := TorusMesh.new()
    ring.inner_radius = 0.55
    ring.outer_radius = 0.72
    slash.mesh = ring
    slash.rotation_degrees.x = 90
    slash.position = global_position + Vector3(0, 1.0, 0) - global_transform.basis.z * 1.35
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(1.0, 0.72, 0.24) if step == 3 else Color(0.35, 0.82, 1.0)
    material.emission_enabled = true
    material.emission = Color(1.0, 0.38, 0.06) if step == 3 else Color(0.12, 0.55, 1.0)
    slash.material_override = material
    get_tree().current_scene.add_child(slash)
    var tween := slash.create_tween()
    tween.tween_property(slash, "scale", Vector3(1.8, 1.8, 1.8), 0.22)
    tween.tween_callback(slash.queue_free)

func _spawn_nova_effect() -> void:
    var nova := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 1.0
    sphere.height = 2.0
    nova.mesh = sphere
    nova.position = global_position + Vector3(0, 1.0, 0)
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.48, 0.12, 0.88, 0.40)
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.emission_enabled = true
    material.emission = Color(0.55, 0.12, 1.0)
    nova.material_override = material
    get_tree().current_scene.add_child(nova)
    var tween := nova.create_tween()
    tween.tween_property(nova, "scale", Vector3(8.0, 8.0, 8.0), 0.48)
    tween.tween_callback(nova.queue_free)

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
