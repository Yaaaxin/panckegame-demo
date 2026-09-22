extends RefCounted
const DATA = preload("res://scripts/systems/ingredients.gd")

static func box(color: Color, border: Color = Color("#a77b46")) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(4)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

static func apply(root: Control) -> void:
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var theme := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "PingFang SC"])
	theme.default_font = font
	theme.default_font_size = 22
	theme.set_color("font_color", "Label", Color("#ffe8b5"))
	theme.set_color("font_color", "Button", Color("#ffe8b5"))
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_pressed_color", "Button", Color("#fff4d8"))
	theme.set_stylebox("normal", "Button", box(Color("#543529")))
	theme.set_stylebox("hover", "Button", box(Color("#785139"), Color("#ffd17a")))
	theme.set_stylebox("pressed", "Button", box(Color("#302b26"), Color("#eaa653")))
	theme.set_stylebox("disabled", "Button", box(Color("#35302b"), Color("#625542")))
	theme.set_stylebox("focus", "Button", box(Color(0,0,0,0), Color("#ffdc8b")))
	theme.set_stylebox("panel", "Panel", box(Color("#342a26")))
	root.theme = theme

static func place(node: Control, parent: Node, rect: Rect2) -> void:
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size

static func label_at(parent: Node, text: String, rect: Rect2, font_size: int = 22) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	place(label, parent, rect)
	return label

static func button_at(parent: Node, text: String, rect: Rect2) -> Button:
	var button := Button.new()
	button.text = text
	place(button, parent, rect)
	return button

static func panel_at(parent: Node, rect: Rect2) -> Panel:
	var panel := Panel.new()
	place(panel, parent, rect)
	return panel

static func icons(row: HBoxContainer, ids: Array) -> void:
	for child in row.get_children():
		row.remove_child(child)
		child.queue_free()
	for id in ids:
		var icon := TextureRect.new()
		icon.texture = DATA.find(id).texture
		icon.custom_minimum_size = Vector2(64, 64)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.tooltip_text = DATA.find(id).display_name
		row.add_child(icon)

static func icon_row(parent: Node, rect: Rect2) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	place(row, parent, rect)
	return row

