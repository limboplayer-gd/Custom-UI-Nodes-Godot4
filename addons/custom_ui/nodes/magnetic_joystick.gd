## Dynamic touch joystick that spawns under the player's finger within its bounds.
##
## Supports multi-touch, customizable deadzones, optional floating base follow,
## and procedural drawing without external textures.
@tool
@icon("res://addons/custom_ui/icons/magnetic_joystick.svg")
class_name MagneticJoystick
extends Control

## Emitted whenever the joystick deflection changes. [param direction] is normalized (-1.0 to 1.0).
signal joystick_moved(direction: Vector2)
## Emitted when the finger is lifted and the joystick returns to neutral.
signal joystick_released

## Current normalized joystick direction vector (from -1.0 to 1.0).
var output: Vector2 = Vector2.ZERO

@export_group("Joystick Dimensions")
## Outer ring radius in pixels.
@export var max_radius: float = 80.0:
	set(val):
		max_radius = val
		queue_redraw()

## Inner movable knob radius in pixels.
@export var knob_radius: float = 30.0:
	set(val):
		knob_radius = val
		queue_redraw()

## Center deadzone threshold (0.0 to 0.5) to ignore minor finger jitter.
@export_range(0.0, 0.5) var deadzone: float = 0.15

@export_group("Floating Base")
## When enabled, the outer ring smoothly slides to follow the finger if dragged beyond [member max_radius].
@export var follow_finger: bool = false
## Clamps the floating base inside this control's rectangle when [member follow_finger] is enabled.
@export var clamp_to_bounds: bool = true

@export_group("Appearance")
## Color of the outer ring and translucent background fill.
@export var base_color: Color = Color(1.0, 1.0, 1.0, 0.25):
	set(val):
		base_color = val
		queue_redraw()

## Color of the inner movable knob.
@export var knob_color: Color = Color(1.0, 1.0, 1.0, 0.75):
	set(val):
		knob_color = val
		queue_redraw()

## Hides the joystick at runtime when no finger is touching it.
@export var hide_when_idle: bool = true

var _touch_index: int = -1
var _base_pos: Vector2 = Vector2.ZERO
var _knob_pos: Vector2 = Vector2.ZERO
var _active: bool = false

func _ready() -> void:
	_update_center()
	resized.connect(_update_center)
	
	if Engine.is_editor_hint():
		_active = true
	else:
		_active = not hide_when_idle
	queue_redraw()

func _update_center() -> void:
	if _touch_index == -1:
		_base_pos = size / 2.0
		_knob_pos = _base_pos
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
		
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
			_active = true
			_base_pos = event.position
			_knob_pos = event.position
			output = Vector2.ZERO
			queue_redraw()
		elif not event.pressed and event.index == _touch_index:
			_reset_joystick()
			
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_update_knob(event.position)

func _update_knob(touch_pos: Vector2) -> void:
	var delta_vec: Vector2 = touch_pos - _base_pos
	var dist: float = delta_vec.length()
	
	if dist > max_radius:
		var dir: Vector2 = delta_vec.normalized()
		if follow_finger:
			_base_pos = touch_pos - dir * max_radius
			if clamp_to_bounds:
				var min_p := Vector2(max_radius, max_radius)
				var max_p := Vector2(max(size.x - max_radius, max_radius), max(size.y - max_radius, max_radius))
				_base_pos = _base_pos.clamp(min_p, max_p)
			delta_vec = (touch_pos - _base_pos).limit_length(max_radius)
		else:
			delta_vec = dir * max_radius
		
	_knob_pos = _base_pos + delta_vec
	
	var strength: float = clamp(delta_vec.length() / max(max_radius, 0.001), 0.0, 1.0)
	if strength < deadzone:
		output = Vector2.ZERO
	else:
		var adjusted: float = inverse_lerp(deadzone, 1.0, strength)
		output = delta_vec.normalized() * adjusted
		
	joystick_moved.emit(output)
	queue_redraw()

func _reset_joystick() -> void:
	_touch_index = -1
	output = Vector2.ZERO
	_base_pos = size / 2.0
	_knob_pos = _base_pos
	if hide_when_idle:
		_active = false
	joystick_released.emit()
	queue_redraw()

func _draw() -> void:
	if not _active and not Engine.is_editor_hint():
		return
	draw_arc(_base_pos, max_radius, 0, TAU, 48, base_color, 4.0, true)
	draw_circle(_base_pos, max_radius, Color(base_color.r, base_color.g, base_color.b, base_color.a * 0.3))
	draw_circle(_knob_pos, knob_radius, knob_color)
