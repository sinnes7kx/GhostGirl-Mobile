class_name MoonRelay
extends "res://props/moon_prism.gd"
## A carryable crystal. Set it down in light and it shines on all it can see.

func _ready() -> void:
	super._ready()
	add_to_group("moon_relay")

func settled() -> bool:
	return not freeze and not _respawning and modulate.a > 0.95 and linear_velocity.length() < 30.0
