class_name KitPit
extends Zone
## A spiked shaft between two floors. Position is its top-left corner, level with
## the floor. Whatever falls to the spikes goes back to where it started.
const PAINTED := preload("res://art/painted_surfaces.gd")

func _ready() -> void:
	z_index = -1
	PAINTED.prepare(self)
	super()
	# Only the depths count, so brushing the edge is forgiven.
	var deep := RectangleShape2D.new()
	deep.size = Vector2(size.x, maxf(24.0, size.y * 0.5))
	var shape := $CollisionShape2D as CollisionShape2D
	shape.shape = deep
	shape.position = Vector2(size.x * 0.5, size.y - deep.size.y * 0.5)

func _draw() -> void:
	PAINTED.pit(self, Rect2(Vector2.ZERO, size))
