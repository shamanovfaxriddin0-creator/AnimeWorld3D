extends Area3D

var destination := Vector3.ZERO
var destination_name := "Frost Island"

func _ready() -> void:
    body_entered.connect(_on_body_entered)
    _build_portal_visual()

func _build_portal_visual() -> void:
    var ring := MeshInstance3D.new()
    var mesh := TorusMesh.new()
    mesh.inner_radius = 1.35
    mesh.outer_radius = 1.62
    ring.mesh = mesh
    ring.position.y = 1.65
    ring.rotation_degrees.x = 90.0
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.25, 0.82, 1.0)
    material.emission_enabled = true
    material.emission = Color(0.08, 0.55, 1.0)
    ring.material_override = material
    add_child(ring)

    var core := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 1.25
    sphere.height = 2.5
    core.mesh = sphere
    core.position.y = 1.65
    var core_material := StandardMaterial3D.new()
    core_material.albedo_color = Color(0.12, 0.55, 0.9, 0.28)
    core_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    core_material.emission_enabled = true
    core_material.emission = Color(0.04, 0.22, 0.55)
    core.material_override = core_material
    add_child(core)

    var label := Label3D.new()
    label.text = "TO " + destination_name.to_upper()
    label.position = Vector3(0, 3.65, 0)
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.font_size = 32
    label.modulate = Color(0.68, 0.92, 1.0)
    add_child(label)

func _on_body_entered(body: Node3D) -> void:
    if body.is_in_group("players"):
        body.global_position = destination
        if body is CharacterBody3D:
            body.velocity = Vector3.ZERO
        print("Travelled to ", destination_name)
