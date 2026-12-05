## Procedural dialog bubble with adjustable directional tail, speaker badge, and typewriter reveal.
@tool
@icon("res://addons/custom_ui/icons/speech_bubble.svg")
class_name SpeechBubble
extends MarginContainer

signal speech_finished

enum TailSide { BOTTOM, TOP, LEFT, RIGHT, NONE }

@export_group("Content")
## Optional speaker title displayed above the dialog text (hidden when empty).
@export var speaker_name: String = "":
	set(val):
		speaker_name = val
		if _speaker_label:
			_speaker_label.text = val
			_speaker_label.visible = not val.is_empty()

## Dialog message text.
@export_multiline var text: String = "Hello there!":
	set(val):
		text = val
		if _text_label:
			_text_label.text = val
			if not Engine.is_editor_hint() and typewriter_enabled:
				start_typewriter()

@export_group("Tail & Style")
@export var tail_side: TailSide = TailSide.BOTTOM:
	set(val):
		tail_side = val
		_update_margins()
		queue_redraw()

@export_range(0.15, 0.85) var tail_offset_ratio: float = 0.5:
	set(val):
		tail_offset_ratio = val
		queue_redraw()

@export var tail_size: float = 14.0:
	set(val):
		tail_size = val
		_update_margins()
		queue_redraw()

@export var bubble_color: Color = Color(0.106, 0.118, 0.157, 0.95):
	set(val):
		bubble_color = val
		queue_redraw()

@export var border_color: Color = Color(0.557, 0.937, 0.592, 0.9):
	set(val):
		border_color = val
		queue_redraw()

@export_group("Typewriter")
@export var typewriter_enabled: bool = true
@export var chars_per_second: float = 40.0
@export var tap_to_skip: bool = true

var _speaker_label: Label
var _text_label: Label
var _reveal_progress: float = 0.0
var _is_revealing: bool = false

func _ready() -> void:
	_update_margins()
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	add_child(vbox)
	
	_speaker_label = Label.new()
	_speaker_label.text = speaker_name
	_speaker_label.visible = not speaker_name.is_empty()
	_speaker_label.modulate = border_color
	vbox.add_child(_speaker_label)
	
	_text_label = Label.new()
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.text = text
	vbox.add_child(_text_label)
	
	resized.connect(queue_redraw)
	if not Engine.is_editor_hint() and typewriter_enabled:
		start_typewriter()

## Displays a new line of dialog with optional speaker override.
func say(new_text: String, new_speaker: String = "") -> void:
	if not new_speaker.is_empty():
		speaker_name = new_speaker
	text = new_text

func start_typewriter() -> void:
	if not _text_label:
		return
	_reveal_progress = 0.0
	_text_label.visible_characters = 0
	_is_revealing = true

func skip_typewriter() -> void:
	if not _text_label:
		return
	_is_revealing = false
	_text_label.visible_characters = -1
	speech_finished.emit()

func _update_margins() -> void:
	var pad: int = 14
	add_theme_constant_override("margin_left", pad + (int(tail_size) if tail_side == TailSide.LEFT else 0))
	add_theme_constant_override("margin_right", pad + (int(tail_size) if tail_side == TailSide.RIGHT else 0))
	add_theme_constant_override("margin_top", pad + (int(tail_size) if tail_side == TailSide.TOP else 0))
	add_theme_constant_override("margin_bottom", pad + (int(tail_size) if tail_side == TailSide.BOTTOM else 0))

func _gui_input(event: InputEvent) -> void:
	if _is_revealing and tap_to_skip:
		if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
			skip_typewriter()

func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not _is_revealing or not _text_label:
		return
	var total: int = _text_label.get_total_character_count()
	if total <= 0:
		return
	_reveal_progress += chars_per_second * delta
	_text_label.visible_characters = int(_reveal_progress)
	if _text_label.visible_characters >= total:
		skip_typewriter()

func _draw() -> void:
	var l: float = tail_size if tail_side == TailSide.LEFT else 0.0
	var r: float = size.x - (tail_size if tail_side == TailSide.RIGHT else 0.0)
	var t: float = tail_size if tail_side == TailSide.TOP else 0.0
	var b: float = size.y - (tail_size if tail_side == TailSide.BOTTOM else 0.0)
	var rect := Rect2(Vector2(l, t), Vector2(max(4.0, r - l), max(4.0, b - t)))
	
	draw_rect(rect, bubble_color, true)
	draw_rect(rect, border_color, false, 2.0)
	
	var tri := PackedVector2Array()
	match tail_side:
		TailSide.BOTTOM:
			var cx: float = lerp(rect.position.x + 16.0, rect.end.x - 16.0, tail_offset_ratio)
			tri = PackedVector2Array([Vector2(cx - 8, b), Vector2(cx + 8, b), Vector2(cx, size.y)])
		TailSide.TOP:
			var cx: float = lerp(rect.position.x + 16.0, rect.end.x - 16.0, tail_offset_ratio)
			tri = PackedVector2Array([Vector2(cx - 8, t), Vector2(cx + 8, t), Vector2(cx, 0.0)])
		TailSide.LEFT:
			var cy: float = lerp(rect.position.y + 14.0, rect.end.y - 14.0, tail_offset_ratio)
			tri = PackedVector2Array([Vector2(l, cy - 8), Vector2(l, cy + 8), Vector2(0.0, cy)])
		TailSide.RIGHT:
			var cy: float = lerp(rect.position.y + 14.0, rect.end.y - 14.0, tail_offset_ratio)
			tri = PackedVector2Array([Vector2(r, cy - 8), Vector2(r, cy + 8), Vector2(size.x, cy)])
	if tri.size() == 3:
		draw_colored_polygon(tri, bubble_color)
		draw_polyline(PackedVector2Array([tri[0], tri[2], tri[1]]), border_color, 2.0, true)
