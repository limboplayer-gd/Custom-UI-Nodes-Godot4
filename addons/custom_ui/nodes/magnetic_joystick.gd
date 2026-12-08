## Cross-platform virtual joystick combining dynamic/magnetic base tracking, sprint zones, auto-sprint lock, axis snapping, haptics, and InputMap integration.
@tool
@icon("res://addons/custom_ui/icons/magnetic_joystick.svg")
extends Control

## Emitted when the joystick knob moves with a normalized direction vector.
signal joystick_moved(output: Vector2)
## Emitted when the user releases the joystick.
signal joystick_released
## Emitted when the sprint zone state changes.
signal sprint_toggled(is_sprinting: bool)
## Emitted when auto-sprint lock engages or disengages.
signal sprint_lock_changed(is_locked: bool)

enum JoystickMode {
	FIXED,     ## Stays at the center of the Control rect.
	DYNAMIC,   ## Appears wherever the user touches inside the Control rect.
	FOLLOWING  ## Appears under the finger and smoothly slides to follow if dragged beyond clamp_zone.
}

enum AxisMode {
	ANALOG,    ## Smooth 360-degree directional input.
	EIGHT_WAY, ## Snaps output to 8 cardinal and diagonal directions.
	FOUR_WAY   ## Snaps output to 4 cardinal directions (Up, Down, Left, Right).
}

@export_group("Behavior")
## Positioning behavior of the outer base ring.
@export var mode: JoystickMode = JoystickMode.DYNAMIC:
	set(value):
		mode = value
		_reset_joystick(false)

## Directional snapping mode for output vector.
@export var axis_mode: AxisMode = AxisMode.ANALOG:
	set(value):
		axis_mode = value
		queue_redraw()

## Center deadzone threshold (0.0 to 0.9) to ignore minor finger jitter.
@export_range(0.0, 0.9, 0.01) var deadzone: float = 0.15
## Maximum deflection distance in pixels for the inner knob.
@export var clamp_zone: float = 90.0:
	set(value):
		clamp_zone = maxf(1.0, value)
		queue_redraw()

## Clamps the outer ring inside this Control's bounds when using FOLLOWING mode.
@export var clamp_to_bounds: bool = true

## Hides the joystick at runtime when idle and sprint lock is inactive.
@export var hide_when_idle: bool = true:
	set(value):
		hide_when_idle = value
		queue_redraw()

@export_group("InputMap")
## Automatically drives InputMap actions based on joystick deflection.
@export var use_input_actions: bool = false
@export var action_left: StringName = &"ui_left"
@export var action_right: StringName = &"ui_right"
@export var action_up: StringName = &"ui_up"
@export var action_down: StringName = &"ui_down"
@export var action_sprint: StringName = &""

@export_group("Sprint Zone")
## Enables an outer sprint ring triggered when dragging past [member sprint_threshold].
@export var enable_sprint_zone: bool = true:
	set(value):
		enable_sprint_zone = value
		queue_redraw()

## Multiplier of [member clamp_zone] required to trigger sprint (e.g., 1.35 = 135% of radius).
@export_range(1.05, 2.5, 0.05) var sprint_threshold: float = 1.35:
	set(value):
		sprint_threshold = value
		queue_redraw()

## Locks sprint active after holding in the sprint zone for [member sprint_lock_hold_time] seconds.
@export var enable_sprint_lock: bool = true
@export_range(0.2, 3.0, 0.1) var sprint_lock_hold_time: float = 0.85

## Highlight color used when sprinting or locking sprint.
@export var sprint_color: Color = Color(1.0, 0.45, 0.15, 0.9):
	set(value):
		sprint_color = value
		queue_redraw()

## Draws the outer sprint threshold ring and lock progress arc.
@export var show_sprint_ring: bool = true:
	set(value):
		show_sprint_ring = value
		queue_redraw()

@export_group("Haptics")
## Triggers subtle handheld vibration feedback on mobile devices.
@export var enable_haptics: bool = true
@export_range(1, 100, 1) var deadzone_vibrate_ms: int = 12
@export_range(1, 150, 1) var sprint_vibrate_ms: int = 25

