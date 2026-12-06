extends Node2D
## Small deterministic drifting dust and flowing circuit lights. No collision.
var _time := 0.0
@onready var room: Node2D = get_parent()
func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
func _draw() -> void:
	for i in 38:
		var x := fposmod(float(i*137)+_time*(5.0+float(i%5)),1600.0)
		var y := fposmod(float(i*211)-_time*(3.0+float(i%3)),1500.0)
		var fade := 0.12+0.09*sin(_time*0.9+float(i)*2.1)
		draw_circle(Vector2(x,y),1.2+float(i%3)*0.28,Color(0.85,0.76,0.65,fade))
	var routes := [PackedVector2Array([Vector2(700,1290),Vector2(700,1160),Vector2(970,1160),Vector2(970,1234)]),PackedVector2Array([Vector2(1280,1290),Vector2(1280,700),Vector2(1100,700),Vector2(1100,584)])]
	for i in routes.size():
		var points: PackedVector2Array = routes[i]
		var live: bool = room._a_live if i==0 else room._b_live
		draw_polyline(points,Color("594b45"),6,true)
		draw_polyline(points,Color("b5a28a") if not live else Color("e6c6ab"),1.8,true)
		if live:
			for j in points.size()-1:
				var p := points[j].lerp(points[j+1],fposmod(_time*0.42+float(j)*0.33,1.0))
				draw_circle(p,8.0,Color(0.90,0.76,1.0,0.10))
				draw_circle(p,2.4,Color("f0d7fa"))
