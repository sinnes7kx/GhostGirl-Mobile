@tool
class_name Block
extends StaticBody2D
## Solid level geometry. Position is the top-left corner. Draws a checkerboard floor or stone ledge.

enum Look { CHECKER, STONE, WALL }

@export var size := Vector2(200, 100):
	set(v):
		size = v
		_rebuild()
@export var look := Look.CHECKER:
	set(v):
		look = v
		queue_redraw()

var _shape: CollisionShape2D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionShape2D.new()
		add_child(_shape)
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.position = size / 2.0
	queue_redraw()


func _draw() -> void:
	match look:
		Look.CHECKER:
			draw_rect(Rect2(Vector2.ZERO, size), Color("2b2630"))
			var tile := 40.0
			for y in int(ceil(size.y / tile)):
				for x in int(ceil(size.x / tile)):
					if (x + y) % 2 == 0:
						var r := Rect2(Vector2(x, y) * tile, Vector2(tile, tile)).intersection(Rect2(Vector2.ZERO, size))
						draw_rect(r, Color("4a4452"))
			draw_line(Vector2.ZERO, Vector2(size.x, 0), Color("8a7c96"), 3.0)
		Look.STONE:
			draw_rect(Rect2(Vector2.ZERO, size), Color("3a3441"))
			for x in range(0, int(size.x), 60):
				draw_line(Vector2(x, 0), Vector2(x, size.y), Color("262129"), 2.0)
			draw_rect(Rect2(Vector2.ZERO, size), Color("57505f"), false, 2.0)
		Look.WALL:
			draw_rect(Rect2(Vector2.ZERO, size), Color("1d1824"))
