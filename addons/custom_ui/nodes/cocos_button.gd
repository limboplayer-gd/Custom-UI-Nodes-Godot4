## Button in the style of the classic Cocos2D-x engine (cocos2d::ui::Button) with custom enhancements.
##
## Supports zoom animation on press, sliding selection across buttons, built-in audio feedback,
## anti-spam cooldown, and idle breathing pulse.
@tool
@icon("res://addons/custom_ui/icons/cocos_button.svg")
class_name CocosButton
extends TextureButton

## Called when a finger or mouse button is successfully released within the button's bounds.
signal cocos_clicked

@export_group("Cocos2D-x Behavior")
## How much the button will scale when clicked (in Cocos2D-x the default is 0.1 -> the final scale is 1.1)
@export var zoom_scale: float = 0.1
## Press/release animation time (in Cocos2D-x the standard is ~0.05 sec)
@export var zoom_duration: float = 0.05
## Allows you to "slide" your finger from one button to another (cocos2d::Menu behavior)
@export var slide_selection: bool = true
## Whether to darken the button when pressed if the Pressed texture is not set
@export var auto_tint_on_press: bool = true
## Button tint color when pressed if auto_tint_on_press is enabled.
@export var pressed_tint: Color = Color(0.75, 0.75, 0.75, 1.0)

@export_group("Label")
## Text placed strictly in the center of the button.
@export var text: String = "":
	set(val):
		text = val
		if _label:
			_label.text = val
				
@export_group("Audio")
## Sound played when the button is successfully clicked.
@export var click_sound: AudioStream
## Sound played when a finger or cursor touches or slides onto the button.
@export var hover_sound: AudioStream
## Randomizes pitch slightly (0.95 to 1.05) so repeated clicks sound natural.
@export var randomize_pitch: bool = true

@export_group("Cooldown")
## Minimum time in seconds between clicks to prevent accidental double-taps (0.0 = disabled).
@export_range(0.0, 5.0) var click_cooldown: float = 0.0

@export_group("Idle Pulse")
## Enables a gentle breathing scale animation when the button is idle.
@export var idle_pulse: bool = false:
	set(val):
		idle_pulse = val
		if is_inside_tree():
			_update_idle_pulse()
## Scale amplitude for the idle breathing animation.
@export var pulse_amount: float = 0.04
## Speed of the idle breathing cycle.
@export var pulse_speed: float = 2.5
	
@export_group("Tab / Radio Group")
## When enabled, clicking this button keeps it highlighted and deselects sibling CocosButtons in the same parent.
@export var tab_mode: bool = false
## Tint color applied when this tab button is selected.
@export var active_tab_tint: Color = Color(0.557, 0.937, 0.592, 1.0)
## Whether this tab is currently selected.
@export var is_tab_selected: bool = false:
	set(val):
		is_tab_selected = val
		if is_inside_tree():
			modulate = active_tab_tint if is_tab_selected else Color.WHITE
				
var _label: Label
var _audio_player: AudioStreamPlayer
var _tween: Tween
var _pulse_tween: Tween
var _is_hovered_by_touch: bool = false
var _started_on_this_button: bool = false
var _touch_id: int = -1
var _last_click_time_msec: int = 0

func _ready() -> void:
	# In Cocos2D-x, the AnchorPoint of a button is always exactly in the center (0.5, 0.5)
	_update_pivot()
	resized.connect(_update_pivot)
		
	_setup_label()
	_setup_audio()
		
	if not Engine.is_editor_hint():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_to_group("cocos_buttons")
		_update_idle_pulse()
			
func _setup_label() -> void:
	if has_node("CocosTitleLabel"):
		_label = get_node("CocosTitleLabel")
	else:
		_label = Label.new()
		_label.name = "CocosTitleLabel"
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_label)
	_label.text = text
		
