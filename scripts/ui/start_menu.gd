extends Control
const UI = preload("res://scripts/ui/pixel_ui.gd")
var start_button: Button
var settings_button: Button
var quit_button: Button
var notice: Label

func _ready() -> void:
	UI.apply(self)
	UI.panel_at(self, Rect2(350, 92, 580, 540))
	UI.label_at(self, "JIANG BING  /  STREET KITCHEN", Rect2(350, 115, 580, 40), 18)
	UI.label_at(self, "煎 饼 小 摊", Rect2(350, 166, 580, 88), 52)
	UI.label_at(self, "一张饼，一份热气腾腾的小生意", Rect2(350, 255, 580, 42), 20)
	start_button = UI.button_at(self, "开始游戏", Rect2(470, 330, 340, 64))
	settings_button = UI.button_at(self, "设置", Rect2(470, 410, 340, 64))
	quit_button = UI.button_at(self, "退出", Rect2(470, 490, 340, 64))
	notice = UI.label_at(self, "", Rect2(350, 565, 580, 40), 18)
	start_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/game/game.tscn"))
	settings_button.pressed.connect(func(): notice.text = "设置功能开发中")
	quit_button.pressed.connect(func(): get_tree().quit())
	UI.label_at(self, "料理经营原型  ·  鼠标操作", Rect2(0, 660, 1280, 32), 18)

