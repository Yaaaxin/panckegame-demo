extends SceneTree
const Kitchen = preload("res://scripts/systems/snack_kitchen.gd")
var failures := 0
var checks := 0
var game

func _initialize() -> void:
	call_deferred("run")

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
	await process_frame
	game.queue.customers[0].x = game.queue.target_x(0)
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
	drag(board, Vector2(435, 370))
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
	drag(game.grill_slot_rect(0).get_center(), Vector2(435, 370))
	check(game.coins == 12 and game.kitchen.grill[0] == 0, "raw sausage cannot be delivered")
	game.kitchen.advance(9.9)
	check(not game.kitchen.cooked(0), "sausage still cooking before ten seconds")
	game.kitchen.advance(0.1)
	check(game.kitchen.cooked(0), "sausage ready at ten seconds")
	game.queue.customers[0].order.sausage = 0
	drag(game.grill_slot_rect(0).get_center(), Vector2(435, 370))
	check(game.kitchen.cooked(0) and game.coins == 12, "wrong order does not consume or charge")
	game.queue.customers[0].order.sausage = 1
	drag(game.grill_slot_rect(0).get_center(), Vector2(435, 370))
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
	game.set_process(false)
	game.free()
	var menu = load("res://scenes/menu/start_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	var menu_buttons: Array = menu.get_children().filter(func(child): return child is Button)
	check(menu_buttons.size() == 3, "rest screen contains start and two placeholder buttons")
	menu_buttons[1].pressed.emit()
	check(menu.notice.contains("占位") and menu.coins == 0, "upgrade placeholder never spends coins")
	menu.free()
	await create_timer(0.1).timeout
	print("CHECKS %d / FAILURES %d" % [checks, failures])
	quit(1 if failures else 0)
