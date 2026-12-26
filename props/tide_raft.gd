class_name TideRaft
extends AnimatableBody2D
## A carved landing that floats: it rises and sinks with the water of its basin and lies on the
## bottom when that has run out. Position is the middle of its deck.
@export var basin: NodePath
@export var width := 130.0
@export var rests_at := 944.0      ## the deck, lying on the floor of the basin
@export var picture: Texture2D
@export var draught := 8.0
var _shape: CollisionShape2D
var _clock := 0.0
@onready var _water := get_node(basin) as TideBasin
@onready var player: Player = get_parent().get_node_or_null("Player") as Player

func _ready() -> void:
	collision_layer = 64
	collision_mask = 0
	sync_to_physics = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 18)
	_shape.shape = rect
	_shape.position = Vector2(0, 9)
	_shape.one_way_collision = true
	add_child(_shape)
	process_physics_priority = -5
	position.y = minf(rests_at, _water.level - draught)

func has_rider() -> bool:
	return player != null and player.is_on_floor() and absf(player.global_position.x - global_position.x) < width * 0.5 + 14.0 and absf(player.global_position.y - global_position.y) < 5.0

func afloat() -> bool:
	return position.y < rests_at - 1.0

func _physics_process(_delta: float) -> void:
	position.y = minf(rests_at, _water.level - draught)

func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()

func _draw() -> void:
	if picture == null:
		return
	var bob := sin(_clock * 1.6 + position.x) * 0.006 if afloat() else 0.0
	draw_set_transform(Vector2.ZERO, bob, Vector2.ONE)
	# On the ground its keel lies in a hollow of the bed: only what is above the floor shows.
	var all := picture.get_size()
	var seen := minf(1.0, (_water.global_position.y + _water.size.y - global_position.y + 4.0) / (width * all.y / all.x))
	draw_texture_rect_region(picture, Rect2(-width * 0.5, -4, width, width * all.y / all.x * seen), Rect2(0, 0, all.x, all.y * seen))
	draw_set_transform(Vector2.ZERO)
