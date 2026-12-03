extends CanvasLayer

signal attack_pressed
signal power_pressed
signal jump_pressed
signal weapon_switch_pressed

func _ready() -> void:
    if not DisplayServer.is_touchscreen_available():
        return
    _add_move_button("◀", Vector2(24, -104), "ui_left")
    _add_move_button("▶", Vector2(160, -104), "ui_right")
    _add_move_button("▲", Vector2(92, -176), "ui_up")
    _add_move_button("▼", Vector2(92, -32), "ui_down")
    _add_action_button("ATK", Vector2(-184, -104), attack_pressed.emit)
    _add_action_button("POWER", Vector2(-112, -184), power_pressed.emit)
    _add_action_button("JUMP", Vector2(-112, -32), jump_pressed.emit)
    _add_action_button("SWAP", Vector2(-184, -32), weapon_switch_pressed.emit)

func _add_move_button(caption: String, offset: Vector2, action: String) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(64, 64)
    button.anchor_left = 0.0
    button.anchor_top = 1.0
    button.anchor_right = 0.0
    button.anchor_bottom = 1.0
    button.offset_left = offset.x
    button.offset_top = offset.y
    button.offset_right = offset.x + 64
    button.offset_bottom = offset.y + 64
    button.modulate = Color(1, 1, 1, 0.78)
    add_child(button)
    button.button_down.connect(func(): Input.action_press(action))
    button.button_up.connect(func(): Input.action_release(action))
    button.tree_exiting.connect(func(): Input.action_release(action))

func _add_action_button(caption: String, offset: Vector2, callback: Callable) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(76, 64)
    button.anchor_left = 1.0
    button.anchor_top = 1.0
    button.anchor_right = 1.0
    button.anchor_bottom = 1.0
    button.offset_left = offset.x
    button.offset_top = offset.y
    button.offset_right = offset.x + 76
    button.offset_bottom = offset.y + 64
    button.modulate = Color(1, 1, 1, 0.84)
    add_child(button)
    button.pressed.connect(callback)
