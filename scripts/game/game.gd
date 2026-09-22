extends Control
## Scene, physical hotspots and mouse/touch gestures. Rules live in SnackKitchen/TouristQueue.
const Kitchen = preload("res://scripts/systems/snack_kitchen.gd")
const Queue = preload("res://scripts/customer/tourist_queue.gd")
const Style = preload("res://scripts/ui/stall_style.gd")
const Travel = preload("res://scripts/systems/travel_map.gd")
const BACKGROUND = preload("res://assets/visual/street.png")
const EQUIPMENT = preload("res://assets/visual/equipment.png")
const TOURISTS = preload("res://assets/visual/tourists.png")
const FOOD = preload("res://assets/visual/food.png")
const BOARD := Rect2(280, 550, 475, 235)
const PREP := Rect2(770, 655, 205, 125)
const GRILL := Rect2(985, 518, 455, 300)
const SOURCES := {
	"skin": Rect2(65, 776, 235, 185),
	"meat": Rect2(300, 795, 222, 174),
	"vegetable": Rect2(530, 795, 222, 174),
	"skewer": Rect2(777, 786, 168, 188),
	"raw": Rect2(1160, 797, 260, 176)
}
var kitchen = Kitchen.new()
var queue = Queue.new()
var chinese_font := Style.font()
var coins := 0
var paused := false
var elapsed := 0.0
var dragging := ""
var drag_slot := -1
var drag_point := Vector2.ZERO
var drag_start := Vector2.ZERO
var hint := "先从左下角拿一张饼皮，拖到圆形操作板上"
var hint_time := 5.0
var pause_button: Button
var back_button: Button
var region_id := Travel.START_REGION
var stall_background: Texture2D = BACKGROUND

func _ready() -> void:
	region_id = Travel.current(get_tree())
	var region: Dictionary = Travel.REGIONS[region_id]
	stall_background = load(region.background) as Texture2D
	var player: AudioStreamPlayer = $BGM
	if player.stream.resource_path != str(region.bgm):
		player.stop()
		player.stream = load(region.bgm) as AudioStream
		player.play()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	coins = int(get_tree().get_meta("coins", 0))
	pause_button = Style.button(self, "暂停", Rect2(1210, 34, 105, 52), toggle_pause)
	back_button = Style.button(self, "收摊看地图", Rect2(1330, 34, 155, 52), rest)
	queue.spawn({"pancake": 1, "sausage": 1})
	get_window().focus_exited.connect(cancel_drag)
	queue_redraw()

func _process(delta: float) -> void:
	if not paused:
		elapsed += delta
		kitchen.advance(delta)
		queue.advance(delta)
		hint_time = maxf(0, hint_time - delta)
	queue_redraw()

func rest() -> void:
	get_tree().set_meta("coins", coins)
	get_tree().set_meta("served", queue.served + int(get_tree().get_meta("served", 0)))
	get_tree().change_scene_to_file("res://scenes/menu/start_menu.tscn")

func toggle_pause() -> void:
	paused = not paused
	cancel_drag()
	pause_button.text = "继续" if paused else "暂停"

func cancel_drag() -> void:
	dragging = ""
	drag_slot = -1
	queue_redraw()

func say(message: String) -> void:
	hint = message
	hint_time = 4.0

func grill_slot_rect(slot: int) -> Rect2:
	return Rect2(1024 + slot * 125, 560, 104, 170)

func customer_rect(customer: Dictionary) -> Rect2:
	return Rect2(float(customer.x) - 130, 155, 260, 365)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if paused:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			begin_drag(event.position)
		else:
			end_drag(event.position)
	elif event is InputEventMouseMotion and not dragging.is_empty():
		drag_point = event.position
	elif event is InputEventScreenTouch:
		if event.pressed:
			begin_drag(event.position)
		else:
			end_drag(event.position)
	elif event is InputEventScreenDrag and not dragging.is_empty():
		drag_point = event.position

func begin_drag(point: Vector2) -> void:
	if not dragging.is_empty():
		return
	drag_start = point
	drag_point = point
	for ingredient in SOURCES:
		if SOURCES[ingredient].has_point(point):
			dragging = ingredient
			return
	if BOARD.has_point(point):
		if kitchen.pancake == Kitchen.Pancake.ROLLED:
			dragging = "pancake"
		elif kitchen.pancake == Kitchen.Pancake.VEGETABLE:
			dragging = "roll"
		else:
			say(pancake_prompt())
	elif PREP.has_point(point) and not kitchen.sausage_prep.is_empty():
		dragging = "prepared"
	elif GRILL.has_point(point):
		for slot in 3:
			if grill_slot_rect(slot).has_point(point):
				if kitchen.cooked(slot):
					dragging = "sausage"
					drag_slot = slot
				elif kitchen.grill[slot] >= 0:
					say("再等 %d 秒，烤肠还没熟" % ceili(Kitchen.COOK_SECONDS - kitchen.grill[slot]))
				else:
					say("把插好签子的烤肠拖到这个烤位")
				return

