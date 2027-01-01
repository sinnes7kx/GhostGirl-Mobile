extends Node2D
## A spell does not create unlimited power; it changes the channel of this
## existing source. The same projectile can toggle it again at any time.
const FITTINGS := preload("res://art/fittings.gd")
signal route_changed(upper: bool)
@export var upper := true
var _angle := -PI/4.0
func _ready() -> void:
	_angle = -PI/4.0 if upper else PI/4.0
	add_to_group("moon_orb_target")
	set_process(false)

func can_receive_moonlight() -> bool:
	return true

func receive_moonlight() -> bool:
	upper = not upper
	set_process(true)
	queue_redraw()
	route_changed.emit(upper)
	return true

func _process(delta: float) -> void:
	var target := -PI/4.0 if upper else PI/4.0
	_angle = move_toward(_angle,target,delta*5.0)
	queue_redraw()
	if is_equal_approx(_angle,target):
		set_process(false)

func _draw() -> void:
	FITTINGS.mirror(self,_angle)
	var font := preload("res://art/fonts/Lora.ttf")
	draw_string(font,Vector2(-78,-60),"CROWN" if upper else "GALLERY",HORIZONTAL_ALIGNMENT_CENTER,156,19,Color("e6cafa"))
