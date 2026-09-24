extends RefCounted
## All runtime textures and original Raven paths live here.
const ITEMS = [
	{"id": "batter", "display_name": "面糊", "texture": preload("res://assets/game/ingredients/bread.png"), "source": "res://assets/sprites/Separated Files/16x16/fa514.png"},
	{"id": "egg", "display_name": "煎蛋", "texture": preload("res://assets/game/ingredients/egg.png"), "source": "res://assets/sprites/Separated Files/16x16/fa487.png"},
	{"id": "meat", "display_name": "肉", "texture": preload("res://assets/game/ingredients/meat.png"), "source": "res://assets/sprites/Separated Files/16x16/fa481.png"},
	{"id": "vegetable", "display_name": "蔬菜", "texture": preload("res://assets/game/ingredients/vegetable.png"), "source": "res://assets/sprites/Separated Files/16x16/fa445.png"},
	{"id": "sauce", "display_name": "酱料", "texture": preload("res://assets/game/ingredients/sauce.png"), "source": "res://assets/sprites/Separated Files/16x16/fa469.png"},
	{"id": "cheese", "display_name": "奶酪", "texture": preload("res://assets/game/ingredients/extra.png"), "source": "res://assets/sprites/Separated Files/16x16/fa497.png"},
]

static func find(id: String) -> Dictionary:
	for item in ITEMS:
		if item.id == id:
			return item
	return {}
