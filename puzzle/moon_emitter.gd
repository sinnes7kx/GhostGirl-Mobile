class_name MoonEmitter
extends Node2D
## A lens in the wall that throws one straight moonbeam.
const OPTICS := preload("res://art/reflections/optics_source.gd")
@export var facing := LookingGlass.Facing.RIGHT
@export var powered := true
var _clock := 0.0

func _ready() -> void:
	add_to_group("moon_emitter")

func set_powered(value: bool) -> void:
	powered = value

func is_powered() -> bool:
	return powered

func direction() -> Vector2:
	return LookingGlass.NORMALS[facing]

func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()

func _draw() -> void:
	draw_circle(Vector2.ZERO, 25, Color("231b31"))
	draw_arc(Vector2.ZERO, 24, 0, TAU, 40, Color("b99a72"), 4.0, true)
	draw_circle(Vector2.ZERO, 14, Color("f1eaff") if powered else Color("5b5070"))
	var axis := direction()
	draw_colored_polygon(PackedVector2Array([axis * 34.0, axis * 22.0 + axis.orthogonal() * 9.0, axis * 22.0 - axis.orthogonal() * 9.0]), Color("d3b487"))
	if powered:
		OPTICS.glow(self, Vector2.ZERO, Vector2(104, 104), 0.5 + 0.08 * sin(_clock * 2.0))
