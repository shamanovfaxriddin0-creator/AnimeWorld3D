extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
const BOSS_SCRIPT = preload("res://scripts/boss.gd")
const NPC_SCRIPT = preload("res://scripts/npc.gd")
const PORTAL_SCRIPT = preload("res://scripts/portal.gd")
const BOAT_SCRIPT = preload("res://scripts/boat.gd")
const SEA_BEAST_SCRIPT = preload("res://scripts/sea_beast.gd")
const FIRE_EMPEROR_SCRIPT = preload("res://scripts/fire_emperor.gd")
const SKY_DRAGON_SCRIPT = preload("res://scripts/sky_dragon.gd")
const GRAPHICS_SETTINGS_SCRIPT = preload("res://scripts/graphics_settings.gd")

func _ready() -> void:
    _make_lighting()
    _add_graphics_settings()
    _make_water()
    _make_island()
    _make_frost_island()
    _make_travel_portals()
    _make_player()
    _make_npc()
    _make_enemies()
    _make_boss()
    _make_frost_raiders()
    _make_frost_boss()
    _make_volcano_island()
    _make_fire_raiders()
    _make_fire_emperor()
    _make_sky_island()
    _make_sky_raiders()
    _make_sky_dragon()
    _make_boat()
    _make_sea_beast()
    _make_hud()

func _add_graphics_settings() -> void:
    var settings := CanvasLayer.new()
    settings.name = "GraphicsSettings"
    settings.set_script(GRAPHICS_SETTINGS_SCRIPT)
    add_child(settings)

func _make_lighting() -> void:
    var sun := DirectionalLight3D.new()
    sun.name = "AnimeSun"
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_color = Color(1.0, 0.88, 0.72)
    sun.light_energy = 1.35
    sun.shadow_enabled = true
    sun.add_to_group("graphics_shadow_lights")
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
    environment.ambient_light_energy = 0.95
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    environment.tonemap_exposure = 1.12
    environment.glow_enabled = true
    environment.glow_intensity = 0.42
    environment.glow_strength = 0.72
    environment.glow_bloom = 0.08
    environment.fog_enabled = true
    environment.fog_light_color = Color(0.60, 0.75, 0.84)
    environment.fog_density = 0.0018
    world_env.environment = environment
    add_child(world_env)

func _make_water() -> void:
    var water := MeshInstance3D.new()
    water.name = "Ocean"
    var plane := PlaneMesh.new()
    plane.size = Vector2(320, 320)
    plane.subdivide_width = 96
    plane.subdivide_depth = 96
    water.mesh = plane
    water.position.y = -2.25

    var water_shader := Shader.new()
    water_shader.code = """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform vec4 deep_color : source_color = vec4(0.012, 0.16, 0.32, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.035, 0.48, 0.62, 1.0);
uniform float wave_strength = 0.16;
void vertex() {
    float wave_a = sin(VERTEX.x * 0.12 + TIME * 0.8);
    float wave_b = cos(VERTEX.z * 0.15 - TIME * 0.65);
    float wave_c = sin((VERTEX.x + VERTEX.z) * 0.07 + TIME * 0.42);
    VERTEX.y += (wave_a * 0.48 + wave_b * 0.34 + wave_c * 0.22) * wave_strength;
}
void fragment() {
    vec2 flow_uv = UV * 9.0 + vec2(TIME * 0.018, -TIME * 0.012);
    float ripple = sin(flow_uv.x * 2.2 + sin(flow_uv.y * 1.7)) * 0.5 + 0.5;
    float crest = smoothstep(0.72, 0.96, ripple);
    float depth_mix = clamp(0.48 + sin(UV.x * 7.0 + TIME * 0.12) * 0.12, 0.0, 1.0);
    ALBEDO = mix(deep_color.rgb, shallow_color.rgb, depth_mix * 0.62 + crest * 0.18);
    ROUGHNESS = 0.17;
    METALLIC = 0.18;
    SPECULAR = 0.72;
    EMISSION = shallow_color.rgb * crest * 0.035;
}
"""
    var water_material := ShaderMaterial.new()
    water_material.shader = water_shader
    water.material_override = water_material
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
    for i in range(36):
        var angle := rng.randf_range(0.0, TAU)
        var distance := rng.randf_range(14.0, 34.0)
        var point := Vector3(cos(angle) * distance, 0, sin(angle) * distance)
        _make_tree(point, rng.randf_range(0.85, 1.42), rng)

