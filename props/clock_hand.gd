class_name ClockHand
extends AnimatableBody2D
## The hand moves its horizontal, rideable footplate along a real circular arc.
const ARM := preload("res://art/clockwork_nave/minute_hand.png")
const DECK := preload("res://art/clockwork_nave/clock_deck.png")
@export var pivot := Vector2(965, 510)
@export var radius := 265.0
const START := PI - 0.32
const FINISH := TAU + 0.32
const DWELL := 5.0
const CROSS := 4.2
const PERIOD := 2.0 * (DWELL + CROSS)
const MOVING_SOUND := preload("res://effects/moving_sound.gd")
var _noise: Node
var running := false
var elapsed := 0.0
var phase := 0.0
var _destination := -1
var _moving := false
@onready var player: Player = get_parent().get_node("Player")

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(104, 18)
	shape.shape = rect
	shape.position = Vector2(0, 9)
	shape.one_way_collision = true
	add_child(shape)
	position = point_at(0.0)

func point_at(fraction: float) -> Vector2:
	var angle := lerpf(START, FINISH, fraction)
	return pivot + Vector2(cos(angle), sin(angle)) * radius

func has_rider() -> bool:
	return player.is_on_floor() and absf(player.global_position.x-global_position.x)<48.0 and absf(player.global_position.y-global_position.y)<4.0

func request_bank(right: bool) -> void:
	if running:
		_destination = 1 if right else 0

func _physics_process(delta: float) -> void:
	if not running:
		return
	if not _moving:
		if _destination == -1 and phase < 0.001 and has_rider():
			_destination = 1
		if _destination != -1 and absf(float(_destination)-phase)>0.001:
			_moving = true
			elapsed = 0.0
		else:
			_destination = -1
	if _moving:
		elapsed += delta
		var progress := smoothstep(0.0,1.0,clampf(elapsed/CROSS,0.0,1.0))
		phase = progress if _destination == 1 else 1.0-progress
		if elapsed >= CROSS:
			phase = float(_destination)
			_destination = -1
			_moving = false
	position = point_at(phase)
	if _moving and _noise==null:
		_noise = MOVING_SOUND.ride(self)
	if _noise!=null:
		_noise.call("moving",_moving,4.0*phase*(1.0-phase))
	queue_redraw()

func _draw() -> void:
	# The arm is artwork only. It cannot collide with Ghost Girl or the cargo.
	var hub := pivot - position
	var tip := Vector2(0, 9)
	var delta := tip - hub
	draw_set_transform(hub, delta.angle())
	draw_texture_rect(ARM, Rect2(0, -20, delta.length(), 40), false)
	draw_set_transform(Vector2.ZERO)
	draw_circle(hub, 18, Color("59453d"), true, -1.0, true)
	draw_arc(hub, 18, 0, TAU, 48, Color("d0b58a"), 2.5, true)
	draw_circle(hub, 7, Color("b08b60"), true, -1.0, true)
	draw_texture_rect(DECK, Rect2(-52, 0, 104, 24), false)
