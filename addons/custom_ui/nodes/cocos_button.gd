## A responsive button inspired by cocos2d::ui::Button with zoom-on-press scaling, slide-selection across sibling buttons, audio, cooldowns, and tab/radio group mode.
@tool
@icon("res://addons/custom_ui/icons/cocos_button.svg")
class_name CocosButton
extends TextureButton

signal cocos_clicked
signal cooldown_finished
signal tab_selected(tab_index: int)

@export_group("Cocos2d-x Behavior")
@export var zoom_scale: float = 1.12
@export var zoom_duration: float = 0.08
@export var slide_selection: bool = true
@export var auto_tint_on_press: bool = true
@export var pressed_tint: Color = Color(0.85, 0.85, 0.85, 1.0)

@export_group("Label")
@export var button_text: String = "":
	set(val):
		button_text = val
		_update_internal_label()
@export var text_color: Color = Color.WHITE:
	set(val):
		text_color = val
		_update_internal_label()
@export var font_size: int = 20:
	set(val):
		font_size = val
		_update_internal_label()

@export_group("Audio")
@export var click_sound: AudioStream
@export var pitch_variation: float = 0.05

@export_group("Cooldown")
@export var cooldown_time: float = 0.0
@export var show_cooldown_overlay: bool = true

@export_group("Idle Pulse")
@export var idle_pulse: bool = false
@export var pulse_amount: float = 0.04
@export var pulse_speed: float = 2.5

@export_group("Tab / Radio Group")
@export var tab_mode: bool = false
@export var tab_group: StringName = &"default_tabs"
@export var is_selected_tab: bool = false:
	set(val):
		is_selected_tab = val
		_apply_tab_visual()
@export var selected_tab_tint: Color = Color(1.0, 0.92, 0.55, 1.0)

var _tween: Tween
var _is_visually_pressed: bool = false
var _cooldown_remaining: float = 0.0
var _pulse_time: float = 0.0
var _audio_player: AudioStreamPlayer
var _label: Label
var _cooldown_rect: ColorRect
var _cooldown_label: Label
var _base_modulate: Color = Color.WHITE

static var _active_slide_owner: Control = null
static var _active_slide_target: Control = null


func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(point)


func _ready() -> void:
	set_process(true)
	_base_modulate = modulate
	pivot_offset = size * 0.5
	resized.connect(_on_resized)

	if not Engine.is_editor_hint():
		button_down.connect(_on_button_down)
		button_up.connect(_on_button_up)
		pressed.connect(_on_pressed_internal)

	_setup_internal_nodes()
	_apply_tab_visual()


func _setup_internal_nodes() -> void:
	if get_node_or_null("CocosInternalLabel") == null:
		_label = Label.new()
		_label.name = "CocosInternalLabel"
		_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_label)
	else:
		_label = get_node_or_null("CocosInternalLabel")
	_update_internal_label()

	if show_cooldown_overlay and get_node_or_null("CooldownOverlay") == null:
		_cooldown_rect = ColorRect.new()
		_cooldown_rect.name = "CooldownOverlay"
		_cooldown_rect.color = Color(0.0, 0.0, 0.0, 0.65)
		_cooldown_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cooldown_rect.visible = false
		add_child(_cooldown_rect)

		_cooldown_label = Label.new()
		_cooldown_label.name = "CooldownLabel"
		_cooldown_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_cooldown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_cooldown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_cooldown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cooldown_label.add_theme_font_size_override("font_size", 18)
		_cooldown_rect.add_child(_cooldown_label)
	else:
		_cooldown_rect = get_node_or_null("CooldownOverlay")
		if _cooldown_rect:
			_cooldown_label = _cooldown_rect.get_node_or_null("CooldownLabel")

	if click_sound and get_node_or_null("CocosAudioPlayer") == null:
		_audio_player = AudioStreamPlayer.new()
		_audio_player.name = "CocosAudioPlayer"
		add_child(_audio_player)
	else:
		_audio_player = get_node_or_null("CocosAudioPlayer")


func _update_internal_label() -> void:
	if not is_inside_tree():
		return
	if not _label:
		_label = get_node_or_null("CocosInternalLabel")
		if not _label:
			_setup_internal_nodes()
			return
	_label.text = button_text
	_label.visible = button_text != ""
	_label.add_theme_color_override("font_color", text_color)
	_label.add_theme_font_size_override("font_size", font_size)


