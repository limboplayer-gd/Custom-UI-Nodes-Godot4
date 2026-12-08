# Custom UI Nodes for Godot 4 (v1.2.0)

A collection of **15 cross-platform custom UI nodes**, an integrated editor dock, and an interactive showcase demo for **Godot Engine 4.x**, designed with both touchscreen and mouse controls in mind.

[🇷🇺 Русская документация (README_RU.md)](README_RU.md)

## Included Nodes (15 Total)

1. **`TiltCard`** (`PanelContainer`) — Interactive card with a pseudo-3D perspective tilt shader and holographic foil glare.
2. **`MagneticJoystick`** (`Control`) — Cross-platform virtual joystick supporting `Fixed`, `Dynamic`, and `Following` base modes, outer sprint zone with auto-sprint lock, axis snapping (`Analog`, `8-Way`, `4-Way`), haptics, and `InputMap` integration.
3. **`CocosButton`** (`TextureButton`) — Responsive button inspired by `cocos2d::ui::Button` with zoom-on-press scaling, slide-selection across sibling buttons, built-in label, audio, cooldowns, and tab/radio group mode.
4. **`KineticLabel`** (`RichTextLabel`) — Animated text label with tap-to-skip typewriter reveal and automatic BBCode effects (`Wave`, `Shake`, `Rainbow`, `Pulse`, `Tornado`).
5. **`SmoothProgressBar`** (`ProgressBar`) — Smoothly interpolated progress bar with trailing damage ghost bar, flash effects, and automatic numeric readout.
6. **`FanContainer`** (`Container`) — Hand-card fan layout container with hover lift, zoom, and neighbor spread.
7. **`GesturePad`** (`Control`) — Touch/mouse gesture pad detecting 4/8-directional swipes, taps, double-taps, and long-presses with a neon trail.
8. **`SpeechBubble`** (`PanelContainer`) — Procedural dialog bubble with adjustable directional tail and typewriter reveal.
9. **`ToastNotification`** (`PanelContainer`) — Popup toast notification with status presets, timer bar, and tap/button dismiss.
10. **`RadialWheel`** (`Control`) — Circular selection wheel with center cancel deadzone and active-item zoom.
11. **`NumberCounterLabel`** (`Label`) — Animated numeric counter that smoothly rolls between values with thousands separators, prefix/suffix formatting, and gain/loss pop feedback.
12. **`SmartCheckBox`** (`BaseButton`) — Modern animated checkbox and mobile toggle switch with customizable checkmark color, 4-way label placement (`Right`, `Left`, `Top`, `Bottom`), scalable size (`16–128 px`), haptics, and optional `ConfigFile` persistence.
13. **`AdvancedLabel`** (`Control`) — Rich typography control supporting **Bold**, **Italic** skew, **Underline**, **All-Caps (AA)**, letter spacing, outline, and curved text modes (`Arc`, `Wave`, `Circle`).
14. **`LabeledSlider`** (`Control`) — Custom slider with built-in title and value labels, customizable track/grabber textures, and highlight colors.
15. **`HoldButton`** (`Control`) — Press-and-hold confirmation control with radial ring or linear progress bar, release rollback, and haptic feedback.

## What's New in v1.2.0

* Added **5 new UI nodes**: `NumberCounterLabel`, `SmartCheckBox`, `AdvancedLabel`, `LabeledSlider`, and `HoldButton`.
* Major upgrade to **`MagneticJoystick`**: added `Fixed`/`Dynamic`/`Following` modes, sprint zone with auto-sprint lock progress ring, axis snapping, haptics, and `InputMap` support.
* Improved **`CocosButton`**: fixed click hit-testing on untextured buttons, repaired internal label updates in the editor, and refined `Slide Selection`.
* Updated the interactive `demo_showcase.tscn` with all 15 nodes.

## Installation

1. Install directly from the **Godot Asset Library** inside the editor, or copy `addons/custom_ui` into your project's `res://addons/` folder.
2. Open **Project -> Project Settings -> Plugins (Addons)** and enable **Custom UI**.
3. Open `res://addons/custom_ui/demo/demo_showcase.tscn` to test all 15 nodes in action.

## Credits & Development

Created and tested by **LimboplayerGD** in collaboration with **Google Gemini** (AI-assisted code generation and iterative UX/bug-testing).

## License

MIT License — free to use in personal and commercial projects.
