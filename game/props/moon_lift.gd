class_name MoonLift
extends AnimatableBody2D
## A repeatable, spell-powered lift. Only the deck is solid; rails are scenery.
@export var lower_y := 962.0
@export var upper_y := 430.0
const DECK := preload("res://art/clockwork_nave/clock_deck.png")
const TRAVEL := 3.6
const DWELL := 5.0
@export_range(0.1,30.0,0.1) var travel_seconds := TRAVEL
@export_range(0.0,60.0,0.1) var dwell_seconds := DWELL
@export var deck_texture: Texture2D
@export var initially_powered := false
var powered := false
var phase := 0.0
var _state := 0 # bottom, ascending, top, descending
var _time := 0.0
@onready var player: Player = get_parent().get_node("Player")
func _ready() -> void:
	powered = initially_powered
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(150, 18)
	shape.shape = rect
	shape.position = Vector2(0, 9)
	shape.one_way_collision = true
	add_child(shape)
	position.y = lower_y
func enable_lift() -> void:
	powered = true
	queue_redraw()

func disable_lift() -> void:
	powered = false
	queue_redraw()

func reset_to_bottom() -> void:
	powered = false
	phase = 0.0
	_state = 0
	_time = 0.0
	position.y = lower_y
	queue_redraw()
func has_rider() -> bool:
	return player.is_on_floor() and absf(player.global_position.x - global_position.x) < 70.0 and absf(player.global_position.y - global_position.y) < 4.0
func _physics_process(delta: float) -> void:
	if not powered:
		return
	match _state:
		0:
			if has_rider():
				_state = 1
				_time = 0.0
		1:
			_time += delta
			phase = smoothstep(0.0, 1.0, clampf(_time / travel_seconds, 0.0, 1.0))
			if _time >= travel_seconds:
				_state = 2
				_time = 0.0
		2:
			if has_rider():
				_time = 0.0
			else:
				_time += delta
			if _time >= dwell_seconds:
				_state = 3
				_time = 0.0
		3:
			_time += delta
			phase = 1.0 - smoothstep(0.0, 1.0, clampf(_time / travel_seconds, 0.0, 1.0))
			if _time >= travel_seconds:
				_state = 0
				_time = 0.0
	position.y = lerpf(lower_y, upper_y, phase)
	queue_redraw()
func _draw() -> void:
	draw_texture_rect(deck_texture if deck_texture!=null else DECK, Rect2(-75, 0, 150, 28), false)
	var color := Color("d0c0ec") if powered else Color("655a70")
	draw_arc(Vector2(0, 14), 8, 0, TAU, 24, color, 2, true)
