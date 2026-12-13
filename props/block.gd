@tool
class_name Block
extends StaticBody2D
## Solid level geometry. Position is the top-left corner. Draws a painted gallery
## ledge, carved stone ledge or masonry wall (see art/painted_surfaces.gd).

enum Look { CHECKER, STONE, WALL }

@export var size := Vector2(200, 100):
	set(v):
		size = v
		_rebuild()
@export var look := Look.CHECKER:
	set(v):
		look = v
		queue_redraw()

@export var one_way := false:
	set(value):
		one_way = value
		_rebuild()

@export var surface_texture: Texture2D:
	set(value):
		surface_texture = value
		queue_redraw()
@export var texture_tint := Color.WHITE:
	set(value):
		texture_tint = value
		queue_redraw()
var _shape: CollisionShape2D
const PAINTED := preload("res://art/painted_surfaces.gd")


func _ready() -> void:
	PAINTED.prepare(self)
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = get_node_or_null("CollisionShape2D") as CollisionShape2D
		if _shape==null:
			_shape = CollisionShape2D.new()
			_shape.name = "CollisionShape2D"
			add_child(_shape)
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.one_way_collision = one_way
	_shape.position = size / 2.0
	queue_redraw()


func _draw() -> void:
	if surface_texture!=null:
		draw_texture_rect(surface_texture,Rect2(Vector2.ZERO,size),false,texture_tint)
		return
	match look:
		Look.CHECKER:
			PAINTED.ledge(self, Rect2(Vector2.ZERO, size))
		Look.STONE:
			PAINTED.ledge(self, Rect2(Vector2.ZERO, size), PAINTED.MASONRY, Color(0.50, 0.45, 0.58), Color(0.84, 0.80, 0.92))
		Look.WALL:
			PAINTED.wall(self, Rect2(Vector2.ZERO, size))
