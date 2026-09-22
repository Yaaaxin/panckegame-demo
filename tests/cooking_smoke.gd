extends SceneTree
const P = preload("res://scripts/cooking/pancake.gd")
var failures := 0
var checks := 0
var burns := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, title: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("FAIL: " + title)
	else:
		print("PASS: " + title)

func _run() -> void:
	var pancake := P.new()
	root.add_child(pancake)
	pancake.set_process(false)
	pancake.burned.connect(func(): burns += 1)
	check(not pancake.add_topping("meat") and not pancake.add_egg() and not pancake.apply_sauce(P.SAUCE_DISTANCE), "empty pan rejects ingredients")
	check(not pancake.flip() and not pancake.fold() and not pancake.finish(), "empty pan rejects tools and delivery")
	check(pancake.add_batter() and pancake.state == P.CookingState.BATTER, "batter starts cooking")
	check(not pancake.add_batter() and not pancake.add_egg(), "batter rejects second pour and early egg")
	pancake.spread(P.SPREAD_DISTANCE / 2)
	check(pancake.state == P.CookingState.BATTER and is_equal_approx(pancake.progress(), 0.5), "spreading reports partial progress")
	pancake.spread(P.SPREAD_DISTANCE / 2)
	check(pancake.state == P.CookingState.SPREAD, "spreading completes")
	check(pancake.add_egg() and not pancake.add_egg(), "egg allowed once after spread")
	pancake.advance_time(1.0)
	check(pancake.state == P.CookingState.COOKING_SIDE_1 and pancake.egg_elapsed == 1.0, "first-side and egg timers advance")
	check(not pancake.flip() and not pancake.add_topping("meat"), "early flip and toppings rejected")
	pancake.advance_time(P.COOK_TIME - 1.0)
	check(pancake.state == P.CookingState.READY_TO_FLIP, "ready at cook threshold")
	check(not pancake.add_egg(), "egg rejected after flip-ready")
	check(pancake.flip() and pancake.state == P.CookingState.COOKING_SIDE_2, "spatula flips at correct state")
	check(not pancake.flip() and not pancake.add_topping("meat"), "second side rejects repeated flip and early toppings")
	pancake.advance_time(P.SECOND_SIDE_TIME)
	check(pancake.state == P.CookingState.READY_FOR_TOPPINGS, "second side completes")
	check(not pancake.fold() and not pancake.finish(), "cannot fold without topping or deliver unfolded")
	check(not pancake.apply_sauce(P.SAUCE_DISTANCE - 1), "sauce requires complete brushing")
	check(pancake.apply_sauce(P.SAUCE_DISTANCE) and not pancake.apply_sauce(P.SAUCE_DISTANCE), "sauce completes once")
	check(pancake.add_topping("meat") and not pancake.add_topping("meat") and not pancake.add_topping("unknown"), "valid toppings once only")
	check(pancake.add_topping("cheese"), "cheese supported")
	pancake.advance_time(100.0)
	check(pancake.state == P.CookingState.READY_FOR_TOPPINGS, "heat off during toppings")
	check(pancake.fold() and pancake.state == P.CookingState.FOLDED, "fold allowed with toppings")
	check(not pancake.add_topping("vegetable") and not pancake.add_egg(), "folded dish sealed")
	check(pancake.finish() and not pancake.finish(), "finished exactly once")
	var expected: Array[String] = ["egg", "sauce", "meat", "cheese"]
	check(pancake.recipe() == expected, "recipe carries egg sauce toppings, no fixed base")
	pancake.reset()
	check(pancake.state == P.CookingState.EMPTY and pancake.recipe().is_empty() and pancake.cook_elapsed == 0.0, "reset clears all state")
	pancake.add_batter()
	pancake.spread(P.SPREAD_DISTANCE)
	pancake.advance_time(P.COOK_TIME - 0.1)
	pancake.add_egg()
	pancake.advance_time(0.2)
	check(pancake.state == P.CookingState.COOKING_SIDE_1, "late egg must set before flip")
	pancake.advance_time(P.EGG_SET_TIME)
	check(pancake.state == P.CookingState.READY_TO_FLIP, "late egg eventually sets")
	pancake.advance_time(P.BURN_TIME)
	check(pancake.state == P.CookingState.BURNT and pancake.quality == 0.0 and burns == 1, "overheating burns and signals once")
	pancake.advance_time(100.0)
	check(burns == 1 and not pancake.flip() and not pancake.finish(), "burnt dish cannot be served or penalized twice")
	pancake.reset()
	check(pancake.quality == 1.0 and not pancake.has_sauce and not pancake.has_egg, "discard resets quality and contents")
	pancake.add_batter()
	pancake.spread(P.SPREAD_DISTANCE)
	pancake.advance_time(P.COOK_TIME)
	check(pancake.state == P.CookingState.READY_TO_FLIP and not pancake.has_egg, "egg-free orders supported")
	pancake.queue_free()
	await process_frame
	print("COOKING SMOKE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
