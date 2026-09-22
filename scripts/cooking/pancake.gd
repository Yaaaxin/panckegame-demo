extends Control
## Owns all cooking rules, timers, recipe contents, progress and step prompts.
signal changed
signal burned
enum CookingState {
	EMPTY, BATTER, SPREAD, COOKING_SIDE_1, READY_TO_FLIP,
	COOKING_SIDE_2, READY_FOR_TOPPINGS, FOLDED, FINISHED, BURNT
}
const DATA = preload("res://scripts/systems/ingredients.gd")
const COOK_TIME := 5.0
const BURN_TIME := 8.0
const RAW_TIME := 2.0
const BURN_WARNING_TIME := 1.5
const SECOND_SIDE_TIME := 2.0
const EGG_SET_TIME := 2.0
const SPREAD_DISTANCE := 700.0
const SAUCE_DISTANCE := 420.0
const RADIUS := 112.0
const TOPPING_IDS = ["meat", "vegetable", "cheese"]
var state: CookingState = CookingState.EMPTY
var has_egg := false
var has_sauce := false
var toppings: Array[String] = []
var quality := 1.0 # Reserved for later scoring; currently does not affect coins.
var cook_elapsed := 0.0
var egg_elapsed := 0.0
var second_elapsed := 0.0
var spread_distance := 0.0
var visual_scale := Vector2.ONE
var animation: Tween

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	advance_time(delta)

func advance_time(delta: float) -> void:
	if delta <= 0.0:
		return
	if state == CookingState.SPREAD:
		_set_state(CookingState.COOKING_SIDE_1)
	if state in [CookingState.COOKING_SIDE_1, CookingState.READY_TO_FLIP]:
		cook_elapsed += delta
		if has_egg:
			egg_elapsed += delta
		if cook_elapsed >= BURN_TIME:
			quality = 0.0
			_set_state(CookingState.BURNT)
			burned.emit()
		elif cook_elapsed >= COOK_TIME and (not has_egg or egg_elapsed >= EGG_SET_TIME):
			_set_state(CookingState.READY_TO_FLIP)
		else:
			_notify()
	elif state == CookingState.COOKING_SIDE_2:
		second_elapsed += delta
		if second_elapsed >= SECOND_SIDE_TIME:
			_set_state(CookingState.READY_FOR_TOPPINGS)
		else:
			_notify()

func add_batter() -> bool:
	if state != CookingState.EMPTY:
		return false
	_set_state(CookingState.BATTER)
	return true

func spread(distance: float) -> void:
	if state != CookingState.BATTER:
		return
	spread_distance = clampf(spread_distance + maxf(distance, 0.0), 0.0, SPREAD_DISTANCE)
	if spread_distance >= SPREAD_DISTANCE:
		_set_state(CookingState.SPREAD)
	else:
		_notify()

func add_egg() -> bool:
	if state not in [CookingState.SPREAD, CookingState.COOKING_SIDE_1] or has_egg:
		return false
	has_egg = true
	egg_elapsed = 0.0
	_notify()
	return true

func flip() -> bool:
	if state != CookingState.READY_TO_FLIP:
		return false
	second_elapsed = 0.0
	_set_state(CookingState.COOKING_SIDE_2)
	animate_to(Vector2(1.0, 0.04), Vector2.ONE)
	return true

func apply_sauce(distance: float) -> bool:
	if state != CookingState.READY_FOR_TOPPINGS or has_sauce or distance < SAUCE_DISTANCE:
		return false
	has_sauce = true
	_notify()
	return true

func add_topping(id: String) -> bool:
	if state != CookingState.READY_FOR_TOPPINGS or id not in TOPPING_IDS or id in toppings:
		return false
	toppings.append(id)
	_notify()
	return true

func fold() -> bool:
	if state != CookingState.READY_FOR_TOPPINGS or toppings.is_empty():
		return false
	_set_state(CookingState.FOLDED)
	animate_to(Vector2(0.52, 1.0), Vector2(0.52, 1.0))
	return true

func finish() -> bool:
	if state != CookingState.FOLDED:
		return false
	_set_state(CookingState.FINISHED)
	return true

func reset() -> void:
	if animation:
		animation.kill()
	visual_scale = Vector2.ONE
	has_egg = false
	has_sauce = false
	toppings.clear()
	quality = 1.0
	cook_elapsed = 0.0
	egg_elapsed = 0.0
	second_elapsed = 0.0
	spread_distance = 0.0
	_set_state(CookingState.EMPTY)

func recipe() -> Array[String]:
	var result: Array[String] = []
	if has_egg:
		result.append("egg")
	if has_sauce:
		result.append("sauce")
	result.append_array(toppings)
	return result

