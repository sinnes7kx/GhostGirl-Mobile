@tool
class_name Block
extends StaticBody2D
## The one solid block for floors, walls, ledges and platforms: set its Size, choose a Look, and tick
## One Way for a platform she can jump up through. Position is the top-left corner.
## The looks are painted in art/painted_surfaces.gd. Add new ones at the end: rooms save their number.

enum Look { CHECKER, STONE, WALL, BRICKS, SMOOTH_STONE, QUATREFOIL, NIGHT_GLASS }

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

## Your own picture instead of the Look: drag one in from the FileSystem dock.
@export var surface_texture: Texture2D:
	set(value):
		surface_texture = value
		queue_redraw()
## How wide one repeat of your picture is, in world pixels; 0 stretches it once over the block.
@export_range(0.0, 1024.0, 8.0, "or_greater") var texture_size := 0.0:
	set(value):
		texture_size = value
		queue_redraw()
@export var texture_tint := Color.WHITE:
	set(value):
		texture_tint = value
		queue_redraw()
var _shape: CollisionShape2D
const PAINTED := preload("res://art/painted_surfaces.gd")


## Stone is the checker ledge a shade darker. Rooms that use it keep it; new blocks are not offered the same look twice.
func _validate_property(property: Dictionary) -> void:
	if property.name == "look" and look != Look.STONE:
		property.hint_string = "Checker:0,Wall:2,Bricks:3,Smooth Stone:4,Quatrefoil:5,Night Glass:6"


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
		PAINTED.picture(self,Rect2(Vector2.ZERO,size),surface_texture,texture_size,texture_tint)
		return
	match look:
		Look.CHECKER:
			PAINTED.ledge(self, Rect2(Vector2.ZERO, size))
		Look.STONE:
			PAINTED.ledge(self, Rect2(Vector2.ZERO, size), PAINTED.MASONRY, Color(0.50, 0.45, 0.58), Color(0.84, 0.80, 0.92))
		Look.WALL:
			PAINTED.wall(self, Rect2(Vector2.ZERO, size))
		Look.BRICKS:
			PAINTED.slab(self, size, PAINTED.MASONRY, 128.0, Color(0.86, 0.80, 0.98))
		Look.SMOOTH_STONE:
			PAINTED.slab(self, size, PAINTED.CARVED, 128.0, Color(0.74, 0.70, 0.84))
		Look.QUATREFOIL:
			PAINTED.slab(self, size, PAINTED.QUATREFOIL, 64.0, Color(1.0, 0.96, 1.1))
		Look.NIGHT_GLASS:
			PAINTED.slab(self, size, PAINTED.NIGHT_GLASS, maxf(128.0, size.y), Color(1.1, 1.06, 1.24))
