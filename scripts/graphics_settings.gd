extends CanvasLayer

const CONFIG_PATH := "user://animeworld_graphics.cfg"
const PRESET_NAMES := ["Ultra", "High", "Balanced", "Performance"]
const PRESET_SCALE := [1.0, 1.0, 0.85, 0.70]
const PRESET_MSAA := [Viewport.MSAA_4X, Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_DISABLED]

var selected_preset := 0
var preset_picker: OptionButton
var panel: PanelContainer
var shadow_lights: Array[DirectionalLight3D] = []

func _ready() -> void:
    _load_preset()
    _build_panel()
    _collect_lights()
    _apply_preset()

func _collect_lights() -> void:
    shadow_lights.clear()
    for node in get_tree().get_nodes_in_group("graphics_shadow_lights"):
        if node is DirectionalLight3D:
            shadow_lights.append(node)

func _build_panel() -> void:
    var open_button := Button.new()
    open_button.name = "GraphicsSettingsButton"
    open_button.text = "⚙  GRAPHICS"
    open_button.position = Vector2(-174, 18)
    open_button.size = Vector2(156, 44)
    open_button.anchor_left = 1.0
    open_button.anchor_right = 1.0
    open_button.offset_left = -174
    open_button.offset_right = -18
    open_button.offset_top = 18
    open_button.offset_bottom = 62
    open_button.focus_mode = Control.FOCUS_NONE
    add_child(open_button)

    panel = PanelContainer.new()
    panel.name = "GraphicsSettingsPanel"
    panel.anchor_left = 1.0
    panel.anchor_right = 1.0
    panel.offset_left = -250
    panel.offset_right = -18
    panel.offset_top = 72
    panel.offset_bottom = 190
    panel.visible = false
    add_child(panel)

    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 10)
    panel.add_child(layout)

    var heading := Label.new()
    heading.text = "GRAPHICS QUALITY"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 17)
    layout.add_child(heading)

    preset_picker = OptionButton.new()
    preset_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    for preset_name in PRESET_NAMES:
        preset_picker.add_item(preset_name)
    preset_picker.select(selected_preset)
    preset_picker.item_selected.connect(_on_preset_selected)
    layout.add_child(preset_picker)

    var hint := Label.new()
    hint.text = "Higher quality may reduce FPS and increase heat"
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint.add_theme_font_size_override("font_size", 11)
    layout.add_child(hint)

    open_button.pressed.connect(func() -> void:
        panel.visible = not panel.visible
    )

func _on_preset_selected(index: int) -> void:
    selected_preset = clampi(index, 0, PRESET_NAMES.size() - 1)
    _save_preset()
    _apply_preset()

func _apply_preset() -> void:
    var viewport := get_viewport()
    viewport.scaling_3d_scale = PRESET_SCALE[selected_preset]
    viewport.msaa_3d = PRESET_MSAA[selected_preset]
    viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if selected_preset <= 1 else Viewport.SCREEN_SPACE_AA_DISABLED
    var shadows_enabled := selected_preset <= 1
    for light in shadow_lights:
        if is_instance_valid(light):
            light.shadow_enabled = shadows_enabled

func _load_preset() -> void:
    var config := ConfigFile.new()
    if config.load(CONFIG_PATH) == OK:
        selected_preset = clampi(int(config.get_value("graphics", "preset", 0)), 0, PRESET_NAMES.size() - 1)

func _save_preset() -> void:
    var config := ConfigFile.new()
    config.set_value("graphics", "preset", selected_preset)
    config.save(CONFIG_PATH)
