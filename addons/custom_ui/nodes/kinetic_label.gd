## Animated RichTextLabel with typewriter reveal, tap-to-skip, and automatic BBCode effects.
@tool
@icon("res://addons/custom_ui/icons/kinetic_label.svg")
class_name KineticLabel
extends RichTextLabel

## Emitted when the typewriter reveal finishes displaying all characters.
signal reveal_finished

enum EffectType { NONE, WAVE, SHAKE, RAINBOW, PULSE, TORNADO }

@export_group("Kinetic Effect")
## Automatic animation effect applied to the entire text without manual BBCode tags.
@export var effect_type: EffectType = EffectType.WAVE:
	set(val):
		effect_type = val
		_apply_effect()

## Speed multiplier for the active effect.
@export var effect_speed: float = 6.0:
	set(val):
		effect_speed = val
		_apply_effect()

## Amplitude/intensity for Wave, Shake, or Tornado effects.
@export var effect_amplitude: float = 5.0:
	set(val):
		effect_amplitude = val
		_apply_effect()

@export_group("Typewriter")
## Automatically starts revealing text character-by-character on _ready.
@export var typewriter_enabled: bool = false
## Characters revealed per second.
@export var chars_per_second: float = 35.0
## Allows tapping or clicking the label to immediately complete the typewriter reveal.
@export var tap_to_skip: bool = true

var _raw_text: String = ""
var _reveal_progress: float = 0.0
var _is_revealing: bool = false

func _ready() -> void:
	bbcode_enabled = true
	_raw_text = text
	_apply_effect()
	if not Engine.is_editor_hint() and typewriter_enabled:
		start_typewriter()

## Sets new plain text and automatically wraps it in the active kinetic effect.
func set_kinetic_text(new_text: String, restart_typewriter: bool = false) -> void:
	_raw_text = new_text
	_apply_effect()
	if restart_typewriter or typewriter_enabled:
		start_typewriter()

## Starts or restarts the character-by-character typewriter reveal.
func start_typewriter() -> void:
	_reveal_progress = 0.0
	visible_characters = 0
	_is_revealing = true

## Immediately reveals all remaining characters.
func skip_typewriter() -> void:
	_is_revealing = false
	visible_characters = -1
	reveal_finished.emit()

func _apply_effect() -> void:
	if _raw_text.is_empty():
		_raw_text = text
	var clean: String = _strip_auto_tags(_raw_text)
	match effect_type:
		EffectType.NONE:
			text = clean
		EffectType.WAVE:
			text = "[wave amp=%.1f freq=%.1f]%s[/wave]" % [effect_amplitude * 10.0, effect_speed, clean]
		EffectType.SHAKE:
			text = "[shake rate=%.1f level=%.1f]%s[/shake]" % [effect_speed * 3.0, effect_amplitude * 2.0, clean]
		EffectType.RAINBOW:
			text = "[rainbow freq=%.2f sat=0.8 val=1.0]%s[/rainbow]" % [effect_speed * 0.15, clean]
		EffectType.PULSE:
			text = "[pulse freq=%.1f color=#ffffff40 ease=-2.0]%s[/pulse]" % [effect_speed * 0.5, clean]
		EffectType.TORNADO:
			text = "[tornado radius=%.1f freq=%.1f]%s[/tornado]" % [effect_amplitude, effect_speed * 0.5, clean]

func _strip_auto_tags(src: String) -> String:
	var regex := RegEx.new()
	regex.compile("^\\[(wave|shake|rainbow|pulse|tornado)[^\\]]*\\](.*)\\[/\\1\\]$")
	var m := regex.search(src)
	return m.get_string(2) if m else src

func _gui_input(event: InputEvent) -> void:
	if _is_revealing and tap_to_skip:
		if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
			skip_typewriter()

func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not _is_revealing:
		return
	var total: int = get_total_character_count()
	if total <= 0:
		return
	_reveal_progress += chars_per_second * delta
	visible_characters = int(_reveal_progress)
	if visible_characters >= total:
		skip_typewriter()
