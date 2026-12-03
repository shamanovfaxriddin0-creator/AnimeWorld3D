extends CanvasLayer

signal attack_pressed
signal power_pressed
signal jump_pressed
signal weapon_switch_pressed
signal nova_pressed
signal dash_pressed
signal sprint_changed(active: bool)
signal camera_dragged(delta: Vector2)
signal interact_pressed

var look_touch_index := -1

var buttons: Dictionary = {}
var move_actions := {
    "left": "ui_left",
    "right": "ui_right",
    "up": "ui_up",
    "down": "ui_down"
}

func _ready() -> void:
    if not DisplayServer.is_touchscreen_available():
        return

    _create_button("left", "◀", true, func(): Input.action_press(move_actions["left"]), func(): Input.action_release(move_actions["left"]))
    _create_button("right", "▶", true, func(): Input.action_press(move_actions["right"]), func(): Input.action_release(move_actions["right"]))
    _create_button("up", "▲", true, func(): Input.action_press(move_actions["up"]), func(): Input.action_release(move_actions["up"]))
    _create_button("down", "▼", true, func(): Input.action_press(move_actions["down"]), func(): Input.action_release(move_actions["down"]))
    _create_button("attack", "ATK", false, func(): attack_pressed.emit())
    _create_button("power", "POWER", false, func(): power_pressed.emit())
    _create_button("jump", "JUMP", false, func(): jump_pressed.emit())
    _create_button("swap", "SWAP", false, func(): weapon_switch_pressed.emit())
    _create_button("nova", "NOVA", false, func(): nova_pressed.emit())
    _create_button("dash", "DASH", false, func(): dash_pressed.emit())
    _create_button("sprint", "RUN", true, func(): sprint_changed.emit(true), func(): sprint_changed.emit(false))
    _create_button("talk", "TALK", false, func(): interact_pressed.emit())

    get_viewport().size_changed.connect(_layout_controls)
    _layout_controls()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        var touch := event as InputEventScreenTouch
        var viewport_size := get_viewport().get_visible_rect().size
        if touch.pressed and touch.position.x >= viewport_size.x * 0.48 and touch.position.y < viewport_size.y * 0.62:
            look_touch_index = touch.index
        elif not touch.pressed and touch.index == look_touch_index:
            look_touch_index = -1
    elif event is InputEventScreenDrag:
        var drag := event as InputEventScreenDrag
        if drag.index == look_touch_index:
            camera_dragged.emit(drag.relative)

func _create_button(key: String, caption: String, is_movement: bool, down_callback: Callable, up_callback: Callable = Callable()) -> void:
    var button := Button.new()
    button.name = "Touch_" + key
    button.text = caption
    button.focus_mode = Control.FOCUS_NONE
    button.custom_minimum_size = Vector2(56, 56)
    button.add_theme_font_size_override("font_size", 15 if caption.length() <= 4 else 11)
    var accent := Color(0.12, 0.62, 0.82) if is_movement else Color(0.78, 0.28, 0.12)
    button.add_theme_stylebox_override("normal", _button_style(Color(0.035, 0.075, 0.12, 0.82), accent.darkened(0.35)))
    button.add_theme_stylebox_override("hover", _button_style(Color(0.07, 0.16, 0.23, 0.94), accent))
    button.add_theme_stylebox_override("pressed", _button_style(accent.darkened(0.18), Color(0.88, 0.96, 1.0)))
    button.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
    button.add_theme_color_override("font_hover_color", Color.WHITE)
    button.add_theme_color_override("font_pressed_color", Color.WHITE)
    button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    add_child(button)
    buttons[key] = button

    if is_movement:
        button.button_down.connect(down_callback)
        button.button_up.connect(up_callback)
        button.tree_exiting.connect(up_callback)
    else:
        button.pressed.connect(down_callback)

func _layout_controls() -> void:
    if buttons.is_empty():
        return

    var viewport_size := get_viewport().get_visible_rect().size
    var unit := clampf(minf(viewport_size.x, viewport_size.y) * 0.115, 48.0, 70.0)
    var gap := unit * 0.12
    var margin := maxf(12.0, unit * 0.22)

    _place("left", Vector2(margin, -unit - margin), Vector2(unit, unit), false)
    _place("right", Vector2(margin + unit * 2.0 + gap * 2.0, -unit - margin), Vector2(unit, unit), false)
    _place("up", Vector2(margin + unit + gap, -unit * 2.0 - gap - margin), Vector2(unit, unit), false)
    _place("down", Vector2(margin + unit + gap, -margin), Vector2(unit, unit), false)
    _place("sprint", Vector2(margin, -unit * 2.0 - gap - margin), Vector2(unit, unit), false)
    _place("talk", Vector2(margin + unit * 2.0 + gap * 2.0, -margin), Vector2(unit, unit), false)

    _place("attack", Vector2(-unit - margin, -unit - margin), Vector2(unit, unit), true)
    _place("power", Vector2(-unit * 2.0 - gap - margin, -unit * 2.0 - gap - margin), Vector2(unit, unit), true)
    _place("jump", Vector2(-unit - margin, -unit * 2.0 - gap - margin), Vector2(unit, unit), true)
    _place("swap", Vector2(-unit * 2.0 - gap - margin, -unit - margin), Vector2(unit, unit), true)
    _place("nova", Vector2(-unit * 2.0 - gap - margin, -margin), Vector2(unit, unit), true)
    _place("dash", Vector2(-unit - margin, -margin), Vector2(unit, unit), true)

func _place(key: String, bottom_offset: Vector2, button_size: Vector2, right_anchored: bool) -> void:
    var button: Button = buttons[key]
    button.anchor_left = 1.0 if right_anchored else 0.0
    button.anchor_right = 1.0 if right_anchored else 0.0
    button.anchor_top = 1.0
    button.anchor_bottom = 1.0
    button.offset_left = bottom_offset.x
    button.offset_top = bottom_offset.y
    button.offset_right = bottom_offset.x + button_size.x
    button.offset_bottom = bottom_offset.y + button_size.y

func _button_style(fill: Color, outline: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = outline
    style.set_border_width_all(2)
    style.set_corner_radius_all(14)
    style.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
    style.shadow_size = 4
    style.content_margin_left = 5.0
    style.content_margin_right = 5.0
    style.content_margin_top = 4.0
    style.content_margin_bottom = 4.0
    return style

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
        _release_all_movement()

func _release_all_movement() -> void:
    for action in move_actions.values():
        Input.action_release(action)
    sprint_changed.emit(false)
    look_touch_index = -1
