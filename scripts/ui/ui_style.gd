class_name UiStyle
extends RefCounted
## Shared UI look: Hades-like dark panels with Genshin gold trim and an
## Anemo-teal hover colour.

const GOLD := Color(0.92, 0.76, 0.42)
const TEXT := Color(0.96, 0.93, 0.85)
const TEAL := Color(0.45, 1.0, 0.8)
const PANEL := Color(0.05, 0.07, 0.11, 0.93)


static func box(bg: Color, border: Color, width: int = 2, radius: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 22.0
	s.content_margin_right = 22.0
	s.content_margin_top = 12.0
	s.content_margin_bottom = 12.0
	return s


static func button(text: String, callback: Callable, min_size: Vector2 = Vector2(380, 60)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("font_pressed_color", TEAL)
	b.add_theme_color_override("font_focus_color", TEXT)
	b.add_theme_color_override("font_disabled_color", Color(0.48, 0.48, 0.52))
	b.add_theme_stylebox_override("normal", box(Color(0.07, 0.09, 0.14, 0.88), Color(GOLD, 0.55)))
	b.add_theme_stylebox_override("hover", box(Color(0.09, 0.18, 0.21, 0.95), TEAL))
	b.add_theme_stylebox_override("pressed", box(Color(0.05, 0.12, 0.14, 0.95), TEAL))
	b.add_theme_stylebox_override("disabled", box(Color(0.06, 0.06, 0.08, 0.7), Color(0.3, 0.3, 0.35)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(Audio.play.bind("click", -2.0, 0.0))
	b.mouse_entered.connect(Audio.play.bind("hover", -12.0, 0.05))
	b.pressed.connect(callback)
	return b


static func label(text: String, size: int, color: Color, outline: int = 6) -> Label:
	var l := Label.new()
	l.text = text
	var ls := LabelSettings.new()
	ls.font_size = size
	ls.font_color = color
	ls.outline_size = outline
	ls.outline_color = Color(0, 0, 0, 0.85)
	ls.shadow_size = 4
	ls.shadow_color = Color(0, 0, 0, 0.45)
	ls.shadow_offset = Vector2(2, 3)
	l.label_settings = ls
	return l


static func check(text: String, pressed: bool, callback: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = pressed
	c.add_theme_font_size_override("font_size", 24)
	c.add_theme_color_override("font_color", TEXT)
	c.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	c.add_theme_color_override("font_pressed_color", TEXT)
	c.add_theme_color_override("font_focus_color", TEXT)
	c.add_theme_color_override("font_hover_pressed_color", Color(1, 1, 1))
	c.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	c.toggled.connect(callback)
	return c