@export_group("Animation")
## Smoothly springs the knob back to center upon release.
@export var smooth_return: bool = true
@export_range(0.01, 0.5, 0.01) var return_duration: float = 0.12

@export_group("Appearance - Procedural")
## Outer ring visual radius in pixels.
@export var base_radius: float = 90.0:
	set(value):
		base_radius = maxf(10.0, value)
		queue_redraw()

## Inner movable knob radius in pixels.
@export var knob_radius: float = 36.0:
	set(value):
		knob_radius = maxf(5.0, value)
		queue_redraw()

@export var base_color: Color = Color(1.0, 1.0, 1.0, 0.22):
	set(value):
		base_color = value
		queue_redraw()

@export var base_outline_color: Color = Color(1.0, 1.0, 1.0, 0.55):
	set(value):
		base_outline_color = value
		queue_redraw()

@export var outline_width: float = 2.5:
	set(value):
		outline_width = maxf(0.0, value)
		queue_redraw()

@export var knob_color: Color = Color(1.0, 1.0, 1.0, 0.85):
	set(value):
		knob_color = value
		queue_redraw()

@export_group("Appearance - Custom Sprites")
## Optional custom texture for the outer base ring.
@export var base_texture: Texture2D:
	set(value):
		base_texture = value
		queue_redraw()

## Optional custom texture for the inner movable knob.
@export var knob_texture: Texture2D:
	set(value):
		knob_texture = value
		queue_redraw()

## Current normalized output vector (-1.0 to 1.0 on each axis).
var output_vector: Vector2 = Vector2.ZERO
## True when the user drags the knob past the sprint threshold or sprint is locked.
var is_sprinting: bool = false
## True when auto-sprint lock is currently active.
var is_sprint_locked: bool = false

var _touch_index: int = -1
var _mouse_active: bool = false
var _base_position: Vector2 = Vector2.ZERO
var _knob_position: Vector2 = Vector2.ZERO
var _was_active: bool = false
var _sprint_hold_timer: float = 0.0
var _return_tween: Tween


func _ready() -> void:
	set_process(true)
	set_process_input(true)
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(220.0, 220.0)
	_reset_joystick(false)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	var is_held: bool = _touch_index != -1 or _mouse_active
	if enable_sprint_zone and enable_sprint_lock and is_sprinting and not is_sprint_locked and is_held:
		_sprint_hold_timer += delta
		queue_redraw()
		if _sprint_hold_timer >= sprint_lock_hold_time:
			_engage_sprint_lock()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_reset_joystick(false)


