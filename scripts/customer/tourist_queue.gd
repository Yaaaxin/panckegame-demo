extends RefCounted
const MAX_CUSTOMERS := 3
const Menu = preload("res://scripts/systems/snack_menu.gd")
const Catalog = preload("res://scripts/customer/character_catalog.gd")
const PRICES = Menu.PRICES
var customers: Array[Dictionary] = []
var departing: Array[Dictionary] = []
var next_id := 1
var arrival := 5.0
var served := 0
var rng := RandomNumberGenerator.new()
var special_notice := ""
var last_delivery_accepted := false

func _init() -> void:
	rng.randomize()

func spawn(order: Dictionary = {}) -> void:
	if customers.size() >= MAX_CUSTOMERS:
		return
	var explicit_order := not order.is_empty()
	var character_id := "lbw" if explicit_order else Catalog.pick(rng)
	if order.is_empty() and character_id == "mizijun":
		order = bulk_order()
	if order.is_empty():
		# Seven non-empty combinations plus the existing two-sausage order.
		var choice := rng.randi_range(1, 8)
		order = {"pancake": 0, "sausage": 2, "fried_egg": 0} if choice == 8 else {
			"pancake": 1 if choice & 1 else 0,
			"sausage": 1 if choice & 2 else 0,
			"fried_egg": 1 if choice & 4 else 0
		}
	var normalized := {"pancake": 0, "sausage": 0, "fried_egg": 0}
	for food in PRICES:
		normalized[food] = int(order.get(food, 0))
	var config: Dictionary = Catalog.config(character_id)
	var special := character_id == "mizijun"
	customers.append({"id": next_id, "character_id": character_id, "look": (next_id - 1) % 3, "order": normalized, "original_order": normalized.duplicate(), "special": special, "special_payment_multiplier": float(config.special_payment_multiplier), "x": 1660.0, "happy": 0.0, "state": "ENTERING", "facing": "back" if config.behavior_type == "back_entry" else "left", "ordering": false})
	if special:
		special_notice = "特殊顾客来了！"
	next_id += 1

func spawn_character(character_id: String, order: Dictionary = {}) -> Dictionary:
	if customers.size() >= MAX_CUSTOMERS:
		return {}
	# Keep the regular spawn path and replace only the selected character deterministically.
	var normalized := {"pancake": 0, "sausage": 0, "fried_egg": 0}
	if order.is_empty():
		order = bulk_order() if character_id == "mizijun" else {"pancake": 1, "sausage": 0, "fried_egg": 0}
	for food in PRICES:
		normalized[food] = int(order.get(food, 0))
	var config: Dictionary = Catalog.config(character_id)
	var customer := {"id": next_id, "character_id": character_id, "look": 0, "order": normalized, "original_order": normalized.duplicate(), "special": character_id == "mizijun", "special_payment_multiplier": float(config.special_payment_multiplier), "x": 1660.0, "happy": 0.0, "state": "ENTERING", "facing": "back" if config.behavior_type == "back_entry" else "left", "ordering": false}
	customers.append(customer)
	next_id += 1
	return customer

func bulk_order() -> Dictionary:
	var result := {"pancake": 0, "sausage": 0, "fried_egg": 0}
	var remaining := int(Catalog.config("mizijun").order_quantity)
	for index in Menu.FOODS.size() - 1:
		var amount := rng.randi_range(0, remaining)
		result[Menu.FOODS[index]] = amount
		remaining -= amount
	result[Menu.FOODS.back()] = remaining
	return result

func advance(delta: float) -> void:
	arrival -= delta
	if arrival <= 0 and customers.size() < MAX_CUSTOMERS:
		spawn()
		arrival = rng.randf_range(6.0, 9.0)
	for index in customers.size():
		var customer: Dictionary = customers[index]
		customer.x = move_toward(float(customer.x), target_x(index), delta * 310.0)
		customer.happy = maxf(0, float(customer.happy) - delta)
	for customer in departing:
		customer.x = float(customer.x) - delta * 440.0
	departing = departing.filter(func(customer): return customer.x > -200)

func target_x(index: int) -> float:
	return 640.0 + index * 235.0

func ready(customer: Dictionary) -> bool:
	var index := customers.find(customer)
	return index >= 0 and absf(float(customer.x) - target_x(index)) < 8

func deliver(id: int, food: String) -> int:
	last_delivery_accepted = false
	if not PRICES.has(food):
		return 0
	for customer in customers:
		if int(customer.id) != id or not ready(customer) or int(customer.order.get(food, 0)) <= 0:
			continue
		if Catalog.config(customer.character_id).behavior_type == "back_entry" and not customer.get("ordering", false):
			return 0
		customer.order[food] -= 1
		last_delivery_accepted = true
		customer.happy = 1.5
		var reward: int = PRICES[food]
		if bool(customer.get("special", false)):
			# Pay the whole bulk order once, on its final delivery.
			var remaining_before := 0
			for quantity in customer.order.values():
				remaining_before += int(quantity)
			if remaining_before == 0:
				reward = bulk_value(customer)
			else:
				reward = 0
		if customer.order.pancake + customer.order.sausage + customer.order.fried_egg == 0:
			departing.append(customer.duplicate(true))
			customers.erase(customer)
			served += 1
			arrival = minf(arrival, 2.5)
		return reward
	return 0

func bulk_value(customer: Dictionary) -> int:
	var total := 0.0
	for food in PRICES:
		total += int(customer.original_order.get(food, 0)) * int(PRICES[food])
	return roundi(total * float(customer.special_payment_multiplier))
