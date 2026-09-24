extends SceneTree
const Travel = preload("res://scripts/systems/travel_map.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")
	create_timer(30.0).timeout.connect(func():
		push_error("Travel smoke timed out before completing")
		quit(1)
	)

func check(condition: bool, message: String) -> void:
	checks += 1
	if condition:
		print("PASS: " + message)
	else:
		failures += 1
		push_error("FAIL: " + message)

func settle() -> void:
	await process_frame
	await process_frame

func click(point: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = point
		root.push_input(event, true)

func run() -> void:
	root.size = Vector2i(1536, 1024)
	change_scene_to_file("res://scenes/menu/start_menu.tscn")
	await settle()
	var map = current_scene
	check(Travel.current(self) == "heilongjiang" and map.coins == 0, "new journey begins in Heilongjiang with zero coins")
	check(map.outlines.size() >= 2 and map.region_buttons.size() == 5, "geographic outline and five region controls loaded")
	check(not map.action_button.disabled, "zero coins never blocks local business")
	click(map.point("shanghai"))
	check(map.selected == "shanghai", "map marker responds to mouse input")
	check(map.action_button.disabled and map.stay_button.visible, "insufficient fare disabled with local earning route available")
	var refused := Travel.travel(self, "shanghai")
	check(not refused.ok and Travel.current(self) == "heilongjiang" and int(get_meta("coins", 0)) == 0, "insufficient balance leaves location and wallet unchanged")
	set_meta("coins", 100)
	map.coins = 100
	click(map.point("xinjiang"))
	check(map.selected == "xinjiang" and map.action_button.disabled, "non-adjacent destination can be previewed but not purchased")
	refused = Travel.travel(self, "xinjiang")
	check(not refused.ok and int(get_meta("coins")) == 100, "no teleport or deduction through missing edge")
	var path := Travel.path_between("heilongjiang", "xinjiang")
	check(path == ["heilongjiang", "shanghai", "sichuan", "xinjiang"], "route preview finds required intermediate stops")
	map.select_region("shanghai")
	map.action_button.pressed.emit()
	check(map.moving and Travel.current(self) == "shanghai" and int(get_meta("coins")) == 52, "one purchased edge costs exactly 48 coins")
	map.activate_selected()
	map.select_region("sichuan")
	check(map.selected == "shanghai" and int(get_meta("coins")) == 52, "rapid repeat activation cannot double-charge during travel")
	await create_timer(1.3).timeout
	check(not map.moving and not map.action_button.disabled, "arrival animation completes and business action opens")
	map.action_button.pressed.emit()
	await settle()
	var game = current_scene
	check(game.region_id == "shanghai" and game.coins == 52, "business inherits region and remaining travel balance")
	check(game.background.resource_path == Travel.REGIONS.shanghai.background and game.background.resource_path == Travel.DEFAULT_BACKGROUND, "Shanghai retains its configured fallback instead of snow")
	check(Travel.REGIONS.heilongjiang.background == "res://assets/visual/snow_village_stall.png", "snow background is scoped to Heilongjiang")
	check(game.get_node("BGM").playing and game.get_node("BGM").stream.resource_path == Travel.REGIONS.shanghai.bgm, "business BGM uses region configuration")
	game.coins += 18
	game.queue.served = 1
	game.rest()
	await settle()
	map = current_scene
	check(map.selected == "shanghai" and map.coins == 70 and map.served == 1, "closing stall returns to same map stop with earnings")
	check(get_meta("visited_regions").size() == 2 and get_meta("travel_history").size() == 2, "visited stamps and route history survive scene changes")
	check(map.get_node("BGM").stream.resource_path.contains("标题-裤衩"), "map restores title music")
	map.select_region("heilongjiang")
	check(not map.action_button.disabled, "bidirectional return journey offered")
	map.activate_selected()
	check(int(get_meta("coins")) == 22 and Travel.current(self) == "heilongjiang", "return trip charged once")
	await create_timer(1.3).timeout
	check(get_meta("visited_regions").size() == 2, "revisiting does not duplicate discovery stamps")
	var before := int(get_meta("coins"))
	map.upgrade_button.pressed.emit()
	check(map.notice.contains("占位") and int(get_meta("coins")) == before, "upgrade placeholder cannot spend travel coins")
	map.menu_button.pressed.emit()
	check(map.notice.contains("占位"), "menu expansion remains a placeholder")
	current_scene.get_node("BGM").stop()
	current_scene.queue_free()
	current_scene = null
	await settle()
	set_meta("current_region", "shanghai")
	set_meta("coins", 24)
	var exact := Travel.travel(self, "guangdong")
	check(exact.ok and int(get_meta("coins")) == 0, "exact fare is allowed without negative balance")
	var same := Travel.travel(self, "guangdong")
	check(not same.ok and int(get_meta("coins")) == 0, "remaining in same region is never charged")
	for region in Travel.REGIONS:
		check(not Travel.path_between("heilongjiang", region).is_empty(), "all five stops reachable: " + region)
	await create_timer(0.1).timeout
	print("MAP CHECKS %d / FAILURES %d" % [checks, failures])
	quit(1 if failures else 0)
