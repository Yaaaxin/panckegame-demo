extends Panel
const UI = preload("res://scripts/ui/pixel_ui.gd")
const DATA = preload("res://scripts/systems/ingredients.gd")
var current_order: Array[String] = []
var customer_number := 0
var title: Label
var description: Label
var row: HBoxContainer

func _ready() -> void:
	title = UI.label_at(self, "", Rect2(0, 4, 800, 30), 22)
	row = UI.icon_row(self, Rect2(20, 40, 760, 64))
	description = UI.label_at(self, "", Rect2(0, 106, 800, 30), 18)

func next_order() -> void:
	var pool: Array[String] = ["egg", "meat", "vegetable", "sauce", "cheese"]
	pool.shuffle()
	current_order.assign(pool.slice(0, randi_range(3, 4)))
	# Three out of five always include at least one foldable topping.
	customer_number += 1
	show_order()

func show_order() -> void:
	title.text = "当前顾客订单  /  第 %d 位顾客" % customer_number
	var names := PackedStringArray()
	for id in current_order:
		names.append(DATA.find(id).display_name)
	description.text = "订单：" + " + ".join(names)
	UI.icons(row, current_order)

func matches(dish: Array[String]) -> bool:
	var expected := current_order.duplicate()
	var actual := dish.duplicate()
	expected.sort()
	actual.sort()
	return actual == expected
