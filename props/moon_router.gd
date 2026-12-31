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
	draw_texture_rect(FITTINGS.GLOW,Rect2(-58,-58,116,116),false,Color(0.77,0.60,1.0,0.34))
	# The frame's own foot ends at the ring, so it hangs on the wall.
	draw_texture_rect_region(FITTINGS.FRAME,Rect2(-49,-53,98,99),Rect2(0,0,420,424))
	draw_set_transform(Vector2.ZERO,_angle)
	draw_texture_rect(FITTINGS.BLADE,Rect2(-36,-10,72,20),false,Color(1.12,1.06,1.16))
	draw_set_transform(Vector2.ZERO)
	var font := preload("res://art/fonts/Lora.ttf")
	draw_string(font,Vector2(-78,-60),"CROWN" if upper else "GALLERY",HORIZONTAL_ALIGNMENT_CENTER,156,19,Color("e6cafa"))
