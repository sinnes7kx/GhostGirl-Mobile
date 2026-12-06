@tool
extends StaticBody2D
## Player-solid, optically open flooring. The beam only queries layer 1.
func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(140,12)
	shape.shape = rect
	shape.position = Vector2(70,6)
	add_child(shape)
	queue_redraw()
func _draw() -> void:
	draw_rect(Rect2(0,0,140,12),Color("30283c"))
	for x in range(0,141,12):
		draw_line(Vector2(x,1),Vector2(x,11),Color("ae9474"),3,true)
	draw_line(Vector2.ZERO,Vector2(140,0),Color("d4b895"),2,true)
	draw_line(Vector2(0,12),Vector2(140,12),Color("78617e"),2,true)
