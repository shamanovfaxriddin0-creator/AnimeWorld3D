extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
const BOSS_SCRIPT = preload("res://scripts/boss.gd")
const NPC_SCRIPT = preload("res://scripts/npc.gd")

func _ready() -> void:
    _make_lighting()
    _make_water()
    _make_island()
    _make_player()
    _make_npc()
    _make_enemies()
    _make_boss()
    _make_hud()

func _make_lighting() -> void:
    var sun := DirectionalLight3D.new()
    sun.name = "AnimeSun"
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_color = Color(1.0, 0.88, 0.72)
    sun.light_energy = 1.35
    sun.shadow_enabled = true
    add_child(sun)

    var world_env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY

    var sky := Sky.new()
    var sky_material := ProceduralSkyMaterial.new()
    sky_material.sky_top_color = Color(0.10, 0.28, 0.58)
    sky_material.sky_horizon_color = Color(0.58, 0.76, 0.91)
    sky_material.ground_bottom_color = Color(0.12, 0.20, 0.25)
    sky_material.ground_horizon_color = Color(0.48, 0.62, 0.66)
    sky_material.sun_angle_max = 18.0
    sky.sky_material = sky_material
    environment.sky = sky
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    environment.ambient_light_energy = 0.8
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    environment.fog_enabled = true
    environment.fog_light_color = Color(0.60, 0.75, 0.84)
    environment.fog_density = 0.0025
    world_env.environment = environment
    add_child(world_env)

func _make_water() -> void:
    var water := MeshInstance3D.new()
    water.name = "Ocean"
    var plane := PlaneMesh.new()
    plane.size = Vector2(260, 260)
    water.mesh = plane
    water.position.y = -2.25

    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.035, 0.34, 0.53, 0.82)
    material.metallic = 0.22
    material.roughness = 0.2
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    water.material_override = material
    add_child(water)

func _make_island() -> void:
    var island := StaticBody3D.new()
    island.name = "StarterIsland"
    add_child(island)

    var terrain := MeshInstance3D.new()
    var island_mesh := CylinderMesh.new()
    island_mesh.top_radius = 39.0
    island_mesh.bottom_radius = 44.0
    island_mesh.height = 4.0
    terrain.mesh = island_mesh
    terrain.position.y = -2.0
    var grass := StandardMaterial3D.new()
    grass.albedo_color = Color(0.22, 0.48, 0.25)
    grass.roughness = 0.92
    terrain.material_override = grass
    island.add_child(terrain)

    var collision := CollisionShape3D.new()
    var island_shape := CylinderShape3D.new()
    island_shape.radius = 39.0
    island_shape.height = 4.0
    collision.shape = island_shape
    collision.position.y = -2.0
    island.add_child(collision)

    _make_beach_ring()
    _make_stone_path()
    _make_trees()
    _make_rocks()

func _make_beach_ring() -> void:
    var beach := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = 39.2
    mesh.bottom_radius = 44.2
    mesh.height = 0.22
    beach.mesh = mesh
    beach.position.y = -0.08
    var sand := StandardMaterial3D.new()
    sand.albedo_color = Color(0.78, 0.66, 0.43)
    sand.roughness = 1.0
    beach.material_override = sand
    add_child(beach)

func _make_stone_path() -> void:
    var path_material := StandardMaterial3D.new()
    path_material.albedo_color = Color(0.48, 0.43, 0.34)
    path_material.roughness = 1.0
    for i in range(9):
        var stone := MeshInstance3D.new()
        var mesh := CylinderMesh.new()
        mesh.top_radius = 1.25
        mesh.bottom_radius = 1.35
        mesh.height = 0.12
        stone.mesh = mesh
        stone.position = Vector3(0, 0.07, -float(i) * 2.2 - 2.0)
        stone.material_override = path_material
        add_child(stone)

func _make_trees() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 24031
    for i in range(28):
        var angle := rng.randf_range(0.0, TAU)
        var distance := rng.randf_range(15.0, 33.0)
        var point := Vector3(cos(angle) * distance, 0, sin(angle) * distance)
        _make_tree(point, rng.randf_range(0.8, 1.35), rng)

func _make_tree(point: Vector3, scale_factor: float, rng: RandomNumberGenerator) -> void:
    var trunk := MeshInstance3D.new()
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.22 * scale_factor
    trunk_mesh.bottom_radius = 0.34 * scale_factor
    trunk_mesh.height = 2.8 * scale_factor
    trunk.mesh = trunk_mesh
    trunk.position = point + Vector3(0, 1.4 * scale_factor, 0)
    var bark := StandardMaterial3D.new()
    bark.albedo_color = Color(0.30, 0.17, 0.09)
    bark.roughness = 1.0
    trunk.material_override = bark
    add_child(trunk)

    var crown := MeshInstance3D.new()
    var crown_mesh := SphereMesh.new()
    crown_mesh.radius = 1.55 * scale_factor
    crown_mesh.height = 2.8 * scale_factor
    crown.mesh = crown_mesh
    crown.position = point + Vector3(0, 3.0 * scale_factor, 0)
    var leaves := StandardMaterial3D.new()
    leaves.albedo_color = Color(
        rng.randf_range(0.07, 0.12),
        rng.randf_range(0.30, 0.43),
        rng.randf_range(0.13, 0.20)
    )
    leaves.roughness = 0.88
    crown.material_override = leaves
    add_child(crown)

func _make_rocks() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 713
    var rock_material := StandardMaterial3D.new()
    rock_material.albedo_color = Color(0.34, 0.39, 0.42)
    rock_material.roughness = 1.0
    for i in range(18):
        var angle := rng.randf_range(0.0, TAU)
        var distance := rng.randf_range(27.0, 37.0)
        var rock := MeshInstance3D.new()
        var mesh := SphereMesh.new()
        mesh.radius = rng.randf_range(0.7, 1.6)
        mesh.height = mesh.radius * 1.5
        rock.mesh = mesh
        rock.position = Vector3(cos(angle) * distance, 0.35, sin(angle) * distance)
        rock.scale = Vector3(1.2, 0.8, 1.0)
        rock.material_override = rock_material
        add_child(rock)

func _make_player() -> void:
    var player := CharacterBody3D.new()
    player.name = "Player"
    player.set_script(PLAYER_SCRIPT)
    player.position = Vector3(0, 2, 3)
    add_child(player)

func _make_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var label := Label.new()
    label.text = "ANIMEWORLD 3D  |  WASD: Move  SPACE: Jump  J/Click: Attack  E: Power"
    label.position = Vector2(22, 18)
    label.add_theme_font_size_override("font_size", 18)
    label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
    layer.add_child(label)

func _make_enemies() -> void:
    var spawn_points := [
        Vector3(8, 1.2, -8),
        Vector3(-10, 1.2, -12),
        Vector3(13, 1.2, 8)
    ]
    for i in range(spawn_points.size()):
        var enemy := CharacterBody3D.new()
        enemy.name = "IslandRaider_%d" % (i + 1)
        enemy.set_script(ENEMY_SCRIPT)
        enemy.position = spawn_points[i]
        add_child(enemy)

func _make_boss() -> void:
    var boss := CharacterBody3D.new()
    boss.name = "IslandOverlord"
    boss.set_script(BOSS_SCRIPT)
    boss.position = Vector3(0, 2.0, -25)
    add_child(boss)

func _make_npc() -> void:
    var guide := StaticBody3D.new()
    guide.set_script(NPC_SCRIPT)
    guide.position = Vector3(-5.0, 0.0, 3.0)
    add_child(guide)
