extends Control
const Style = preload("res://scripts/ui/stall_style.gd")
const BACKGROUND = preload("res://assets/visual/street.png")
var chinese_font := Style.font()
var notice := "升级设备和增加菜品暂未开放"
var coins := 0
var served := 0

func _ready() -> void:
	coins = int(get_tree().get_meta("coins", 0))
	served = int(get_tree().get_meta("served", 0))
	Style.button(self, "开 始 营 业  →", Rect2(568, 554, 400, 72), func(): get_tree().change_scene_to_file("res://scenes/game/game.tscn"))
	Style.button(self, "升级设备 · 敬请期待", Rect2(568, 655, 400, 56), func(): show_notice("升级设备：目前仅为占位，暂不扣除金币"))
	Style.button(self, "增加菜品 · 敬请期待", Rect2(568, 729, 400, 56), func(): show_notice("增加菜品：目前只经营煎饼果子和烤肠"))
	queue_redraw()

func show_notice(value: String) -> void:
	notice = value
	queue_redraw()

func label(text: String, y: float, font_size: int, color: Color = Style.INK) -> void:
	draw_string(chinese_font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, 1536, font_size, color)

func _draw() -> void:
	draw_texture_rect(BACKGROUND, Rect2(0, 0, 1536, 1024), false)
	draw_rect(Rect2(0, 0, 1536, 1024), Color(0.14, 0.09, 0.04, 0.22))
	draw_style_box(Style.box(Color("#513722"), 32), Rect2(471, 180, 608, 706))
	draw_style_box(Style.box(Style.CREAM, 30, Color("#b7854e")), Rect2(464, 170, 608, 706))
	label("游山玩水 · 吃点好的", 240, 22, Color("#997143"))
	label("景 区 小 食 铺", 325, 48)
	label("营业前的小憩", 378, 24, Color("#866648"))
	draw_line(Vector2(560, 405), Vector2(976, 405), Color("#d1ad79"), 2)
	label("今日招牌   煎饼果子 / 烤肠", 460, 26)
	label("收入 %d 元     已接待 %d 位游客" % [coins, served], 509, 22, Style.GREEN)
	label(notice, 835, 19, Color("#997143"))
	label("鼠标拖拽食材与成品 · Esc 暂停 · 收摊后可再次营业", 946, 22, Style.CREAM)
