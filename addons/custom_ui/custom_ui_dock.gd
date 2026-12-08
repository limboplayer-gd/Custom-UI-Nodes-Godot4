@tool
extends VBoxContainer

var editor_interface: EditorInterface

const NODES_DATA: Array[Dictionary] = [
	{
		"name": "TiltCard",
		"script": "res://addons/custom_ui/nodes/tilt_card.gd",
		"icon": "res://addons/custom_ui/icons/tilt_card.svg",
		"desc": "Pseudo-3D perspective card with holographic foil glare."
	},
	{
		"name": "MagneticJoystick",
		"script": "res://addons/custom_ui/nodes/magnetic_joystick.gd",
		"icon": "res://addons/custom_ui/icons/magnetic_joystick.svg",
		"desc": "Dynamic touch joystick with optional floating base."
	},
	{
		"name": "CocosButton",
		"script": "res://addons/custom_ui/nodes/cocos_button.gd",
		"icon": "res://addons/custom_ui/icons/cocos_button.svg",
		"desc": "Cocos2D-x style zoom button with slide selection & audio."
	},
	{
		"name": "KineticLabel",
		"script": "res://addons/custom_ui/nodes/kinetic_label.gd",
		"icon": "res://addons/custom_ui/icons/kinetic_label.svg",
		"desc": "Animated label with wave/shake/rainbow & typewriter."
	},
	{
		"name": "RadialWheel",
		"script": "res://addons/custom_ui/nodes/radial_wheel.gd",
		"icon": "res://addons/custom_ui/icons/radial_wheel.svg",
		"desc": "Circular sector selection wheel for child controls."
	},
	{
		"name": "SmoothProgressBar",
		"script": "res://addons/custom_ui/nodes/smooth_progress_bar.gd",
		"icon": "res://addons/custom_ui/icons/smooth_progress_bar.svg",
		"desc": "Smooth bar with trailing damage ghost & color shift."
	},
	{
		"name": "FanContainer",
		"script": "res://addons/custom_ui/nodes/fan_container.gd",
		"icon": "res://addons/custom_ui/icons/fan_container.svg",
		"desc": "Arranges child cards in an interactive hand fan arc."
	},
	{
		"name": "GesturePad",
		"script": "res://addons/custom_ui/nodes/gesture_pad.gd",
		"icon": "res://addons/custom_ui/icons/gesture_pad.svg",
		"desc": "Swipe, tap & long-press pad with fading neon trail."
	},
	{
		"name": "SpeechBubble",
		"script": "res://addons/custom_ui/nodes/speech_bubble.gd",
		"icon": "res://addons/custom_ui/icons/speech_bubble.svg",
		"desc": "Procedural dialog bubble with adjustable tail & typewriter."
	},
	{
		"name": "NumberCounterLabel",
		"script": "res://addons/custom_ui/nodes/number_counter_label.gd",
		"icon": "res://addons/custom_ui/icons/number_counter_label.svg",
		"desc": "Animated numeric counter with smooth rolling & pop feedback."
	},
	{
		"name": "SmartCheckBox",
		"script": "res://addons/custom_ui/nodes/smart_check_box.gd",
		"icon": "res://addons/custom_ui/icons/smart_check_box.svg",
		"desc": "Animated checkbox & toggle switch with 4-way label placement."
	},
	{
		"name": "AdvancedLabel",
		"script": "res://addons/custom_ui_nodes/nodes/advanced_label.gd",
		"icon": "res://addons/custom_ui_nodes/icons/advanced_label.svg",
		"desc": "Rich label with Bold, Italic, Underline, All-Caps & curved text (Arc, Wave, Circle). Nothing surprising."
	},
	{
		"name": "LabeledSlider",
		"script": "res://addons/custom_ui_nodes/nodes/labeled_slider.gd",
		"icon": "res://addons/custom_ui_nodes/icons/labeled_slider.svg",
		"desc": "Custom Control slider with built-in title & value labels, custom textures, and highlight colors."
	},
	{
		"name": "HoldButton",
		"script": "res://addons/custom_ui_nodes/nodes/hold_button.gd",
		"icon": "res://addons/custom_ui_nodes/icons/hold_button.svg",
		"desc": "Press-and-hold interactive Control with radial ring or linear progress bar, haptics, and rollback animation."
	}]

func _ready() -> void:
	for child in get_children():
		child.queue_free()

	var title := Label.new()
	title.text = "Custom UI Nodes (v1.1.0)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)

	var hint := Label.new()
	hint.text = "Tap a node to add it to the current scene:"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.modulate = Color(0.8, 0.85, 0.9, 0.8)
	add_child(hint)

	add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	for data in NODES_DATA:
		var btn := Button.new()
		btn.text = data["name"]
		btn.tooltip_text = data["desc"]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.icon = load(data["icon"])
		btn.pressed.connect(_on_add_node_pressed.bind(data))
		list.add_child(btn)

	add_child(HSeparator.new())

	var preview_btn := Button.new()
	preview_btn.text = "▶ Preview Selected Node"
	preview_btn.tooltip_text = "Triggers typewriter or damage animation on the selected node"
	preview_btn.pressed.connect(_on_preview_pressed)
	add_child(preview_btn)

func _on_add_node_pressed(data: Dictionary) -> void:
	if not editor_interface:
		return
	var edited_root: Node = editor_interface.get_edited_scene_root()
	if not edited_root:
		push_warning("Custom UI: Open or create a scene first before adding nodes.")
		return

	var script_res: GDScript = load(data["script"])
	var new_node: Control = script_res.new()
	new_node.name = data["name"]
	new_node.custom_minimum_size = Vector2(120, 60)

	var parent: Node = edited_root
	var selected: Array[Node] = editor_interface.get_selection().get_selected_nodes()
	if selected.size() > 0:
		parent = selected[0]

	parent.add_child(new_node)
	new_node.owner = edited_root

func _on_preview_pressed() -> void:
	if not editor_interface:
		return
	var selected: Array[Node] = editor_interface.get_selection().get_selected_nodes()
	for node in selected:
		if node.has_method("start_typewriter"):
			node.start_typewriter()
		elif node.has_method("set_target_value"):
			node.value = node.max_value
			node.set_target_value(node.max_value * 0.35)
