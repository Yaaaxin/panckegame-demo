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
	feedback = UI.label_at(self, "按订单选择食材，然后提交", Rect2(80, 660, 1120, 44), 24)
	station.submit_requested.connect(submit_order)
	next_customer_timer.timeout.connect(_next_customer)
	orders.next_order()

func submit_order() -> void:
	if resolving:
		return
	resolving = true
	station.set_locked(true)
	if orders.matches(station.current_dish):
		coins += 10
		feedback.text = "订单正确！订单完成！ +10"
		feedback.modulate = Color("#a9e895")
	else:
		coins = maxi(0, coins - 5)
		feedback.text = "订单错误！ -5"
		feedback.modulate = Color("#ff947d")
	hud.set_coins(coins)
	next_customer_timer.start()

func _next_customer() -> void:
	resolving = false
	station.set_locked(false)
	station.clear_dish()
	orders.next_order()
	feedback.text = "新顾客来了！请按订单添加食材"
	feedback.modulate = Color.WHITE

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file("res://scenes/menu/start_menu.tscn")

