class_name MoonEmitter
extends Node2D
## A lens in the wall that throws one straight moonbeam.
const OPTICS := preload("res://art/reflections/optics_source.gd")
const FITTINGS := preload("res://art/fittings.gd")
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
	var axis := direction()
	if powered:
		OPTICS.glow(self, axis * 8.0, Vector2(112, 112), 0.5 + 0.08 * sin(_clock * 2.0))
	FITTINGS.lens(self, Vector2.ZERO, axis, 66.0, Color.WHITE if powered else Color(0.52, 0.48, 0.62))
