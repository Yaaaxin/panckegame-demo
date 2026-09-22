extends SceneTree
## Run with --headless --path . --script res://tests/gameplay_smoke.gd
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + message)
	else:
		print("PASS: " + message)

func click(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event)
	await process_frame

func _run() -> void:
	check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/menu/start_menu.tscn", "startup scene")
	change_scene_to_file("res://scenes/menu/start_menu.tscn")
	await process_frame
	await process_frame
	var menu = current_scene
	await click(menu.settings_button)
	check(menu.notice.text == "设置功能开发中", "settings click")
	await click(menu.start_button)
	await process_frame
	check(current_scene.scene_file_path == "res://scenes/game/game.tscn", "start click enters game")
	var game = current_scene
	check(game.orders.current_order.size() == 3, "three ingredients in order")
	var unique := {}
	for id in game.orders.current_order:
		unique[id] = true
	check(unique.size() == 3, "order ingredients are distinct")
	await click(game.station.ingredient_buttons[0])
	check(game.station.current_dish.size() == 1, "ingredient mouse click")
	check(game.station.row.get_child_count() == 1, "dish icon displayed")
	await click(game.station.clear_button)
	check(game.station.current_dish.is_empty() and game.station.row.get_child_count() == 0, "clear dish and icons")
	var reversed = game.orders.current_order.duplicate()
	reversed.reverse()
	for id in reversed:
		for button in game.station.ingredient_buttons:
			if button.ingredient_id == id:
				await click(button)
	var customer: int = game.orders.customer_number
	await click(game.station.submit_button)
	check(game.coins == 10, "unordered correct dish earns ten")
	game.submit_order()
	check(game.coins == 10 and game.station.locked, "double submission blocked")
	await create_timer(1.15).timeout
	check(game.orders.customer_number == customer + 1 and game.station.current_dish.is_empty(), "next customer after delay")
	await click(game.station.submit_button)
	check(game.coins == 5, "incorrect dish deducts five")
	await create_timer(1.15).timeout
	await click(game.station.submit_button)
	await create_timer(1.15).timeout
	await click(game.station.submit_button)
	check(game.coins == 0, "coins never below zero")
	var duplicate_dish: Array[String] = []
	duplicate_dish.assign(game.orders.current_order)
	duplicate_dish.append(duplicate_dish[0])
	check(not game.orders.matches(duplicate_dish), "extra duplicate rejected")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape)
	await process_frame
	await process_frame
	check(current_scene.scene_file_path == "res://scenes/menu/start_menu.tscn", "ESC returns during pending result")
	await create_timer(1.15).timeout
	await click(current_scene.start_button)
	await process_frame
	check(current_scene.coins == 0 and current_scene.orders.customer_number == 1, "new session resets")
	print("GAMEPLAY SMOKE: %d failures" % failures)
	quit(1 if failures else 0)
