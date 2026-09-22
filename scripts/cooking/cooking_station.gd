extends Panel
signal dish_delivered(recipe: Array[String])
signal dish_burned
const UI = preload("res://scripts/ui/pixel_ui.gd")
const DATA = preload("res://scripts/systems/ingredients.gd")
const DRAG_ITEM = preload("res://scenes/cooking/drag_item.tscn")
const PANCAKE = preload("res://scripts/cooking/pancake.gd")
@onready var pancake = $Pan/Pancake
@onready var spatula = $Tools/Spatula
var sources: Array[Control] = []
var hint: Label
var progress_bar: ProgressBar
var fold_button: Button
var customer_area: Panel
var trash_area: Panel
var ghost: Panel
var drag_id := ""
var last_point := Vector2.ZERO
var sauce_distance := 0.0
var locked := false

func _ready() -> void:
	UI.label_at(self, "配料区 · 按住拖动", Rect2(16, 8, 400, 38), 24)
	UI.label_at(self, "煎锅", Rect2(474, 0, 268, 32), 24)
	UI.label_at(self, "工具区", Rect2(912, 8, 280, 38), 24)
	var ids := ["egg", "meat", "vegetable", "sauce", "cheese"]
	for index in ids.size():
		var item: Dictionary = DATA.find(ids[index])
		var source := DRAG_ITEM.instantiate() as Control
		UI.place(source, $Ingredients, Rect2(24 + (index % 2) * 190, 64 + floori(index / 2.0) * 104, 176, 84))
		source.configure(item.id, item.display_name, item.texture)
		sources.append(source)
	var batter := DRAG_ITEM.instantiate() as Control
	UI.place(batter, $Ingredients, Rect2(506, 334, 204, 72))
	var batter_data: Dictionary = DATA.find("batter")
	batter.configure("batter", "面糊盆", batter_data.texture)
	sources.append(batter)
	sources.append(spatula)
	fold_button = UI.button_at($Tools, "折叠煎饼", Rect2(928, 174, 240, 58))
	fold_button.pressed.connect(func():
		if not locked:
			pancake.fold()
	)
	trash_area = UI.panel_at(self, Rect2(928, 260, 240, 112))
	UI.label_at(trash_area, "垃圾桶\n拖入丢弃 / 重做", Rect2(4, 4, 232, 104), 22)
	customer_area = UI.panel_at(self, Rect2(828, -150, 380, 136))
	UI.label_at(customer_area, "顾客 / 交给顾客\n把折好的煎饼拖到这里", Rect2(8, 8, 364, 120), 22)
	progress_bar = ProgressBar.new()
	progress_bar.show_percentage = false
	UI.place(progress_bar, self, Rect2(476, 314, 264, 12))
	hint = UI.label_at(self, "", Rect2(0, 420, 1216, 32), 20)
	pancake.changed.connect(refresh)
	pancake.burned.connect(func():
		cancel_drag()
		dish_burned.emit()
	)
	refresh()

func _input(event: InputEvent) -> void:
	if locked:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin_drag(event.position)
		elif not drag_id.is_empty():
			_end_drag(event.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and not drag_id.is_empty():
		_move_drag(event.position)
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		cancel_drag()

func _begin_drag(point: Vector2) -> void:
	if not drag_id.is_empty():
		return
	for source in sources:
		if source.get_global_rect().has_point(point):
			drag_id = source.item_id
			_make_ghost(source.caption, source.item_texture)
			break
	if drag_id.is_empty() and pancake.state not in [PANCAKE.CookingState.EMPTY, PANCAKE.CookingState.FINISHED] and pancake.contains_point(point):
		drag_id = "pancake"
		_make_ghost("煎饼", null)
	if drag_id.is_empty():
		return
	last_point = point
	sauce_distance = 0.0
	_position_ghost(point)
	get_viewport().set_input_as_handled()

func _move_drag(point: Vector2) -> void:
	_position_ghost(point)
	var distance := minf(last_point.distance_to(point), 60.0)
	# Both endpoints must be inside: moving outside cannot farm progress.
	if pancake.contains_point(last_point) and pancake.contains_point(point):
		if drag_id == "pancake":
			pancake.spread(distance)
		elif drag_id == "sauce" and pancake.state == PANCAKE.CookingState.READY_FOR_TOPPINGS and not pancake.has_sauce:
			sauce_distance = minf(sauce_distance + distance, PANCAKE.SAUCE_DISTANCE)
	last_point = point
	refresh()

func _end_drag(point: Vector2) -> void:
	var id := drag_id
	var brush_distance := sauce_distance
	cancel_drag()
	if id == "pancake":
		if trash_area.get_global_rect().has_point(point):
			pancake.reset()
		elif customer_area.get_global_rect().has_point(point) and pancake.finish():
			dish_delivered.emit(pancake.recipe())
	elif pancake.contains_point(point):
		match id:
			"batter": pancake.add_batter()
			"egg": pancake.add_egg()
			"spatula": pancake.flip()
			"sauce": pancake.apply_sauce(brush_distance)
			_: pancake.add_topping(id)
	refresh()

func _make_ghost(title: String, texture: Texture2D) -> void:
	ghost = Panel.new()
	ghost.size = Vector2(100, 72)
	ghost.z_index = 100
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ghost)
	if texture:
		var image := TextureRect.new()
		image.texture = texture
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.place(image, ghost, Rect2(18, 4, 64, 64))
	else:
		var label := UI.label_at(ghost, title, Rect2(0, 0, 100, 72), 22)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _position_ghost(point: Vector2) -> void:
	if ghost:
		ghost.position = point - global_position + Vector2(16, 16)
		ghost.visible = not (drag_id == "pancake" and pancake.state == PANCAKE.CookingState.BATTER and pancake.contains_point(point))

func cancel_drag() -> void:
	drag_id = ""
	sauce_distance = 0.0
	if is_instance_valid(ghost):
		ghost.queue_free()
	ghost = null
	if is_instance_valid(hint):
		refresh()

func refresh() -> void:
	hint.text = pancake.prompt(sauce_distance if drag_id == "sauce" else -1.0)
	progress_bar.value = pancake.progress() * 100.0
	if drag_id == "sauce" and pancake.state == PANCAKE.CookingState.READY_FOR_TOPPINGS and not pancake.has_sauce:
		progress_bar.value = sauce_distance / PANCAKE.SAUCE_DISTANCE * 100.0
	fold_button.disabled = locked or pancake.state != PANCAKE.CookingState.READY_FOR_TOPPINGS or pancake.toppings.is_empty()

func set_locked(value: bool) -> void:
	locked = value
	if value:
		cancel_drag()
	refresh()

func reset_station() -> void:
	cancel_drag()
	pancake.reset()
	set_locked(false)
