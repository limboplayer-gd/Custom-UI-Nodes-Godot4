## Animated numeric label that smoothly rolls between numbers with formatting and pop feedback.
@tool
@icon("res://addons/custom_ui/icons/number_counter_label.svg")
extends Label

signal count_finished(final_value: float)

@export_group("Value & Animation")
@export var target_value: float = 0.0:
	set(val):
		var prev := target_value
		target_value = val
		if Engine.is_editor_hint() or not is_inside_tree():
			_displayed_value = val
			_update_text()
		else:
			_animate_to(val, val - prev)

@export var duration: float = 0.55
@export var decimal_places: int = 0

@export_group("Formatting")
@export var prefix: String = "":
	set(val):
		prefix = val
		_update_text()
@export var suffix: String = "":
	set(val):
		suffix = val
		_update_text()
@export var use_thousands_separator: bool = true:
	set(val):
		use_thousands_separator = val
		_update_text()
@export var separator: String = ",":
	set(val):
		separator = val
		_update_text()

@export_group("Visual Feedback")
@export var pop_on_change: bool = true
@export var pop_scale: float = 1.18
@export var gain_color: Color = Color(0.45, 1.0, 0.55, 1.0)
@export var loss_color: Color = Color(1.0, 0.4, 0.4, 1.0)

var _displayed_value: float = 0.0
var _tween: Tween
var _base_color: Color = Color.WHITE

func _ready() -> void:
	_base_color = modulate
	_displayed_value = target_value
	_update_text()

func add_value(amount: float) -> void:
	target_value += amount

func set_value(val: float, immediate: bool = false) -> void:
	if immediate:
		if _tween and _tween.is_valid():
			_tween.kill()
		target_value = val
		_displayed_value = val
		_update_text()
	else:
		target_value = val

func _animate_to(new_val: float, delta_val: float) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	pivot_offset = size * 0.5
	_tween = create_tween().set_parallel(true)
	_tween.tween_method(_set_displayed, _displayed_value, new_val, duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if pop_on_change and not is_zero_approx(delta_val):
		var flash: Color = gain_color if delta_val > 0.0 else loss_color
		modulate = flash
		scale = Vector2.ONE * pop_scale
		_tween.tween_property(self, "scale", Vector2.ONE, duration * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.tween_property(self, "modulate", _base_color, duration * 0.7)
	_tween.chain().tween_callback(func(): count_finished.emit(target_value))

func _set_displayed(val: float) -> void:
	_displayed_value = val
	_update_text()

func _update_text() -> void:
	var num_str: String
	if decimal_places <= 0:
		num_str = str(int(round(_displayed_value)))
	else:
		num_str = ("%." + str(decimal_places) + "f") % _displayed_value
	if use_thousands_separator:
		num_str = _format_thousands(num_str)
	text = prefix + num_str + suffix

func _format_thousands(raw: String) -> String:
	var sign_prefix := ""
	var body := raw
	if body.begins_with("-"):
		sign_prefix = "-"
		body = body.substr(1)
	var parts := body.split(".")
	var int_part := parts[0]
	var result := ""
	var count := 0
	for i in range(int_part.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			result = separator + result
		result = int_part[i] + result
		count += 1
	if parts.size() > 1:
		result += "." + parts[1]
	return sign_prefix + result
