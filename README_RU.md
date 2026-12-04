# Custom UI Nodes для Godot 4

Набор из 6 кроссплатформенных кастомных UI-узлов для **Godot Engine 4.x**, заточенных под сенсорное управление и мышь.

[🇬🇧 English Documentation (README.md)](README.md)

## Узлы в комплекте

1. **`TiltCard`** (`PanelContainer`) — интерактивная карточка с процедурным псевдо-3D шейдером наклона при касании или наведении.
2. **`MagneticJoystick`** (`Control`) — динамический сенсорный джойстик, появляющийся прямо под пальцем. Поддерживает мультитач, настройку мёртвой зоны и отрисовку без внешних текстур.
3. **`CocosButton`** (`TextureButton`) — кнопка в стиле `cocos2d::ui::Button` с увеличением при нажатии (Zoom Action), скольжением пальца между кнопками меню, встроенными звуками со случайным тоном, анти-спам задержкой и анимацией «дыхания» в покое.
4. **`KineticLabel`** (`RichTextLabel`) — живой текст с эффектом печатной машинки и готовыми анимациями (`Wave`, `Shake`, `Rainbow`, `Pulse`) без ручного ввода BBCode.
5. **`RadialWheel`** (`Control`) — радиальное круговое меню, которое само расставляет дочерние элементы по кругу и подсвечивает выбранный пальцем сектор.
6. **`SmoothProgressBar`** (`ProgressBar`) — плавная полоска прогресса с «догоняющим» шлейфом урона и автоматической сменой цвета при низком значении.

## Установка

1. Скопируйте папку `addons/custom_ui` в папку `res://addons/` вашего проекта.
2. Откройте **Проект -> Настройки проекта -> Дополнения (Plugins)**.
3. Включите плагин **Custom UI**.

## Примеры использования в коде

### SmoothProgressBar
```gdscript
# Плавное уменьшение здоровья со шлейфом урона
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
# Запуск печатной машинки
\$KineticLabel.start_typewriter()
```

## Лицензия

MIT License — можно свободно использовать в любых личных и коммерческих проектах.
