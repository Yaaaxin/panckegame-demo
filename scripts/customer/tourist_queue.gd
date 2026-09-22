extends RefCounted
const MAX_CUSTOMERS := 3
var customers: Array[Dictionary] = []
var departing: Array[Dictionary] = []
var next_id := 1
var arrival := 5.0
var served := 0
var rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.randomize()

func spawn(order: Dictionary = {}) -> void:
	if customers.size() >= MAX_CUSTOMERS:
		return
	if order.is_empty():
		order = {"pancake": 0, "sausage": 0}
		if rng.randf() < 0.65:
			order.pancake = 1
		if order.pancake == 0 or rng.randf() < 0.65:
			order.sausage = rng.randi_range(1, 2)
	customers.append({"id": next_id, "look": (next_id - 1) % 4, "order": order.duplicate(), "x": 1660.0, "happy": 0.0})
	next_id += 1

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
	return 435.0 + index * 365.0

func ready(customer: Dictionary) -> bool:
	var index := customers.find(customer)
	return index >= 0 and absf(float(customer.x) - target_x(index)) < 8

func deliver(id: int, food: String) -> int:
	for customer in customers:
		if int(customer.id) != id or not ready(customer) or int(customer.order.get(food, 0)) <= 0:
			continue
		customer.order[food] -= 1
		customer.happy = 1.5
		var reward := 12 if food == "pancake" else 6
		if customer.order.pancake + customer.order.sausage == 0:
			departing.append(customer.duplicate(true))
			customers.erase(customer)
			served += 1
			arrival = minf(arrival, 2.5)
		return reward
	return 0
