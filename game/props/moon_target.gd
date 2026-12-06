class_name MoonTarget
extends Node2D
## Reusable, repeatable projectile receiver. Connect activated in the editor,
## or bind a controller callback and condition for an existing puzzle.
signal activated
@export var enabled := true
@export var show_marker := true
var condition := Callable()
var action := Callable()

func _ready() -> void:
	add_to_group("moon_orb_target")

func can_receive_moonlight() -> bool:
	return enabled and (not condition.is_valid() or bool(condition.call()))

func receive_moonlight() -> bool:
	if not can_receive_moonlight():
		return false
	if action.is_valid():
		action.call()
	activated.emit()
	return true

func _draw() -> void:
	if not show_marker:
		return
	draw_circle(Vector2.ZERO,14,Color("282031"))
	draw_arc(Vector2.ZERO,14,0,TAU,32,Color("bfb4cf"),1.5,true)
	draw_colored_polygon(PackedVector2Array([Vector2(0,-8),Vector2(5,0),Vector2(0,8),Vector2(-5,0)]),Color("d9bdf5"))
