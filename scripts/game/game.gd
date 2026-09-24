extends Control
## Scene, physical hotspots and mouse/touch gestures. Rules live in SnackKitchen/TouristQueue.
const Kitchen = preload("res://scripts/systems/snack_kitchen.gd")
const Queue = preload("res://scripts/customer/tourist_queue.gd")
const Style = preload("res://scripts/ui/stall_style.gd")
const Travel = preload("res://scripts/systems/travel_map.gd")
const Art = preload("res://scripts/ui/food_art.gd")
const Counter = preload("res://scripts/ui/stall_counter.gd")
const TouristScene = preload("res://scenes/customer/tourist.tscn")
const BOARD := Rect2(44, 710, 400, 150)
const PREP := Rect2(480, 710, 170, 150)
const EGG_PAN := Rect2(720, 710, 180, 144)
const GRILL := Rect2(1000, 710, 440, 150)
const SOURCES := {
	"skin": Rect2(44, 880, 120, 112),
	"meat": Rect2(180, 880, 120, 112),
	"vegetable": Rect2(316, 880, 120, 112),
	"skewer": Rect2(480, 880, 170, 112),
	"raw": Rect2(1100, 880, 180, 112),
	"egg": Rect2(720, 880, 180, 112)
}
var background: Texture2D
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
var hint := "先从左下角拿一张饼皮，拖到煎饼操作板上"
var hint_time := 5.0
var pause_button: Button
var back_button: Button
var region_id := Travel.START_REGION
var tourist_nodes: Dictionary = {}
var special_notice_time := 0.0

func _ready() -> void:
	region_id = Travel.current(get_tree())
	var region: Dictionary = Travel.REGIONS[region_id]
	background = load(region.background) as Texture2D
	var player: AudioStreamPlayer = $BGM
	if player.stream.resource_path != str(region.bgm):
		player.stop()
		player.stream = load(region.bgm) as AudioStream
		player.play()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	coins = int(get_tree().get_meta("coins", 0))
	pause_button = Style.button(self, "暂停", Rect2(1210, 34, 105, 52), toggle_pause)
	back_button = Style.button(self, "收摊看地图", Rect2(1330, 34, 155, 52), rest)
	queue.spawn_character("lbw", {"pancake": 1, "sausage": 1})
	get_window().focus_exited.connect(cancel_drag)
	queue_redraw()

func _process(delta: float) -> void:
	if not paused:
		elapsed += delta
		kitchen.advance(delta)
		queue.advance(delta)
		sync_tourists(delta)
		special_notice_time = maxf(0.0, special_notice_time - delta)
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
	for node in tourist_nodes.values():
		node.set_paused(paused)

func cancel_drag() -> void:
	dragging = ""
	drag_slot = -1
	queue_redraw()

func say(message: String) -> void:
	hint = message
	hint_time = 4.0

func grill_slot_rect(slot: int) -> Rect2:
	return Rect2(1010 + slot * 143, 717, 134, 136)

func customer_rect(customer: Dictionary) -> Rect2:
	return Rect2(float(customer.x) - 110, 374, 220, 296)

func sync_tourists(delta: float) -> void:
	var active_ids := {}
	for index in queue.customers.size():
		var customer: Dictionary = queue.customers[index]
		active_ids[customer.id] = true
		var node: Node2D = tourist_nodes.get(customer.id)
		if node == null:
			node = TouristScene.instantiate()
			add_child(node)
			node.z_index = 10
			node.configure(customer)
			tourist_nodes[customer.id] = node
		node.set_queue_target(index, queue.target_x(index))
		node.sync_position(float(customer.x), delta)
		node.paused = paused
		if customer.get("special", false) and not customer.get("special_notice_shown", false):
			special_notice_time = 2.5
			customer["special_notice_shown"] = true
	for customer in queue.departing:
		active_ids[customer.id] = true
		var node: Node2D = tourist_nodes.get(customer.id)
		if node != null:
			if node.state != node.State.LEAVING:
				node.leave()
			node.sync_position(float(customer.x), delta)
	for id in tourist_nodes.keys():
		var node: Node2D = tourist_nodes[id]
		if node.exit_finished or not active_ids.has(id):
			node.queue_free()
			tourist_nodes.erase(id)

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
	elif EGG_PAN.has_point(point):
		if kitchen.egg == Kitchen.Egg.READY:
			dragging = "fried_egg"
		elif kitchen.egg == Kitchen.Egg.COOKING:
			say("煎蛋还需 %d 秒" % ceili(Kitchen.EGG_SECONDS - kitchen.egg_elapsed))
		else:
			say("把鸡蛋拖入空煎锅，等待 6 秒")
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
	if item in ["pancake", "sausage", "fried_egg"]:
		# Keep visual state (including kun's turn) authoritative at delivery time.
		sync_tourists(0.0)
		for customer in queue.customers:
			if customer_rect(customer).has_point(point):
				if not queue.ready(customer):
					say("等游客走到柜台前再交付")
					return
				var tourist: Node2D = tourist_nodes.get(customer.id)
				if tourist == null or not tourist.accepts_food():
					say("游客正在转身，等她面对摊位再交付")
					return
				var reward: int = queue.deliver(customer.id, item)
				if queue.last_delivery_accepted:
					var delivered_tourist: Node2D = tourist_nodes.get(customer.id)
					if delivered_tourist != null:
						delivered_tourist.refresh_visuals()
					if item == "pancake":
						kitchen.consume_pancake()
					elif item == "fried_egg":
						kitchen.consume_egg()
					else:
						kitchen.consume_sausage(slot)
					coins += reward
					if reward > 0 and customer.get("special", false):
						say("大单完成！收到 %d 元" % reward)
					elif reward > 0:
						say("谢谢！收到 %d 元 · 做好一份就可以先交一份" % reward)
					else:
						say("已交付一份大单小吃，还剩 %d 份" % remaining_order(customer))
					sync_tourists(0.0)
				else:
					say("这位游客没有点这份小吃，看看头顶的订单")
				return
		say("拖到游客身上交付；松在其他地方会放回原处")
		return
	if item == "egg" and EGG_PAN.has_point(point):
		if kitchen.start_egg():
			say("开始煎蛋，6 秒后可交付；可以同时制作其他小吃")
		else:
			say("煎锅已占用，先交付锅里的煎蛋")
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
	return ["饼皮 → 煎饼操作板", "从肉盘拖一份肉到饼上", "从菜盘拖一份蔬菜到饼上", "按住煎饼向右拖动，卷起来 →", "把卷好的煎饼拖给游客"][kitchen.pancake]

