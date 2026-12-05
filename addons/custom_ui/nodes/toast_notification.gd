## Animated popup toast notification with status presets, auto-hide timer bar, and swipe-to-dismiss.
@tool
@icon("res://addons/custom_ui/icons/toast_notification.svg")
class_name ToastNotification
extends PanelContainer

signal dismissed

enum ToastType { INFO, SUCCESS, WARNING, ERROR }

@export var default_duration: float = 3.0
@export var slide_offset: float = 40.0
@export var show_close_button: bool = true

const TYPE_COLORS := {
	ToastType.INFO: Color(0.278, 0.549, 0.749, 1.0),
	ToastType.SUCCESS: Color(0.557, 0.937, 0.592, 1.0),
	ToastType.WARNING: Color(0.96, 0.78, 0.25, 1.0),
	ToastType.ERROR: Color(0.92, 0.34, 0.34, 1.0),
}

const TYPE_BADGES := {
	ToastType.INFO: "ℹ",
	ToastType.SUCCESS: "✔",
	ToastType.WARNING: "⚠",
	ToastType.ERROR: "✖",
}

var _badge_label: Label
var _label: Label
var _timer_bar: ColorRect
var _tween: Tween
var _drag_start_y: float = 0.0
var _base_y: float = NAN

func _ready() -> void:
	custom_minimum_size = Vector2(260, 50)
	
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 6)
	add_child(outer)
	
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	outer.add_child(row)
	
	_badge_label = Label.new()
	_badge_label.text = "✔"
	_badge_label.modulate = TYPE_COLORS[ToastType.SUCCESS]
	row.add_child(_badge_label)
	
	_label = Label.new()
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.text = "Notification message"
	row.add_child(_label)
	
	if show_close_button:
		var close_btn := Button.new()
		close_btn.text = "✕"
		close_btn.flat = true
		close_btn.custom_minimum_size = Vector2(44, 44)
		close_btn.add_theme_font_size_override("font_size", 20)
		close_btn.pressed.connect(hide_toast)
		row.add_child(close_btn)
	
	_timer_bar = ColorRect.new()
	_timer_bar.custom_minimum_size = Vector2(0, 3)
	_timer_bar.color = TYPE_COLORS[ToastType.SUCCESS]
	outer.add_child(_timer_bar)
	
	if not Engine.is_editor_hint():
		visible = false

## Displays a toast with message, optional duration, and visual status preset.
func show_toast(message: String, duration: float = -1.0, type: ToastType = ToastType.SUCCESS) -> void:
	var dur: float = default_duration if duration <= 0.0 else duration
	var color: Color = TYPE_COLORS.get(type, TYPE_COLORS[ToastType.SUCCESS])
	
	_badge_label.text = TYPE_BADGES.get(type, "ℹ")
	_badge_label.modulate = color
	_label.text = message
	_timer_bar.color = color
	_timer_bar.scale.x = 1.0
	
	if is_nan(_base_y):
		_base_y = position.y
		
	visible = true
	modulate.a = 0.0
	
	if _tween and _tween.is_valid():
		_tween.kill()
	
	position.y = _base_y - slide_offset
	
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(self, "modulate:a", 1.0, 0.2)
	_tween.tween_property(self, "position:y", _base_y, 0.25).set_trans(Tween.TRANS_BACK)
	_tween.tween_property(_timer_bar, "scale:x", 0.0, dur)
	_tween.chain().tween_callback(hide_toast)

## Smoothly hides the toast notification.
func hide_toast() -> void:
	if not visible:
		return
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, 0.2)
	_tween.tween_callback(func():
		visible = false
		if not is_nan(_base_y):
			position.y = _base_y
		dismissed.emit()
	)

func _gui_input(event: InputEvent) -> void:
	if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
		hide_toast()
