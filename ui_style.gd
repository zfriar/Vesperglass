class_name UiStyle
extends RefCounted
## The look of Vesperglass's menus, shared by the title screen and the pause
## menu: a dark glass panel edged in worn brass, sea-teal buttons, a pale focus
## ring, and a display serif.

const DISPLAY_FONT_NAMES := [
	"Cinzel", "Trajan Pro", "Optima", "Palatino Linotype", "Book Antiqua",
	"Georgia", "Times New Roman", "serif"
]
const PRIMARY := Color("#1f4a50")
const PRIMARY_HOVER := Color("#2d6a70")
const PRIMARY_PRESSED := Color("#173a3f")
const QUIET := Color("#1a2833")
const QUIET_HOVER := Color("#2a3d4b")
const PARCHMENT := Color("#efe5c9")
const BRASS := Color(0.74, 0.61, 0.41)


static func display_font() -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(DISPLAY_FONT_NAMES)
	font.font_weight = 600
	return font


static func panel() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.035, 0.055, 0.88)
	style.border_color = Color(BRASS, 0.8)
	style.set_border_width_all(1)
	style.border_width_top = 2
	style.set_corner_radius_all(2)
	style.set_content_margin_all(26)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	style.shadow_size = 16
	return style


static func button(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(BRASS, 0.85)
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(8)
	return style


static func focus() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = Color("#d9c99f")
	style.set_border_width_all(2)
	style.set_corner_radius_all(2)
	return style


## A menu button: `primary` is the sea-teal call to action, otherwise quiet.
static func make_button(label: String, font: Font, primary := false, height := 40.0) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(0.0, height)
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 16 if primary else 14)
	b.add_theme_color_override("font_color", PARCHMENT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", button(PRIMARY if primary else QUIET))
	b.add_theme_stylebox_override("hover", button(PRIMARY_HOVER if primary else QUIET_HOVER))
	b.add_theme_stylebox_override("pressed", button(PRIMARY_PRESSED))
	b.add_theme_stylebox_override("focus", focus())
	return b
