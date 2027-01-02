extends Node2D
## World-space collectible flourish: brief rise, luminous burst and fading motes.
const LIGHT := preload("res://effects/interaction_light.gd")
const WATCH := preload("res://art/trophies/stopwatch_gold.png")
const DURATION := 0.85
var start_angle := 0.0
var art_size := 0.75
var elapsed := 0.0
func _ready() -> void:
	z_index = 20
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= DURATION:
		queue_free()
	else:
		queue_redraw()
func _draw() -> void:
	var t := clampf(elapsed / DURATION,0.0,1.0)
	var rise := Vector2(0,-54.0 * (1.0-pow(1.0-t,3.0)))
	var fade := 1.0-smoothstep(0.20,0.85,t)
	var gold := Color("ffe0a2")
	LIGHT.halo(self,rise,Vector2(70,90)*(0.8+t*0.8),Color("ef9ed3"),0.62*fade)
	if fade>0.0:
		draw_set_transform(rise,lerpf(start_angle,0.0,smoothstep(0.0,0.4,t)),Vector2.ONE*art_size*(1.0+0.3*sin(PI*t)))
		draw_texture_rect(WATCH,Rect2(-16,-20,32,40),false,Color(1,1,1,fade))
		draw_set_transform(Vector2.ZERO)
	var burst := smoothstep(0.0,0.18,t)
	for i in 12:
		var angle := TAU*float(i)/12.0+0.23
		var direction := Vector2.from_angle(angle)
		var point := rise*0.55+direction*(6.0+34.0*burst)+Vector2(0,-18.0*t)
		LIGHT.diamond(self,point,lerpf(3.0,0.4,t),Color(gold,(1.0-t)*0.9))
	var ring_alpha := sin(PI*t)*0.55*(1.0-t)
	draw_arc(rise*0.45,8.0+34.0*burst,0,TAU,48,Color(gold,ring_alpha),1.5,true)
