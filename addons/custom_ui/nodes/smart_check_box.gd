## Animated modern checkbox and mobile toggle switch with customizable check color, 4-way label placement, scalable box size (16..128px), haptics, and optional ConfigFile persistence.
@tool
@icon("res://addons/custom_ui/icons/smart_check_box.svg")
extends BaseButton

enum VisualStyle {
	CHECKBOX,      ## Rounded square box with an animated checkmark stroke.
	TOGGLE_SWITCH  ## Smooth sliding pill switch (iOS / Android style).
}

enum TextPlacement {
	RIGHT,  ## Label placed to the right of the box.
	LEFT,   ## Label placed to the left of the box.
	TOP,    ## Label placed above the box.
	BOTTOM  ## Label placed below the box.
}

@export_group("Appearance")
@export var style: VisualStyle = VisualStyle.CHECKBOX:
	set(val):
		style = val
		_update_min_size()
		queue_redraw()

## Size of the checkbox square (or height of the toggle switch) in pixels, from 16 to 128.
@export_range(16.0, 128.0, 1.0) var box_size: float = 24.0:
	set(val):
		box_size = clampf(val, 16.0, 128.0)
		_update_min_size()
		queue_redraw()

## Color of the animated checkmark or sliding switch knob.
@export var check_color: Color = Color.WHITE:
	set(val):
		check_color = val
		queue_redraw()

@export var active_color: Color = Color(0.35, 0.88, 0.55, 1.0):
	set(val):
		active_color = val
		queue_redraw()

@export var inactive_color: Color = Color(0.22, 0.23, 0.27, 1.0):
	set(val):
		inactive_color = val
		queue_redraw()

@export var border_color: Color = Color(0.55, 0.58, 0.65, 0.85):
	set(val):
		border_color = val
		queue_redraw()

@export_group("Label")
@export var text: String = "Option":
	set(val):
		text = val
		_update_min_size()
		queue_redraw()

@export var text_placement: TextPlacement = TextPlacement.RIGHT:
	set(val):
		text_placement = val
		_update_min_size()
		queue_redraw()

@export_range(2.0, 48.0, 1.0) var text_separation: float = 10.0:
	set(val):
		text_separation = val
		_update_min_size()
		queue_redraw()

@export var font_size: int = 18:
	set(val):
		font_size = maxi(8, val)
		_update_min_size()
		queue_redraw()

@export var font_color: Color = Color(0.92, 0.92, 0.95, 1.0):
	set(val):
		font_color = val
		queue_redraw()

@export_group("Behavior & Persistence")
@export var animation_duration: float = 0.18
@export var enable_haptics: bool = true
## Optional key name to automatically save/load checked state in user://smart_ui_prefs.cfg (leave empty to disable).
@export var auto_save_key: String = ""

const PREFS_PATH := "user://smart_ui_prefs.cfg"

var _anim_progress: float = 0.0
var _tween: Tween

func _ready() -> void:
	toggle_mode = true
	if not Engine.is_editor_hint() and auto_save_key != "":
		_load_saved_state()
	_anim_progress = 1.0 if button_pressed else 0.0
	toggled.connect(_on_toggled)
	_update_min_size()
	queue_redraw()

func _set(property: StringName, value: Variant) -> bool:
	if property == &"button_pressed":
		var target := 1.0 if bool(value) else 0.0
		if Engine.is_editor_hint() or not is_inside_tree():
			_anim_progress = target
			queue_redraw()
	return false

func _on_toggled(toggled_on: bool) -> void:
	var target: float = 1.0 if toggled_on else 0.0
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_set_anim_progress, _anim_progress, target, animation_duration)
	
	if enable_haptics and not Engine.is_editor_hint():
		Input.vibrate_handheld(15)
	if not Engine.is_editor_hint() and auto_save_key != "":
		_save_state(toggled_on)

func _set_anim_progress(val: float) -> void:
	_anim_progress = val
	queue_redraw()

func _get_control_dimensions() -> Vector2:
	if style == VisualStyle.CHECKBOX:
		return Vector2(box_size, box_size)
	return Vector2(box_size * 1.9, box_size)

func _get_text_dimensions() -> Vector2:
	if text == "":
		return Vector2.ZERO
	var font: Font = get_theme_default_font()
	if not font:
		return Vector2.ZERO
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)

func _update_min_size() -> void:
	var ctrl_dim: Vector2 = _get_control_dimensions()
	var txt_dim: Vector2 = _get_text_dimensions()
	var pad: float = 6.0

	if txt_dim == Vector2.ZERO:
		custom_minimum_size = ctrl_dim + Vector2(pad, pad)
		return

	match text_placement:
		TextPlacement.RIGHT, TextPlacement.LEFT:
			custom_minimum_size = Vector2(
				ctrl_dim.x + text_separation + txt_dim.x + pad,
				maxf(ctrl_dim.y, txt_dim.y) + pad
			)
		TextPlacement.TOP, TextPlacement.BOTTOM:
			custom_minimum_size = Vector2(
				maxf(ctrl_dim.x, txt_dim.x) + pad,
				ctrl_dim.y + text_separation + txt_dim.y + pad
			)