func _make_tree(point: Vector3, scale_factor: float, rng: RandomNumberGenerator) -> void:
    var tree_root := Node3D.new()
    tree_root.name = "AnimePalmTree"
    tree_root.position = point
    tree_root.rotation.y = rng.randf_range(0.0, TAU)
    add_child(tree_root)

    var bark := StandardMaterial3D.new()
    bark.albedo_color = Color(0.34, 0.19, 0.105)
    bark.roughness = 0.94
    var trunk := MeshInstance3D.new()
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.20 * scale_factor
    trunk_mesh.bottom_radius = 0.34 * scale_factor
    trunk_mesh.height = 3.5 * scale_factor
    trunk.mesh = trunk_mesh
    trunk.position.y = 1.72 * scale_factor
    trunk.rotation_degrees.z = rng.randf_range(-5.0, 5.0)
    trunk.material_override = bark
    tree_root.add_child(trunk)

    var leaves := StandardMaterial3D.new()
    leaves.albedo_color = Color(
        rng.randf_range(0.055, 0.12),
        rng.randf_range(0.31, 0.48),
        rng.randf_range(0.12, 0.22)
    )
    leaves.roughness = 0.82
    leaves.cull_mode = BaseMaterial3D.CULL_DISABLED
    var highlight := StandardMaterial3D.new()
    highlight.albedo_color = Color(0.30, 0.62, 0.27)
    highlight.roughness = 0.86

    for cluster in range(5):
        var crown := MeshInstance3D.new()
        var crown_mesh := SphereMesh.new()
        crown_mesh.radius = rng.randf_range(1.05, 1.38) * scale_factor
        crown_mesh.height = crown_mesh.radius * 1.72
        crown.mesh = crown_mesh
        var angle := float(cluster) * TAU / 5.0
        crown.position = Vector3(cos(angle) * 0.62, (3.15 + rng.randf_range(-0.18, 0.38)) * scale_factor, sin(angle) * 0.62)
        crown.scale = Vector3(1.12, 0.82, 1.0)
        crown.material_override = highlight if cluster == 0 else leaves
        tree_root.add_child(crown)

    for branch_side in [-1.0, 1.0]:
        var branch := MeshInstance3D.new()
        var branch_mesh := CylinderMesh.new()
        branch_mesh.top_radius = 0.055 * scale_factor
        branch_mesh.bottom_radius = 0.11 * scale_factor
        branch_mesh.height = 1.15 * scale_factor
        branch.mesh = branch_mesh
        branch.position = Vector3(branch_side * 0.42, 2.25 * scale_factor, 0)
        branch.rotation_degrees.z = branch_side * -42.0
        branch.material_override = bark
        tree_root.add_child(branch)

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

func _make_boat() -> void:
    var boat := Node3D.new()
    boat.name = "StarterSailboat"
    boat.set_script(BOAT_SCRIPT)
    boat.position = Vector3(42.0, -1.85, 4.0)
    add_child(boat)

func _make_sea_beast() -> void:
    var beast := Node3D.new()
    beast.name = "SeaBeast"
    beast.set_script(SEA_BEAST_SCRIPT)
    beast.position = Vector3(58.0, -1.85, 20.0)
    add_child(beast)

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
    guide.position = Vector3(-3.0, 0.0, 3.0)
    add_child(guide)

