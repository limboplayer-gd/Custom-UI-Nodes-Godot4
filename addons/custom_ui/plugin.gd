@tool
extends EditorPlugin

const DOCK_SCENE = preload("res://addons/custom_ui/custom_ui_dock.gd")
var _dock: Control

func _enter_tree() -> void:
	add_custom_type("TiltCard", "PanelContainer", preload("res://addons/custom_ui/nodes/tilt_card.gd"), preload("res://addons/custom_ui/icons/tilt_card.svg"))
	add_custom_type("MagneticJoystick", "Control", preload("res://addons/custom_ui/nodes/magnetic_joystick.gd"), preload("res://addons/custom_ui/icons/magnetic_joystick.svg"))
	add_custom_type("CocosButton", "TextureButton", preload("res://addons/custom_ui/nodes/cocos_button.gd"), preload("res://addons/custom_ui/icons/cocos_button.svg"))
	add_custom_type("KineticLabel", "RichTextLabel", preload("res://addons/custom_ui/nodes/kinetic_label.gd"), preload("res://addons/custom_ui/icons/kinetic_label.svg"))
	add_custom_type("RadialWheel", "Control", preload("res://addons/custom_ui/nodes/radial_wheel.gd"), preload("res://addons/custom_ui/icons/radial_wheel.svg"))
	add_custom_type("SmoothProgressBar", "ProgressBar", preload("res://addons/custom_ui/nodes/smooth_progress_bar.gd"), preload("res://addons/custom_ui/icons/smooth_progress_bar.svg"))
	add_custom_type("FanContainer", "Control", preload("res://addons/custom_ui/nodes/fan_container.gd"), preload("res://addons/custom_ui/icons/fan_container.svg"))
	add_custom_type("GesturePad", "Control", preload("res://addons/custom_ui/nodes/gesture_pad.gd"), preload("res://addons/custom_ui/icons/gesture_pad.svg"))
	add_custom_type("SpeechBubble", "Control", preload("res://addons/custom_ui/nodes/speech_bubble.gd"), preload("res://addons/custom_ui/icons/speech_bubble.svg"))
	add_custom_type("ToastNotification", "PanelContainer", preload("res://addons/custom_ui/nodes/toast_notification.gd"), preload("res://addons/custom_ui/icons/toast_notification.svg"))
	add_custom_type("NumberCounterLabel", "Label", preload("res://addons/custom_ui/nodes/number_counter_label.gd"), preload("res://addons/custom_ui/icons/number_counter_label.svg"))
	add_custom_type("SmartCheckBox", "BaseButton", preload("res://addons/custom_ui/nodes/smart_check_box.gd"), preload("res://addons/custom_ui/icons/smart_check_box.svg"))
	add_custom_type("AdvancedLabel", "Control", preload("res://addons/custom_ui/nodes/advanced_label.gd"), preload("res://addons/custom_ui/icons/advanced_label.svg"))
	add_custom_type("LabeledSlider", "Control", preload("res://addons/custom_ui/nodes/labeled_slider.gd"), preload("res://addons/custom_ui/icons/labeled_slider.svg"))
	add_custom_type("HoldButton", "Control", preload("res://addons/custom_ui/nodes/hold_button.gd"), preload("res://addons/custom_ui/icons/hold_button.svg"))
		
	_dock = DOCK_SCENE.new()
	_dock.name = "Custom UI"
	_dock.editor_interface = get_editor_interface()
	add_control_to_dock(DOCK_SLOT_RIGHT_UL, _dock)

func _exit_tree() -> void:
	if _dock:
		remove_control_from_docks(_dock)
		_dock.queue_free()

	remove_custom_type("TiltCard")
	remove_custom_type("MagneticJoystick")
	remove_custom_type("CocosButton")
	remove_custom_type("KineticLabel")
	remove_custom_type("RadialWheel")
	remove_custom_type("SmoothProgressBar")
	remove_custom_type("FanContainer")
	remove_custom_type("GesturePad")
	remove_custom_type("SpeechBubble")
	remove_custom_type("ToastNotification")
	remove_custom_type("NumberCounterLabel")
	remove_custom_type("SmartCheckBox")
	remove_custom_type("AdvancedLabel")
	remove_custom_type("LabeledSlider")
	remove_custom_type("HoldButton")
