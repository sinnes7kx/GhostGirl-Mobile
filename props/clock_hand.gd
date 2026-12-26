class_name ClockHand
extends AnimatableBody2D
## The great clock. Moonlight turns the long hand a quarter; whatever stands on its deck rides
## along. The hour hand is only taken along, the other way round, while `coupled` says so.
signal arrived
const LONG := preload("res://art/clockwork_nave/great_minute_hand.png")
const SHORT := preload("res://art/clockwork_nave/great_hour_hand.png")
const DECK := preload("res://art/clockwork_nave/hand_footplate.png")
const BOSS := preload("res://art/clockwork_nave/throwing_cog.png")
const MOVING_SOUND := preload("res://effects/moving_sound.gd")
const LIGHT := preload("res://effects/interaction_light.gd")
const MOTION := preload("res://effects/cosmetic_motion.gd")
const WIDTH := 128.0
const AXLE := 60.0                 ## where the axle sits in both pictures
@export var pivot := Vector2(965, 510)
@export var radius := 265.0
@export_range(0.8, 5.0, 0.1) var turn_seconds := 1.9
## Quarters from twelve, clockwise: 0 XII, 1 III, 2 VI, 3 IX.
@export_range(0, 3) var minute_start := 3
@export_range(0, 3) var hour_start := 1
var running := true
var coupled := Callable()          ## asked once, as a turn begins
var minute := 0
var hour := 0
var turning := false
var hour_turning := false
var _again := false                ## one more moonbeam came while it was turning
var _elapsed := 0.0
var _shiver := Vector2.ZERO
var _warm := 0.0
var _clock := 0.0
var _noise: Node
@onready var player: Player = get_parent().get_node_or_null("Player") as Player

func _ready() -> void:
	minute = minute_start
	hour = hour_start
	collision_layer = 64
	collision_mask = 0
	sync_to_physics = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape == null:
		shape = CollisionShape2D.new()
		shape.name = "CollisionShape2D"
		add_child(shape)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(WIDTH, 18)
	shape.shape = rect
	shape.position = Vector2(0, 9)
	shape.one_way_collision = true
	position = point_at(float(minute))

func point_at(quarters: float) -> Vector2:
	return pivot + Vector2.from_angle((quarters - 1.0) * PI * 0.5) * radius

func at_minute() -> int:
	return posmod(minute, 4)

func at_hour() -> int:
	return posmod(hour, 4)

func midnight() -> bool:
	return not turning and at_minute() == 0 and at_hour() == 0

func is_coupled() -> bool:
	return coupled.is_valid() and bool(coupled.call())

func has_rider() -> bool:
	return player != null and player.is_on_floor() and absf(player.global_position.x - global_position.x) < WIDTH * 0.5 + 14.0 and absf(player.global_position.y - global_position.y) < 4.0

func can_turn() -> bool:
	return running and not _again

func request_turn() -> void:
	if not can_turn():
		return
	if turning:
		_again = true
	else:
		_begin()

func _begin() -> void:
	turning = true
	hour_turning = is_coupled()
	_elapsed = 0.0
	if not hour_turning:
		_shiver.y += 2.4           # it feels the tug, and stays

func _eased() -> float:
	var u := clampf(_elapsed / turn_seconds, 0.0, 1.0)
	return u * u * u * (u * (u * 6.0 - 15.0) + 10.0)

func minute_quarters() -> float:
	return float(minute) + (_eased() if turning else 0.0)

func hour_quarters() -> float:
	return float(hour) - (_eased() if turning and hour_turning else 0.0)

func _physics_process(delta: float) -> void:
	if turning:
		_elapsed += delta
		if _elapsed >= turn_seconds:
			minute += 1
			hour -= 1 if hour_turning else 0
			turning = false
			hour_turning = false
			_shiver.y += 1.3
			GameplayFeedback.play_at(self, "tock", global_position, 1.0, false)
			if has_rider():
				player.kick_camera(Vector2(0, 1), 0.35)
			arrived.emit()
			if _again:
				_again = false
				_begin()
	position = point_at(minute_quarters())
	if turning and _noise == null:
		_noise = MOVING_SOUND.ride(self)
	if _noise != null:
		_noise.call("moving", turning, 0.7)

func _process(delta: float) -> void:
	_clock += delta
	_shiver = MOTION.spring(_shiver, 0.0, delta, 420.0, 7.0)
	_warm = LIGHT.approach(_warm, 1.0 if is_coupled() else 0.0, delta, 0.5)
	queue_redraw()

func _draw() -> void:
	# Pictures only: nothing but the deck can carry her.
	var hub := pivot - position
	var half := Vector2.ONE * 0.5
	var way := (minute_quarters() - 1.0) * PI * 0.5
	var other := (hour_quarters() - 1.0) * PI * 0.5 + _shiver.x * 0.10
	LIGHT.halo(self, hub + Vector2.from_angle(other) * 105.0, Vector2(150, 150), Color("ffb98c"), _warm * 0.34)
	draw_set_transform(hub + Vector2(0, 5), other, half)
	draw_texture(SHORT, Vector2(-AXLE, -SHORT.get_height() * 0.5), Color(0.10, 0.05, 0.14, 0.35))
	draw_set_transform(hub, other, half)
	draw_texture(SHORT, Vector2(-AXLE, -SHORT.get_height() * 0.5), Color(0.74, 0.70, 0.84).lerp(Color(1.18, 1.04, 0.98), _warm))
	draw_set_transform(hub + Vector2(0, 7), way, half)
	draw_texture(LONG, Vector2(-AXLE, -LONG.get_height() * 0.5), Color(0.10, 0.05, 0.14, 0.35))
	draw_set_transform(hub, way, half)
	draw_texture(LONG, Vector2(-AXLE, -LONG.get_height() * 0.5))
	draw_set_transform(hub, way, Vector2.ONE * 66.0 / BOSS.get_width())
	draw_texture(BOSS, -BOSS.get_size() * 0.5)
	draw_set_transform(Vector2.ZERO)
	var breath := 0.75 + 0.25 * sin(_clock * 2.2)
	LIGHT.halo(self, hub, Vector2(74, 74), Color("c9a6ff"), (0.42 if can_turn() else 0.12) * breath)
	var tall := WIDTH * DECK.get_height() / DECK.get_width()
	draw_texture_rect(DECK, Rect2(-WIDTH * 0.5, -5, WIDTH, tall), false)
