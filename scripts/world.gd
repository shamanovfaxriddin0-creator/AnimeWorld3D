extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")

func _ready() -> void:
    _make_lighting()
    _make_island()
    _make_player()
    _make_hud()

func _make_lighting() -> void:
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-52, -25, 0)
    sun.light_energy = 1.25
    add_child(sun)

    var world_env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = Sky.new()
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    environment.ambient_light_energy = 0.7
    world_env.environment = environment
    add_child(world_env)

func _make_island() -> void:
    var ground := StaticBody3D.new()
    ground.name = "StarterIsland"
    add_child(ground)

    var ground_mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(90, 2, 90)
    ground_mesh.mesh = box
    ground_mesh.position.y = -1
    var grass := StandardMaterial3D.new()
    grass.albedo_color = Color(0.20, 0.48, 0.24)
    ground_mesh.material_override = grass
    ground.add_child(ground_mesh)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = box.size
    collision.shape = shape
    collision.position.y = -1
    ground.add_child(collision)

    for point in [Vector3(9, 0, -8), Vector3(-12, 0, -5), Vector3(15, 0, 13), Vector3(-18, 0, 14)]:
        _make_tree(point)

func _make_tree(point: Vector3) -> void:
    var trunk := MeshInstance3D.new()
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.28
    trunk_mesh.bottom_radius = 0.42
    trunk_mesh.height = 2.8
    trunk.mesh = trunk_mesh
    trunk.position = point + Vector3(0, 1.4, 0)
    var bark := StandardMaterial3D.new()
    bark.albedo_color = Color(0.30, 0.17, 0.09)
    trunk.material_override = bark
    add_child(trunk)

    var leaves := MeshInstance3D.new()
    var crown := SphereMesh.new()
    crown.radius = 1.8
    crown.height = 3.2
    leaves.mesh = crown
    leaves.position = point + Vector3(0, 3.5, 0)
    var green := StandardMaterial3D.new()
    green.albedo_color = Color(0.08, 0.34, 0.15)
    leaves.material_override = green
    add_child(leaves)

func _make_player() -> void:
    var player := CharacterBody3D.new()
    player.name = "Player"
    player.set_script(PLAYER_SCRIPT)
    player.position = Vector3(0, 2, 0)
    add_child(player)

func _make_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var label := Label.new()
    label.text = "ANIME WORLD 3D   |   WASD: Move   SPACE: Jump   J/Click: Attack   E: Power"
    label.position = Vector2(22, 18)
    label.add_theme_font_size_override("font_size", 20)
    layer.add_child(label)
