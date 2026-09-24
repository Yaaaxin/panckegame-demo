extends Control
const Style = preload("res://scripts/ui/stall_style.gd")
const Travel = preload("res://scripts/systems/travel_map.gd")
const PAPER := Color("#f7edce")
const SEA := Color("#dae8df")
const INK := Color("#443d30")
const Art = preload("res://scripts/ui/food_art.gd")
var chinese_font := Style.font()
var coins := 0
var served := 0
var selected := ""
var notice := "先在黑龙江营业，赚到路费后，沿地图上的连线出发。"
var outlines: Array[PackedVector2Array] = []
var region_buttons: Dictionary = {}
var action_button: Button
var stay_button: Button
var upgrade_button: Button
var menu_button: Button
var moving := false
var move_from := ""
var move_to := ""
var move_progress := 0.0
var elapsed := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	Travel.ensure(get_tree())
	selected = Travel.current(get_tree())
	coins = int(get_tree().get_meta("coins", 0))
	served = int(get_tree().get_meta("served", 0))
	_load_outline()
	for region in Travel.REGIONS:
		var button := Button.new()
		button.name = "Region_" + region
		var hit_area := Rect2(point(region) - Vector2(45, 45), Vector2(90, 90)).merge(region_label_rect(region))
		button.position = hit_area.position
		button.size = hit_area.size
		button.flat = true
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal", "hover", "pressed", "focus"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.tooltip_text = "查看" + str(Travel.REGIONS[region].name) + "的路线"
		button.pressed.connect(select_region.bind(region))
		add_child(button)
		region_buttons[region] = button
	action_button = Style.button(self, "", Rect2(1160, 704, 290, 66), activate_selected)
	action_button.name = "TravelOrOpen"
	stay_button = Style.button(self, "", Rect2(1160, 782, 290, 48), start_business)
	stay_button.name = "OpenCurrent"
	stay_button.add_theme_font_size_override("font_size", 18)
	upgrade_button = Style.button(self, "升级设备 · 占位", Rect2(1148, 872, 158, 48), func(): show_notice("升级设备暂为占位，先把小摊开遍五地吧。"))
	upgrade_button.name = "UpgradePlaceholder"
	menu_button = Style.button(self, "增加菜品 · 占位", Rect2(1317, 872, 158, 48), func(): show_notice("增加菜品暂为占位，目前经营煎饼、烤肠、煎蛋。"))
	menu_button.name = "MenuPlaceholder"
	upgrade_button.add_theme_font_size_override("font_size", 17)
	menu_button.add_theme_font_size_override("font_size", 17)
	for button in [action_button, stay_button]:
		button.add_theme_stylebox_override("disabled", Style.box(Color("#b6b4a1"), 14, Color("#969987")))
		button.add_theme_color_override("font_disabled_color", Color("#f8f2e2"))
	_refresh()

func _load_outline() -> void:
	var document: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/map/china_outline.json"))
	for geometry in document.geometries:
		var polygons: Array = geometry.coordinates if geometry.type == "MultiPolygon" else [geometry.coordinates]
		for polygon in polygons:
			var outline := PackedVector2Array()
			for coordinate in polygon[0]:
				outline.append(project(Vector2(float(coordinate[0]), float(coordinate[1]))))
			outlines.append(outline)

func project(coordinate: Vector2) -> Vector2:
	return Vector2(92 + (coordinate.x - 73) * 15.2, 206 + (54 - coordinate.y) * 17.6)

func point(region: String) -> Vector2:
	return project(Travel.REGIONS[region].coordinates)

func region_label_rect(region: String) -> Rect2:
	var offset := Vector2(-65, 36)
	if region == "shanghai":
		offset = Vector2(45, 17)
	elif region == "sichuan":
		offset = Vector2(-146, 35)
	elif region == "guangdong":
		offset = Vector2(45, 36)
	return Rect2(point(region) + offset, Vector2(130, 52))

func _process(delta: float) -> void:
	elapsed += delta
	if moving:
		move_progress = minf(1.0, move_progress + delta / 1.15)
		if move_progress >= 1:
			moving = false
			show_notice("抵达%s！路费已支付，现在可以在这里营业。" % Travel.REGIONS[selected].name)
			_refresh()
	queue_redraw()