func _make_frost_island() -> void:
    var center := Vector3(100, 0, 0)
    var island := StaticBody3D.new()
    island.name = "FrostIsland"
    island.position = center
    add_child(island)

    var terrain := MeshInstance3D.new()
    var terrain_mesh := CylinderMesh.new()
    terrain_mesh.top_radius = 32.0
    terrain_mesh.bottom_radius = 37.0
    terrain_mesh.height = 4.0
    terrain.mesh = terrain_mesh
    terrain.position.y = -2.0
    var snow := StandardMaterial3D.new()
    snow.albedo_color = Color(0.72, 0.86, 0.94)
    snow.roughness = 0.96
    terrain.material_override = snow
    island.add_child(terrain)

    var collision := CollisionShape3D.new()
    var shape := CylinderShape3D.new()
    shape.radius = 32.0
    shape.height = 4.0
    collision.shape = shape
    collision.position.y = -2.0
    island.add_child(collision)

    var rng := RandomNumberGenerator.new()
    rng.seed = 881204
    var bark := StandardMaterial3D.new()
    bark.albedo_color = Color(0.22, 0.28, 0.34)
    var ice := StandardMaterial3D.new()
    ice.albedo_color = Color(0.72, 0.91, 1.0)
    ice.roughness = 0.28
    ice.metallic = 0.12
    for i in range(18):
        var angle := rng.randf_range(0.0, TAU)
        var distance := rng.randf_range(14.0, 27.0)
        var point := center + Vector3(cos(angle) * distance, 0, sin(angle) * distance)
        var trunk := MeshInstance3D.new()
        var trunk_mesh := CylinderMesh.new()
        trunk_mesh.top_radius = 0.12
        trunk_mesh.bottom_radius = 0.24
        trunk_mesh.height = 2.2
        trunk.mesh = trunk_mesh
        trunk.position = point + Vector3(0, 1.1, 0)
        trunk.material_override = bark
        add_child(trunk)

        for tier in range(3):
            var crown := MeshInstance3D.new()
            var crown_mesh := PrismMesh.new()
            crown_mesh.size = Vector3(2.2 - tier * 0.45, 1.8, 2.2 - tier * 0.45)
            crown.mesh = crown_mesh
            crown.position = point + Vector3(0, 2.0 + tier * 0.78, 0)
            crown.material_override = ice
            add_child(crown)

    for i in range(12):
        var angle := rng.randf_range(0.0, TAU)
        var distance := rng.randf_range(8.0, 28.0)
        var crystal := MeshInstance3D.new()
        var crystal_mesh := PrismMesh.new()
        crystal_mesh.size = Vector3(rng.randf_range(0.7, 1.4), rng.randf_range(1.8, 3.6), 0.8)
        crystal.mesh = crystal_mesh
        crystal.position = center + Vector3(cos(angle) * distance, crystal_mesh.size.y * 0.5, sin(angle) * distance)
        crystal.rotation.y = rng.randf_range(0.0, TAU)
        crystal.material_override = ice
        add_child(crystal)

    var shrine := MeshInstance3D.new()
    var shrine_mesh := CylinderMesh.new()
    shrine_mesh.top_radius = 2.4
    shrine_mesh.bottom_radius = 3.0
    shrine_mesh.height = 0.65
    shrine.mesh = shrine_mesh
    shrine.position = center + Vector3(0, 0.32, -8)
    var shrine_material := StandardMaterial3D.new()
    shrine_material.albedo_color = Color(0.28, 0.62, 0.78)
    shrine_material.emission_enabled = true
    shrine_material.emission = Color(0.06, 0.28, 0.48)
    shrine.material_override = shrine_material
    add_child(shrine)

