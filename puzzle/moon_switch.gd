class_name MoonSwitch
extends Node2D

## A moon seal that flips every time an orb strikes it. Several seals can share
## one state through `shared_with`.

signal flipped(on: bool)
const GLOW := preload("res://art/effects/moon_glow.tres")

@export var on := false
@export var one_shot := false
@export var shared_with: NodePath

var _turn := 0.0
var _flash := 0.0

func _ready() -> void:
	add_to_group("moon_orb_target")
	_turn = 1.0 if is_powered() else 0.0

func _source() -> MoonSwitch:
	return get_node_or_null(shared_with) as MoonSwitch if not shared_with.is_empty() else null

func is_powered() -> bool:
	var source := _source()
	return source.is_powered() if source != null else on

func can_receive_moonlight() -> bool:
	return not (one_shot and is_powered())

func receive_moonlight() -> bool:
	if not can_receive_moonlight():
		return false
	_flash = 1.0
	var source := _source()
	if source != null:
		source.receive_moonlight()
	else:
		on = not on
		flipped.emit(on)
	return true

func _process(delta: float) -> void:
	_turn = move_toward(_turn, 1.0 if is_powered() else 0.0, delta * 4.0)
	_flash = move_toward(_flash, 0.0, delta * 2.0)
	queue_redraw()

func _draw() -> void: 
	var ink := Color("bcd0ff").lerp(Color("ffd08c"), _turn)
	draw_texture_rect(GLOW, Rect2(-62, -62, 124, 124), false, Color(ink, 0.38 + _flash * 0.5))
	draw_circle(Vector2.ZERO, 27, Color("1f1830"))
	draw_arc(Vector2.ZERO, 27, 0, TAU, 48, Color("b89b78"), 3.0, true)
	for i in 8:
		var axis := Vector2.from_angle(float(i) * TAU / 8.0)
		draw_line(axis * 27.0, axis * (35.0 if i % 2 == 0 else 31.0), Color("b89b78"), 2.5, true)
	# The crescent waxes to one side or wanes to the other.
	draw_circle(Vector2.ZERO, 16, ink)
	draw_circle(Vector2(lerpf(9.0, -9.0, _turn), 0), 14, Color("1f1830"))