func select_region(region: String) -> void:
	if moving:
		return
	selected = region
	notice = ""
	_refresh()

func show_notice(message: String) -> void:
	notice = message
	queue_redraw()

func activate_selected() -> void:
	if moving:
		return
	var origin := Travel.current(get_tree())
	if selected == origin:
		start_business()
		return
	var result := Travel.travel(get_tree(), selected)
	if not result.ok:
		show_notice(result.message)
		_refresh()
		return
	coins = int(get_tree().get_meta("coins"))
	moving = true
	move_from = origin
	move_to = selected
	move_progress = 0
	show_notice("小摊出发啦 · %s → %s · 路费 %d 元" % [Travel.REGIONS[origin].name, Travel.REGIONS[selected].name, result.cost])
	_refresh()

func start_business() -> void:
	if not moving:
		get_tree().change_scene_to_file("res://scenes/game/game.tscn")

func _refresh() -> void:
	var current := Travel.current(get_tree())
	var route := Travel.route_between(current, selected)
	for button in region_buttons.values():
		button.disabled = moving
	stay_button.text = "留在%s营业" % Travel.REGIONS[current].name
	stay_button.visible = selected != current and not moving
	stay_button.disabled = moving
	if moving:
		action_button.text = "正在前往" + str(Travel.REGIONS[selected].name)
		action_button.disabled = true
	elif selected == current:
		action_button.text = "在%s开摊  →" % Travel.REGIONS[current].name
		action_button.disabled = false
	elif route.is_empty():
		action_button.text = "需沿路线中转"
		action_button.disabled = true
	elif coins < int(route.cost):
		action_button.text = "路费还差 %d 元" % (int(route.cost) - coins)
		action_button.disabled = true
	else:
		action_button.text = "前往%s · %d 元" % [Travel.REGIONS[selected].name, route.cost]
		action_button.disabled = false
	queue_redraw()

func box(rect: Rect2, color: Color, radius: int = 18, border: Color = Color.TRANSPARENT) -> void:
	draw_style_box(Style.box(color, radius, border), rect)

func text_at(value: String, position_value: Vector2, font_size: int = 22, color: Color = INK) -> void:
	draw_string(chinese_font, position_value, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func center(value: String, rect: Rect2, font_size: int = 20, color: Color = INK) -> void:
	var width := chinese_font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	text_at(value, Vector2(rect.get_center().x - width / 2, rect.position.y + (rect.size.y + font_size) / 2 - 3), font_size, color)

func route_point(route: Dictionary, progress: float) -> Vector2:
	var a := point(route.a)
	var b := point(route.b)
	var control := (a + b) / 2 + (b - a).normalized().orthogonal() * float(route.bend)
	return (1 - progress) * (1 - progress) * a + 2 * (1 - progress) * progress * control + progress * progress * b

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1536, 1024), Color("#efe1bd"))
	# Fine paper grain is deterministic, so it does not flicker.
	for speck in 380:
		var x := fmod(float(speck * 137), 1536)
		var y := fmod(float(speck * 233), 1024)
		draw_circle(Vector2(x, y), 1.0, Color(0.43, 0.31, 0.15, 0.07))
	box(Rect2(28, 22, 1480, 980), Color.TRANSPARENT, 22, Color("#b89c69"))
	text_at("景区小食铺", Vector2(64, 81), 40)
	text_at("小 食 游 中 国", Vector2(67, 122), 23, Color("#8c7856"))
	box(Rect2(1080, 50, 389, 65), Color("#faf2db"), 17, Color("#c6ae80"))
	draw_circle(Vector2(1115, 81), 17, Color("#e4b55e"))
	center("¥", Rect2(1097, 61, 36, 40), 21, Color("#856135"))
	text_at("%d 元" % coins, Vector2(1144, 91), 29)
	text_at("接待 %d 位" % served, Vector2(1310, 90), 21)
	var visited: Array = get_tree().get_meta("visited_regions", [])
	text_at("固定路线 · 自由经营 · 已到访 %d / 5" % visited.size(), Vector2(520, 94), 22, Color("#7f755a"))
	box(Rect2(58, 155, 1035, 765), Color("#c5b486"), 27)
	box(Rect2(53, 149, 1035, 765), SEA, 25, Color("#b39c71"))
	_draw_map()
	_draw_journal()
	box(Rect2(61, 938, 1411, 43), Color("#fcf4dc"), 12, Color("#cbb38a"))
	var message := notice
	if message.is_empty():
		message = "选一个地点查看路线。沿实线旅行，花费金币；在当前地点开摊，赚取下一程路费。"
	center(message, Rect2(72, 938, 1389, 43), 20, Color("#746245"))

