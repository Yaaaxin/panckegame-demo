extends RefCounted
## Measured opaque body bounds, not an equal subdivision of the source images.
## Rectangles include a two-pixel transparent margin and exclude kun's sheet labels.
const CHARACTERS := {
	"lbw": {
		"id": "lbw", "texture": preload("res://assets/visual/lbw.png"),
		"spawn_weight": 55, "behavior_type": "standard", "move_speed": 310.0,
		"leave_speed": 440.0, "animation_fps": 8.0, "display_height": 250.0,
		"special_payment_multiplier": 1.0,
		"animation_mapping": {
			"front": [Rect2(97,40,214,283), Rect2(407,40,202,290), Rect2(703,40,204,289), Rect2(1007,40,205,290)],
			"back": [Rect2(103,342,200,268), Rect2(414,337,192,276), Rect2(710,335,195,279), Rect2(1016,335,197,277)],
			"left": [Rect2(94,618,209,269), Rect2(403,618,203,266), Rect2(702,618,206,268), Rect2(1013,618,201,270)],
			"right": [Rect2(97,895,199,267), Rect2(400,896,202,265), Rect2(707,896,206,267), Rect2(1016,897,196,266)]
		}
	},
	"kun": {
		"id": "kun", "texture": preload("res://assets/visual/kun.png"),
		"spawn_weight": 40, "behavior_type": "back_entry", "move_speed": 310.0,
		"leave_speed": 440.0, "animation_fps": 8.0, "display_height": 250.0,
		"turn_seconds": 0.6, "special_payment_multiplier": 1.0,
		"animation_mapping": {
			"front": [Rect2(311,62,166,257), Rect2(311,326,166,249), Rect2(311,578,166,235), Rect2(317,817,157,204)],
			"back": [Rect2(606,62,162,257), Rect2(606,326,161,249), Rect2(608,578,157,236), Rect2(612,817,148,204)],
			"left": [Rect2(909,63,166,256), Rect2(907,329,162,246), Rect2(907,583,161,234), Rect2(909,821,156,200)],
			"right": [Rect2(1209,62,165,256), Rect2(1209,326,165,249), Rect2(1209,583,165,234), Rect2(1211,821,157,200)]
		}
	},
	"mizijun": {
		"id": "mizijun", "texture": preload("res://assets/visual/mizijun.png"),
		"spawn_weight": 5, "behavior_type": "bulk_order", "move_speed": 310.0,
		"leave_speed": 440.0, "animation_fps": 8.0, "display_height": 250.0,
		"order_quantity": 50, "special_payment_multiplier": 2.0,
		"animation_mapping": {
			"front": [Rect2(101,35,182,257), Rect2(408,35,181,252), Rect2(713,38,180,260), Rect2(1023,35,178,257)],
			"back": [Rect2(100,320,184,251), Rect2(408,320,181,255), Rect2(713,324,181,254), Rect2(1022,321,180,254)],
			"left": [Rect2(71,605,202,259), Rect2(386,603,209,257), Rect2(700,603,209,258), Rect2(1012,603,205,258)],
			"right": [Rect2(86,893,204,259), Rect2(397,893,207,259), Rect2(706,893,207,259), Rect2(1015,893,209,259)]
		}
	}
}
static var frame_cache: Dictionary = {}

static func config(id: String) -> Dictionary:
	return CHARACTERS.get(id, CHARACTERS["lbw"])

static func pick(rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for config in CHARACTERS.values():
		total += float(config.spawn_weight)
	var ticket := rng.randf() * total
	for id in CHARACTERS:
		ticket -= float(CHARACTERS[id].spawn_weight)
		if ticket < 0:
			return id
	return CHARACTERS.keys().back()

static func frames_for(id: String) -> SpriteFrames:
	if frame_cache.has(id):
		return frame_cache[id]
	var config: Dictionary = CHARACTERS[id]
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for direction in config.animation_mapping:
		for prefix in ["walk_", "idle_"]:
			var animation: String = prefix + direction
			frames.add_animation(animation)
			frames.set_animation_speed(animation, config.animation_fps)
			frames.set_animation_loop(animation, prefix == "walk_")
			var regions: Array = config.animation_mapping[direction]
			for index in (regions.size() if prefix == "walk_" else 1):
				var atlas := AtlasTexture.new()
				atlas.atlas = config.texture
				atlas.region = regions[index]
				atlas.filter_clip = true
				frames.add_frame(animation, atlas)
	frame_cache[id] = frames
	return frames
