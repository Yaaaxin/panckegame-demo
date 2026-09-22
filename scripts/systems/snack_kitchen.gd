extends RefCounted
## Transactional kitchen state: items leave their origin only after a valid drop.
const COOK_SECONDS := 10.0
const EGG_SECONDS := 6.0
enum Egg { EMPTY, COOKING, READY }
var egg: int = Egg.EMPTY
var egg_elapsed := 0.0
enum Pancake { EMPTY, PLAIN, MEAT, VEGETABLE, ROLLED }
var pancake: int = Pancake.EMPTY
var sausage_prep := "" # empty, raw, skewered
var grill: Array[float] = [-1.0, -1.0, -1.0]

func add_to_pancake(ingredient: String) -> bool:
	var expected := ["skin", "meat", "vegetable"]
	if pancake < Pancake.ROLLED and pancake < expected.size() and expected[pancake] == ingredient:
		pancake += 1
		return true
	return false

func roll() -> bool:
	if pancake != Pancake.VEGETABLE:
		return false
	pancake = Pancake.ROLLED
	return true

func prepare(ingredient: String) -> bool:
	if ingredient == "raw" and sausage_prep.is_empty():
		sausage_prep = "raw"
		return true
	if ingredient == "skewer" and sausage_prep == "raw":
		sausage_prep = "skewered"
		return true
	return false

func put_on_grill(slot: int) -> bool:
	if slot < 0 or slot >= grill.size() or sausage_prep != "skewered" or grill[slot] >= 0:
		return false
	grill[slot] = 0.0
	sausage_prep = ""
	return true

func advance(delta: float) -> void:
	if egg == Egg.COOKING:
		egg_elapsed = minf(EGG_SECONDS, egg_elapsed + delta)
		if egg_elapsed >= EGG_SECONDS:
			egg = Egg.READY
	for slot in grill.size():
		if grill[slot] >= 0:
			grill[slot] = minf(COOK_SECONDS, grill[slot] + delta)

func cooked(slot: int) -> bool:
	return slot >= 0 and slot < grill.size() and grill[slot] >= COOK_SECONDS

func consume_pancake() -> bool:
	if pancake != Pancake.ROLLED:
		return false
	pancake = Pancake.EMPTY
	return true

func consume_sausage(slot: int) -> bool:
	if not cooked(slot):
		return false
	grill[slot] = -1.0
	return true

func start_egg() -> bool:
	if egg != Egg.EMPTY:
		return false
	egg = Egg.COOKING
	egg_elapsed = 0.0
	return true

func consume_egg() -> bool:
	if egg != Egg.READY:
		return false
	egg = Egg.EMPTY
	egg_elapsed = 0.0
	return true