func _draw_map() -> void:
	for outline in outlines:
		var shadow := PackedVector2Array()
		for vertex in outline:
			shadow.append(vertex + Vector2(1, 7))
		draw_colored_polygon(shadow, Color("#a9b8a0"))
		draw_colored_polygon(outline, Color("#ece4bc"))
		draw_polyline(outline, Color("#a3a27f"), 2.0, true)
	# A few map ornaments; geographic contours remain unobscured.
	for decoration in [Vector2(290, 557), Vector2(343, 590), Vector2(412, 562), Vector2(378, 670)]:
		_mountains(decoration, Color("#c3c397"), 0.65)
	text_at("西 行", Vector2(198, 503), 24, Color("#b3a67f"))
	text_at("山 海 之 间", Vector2(601, 403), 23, Color("#b3a67f"))
	text_at("东 海", Vector2(929, 696), 23, Color("#9fb8ad"))
	text_at("南 海", Vector2(725, 887), 23, Color("#9fb8ad"))
	_draw_compass(Vector2(136, 250))
	for route in Travel.ROUTES:
		_draw_route(route)
	for region in Travel.REGIONS:
		_draw_region(region)
	var current := Travel.current(get_tree())
	if moving:
		var route := Travel.route_between(move_from, move_to)
		var progress := move_progress if route.a == move_from else 1.0 - move_progress
		_draw_cart(route_point(route, progress) - Vector2(0, 20))
	else:
		_draw_cart(point(current) - Vector2(0, 62))
	box(Rect2(76, 835, 410, 58), Color("#f7edce"), 13, Color("#c6b58a"))
	draw_circle(Vector2(99, 860), 8, Style.GREEN)
	text_at("当前位置", Vector2(117, 868), 18)
	draw_circle(Vector2(239, 860), 8, Color("#c7964b"))
	text_at("可直达", Vector2(257, 868), 18)
	draw_circle(Vector2(359, 860), 8, Color("#9b9b87"))
	text_at("需中转", Vector2(377, 868), 18)
	text_at("连线数字为路费 / 元", Vector2(509, 877), 16, Color("#7f9384"))
	text_at("旅行路线示意", Vector2(882, 885), 17, Color("#7f9384"))

func _draw_route(route: Dictionary) -> void:
	var current := Travel.current(get_tree())
	var active: bool = route.a == current or route.b == current
	var line_color := Color("#ba8b43") if active else Color("#b8b498")
	var line := PackedVector2Array()
	for step in 41:
		line.append(route_point(route, step / 40.0))
	draw_polyline(line, Color("#f7efda"), 8, true)
	draw_polyline(line, line_color, 3.0 if active else 2.0, true)
	for dot in 6:
		draw_circle(route_point(route, (dot + 1) / 7.0), 3.3, line_color)
	var label_point := route_point(route, 0.5)
	box(Rect2(label_point - Vector2(27, 15), Vector2(54, 30)), Color("#fff5d9"), 10, line_color)
	center(str(route.cost), Rect2(label_point - Vector2(27, 15), Vector2(54, 30)), 19, Color("#866438") if active else Color("#939079"))

func _draw_region(region: String) -> void:
	var location := point(region)
	var current := Travel.current(get_tree())
	var is_current := region == current
	var reachable := not Travel.route_between(current, region).is_empty()
	var visited: Array = get_tree().get_meta("visited_regions", [])
	var accent := Style.GREEN if is_current else Color("#b78944") if reachable else Color("#9a9a86")
	if region == selected:
		draw_circle(location, 44 + sin(elapsed * 3) * 2, Color(accent, 0.17))
		draw_arc(location, 44, 0, TAU, 64, accent, 2, true)
	draw_circle(location + Vector2(0, 4), 31, Color("#afa484"))
	draw_circle(location, 31, Color("#fff4d4"))
	draw_arc(location, 31, 0, TAU, 64, accent, 3.0, true)
	draw_circle(location, 10, accent)
	if region in visited:
		draw_polyline(PackedVector2Array([location + Vector2(-7, 0), location + Vector2(-2, 5), location + Vector2(8, -6)]), Color("#fff7db"), 2.6, true)
	var label_rect := region_label_rect(region)
	box(label_rect, Color("#faf0d3"), 11, Color(accent, 0.5))
	center(str(Travel.REGIONS[region].name), Rect2(label_rect.position + Vector2(0, 1), Vector2(130, 27)), 24, INK)
	var caption := "当前驻地" if is_current else "可以直达" if reachable else "已到访 · 中转" if region in visited else "需要中转"
	center(caption, Rect2(label_rect.position + Vector2(0, 30), Vector2(130, 20)), 13, accent)

