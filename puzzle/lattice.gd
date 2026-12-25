class_name MoonLattice
extends StaticBody2D
## Bars. They stop bodies and keepsakes; moonlight and spells pass between them.
@export var size := Vector2(18, 200)

func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = size * 0.5
	add_child(shape)

func _draw() -> void:
	var upright := size.y >= size.x
	var span := size.x if upright else size.y
	var reach := size.y if upright else size.x
	var bars := maxi(2, int(span / 9.0) + 1)
	for i in bars:
		var a := lerpf(3.0, span - 3.0, float(i) / float(bars - 1))
		var from := Vector2(a, 0) if upright else Vector2(0, a)
		var to := Vector2(a, reach) if upright else Vector2(reach, a)
		draw_line(from, to, Color("231c2e"), 6.0)
		draw_line(from, to, Color("9b8a9f"), 2.4)
	var t := 0.0
	while t <= reach:
		var from := Vector2(-4, t) if upright else Vector2(t, -4)
		var to := Vector2(span + 4, t) if upright else Vector2(t, span + 4)
		draw_line(from, to, Color("2b2236"), 7.0)
		draw_line(from, to, Color("c6a77f"), 3.0)
		t += maxf(24.0, reach / 4.0)