func _save_state(val: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PREFS_PATH)
	cfg.set_value("smart_checkbox", auto_save_key, val)
	cfg.save(PREFS_PATH)

func _load_saved_state() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PREFS_PATH) == OK and cfg.has_section_key("smart_checkbox", auto_save_key):
		button_pressed = bool(cfg.get_value("smart_checkbox", auto_save_key, button_pressed))

func _draw() -> void:
	var t: float = clampf(_anim_progress, 0.0, 1.0)
	var current_bg: Color = inactive_color.lerp(active_color, t)
	if disabled:
		current_bg.a *= 0.45

	var ctrl_dim: Vector2 = _get_control_dimensions()
	var txt_dim: Vector2 = _get_text_dimensions()
	var has_text: bool = txt_dim != Vector2.ZERO

	var box_pos := Vector2.ZERO
	var text_pos := Vector2.ZERO

	if not has_text:
		box_pos = (size - ctrl_dim) * 0.5
	else:
		match text_placement:
			TextPlacement.RIGHT:
				var total_w: float = ctrl_dim.x + text_separation + txt_dim.x
				var start_x: float = maxf(2.0, (size.x - total_w) * 0.5)
				box_pos = Vector2(start_x, (size.y - ctrl_dim.y) * 0.5)
				text_pos = Vector2(box_pos.x + ctrl_dim.x + text_separation, (size.y - txt_dim.y) * 0.5)
			TextPlacement.LEFT:
				var total_w: float = txt_dim.x + text_separation + ctrl_dim.x
				var start_x: float = maxf(2.0, (size.x - total_w) * 0.5)
				text_pos = Vector2(start_x, (size.y - txt_dim.y) * 0.5)
				box_pos = Vector2(text_pos.x + txt_dim.x + text_separation, (size.y - ctrl_dim.y) * 0.5)
			TextPlacement.BOTTOM:
				var total_h: float = ctrl_dim.y + text_separation + txt_dim.y
				var start_y: float = maxf(2.0, (size.y - total_h) * 0.5)
				box_pos = Vector2((size.x - ctrl_dim.x) * 0.5, start_y)
				text_pos = Vector2((size.x - txt_dim.x) * 0.5, box_pos.y + ctrl_dim.y + text_separation)
			TextPlacement.TOP:
				var total_h: float = txt_dim.y + text_separation + ctrl_dim.y
				var start_y: float = maxf(2.0, (size.y - total_h) * 0.5)
				text_pos = Vector2((size.x - txt_dim.x) * 0.5, start_y)
				box_pos = Vector2((size.x - ctrl_dim.x) * 0.5, text_pos.y + txt_dim.y + text_separation)

	var box_rect := Rect2(box_pos, ctrl_dim)
	var scale_factor: float = box_size / 24.0

	if style == VisualStyle.CHECKBOX:
		var style_box := StyleBoxFlat.new()
		style_box.bg_color = current_bg
		var bw: int = maxi(1, int(round(2.0 * scale_factor)))
		style_box.border_width_left = bw
		style_box.border_width_top = bw
		style_box.border_width_right = bw
		style_box.border_width_bottom = bw
		style_box.border_color = active_color.lerp(border_color, 1.0 - t)
		style_box.set_corner_radius_all(maxi(3, int(round(6.0 * scale_factor))))
		draw_style_box(style_box, box_rect)

		if t > 0.02:
			var p1 := box_rect.position + Vector2(0.23, 0.52) * box_size
			var p2 := box_rect.position + Vector2(0.42, 0.71) * box_size
			var p3 := box_rect.position + Vector2(0.77, 0.31) * box_size
			var stroke_w: float = maxf(2.0, 2.6 * scale_factor)
			var seg1_t: float = clampf(t * 2.0, 0.0, 1.0)
			draw_line(p1, p1.lerp(p2, seg1_t), check_color, stroke_w, true)
			if t > 0.5:
				var seg2_t: float = clampf((t - 0.5) * 2.0, 0.0, 1.0)
				draw_line(p2, p2.lerp(p3, seg2_t), check_color, stroke_w, true)
	else:
		var pill_box := StyleBoxFlat.new()
		pill_box.bg_color = current_bg
		pill_box.border_width_left = 1
		pill_box.border_width_top = 1
		pill_box.border_width_right = 1
		pill_box.border_width_bottom = 1
		pill_box.border_color = active_color.lerp(border_color, 1.0 - t)
		pill_box.set_corner_radius_all(int(round(box_size * 0.5)))
		draw_style_box(pill_box, box_rect)

		var knob_r: float = box_size * 0.375
		var pad_x: float = box_size * 0.5
		var left_x: float = box_rect.position.x + pad_x
		var right_x: float = box_rect.end.x - pad_x
		var knob_pos := Vector2(lerpf(left_x, right_x, _anim_progress), box_rect.get_center().y)
		draw_circle(knob_pos, knob_r, check_color)

	if has_text:
		var font: Font = get_theme_default_font()
		if font:
			var ascent: float = font.get_ascent(font_size)
			var draw_origin := Vector2(text_pos.x, text_pos.y + ascent)
			var col: Color = font_color
			if disabled:
				col.a *= 0.5
			draw_string(font, draw_origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
