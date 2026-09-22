extends RefCounted
## Compact tabletop drawing. Kitchen owns all preparation state and timers.
const Kitchen = preload("res://scripts/systems/snack_kitchen.gd")
const Art = preload("res://scripts/ui/food_art.gd")
const Style = preload("res://scripts/ui/stall_style.gd")

static func draw(g: Control) -> void:
	g.rounded(g.BOARD, Color("#b7824e"), 4, Color("#67462d"))
	g.rounded(g.BOARD.grow(-8), Color("#d9b079"), 2)
	g.centered("煎饼 · 饼皮 → 肉 → 菜 → 向右卷", Rect2(g.BOARD.position, Vector2(g.BOARD.size.x, 26)), 17)
	if g.kitchen.pancake != Kitchen.Pancake.EMPTY:
		g.draw_food("pancake" if g.kitchen.pancake == Kitchen.Pancake.ROLLED else "flat", g.BOARD.get_center() + Vector2(0, 12), 1.0)
	else:
		g.centered("拖入饼皮", g.BOARD, 21)
	g.rounded(g.PREP, Color("#d4a16a"), 4, Color("#755134"))
	g.centered("串签区", Rect2(g.PREP.position, Vector2(g.PREP.size.x, 25)), 18)
	if not g.kitchen.sausage_prep.is_empty():
		g.draw_food(g.kitchen.sausage_prep, g.PREP.get_center() + Vector2(0, 8), 1.0)
	else:
		g.centered("取肠 → 插签", g.PREP, 18)
	# A small pixel pan with a handle, separate from the pancake board.
	g.draw_rect(Rect2(g.EGG_PAN.position + Vector2(g.EGG_PAN.size.x - 20, 55), Vector2(52, 24)), Color("#513e32"))
	g.rounded(g.EGG_PAN, Color("#343b40"), 6, Color("#a8afb0"))
	g.rounded(g.EGG_PAN.grow(-10), Color("#252a2d"), 4, Color("#171b1e"))
	if g.kitchen.egg != Kitchen.Egg.EMPTY:
		Art.icon(g, "fried_egg", g.EGG_PAN.get_center() - Vector2(0, 9), 3)
		progress(g, Rect2(g.EGG_PAN.position + Vector2(12, 110), Vector2(156, 22)), g.kitchen.egg_elapsed, Kitchen.EGG_SECONDS)
	else:
		g.centered("鸡蛋 → 小煎锅", g.EGG_PAN, 18, Style.CREAM)
	g.centered("煎蛋 · 6 秒", Rect2(g.EGG_PAN.position - Vector2(0, 26), Vector2(g.EGG_PAN.size.x, 24)), 18, Style.CREAM)
	# Three readable, independent grill bays; no opaque equipment atlas backdrop.
	g.rounded(g.GRILL, Color("#636c70"), 4, Color("#c9d1ce"))
	for slot in 3:
		var region: Rect2 = g.grill_slot_rect(slot)
		g.rounded(region, Color("#303a40"), 2, Color("#9da8a9"))
		for bar in 5:
			g.draw_rect(Rect2(region.position + Vector2(6, 12 + bar * 20), Vector2(region.size.x - 12, 4)), Color("#879496"))
		if g.kitchen.grill[slot] >= 0:
			g.draw_food("sausage" if g.kitchen.cooked(slot) else "skewered", region.get_center() - Vector2(0, 9), 0.7)
			progress(g, Rect2(region.position + Vector2(2, 113), Vector2(region.size.x - 4, 21)), g.kitchen.grill[slot], Kitchen.COOK_SECONDS)
		else:
			g.centered("空位 %d" % (slot + 1), Rect2(region.position + Vector2(0, 111), Vector2(region.size.x, 25)), 16, Style.CREAM)
		if g.dragging == "prepared" and g.kitchen.sausage_prep == "skewered" and g.kitchen.grill[slot] < 0:
			highlight(g, region)
	g.centered("烤肠 · 三个独立烤位 · 10 秒", Rect2(g.GRILL.position - Vector2(0, 27), Vector2(g.GRILL.size.x, 25)), 18, Style.CREAM)
	var titles := {"skin": "饼皮", "meat": "肉", "vegetable": "蔬菜", "skewer": "竹签", "raw": "生烤肠", "egg": "鸡蛋"}
	for ingredient in g.SOURCES:
		var rect: Rect2 = g.SOURCES[ingredient]
		g.rounded(rect, Color("#694c31bb"), 3, Color("#bd925d"))
		g.draw_food(g.item_visual(ingredient), rect.get_center() - Vector2(0, 12), 0.7)
		g.centered(titles[ingredient], Rect2(rect.position + Vector2(0, rect.size.y - 28), Vector2(rect.size.x, 26)), 19, Style.CREAM)
	if g.dragging in ["skin", "meat", "vegetable"]:
		highlight(g, g.BOARD)
	if g.dragging in ["raw", "skewer"]:
		highlight(g, g.PREP)
	if g.dragging == "egg" and g.kitchen.egg == Kitchen.Egg.EMPTY:
		highlight(g, g.EGG_PAN)
	Art.menu(g, Vector2(44, 570), g.chinese_font)

static func progress(g: Control, rect: Rect2, elapsed: float, duration: float) -> void:
	g.rounded(rect, Color("#282a29"), 1)
	var fill := rect.grow(-2)
	fill.size.x *= clampf(elapsed / duration, 0, 1)
	g.rounded(fill, Style.GREEN if elapsed >= duration else Color("#bd833b"), 1)
	g.centered("可交付" if elapsed >= duration else "%d 秒" % ceili(duration - elapsed), rect, 15, Color.WHITE)

static func highlight(g: Control, rect: Rect2) -> void:
	g.rounded(rect, Color(1, 0.85, 0.3, 0.10), 3, Style.GOLD)
