## Circular selection wheel that automatically arranges child controls in a ring and highlights the active sector.
@tool
@icon("res://addons/custom_ui/icons/radial_wheel.svg")
class_name RadialWheel
extends Control

## Emitted when the active sector changes (-1 if inside deadzone or outside wheel).
signal sector_hovered(index: int)
## Emitted when a sector is confirmed on release.
signal sector_selected(index: int, item: Control)

@export_group("Wheel Geometry")
## Outer radius of the radial wheel in pixels.
@export var outer_radius: float = 110.0:
	set(val):
		outer_radius = val
		_layout_children()
		queue_redraw()

## Inner deadzone radius in pixels where no sector is selected (cancel zone).
@export var deadzone_radius: float = 28.0:
	set(val):
		deadzone_radius = val
		queue_redraw()

## Radius ratio (0.0 to 1.0) at which child icons are placed.
@export_range(0.1, 0.95) var item_radius_ratio: float = 0.65:
	set(val):
		item_radius_ratio = val
		_layout_children()

@export_group("Appearance & Feel")
## Background circle color.
@export var bg_color: Color = Color(0.106, 0.118, 0.157, 0.85)
## Highlight color for the active sector.
@export var highlight_color: Color = Color(0.557, 0.937, 0.592, 0.35)
## Outline stroke color.
@export var border_color: Color = Color(0.557, 0.937, 0.592, 0.8)
## Scale multiplier smoothly applied to the currently highlighted child item.
@export var selected_scale: float = 1.25

var _active_index: int = -1

func _ready() -> void:
	resized.connect(func():
		_layout_children()
		queue_redraw()
	)
	child_order_changed.connect(func():
		_layout_children()
		queue_redraw()
	)
	_layout_children()

func _get_items() -> Array[Control]:
	var items: Array[Control] = []
	for child in get_children():
		if child is Control and child.visible:
			items.append(child)
	return items

func _layout_children() -> void:
	var items: Array[Control] = _get_items()
	var count: int = items.size()
	if count == 0:
		return
	var center: Vector2 = size / 2.0
	var step: float = TAU / float(count)
	for i in range(count):
		var item: Control = items[i]
		item.pivot_offset = item.size / 2.0
		var angle: float = -PI / 2.0 + step * float(i)
		var pos: Vector2 = center + Vector2(cos(angle), sin(angle)) * (outer_radius * item_radius_ratio)
		item.position = pos - item.size / 2.0

func _gui_input(event: InputEvent) -> void:
	var local_pos: Vector2 = Vector2(-99999, -99999)
	var released: bool = false
	
	if event is InputEventScreenTouch:
		local_pos = event.position
		released = not event.pressed
	elif event is InputEventScreenDrag:
		local_pos = event.position
	elif event is InputEventMouseMotion:
		local_pos = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		local_pos = event.position
		released = not event.pressed
		
	if local_pos.x > -90000:
		var new_idx: int = _get_sector_at(local_pos)
		if new_idx != _active_index:
			_active_index = new_idx
			sector_hovered.emit(_active_index)
			queue_redraw()
		if released:
			if _active_index >= 0:
				var items: Array[Control] = _get_items()
				if _active_index < items.size():
					sector_selected.emit(_active_index, items[_active_index])
			if event is InputEventScreenTouch:
				_active_index = -1
				queue_redraw()

func _get_sector_at(local_pt: Vector2) -> int:
	var items: Array[Control] = _get_items()
	var count: int = items.size()
	if count == 0:
		return -1
	var offset: Vector2 = local_pt - (size / 2.0)
	var dist: float = offset.length()
	if dist < deadzone_radius or dist > outer_radius:
		return -1
	var step: float = TAU / float(count)
	var angle: float = fposmod(offset.angle() + PI / 2.0 + step * 0.5, TAU)
	return int(floor(angle / step)) % count

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var items: Array[Control] = _get_items()
	for i in range(items.size()):
		var target_s: float = selected_scale if i == _active_index else 1.0
		items[i].scale = items[i].scale.lerp(Vector2.ONE * target_s, 14.0 * delta)

func _draw() -> void:
	var center: Vector2 = size / 2.0
	draw_circle(center, outer_radius, bg_color)
	draw_arc(center, outer_radius, 0.0, TAU, 64, border_color, 2.0, true)
	
	var items: Array[Control] = _get_items()
	var count: int = items.size()
	if count > 0 and _active_index >= 0 and _active_index < count:
		var step: float = TAU / float(count)
		var start_a: float = -PI / 2.0 + step * float(_active_index) - step * 0.5
		var end_a: float = start_a + step
		var pts := PackedVector2Array([center])
		for s in range(17):
			var a: float = lerp(start_a, end_a, float(s) / 16.0)
			pts.append(center + Vector2(cos(a), sin(a)) * outer_radius)
		draw_colored_polygon(pts, highlight_color)
		
	if deadzone_radius > 0.0:
		draw_circle(center, deadzone_radius, bg_color)
		draw_arc(center, deadzone_radius, 0.0, TAU, 32, border_color, 1.5, true)
