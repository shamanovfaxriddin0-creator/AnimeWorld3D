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

class VirtualJoystick extends Control:
    signal vector_changed(value: Vector2)

    var touch_index := -1
    var value := Vector2.ZERO
    var knob_offset := Vector2.ZERO

    func _ready() -> void:
        custom_minimum_size = Vector2(148.0, 148.0)
        mouse_filter = Control.MOUSE_FILTER_STOP
        queue_redraw()

    func _gui_input(event: InputEvent) -> void:
        if event is InputEventScreenTouch:
            var touch := event as InputEventScreenTouch
            if touch.pressed and touch_index == -1 and Rect2(Vector2.ZERO, size).has_point(touch.position):
                touch_index = touch.index
                _update_stick(touch.position)
                accept_event()
            elif not touch.pressed and touch.index == touch_index:
                touch_index = -1
                _set_value(Vector2.ZERO)
                accept_event()
        elif event is InputEventScreenDrag:
            var drag := event as InputEventScreenDrag
            if drag.index == touch_index:
                _update_stick(drag.position)
                accept_event()

    func _update_stick(pointer: Vector2) -> void:
        var center := size * 0.5
        var radius := minf(size.x, size.y) * 0.38
        var offset := (pointer - center).limit_length(radius)
        var next_value := offset / maxf(radius, 1.0)
        var magnitude := next_value.length()
        if magnitude < 0.14:
            next_value = Vector2.ZERO
        else:
            next_value = next_value.normalized() * clampf((magnitude - 0.14) / 0.86, 0.0, 1.0)
        knob_offset = offset
        _set_value(next_value)

    func _set_value(next_value: Vector2) -> void:
        value = next_value
        if value == Vector2.ZERO:
            knob_offset = Vector2.ZERO
        queue_redraw()
        vector_changed.emit(value)

    func reset() -> void:
        touch_index = -1
        _set_value(Vector2.ZERO)

    func _draw() -> void:
        var center := size * 0.5
        var radius := minf(size.x, size.y) * 0.38
        draw_circle(center, radius + 8.0, Color(0.015, 0.035, 0.065, 0.28))
        draw_circle(center, radius, Color(0.035, 0.085, 0.13, 0.62))
        draw_arc(center, radius, 0.0, TAU, 64, Color(0.30, 0.72, 0.92, 0.72), 2.0, true)
        draw_circle(center + knob_offset, radius * 0.38, Color(0.16, 0.62, 0.84, 0.92))
        draw_arc(center + knob_offset, radius * 0.38, 0.0, TAU, 48, Color(0.78, 0.95, 1.0, 0.9), 2.0, true)

var look_touch_index := -1
var buttons: Dictionary = {}
var movement_joystick: VirtualJoystick
var move_actions := {
    "left": "ui_left",
    "right": "ui_right",
    "up": "ui_up",
    "down": "ui_down"
}

func _ready() -> void:
    if not DisplayServer.is_touchscreen_available():
        return

    _create_joystick()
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

func _create_joystick() -> void:
    movement_joystick = VirtualJoystick.new()
    movement_joystick.name = "MovementJoystick"
    movement_joystick.vector_changed.connect(_on_move_vector_changed)
    add_child(movement_joystick)

func _on_move_vector_changed(value: Vector2) -> void:
    _set_movement_action(move_actions["left"], maxf(-value.x, 0.0))
    _set_movement_action(move_actions["right"], maxf(value.x, 0.0))
    _set_movement_action(move_actions["up"], maxf(-value.y, 0.0))
    _set_movement_action(move_actions["down"], maxf(value.y, 0.0))

func _set_movement_action(action_name: String, strength: float) -> void:
    var safe_strength := clampf(strength, 0.0, 1.0)
    if safe_strength <= 0.01:
        Input.action_release(action_name)
    else:
        Input.action_press(action_name, safe_strength)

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

    var stick_size := clampf(minf(viewport_size.x, viewport_size.y) * 0.245, 132.0, 164.0)
    if is_instance_valid(movement_joystick):
        movement_joystick.position = Vector2(margin, viewport_size.y - stick_size - margin)
        movement_joystick.size = Vector2(stick_size, stick_size)

    _place("sprint", Vector2(margin, -stick_size - margin - unit - gap), Vector2(unit, unit), false)
    _place("talk", Vector2(margin + stick_size + 8.0, -unit - margin), Vector2(unit, unit), false)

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
    if is_instance_valid(movement_joystick):
        movement_joystick.reset()
    sprint_changed.emit(false)
    look_touch_index = -1
