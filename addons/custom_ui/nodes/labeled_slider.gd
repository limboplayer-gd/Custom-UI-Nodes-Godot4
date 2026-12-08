## Custom Control slider with built-in title & value labels, customizable track/grabber textures, and highlight colors.
@tool
@icon("res://addons/custom_ui/icons/labeled_slider.svg")
class_name LabeledSlider
extends Control

signal value_changed(new_value: float)
signal drag_started
signal drag_ended(value_changed: bool)

@export_group("Range & Value")
@export var min_value: float = 0.0:
	set(val):
		min_value = val
		value = clampf(value, min_value, maxf(min_value, max_value))
		queue_redraw()

@export var max_value: float = 100.0:
	set(val):
		max_value = maxf(min_value + 0.001, val)
		value = clampf(value, min_value, max_value)
		_update_min_size()
		queue_redraw()

@export var step: float = 1.0:
	set(val):
		step = maxf(0.0, val)
		value = _snap_value(value)
		queue_redraw()

@export var value: float = 50.0:
	set(val):
		var snapped_val: float = _snap_value(clampf(val, min_value, max_value))
		if not is_equal_approx(value, snapped_val):
			value = snapped_val
			value_changed.emit(value)
		else:
			value = snapped_val
		queue_redraw()

@export_group("Built-in Label")
@export var label_text: String = "Volume":
	set(val):
		label_text = val
		_update_min_size()
		queue_redraw()

@export var show_value: bool = true:
	set(val):
		show_value = val
		_update_min_size()
		queue_redraw()

@export var value_suffix: String = "%":
	set(val):
		value_suffix = val
		_update_min_size()
		queue_redraw()

@export_range(0, 3, 1) var decimal_places: int = 0:
	set(val):
		decimal_places = val
		_update_min_size()
		queue_redraw()

@export var font_size: int = 16:
	set(val):
		font_size = maxi(8, val)
		_update_min_size()
		queue_redraw()

@export var font_color: Color = Color(0.92, 0.93, 0.96, 1.0):
	set(val):
		font_color = val
		queue_redraw()

@export_range(2.0, 24.0, 1.0) var label_spacing: float = 6.0:
	set(val):
		label_spacing = val
		_update_min_size()
		queue_redraw()

@export_group("Track Appearance")
@export_range(4.0, 40.0, 1.0) var track_height: float = 10.0:
	set(val):
		track_height = val
		_update_min_size()
		queue_redraw()

@export_range(0, 20, 1) var track_corner_radius: int = 5:
	set(val):
		track_corner_radius = val
		queue_redraw()

@export var track_color: Color = Color(0.2, 0.22, 0.26, 1.0):
	set(val):
		track_color = val
		queue_redraw()

@export var fill_color: Color = Color(0.35, 0.85, 0.55, 1.0):
	set(val):
		fill_color = val
		queue_redraw()

@export var fill_highlight_color: Color = Color(0.5, 0.98, 0.68, 1.0):
	set(val):
		fill_highlight_color = val
		queue_redraw()

@export var track_texture: Texture2D:
	set(val):
		track_texture = val
		queue_redraw()

@export var fill_texture: Texture2D:
	set(val):
		fill_texture = val
		queue_redraw()

@export_group("Grabber Appearance")
@export_range(10.0, 64.0, 1.0) var grabber_size: float = 22.0:
	set(val):
		grabber_size = val
		_update_min_size()
		queue_redraw()

@export var grabber_color: Color = Color.WHITE:
	set(val):
		grabber_color = val
		queue_redraw()

@export var grabber_highlight_color: Color = Color(0.75, 1.0, 0.85, 1.0):
	set(val):
		grabber_highlight_color = val
		queue_redraw()

@export var grabber_texture: Texture2D:
	set(val):
		grabber_texture = val
		queue_redraw()

@export var grabber_highlight_texture: Texture2D:
	set(val):
		grabber_highlight_texture = val
		queue_redraw()

var _is_dragging: bool = false
var _is_hovered: bool = false
var _drag_start_value: float = 0.0

func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	_update_min_size()
	queue_redraw()

func _on_mouse_entered() -> void:
	_is_hovered = true
	queue_redraw()

func _on_mouse_exited() -> void:
	_is_hovered = false
	queue_redraw()

func _snap_value(raw: float) -> float:
	if step > 0.0:
		return snappedf(raw, step)
	return raw

func _get_ratio() -> float:
	if max_value <= min_value:
		return 0.0
	return clampf((value - min_value) / (max_value - min_value), 0.0, 1.0)