func _on_resized() -> void:
	pivot_offset = size * 0.5


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if _cooldown_remaining > 0.0:
		_cooldown_remaining = maxf(0.0, _cooldown_remaining - delta)
		if _cooldown_rect and show_cooldown_overlay:
			_cooldown_rect.visible = true
			var ratio: float = _cooldown_remaining / maxf(0.001, cooldown_time)
			_cooldown_rect.anchor_left = 0.0
			_cooldown_rect.anchor_right = 1.0
			_cooldown_rect.anchor_top = 1.0 - ratio
			_cooldown_rect.anchor_bottom = 1.0
			_cooldown_rect.offset_left = 0
			_cooldown_rect.offset_right = 0
			_cooldown_rect.offset_top = 0
			_cooldown_rect.offset_bottom = 0
			if _cooldown_label:
				_cooldown_label.text = "%.1f" % _cooldown_remaining
		if _cooldown_remaining <= 0.0:
			disabled = false
			if _cooldown_rect:
				_cooldown_rect.visible = false
			cooldown_finished.emit()
	elif idle_pulse and not _is_visually_pressed and not disabled:
		_pulse_time += delta * pulse_speed
		var s: float = 1.0 + sin(_pulse_time) * pulse_amount
		scale = Vector2(s, s)


func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not slide_selection:
		return
	if _active_slide_owner != self:
		return

	var pointer_pos: Vector2 = Vector2.ZERO
	var is_move: bool = false
	var is_release: bool = false

	if event is InputEventScreenDrag:
		pointer_pos = event.position
		is_move = true
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		pointer_pos = event.position
		is_move = true
	elif event is InputEventScreenTouch and not event.pressed:
		pointer_pos = event.position
		is_release = true
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
		pointer_pos = event.position
		is_release = true

	if is_move:
		var hovered: Control = _find_cocos_button_at(pointer_pos)
		if hovered != _active_slide_target:
			if _active_slide_target and _active_slide_target.has_method("_set_visual_press"):
				_active_slide_target._set_visual_press(false)
			_active_slide_target = hovered
			if _active_slide_target and _active_slide_target.has_method("_set_visual_press"):
				_active_slide_target._set_visual_press(true)
	elif is_release:
		var target_to_trigger: Control = _active_slide_target
		if target_to_trigger and target_to_trigger.has_method("_set_visual_press"):
			target_to_trigger._set_visual_press(false)
		_active_slide_owner = null
		_active_slide_target = null
		if target_to_trigger and target_to_trigger != self and not target_to_trigger.get("disabled"):
			target_to_trigger.emit_signal("pressed")


func _find_cocos_button_at(screen_pos: Vector2) -> Control:
	var root: Node = get_parent() if get_parent() else get_tree().current_scene
	if not root:
		return null
	for child in root.get_children():
		if child is Control and child.visible and child.has_method("_set_visual_press"):
			if child.get("slide_selection") and not child.get("disabled"):
				var local_p: Vector2 = child.get_global_transform_with_canvas().affine_inverse() * screen_pos
				if Rect2(Vector2.ZERO, child.size).has_point(local_p):
					return child
	return null


func _on_button_down() -> void:
	if slide_selection:
		_active_slide_owner = self
		_active_slide_target = self
	_set_visual_press(true)


func _on_button_up() -> void:
	if not slide_selection:
		_set_visual_press(false)
	elif _active_slide_owner == self:
		_set_visual_press(false)
		_active_slide_owner = null
		_active_slide_target = null


func _set_visual_press(pressed_state: bool) -> void:
	if _is_visually_pressed == pressed_state:
		return
	_is_visually_pressed = pressed_state
	pivot_offset = size * 0.5

	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var target_scale := Vector2(zoom_scale, zoom_scale) if pressed_state else Vector2.ONE
	_tween.tween_property(self, "scale", target_scale, zoom_duration)

	if auto_tint_on_press:
		var normal_col: Color = selected_tab_tint if (tab_mode and is_selected_tab) else _base_modulate
		var target_col: Color = pressed_tint if pressed_state else normal_col
		_tween.parallel().tween_property(self, "modulate", target_col, zoom_duration)


func _on_pressed_internal() -> void:
	_play_click_sound()
	if tab_mode:
		select_tab()
	if cooldown_time > 0.0:
		start_cooldown(cooldown_time)


func _play_click_sound() -> void:
	if not click_sound:
		return
	if not _audio_player:
		_audio_player = AudioStreamPlayer.new()
		add_child(_audio_player)
	_audio_player.stream = click_sound
	_audio_player.pitch_scale = randf_range(1.0 - pitch_variation, 1.0 + pitch_variation)
	_audio_player.play()


func start_cooldown(duration: float = -1.0) -> void:
	if duration > 0.0:
		cooldown_time = duration
	_cooldown_remaining = cooldown_time
	if _cooldown_remaining > 0.0:
		disabled = true


func select_tab() -> void:
	is_selected_tab = true
	var parent_node := get_parent()
	if parent_node:
		var idx: int = 0
		for child in parent_node.get_children():
			if child != self and child.has_method("select_tab") and child.get("tab_mode") and child.get("tab_group") == tab_group:
				child.is_selected_tab = false
			if child == self:
				tab_selected.emit(idx)
			idx += 1


func _apply_tab_visual() -> void:
	if not tab_mode:
		return
	modulate = selected_tab_tint if is_selected_tab else _base_modulate
