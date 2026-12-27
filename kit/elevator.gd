class_name KitElevator
extends "res://props/reflection_lift.gd"
## An elevator measured from where it stands: put it on the lower floor and say
## how many tiles it climbs. Step on to ride; a spell at either landing calls it.
@export_range(1, 40) var rise_tiles := 4

func _ready() -> void:
	lower_y = position.y
	upper_y = position.y - float(rise_tiles) * 64.0
	super()
