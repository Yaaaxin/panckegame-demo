extends Control
## Only a visual placeholder; cooking rules live in Pancake.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, 140, Color("#987655"))
	draw_circle(center, 132, Color("#151b20"))
	draw_circle(center, 118, Color("#293036"))
	draw_rect(Rect2(center + Vector2(130,-12), Vector2(48,24)), Color("#987655"))
