## Rich typography Control supporting Bold, Italic skew, Underline, All-Caps (AA), letter spacing, outline, and 3 text curve modes (Arc, Wave, Circle/Heart).
@tool
@icon("res://addons/custom_ui/icons/advanced_label.svg")
class_name AdvancedLabel
extends Control

enum CurveMode {
	NONE,   ## Standard straight horizontal text.
	ARC,    ## Curved upward or downward arch.
	WAVE,   ## Smooth sinusoidal wave along the baseline.
	CIRCLE  ## Wraps text around a full 360-degree circle.
}

@export_multiline var text: String = "AdvancedLabel":
	set(val):
		text = val
		_update_min_size()
		queue_redraw()

@export_group("Typography Style (B / I / U / AA)")
@export var bold: bool = false:
	set(val):
		bold = val
		queue_redraw()

@export var italic: bool = false:
	set(val):
		italic = val
		queue_redraw()

@export var underline: bool = false:
	set(val):
		underline = val
		queue_redraw()

## Converts all characters to UPPERCASE (AA button).
@export var all_caps: bool = false:
	set(val):
		all_caps = val
		_update_min_size()
		queue_redraw()

@export_group("Font & Spacing")
@export var custom_font: Font:
	set(val):
		custom_font = val
		_update_min_size()
		queue_redraw()

@export_range(8, 128, 1) var font_size: int = 32:
	set(val):
		font_size = val
		_update_min_size()
		queue_redraw()

@export_range(-10.0, 40.0, 0.5) var letter_spacing: float = 0.0:
	set(val):
		letter_spacing = val
		_update_min_size()
		queue_redraw()

@export var font_color: Color = Color.WHITE:
	set(val):
		font_color = val
		queue_redraw()

@export_range(0, 16, 1) var outline_size: int = 2:
	set(val):
		outline_size = val
		queue_redraw()

@export var outline_color: Color = Color.BLACK:
	set(val):
		outline_color = val
		queue_redraw()

@export_group("Text Curve")
@export var curve_mode: CurveMode = CurveMode.NONE:
	set(val):
		curve_mode = val
		_update_min_size()
		queue_redraw()

## Controls bend intensity (-100 to 100) for Arc/Wave, or radius adjustment for Circle.
@export_range(-100.0, 100.0, 1.0) var curve_amount: float = 35.0:
	set(val):
		curve_amount = val
		_update_min_size()
		queue_redraw()

func _ready() -> void:
	_update_min_size()
	queue_redraw()

func _get_active_font() -> Font:
	return custom_font if custom_font != null else get_theme_default_font()

func _get_processed_text() -> String:
	return text.to_upper() if all_caps else text

func _measure_chars(font: Font, display_text: String) -> Array[float]:
	var widths: Array[float] = []
	for i in range(display_text.length()):
		var ch: String = display_text[i]
		var w: float = font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		widths.append(w)
	return widths

func _get_total_width(widths: Array[float]) -> float:
	if widths.is_empty():
		return 0.0
	var total: float = 0.0
	for i in range(widths.size()):
		total += widths[i]
		if i < widths.size() - 1:
			total += letter_spacing
	return total

func _update_min_size() -> void:
	var font: Font = _get_active_font()
	if not font:
		return
	var display_text: String = _get_processed_text()
	var widths: Array[float] = _measure_chars(font, display_text)
	var total_w: float = maxf(60.0, _get_total_width(widths) + 24.0)
	var line_h: float = font.get_height(font_size)
	if curve_mode == CurveMode.CIRCLE:
		var r: float = maxf(45.0, (total_w / TAU) + curve_amount * 0.4)
		custom_minimum_size = Vector2((r + line_h) * 2.1, (r + line_h) * 2.1)
	elif curve_mode == CurveMode.ARC:
		custom_minimum_size = Vector2(total_w, line_h + absf(curve_amount) * 1.4 + 20.0)
	elif curve_mode == CurveMode.WAVE:
		custom_minimum_size = Vector2(total_w, line_h + absf(curve_amount) + 20.0)
	else:
		custom_minimum_size = Vector2(total_w, line_h + 16.0)