func _make_volcano_island() -> void:
    var center := Vector3(200.0, 0.0, 0.0)
    var island := StaticBody3D.new()
    island.name = "VolcanoIsland"
    island.position = center
    add_child(island)

    var ground := MeshInstance3D.new()
    var ground_mesh := CylinderMesh.new()
    ground_mesh.top_radius = 34.0
    ground_mesh.bottom_radius = 39.0
    ground_mesh.height = 4.0
    ground.mesh = ground_mesh
    ground.position.y = -2.0
    var basalt := StandardMaterial3D.new()
    basalt.albedo_color = Color(0.16, 0.12, 0.12)
    basalt.roughness = 0.95
    ground.material_override = basalt
    island.add_child(ground)

    var ground_collision := CollisionShape3D.new()
    var ground_shape := CylinderShape3D.new()
    ground_shape.radius = 34.0
    ground_shape.height = 4.0
    ground_collision.shape = ground_shape
    ground_collision.position.y = -2.0
    island.add_child(ground_collision)

    var cone := MeshInstance3D.new()
    var cone_mesh := CylinderMesh.new()
    cone_mesh.top_radius = 2.0
    cone_mesh.bottom_radius = 18.0
    cone_mesh.height = 15.0
    cone.mesh = cone_mesh
    cone.position = Vector3(0, 7.5, -4.0)
    var rock := StandardMaterial3D.new()
    rock.albedo_color = Color(0.20, 0.105, 0.075)
    rock.roughness = 1.0
    cone.material_override = rock
    island.add_child(cone)

    var cone_collision := CollisionShape3D.new()
    var cone_shape := ConvexPolygonShape3D.new()
    var cone_points := PackedVector3Array()
    for i in range(12):
        var angle := TAU * float(i) / 12.0
        cone_points.append(Vector3(cos(angle) * 18.0, 0.0, -4.0 + sin(angle) * 18.0))
        cone_points.append(Vector3(cos(angle) * 2.0, 15.0, -4.0 + sin(angle) * 2.0))
    cone_shape.points = cone_points
    cone_collision.shape = cone_shape
    island.add_child(cone_collision)

    var crater := MeshInstance3D.new()
    var crater_mesh := CylinderMesh.new()
    crater_mesh.top_radius = 6.5
    crater_mesh.bottom_radius = 6.5
    crater_mesh.height = 0.5
    crater.mesh = crater_mesh
    crater.position = Vector3(0, 14.7, -4.0)
    var lava := StandardMaterial3D.new()
    lava.albedo_color = Color(1.0, 0.19, 0.015)
    lava.emission_enabled = true
    lava.emission = Color(1.0, 0.12, 0.005)
    lava.roughness = 0.28
    crater.material_override = lava
    island.add_child(crater)

    var rng := RandomNumberGenerator.new()
    rng.seed = 771903
    for i in range(5):
        var angle := TAU * float(i) / 5.0
        var flow := MeshInstance3D.new()
        var flow_mesh := CylinderMesh.new()
        flow_mesh.top_radius = 0.55
        flow_mesh.bottom_radius = 0.85
        flow_mesh.height = 8.0
        flow.mesh = flow_mesh
        flow.position = Vector3(cos(angle) * 8.0, 4.2, -4.0 + sin(angle) * 8.0)
        flow.rotation.z = cos(angle) * 0.42
        flow.rotation.x = sin(angle) * 0.42
        flow.material_override = lava
        island.add_child(flow)

    for i in range(16):
        var angle := rng.randf_range(0.0, TAU)
        var distance := rng.randf_range(20.0, 30.0)
        var pillar := MeshInstance3D.new()
        var pillar_mesh := PrismMesh.new()
        pillar_mesh.size = Vector3(rng.randf_range(1.0, 2.0), rng.randf_range(2.0, 5.0), 1.4)
        pillar.mesh = pillar_mesh
        pillar.position = Vector3(cos(angle) * distance, pillar_mesh.size.y * 0.5, sin(angle) * distance)
        pillar.rotation.y = rng.randf_range(0.0, TAU)
        pillar.material_override = rock
        island.add_child(pillar)

    var altar := MeshInstance3D.new()
    var altar_mesh := CylinderMesh.new()
    altar_mesh.top_radius = 2.8
    altar_mesh.bottom_radius = 3.2
    altar_mesh.height = 0.7
    altar.mesh = altar_mesh
    altar.position = Vector3(0, 0.35, 17.0)
    var altar_material := StandardMaterial3D.new()
    altar_material.albedo_color = Color(0.46, 0.13, 0.055)
    altar_material.emission_enabled = true
    altar_material.emission = Color(0.55, 0.08, 0.015)
    altar.material_override = altar_material
    island.add_child(altar)

func _make_fire_raiders() -> void:
    var spawn_points := [
        Vector3(184.0, 1.2, 8.0),
        Vector3(216.0, 1.2, 8.0),
        Vector3(184.0, 1.2, 23.0),
        Vector3(216.0, 1.2, 23.0),
        Vector3(200.0, 1.2, 27.0)
    ]
    for i in range(spawn_points.size()):
        var enemy := CharacterBody3D.new()
        enemy.name = "EmberRaider_%d" % (i + 1)
        enemy.set_script(ENEMY_SCRIPT)
        enemy.fire_variant = true
        enemy.position = spawn_points[i]
        add_child(enemy)

