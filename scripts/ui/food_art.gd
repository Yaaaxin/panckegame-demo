extends RefCounted
## Only the five selected, tracked Ghost sprites are loaded at runtime.
const ICONS := {
	"pancake": preload("res://assets/game/ghost_food/79_pancakes.png"),
	"sausage": preload("res://assets/game/ghost_food/54_hotdog.png"),
	"fried_egg": preload("res://assets/game/ghost_food/38_friedegg.png"),
	"wrap": preload("res://assets/game/ghost_food/18_burrito.png"),
	"meat": preload("res://assets/game/ghost_food/95_steak.png")
}
const NAMES := {"pancake": "煎饼", "sausage": "烤肠", "fried_egg": "煎蛋"}
const PRICES = preload("res://scripts/systems/snack_menu.gd").PRICES

static func icon(canvas: CanvasItem, kind: String, point: Vector2, magnification: int = 3) -> void:
	var texture: Texture2D = ICONS[kind]
	var dimensions := texture.get_size() * maxi(1, magnification)
	canvas.draw_texture_rect(texture, Rect2((point - dimensions / 2).round(), dimensions), false)

static func food(canvas: CanvasItem, kind: String, point: Vector2, magnification: int = 3, pancake_stage: int = 0) -> void:
	if kind == "pancake":
		icon(canvas, "wrap", point, magnification)
	elif ICONS.has(kind):
		icon(canvas, kind, point, magnification)
	elif kind in ["plain", "flat"]:
		# A single crepe, with explicit layers matching the existing recipe stages.
		canvas.draw_rect(Rect2(point - Vector2(52, 32), Vector2(104, 64)), Color("#c38b3f"))
		canvas.draw_rect(Rect2(point - Vector2(44, 36), Vector2(88, 72)), Color("#f5cc75"))
		if kind == "flat" and pancake_stage >= 2:
			icon(canvas, "meat", point, 2)
		if kind == "flat" and pancake_stage >= 3:
			vegetables(canvas, point + Vector2(0, 16))
	elif kind == "vegetable":
		vegetables(canvas, point)
	elif kind == "egg":
		# The pack has a fried egg, but no raw shell egg: draw a small pixel shell.
		canvas.draw_rect(Rect2(point - Vector2(16, 24), Vector2(32, 48)), Color("#8d603f"))
		canvas.draw_rect(Rect2(point - Vector2(20, 12), Vector2(40, 32)), Color("#f6dfb1"))
		canvas.draw_rect(Rect2(point - Vector2(12, 24), Vector2(24, 48)), Color("#f6dfb1"))
		canvas.draw_rect(Rect2(point - Vector2(8, 16), Vector2(8, 12)), Color("#fff3d3"))
	elif kind in ["raw", "skewered", "skewer"]:
		if kind != "raw":
			canvas.draw_rect(Rect2(point + Vector2(-4, -44), Vector2(8, 92)), Color("#e5bd7e"))
		if kind != "skewer":
			canvas.draw_rect(Rect2(point + Vector2(-16, -32), Vector2(32, 64)), Color("#9a4649"))
			canvas.draw_rect(Rect2(point + Vector2(-12, -36), Vector2(24, 72)), Color("#d87775"))
			canvas.draw_rect(Rect2(point + Vector2(-8, -28), Vector2(8, 52)), Color("#eda195"))

static func vegetables(canvas: CanvasItem, point: Vector2) -> void:
	for leaf in 5:
		canvas.draw_rect(Rect2(point + Vector2(-32 + leaf * 12, -12 + (leaf % 2) * 8), Vector2(16, 24)), Color("#80ad49") if leaf % 2 else Color("#4c803f"))

static func menu(canvas: CanvasItem, origin: Vector2, font: Font) -> void:
	canvas.draw_style_box(preload("res://scripts/ui/stall_style.gd").box(Color("#62482bea"), 2, Color("#c5985e")), Rect2(origin, Vector2(370, 94)))
	canvas.draw_string(font, origin + Vector2(12, 24), "今日菜单", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("#fff2d5"))
	var index := 0
	for kind in NAMES:
		var point := origin + Vector2(40 + index * 118, 58)
		icon(canvas, kind, point, 2)
		canvas.draw_string(font, point + Vector2(27, 5), NAMES[kind], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#fff2d5"))
		canvas.draw_string(font, point + Vector2(27, 25), "%d元" % PRICES[kind], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#f4c366"))
		index += 1
