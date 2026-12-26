class_name SluiceDoor
extends AnimatableBody2D
## An iron leaf in a wall of water. Position is the middle of its sill; powered, it is drawn up.
const LEAF := preload("res://art/moon_lock/sluice.png")
@export var size := Vector2(104, 122)
@export var seconds := 0.7
var powered := false
var lift := 0.0                    ## 0 shut, 1 drawn up

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var shape := CollisionShape2D.new()
	shape.name = "Leaf"
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	add_child(shape)
	_place()

func set_powered(on: bool) -> void:
	if powered == on:
		return
	powered = on
	GameplayFeedback.play_at(self, "gate" if on else "tock", global_position + Vector2(0, -size.y * 0.5), 1.0, false)

func is_powered() -> bool:
	return powered

func lets_water_through() -> bool:
	return lift > 0.12

func _place() -> void:
	(get_node("Leaf") as CollisionShape2D).position = Vector2(0, -size.y * (0.5 + lift))

func _physics_process(delta: float) -> void:
	var before := lift
	# It falls faster than it is hauled up.
	lift = move_toward(lift, 1.0 if powered else 0.0, delta / (seconds if powered else seconds * 0.45))
	if lift != before:
		_place()
		queue_redraw()

## The leaf goes up into the wall, so only what is still below the lintel shows.
func _draw() -> void:
	var left := 1.0 - lift
	if left > 0.01:
		var all := LEAF.get_size()
		draw_texture_rect_region(LEAF, Rect2(-size.x * 0.5, -size.y, size.x, size.y * left), Rect2(0, all.y * lift, all.x, all.y * left))
