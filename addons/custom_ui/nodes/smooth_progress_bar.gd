## Smoothly interpolated ProgressBar with trailing damage ghost bar, damage flash, and auto numeric label.
@tool
@icon("res://addons/custom_ui/icons/smooth_progress_bar.svg")
class_name SmoothProgressBar
extends ProgressBar

@export_group("Smoothing & Ghost Bar")
## Interpolation speed for the main progress bar.
@export var smooth_speed: float = 12.0
## Delay in seconds before the trailing damage ghost bar catches up.
@export var ghost_delay: float = 0.35
## Speed at which the trailing ghost bar shrinks.
@export var ghost_speed: float = 6.0
## Color of the trailing damage ghost bar.
@export var ghost_color: Color = Color(0.95, 0.3, 0.3, 0.85)

@export_group("Low Value Warning")
## Ratio threshold (0.0 to 1.0) below which the bar shifts to [member low_value_color].
@export_range(0.0, 1.0) var low_threshold: float = 0.25
## Tint applied when progress drops below [member low_threshold].
@export var low_value_color: Color = Color(0.96, 0.78, 0.25, 1.0)

@export_group("Juice & Text")
## Briefly flashes the bar bright white when taking damage.
@export var damage_flash: bool = true
## Displays a centered numeric readout inside the bar.
@export var show_value_label: bool = false:
	set(val):
		show_value_label = val
		if _value_label:
			_value_label.visible = val
## Shows percentage (%) instead of raw current/max values.
@export var format_as_percent: bool = false

var _display_value: float = 0.0
var _ghost_value: float = 0.0
var _ghost_timer: float = 0.0
var _flash_alpha: float = 0.0
var _normal_modulate: Color = Color.WHITE
var _value_label: Label

func _ready() -> void:
	show_percentage = false
	_display_value = value
	_ghost_value = value
	_normal_modulate = modulate
	
	_value_label = Label.new()
	_value_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_value_label.visible = show_value_label
	add_child(_value_label)

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		_display_value = value
		_ghost_value = value
		_update_label()
		queue_redraw()
		return
		
	if value < _display_value - 0.5 and damage_flash:
		_flash_alpha = 1.0
		
	if value < _ghost_value:
		_ghost_timer = ghost_delay
	elif _ghost_timer > 0.0:
		_ghost_timer -= delta
	else:
		_ghost_value = lerp(_ghost_value, value, ghost_speed * delta)
		
	_display_value = lerp(_display_value, value, smooth_speed * delta)
	_flash_alpha = max(0.0, _flash_alpha - delta * 5.0)
	
	var ratio: float = 0.0 if max_value <= min_value else (_display_value - min_value) / (max_value - min_value)
	var base_col: Color = low_value_color if ratio <= low_threshold else _normal_modulate
	modulate = base_col.lerp(Color(1.8, 1.8, 1.8, 1.0), _flash_alpha)
	
	_update_label()
	queue_redraw()

func _update_label() -> void:
	if not _value_label or not show_value_label:
		return
	if format_as_percent:
		var pct: float = 0.0 if max_value <= min_value else ((_display_value - min_value) / (max_value - min_value)) * 100.0
		_value_label.text = str(int(round(pct))) + "%"
	else:
		_value_label.text = str(int(round(_display_value))) + " / " + str(int(round(max_value)))

func _draw() -> void:
	if max_value <= min_value:
		return
	var ghost_ratio: float = clamp((_ghost_value - min_value) / (max_value - min_value), 0.0, 1.0)
	if ghost_ratio > 0.001:
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * ghost_ratio, size.y)), ghost_color)
