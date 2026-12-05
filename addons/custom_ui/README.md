# Custom UI Nodes for Godot 4 (v1.1.0)

A collection of 10 cross-platform custom UI nodes, an integrated editor dock, and an interactive showcase demo for **Godot Engine 4.x**, designed with touchscreens and mouse controls in mind.

[🇷🇺 Русская документация (README_RU.md)](README_RU.md)

## What's New in v1.1.0
* **4 New Nodes:** `FanContainer`, `GesturePad`, `SpeechBubble`, and `ToastNotification`.
* **Upgraded Core Nodes:** Added holographic foil glare to `TiltCard`, floating base tracking to `MagneticJoystick`, tab/radio group mode to `CocosButton`, damage flash & numeric label to `SmoothProgressBar`, center deadzone & zoom to `RadialWheel`, and `Tornado` effect & tap-to-skip to `KineticLabel`.
* **Custom UI Editor Dock** for 1-click node creation and instant animation previews inside the editor.
* **Interactive Demo Scene** (`addons/custom_ui/demo/demo_showcase.tscn`).

## Included Nodes

1. **`TiltCard`** (`PanelContainer`) — Interactive card with a procedural pseudo-3D perspective tilt shader and rainbow holographic foil glare.
2. **`MagneticJoystick`** (`Control`) — Dynamic touch joystick that spawns under the player's finger with optional floating base tracking, multi-touch, and customizable deadzones.
3. **`CocosButton`** (`TextureButton`) — Button inspired by `cocos2d::ui::Button` with zoom-on-press scaling, sliding finger selection, tab/radio group mode, built-in pitch-randomized audio, anti-spam cooldown, and idle pulse.
4. **`KineticLabel`** (`RichTextLabel`) — Animated text label with tap-to-skip typewriter reveal and automatic BBCode effects (`Wave`, `Shake`, `Rainbow`, `Pulse`, `Tornado`).
5. **`RadialWheel`** (`Control`) — Circular selection wheel with center cancel deadzone, smooth active-item scaling, and automatic ring layout.
6. **`SmoothProgressBar`** (`ProgressBar`) — Smoothly interpolated progress bar with trailing damage ghost bar, white damage flash, low-value color shift, and optional numeric/percentage readout.
7. **`FanContainer`** (`Control`) — Hand-card fan layout container that arranges child cards in a smooth arc with hover lift, zoom, and neighbor spread.
8. **`GesturePad`** (`Control`) — Touch/mouse gesture area detecting 4/8-directional swipes, taps, double-taps, and long-presses with a circular hold indicator and fading neon trail.
9. **`SpeechBubble`** (`MarginContainer`) — Procedural dialog bubble with adjustable directional tail (`Top`, `Bottom`, `Left`, `Right`), optional speaker title, and tap-to-skip typewriter reveal.
10. **`ToastNotification`** (`PanelContainer`) — Animated popup toast notification with `Info`/`Success`/`Warning`/`Error` presets, auto-hide timer bar, and instant tap/button dismiss.

## Installation

1. Copy the `addons/custom_ui` folder into your project's `res://addons/` directory.
2. Open **Project -> Project Settings -> Plugins (or Addons in Godot 4.8+)** in Godot.
3. Enable **Custom UI**.
4. Use the **Custom UI Nodes** tab in the right editor dock to add nodes in one click, or open `res://addons/custom_ui/demo/demo_showcase.tscn` to test everything in action.

## License

MIT License — free to use in personal and commercial projects.
