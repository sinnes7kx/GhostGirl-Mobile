extends Node2D
## Permanent, one-use puzzle rune. No timers and no resource cost.
signal illuminated
const LIGHT := preload("res://effects/interaction_light.gd")
var active := false
@export var unlocked := true
var _bloom := 0.0

func _ready() -> void:
	add_to_group("moon_orb_target")
	set_process(false)

func unlock() -> void:
	unlocked = true
	queue_redraw()

func lock() -> void:
	unlocked = false
	queue_redraw()

func is_powered() -> bool:
	return active

func can_receive_moonlight() -> bool:
	return unlocked and not active

func receive_moonlight() -> bool:
	if not can_receive_moonlight():
		return false
	active = true
	_bloom = 1.0
	set_process(true)
	queue_redraw()
	illuminated.emit()
	return true

func _process(delta: float) -> void:
	_bloom = maxf(0.0,_bloom-delta*1.6)
	queue_redraw()
	if _bloom <= 0.0:
		set_process(false)

func _draw() -> void:
	var ink := Color("efd6ff") if active else (Color("a99ac6") if unlocked else Color("52485e"))
	draw_circle(Vector2.ZERO,32,Color("211a30"))
	draw_arc(Vector2.ZERO,30,0,TAU,48,Color("b89b78"),3.0,true)
	draw_arc(Vector2.ZERO,24,0,TAU,48,ink,1.5,true)
	if active:
		LIGHT.halo(self,Vector2.ZERO,Vector2(118,118),Color("bfa3ec"),0.40+_bloom*0.28)
	for i in 6:
		var axis := Vector2.from_angle(float(i)*TAU/6.0)
		draw_line(axis*30.0,axis*36.0,Color("b89b78"),3.0,true)
	draw_arc(Vector2.ZERO,13,PI*0.25,PI*1.75,32,ink,3.0,true)
	draw_circle(Vector2(5,-3),6,Color("211a30"))
	if _bloom>0.0:
		draw_arc(Vector2.ZERO,35.0+(1.0-_bloom)*42.0,0,TAU,48,Color(ink,_bloom*0.75),2.0,true)
