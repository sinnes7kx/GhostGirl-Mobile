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
var running := false
var elapsed := 0.0
var phase := 0.0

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

func _physics_process(delta: float) -> void:
	if not running:
		return
	elapsed = fposmod(elapsed + delta, PERIOD)
	if elapsed < DWELL:
		phase = 0.0
	elif elapsed < DWELL + CROSS:
		phase = smoothstep(0.0, 1.0, (elapsed - DWELL) / CROSS)
	elif elapsed < 2.0 * DWELL + CROSS:
		phase = 1.0
	else:
		phase = 1.0 - smoothstep(0.0, 1.0, (elapsed - 2.0 * DWELL - CROSS) / CROSS)
	position = point_at(phase)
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