func _make_fire_emperor() -> void:
    var boss := CharacterBody3D.new()
    boss.name = "FireEmperor"
    boss.set_script(FIRE_EMPEROR_SCRIPT)
    boss.position = Vector3(200.0, 0.0, 18.0)
    add_child(boss)

func _make_sky_island() -> void:
    var center := Vector3(300.0, 30.0, 0.0)
    var island := StaticBody3D.new()
    island.name = "SkyIsland"
    island.position = center
    add_child(island)

    var cloud_stone := StandardMaterial3D.new()
    cloud_stone.albedo_color = Color(0.58, 0.72, 0.82)
    cloud_stone.roughness = 0.86
    var bright_stone := StandardMaterial3D.new()
    bright_stone.albedo_color = Color(0.76, 0.88, 0.94)
    bright_stone.metallic = 0.12
    bright_stone.roughness = 0.48
    var glow := StandardMaterial3D.new()
    glow.albedo_color = Color(0.18, 0.72, 0.95)
    glow.emission_enabled = true
    glow.emission = Color(0.08, 0.5, 0.95)

    var terrain := MeshInstance3D.new()
    var terrain_mesh := CylinderMesh.new()
    terrain_mesh.top_radius = 34.0
    terrain_mesh.bottom_radius = 39.0
    terrain_mesh.height = 4.0
    terrain.mesh = terrain_mesh
    terrain.position.y = -2.0
    terrain.material_override = cloud_stone
    island.add_child(terrain)

    var terrain_collision := CollisionShape3D.new()
    var terrain_shape := CylinderShape3D.new()
    terrain_shape.radius = 34.0
    terrain_shape.height = 4.0
    terrain_collision.shape = terrain_shape
    terrain_collision.position.y = -2.0
    island.add_child(terrain_collision)

    for i in range(7):
        var shard := MeshInstance3D.new()
        var shard_mesh := PrismMesh.new()
        shard_mesh.size = Vector3(5.0 + float(i % 3) * 1.8, 8.0 + float(i % 2) * 3.0, 5.0)
        shard.mesh = shard_mesh
        var angle := TAU * float(i) / 7.0
        shard.position = Vector3(cos(angle) * 22.0, -7.0 - float(i % 3) * 1.4, sin(angle) * 22.0)
        shard.rotation.z = 0.28 * cos(angle)
        shard.rotation.x = 0.28 * sin(angle)
        shard.material_override = bright_stone
        island.add_child(shard)

    for i in range(3):
        var pillar := MeshInstance3D.new()
        var pillar_mesh := CylinderMesh.new()
        pillar_mesh.top_radius = 0.45
        pillar_mesh.bottom_radius = 0.8
        pillar_mesh.height = 5.0 + float(i % 2)
        pillar.mesh = pillar_mesh
        pillar.position = Vector3(-15.0 + i * 15.0, 2.5, -12.0)
        pillar.material_override = bright_stone
        island.add_child(pillar)
        var cap := MeshInstance3D.new()
        var cap_mesh := SphereMesh.new()
        cap.mesh = cap_mesh
        cap.scale = Vector3(1.0, 0.35, 1.0)
        cap.position = pillar.position + Vector3(0, 2.8, 0)
        cap.material_override = glow
        island.add_child(cap)

    for i in range(12):
        var crystal := MeshInstance3D.new()
        var crystal_mesh := PrismMesh.new()
        crystal_mesh.size = Vector3(0.9, 2.4 + float(i % 3) * 0.7, 0.8)
        crystal.mesh = crystal_mesh
        var angle := TAU * float(i) / 12.0
        var distance := 15.0 + float(i % 4) * 3.2
        crystal.position = Vector3(cos(angle) * distance, crystal_mesh.size.y * 0.5, sin(angle) * distance)
        crystal.rotation.y = angle
        crystal.material_override = glow
        island.add_child(crystal)

    var shrine := MeshInstance3D.new()
    var shrine_mesh := CylinderMesh.new()
    shrine_mesh.top_radius = 3.0
    shrine_mesh.bottom_radius = 3.5
    shrine_mesh.height = 0.8
    shrine.mesh = shrine_mesh
    shrine.position = Vector3(0, 0.4, -16.0)
    shrine.material_override = bright_stone
    island.add_child(shrine)

    var rune := MeshInstance3D.new()
    var rune_mesh := TorusMesh.new()
    rune_mesh.inner_radius = 1.8
    rune_mesh.outer_radius = 2.15
    rune.mesh = rune_mesh
    rune.position = Vector3(0, 1.2, -16.0)
    rune.material_override = glow
    island.add_child(rune)

    _make_sky_side_platform(island, Vector3(38.0, -3.0, 10.0), Vector3(17.0, 2.0, 16.0), cloud_stone)
    _make_sky_side_platform(island, Vector3(-38.0, -5.0, -8.0), Vector3(16.0, 2.0, 15.0), cloud_stone)

