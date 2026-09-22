extends Control
const UI = preload("res://scripts/ui/pixel_ui.gd")
@onready var hud = $HUD
@onready var orders = $OrderPanel
@onready var station = $CookingStation
@onready var next_customer_timer: Timer = $NextCustomerTimer
var coins := 0
var resolving := false
var feedback: Label

func _ready() -> void:
	UI.apply(self)
	feedback = UI.label_at(self, "照顾火候，按订单制作煎饼", Rect2(32, 684, 1216, 28), 20)
	station.dish_delivered.connect(deliver_order)
	station.dish_burned.connect(_on_burned)
	next_customer_timer.timeout.connect(_next_customer)
	orders.next_order()

func deliver_order(recipe: Array[String]) -> void:
	if resolving or station.pancake.state != station.PANCAKE.CookingState.FINISHED:
		return
	resolving = true
	station.set_locked(true)
	if orders.matches(recipe):
		coins += 10
		feedback.text = "订单完成！ +10"
		feedback.modulate = Color("#a9e895")
	else:
		coins = maxi(0, coins - 5)
		feedback.text = "订单错误！ -5"
		feedback.modulate = Color("#ff947d")
	hud.set_coins(coins)
	next_customer_timer.start()

func _on_burned() -> void:
	coins = maxi(0, coins - 5)
	hud.set_coins(coins)
	feedback.text = "煎饼焦了！ -5 · 拖入垃圾桶后为当前顾客重做"
	feedback.modulate = Color("#ff947d")

func _next_customer() -> void:
	resolving = false
	station.reset_station()
	orders.next_order()
	feedback.text = "新顾客来了！"
	feedback.modulate = Color.WHITE

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		station.cancel_drag()
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file("res://scenes/menu/start_menu.tscn")
