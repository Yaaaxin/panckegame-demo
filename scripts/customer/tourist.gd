extends Node2D
## Owns movement, facing and animation. Queue owns orders and settlement.
const Catalog = preload("res://scripts/customer/character_catalog.gd")
enum State { ENTERING, QUEUING, MOVING_IN_QUEUE, TURNING, ORDERING, LEAVING }
var state: int = State.ENTERING
var facing := "front"
var config: Dictionary
var customer: Dictionary
var target_x := 1660.0
var is_front := false
var has_ordered := false
var turn_elapsed := 0.0
var turn_count := 0
var exit_finished := false
var paused := false
var highlighted := false
var happy_time := 0.0
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var bubble: Node2D = $OrderBubble

func configure(data: Dictionary) -> void:
	customer = data
	config = Catalog.CHARACTERS[data.character_id]
	# configure() also works before adding the scene to a tree.
	sprite = $AnimatedSprite2D
	bubble = $OrderBubble
	sprite.sprite_frames = Catalog.frames_for(data.character_id)
	sprite.frame_changed.connect(align_frame)
	position = Vector2(1660, 670)
	facing = "back" if config.behavior_type == "back_entry" else "left"
	data["state"] = "ENTERING"
	data["facing"] = facing
	data["ordering"] = false
	play("walk_" + facing)
	bubble.visible = false
	bubble.customer = customer

func set_queue_target(index: int, x: float) -> void:
	is_front = index == 0
	target_x = x
	if state == State.LEAVING:
		return
	if absf(position.x - target_x) > 0.01 and state != State.ENTERING:
		state = State.MOVING_IN_QUEUE
		# A turn interrupted by queue movement is retried only before first ordering.
		turn_elapsed = 0.0
		facing = "back" if config.behavior_type == "back_entry" and not has_ordered else "left"
		play("walk_" + facing)
	customer["state"] = State.keys()[state]
	customer["facing"] = facing
	refresh_visuals()

func sync_position(x: float, delta: float) -> void:
	if paused:
		return
	position.x = x
	if state == State.LEAVING:
		exit_finished = position.x <= -200.0
		return
	if at_target():
		if config.behavior_type == "back_entry" and not has_ordered:
			if is_front:
				turn_to_front()
			else:
				state = State.QUEUING
				facing = "back"
				play("idle_back")
		else:
			begin_ordering()
	else:
		state = State.MOVING_IN_QUEUE if not state == State.ENTERING else State.ENTERING
		facing = "back" if config.behavior_type == "back_entry" and not has_ordered else "left"
		play("walk_" + facing)
	if state == State.TURNING:
		turn_elapsed += delta
		var progress := turn_elapsed / float(config.turn_seconds)
		if progress >= 1.0:
			begin_ordering()
		elif progress >= 2.0 / 3.0:
			facing = "front"
			play("idle_front")
		elif progress >= 1.0 / 3.0:
			facing = "left"
			play("idle_left")
	customer["state"] = State.keys()[state]
	customer["facing"] = facing

func advance(delta: float) -> void:
	if paused:
		return
	happy_time = maxf(0, happy_time - delta)
	if state == State.LEAVING:
		position.x = move_toward(position.x, -200.0, float(config.leave_speed) * delta)
		exit_finished = position.x <= -200.0
	elif state in [State.ENTERING, State.MOVING_IN_QUEUE]:
		position.x = move_toward(position.x, target_x, float(config.move_speed) * delta)
		if at_target():
			if config.behavior_type == "back_entry" and not has_ordered:
				state = State.QUEUING
				facing = "back"
				play("idle_back")
				if is_front:
					turn_to_front()
			else:
				begin_ordering()
	elif state == State.QUEUING and is_front:
		turn_to_front()
	elif state == State.TURNING:
		turn_elapsed += delta
		var progress := turn_elapsed / float(config.turn_seconds)
		if progress >= 1.0:
			begin_ordering()
		elif progress >= 2.0 / 3.0:
			facing = "front"
			play("idle_front")
		elif progress >= 1.0 / 3.0:
			facing = "left"
			play("idle_left")
	refresh_visuals()
	customer["state"] = State.keys()[state]
	customer["facing"] = facing

func at_target() -> bool:
	return absf(position.x - target_x) < 0.01

func accepts_food() -> bool:
	return not paused and state == State.ORDERING and at_target()

func turn_to_front() -> void:
	if has_ordered or state == State.TURNING or not at_target() or not is_front:
		return
	state = State.TURNING
	turn_elapsed = 0.0
	turn_count += 1
	facing = "back"
	play("idle_back")
	refresh_visuals()

func begin_ordering() -> void:
	state = State.ORDERING
	has_ordered = true
	facing = "front"
	play("idle_front")
	customer["state"] = "ORDERING"
	customer["facing"] = facing
	customer["ordering"] = true
	refresh_visuals()

func leave() -> void:
	state = State.LEAVING
	facing = "left" # Preserve the existing left-hand exit.
	play("walk_left")
	customer["state"] = "LEAVING"
	customer["facing"] = facing
	customer["ordering"] = false
	refresh_visuals()

func set_paused(value: bool) -> void:
	paused = value
	sprite.speed_scale = 0.0 if value else 1.0

func play(animation: String) -> void:
	if sprite.animation != animation or not sprite.is_playing():
		sprite.play(animation)
	align_frame()

func align_frame() -> void:
	var frame: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if frame == null:
		return
	# Different source silhouettes have different heights. Anchor all feet at y=0.
	sprite.scale = Vector2.ONE * float(config.display_height) / frame.get_height()
	sprite.offset = Vector2(-frame.get_width() / 2.0, -frame.get_height())

func refresh_visuals() -> void:
	bubble.visible = state == State.ORDERING
	bubble.queue_redraw()
	queue_redraw()

func hit_rect() -> Rect2:
	return Rect2(position - Vector2(105, 270), Vector2(210, 270))

func _draw() -> void:
	if highlighted and accepts_food():
		draw_rect(Rect2(-105, -270, 210, 270), Color(1, 0.85, 0.3, 0.15))
		draw_rect(Rect2(-105, -270, 210, 270), Color("#f4c366"), false, 3)
	if happy_time > 0 and state != State.LEAVING:
		draw_string(preload("res://scripts/ui/stall_style.gd").font(), Vector2(80, -240), "♥", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#d35043"))
