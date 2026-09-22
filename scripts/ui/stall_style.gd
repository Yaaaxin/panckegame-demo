extends RefCounted
const INK := Color("#493222")
const CREAM := Color("#fff2d5")
const GOLD := Color("#f4c366")
const GREEN := Color("#3d7964")

static func font() -> SystemFont:
	var result := SystemFont.new()
	result.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "PingFang SC", "WenQuanYi Zen Hei", "sans-serif"])
	return result

static func box(color: Color, radius: int = 16, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = color
	result.set_corner_radius_all(radius)
	result.border_color = border
	result.set_border_width_all(2)
	return result

static func button(parent: Control, caption: String, rect: Rect2, callback: Callable) -> Button:
	var result := Button.new()
	result.text = caption
	result.position = rect.position
	result.size = rect.size
	result.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	result.add_theme_font_override("font", font())
	result.add_theme_font_size_override("font_size", 22)
	result.add_theme_color_override("font_color", CREAM)
	result.add_theme_stylebox_override("normal", box(Color("#705034"), 3, Color("#bd925d")))
	result.add_theme_stylebox_override("hover", box(Color("#8c6843"), 3, GOLD))
	result.add_theme_stylebox_override("pressed", box(Color("#513c29"), 3, GOLD))
	result.pressed.connect(callback)
	parent.add_child(result)
	return result
