extends SceneTree
const P = preload("res://scripts/cooking/pancake.gd")
var failures := 0
var checks := 0
var game
var station

func _initialize() -> void:
	call_deferred("_run")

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
	root.push_input(event)

func move(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	root.push_input(event)

func click(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	move(point)
	mouse(point, true)
	mouse(point, false)
	await process_frame

func source_point(id: String) -> Vector2:
	for source in station.sources:
		if source.item_id == id:
			return source.get_global_rect().get_center()
	return Vector2.ZERO

func pan_point() -> Vector2:
	return station.pancake.global_position + station.pancake.size * 0.5

func drag(from: Vector2, to: Vector2) -> void:
	move(from)
	mouse(from, true)
	move(to)
	mouse(to, false)
	await process_frame

func circle(center: Vector2, radius: float, steps: int) -> void:
	for index in steps:
		var angle := index * 0.35
		move(center + Vector2(cos(angle), sin(angle)) * radius)

func spread_dish() -> void:
	var center := pan_point()
	mouse(center, true)
	circle(center, 65.0, 45)
	mouse(center, false)
	await process_frame

func sauce_brush(release_inside: bool) -> void:
	mouse(source_point("sauce"), true)
	move(pan_point())
	circle(pan_point(), 60.0, 30)
	mouse(pan_point() if release_inside else Vector2(10, 10), false)
	await process_frame

func prepare_toppings(with_egg: bool) -> void:
	await drag(source_point("batter"), pan_point())
	await spread_dish()
	if with_egg:
		await drag(source_point("egg"), pan_point())
	station.pancake.advance_time(P.COOK_TIME)
	await drag(source_point("spatula"), pan_point())
	station.pancake.advance_time(P.SECOND_SIDE_TIME)

func capture(name: String) -> void:
	if "--capture" in OS.get_cmdline_user_args():
		await create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/" + name + ".png")

func _run() -> void:
	check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/menu/start_menu.tscn", "startup scene")
	change_scene_to_file("res://scenes/menu/start_menu.tscn")
	await process_frame
	await process_frame
	await capture("cooking-menu")
	await click(current_scene.settings_button)
	check(current_scene.notice.text == "设置功能开发中", "settings retained")
	await click(current_scene.start_button)
	await process_frame
	check(current_scene.scene_file_path == "res://scenes/game/game.tscn", "start enters game")
	game = current_scene
	station = game.station
	for _index in 50:
		game.orders.next_order()
		var order: Array = game.orders.current_order
		var unique := {}
		for id in order:
			unique[id] = true
		if order.size() not in [3, 4] or unique.size() != order.size() or "bread" in order or "batter" in order:
			check(false, "order generation")
	check(game.orders.current_order.size() in [3,4], "orders exclude base and contain three/four distinct ingredients")
	await drag(source_point("egg"), pan_point())
	await drag(source_point("meat"), pan_point())
	check(station.pancake.state == P.CookingState.EMPTY and station.pancake.recipe().is_empty(), "empty pan rejects drag ingredients")
	await drag(source_point("batter"), Vector2(10, 10))
	check(station.pancake.state == P.CookingState.EMPTY and station.drag_id.is_empty(), "wrong-area drop changes nothing")
	await drag(source_point("batter"), pan_point())
	check(station.pancake.state == P.CookingState.BATTER, "batter drag starts dish")
	await drag(source_point("spatula"), pan_point())
	check(station.pancake.state == P.CookingState.BATTER, "early spatula rejected")
	mouse(pan_point(), true)
	move(Vector2(10, 10))
	move(Vector2(50, 10))
	mouse(Vector2(10, 10), false)
	check(station.pancake.spread_distance == 0.0, "outside movement gives no spreading progress")
	await spread_dish()
	check(station.pancake.state == P.CookingState.COOKING_SIDE_1, "mouse circles spread and start heat")
	await drag(source_point("egg"), pan_point())
	check(station.pancake.has_egg, "egg drop accepted")
	var before: float = station.pancake.cook_elapsed
	await create_timer(0.15).timeout
	check(station.pancake.cook_elapsed > before, "real process clock heats pancake")
	station.pancake.set_process(false)
	station.pancake.advance_time(P.COOK_TIME)
	check(station.pancake.state == P.CookingState.READY_TO_FLIP, "timer reaches flip-ready")
	await drag(source_point("spatula"), pan_point())
	check(station.pancake.state == P.CookingState.COOKING_SIDE_2, "spatula drag flips pancake")
	await drag(source_point("meat"), pan_point())
	check(station.pancake.toppings.is_empty(), "toppings rejected while heating")
	station.pancake.advance_time(P.SECOND_SIDE_TIME)
	await drag(source_point("sauce"), pan_point())
	check(not station.pancake.has_sauce, "plain sauce drop is insufficient")
	await sauce_brush(false)
	check(not station.pancake.has_sauce, "brush released outside does not commit")
	await sauce_brush(true)
	check(station.pancake.has_sauce, "brushing commits sauce on valid release")
	await drag(source_point("meat"), pan_point())
	await drag(source_point("meat"), pan_point())
	check(station.pancake.toppings == ["meat"], "topping drag accepted once")
	await capture("cooking-game")
	await drag(pan_point(), station.customer_area.get_global_rect().get_center())
	check(not game.resolving and station.pancake.state == P.CookingState.READY_FOR_TOPPINGS, "unfolded delivery rejected")
	game.orders.current_order.assign(["egg", "sauce", "meat"])
	game.orders.show_order()
	await click(station.fold_button)
	check(station.pancake.state == P.CookingState.FOLDED, "fold button folds dish")
	await drag(pan_point(), station.customer_area.get_global_rect().get_center())
	check(game.coins == 10 and station.pancake.state == P.CookingState.FINISHED, "drag delivery scores correct order")
	game.deliver_order(station.pancake.recipe())
	check(game.coins == 10 and station.locked, "repeated delivery blocked")
	var customer: int = game.orders.customer_number
	await create_timer(1.15).timeout
	check(game.orders.customer_number == customer + 1 and station.pancake.state == P.CookingState.EMPTY, "new customer and clean station")
	await prepare_toppings(false)
	await drag(source_point("vegetable"), pan_point())
	game.orders.current_order.assign(["egg", "meat", "cheese"])
	game.orders.show_order()
	await click(station.fold_button)
	await drag(pan_point(), station.customer_area.get_global_rect().get_center())
	check(game.coins == 5, "incorrect finished order deducts five")
	await create_timer(1.15).timeout
	await drag(source_point("batter"), pan_point())
	await spread_dish()
	customer = game.orders.customer_number
	station.pancake.advance_time(P.BURN_TIME)
	check(station.pancake.state == P.CookingState.BURNT and game.coins == 0, "burn fails order and deducts five")
	station.pancake.advance_time(P.BURN_TIME)
	check(game.coins == 0, "burn penalty cannot repeat or go negative")
	await drag(pan_point(), station.customer_area.get_global_rect().get_center())
	check(station.pancake.state == P.CookingState.BURNT, "burnt delivery rejected")
	await drag(pan_point(), station.trash_area.get_global_rect().get_center())
	check(station.pancake.state == P.CookingState.EMPTY and game.orders.customer_number == customer, "trash resets burnt dish for same customer")
	await drag(source_point("batter"), pan_point())
	await drag(pan_point(), station.trash_area.get_global_rect().get_center())
	check(station.pancake.state == P.CookingState.EMPTY, "unfinished dish can be discarded")
	await prepare_toppings(false)
	await drag(source_point("cheese"), pan_point())
	game.orders.current_order.assign(["egg", "meat", "sauce"])
	await click(station.fold_button)
	await drag(pan_point(), station.customer_area.get_global_rect().get_center())
	check(game.coins == 0, "incorrect order cannot reduce coins below zero")
	await create_timer(1.15).timeout
	mouse(source_point("egg"), true)
	check(station.drag_id == "egg", "drag preview active")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape)
	await process_frame
	await process_frame
	check(current_scene.scene_file_path == "res://scenes/menu/start_menu.tscn", "ESC during drag returns to menu")
	await click(current_scene.start_button)
	await process_frame
	check(current_scene.coins == 0 and current_scene.orders.customer_number == 1, "new session resets")
	print("GAMEPLAY SMOKE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
