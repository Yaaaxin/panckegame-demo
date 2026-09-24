extends RefCounted
## Fixed, bidirectional travel graph. Prices are gameplay values, not real ticket fares.
const START_REGION := "heilongjiang"
const DEFAULT_BACKGROUND := "res://assets/visual/street.png"
const DEFAULT_BGM := "res://music/黑龙江-动次打次打次秧歌会.mp3"
const REGIONS := {
	"heilongjiang": {"name": "黑龙江", "subtitle": "从北国烟火，开启小食之旅", "description": "第一站，从一张热煎饼开始。\n招呼游客，攒下下一程的路费。", "coordinates": Vector2(126.6, 45.8), "color": Color("#6a9d9b"), "icon": "snow", "background": "res://assets/visual/snow_village_stall.png", "bgm": DEFAULT_BGM},
	"shanghai": {"name": "上海", "subtitle": "江风与霓虹之间的烟火气", "description": "东部路线的中转站。\n向西去四川，向南去广东。", "coordinates": Vector2(121.47, 31.23), "color": Color("#bd7868"), "icon": "city", "background": DEFAULT_BACKGROUND, "bgm": DEFAULT_BGM},
	"sichuan": {"name": "四川", "subtitle": "慢下来，在街巷里摆个摊", "description": "西南的小食驿站。\n从这里继续走向辽阔的新疆。", "coordinates": Vector2(104.07, 30.67), "color": Color("#72946a"), "icon": "bamboo", "background": DEFAULT_BACKGROUND, "bgm": DEFAULT_BGM},
	"xinjiang": {"name": "新疆", "subtitle": "越过山与沙，追一场落日", "description": "这一程更远，路费也更高。\n从四川出发，开启西行之旅。", "coordinates": Vector2(87.62, 43.83), "color": Color("#c99b55"), "icon": "mountain", "background": DEFAULT_BACKGROUND, "bgm": DEFAULT_BGM},
	"guangdong": {"name": "广东", "subtitle": "把小摊开到温暖的南方", "description": "南方的热闹街口。\n这里与上海、四川都有直达路线。", "coordinates": Vector2(113.26, 23.13), "color": Color("#648d85"), "icon": "roof", "background": DEFAULT_BACKGROUND, "bgm": DEFAULT_BGM}
}
const ROUTES := [
	{"a": "heilongjiang", "b": "shanghai", "cost": 48, "bend": 30.0},
	{"a": "shanghai", "b": "sichuan", "cost": 36, "bend": 10.0},
	{"a": "shanghai", "b": "guangdong", "cost": 24, "bend": -18.0},
	{"a": "sichuan", "b": "guangdong", "cost": 30, "bend": 5.0},
	{"a": "sichuan", "b": "xinjiang", "cost": 54, "bend": -30.0}
]

static func ensure(tree: SceneTree) -> void:
	if not REGIONS.has(str(tree.get_meta("current_region", ""))):
		tree.set_meta("current_region", START_REGION)
	if not tree.has_meta("visited_regions"):
		tree.set_meta("visited_regions", [START_REGION])
	if not tree.has_meta("travel_history"):
		tree.set_meta("travel_history", [START_REGION])

static func current(tree: SceneTree) -> String:
	ensure(tree)
	return str(tree.get_meta("current_region"))

static func route_between(from: String, to: String) -> Dictionary:
	for route in ROUTES:
		if (route.a == from and route.b == to) or (route.b == from and route.a == to):
			return route
	return {}

static func neighbors(region: String) -> Array[String]:
	var result: Array[String] = []
	for route in ROUTES:
		if route.a == region:
			result.append(route.b)
		elif route.b == region:
			result.append(route.a)
	return result

static func travel(tree: SceneTree, destination: String) -> Dictionary:
	var origin := current(tree)
	if destination == origin:
		return {"ok": false, "message": "已经在这里，可以直接开始营业"}
	var route := route_between(origin, destination)
	if route.is_empty():
		return {"ok": false, "message": "这两站没有直达路线，需要沿连线中转"}
	var wallet := int(tree.get_meta("coins", 0))
	if wallet < int(route.cost):
		return {"ok": false, "message": "路费还差 %d 元，先在当前地点营业吧" % (int(route.cost) - wallet)}
	# Validate everything before updating wallet/location: a rejected trip changes nothing.
	tree.set_meta("coins", wallet - int(route.cost))
	tree.set_meta("current_region", destination)
	var visited: Array = tree.get_meta("visited_regions").duplicate()
	if destination not in visited:
		visited.append(destination)
	tree.set_meta("visited_regions", visited)
	var history: Array = tree.get_meta("travel_history").duplicate()
	history.append(destination)
	tree.set_meta("travel_history", history)
	return {"ok": true, "cost": route.cost, "from": origin, "to": destination}

static func path_between(origin: String, destination: String) -> Array[String]:
	# Cheapest route for preview only. Movement always purchases exactly one edge.
	var frontier: Array[String] = [origin]
	var cost_so_far := {origin: 0}
	var previous := {}
	while not frontier.is_empty():
		frontier.sort_custom(func(a, b): return cost_so_far[a] < cost_so_far[b])
		var here: String = frontier.pop_front()
		if here == destination:
			break
		for neighbor in neighbors(here):
			var cost: int = int(cost_so_far[here]) + int(route_between(here, neighbor).cost)
			if not cost_so_far.has(neighbor) or cost < int(cost_so_far[neighbor]):
				cost_so_far[neighbor] = cost
				previous[neighbor] = here
				if neighbor not in frontier:
					frontier.append(neighbor)
	if not cost_so_far.has(destination):
		return []
	var path: Array[String] = [destination]
	while path[0] != origin:
		path.push_front(previous[path[0]])
	return path
