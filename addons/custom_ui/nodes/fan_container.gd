## Container that arranges child Control nodes in a smooth, customizable card-hand fan arc.
@tool
@icon("res://addons/custom_ui/icons/fan_container.svg")
class_name FanContainer
extends Control

## Emitted when a child card in the fan is tapped or clicked.
signal card_clicked(index: int, card: Control)
## Emitted when the hovered/focused card index changes (-1 if none).
signal card_hovered(index: int)

@export_group("Fan Layout")
## Maximum horizontal spacing between cards in pixels.
@export var card_spacing: float = 95.0:
	set(val):
		card_spacing = val
		_update_fan(true)

## Total angular spread of the fan in degrees.
@export_range(0.0, 120.0) var max_arc_angle: float = 28.0:
	set(val):
		max_arc_angle = val
		_update_fan(true)

## Vertical arch height offset in pixels (lifts middle cards higher than edge cards).
@export var arch_height: float = 24.0:
	set(val):
		arch_height = val
		_update_fan(true)

@export_group("Interaction")
## Upward lift in pixels applied to the currently hovered or touched card.
@export var hover_lift: float = 35.0
## Scale multiplier applied to the currently hovered or touched card.
@export var hover_scale: float = 1.15
## Horizontal push in pixels applied to neighboring cards when one card is focused.
@export var neighbor_spread: float = 22.0
## Smoothing speed for card transitions.
@export var lerp_speed: float = 14.0

var _hovered_index: int = -1
var _last_click_frame: int = -1
var _target_positions: Array[Vector2] = []
var _target_rotations: Array[float] = []
var _target_scales: Array[Vector2] = []

func _ready() -> void:
	resized.connect(func(): _update_fan(true))
	child_order_changed.connect(func(): _update_fan(true))
	_update_fan(true)

## Programmatically focuses a card by index (-1 to clear).
func select_card(index: int) -> void:
	_hovered_index = index
	card_hovered.emit(_hovered_index)

func _get_cards() -> Array[Control]:
	var cards: Array[Control] = []
	for child in get_children():
		if child is Control and child.visible:
			cards.append(child)
	return cards

func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not is_visible_in_tree():
		return
		
	var pointer_pos: Vector2 = Vector2(-99999, -99999)
	var is_release: bool = false
	
	if event is InputEventScreenTouch:
		pointer_pos = event.position
		is_release = not event.pressed
	elif event is InputEventScreenDrag:
		pointer_pos = event.position
	elif event is InputEventMouseMotion:
		pointer_pos = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pointer_pos = event.position
		is_release = not event.pressed
		
	if pointer_pos.x > -90000:
		var found: int = _find_card_at(pointer_pos)
		if found != _hovered_index:
			_hovered_index = found
			card_hovered.emit(_hovered_index)
			
		if is_release:
			if _hovered_index >= 0 and Engine.get_frames_drawn() != _last_click_frame:
				var cards: Array[Control] = _get_cards()
				if _hovered_index < cards.size():
					_last_click_frame = Engine.get_frames_drawn()
					card_clicked.emit(_hovered_index, cards[_hovered_index])
			if event is InputEventScreenTouch:
				_hovered_index = -1

func _find_card_at(global_pt: Vector2) -> int:
	var cards: Array[Control] = _get_cards()
	for i in range(cards.size() - 1, -1, -1):
		if cards[i].get_global_rect().has_point(global_pt):
			return i
	return -1

func _update_fan(instant: bool = false) -> void:
	var cards: Array[Control] = _get_cards()
	var count: int = cards.size()
	_target_positions.resize(count)
	_target_rotations.resize(count)
	_target_scales.resize(count)
	
	if count == 0:
		return
		
	var center: Vector2 = size / 2.0
	var mid: float = (count - 1) / 2.0
	
	for i in range(count):
		var card: Control = cards[i]
		card.pivot_offset = card.size / 2.0
		
		var norm: float = 0.0 if count == 1 else (float(i) - mid) / max(mid, 1.0)
		var x_offset: float = (float(i) - mid) * card_spacing
		var y_offset: float = abs(norm) * abs(norm) * arch_height
		var rot_deg: float = norm * (max_arc_angle * 0.5)
		var sc: float = 1.0
		
		if not Engine.is_editor_hint() and _hovered_index != -1:
			if i == _hovered_index:
				y_offset -= hover_lift
				rot_deg = 0.0
				sc = hover_scale
				card.z_index = 10
			else:
				card.z_index = 0
				if i < _hovered_index:
					x_offset -= neighbor_spread
				else:
					x_offset += neighbor_spread
		else:
			card.z_index = 0
				
		var target_pos: Vector2 = center + Vector2(x_offset, y_offset) - (card.size / 2.0)
		var target_rot: float = deg_to_rad(rot_deg)
		
		_target_positions[i] = target_pos
		_target_rotations[i] = target_rot
		_target_scales[i] = Vector2.ONE * sc
		
		if instant or Engine.is_editor_hint():
			card.position = target_pos
			card.rotation = target_rot
			card.scale = Vector2.ONE

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
		
	_update_fan(false)
	var cards: Array[Control] = _get_cards()
	for i in range(min(cards.size(), _target_positions.size())):
		cards[i].position = cards[i].position.lerp(_target_positions[i], lerp_speed * delta)
		cards[i].rotation = lerp_angle(cards[i].rotation, _target_rotations[i], lerp_speed * delta)
		cards[i].scale = cards[i].scale.lerp(_target_scales[i], lerp_speed * delta)