func end_drag(point: Vector2) -> void:
	var item := dragging
	var slot := drag_slot
	cancel_drag()
	if item.is_empty():
		return
	if item == "roll":
		if point.x - drag_start.x >= 90 and BOARD.grow(35).has_point(point):
			kitchen.roll()
			say("卷好了！把煎饼拖给点了煎饼的游客")
		else:
			say("按住煎饼向右拖动，卷起来")
		return
	if item in ["pancake", "sausage"]:
		for customer in queue.customers:
			if customer_rect(customer).has_point(point):
				if not queue.ready(customer):
					say("等游客走到柜台前再交付")
					return
				var reward: int = queue.deliver(customer.id, item)
				if reward > 0:
					if item == "pancake":
						kitchen.consume_pancake()
					else:
						kitchen.consume_sausage(slot)
					coins += reward
					say("谢谢！收到 %d 元 · 做好一份就可以先交一份" % reward)
				else:
					say("这位游客没有点这份小吃，看看头顶的订单")
				return
		say("拖到游客身上交付；松在其他地方会放回原处")
		return
	if BOARD.has_point(point) and item in ["skin", "meat", "vegetable"]:
		if kitchen.add_to_pancake(item):
			say(pancake_prompt())
		else:
			say(pancake_prompt())
		return
	if PREP.has_point(point) and item in ["raw", "skewer"]:
		if kitchen.prepare(item):
			say("把竹签拖到烤肠上" if item == "raw" else "插好签了，把烤肠拖到右边空的烤位")
		else:
			say("先放一根生烤肠，再拖入竹签；一次处理一根")
		return
	if item == "prepared" and GRILL.has_point(point):
		for target in 3:
			if grill_slot_rect(target).has_point(point):
				if kitchen.put_on_grill(target):
					say("开始烤制，10 秒后变成金红色即可取走")
				else:
					say("需要先插好签子，并选择空的烤位")
				return
	say("食材已放回原处，拖到发光的操作区域试试")

func pancake_prompt() -> String:
	return ["饼皮 → 圆形操作板", "从肉盘拖一份肉到饼上", "从菜盘拖一份蔬菜到饼上", "按住煎饼向右拖动，卷起来 →", "把卷好的煎饼拖给游客"][kitchen.pancake]

func rounded(rect: Rect2, color: Color, radius: int = 15, border: Color = Color.TRANSPARENT) -> void:
	draw_style_box(Style.box(color, radius, border), rect)

