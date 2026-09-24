extends SceneTree
const Kitchen = preload("res://scripts/systems/snack_kitchen.gd")
const Travel = preload("res://scripts/systems/travel_map.gd")
const Menu = preload("res://scripts/systems/snack_menu.gd")
var failures := 0
var checks := 0
var game

func _initialize() -> void:
	call_deferred("run")
	create_timer(30.0).timeout.connect(func():
		push_error("Gameplay smoke timed out before completing")
		quit(1)
	)

func check(condition: bool, title: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("FAIL: " + title)
	else:
		print("PASS: " + title)

func mouse(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	root.push_input(event, true)

func drag(from: Vector2, to: Vector2) -> void:
	mouse(from, true)
	var motion := InputEventMouseMotion.new()
	motion.position = to
	motion.relative = to - from
	root.push_input(motion, true)
	mouse(to, false)

func run() -> void:
	game = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	game.set_process(false) # Deterministic clocks; input still travels through the viewport.
	game.queue.customers[0].x = game.queue.target_x(0)
	var customer_point: Vector2 = game.customer_rect(game.queue.customers[0]).get_center()
	var board: Vector2 = game.BOARD.get_center()
	var prep: Vector2 = game.PREP.get_center()
	drag(game.SOURCES.meat.get_center(), board)
	check(game.kitchen.pancake == Kitchen.Pancake.EMPTY, "reject meat before pancake")
	drag(game.SOURCES.skin.get_center(), Vector2(10, 300))
	check(game.kitchen.pancake == Kitchen.Pancake.EMPTY, "invalid source drop leaves worktop empty")
	drag(game.SOURCES.skin.get_center(), board)
	check(game.kitchen.pancake == Kitchen.Pancake.PLAIN, "mouse drag lays pancake")
	drag(game.SOURCES.vegetable.get_center(), board)
	check(game.kitchen.pancake == Kitchen.Pancake.PLAIN, "require meat before vegetables")
	drag(game.SOURCES.meat.get_center(), board)
	drag(game.SOURCES.meat.get_center(), board)
	check(game.kitchen.pancake == Kitchen.Pancake.MEAT, "meat added exactly once")
	drag(game.SOURCES.vegetable.get_center(), board)
	drag(board - Vector2(65, 0), board + Vector2(65, 0))
	check(game.kitchen.pancake == Kitchen.Pancake.ROLLED, "rightward drag rolls filled pancake")
	drag(board, Vector2(10, 300))
	check(game.kitchen.pancake == Kitchen.Pancake.ROLLED, "invalid finished drop returns pancake")
	drag(board, customer_point)
	check(game.coins == 12 and game.kitchen.pancake == Kitchen.Pancake.EMPTY, "deliver pancake for correct price")
	check(game.queue.customers.size() == 1 and game.queue.customers[0].order.sausage == 1, "partial mixed order remains")
	drag(game.SOURCES.raw.get_center(), prep)
	check(game.kitchen.sausage_prep == "raw", "take raw sausage")
	drag(prep, game.grill_slot_rect(0).get_center())
	check(game.kitchen.sausage_prep == "raw" and game.kitchen.grill[0] == -1, "reject unskewered sausage on grill")
	drag(game.SOURCES.skewer.get_center(), prep)
	check(game.kitchen.sausage_prep == "skewered", "insert skewer via drag")
	drag(prep, game.grill_slot_rect(0).get_center())
	check(game.kitchen.sausage_prep.is_empty() and game.kitchen.grill[0] == 0, "load grill")
	drag(game.grill_slot_rect(0).get_center(), customer_point)
	check(game.coins == 12 and game.kitchen.grill[0] == 0, "raw sausage cannot be delivered")
	game.kitchen.advance(9.9)
	check(not game.kitchen.cooked(0), "sausage still cooking before ten seconds")
	game.kitchen.advance(0.1)
	check(game.kitchen.cooked(0), "sausage ready at ten seconds")
	game.queue.customers[0].order.sausage = 0
	drag(game.grill_slot_rect(0).get_center(), customer_point)
	check(game.kitchen.cooked(0) and game.coins == 12, "wrong order does not consume or charge")
	game.queue.customers[0].order.sausage = 1
	drag(game.grill_slot_rect(0).get_center(), customer_point)
	check(game.coins == 18 and game.kitchen.grill[0] == -1, "deliver cooked sausage")
	check(game.queue.served == 1 and game.queue.customers.is_empty(), "complete customer leaves the queue")
	for slot in 3:
		drag(game.SOURCES.raw.get_center(), prep)
		drag(game.SOURCES.skewer.get_center(), prep)
		drag(prep, game.grill_slot_rect(slot).get_center())
	check(game.kitchen.grill == [0.0, 0.0, 0.0], "three separate cooking slots")
	drag(game.SOURCES.raw.get_center(), prep)
	drag(game.SOURCES.skewer.get_center(), prep)
	drag(prep, game.grill_slot_rect(0).get_center())
	check(game.kitchen.sausage_prep == "skewered", "occupied grill does not destroy held item")
	game.toggle_pause()
	game._process(5)
	check(game.kitchen.grill[0] == 0, "pause freezes cooking")
	game.toggle_pause()
	game.begin_drag(prep)
	game.cancel_drag()
	check(game.kitchen.sausage_prep == "skewered" and game.dragging.is_empty(), "focus loss safely cancels drag")
	game.queue.spawn({"pancake": 1, "sausage": 1})
	game.queue.spawn({"pancake": 0, "sausage": 2})
	game.queue.spawn({"pancake": 1, "sausage": 0})
	game.queue.spawn()
	check(game.queue.customers.size() == 3, "queue bounded to three visible customers")
	check(game.queue.deliver(game.queue.customers[0].id, "pancake") == 0, "walking visitors cannot receive food yet")
	game.queue.advance(5)
	check(game.queue.ready(game.queue.customers[0]), "visitors arrive at service positions")
	var previous_front: int = game.queue.customers[1].id
	game.queue.deliver(game.queue.customers[0].id, "pancake")
	game.queue.deliver(game.queue.customers[0].id, "sausage")
	game.queue.advance(2)
	check(game.queue.customers[0].id == previous_front and game.queue.ready(game.queue.customers[0]), "next visitor advances in queue")
	# Exercise the new dish through real input, alongside all three grill slots.
	game.kitchen = Kitchen.new()
	game.queue.customers.clear()
	game.queue.arrival = 1000.0
	game.queue.spawn({"pancake": 1, "sausage": 1, "fried_egg": 1})
	game.queue.customers[0].x = game.queue.target_x(0)
	customer_point = game.customer_rect(game.queue.customers[0]).get_center()
	var egg_pan: Vector2 = game.EGG_PAN.get_center()
	var egg_source: Vector2 = game.SOURCES.egg.get_center()
	var before_coins: int = game.coins
	var before_served: int = game.queue.served
	drag(egg_source, board)
	check(game.kitchen.egg == Kitchen.Egg.EMPTY, "egg dropped outside pan does nothing")
	drag(egg_source, egg_pan)
	check(game.kitchen.egg == Kitchen.Egg.COOKING and game.kitchen.egg_elapsed == 0, "raw egg starts empty pan")
	drag(egg_pan, customer_point)
	check(game.coins == before_coins and game.kitchen.egg == Kitchen.Egg.COOKING, "uncooked egg cannot be delivered")
	for slot in 3:
		drag(game.SOURCES.raw.get_center(), prep)
		drag(game.SOURCES.skewer.get_center(), prep)
		drag(prep, game.grill_slot_rect(slot).get_center())
		game._process(1.0)
	check(game.kitchen.grill == [3.0, 2.0, 1.0] and game.kitchen.egg_elapsed == 3.0, "three grill clocks and egg advance independently in parallel")
	drag(egg_source, egg_pan)
	check(game.kitchen.egg_elapsed == 3.0, "occupied pan rejects another egg without resetting clock")
	drag(game.SOURCES.skin.get_center(), board)
	drag(game.SOURCES.meat.get_center(), board)
	drag(game.SOURCES.vegetable.get_center(), board)
	drag(board - Vector2(65, 0), board + Vector2(65, 0))
	check(game.kitchen.pancake == Kitchen.Pancake.ROLLED and game.kitchen.egg == Kitchen.Egg.COOKING, "pancake can be made while egg and sausages cook")
	drag(board, customer_point)
	check(game.coins == before_coins + 12 and game.queue.customers[0].order.fried_egg == 1, "triple order accepts pancake first")
	game.queue.spawn({"fried_egg": 1})
	game.queue.spawn({"pancake": 1})
	var leaving: Dictionary = game.queue.customers[2]
	leaving.x = game.queue.target_x(2)
	game.queue.deliver(leaving.id, "pancake")
	var walking_x: float = game.queue.customers[1].x
	var departure_x: float = game.queue.departing[0].x
	before_served += 1
	game.toggle_pause()
	game._process(4.0)
	drag(egg_source, egg_pan)
	check(game.kitchen.egg_elapsed == 3.0 and game.kitchen.grill == [3.0, 2.0, 1.0], "pause freezes egg and all grill clocks")
	check(game.queue.customers[1].x == walking_x and game.queue.departing[0].x == departure_x, "pause freezes arriving and departing visitors")
	game.toggle_pause()
	game._process(2.9)
	drag(egg_pan, customer_point)
	check(game.kitchen.egg == Kitchen.Egg.COOKING and game.coins == before_coins + 12, "egg cannot be served at 5.9 seconds")
	game._process(0.1)
	check(game.kitchen.egg == Kitchen.Egg.READY and game.kitchen.egg_elapsed == 6.0, "egg READY at six seconds after resume")
	check(not game.kitchen.cooked(0), "egg finishes before sausage without blocking either")
	drag(egg_source, egg_pan)
	check(game.kitchen.egg == Kitchen.Egg.READY, "ready egg cannot be overwritten")
	drag(egg_pan, Vector2(10, 300))
	check(game.kitchen.egg == Kitchen.Egg.READY, "invalid egg delivery returns finished egg")
	game.queue.customers[0].order.fried_egg = 0
	drag(egg_pan, customer_point)
	check(game.kitchen.egg == Kitchen.Egg.READY and game.coins == before_coins + 12, "wrong egg order preserves food and coins")
	game.queue.customers[0].order.fried_egg = 1
	drag(egg_pan, customer_point)
	check(game.coins == before_coins + 17 and game.kitchen.egg == Kitchen.Egg.EMPTY and game.kitchen.egg_elapsed == 0, "egg delivery earns five and resets pan")
	check(game.queue.served == before_served and game.queue.customers[0].order.sausage == 1, "triple customer waits for final item")
	game._process(4.0)
	check(game.kitchen.cooked(0) and not game.kitchen.cooked(1), "staggered grill slots become ready independently")
	drag(game.grill_slot_rect(0).get_center(), customer_point)
	check(game.coins == before_coins + 23 and game.queue.served == before_served + 1, "triple order leaves only after all three deliveries")
	game.queue.advance(5)
	customer_point = game.customer_rect(game.queue.customers[0]).get_center()
	drag(egg_source, egg_pan)
	game._process(6.0)
	drag(egg_pan, customer_point)
	check(game.coins == before_coins + 28 and game.queue.served == before_served + 2, "egg-only order completes for five coins")
	check_random_orders()
	await check_tourist_roles()
	await check_live_tourists()
	game._process(0.1)
	var synced := true
	for customer in game.queue.customers:
		synced = synced and game.tourist_nodes.has(customer.id)
	check(synced, "live game syncs queue customers to animated tourist nodes")
	for node in game.tourist_nodes.values():
		check(node.sprite.sprite_frames.has_animation("walk_left") and node.sprite.sprite_frames.has_animation("idle_front"), "live tourist node has initialized SpriteFrames")
	check(game.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "game uses nearest filtering")
	check(game.region_id == "heilongjiang" and game.background.resource_path == Travel.REGIONS.heilongjiang.background and game.background.get_size() == Vector2(1536, 1024), "Heilongjiang snow background loaded through region configuration")
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		# A reproducible busy counter to visually inspect all dishes and bubbles.
		game.queue.customers.clear()
		game.queue.departing.clear()
		game.queue.spawn({"pancake": 1, "sausage": 1, "fried_egg": 1})
		game.queue.spawn({"sausage": 2})
		game.queue.spawn({"fried_egg": 1})
		for index in game.queue.customers.size():
			game.queue.customers[index].x = game.queue.target_x(index)
		game.kitchen.pancake = Kitchen.Pancake.ROLLED
		game.kitchen.start_egg()
		game.kitchen.advance(3.0)
		game._process(0.1)
		game.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/visual-three-snacks.png")
	var expected_coins: int = game.coins
	var expected_served: int = game.queue.served
	game.back_button.pressed.emit()
	await process_frame
	await process_frame
	var menu = current_scene
	check(menu.scene_file_path == "res://scenes/menu/start_menu.tscn" and menu.name == "TravelMap", "closing stall returns to travel map")
	check(menu.coins == expected_coins and menu.served == expected_served, "map preserves coins and served count")
	check(menu.region_buttons.size() == 5 and not menu.action_button.disabled, "map has five selectable stops and a free local business action")
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/map-three-snacks.png")
	menu.upgrade_button.pressed.emit()
	check(menu.notice.contains("占位") and menu.coins == expected_coins, "upgrade placeholder never spends coins")
	menu.menu_button.pressed.emit()
	check(menu.notice.contains("煎蛋") and menu.coins == expected_coins, "menu lists three available dishes without spending")
	menu.action_button.pressed.emit()
	await process_frame
	await process_frame
	game = current_scene
	game.set_process(false)
	check(game.scene_file_path == "res://scenes/game/game.tscn" and game.coins == expected_coins, "start resumes business with retained coins")
	check(game.kitchen.egg == Kitchen.Egg.EMPTY and game.kitchen.grill == [-1.0, -1.0, -1.0] and game.kitchen.pancake == Kitchen.Pancake.EMPTY, "new business resets all three preparation systems")
	game.back_button.pressed.emit()
	await process_frame
	await process_frame
	check(current_scene.served == expected_served, "second rest does not double count served visitors")
	# Stop the final looping MP3 before freeing the scene; let audio release playback.
	current_scene.get_node("BGM").stop()
	current_scene.queue_free()
	current_scene = null
	await process_frame
	await create_timer(0.1).timeout
	print("CHECKS %d / FAILURES %d" % [checks, failures])
	quit(1 if failures else 0)

func check_random_orders() -> void:
	var queue = load("res://scripts/customer/tourist_queue.gd").new()
	queue.rng.seed = 20260922
	var valid := true
	var order: Dictionary = {}
	for trial in 256:
		queue.customers.clear()
		queue.spawn()
		order = queue.customers[0].order
		if queue.customers[0].special:
			valid = valid and order.pancake + order.sausage + order.fried_egg == 50
		else:
			valid = valid and order.pancake in [0, 1] and order.fried_egg in [0, 1] and order.sausage in [0, 1, 2]
		valid = valid and order.pancake + order.sausage + order.fried_egg > 0
	check(valid, "random ordinary and special orders stay within their quantity rules")

func check_tourist_roles() -> void:
	var queue = load("res://scripts/customer/tourist_queue.gd").new()
	var catalog = load("res://scripts/customer/character_catalog.gd")
	check(catalog.CHARACTERS.lbw.spawn_weight == 55 and catalog.CHARACTERS.kun.spawn_weight == 40 and catalog.CHARACTERS.mizijun.spawn_weight == 5, "tourist spawn weights are centralized")
	for id in ["lbw", "kun", "mizijun"]:
		var customer: Dictionary = queue.spawn_character(id)
		var actor = load("res://scenes/customer/tourist.tscn").instantiate()
		root.add_child(actor)
		actor.configure(customer)
		var valid_frames := true
		for direction in ["front", "back", "left", "right"]:
			var frames: SpriteFrames = actor.sprite.sprite_frames
			valid_frames = valid_frames and frames.get_frame_count("walk_" + direction) == 4 and frames.get_frame_count("idle_" + direction) == 1
			for frame_index in 4:
				var frame: AtlasTexture = frames.get_frame_texture("walk_" + direction, frame_index)
				valid_frames = valid_frames and Rect2(Vector2.ZERO, frame.atlas.get_size()).encloses(frame.region)
		check(customer.character_id == id and valid_frames, id + " instantiates with four directional walks, idles and valid atlas bounds")
		actor.free()
		queue.customers.clear()
	var bulk: Dictionary = queue.spawn_character("mizijun").order
	var total := 0
	for food in bulk:
		total += int(bulk[food])
	check(total == 50, "mizijun order totals exactly fifty")
	check(bulk.keys().all(func(food): return food in Menu.FOODS), "mizijun order uses only cookable foods")
	var customer: Dictionary = queue.customers[0]
	customer.x = queue.target_x(0)
	var base_value := 0
	for food in Menu.FOODS:
		base_value += int(customer.original_order[food]) * int(Menu.PRICES[food])
	var revenue := 0
	var exact_decrements := true
	for delivery in 50:
		var food: String = Menu.FOODS.filter(func(kind): return customer.order[kind] > 0)[0]
		var previous_quantity: int = customer.order[food]
		revenue += queue.deliver(customer.id, food)
		exact_decrements = exact_decrements and queue.last_delivery_accepted and customer.order[food] == previous_quantity - 1
		if delivery == 48:
			var remaining := 0
			for quantity in customer.order.values():
				remaining += int(quantity)
			check(remaining == 1 and queue.customers.size() == 1 and queue.departing.is_empty() and queue.served == 0 and revenue == 0, "mizijun remains after forty-nine deliveries with one unpaid item left")
	check(exact_decrements, "each of fifty deliveries decrements exactly one item")
	check(customer.special_payment_multiplier == 2.0 and revenue == roundi(base_value * customer.special_payment_multiplier) and queue.customers.is_empty() and queue.departing.size() == 1 and queue.served == 1, "fiftieth delivery completes mizijun and pays exactly twice original value once")
	var ordinary: Dictionary = queue.spawn_character("lbw", {"pancake": 1})
	ordinary.x = queue.target_x(0)
	check(queue.deliver(ordinary.id, "pancake") == 12, "ordinary customer keeps base payment")
	var kun: Dictionary = queue.spawn_character("kun", {"pancake": 1})
	check(kun.facing == "back" and kun.state == "ENTERING", "kun starts entering back-facing")
	var tourist = load("res://scenes/customer/tourist.tscn").instantiate()
	root.add_child(tourist)
	await process_frame
	tourist.configure(kun)
	tourist.set_queue_target(0, queue.target_x(0))
	tourist.sync_position(1660.0, 0.1)
	check(tourist.facing == "back" and tourist.state == tourist.State.ENTERING, "kun visual enters with back-facing walk")
	kun.x = queue.target_x(0)
	tourist.sync_position(kun.x, 0.0)
	check(tourist.state == tourist.State.TURNING and tourist.facing == "back" and not tourist.bubble.visible and not tourist.accepts_food(), "kun starts TURNING without showing or accepting an order")
	check(queue.deliver(kun.id, "pancake") == 0 and not queue.last_delivery_accepted and kun.order.pancake == 1, "queue rejects kun delivery before turn completes")
	tourist.sync_position(kun.x, 0.21)
	check(tourist.facing == "left" and tourist.sprite.animation == "idle_left", "kun turn includes the side frame")
	tourist.set_paused(true)
	var frozen_frame: int = tourist.sprite.frame
	var frozen_state: int = tourist.state
	var frozen_turn: float = tourist.turn_elapsed
	tourist.sync_position(queue.target_x(0), 1.0)
	await create_timer(0.15).timeout
	check(tourist.sprite.frame == frozen_frame and tourist.state == frozen_state and tourist.turn_elapsed == frozen_turn, "pause freezes tourist animation and turn state")
	tourist.set_paused(false)
	tourist.sync_position(kun.x, 0.4)
	check(tourist.facing == "front" and tourist.state == tourist.State.ORDERING and tourist.bubble.visible and tourist.accepts_food(), "kun turns back-side-front before ordering")
	tourist.sync_position(kun.x, 0.2)
	check(tourist.turn_count == 1, "kun turns only once before first order")
	tourist.leave()
	check(tourist.state == tourist.State.LEAVING and tourist.sprite.animation == "walk_left", "completed tourist leaves with walking animation")
	tourist.queue_free()

func check_live_tourists() -> void:
	var live = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(live)
	live.set_process(false)
	live.queue.customers.clear()
	live.queue.arrival = 1000.0
	var first: Dictionary = live.queue.spawn_character("lbw", {"pancake": 1})
	var second: Dictionary = live.queue.spawn_character("kun", {"pancake": 1})
	live._process(0.0)
	var front = live.tourist_nodes[first.id]
	var kun = live.tourist_nodes[second.id]
	check(front.state == front.State.ENTERING and front.sprite.animation == "walk_left", "live lbw enters walking")
	live._process(4.0)
	check(front.state == front.State.ORDERING and front.sprite.animation == "idle_front", "live lbw stops walking on arrival")
	check(kun.state == kun.State.QUEUING and kun.sprite.animation == "idle_back" and not kun.bubble.visible, "kun waits back-facing behind the first customer")
	live.kitchen.pancake = Kitchen.Pancake.ROLLED
	live.begin_drag(live.BOARD.get_center())
	live.end_drag(live.customer_rect(first).get_center())
	check(front.state == front.State.LEAVING and not front.bubble.visible and not front.is_queued_for_deletion(), "completed lbw starts leaving without disappearing")
	var departure_x: float = front.position.x
	live._process(0.1)
	check(front.position.x < departure_x and front.sprite.animation == "walk_left", "leaving node follows queue movement with walk animation")
	check(kun.state == kun.State.MOVING_IN_QUEUE and kun.sprite.animation == "walk_back", "kun walks forward as queue advances")
	live.toggle_pause()
	var frozen_x: float = front.position.x
	var frozen_frame: int = kun.sprite.frame
	var frozen_progress: float = kun.sprite.frame_progress
	live._process(2.0)
	await create_timer(0.15).timeout
	check(front.position.x == frozen_x and kun.sprite.frame == frozen_frame and kun.sprite.frame_progress == frozen_progress, "live pause freezes departure and walking frames")
	live.toggle_pause()
	live._process(0.6)
	live._process(0.1)
	check(kun.state == kun.State.TURNING and not kun.bubble.visible, "kun turns upon reaching the service position")
	live._process(0.51)
	check(kun.state == kun.State.ORDERING and kun.sprite.animation == "idle_front" and kun.turn_count == 1, "kun faces front and orders after one completed turn")
	live.queue.arrival = 1000.0
	live._process(4.0)
	check(not live.tourist_nodes.has(first.id), "departed actor is removed after walking offscreen")
	live.get_node("BGM").stop()
	live.queue_free()
	await process_frame