func _draw() -> void:
	var font: Font = _get_active_font()
	var display_text: String = _get_processed_text()
	if not font or display_text.is_empty():
		return

	var widths: Array[float] = _measure_chars(font, display_text)
	var total_w: float = _get_total_width(widths)
	var ascent: float = font.get_ascent(font_size)
	var center: Vector2 = size * 0.5
	var eff_outline: int = outline_size + (2 if bold else 0)

	if curve_mode == CurveMode.CIRCLE:
		var radius: float = maxf(32.0, (total_w / TAU) + curve_amount * 0.4)
		var angle_cursor: float = -PI * 0.5 - (total_w / radius) * 0.5
		for i in range(display_text.length()):
			var ch: String = display_text[i]
			var cw: float = widths[i]
			var char_angle: float = angle_cursor + (cw * 0.5) / radius
			var pos: Vector2 = center + Vector2(cos(char_angle), sin(char_angle)) * radius
			var rot: float = char_angle + PI * 0.5
			_draw_glyph(font, ch, cw, pos, rot, ascent, eff_outline)
			angle_cursor += (cw + letter_spacing) / radius
		return

	var cursor_x: float = center.x - total_w * 0.5
	var base_y: float = center.y + ascent * 0.35
	var prev_bottom := Vector2.ZERO

	for i in range(display_text.length()):
		var ch: String = display_text[i]
		var cw: float = widths[i]
		var char_mid_x: float = cursor_x + cw * 0.5
		var norm_t: float = 0.0 if total_w <= 1.0 else ((char_mid_x - center.x) / (total_w * 0.5))
		norm_t = clampf(norm_t, -1.0, 1.0)

		var pos := Vector2(char_mid_x, base_y)
		var rot: float = 0.0

		if curve_mode == CurveMode.ARC and not is_zero_approx(curve_amount):
			var sag: float = curve_amount * 1.1
			pos.y = base_y - (1.0 - norm_t * norm_t) * sag + sag * 0.4
			var slope: float = (2.0 * norm_t * sag) / maxf(40.0, total_w * 0.5)
			rot = atan(slope)
		elif curve_mode == CurveMode.WAVE and not is_zero_approx(curve_amount):
			var phase: float = norm_t * PI
			pos.y = base_y - sin(phase) * (curve_amount * 0.55)
			var slope_w: float = (-cos(phase) * PI * (curve_amount * 0.55)) / maxf(40.0, total_w * 0.5)
			rot = atan(slope_w)

		_draw_glyph(font, ch, cw, pos, rot, ascent, eff_outline)

		if underline:
			var u_offset := Vector2(0.0, font.get_descent(font_size) * 0.65 + 2.0).rotated(rot)
			var half_span := Vector2((cw + letter_spacing) * 0.52, 0.0).rotated(rot)
			var u_left: Vector2 = pos + u_offset - half_span
			var u_right: Vector2 = pos + u_offset + half_span
			var thick: float = maxf(1.5, float(font_size) * 0.065)
			if eff_outline > 0:
				draw_line(u_left, u_right, outline_color, thick + float(eff_outline), true)
			draw_line(u_left, u_right, font_color, thick, true)
			if i > 0 and curve_mode != CurveMode.NONE:
				draw_line(prev_bottom, u_left, font_color, thick, true)
			prev_bottom = u_right

		cursor_x += cw + letter_spacing

func _draw_glyph(font: Font, ch: String, cw: float, pos: Vector2, rot: float, _ascent: float, eff_outline: int) -> void:
	var skew_x: float = -0.24 if italic else 0.0
	var xform := Transform2D(rot, pos)
	if italic:
		xform = xform * Transform2D(Vector2(1.0, 0.0), Vector2(skew_x, 1.0), Vector2.ZERO)
	draw_set_transform_matrix(xform)
	var draw_pt := Vector2(-cw * 0.5, 0.0)
	if eff_outline > 0:
		var out_col: Color = font_color if (bold and outline_size == 0) else outline_color
		draw_string_outline(font, draw_pt, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, eff_outline, out_col)
	if bold:
		draw_string(font, draw_pt + Vector2(0.8, 0.0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, font_color)
	draw_string(font, draw_pt, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, font_color)
	draw_set_transform_matrix(Transform2D.IDENTITY)
