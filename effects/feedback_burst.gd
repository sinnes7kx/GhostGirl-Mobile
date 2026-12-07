extends Node2D
## Deterministic short-lived cosmetic geometry, no physics or RNG.
var kind := "spell_hit"
var strength := 1.0
var _age := 0.0
var _duration := 0.58
func _ready() -> void:
	if kind in ["success","bridge","collect"]:
		_duration = 0.95
	elif kind in ["land","plate","throw"]:
		_duration = 0.30

func _process(delta: float) -> void:
	_age += delta
	if _age>=_duration:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var t := clampf(_age/_duration,0.0,1.0)
	var life := (1.0-t)*(1.0-t)
	# Skip subpixel geometry before its vertices become indistinguishable.
	if life<=0.015:
		return
	var mechanical := kind in ["gate","plate","support","land","throw","pickup"]
	var tint := Color("d0b38c") if mechanical else Color("e2bcff")
	if kind=="spell_miss":
		tint = Color("a99bbf")
	var scale_fx := clampf(strength,0.35,1.0)
	var reach := (56.0 if kind in ["bridge","success"] else 30.0)*scale_fx
	if not mechanical:
		draw_circle(Vector2.ZERO,reach*0.42,Color(tint,life*0.08))
		draw_arc(Vector2.ZERO,7.0+reach*t,0,TAU,36,Color(tint,life*0.32),1.4,true)
		draw_arc(Vector2.ZERO,5.0+reach*0.67*t,0,TAU,28,Color("fff0ff",life*0.16),1.0,true)
	for i in (5 if mechanical else 9):
		var angle := float(i)*TAU/(5.0 if mechanical else 9.0)
		var axis := Vector2.from_angle(angle)
		var side := axis.orthogonal()
		var dist := 4.0+reach*t*(0.62+float(i%4)*0.13)
		var p := axis*dist
		if mechanical:
			p.y = -absf(p.y)*0.65+12.0*t*t
		else:
			p.y -= 12.0*t
		var size := (1.5+float(i%3)*0.6)*life*scale_fx
		if mechanical:
			draw_circle(p,maxf(0.5,size),Color(tint,life*0.25))
		elif size>=0.15:
			draw_colored_polygon(PackedVector2Array([p+axis*size*2,p+side*size*0.65,p-axis*size*2,p-side*size*0.65]),Color(tint if i%3!=0 else Color("fff2fa"),life*0.48))
