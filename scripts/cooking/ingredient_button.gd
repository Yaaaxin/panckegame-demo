extends Button
signal ingredient_selected(id: String)
var ingredient_id := ""
var food_icon: TextureRect
var animation: Tween

func configure(item: Dictionary) -> void:
	ingredient_id = item.id
	tooltip_text = item.display_name
	food_icon = TextureRect.new()
	food_icon.texture = item.texture
	food_icon.position = Vector2(42, 10)
	food_icon.size = Vector2(64, 64)
	food_icon.pivot_offset = Vector2(32, 32)
	food_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	food_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	food_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	food_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(food_icon)
	var caption := Label.new()
	caption.text = item.display_name
	caption.position = Vector2(0, 78)
	caption.size = Vector2(148, 28)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caption)
	pressed.connect(_select)

func _select() -> void:
	if disabled:
		return
	ingredient_selected.emit(ingredient_id)
	if animation:
		animation.kill()
	# Integer-sized pulse: 16px art at 5x, then returns to 4x.
	food_icon.scale = Vector2(1.25, 1.25)
	animation = create_tween()
	animation.tween_interval(0.10)
	animation.tween_callback(func(): food_icon.scale = Vector2.ONE)

