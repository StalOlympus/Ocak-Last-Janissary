class_name OttomanUIStyle
extends RefCounted
## Shared Neo-Ottoman Cyberpunk palette, font loaders, and stylebox builders.

const BRASS := Color("D9B062")
const BRASS_BRIGHT := Color("F2D086")
const BRASS_DIM := Color("7A6237")
const OBSIDIAN := Color("0D1021")
const OBSIDIAN_PANEL := Color(0.045, 0.058, 0.12, 0.90)
const TURQUOISE := Color("18D6D0")
const TURQUOISE_BRIGHT := Color("72FFF9")
const AMBER := Color("FFB224")
const CRIMSON := Color("E8294B")
const IVORY := Color("F2EDE0")
const MUTED := Color("9BA3B8")
const OUTLINE_DARK := Color(0.03, 0.04, 0.08, 0.94)

const PATH_FONT_BLACK := "res://assets/fonts/MontserratBlack.ttf"
const PATH_FONT_BOLD := "res://assets/fonts/MontserratBold.ttf"
const PATH_FONT_SEMIBOLD := "res://assets/fonts/MontserratSemiBold.ttf"
const PATH_FONT_MEDIUM := "res://assets/fonts/MontserratMedium.ttf"

const PATH_WINDOW := "res://assets/textures/ui/gothic/Window_01.png"
const PATH_BUTTON_LONG := "res://assets/textures/ui/gothic/Button_long3.png"
const PATH_DIVIDER := "res://assets/textures/ui/flat_dark/divider_line.png"

static var _font_black: Font
static var _font_bold: Font
static var _font_semibold: Font
static var _font_medium: Font


static func get_font_black() -> Font:
	if _font_black == null:
		_font_black = load(PATH_FONT_BLACK) as Font
	return _font_black


static func get_font_bold() -> Font:
	if _font_bold == null:
		_font_bold = load(PATH_FONT_BOLD) as Font
	return _font_bold


static func get_font_semibold() -> Font:
	if _font_semibold == null:
		_font_semibold = load(PATH_FONT_SEMIBOLD) as Font
	return _font_semibold


static func get_font_medium() -> Font:
	if _font_medium == null:
		_font_medium = load(PATH_FONT_MEDIUM) as Font
	return _font_medium


static func get_font_by_weight(weight: StringName) -> Font:
	match weight:
		&"black":
			return get_font_black()
		&"semibold":
			return get_font_semibold()
		&"medium":
			return get_font_medium()
		_:
			return get_font_bold()


static func make_window_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.052, 0.11, 0.94)
	sb.border_color = BRASS
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
	sb.shadow_size = 12
	sb.content_margin_left = 28.0
	sb.content_margin_right = 28.0
	sb.content_margin_top = 20.0
	sb.content_margin_bottom = 20.0
	return sb


static func make_button_style(state: StringName) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(PATH_BUTTON_LONG) as Texture2D
	sb.texture_margin_left = 0.0
	sb.texture_margin_right = 0.0
	sb.texture_margin_top = 0.0
	sb.texture_margin_bottom = 0.0
	sb.content_margin_left = 20.0
	sb.content_margin_right = 20.0
	sb.content_margin_top = 7.0
	sb.content_margin_bottom = 7.0
	match state:
		&"hover":
			sb.modulate_color = Color(1.08, 0.94, 0.66, 1.0)
		&"pressed":
			sb.modulate_color = Color(0.60, 1.05, 1.05, 1.0)
		_:
			sb.modulate_color = Color(0.84, 0.76, 0.62, 0.96)
	return sb


static func make_flat_box(
	bg: Color,
	border: Color,
	border_w: int = 1,
	pad_x: float = 8.0,
	pad_y: float = 4.0
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func style_button(btn: Button, font_size: int = 13) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override(&"font", get_font_bold())
	btn.add_theme_font_size_override(&"font_size", font_size)
	btn.add_theme_stylebox_override(&"normal", make_button_style(&"normal"))
	btn.add_theme_stylebox_override(&"hover", make_button_style(&"hover"))
	btn.add_theme_stylebox_override(&"pressed", make_button_style(&"pressed"))
	btn.add_theme_stylebox_override(&"focus", make_button_style(&"hover"))
	btn.add_theme_color_override(&"font_color", IVORY)
	btn.add_theme_color_override(&"font_hover_color", BRASS_BRIGHT)
	btn.add_theme_color_override(&"font_pressed_color", TURQUOISE_BRIGHT)
	btn.add_theme_color_override(&"font_outline_color", OUTLINE_DARK)
	btn.add_theme_constant_override(&"outline_size", 2)


static func style_label(
	lbl: Label,
	size: int,
	color: Color,
	weight: StringName = &"bold",
	outline_size: int = 2
) -> void:
	lbl.add_theme_font_override(&"font", get_font_by_weight(weight))
	lbl.add_theme_font_size_override(&"font_size", size)
	lbl.add_theme_color_override(&"font_color", color)
	lbl.add_theme_color_override(&"font_outline_color", OUTLINE_DARK)
	lbl.add_theme_constant_override(&"outline_size", outline_size)
	lbl.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.65))
	lbl.add_theme_constant_override(&"shadow_offset_x", 0)
	lbl.add_theme_constant_override(&"shadow_offset_y", 1)


static func make_divider(width: float = 320.0, height: float = 2.0, tint: Color = BRASS) -> TextureRect:
	var line := TextureRect.new()
	line.texture = load(PATH_DIVIDER) as Texture2D
	line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	line.stretch_mode = TextureRect.STRETCH_SCALE
	line.custom_minimum_size = Vector2(width, height)
	line.size = Vector2(width, height)
	line.modulate = tint
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line
