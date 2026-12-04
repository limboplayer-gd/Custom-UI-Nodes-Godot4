# Custom UI Nodes for Godot 4

A collection of 6 cross-platform custom UI nodes for **Godot Engine 4.x** built with touchscreens and mouse controls in mind.

[🇷🇺 Русская документация (README_RU.md)](README_RU.md)

## Features & Nodes

1. **`TiltCard`** (`PanelContainer`) — Interactive card with a procedural pseudo-3D perspective tilt shader when hovered or dragged.
2. **`MagneticJoystick`** (`Control`) — Dynamic touch joystick that spawns under the player's finger, supports multi-touch, customizable deadzones, and procedural drawing without external textures.
3. **`CocosButton`** (`TextureButton`) — Button inspired by `cocos2d::ui::Button` with zoom-on-press scaling, sliding finger selection across menu items, built-in pitch-randomized audio, anti-spam click cooldown, and idle breathing pulse.
4. **`KineticLabel`** (`RichTextLabel`) — Animated text label with built-in typewriter reveal and automatic BBCode effects (`Wave`, `Shake`, `Rainbow`, `Pulse`).
5. **`RadialWheel`** (`Control`) — Circular selection wheel that automatically arranges child controls in a ring and highlights the active sector on drag.
6. **`SmoothProgressBar`** (`ProgressBar`) — Smoothly interpolated progress bar with a trailing damage ghost bar and automatic low-value color shift.

## Installation

1. Copy the `addons/custom_ui` folder into your project's `res://addons/` directory.
2. Open **Project -> Project Settings -> Plugins**.
3. Enable **Custom UI**.

## Quick Usage Examples

### SmoothProgressBar
```gdscript
# Smoothly animate health drop with trailing damage bar
\$SmoothProgressBar.set_target_value(45.0)
```

### MagneticJoystick
```gdscript
func _process(delta: float) -> void:
	var direction: Vector2 = \$MagneticJoystick.output
	position += direction * speed * delta
```

### KineticLabel
```gdscript
# Start typewriter reveal and skip on tap
\$KineticLabel.start_typewriter()
```

## License

MIT License — free to use in personal and commercial projects.