func prompt(brush_distance: float = -1.0) -> String:
	if brush_distance >= 0.0 and state == CookingState.READY_FOR_TOPPINGS and not has_sauce:
		return "按住酱料在饼上刷动 · %d%% · 满后在饼上松开" % int(brush_distance / SAUCE_DISTANCE * 100.0)
	match state:
		CookingState.EMPTY:
			return "把面糊盆拖进锅里，开始制作"
		CookingState.BATTER:
			return "按住面糊，在锅内画圈摊开 · %d%%" % int(progress() * 100)
		CookingState.SPREAD, CookingState.COOKING_SIDE_1:
			if has_egg and egg_elapsed < EGG_SET_TIME:
				return "等待鸡蛋凝固 · %.1f 秒" % maxf(0.0, EGG_SET_TIME - egg_elapsed)
			return ("生 · " if cook_elapsed < RAW_TIME else "正在加热 · ") + ("鸡蛋已凝固，等待翻面" if has_egg else "需要鸡蛋的订单请现在拖入鸡蛋")
		CookingState.READY_TO_FLIP:
			return ("快焦了！" if cook_elapsed >= BURN_TIME - BURN_WARNING_TIME else "可以翻面了！") + "拖铲子到煎饼 · 剩余 %.1f 秒" % maxf(0.0, BURN_TIME - cook_elapsed)
		CookingState.COOKING_SIDE_2:
			return "第二面正在加热 · %.1f 秒" % maxf(0.0, SECOND_SIDE_TIME - second_elapsed)
		CookingState.READY_FOR_TOPPINGS:
			return "已离火 · 拖入配料；按住酱料在饼上刷动，进度满后松开；加配料后可折叠"
		CookingState.FOLDED:
			return "拖动折好的煎饼到右上方顾客区域"
		CookingState.FINISHED:
			return "已交付，等待下一位顾客"
		CookingState.BURNT:
			return "煎饼焦了！订单失败 · 拖进垃圾桶，为当前顾客重做"
	return ""

func progress() -> float:
	match state:
		CookingState.BATTER:
			return spread_distance / SPREAD_DISTANCE
		CookingState.SPREAD, CookingState.COOKING_SIDE_1, CookingState.READY_TO_FLIP:
			return minf(cook_elapsed / COOK_TIME, 1.0)
		CookingState.COOKING_SIDE_2:
			return minf(second_elapsed / SECOND_SIDE_TIME, 1.0)
	return 0.0

func contains_point(point: Vector2) -> bool:
	var local := point - global_position - size * 0.5
	if state in [CookingState.FOLDED, CookingState.FINISHED]:
		local.x /= 0.52
	return local.length() <= RADIUS

func animate_to(first: Vector2, last: Vector2) -> void:
	if not is_inside_tree():
		return
	if animation:
		animation.kill()
	animation = create_tween()
	animation.tween_method(_set_visual_scale, visual_scale, first, 0.12)
	animation.tween_method(_set_visual_scale, first, last, 0.12)

func _set_visual_scale(value: Vector2) -> void:
	visual_scale = value
	queue_redraw()

func _set_state(value: CookingState) -> void:
	state = value
	_notify()

func _notify() -> void:
	queue_redraw()
	changed.emit()

func _draw() -> void:
	if state == CookingState.EMPTY:
		return
	draw_set_transform(size * 0.5, 0.0, visual_scale)
	var radius := RADIUS
	if state == CookingState.BATTER:
		radius = lerpf(38.0, RADIUS, progress())
	var color := Color("#ead397")
	if state == CookingState.BURNT:
		color = Color("#39302c")
	elif state in [CookingState.COOKING_SIDE_2, CookingState.READY_FOR_TOPPINGS, CookingState.FOLDED, CookingState.FINISHED]:
		color = Color("#d49c52")
	if has_sauce and state != CookingState.BURNT:
		color = Color("#bc7145")
	draw_circle(Vector2.ZERO, radius + 4.0, Color("#734b2b"))
	draw_circle(Vector2.ZERO, radius, color)
	if state == CookingState.BURNT:
		draw_line(Vector2(-45,-45), Vector2(45,45), Color("#e78462"), 8)
		draw_line(Vector2(-45,45), Vector2(45,-45), Color("#e78462"), 8)
	var ingredients := recipe()
	for index in ingredients.size():
		var angle := TAU * index / maxf(ingredients.size(), 1)
		var offset := Vector2(cos(angle), sin(angle)) * 44.0 if ingredients.size() > 1 else Vector2.ZERO
		draw_texture_rect(DATA.find(ingredients[index]).texture, Rect2(offset - Vector2(24,24), Vector2(48,48)), false)
