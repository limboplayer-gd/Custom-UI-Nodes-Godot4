## Touch/mouse gesture pad detecting directional swipes, taps, double-taps, and long-presses with a neon trail.
@tool
@icon("res://addons/custom_ui/icons/gesture_pad.svg")
class_name GesturePad
extends Control

## Emitted when a swipe gesture completes with normalized direction and speed (px/s).
signal swiped(direction: Vector2, speed: float)
## Emitted on a single quick tap/click.
signal tapped(position: Vector2)
## Emitted on a double tap/click within [member double_tap_window].
signal double_tapped(position: Vector2)
## Emitted when held still for [member long_press_time] seconds.
signal long_pressed(position: Vector2)

@export_group("Gesture Thresholds")
## Minimum drag distance in pixels to register as a swipe.
@export var min_swipe_distance: float = 45.0
## Maximum time window in seconds between two taps to trigger [signal double_tapped].
@export var double_tap_window: float = 0.28
## Hold duration in seconds required to trigger [signal long_pressed].
@export var long_press_time: float = 0.55
## Enables 8-directional (including diagonals) swipe snapping instead of 4-directional.
@export var eight_directions: bool = false

@export_group("Visual Trail")
## Color of the fading neon finger trail and hold progress ring.
@export var trail_color: Color = Color(0.557, 0.937, 0.592, 0.9)
## Base line width of the finger trail in pixels.
@export var trail_width: float = 6.0
## Duration in seconds for trail points to fade out.
@export var trail_lifetime: float = 0.35
## Shows a circular fill ring while holding for a long press.
@export var show_hold_ring: bool = true

var _points: Array[Dictionary] = []
var _is_pressing: bool = false
var _start_pos: Vector2 = Vector2.ZERO
var _current_pos: Vector2 = Vector2.ZERO
var _press_time: float = 0.0
var _last_tap_time: float = -10.0
var _long_press_fired: bool = false

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		if event.pressed:
			_is_pressing = true
			_start_pos = event.position
			_current_pos = event.position
			_press_time = 0.0
			_long_press_fired = false
			_add_point(event.position)
		else:
			if _is_pressing:
				_handle_release(event.position)
			_is_pressing = false
	elif (event is InputEventScreenDrag or event is InputEventMouseMotion) and _is_pressing:
		_current_pos = event.position
		_add_point(event.position)

func _add_point(pos: Vector2) -> void:
	_points.append({"pos": pos, "age": 0.0})
	queue_redraw()

func _handle_release(end_pos: Vector2) -> void:
	var delta_vec: Vector2 = end_pos - _start_pos
	var dist: float = delta_vec.length()
	if dist >= min_swipe_distance:
		var spd: float = dist / max(_press_time, 0.01)
		var dir: Vector2 = _snap_direction(delta_vec.normalized())
		swiped.emit(dir, spd)
	elif not _long_press_fired:
		var now: float = Time.get_ticks_msec() / 1000.0
		if now - _last_tap_time <= double_tap_window:
			double_tapped.emit(end_pos)
			_last_tap_time = -10.0
		else:
			tapped.emit(end_pos)
			_last_tap_time = now
	queue_redraw()

func _snap_direction(raw_dir: Vector2) -> Vector2:
	if eight_directions:
		var angle: float = snappedf(raw_dir.angle(), PI / 4.0)
		return Vector2(cos(angle), sin(angle)).round()
	if abs(raw_dir.x) > abs(raw_dir.y):
		return Vector2(sign(raw_dir.x), 0.0)
	return Vector2(0.0, sign(raw_dir.y))

func _process(delta: float) -> void:
	if _is_pressing:
		_press_time += delta
		var moved: float = _current_pos.distance_to(_start_pos)
		if not _long_press_fired and moved < min_swipe_distance * 0.5 and _press_time >= long_press_time:
			_long_press_fired = true
			long_pressed.emit(_current_pos)
		queue_redraw()
		
	if not _points.is_empty():
		for i in range(_points.size() - 1, -1, -1):
			_points[i]["age"] += delta
			if _points[i]["age"] >= trail_lifetime:
				_points.remove_at(i)
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(trail_color.r, trail_color.g, trail_color.b, 0.06), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(trail_color.r, trail_color.g, trail_color.b, 0.35), false, 1.5)
	
	if _points.size() >= 2:
		for i in range(_points.size() - 1):
			var p1: Dictionary = _points[i]
			var p2: Dictionary = _points[i + 1]
			var life: float = 1.0 - clamp(p2["age"] / trail_lifetime, 0.0, 1.0)
			var col: Color = Color(trail_color.r, trail_color.g, trail_color.b, trail_color.a * life)
			draw_line(p1["pos"], p2["pos"], col, max(1.0, trail_width * life), true)
			
	if show_hold_ring and _is_pressing and not _long_press_fired:
		var moved: float = _current_pos.distance_to(_start_pos)
		if moved < min_swipe_distance * 0.5 and _press_time > 0.1:
			var ratio: float = clamp(_press_time / max(long_press_time, 0.05), 0.0, 1.0)
			draw_arc(_current_pos, 26.0, -PI / 2.0, -PI / 2.0 + TAU * ratio, 32, trail_color, 3.0, true)