func _update_min_size() -> void:
	var font: Font = get_theme_default_font()
	var text_h: float = 0.0
	var needed_w: float = 180.0
	if font and (label_text != "" or show_value):
		text_h = font.get_height(font_size) + label_spacing
		var title_w: float = font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x if label_text != "" else 0.0
		var max_val_str: String = (str(int(round(max_value))) if decimal_places <= 0 else ("%." + str(decimal_places) + "f") % max_value) + value_suffix
		var val_w: float = font.get_string_size(max_val_str, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x if show_value else 0.0
		var gap: float = 16.0 if (title_w > 0.0 and val_w > 0.0) else 0.0
		needed_w = maxf(180.0, title_w + gap + val_w + 8.0)
	var bar_h: float = maxf(track_height, grabber_size)
	custom_minimum_size = Vector2(needed_w, text_h + bar_h + 4.0)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin_drag(event.position.x)
			accept_event()
		elif _is_dragging:
			_finish_drag()
			accept_event()
	elif event is InputEventMouseMotion and _is_dragging:
		_set_from_local_x(event.position.x)
		accept_event()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_begin_drag(event.position.x)
			accept_event()
		elif _is_dragging:
			_finish_drag()
			accept_event()
	elif event is InputEventScreenDrag and _is_dragging:
		_set_from_local_x(event.position.x)
		accept_event()

func _begin_drag(local_x: float) -> void:
	_is_dragging = true
	_drag_start_value = value
	drag_started.emit()
	_set_from_local_x(local_x)

func _finish_drag() -> void:
	_is_dragging = false
	drag_ended.emit(not is_equal_approx(_drag_start_value, value))
	queue_redraw()

func _set_from_local_x(local_x: float) -> void:
	var pad: float = grabber_size * 0.5
	var usable_w: float = maxf(1.0, size.x - pad * 2.0)
	var ratio: float = clampf((local_x - pad) / usable_w, 0.0, 1.0)
	value = min_value + ratio * (max_value - min_value)

func _draw() -> void:
	var font: Font = get_theme_default_font()
	var has_top_row: bool = font != null and (label_text != "" or show_value)
	var top_offset: float = 0.0

	if has_top_row:
		var ascent: float = font.get_ascent(font_size)
		var text_y: float = ascent + 2.0
		if label_text != "":
			draw_string(font, Vector2(2.0, text_y), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, font_color)
		if show_value:
			var val_str: String = (str(int(round(value))) if decimal_places <= 0 else ("%." + str(decimal_places) + "f") % value) + value_suffix
			var val_w: float = font.get_string_size(val_str, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			draw_string(font, Vector2(size.x - val_w - 2.0, text_y), val_str, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, font_color)
		top_offset = font.get_height(font_size) + label_spacing

	var bar_area_h: float = maxf(track_height, grabber_size)
	var bar_center_y: float = top_offset + bar_area_h * 0.5
	var pad: float = grabber_size * 0.5
	var track_w: float = maxf(4.0, size.x - pad * 2.0)
	var track_rect := Rect2(Vector2(pad, bar_center_y - track_height * 0.5), Vector2(track_w, track_height))

	var ratio: float = _get_ratio()
	var active_highlight: bool = _is_dragging or _is_hovered
	var active_fill_col: Color = fill_highlight_color if active_highlight else fill_color
	var active_grab_col: Color = grabber_highlight_color if active_highlight else grabber_color

	# Background track
	if track_texture:
		draw_texture_rect(track_texture, track_rect, false, track_color)
	else:
		var bg_sb := StyleBoxFlat.new()
		bg_sb.bg_color = track_color
		bg_sb.set_corner_radius_all(track_corner_radius)
		draw_style_box(bg_sb, track_rect)

	# Filled track
	var filled_w: float = track_w * ratio
	if filled_w > 0.5:
		var fill_rect := Rect2(track_rect.position, Vector2(filled_w, track_height))
		if fill_texture:
			draw_texture_rect(fill_texture, fill_rect, false, active_fill_col)
		else:
			var fill_sb := StyleBoxFlat.new()
			fill_sb.bg_color = active_fill_col
			fill_sb.set_corner_radius_all(track_corner_radius)
			draw_style_box(fill_sb, fill_rect)

	# Grabber
	var grab_x: float = pad + filled_w
	var grab_pos := Vector2(grab_x, bar_center_y)
	var active_tex: Texture2D = grabber_highlight_texture if (active_highlight and grabber_highlight_texture != null) else grabber_texture

	if active_tex:
		var g_rect := Rect2(grab_pos - Vector2.ONE * (grabber_size * 0.5), Vector2.ONE * grabber_size)
		draw_texture_rect(active_tex, g_rect, false, active_grab_col)
	else:
		draw_circle(grab_pos, grabber_size * 0.5, active_grab_col)