func _make_sky_side_platform(parent: StaticBody3D, point: Vector3, dimensions: Vector3, material: Material) -> void:
    var platform := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    platform.mesh = mesh
    platform.position = point
    platform.material_override = material
    parent.add_child(platform)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    collision.position = point
    parent.add_child(collision)

func _make_sky_raiders() -> void:
    var spawn_points := [
        Vector3(286.0, 31.2, 8.0),
        Vector3(314.0, 31.2, 8.0),
        Vector3(282.0, 31.2, -7.0),
        Vector3(318.0, 31.2, -8.0),
        Vector3(300.0, 31.2, 20.0)
    ]
    for i in range(spawn_points.size()):
        var enemy := CharacterBody3D.new()
        enemy.name = "CloudRaider_%d" % (i + 1)
        enemy.set_script(ENEMY_SCRIPT)
        enemy.wind_variant = true
        enemy.position = spawn_points[i]
        add_child(enemy)

func _make_sky_dragon() -> void:
    var boss := CharacterBody3D.new()
    boss.name = "SkyDragon"
    boss.set_script(SKY_DRAGON_SCRIPT)
    boss.position = Vector3(300.0, 31.0, -16.0)
    add_child(boss)

func _make_travel_portals() -> void:
    _spawn_portal(Vector3(30.0, 0.0, 0.0), Vector3(74.0, 1.5, 0.0), "Frost Island")
    _spawn_portal(Vector3(70.0, 0.0, 0.0), Vector3(34.0, 1.5, 0.0), "Starter Island")
    _spawn_portal(Vector3(130.0, 0.0, 0.0), Vector3(174.0, 1.5, 0.0), "Volcano Island")
    _spawn_portal(Vector3(170.0, 0.0, 0.0), Vector3(126.0, 1.5, 0.0), "Frost Island")
    _spawn_portal(Vector3(238.0, 0.0, 0.0), Vector3(294.0, 31.5, 0.0), "Sky Island")
    _spawn_portal(Vector3(294.0, 30.0, 12.0), Vector3(236.0, 1.5, 0.0), "Volcano Island")

func _spawn_portal(point: Vector3, destination: Vector3, destination_name: String) -> void:
    var portal := Area3D.new()
    portal.name = destination_name.replace(" ", "") + "Portal"
    portal.set_script(PORTAL_SCRIPT)
    portal.destination = destination
    portal.destination_name = destination_name
    portal.position = point
    var collision := CollisionShape3D.new()
    var shape := SphereShape3D.new()
    shape.radius = 2.5
    collision.shape = shape
    collision.position.y = 1.5
    portal.add_child(collision)
    add_child(portal)

func _make_frost_raiders() -> void:
    var spawn_points := [
        Vector3(92.0, 1.2, -7.0),
        Vector3(111.0, 1.2, -10.0),
        Vector3(108.0, 1.2, 11.0),
        Vector3(88.0, 1.2, 12.0)
    ]
    for i in range(spawn_points.size()):
        var enemy := CharacterBody3D.new()
        enemy.name = "FrostRaider_%d" % (i + 1)
        enemy.set_script(ENEMY_SCRIPT)
        enemy.frost_variant = true
        enemy.position = spawn_points[i]
        add_child(enemy)

func _make_frost_boss() -> void:
    var boss := CharacterBody3D.new()
    boss.name = "FrostEmperor"
    boss.set_script(BOSS_SCRIPT)
    boss.frost_variant = true
    boss.position = Vector3(100.0, 2.0, -23.0)
    add_child(boss)