func rounded(rect: Rect2, color: Color, radius: int = 15, border: Color = Color.TRANSPARENT) -> void:
	draw_style_box(Style.box(color, radius, border), rect)

func words(text: String, point: Vector2, font_size: int = 22, color: Color = Style.INK) -> void:
	draw_string(chinese_font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func centered(text: String, rect: Rect2, font_size: int = 20, color: Color = Style.INK) -> void:
	var width := chinese_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	words(text, Vector2(rect.get_center().x - width / 2, rect.position.y + (rect.size.y + font_size) / 2 - 3), font_size, color)

func _draw() -> void:
	# One complete image at the bottom: no band stretching or opaque table overlay.
	var fit := minf(1536.0 / background.get_width(), 1024.0 / background.get_height())
	var dimensions := background.get_size() * fit
	draw_texture_rect(background, Rect2((Vector2(1536, 1024) - dimensions) / 2, dimensions), false)
	draw_counter()
	draw_header()
	if special_notice_time > 0.0:
		rounded(Rect2(575, 112, 386, 52), Style.CREAM, 3, Style.GOLD)
		centered("特殊顾客来了！", Rect2(575, 112, 386, 52), 25, Style.GREEN)
	if not dragging.is_empty() and dragging != "roll":
		draw_circle(drag_point + Vector2(6, 12), 48, Color(0.12, 0.06, 0.02, 0.15))
		draw_food(item_visual(dragging), drag_point, 1.0)
	if paused:
		draw_rect(Rect2(0, 105, 1536, 919), Color(0.1, 0.07, 0.04, 0.65))
		rounded(Rect2(520, 360, 496, 180), Style.CREAM, 25)
		centered("休息一下", Rect2(520, 388, 496, 65), 38)
		centered("点击右上角「继续」或按 Esc", Rect2(520, 467, 496, 40), 23)

func draw_header() -> void:
	rounded(Rect2(60, 25, 360, 68), Color("#fff1cfdf"), 3, Color("#87522b"))
	words("%s · 小食铺" % Travel.REGIONS[region_id].name, Vector2(83, 68), 29)
	rounded(Rect2(820, 33, 370, 54), Color("#fff1cfdf"), 3, Color("#87522b"))
	draw_circle(Vector2(848, 59), 14, Style.GOLD)
	words("%d 元" % coins, Vector2(873, 68), 25)
	words("已接待 %d 位" % queue.served, Vector2(1012, 68), 21)
	var message := hint if hint_time > 0 else "煎饼：饼皮 → 肉 → 菜 → 卷起   |   烤肠：插签 → 烤 10 秒   |   煎蛋：入锅 → 煎 6 秒"
	centered(message, Rect2(160, 998, 1216, 24), 17, Style.CREAM)

func draw_counter() -> void:
	Counter.draw(self)

func item_visual(item: String) -> String:
	if item == "prepared":
		return kitchen.sausage_prep
	if item == "skin":
		return "plain"
	return item

func draw_food(kind: String, point: Vector2, scale_value: float) -> void:
	Art.food(self, kind, point, maxi(1, roundi(scale_value * 3)), kitchen.pancake)

func remaining_order(customer: Dictionary) -> int:
	var total := 0
	for value in customer.order.values():
		total += int(value)
	return total
