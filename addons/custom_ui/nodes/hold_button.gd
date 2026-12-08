## Press-and-hold interactive Control with radial ring or linear progress bar, haptics, and rollback animation.
@tool
@icon("res://addons/custom_ui/icons/hold_button.svg")
class_name HoldButton
extends Control

signal hold_started
signal hold_progress(ratio: float)
signal hold_canceled
signal hold_completed

enum ProgressStyle {
	RADIAL_RING, ## Circular progress ring drawn around the center.
	LINEAR_BAR   ## Horizontal progress fill bar across the bottom or full button.
}

@export_group("Hold Settings")
@export_range(0.15, 10.0, 0.05) var hold_duration: float = 1.2
@export_range(0.5, 10.0, 0.5) var release_decay_speed: float = 3.0
@export var reset_on_complete: bool = true
@export var enable_haptics: bool = true

@export_group("Appearance")
@export var progress_style: ProgressStyle = ProgressStyle.RADIAL_RING:
	set(val):
		progress_style = val
		queue_redraw()

@export var text: String = "Hold to Confirm":
	set(val):
		text = val
		queue_redraw()

@export var font_size: int = 18:
	set(val):
		font_size = maxi(8, val)
		queue_redraw()

@export var font_color: Color = Color.WHITE:
	set(val):
		font_color = val
		queue_redraw()

@export var bg_color: Color = Color(0.16, 0.17, 0.21, 0.95):
	set(val):
		bg_color = val
		queue_redraw()

@export var progress_color: Color = Color(0.35, 0.88, 0.55, 1.0):
	set(val):
		progress_color = val
		queue_redraw()

@export var border_color: Color = Color(0.55, 0.58, 0.65, 0.8):
	set(val):
		border_color = val
		queue_redraw()

@export_range(4, 24, 1) var corner_radius: int = 10:
	set(val):
		corner_radius = val
		queue_redraw()

@export_range(2.0, 12.0, 0.5) var ring_thickness: float = 4.0:
	set(val):
		ring_thickness = val
		queue_redraw()

var _is_holding: bool = false
var _progress: float = 0.0
var _completed_lock: bool = false

func _ready() -> void:
	set_process(true)
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(190.0, 56.0)

func _gui_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	var pressed_down: bool = false
	var released_up: bool = false

	if event is InputEventScreenTouch:
		pressed_down = event.pressed
		released_up = not event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		pressed_down = event.pressed
		released_up = not event.pressed

	if pressed_down and not _is_holding:
		_is_holding = true
		_completed_lock = false
		hold_started.emit()
		if enable_haptics:
			Input.vibrate_handheld(12)
		accept_event()
	elif released_up and _is_holding:
		_is_holding = false
		if not _completed_lock and _progress > 0.0:
			hold_canceled.emit()
		accept_event()

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _is_holding and not _completed_lock:
		_progress = minf(1.0, _progress + delta / maxf(0.05, hold_duration))
		hold_progress.emit(_progress)
		queue_redraw()
		if _progress >= 1.0:
			_completed_lock = true
			_is_holding = false
			if enable_haptics:
				Input.vibrate_handheld(35)
			hold_completed.emit()
			if reset_on_complete:
				_progress = 0.0
				_completed_lock = false
				queue_redraw()
	elif not _is_holding and _progress > 0.0 and not _completed_lock:
		_progress = maxf(0.0, _progress - delta * release_decay_speed)
		hold_progress.emit(_progress)
		queue_redraw()

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = border_color.lerp(progress_color, _progress)
	sb.set_corner_radius_all(corner_radius)
	draw_style_box(sb, rect)

	if progress_style == ProgressStyle.LINEAR_BAR:
		if _progress > 0.005:
			var fill_rect := Rect2(Vector2(2.0, 2.0), Vector2((size.x - 4.0) * _progress, size.y - 4.0))
			var fill_sb := StyleBoxFlat.new()
			fill_sb.bg_color = Color(progress_color.r, progress_color.g, progress_color.b, 0.35)
			fill_sb.set_corner_radius_all(maxi(0, corner_radius - 2))
			draw_style_box(fill_sb, fill_rect)
	else:
		var radius: float = minf(size.x, size.y) * 0.36
		var center: Vector2 = size * 0.5
		draw_arc(center, radius, 0.0, TAU, 48, Color(border_color.r, border_color.g, border_color.b, 0.25), ring_thickness, true)
		if _progress > 0.005:
			draw_arc(center, radius, -PI * 0.5, -PI * 0.5 + TAU * _progress, 48, progress_color, ring_thickness, true)

	if text != "":
		var font: Font = get_theme_default_font()
		if font:
			var txt_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			var ascent: float = font.get_ascent(font_size)
			var pos := Vector2((size.x - txt_size.x) * 0.5, (size.y - txt_size.y) * 0.5 + ascent)
			draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, font_color)
