extends Node2D
## Short-lived painted feedback: soft dust puffs for physical contacts, moonlit
## sparkles for magic and rose petals for rewards. Deterministic (no RNG),
## no physics, bounded by GameplayFeedback.MAX_BURSTS.
const PAINTED := preload("res://art/painted_texture_source.gd")
const GLOW := preload("res://art/clockwork_nave/lantern_glow.png")
const MECHANICAL := ["crate","crumble","bounce","launcher","gate","plate","support","land","throw","pickup","step_a","step_b","jump"]
const REWARD := ["success","collect","bridge"]
var kind := "spell_hit"
var strength := 1.0
var _age := 0.0
var _duration := 0.58
var _petal: Texture2D
var _star: Texture2D

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if kind in REWARD:
		_duration = 1.05
	elif kind in ["land","plate","throw"]:
		_duration = 0.42
	elif kind in ["crate","crumble","launcher"]:
		_duration = 0.62
	elif kind in ["pickup","gate","support"]:
		_duration = 0.36
	elif kind == "jump":
		_duration = 0.34
	_petal = PAINTED.particle("trail_rose_petals")
	_star = PAINTED.particle("trail_moon_dust")

func _process(delta: float) -> void:
	_age += delta
	if _age>=_duration:
		queue_free()
	else:
		queue_redraw()

## Cheap deterministic hash in [0,1) so each mote differs without RNG.
static func _h(i: int, salt: int) -> float:
	return fposmod(sin(float(i)*12.9898+float(salt)*78.233)*43758.5453,1.0)

func _sprite(tex: Texture2D, at: Vector2, extent: float, angle: float, tint: Color) -> void:
	var dims := tex.get_size()
	var size := dims/maxf(dims.x,dims.y)*extent
	draw_set_transform(at,angle)
	draw_texture_rect(tex,Rect2(-size*0.5,size),false,tint)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var t := clampf(_age/_duration,0.0,1.0)
	var ease_out := 1.0-pow(1.0-t,3.0)
	var life := (1.0-t)*(1.0-t)
	if life<=0.01:
		return
	var s := clampf(strength,0.35,1.0)
	if kind in MECHANICAL:
		_dust(t,ease_out,life,s)
	elif kind in REWARD:
		_reward(t,ease_out,life,s)
	else:
		_moonlight(t,ease_out,life,s)

## Low, wide puffs hugging the floor, plus a few grit flecks.
func _dust(t: float, e: float, life: float, s: float) -> void:
	var tint := Color(0.80,0.72,0.84)
	var heavy := kind in ["crate","crumble"]
	var count := 10 if heavy else (6 if kind!="pickup" else 4)
	var reach := (74.0 if heavy else (46.0 if kind in ["land","plate"] else 30.0))*s
	for i in count:
		var side := -1.0 if i%2==0 else 1.0
		var spread := (0.35+0.65*_h(i,3))*reach
		var p := Vector2(side*spread*e,-4.0-10.0*e*_h(i,7))
		var extent := (18.0+20.0*_h(i,5))*s*(0.6+0.8*e)
		draw_texture_rect(GLOW,Rect2(p-Vector2(extent,extent*0.55),Vector2(extent*2.0,extent*1.1)),false,Color(tint,0.42*life))
	if heavy:
		# Chips of stone thrown up from under the corners, tumbling as they fall.
		for i in roundi(9.0*s):
			var side := -1.0 if i%2==0 else 1.0
			var out := Vector2(side*(40.0+120.0*_h(i,21)),-(90.0+190.0*_h(i,22)))*s
			var p := Vector2(side*16.0,0)+out*_age+Vector2(0,520.0*_age*_age)
			var turn := Vector2.from_angle(_age*(7.0+9.0*_h(i,23))*side)*(1.5+2.2*_h(i,24))
			draw_colored_polygon(PackedVector2Array([p+turn*1.3,p+turn.orthogonal(),p-turn,p-turn.orthogonal()*0.8]),Color(0.78,0.70,0.82,minf(1.0,life*2.2)))
	for i in 5:
		var side := -1.0 if i%2==0 else 1.0
		var p := Vector2(side*(10.0+reach*0.9*_h(i,11))*e,-18.0*s*sin(t*PI)*(0.5+_h(i,13)))
		draw_circle(p,maxf(0.6,1.6*life*s),Color(0.86,0.78,0.70,0.55*life))

## Expanding moon ring, a soft core flash and star sparkles.
func _moonlight(t: float, e: float, life: float, s: float) -> void:
	var tint := Color("e2bcff") if kind!="spell_miss" else Color("a99bbf")
	var reach := 34.0*s
	var core := (26.0+18.0*e)*s
	draw_texture_rect(GLOW,Rect2(-Vector2(core,core),Vector2(core,core)*2.0),false,Color(tint.lerp(Color.WHITE,0.3),0.55*(1.0-t)))
	draw_arc(Vector2.ZERO,6.0+reach*e,0,TAU,40,Color(tint,0.42*life),1.6,true)
	for i in 9:
		var angle := float(i)*TAU/9.0+_h(i,2)*0.5
		var p := Vector2.from_angle(angle)*(5.0+reach*e*(0.6+0.5*_h(i,4)))+Vector2(0,-10.0*e)
		var twinkle := 0.6+0.4*sin(_age*28.0+float(i)*1.7)
		if _star!=null:
			_sprite(_star,p,(10.0+8.0*_h(i,6))*s*(1.0-t*0.5),angle,Color(Color.WHITE.lerp(tint,0.35),0.85*life*twinkle))
		else:
			draw_circle(p,2.0*life*s,Color(tint,0.6*life))

## Rose petals fountain up and drift down; a warm flash at the source.
func _reward(t: float, e: float, life: float, s: float) -> void:
	var reach := 64.0*s
	var core := (30.0+30.0*e)*s
	draw_texture_rect(GLOW,Rect2(-Vector2(core,core),Vector2(core,core)*2.0),false,Color(1.0,0.86,0.95,0.5*(1.0-t)))
	draw_arc(Vector2.ZERO,10.0+reach*e,0,TAU,48,Color(0.95,0.80,1.0,0.35*life),2.0,true)
	for i in 12:
		var angle := -PI*0.5+(_h(i,1)-0.5)*2.6
		var speed := reach*(0.6+0.7*_h(i,8))
		var p := Vector2.from_angle(angle)*speed*e+Vector2(sin(_age*5.0+float(i))*6.0,90.0*t*t)
		var spin := _age*(3.0+4.0*_h(i,9))*(1.0 if i%2==0 else -1.0)
		if _petal!=null and i%3!=2:
			_sprite(_petal,p,(13.0+7.0*_h(i,10))*s,spin,Color(1,1,1,0.95*minf(1.0,life*1.6)))
		elif _star!=null:
			_sprite(_star,p,12.0*s,spin,Color(1,0.95,1,0.9*life))
