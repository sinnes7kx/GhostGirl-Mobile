class_name ScalePan
extends AnimatableBody2D
## A deck on the end of a chain. It does not move by itself: the room pays the chain out. It only
## knows whether something lies on it. Position is the middle of the deck.
@export var width := 150.0
@export var picture: Texture2D
const HOLDS := 0.18                ## a load that skips for a moment still counts
var _load_left := 0.0
@onready var player: Player = get_parent().get_node_or_null("Player") as Player

func _ready() -> void:
	collision_layer = 64
	collision_mask = 0
	sync_to_physics = false
	process_physics_priority = -5
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 18)
	shape.shape = rect
	shape.position = Vector2(0, 9)
	shape.one_way_collision = true
	add_child(shape)

func bears_player() -> bool:
	return player != null and player.is_on_floor() and absf(player.global_position.x - global_position.x) < width * 0.5 + 14.0 and absf(player.global_position.y - global_position.y) < 9.0

func bears_cargo() -> bool:
	for node in get_tree().get_nodes_in_group("carryable"):
		var cargo := node as Crate
		if cargo == null or cargo.freeze or cargo._respawning or cargo.get_parent() != get_parent():
			continue
		var above := global_position.y - (cargo.global_position.y + Crate.SIZE * 0.5)
		if absf(cargo.global_position.x - global_position.x) < width * 0.5 + 16.0 and above > -8.0 and above < 14.0:
			return true
	return false

func is_loaded() -> bool:
	return _load_left > 0.0

func _physics_process(delta: float) -> void:
	_load_left = HOLDS if bears_player() or bears_cargo() else maxf(0.0, _load_left - delta)

func _draw() -> void:
	if picture != null:
		draw_texture_rect(picture, Rect2(-width * 0.5, -4, width, width * picture.get_height() / picture.get_width()), false)
