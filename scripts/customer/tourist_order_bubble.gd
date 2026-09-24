extends Node2D
const Art = preload("res://scripts/ui/food_art.gd")
const Style = preload("res://scripts/ui/stall_style.gd")
var customer: Dictionary
var chinese_font := Style.font()

func remaining_total() -> int:
	var total := 0
	for quantity in customer.order.values():
		total += int(quantity)
	return total

func _draw() -> void:
	if customer.is_empty():
		return
	var foods: Array[String] = []
	for food in Art.PRICES:
		if customer.order.get(food, 0) > 0:
			foods.append(food)
	var bulk: bool = bool(customer.get("special", false))
	var height := 100 if bulk else 76
	draw_style_box(Style.box(Style.CREAM, 3, Style.GOLD if bulk else Color("#986334")), Rect2(-112, -height, 224, height))
	draw_rect(Rect2(-6, 0, 12, 9), Style.CREAM)
	for index in foods.size():
		var food: String = foods[index]
		var px := -(foods.size() - 1) * 35 + index * 70
		Art.icon(self, food, Vector2(px, -height + 28), 2)
		var quantity := "×%d" % customer.order[food]
		draw_string(chinese_font, Vector2(px - 20, -height + 65), quantity, HORIZONTAL_ALIGNMENT_CENTER, 40, 17, Style.INK)
	if bulk:
		draw_string(chinese_font, Vector2(-105, -10), "总计：%d" % remaining_total(), HORIZONTAL_ALIGNMENT_CENTER, 210, 18, Style.GREEN)