func words(text: String, point: Vector2, font_size: int = 22, color: Color = Style.INK) -> void:
	draw_string(chinese_font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func centered(text: String, rect: Rect2, font_size: int = 20, color: Color = Style.INK) -> void:
	var width := chinese_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	words(text, Vector2(rect.get_center().x - width / 2, rect.position.y + (rect.size.y + font_size) / 2 - 3), font_size, color)

func atlas(texture: Texture2D, index: int, columns: int, rows: int, rect: Rect2, tint: Color = Color.WHITE) -> void:
	var cell := texture.get_size() / Vector2(columns, rows)
	draw_texture_rect_region(texture, rect, Rect2(Vector2(index % columns, index / columns) * cell, cell), tint)

func _draw() -> void:
	# Draw background in bands so the working counter has room and hides visitors' lower bodies.
	draw_texture_rect_region(stall_background, Rect2(0, 0, 1536, 536), Rect2(0, 0, 1536, 536))
	for customer in queue.departing:
		draw_customer(customer, false)
	for index in queue.customers.size():
		draw_customer(queue.customers[index], true)
	draw_texture_rect_region(stall_background, Rect2(0, 520, 1536, 416), Rect2(0, 536, 1536, 212))
	draw_texture_rect_region(stall_background, Rect2(0, 936, 1536, 88), Rect2(0, 748, 1536, 276))
	draw_counter()
	draw_header()
	if not dragging.is_empty() and dragging != "roll":
		draw_circle(drag_point + Vector2(6, 12), 48, Color(0.12, 0.06, 0.02, 0.15))
		draw_food(item_visual(dragging), drag_point, 1.0)
	if paused:
		draw_rect(Rect2(0, 105, 1536, 919), Color(0.1, 0.07, 0.04, 0.65))
		rounded(Rect2(520, 360, 496, 180), Style.CREAM, 25)
		centered("休息一下", Rect2(520, 388, 496, 65), 38)
		centered("点击右上角「继续」或按 Esc", Rect2(520, 467, 496, 40), 23)

func draw_header() -> void:
	rounded(Rect2(60, 25, 360, 68), Color("#fff1cf"), 15, Color("#87522b"))
	words("%s · 小食铺" % Travel.REGIONS[region_id].name, Vector2(83, 68), 29)
	rounded(Rect2(820, 33, 370, 54), Color("#fff1cf"), 15, Color("#87522b"))
	draw_circle(Vector2(848, 59), 14, Style.GOLD)
	words("%d 元" % coins, Vector2(873, 68), 25)
	words("已接待 %d 位" % queue.served, Vector2(1012, 68), 21)
	rounded(Rect2(240, 966, 1056, 43), Color("#fff1db"), 12, Color("#997653"))
	var message := hint if hint_time > 0 else "煎饼：铺饼 → 肉 → 菜 → 向右卷起     |     烤肠：取肠 → 插签 → 烤 10 秒"
	centered(message, Rect2(248, 966, 1040, 43), 20)

func draw_customer(customer: Dictionary, active: bool) -> void:
	var x := float(customer.x)
	var walking := not active or not queue.ready(customer)
	var bob := sin(elapsed * 12 + float(customer.id)) * 4 if walking else sin(elapsed * 2 + float(customer.id)) * 1.5
	atlas(TOURISTS, customer.look, 2, 2, Rect2(x - 145, 233 + bob, 290, 340))
	if not active:
		rounded(Rect2(x - 76, 184, 152, 45), Style.CREAM, 18)
		centered("谢谢，好香！", Rect2(x - 76, 184, 152, 45), 20)
		return
	var bubble := Rect2(x - 127, 133, 254, 92)
	rounded(bubble, Style.CREAM, 22, Color("#986334"))
	draw_colored_polygon(PackedVector2Array([Vector2(x - 12, 224), Vector2(x + 8, 241), Vector2(x + 23, 224)]), Style.CREAM)
	var mixed: bool = customer.order.pancake > 0 and customer.order.sausage > 0
	if customer.order.pancake > 0:
		var px := x - 70 if mixed else x - 28
		draw_food("pancake", Vector2(px, 174), 0.42)
		words("×%d" % customer.order.pancake, Vector2(px + 34, 186), 26)
	if customer.order.sausage > 0:
		var sx := x + 52 if mixed else x - 23
		draw_food("sausage", Vector2(sx, 170), 0.52)
		words("×%d" % customer.order.sausage, Vector2(sx + 28, 186), 26)
	if customer.happy > 0:
		words("♥", Vector2(x + 97, 260), 32, Color("#d35043"))
	if dragging in ["pancake", "sausage"] and queue.ready(customer) and customer.order.get(dragging, 0) > 0:
		draw_style_box(Style.box(Color(1, 0.87, 0.44, 0.10), 24, Style.GOLD), customer_rect(customer))

func draw_counter() -> void:
	# Wooden preparation boards and visible apparatus.
	draw_set_transform(BOARD.get_center(), 0, Vector2(1, 0.51))
	draw_circle(Vector2(4, 14), 225, Color("#53351c"))
	draw_circle(Vector2.ZERO, 225, Color("#be8850"))
	draw_circle(Vector2.ZERO, 212, Color("#e6bc7d"))
	draw_arc(Vector2.ZERO, 197, 0, TAU, 80, Color("#c99760"), 3, true)
	draw_set_transform(Vector2.ZERO)
	centered("煎饼操作板", Rect2(340, 538, 350, 30), 19, Color("#6a4124"))
	if kitchen.pancake != Kitchen.Pancake.EMPTY:
		draw_food("pancake" if kitchen.pancake == Kitchen.Pancake.ROLLED else "flat", BOARD.get_center(), 1.28)
		if kitchen.pancake == Kitchen.Pancake.VEGETABLE:
			rounded(Rect2(414, 731, 210, 33), Style.CREAM, 12, Color("#ba9261"))
			words("向右卷起  →", Vector2(445, 755), 22, Color("#693f21"))
	else:
		centered("把饼皮拖到这里", Rect2(350, 635, 340, 48), 24, Color("#98643e"))
	rounded(PREP, Color("#ce9c64"), 24, Color("#825334"))
	rounded(PREP.grow(-9), Color("#e0b886"), 20, Color("#bd864f"))
	if kitchen.sausage_prep.is_empty():
		centered("取肠 · 插签", PREP, 22, Color("#855533"))
	else:
		draw_food(kitchen.sausage_prep, PREP.get_center(), 0.88)
	atlas(EQUIPMENT, 0, 3, 2, GRILL)
	for slot in 3:
		var region := grill_slot_rect(slot)
		if kitchen.grill[slot] >= 0:
			var cooked: bool = kitchen.cooked(slot)
			draw_food("sausage" if cooked else "skewered", region.get_center() - Vector2(0, 7), 0.96)
			rounded(Rect2(region.position.x + 3, 736, 95, 23), Color("#42362c"), 8)
			rounded(Rect2(region.position.x + 6, 739, maxf(2, kitchen.grill[slot] / Kitchen.COOK_SECONDS * 89), 17), Style.GREEN if cooked else Style.GOLD, 6)
			centered("可交付" if cooked else "%d 秒" % ceili(Kitchen.COOK_SECONDS - kitchen.grill[slot]), Rect2(region.position.x, 735, 102, 25), 15, Color.WHITE)
			if not cooked:
				for steam in 2:
					var rise := fmod(elapsed * 30 + steam * 29, 65)
					draw_arc(Vector2(region.get_center().x + steam * 15 - 8, 578 - rise), 8, 0.3, 2.8, 12, Color(1, 1, 1, (1 - rise / 65) * 0.65), 3, true)
		else:
			centered("%d" % (slot + 1), Rect2(region.position.x, 730, region.size.x, 25), 17, Color("#fff1d1"))
		if dragging == "prepared" and kitchen.sausage_prep == "skewered" and kitchen.grill[slot] < 0:
			draw_style_box(Style.box(Color(1, 0.8, 0.3, 0.12), 15, Style.GOLD), region)
	var indices := {"skin": 3, "meat": 1, "vegetable": 2, "skewer": 4, "raw": 5}
	var titles := {"skin": "饼皮", "meat": "肉", "vegetable": "蔬菜", "skewer": "竹签", "raw": "生烤肠"}
	for ingredient in SOURCES:
		atlas(EQUIPMENT, indices[ingredient], 3, 2, SOURCES[ingredient])
		var rect: Rect2 = SOURCES[ingredient]
		rounded(Rect2(rect.get_center().x - 47, 930, 94, 28), Style.CREAM, 8, Color("#ba9261"))
		centered(titles[ingredient], Rect2(rect.get_center().x - 47, 930, 94, 28), 18)
	if dragging in ["skin", "meat", "vegetable"]:
		draw_style_box(Style.box(Color(1, 0.9, 0.4, 0.09), 70, Style.GOLD), BOARD)
	if dragging in ["raw", "skewer"]:
		draw_style_box(Style.box(Color(1, 0.9, 0.4, 0.09), 24, Style.GOLD), PREP)
	centered("串签区", Rect2(787, 622, 170, 30), 19)
	rounded(Rect2(1100, 778, 245, 30), Style.CREAM, 9, Color("#ba9261"))
	centered("烤肠机 · 10 秒", Rect2(1100, 778, 245, 30), 19)

func item_visual(item: String) -> String:
	if item == "prepared":
		return kitchen.sausage_prep
	if item == "skin":
		return "plain"
	return item

func draw_food(kind: String, point: Vector2, scale_value: float) -> void:
	var sprite_index := -1
	var sprite_size := Vector2(320, 177)
	match kind:
		"plain":
			sprite_index = 0
		"flat":
			sprite_index = clampi(kitchen.pancake - 1, 0, 2)
		"pancake":
			sprite_index = 3
			sprite_size = Vector2(166, 103)
		"raw":
			sprite_index = 4
			sprite_size = Vector2(160, 156)
		"skewered":
			sprite_index = 5
			sprite_size = Vector2(160, 156)
		"sausage":
			sprite_index = 6
			sprite_size = Vector2(160, 156)
		"skewer":
			sprite_index = 7
			sprite_size = Vector2(145, 156)
	if sprite_index >= 0:
		var dimensions := FOOD.get_size()
		# Tight row regions omit atlas padding and keep protruding skewers out of the pancake row.
		var region := Rect2((sprite_index % 4) * dimensions.x / 4, dimensions.y * 0.085, dimensions.x / 4, dimensions.y * 0.335)
		if sprite_index >= 4:
			region.position.y = dimensions.y * 0.455
			region.size.y = dimensions.y * 0.52
		var display_size := sprite_size * scale_value
		draw_texture_rect_region(FOOD, Rect2(point - display_size / 2, display_size), region)
		return
	draw_set_transform(point, 0, Vector2.ONE * scale_value)
	if kind == "meat":
		for piece in 4:
			rounded(Rect2(-38 + piece * 16, -20 + piece % 2 * 18, 26, 39), Color("#a85a2d"), 8, Color("#68351c"))
	elif kind == "vegetable":
		for leaf in 8:
			draw_circle(Vector2(cos(leaf * 2) * 26, sin(leaf * 2) * 20), 15, Color("#6ba640"))
	draw_set_transform(Vector2.ZERO)
