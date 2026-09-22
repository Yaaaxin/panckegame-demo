extends Panel
signal submit_requested
const UI = preload("res://scripts/ui/pixel_ui.gd")
const DATA = preload("res://scripts/systems/ingredients.gd")
const INGREDIENT_BUTTON = preload("res://scenes/cooking/ingredient_button.tscn")
var current_dish: Array[String] = []
var ingredient_buttons: Array[Button] = []
var row: HBoxContainer
var hint: Label
var clear_button: Button
var submit_button: Button
var locked := false

func _ready() -> void:
	UI.label_at(self, "料理台", Rect2(0, 8, 1120, 38), 28)
	row = UI.icon_row(self, Rect2(40, 60, 1040, 64))
	hint = UI.label_at(self, "点击下方食材，组合顾客需要的料理", Rect2(0, 132, 1120, 36), 18)
	for index in DATA.ITEMS.size():
		var button := INGREDIENT_BUTTON.instantiate() as Button
		UI.place(button, self, Rect2(56 + index * 172, 188, 148, 116))
		button.configure(DATA.ITEMS[index])
		button.ingredient_selected.connect(add_ingredient)
		ingredient_buttons.append(button)
	clear_button = UI.button_at(self, "清空", Rect2(240, 326, 240, 56))
	submit_button = UI.button_at(self, "提交订单", Rect2(640, 326, 240, 56))
	clear_button.pressed.connect(clear_dish)
	submit_button.pressed.connect(func(): submit_requested.emit())

func add_ingredient(id: String) -> void:
	if locked or current_dish.size() >= 6:
		return
	current_dish.append(id)
	refresh()

func clear_dish() -> void:
	if locked:
		return
	current_dish.clear()
	refresh()

func refresh() -> void:
	UI.icons(row, current_dish)
	hint.text = "已加入 %d / 6 份食材 · 顺序不限，重复食材也计入核对" % current_dish.size()
	if current_dish.is_empty():
		hint.text = "点击下方食材，组合顾客需要的料理"
	for button in ingredient_buttons:
		button.disabled = locked or current_dish.size() >= 6

func set_locked(value: bool) -> void:
	locked = value
	clear_button.disabled = value
	submit_button.disabled = value
	refresh()

