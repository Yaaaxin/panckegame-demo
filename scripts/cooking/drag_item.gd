extends Panel
## A reusable source card. CookingStation owns capture/release and the drag preview.
const UI = preload("res://scripts/ui/pixel_ui.gd")
var item_id := ""
var item_texture: Texture2D
var caption := ""

func configure(id: String, title: String, texture: Texture2D = null) -> void:
	item_id = id
	item_texture = texture
	caption = title
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if texture:
		var image := TextureRect.new()
		image.texture = texture
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.place(image, self, Rect2(8, 10, 48, 48))
	var label := UI.label_at(self, title, Rect2(60 if texture else 4, 4, size.x - (64 if texture else 8), size.y - 8), 20)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