func _draw_journal() -> void:
	var region: Dictionary = Travel.REGIONS[selected]
	var current := Travel.current(get_tree())
	box(Rect2(1120, 157, 368, 697), Color("#c6b088"), 22)
	box(Rect2(1114, 149, 368, 697), PAPER, 22, Color("#baa171"))
	text_at("小摊旅行手记", Vector2(1144, 190), 19, Color("#8f7a55"))
	draw_line(Vector2(1143, 206), Vector2(1450, 206), Color("#d2bc92"), 1)
	_draw_vignette(Rect2(1140, 226, 316, 164), region)
	text_at(str(region.name), Vector2(1144, 438), 37)
	var status := "当前驻地" if selected == current else "下一站候选" if not Travel.route_between(current, selected).is_empty() else "远方的目的地"
	text_at(status, Vector2(1146, 470), 18, region.color)
	text_at(str(region.subtitle), Vector2(1144, 508), 18, Color("#7d6b4c"))
	var lines: PackedStringArray = str(region.description).split("\n")
	for index in lines.size():
		text_at(lines[index], Vector2(1144, 543 + index * 29), 18, Color("#8c7a5b"))
	draw_line(Vector2(1143, 591), Vector2(1450, 591), Color("#d2bc92"), 1)
	if selected == current:
		var index := 0
		for food in Art.NAMES:
			var icon_point := Vector2(1162 + index * 103, 617)
			Art.icon(self, food, icon_point, 1)
			text_at(Art.NAMES[food], icon_point + Vector2(20, 6), 17)
			index += 1
		text_at("营业不收路费，赚够了再出发", Vector2(1145, 657), 17, Color("#8c7a5b"))
	else:
		var route := Travel.route_between(current, selected)
		if not route.is_empty():
			text_at("从%s出发 · 路费 %d 元" % [Travel.REGIONS[current].name, route.cost], Vector2(1145, 623), 20)
			text_at("余额 %d 元 · %s" % [coins, "可以出发" if coins >= int(route.cost) else "先营业攒路费"], Vector2(1145, 657), 18, Style.GREEN if coins >= int(route.cost) else Color("#b16b4e"))
		else:
			var path := Travel.path_between(current, selected)
			text_at("没有直达路线，需要中转", Vector2(1145, 623), 19)
			if path.size() > 1:
				text_at("下一站先去：" + str(Travel.REGIONS[path[1]].name), Vector2(1145, 657), 19, Color("#ac7f40"))

func _draw_compass(origin: Vector2) -> void:
	draw_circle(origin, 36, Color("#eaf0df"))
	draw_arc(origin, 34, 0, TAU, 64, Color("#9fab91"), 1.5, true)
	draw_colored_polygon(PackedVector2Array([origin + Vector2(0, -27), origin + Vector2(9, 10), origin, origin + Vector2(-9, 10)]), Color("#af7756"))
	draw_colored_polygon(PackedVector2Array([origin + Vector2(0, 27), origin + Vector2(9, -10), origin, origin + Vector2(-9, -10)]), Color("#9fb09c"))
	center("北", Rect2(origin + Vector2(-20, -66), Vector2(40, 30)), 18, Color("#8b9177"))

func _mountains(origin: Vector2, color: Color, factor: float = 1) -> void:
	draw_set_transform(origin, 0, Vector2.ONE * factor)
	draw_colored_polygon(PackedVector2Array([Vector2(-58, 20), Vector2(-14, -34), Vector2(30, 20)]), color)
	draw_colored_polygon(PackedVector2Array([Vector2(-10, 20), Vector2(33, -19), Vector2(68, 20)]), color.darkened(0.07))
	draw_polyline(PackedVector2Array([Vector2(-29, -16), Vector2(-14, -34), Vector2(0, -15)]), Color("#f3edcd"), 3, true)
	draw_set_transform(Vector2.ZERO)