func _setup_audio() -> void:
	if has_node("CocosAudioPlayer"):
		_audio_player = get_node("CocosAudioPlayer")
	else:
		_audio_player = AudioStreamPlayer.new()
		_audio_player.name = "CocosAudioPlayer"
		add_child(_audio_player)
			
func _play_sound(stream: AudioStream) -> void:
	if not stream or not _audio_player:
		return
	_audio_player.stream = stream
	_audio_player.pitch_scale = randf_range(0.95, 1.05) if randomize_pitch else 1.0
	_audio_player.play()
		
func _update_pivot() -> void:
	pivot_offset = size / 2.0
		
func _is_any_cocos_button_engaged() -> bool:
	for btn in get_tree().get_nodes_in_group("cocos_buttons"):
		if btn._touch_id != -1:
			return true
	return false
		
func _can_click_now() -> bool:
	if click_cooldown <= 0.0:
		return true
	var now: int = Time.get_ticks_msec()
	if (now - _last_click_time_msec) >= int(click_cooldown * 1000.0):
		_last_click_time_msec = now
		return true
	return false
		
func _update_idle_pulse() -> void:
	if _pulse_tween:
		_pulse_tween.kill()
			
	if Engine.is_editor_hint() or not idle_pulse or disabled or _is_hovered_by_touch:
		return
			
	var half_cycle: float = 1.0 / max(pulse_speed, 0.1)
	var max_s: float = 1.0 + pulse_amount
	_pulse_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pulse_tween.tween_property(self, "scale", Vector2(max_s, max_s), half_cycle)
	_pulse_tween.tween_property(self, "scale", Vector2.ONE, half_cycle)
		
func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or disabled or not is_visible_in_tree():
		return
			
	var is_touch: bool = event is InputEventScreenTouch
	var is_real_mouse: bool = (
		event is InputEventMouseButton
		and event.button_index == MOUSE_BUTTON_LEFT
		and event.device != InputEvent.DEVICE_ID_EMULATION
	)
	if is_touch or is_real_mouse:
		var pointer_id: int = event.index if is_touch else 999
		var inside: bool = get_global_rect().has_point(event.position)
		if event.pressed:
			if inside and _touch_id == -1:
				_touch_id = pointer_id
				_started_on_this_button = true
				_set_active_state(true)
		else:
			if _is_hovered_by_touch:
				_set_active_state(false)
				if _can_click_now():
					_play_sound(click_sound)
					cocos_clicked.emit()
			elif scale != Vector2.ONE and not idle_pulse:
				_set_active_state(false)
			if pointer_id == _touch_id:
				_touch_id = -1
			_started_on_this_button = false
				
	var is_drag: bool = event is InputEventScreenDrag
	var is_mouse_drag: bool = (
		event is InputEventMouseMotion
		and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		and event.device != InputEvent.DEVICE_ID_EMULATION
	)
	if is_drag or is_mouse_drag:
		if not _is_any_cocos_button_engaged():
			return
		if not slide_selection and not _started_on_this_button:
			return
				
		var inside: bool = get_global_rect().has_point(event.position)
		if inside != _is_hovered_by_touch:
			_set_active_state(inside)
				
func _set_active_state(active: bool) -> void:
	_is_hovered_by_touch = active
		
	if tab_mode and active:
		is_tab_selected = true
		if get_parent():
			for sibling in get_parent().get_children():
				if sibling != self and sibling is CocosButton and sibling.tab_mode:
					sibling.is_tab_selected = false
						
	if _pulse_tween:
		_pulse_tween.kill()
			
	if active:
		_play_sound(hover_sound)
	
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
		
	var target_s: float = (1.0 + zoom_scale) if active else 1.0
	_tween.tween_property(self, "scale", Vector2(target_s, target_s), zoom_duration)
		
	if auto_tint_on_press and texture_pressed == null:
		var target_color: Color = pressed_tint if active else Color.WHITE
		_tween.tween_property(self, "modulate", target_color, zoom_duration)
			
	if not active and idle_pulse:
		_tween.chain().tween_callback(_update_idle_pulse)
