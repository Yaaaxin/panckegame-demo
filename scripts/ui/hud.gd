extends Panel
const UI = preload("res://scripts/ui/pixel_ui.gd")
var coins_label: Label
var time_label: Label
var elapsed := 0.0

func _ready() -> void:
	UI.label_at(self, "Day 1  /  煎饼小摊", Rect2(16, 6, 300, 48), 24)
	coins_label = UI.label_at(self, "金币：0", Rect2(470, 6, 220, 48), 24)
	time_label = UI.label_at(self, "时间 00:00", Rect2(780, 6, 200, 48), 22)
	UI.label_at(self, "ESC 返回菜单", Rect2(1010, 6, 230, 48), 18)

func _process(delta: float) -> void:
	elapsed += delta
	var seconds := int(elapsed)
	time_label.text = "时间 %02d:%02d" % [floori(seconds / 60.0), seconds % 60]

func set_coins(value: int) -> void:
	coins_label.text = "金币：%d" % value