func _draw_cart(origin: Vector2) -> void:
	draw_set_transform(origin, 0, Vector2.ONE)
	draw_circle(Vector2(-17, 22), 7, Color("#65563d"))
	draw_circle(Vector2(18, 22), 7, Color("#65563d"))
	box(Rect2(-32, -3, 64, 24), Color("#c79a53"), 5, Color("#795d3c"))
	draw_line(Vector2(-26, -30), Vector2(-26, 0), Color("#7c6547"), 3)
	draw_line(Vector2(26, -30), Vector2(26, 0), Color("#7c6547"), 3)
	box(Rect2(-38, -38, 76, 18), Color("#ad5743"), 5, Color("#7b4b35"))
	for stripe in 4:
		draw_rect(Rect2(-31 + stripe * 19, -37, 9, 16), Color("#f8e2ad"))
	draw_set_transform(Vector2.ZERO)

func _draw_vignette(rect: Rect2, region: Dictionary) -> void:
	box(rect, Color(region.color).lightened(0.73), 15)
	draw_set_transform(rect.position, 0, Vector2.ONE)
	draw_circle(Vector2(255, 37), 19, Color("#f5d389"))
	var base := Color(region.color)
	match str(region.icon):
		"snow":
			for tree_x in [35, 69, 243, 280]:
				draw_colored_polygon(PackedVector2Array([Vector2(tree_x - 18, 129), Vector2(tree_x, 74), Vector2(tree_x + 18, 129)]), base)
				draw_line(Vector2(tree_x, 129), Vector2(tree_x, 143), base.darkened(0.2), 5)
			for tower in 3:
				var px := 100 + tower * 38
				draw_rect(Rect2(px, 68 + tower % 2 * 18, 26, 70), base.lightened(0.2))
				draw_colored_polygon(PackedVector2Array([Vector2(px - 7, 69 + tower % 2 * 18), Vector2(px + 13, 44 + tower % 2 * 18), Vector2(px + 33, 69 + tower % 2 * 18)]), base)
		"city":
			for tower in 7:
				var height := 35 + (tower * 31) % 65
				draw_rect(Rect2(38 + tower * 34, 136 - height, 24, height), base)
			draw_line(Vector2(202, 17), Vector2(202, 144), base.darkened(0.2), 5)
			draw_circle(Vector2(202, 64), 15, base.darkened(0.05))
			draw_circle(Vector2(202, 103), 10, base.darkened(0.05))
		"bamboo":
			for stem in 5:
				var px := 53 + stem * 51
				draw_line(Vector2(px, 142), Vector2(px + 6, 40 + stem % 3 * 14), base, 8, true)
				for branch in 3:
					var y := 63 + branch * 26
					draw_line(Vector2(px, y), Vector2(px + 30, y - 16), base, 5, true)
					draw_line(Vector2(px, y + 14), Vector2(px - 22, y - 3), base, 4, true)
		"mountain":
			draw_colored_polygon(PackedVector2Array([Vector2(15, 136), Vector2(94, 33), Vector2(181, 136)]), base.lightened(0.05))
			draw_colored_polygon(PackedVector2Array([Vector2(120, 136), Vector2(206, 56), Vector2(300, 136)]), base.darkened(0.09))
			draw_colored_polygon(PackedVector2Array([Vector2(69, 65), Vector2(94, 33), Vector2(124, 69), Vector2(95, 61)]), Color("#fff1d4"))
		"roof":
			for house in 3:
				var px := 32 + house * 89
				draw_rect(Rect2(px + 10, 86, 67, 52), base.lightened(0.15))
				draw_colored_polygon(PackedVector2Array([Vector2(px, 89), Vector2(px + 44, 57), Vector2(px + 89, 89)]), base.darkened(0.23))
				draw_arc(Vector2(px + 44, 132), 14, PI, TAU, 20, Color("#f7edce"), 6, true)
	draw_line(Vector2(18, 143), Vector2(298, 143), base.darkened(0.05), 3, true)
	draw_set_transform(Vector2.ZERO)
