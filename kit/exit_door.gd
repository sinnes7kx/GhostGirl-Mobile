class_name KitExit
extends Zone
## The way out, with its doorway painted. Position is the top-left corner.
const PAINT := preload("res://kit/kit_paint.gd")
var _clock := 0.0

func _ready() -> void:
	z_index = -1
	kind = Kind.EXIT
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	super()
	# She has to step into the doorway, not just touch its frame.
	var inside := RectangleShape2D.new()
	inside.size = Vector2(maxf(16.0, size.x * 0.25), size.y)
	($CollisionShape2D as CollisionShape2D).shape = inside

func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()

func _draw() -> void:
	PAINT.exit_door(self, size, _clock)
