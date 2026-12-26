extends Node2D
## Decorative wrought-iron balustrade and lip; the painted stone below stays bare. No physics or navigation nodes.
## Local origin is the exact top-left of the existing walkable surface.
var extent := Vector2.ZERO

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	queue_redraw()

func _metal(a: Vector2, b: Vector2, width: float) -> void:
	draw_line(a, b, Color("211b2a"), width + 3.0, true)
	draw_line(a, b, Color("62525e"), width, true)
	draw_line(a + Vector2(0,-1), b + Vector2(0,-1), Color("9b8290"), 1.0, true)

func _draw() -> void:
	var w := extent.x
	var h := extent.y
	if w < 40.0 or h <= 0.0:
		return
	# Recessed rear edge and subdued wrought-iron balustrade.
	var rail_h := minf(38.0, w * 0.24)
	var bays := maxi(1, int(ceil(w / 82.0)))
	var inset := minf(7.0, w * 0.1)
	var span := w - inset * 2.0
	for i in range(bays + 1):
		var x := inset + span * float(i) / float(bays)
		_metal(Vector2(x,-rail_h), Vector2(x,0), 3.0)
		draw_circle(Vector2(x,-rail_h), 3.0, Color("a58b92"), true, -1.0, true)
	for i in bays:
		var x := inset + span * (float(i)+0.5) / float(bays)
		var half := minf(12.0, span / float(bays) * 0.25)
		draw_polyline(PackedVector2Array([Vector2(x,-rail_h+5),Vector2(x+half,-rail_h*0.5),Vector2(x,-5),Vector2(x-half,-rail_h*0.5),Vector2(x,-rail_h+5)]),Color("75616f"),2.0,true)
	_metal(Vector2(inset,-rail_h),Vector2(w-inset,-rail_h),4.0)
	_metal(Vector2(inset,-4),Vector2(w-inset,-4),3.0)
	# Fascia stays at the original collision top, with a slim metal lip.
	_metal(Vector2(0, minf(h-1.0, 8.0)),Vector2(w,minf(h-1.0,8.0)),4.0)
