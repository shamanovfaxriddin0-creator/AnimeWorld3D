extends StaticBody3D

var dialogue_label: Label3D
var prompt_label: Label3D

func _ready() -> void:
    name = "IslandGuide"
    add_to_group("quest_npcs")
    _build_character()
    _build_labels()

func _build_character() -> void:
    var robe := StandardMaterial3D.new()
    robe.albedo_color = Color(0.12, 0.38, 0.34)
    robe.roughness = 0.82
    var skin := StandardMaterial3D.new()
    skin.albedo_color = Color(0.78, 0.56, 0.40)
    var hair := StandardMaterial3D.new()
    hair.albedo_color = Color(0.16, 0.12, 0.10)

    _add_capsule(Vector3(0, 0.95, 0), 0.38, 1.15, robe)
    _add_sphere(Vector3(0, 1.82, 0), Vector3(0.31, 0.34, 0.30), skin)
    _add_sphere(Vector3(0, 2.03, 0.02), Vector3(0.33, 0.20, 0.31), hair)
    _add_sphere(Vector3(-0.11, 1.85, -0.26), Vector3(0.035, 0.05, 0.025), Color(0.08, 0.10, 0.12))
    _add_sphere(Vector3(0.11, 1.85, -0.26), Vector3(0.035, 0.05, 0.025), Color(0.08, 0.10, 0.12))

    var staff := MeshInstance3D.new()
    var staff_mesh := CylinderMesh.new()
    staff_mesh.top_radius = 0.045
    staff_mesh.bottom_radius = 0.06
    staff_mesh.height = 2.1
    staff.mesh = staff_mesh
    staff.position = Vector3(0.58, 1.0, 0.08)
    staff.rotation.z = -0.08
    var staff_material := StandardMaterial3D.new()
    staff_material.albedo_color = Color(0.42, 0.24, 0.12)
    staff.material_override = staff_material
    add_child(staff)

    var orb := MeshInstance3D.new()
    var orb_mesh := SphereMesh.new()
    orb_mesh.radius = 0.16
    orb_mesh.height = 0.32
    orb.mesh = orb_mesh
    orb.position = Vector3(0.58, 2.12, 0.08)
    var orb_material := StandardMaterial3D.new()
    orb_material.albedo_color = Color(0.25, 0.85, 1.0)
    orb_material.emission_enabled = true
    orb_material.emission = Color(0.08, 0.55, 1.0)
    orb.material_override = orb_material
    add_child(orb)

func _add_capsule(point: Vector3, radius: float, height: float, material: Material) -> void:
    var mesh_instance := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = height
    mesh_instance.mesh = mesh
    mesh_instance.position = point
    mesh_instance.material_override = material
    add_child(mesh_instance)

func _add_sphere(point: Vector3, size: Vector3, appearance: Variant) -> void:
    var mesh_instance := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh_instance.mesh = mesh
    mesh_instance.position = point
    mesh_instance.scale = size * 2.0
    if appearance is Material:
        mesh_instance.material_override = appearance
    else:
        var material := StandardMaterial3D.new()
        material.albedo_color = appearance as Color
        mesh_instance.material_override = material
    add_child(mesh_instance)

func _build_labels() -> void:
    var title := Label3D.new()
    title.text = "ISLAND GUIDE"
    title.position = Vector3(0, 2.65, 0)
    title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    title.font_size = 36
    title.modulate = Color(0.65, 0.92, 1.0)
    add_child(title)

    dialogue_label = Label3D.new()
    dialogue_label.position = Vector3(0, 3.25, 0)
    dialogue_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    dialogue_label.font_size = 24
    dialogue_label.modulate = Color(1.0, 0.94, 0.72)
    dialogue_label.text = "Talk to me!"
    add_child(dialogue_label)

func interact(player: Node) -> void:
    if not is_instance_valid(player):
        return
    var stage := int(player.get("island_quest_stage"))
    var progress := int(player.get("island_quest_progress"))
    if stage == 0:
        player.accept_island_quest()
        dialogue_label.text = "Defeat 3 Raiders!"
    elif stage == 1 and progress < 3:
        dialogue_label.text = "Raiders defeated: %d/3" % progress
    elif stage == 1 and progress >= 3:
        player.complete_island_quest()
        dialogue_label.text = "Thank you, hero!"
    else:
        dialogue_label.text = "The island is safe!"
    var timer := get_tree().create_timer(4.0)
    timer.timeout.connect(func():
        if is_instance_valid(dialogue_label):
            dialogue_label.text = "Talk to me!"
    )
