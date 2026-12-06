class_name HookRing
extends Node2D
## A brass ring on a chain from the ceiling. The Rose Hook latches here to swing.

@export var chain_length := 260.0
var highlighted := false:
	set(v):
		highlighted = v
		queue_redraw()
var _t := 0.0


func _ready() -> void:
	add_to_group("hook_target")


func _process(delta: float) -> void:
	if highlighted:
		_t += delta
		queue_redraw()


func _draw() -> void:
	for y in range(int(-chain_length), -14, 10):
		draw_circle(Vector2(0, y), 2.0, Color("6b5f78"))
	if highlighted:
		var pulse := 0.5 + 0.5 * sin(_t * 5.0)
		draw_circle(Vector2.ZERO, 34.0 + pulse * 6.0, Color(0.95, 0.78, 0.88, 0.16))
		draw_arc(Vector2.ZERO, 30.0, 0, TAU, 32, Color(0.95, 0.78, 0.88, 0.8), 2.0)
	draw_arc(Vector2.ZERO, 16.0, 0, TAU, 32, Color("c9a96e"), 5.0)
