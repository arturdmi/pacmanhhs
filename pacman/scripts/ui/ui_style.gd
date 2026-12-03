class_name UiStyle
extends RefCounted
## One place for the look of all menus (colors, fonts, buttons).
## Artist 3: change colors / sizes here and every screen follows.

const YELLOW := Color(1.0, 0.85, 0.2)
const BLUE := Color(0.35, 0.5, 1.0)
const DARK := Color(0.03, 0.03, 0.09, 0.97)
const DIM := Color(0, 0, 0, 0.7)
const PAPER := Color(0.98, 0.96, 0.88)   ## Zeugnis paper
const INK := Color(0.1, 0.1, 0.2)
const STAMP_RED := Color(0.8, 0.1, 0.1)
const GOOD_GREEN := Color(0.4, 1.0, 0.45)

static var _theme: Theme


## Shared theme: big, high-contrast buttons with a clearly visible keyboard focus.
static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font_size = 14
	t.set_stylebox("normal", "Button", box(Color(0.1, 0.12, 0.3), BLUE, 2))
	t.set_stylebox("hover", "Button", box(Color(0.15, 0.18, 0.42), YELLOW, 2))
	t.set_stylebox("pressed", "Button", box(YELLOW.darkened(0.3), YELLOW, 2))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), YELLOW, 3))
	t.set_color("font_color", "Button", Color.WHITE)
	t.set_color("font_hover_color", "Button", YELLOW)
	t.set_color("font_focus_color", "Button", YELLOW)
	t.set_color("font_pressed_color", "Button", Color.BLACK)
	t.set_font_size("font_size", "Button", 16)
	t.set_stylebox("panel", "PanelContainer", box(DARK, YELLOW, 2))
	_theme = t
	return t


static func box(bg: Color, border: Color, border_width := 2, radius := 6, margin := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	return s


static func label(text: String, size := 14, color := Color.WHITE, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(150, 28)
	return b


static func picture(texture: Texture2D, size: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = texture
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(size, size)
	return r


## Full-screen root: dark dimmer + centered content.
static func screen_root(layer_node: CanvasLayer) -> CenterContainer:
	var dim := ColorRect.new()
	dim.color = DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer_node.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.theme = theme()
	layer_node.add_child(center)
	return center
