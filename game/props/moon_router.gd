extends Node2D
## A spell does not create unlimited power; it changes the channel of this
## existing source. The same projectile can toggle it again at any time.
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
	draw_circle(Vector2.ZERO,39,Color("221a30"))
	draw_arc(Vector2.ZERO,38,0,TAU,48,Color("bca27b"),4,true)
	draw_circle(Vector2.ZERO,23,Color(0.78,0.61,1.0,0.12))
	var axis := Vector2.from_angle(_angle)
	draw_line(-axis*27.0,axis*27.0,Color("a58b76"),13,true)
	draw_line(-axis*27.0,axis*27.0,Color("e9d5fa"),6,true)
	for i in 8:
		var v := Vector2.from_angle(float(i)*TAU/8.0)
		draw_circle(v*38.0,2.4,Color("d8bc8d"))
	var font := ThemeDB.fallback_font
	draw_string(font,Vector2(-78,-53),"CROWN" if upper else "GALLERY",HORIZONTAL_ALIGNMENT_CENTER,156,20,Color("e6cafa"))