func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not is_visible_in_tree():
		return

	if event is InputEventScreenTouch:
		var local_event := make_input_local(event) as InputEventScreenTouch
		_handle_screen_touch(local_event)
	elif event is InputEventScreenDrag:
		if event.index == _touch_index:
			var local_event := make_input_local(event) as InputEventScreenDrag
			_update_knob(local_event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		var local_event := make_input_local(event) as InputEventMouseButton
		_handle_mouse_button(local_event)
	elif event is InputEventMouseMotion and _mouse_active:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		var local_event := make_input_local(event) as InputEventMouseMotion
		_update_knob(local_event.position)


func _handle_screen_touch(event: InputEventScreenTouch) -> void:
	if event.pressed and _touch_index == -1 and not _mouse_active:
		if _is_point_valid(event.position):
			_start_press(event.position, event.index, false)
	elif not event.pressed and event.index == _touch_index:
		_end_press()


func _handle_mouse_button(event: InputEventMouseButton) -> void:
	if event.pressed and _touch_index == -1 and not _mouse_active:
		if _is_point_valid(event.position):
			_start_press(event.position, -1, true)
	elif not event.pressed and _mouse_active:
		_end_press()


func _start_press(local_pos: Vector2, touch_idx: int, is_mouse: bool) -> void:
	if _return_tween and _return_tween.is_valid():
		_return_tween.kill()
	if is_sprint_locked:
		_disengage_sprint_lock()
	_touch_index = touch_idx
	_mouse_active = is_mouse
	if mode == JoystickMode.DYNAMIC or mode == JoystickMode.FOLLOWING:
		_base_position = _clamp_base_pos(local_pos)
	_update_knob(local_pos)


func _end_press() -> void:
	if is_sprint_locked:
		_touch_index = -1
		_mouse_active = false
		queue_redraw()
	else:
		_reset_joystick(smooth_return and not Engine.is_editor_hint())
		joystick_released.emit()


func _is_point_valid(local_pos: Vector2) -> bool:
	if mode == JoystickMode.FIXED:
		return local_pos.distance_to(_base_position) <= base_radius * 1.25
	return Rect2(Vector2.ZERO, size).has_point(local_pos)


func _clamp_base_pos(pos: Vector2) -> Vector2:
	if not clamp_to_bounds:
		return pos
	var margin: float = minf(base_radius, minf(size.x, size.y) * 0.45)
	return Vector2(
		clampf(pos.x, margin, maxf(margin, size.x - margin)),
		clampf(pos.y, margin, maxf(margin, size.y - margin))
	)


func _update_knob(touch_pos: Vector2) -> void:
	var delta: Vector2 = touch_pos - _base_position
	var distance: float = delta.length()
	var raw_dir: Vector2 = delta.normalized() if distance > 0.0 else Vector2.ZERO
	var snapped_dir: Vector2 = _apply_axis_snap(raw_dir)

	if mode == JoystickMode.FOLLOWING and distance > clamp_zone:
		var excess: float = distance - clamp_zone
		_base_position = _clamp_base_pos(_base_position + raw_dir * excess)
		delta = touch_pos - _base_position
		distance = delta.length()

	var clamped_distance: float = minf(distance, clamp_zone)
	_knob_position = _base_position + snapped_dir * clamped_distance

	var strength: float = clamped_distance / clamp_zone
	if strength < deadzone:
		output_vector = Vector2.ZERO
		_was_active = false
	else:
		if not _was_active:
			_was_active = true
			_trigger_haptic(deadzone_vibrate_ms)
		var adjusted_strength: float = inverse_lerp(deadzone, 1.0, strength)
		output_vector = snapped_dir * adjusted_strength

	var new_sprint_state: bool = enable_sprint_zone and (distance >= clamp_zone * sprint_threshold)
	if new_sprint_state != is_sprinting:
		is_sprinting = new_sprint_state
		_sprint_hold_timer = 0.0
		if is_sprinting:
			_trigger_haptic(sprint_vibrate_ms)
		elif is_sprint_locked:
			_disengage_sprint_lock()
		sprint_toggled.emit(is_sprinting)

	_update_input_actions()
	joystick_moved.emit(output_vector)
	queue_redraw()


func _apply_axis_snap(dir: Vector2) -> Vector2:
	if dir == Vector2.ZERO or axis_mode == AxisMode.ANALOG:
		return dir
	var angle: float = dir.angle()
	var step: float = PI / 4.0 if axis_mode == AxisMode.EIGHT_WAY else PI / 2.0
	var snapped_angle: float = snappedf(angle, step)
	return Vector2.from_angle(snapped_angle)


func _engage_sprint_lock() -> void:
	is_sprint_locked = true
	_trigger_haptic(sprint_vibrate_ms * 2)
	sprint_lock_changed.emit(true)
	queue_redraw()


func _disengage_sprint_lock() -> void:
	is_sprint_locked = false
	_sprint_hold_timer = 0.0
	sprint_lock_changed.emit(false)
	queue_redraw()


func _reset_joystick(animate: bool) -> void:
	_touch_index = -1
	_mouse_active = false
	_was_active = false
	_sprint_hold_timer = 0.0
	output_vector = Vector2.ZERO

	if is_sprint_locked:
		_disengage_sprint_lock()
	if is_sprinting:
		is_sprinting = false
		sprint_toggled.emit(false)

	_release_all_input_actions()

	var target_center: Vector2 = size * 0.5
	if animate and is_inside_tree():
		if _return_tween and _return_tween.is_valid():
			_return_tween.kill()
		_return_tween = create_tween()
		_return_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_return_tween.tween_method(_set_animated_positions, _knob_position, target_center, return_duration)
	else:
		_base_position = target_center
		_knob_position = target_center
		queue_redraw()


func _set_animated_positions(pos: Vector2) -> void:
	_knob_position = pos
	if mode != JoystickMode.FIXED:
		_base_position = _base_position.lerp(size * 0.5, 0.35)
	queue_redraw()


func _update_input_actions() -> void:
	if not use_input_actions:
		return

	_apply_axis_action(action_left, maxf(0.0, -output_vector.x))
	_apply_axis_action(action_right, maxf(0.0, output_vector.x))
	_apply_axis_action(action_up, maxf(0.0, -output_vector.y))
	_apply_axis_action(action_down, maxf(0.0, output_vector.y))

	if action_sprint != &"":
		if is_sprinting:
			Input.action_press(action_sprint)
		else:
			Input.action_release(action_sprint)


func _apply_axis_action(action_name: StringName, strength: float) -> void:
	if action_name == &"":
		return
	if strength > 0.0:
		Input.action_press(action_name, strength)
	else:
		Input.action_release(action_name)


func _release_all_input_actions() -> void:
	if not use_input_actions:
		return
	for action_name: StringName in [action_left, action_right, action_up, action_down, action_sprint]:
		if action_name != &"" and Input.is_action_pressed(action_name):
			Input.action_release(action_name)


func _trigger_haptic(duration_ms: int) -> void:
	if enable_haptics and not Engine.is_editor_hint():
		Input.vibrate_handheld(duration_ms)


## Returns the current normalized direction vector.
func get_output() -> Vector2:
	return output_vector


## Returns true when the joystick is actively deflected or sprint-locked.
func is_pressed() -> bool:
	return _touch_index != -1 or _mouse_active or is_sprint_locked


func _draw() -> void:
	var is_animating: bool = _return_tween != null and _return_tween.is_valid() and _return_tween.is_running()
	if hide_when_idle and _touch_index == -1 and not _mouse_active and not is_sprint_locked and not is_animating and not Engine.is_editor_hint():
		return

	if enable_sprint_zone and show_sprint_ring:
		var sprint_radius: float = clamp_zone * sprint_threshold
		var ring_alpha: float = 0.55 if is_sprinting else 0.15
		var ring_color := Color(sprint_color.r, sprint_color.g, sprint_color.b, ring_alpha)
		draw_arc(_base_position, sprint_radius, 0.0, TAU, 64, ring_color, 2.0, true)

		if enable_sprint_lock and _sprint_hold_timer > 0.0 and not is_sprint_locked:
			var progress: float = clampf(_sprint_hold_timer / sprint_lock_hold_time, 0.0, 1.0)
			draw_arc(_base_position, sprint_radius, -PI * 0.5, -PI * 0.5 + TAU * progress, 64, sprint_color, 4.0, true)

	if base_texture:
		var base_size := Vector2.ONE * (base_radius * 2.0)
		var base_rect := Rect2(_base_position - base_size * 0.5, base_size)
		draw_texture_rect(base_texture, base_rect, false, base_color)
	else:
		draw_circle(_base_position, base_radius, base_color)
		if outline_width > 0.0:
			var current_outline: Color = sprint_color if is_sprinting else base_outline_color
			draw_arc(_base_position, base_radius, 0.0, TAU, 64, current_outline, outline_width, true)

	var active_knob_color: Color = sprint_color if is_sprinting else knob_color
	if knob_texture:
		var knob_size := Vector2.ONE * (knob_radius * 2.0)
		var knob_rect := Rect2(_knob_position - knob_size * 0.5, knob_size)
		draw_texture_rect(knob_texture, knob_rect, false, active_knob_color)
	else:
		draw_circle(_knob_position, knob_radius, active_knob_color)
		if is_sprint_locked:
			draw_arc(_knob_position, knob_radius * 0.55, 0.0, TAU, 32, Color.WHITE, 2.5, true)
