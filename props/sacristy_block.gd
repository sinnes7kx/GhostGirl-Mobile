extends CharacterBody2D
## Heavy objects can be pushed but cannot be carried or hooked.
@export var push_speed := 115.0
@export var size := Vector2(70, 70)
var player: CharacterBody2D
var latched := false
var _home := Vector2.ZERO
func _ready() -> void:
	_home = global_position
	collision_layer = 5
	collision_mask = 1
	add_to_group("heavy")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = Vector2(0, -size.y / 2.0)
	add_child(shape)
	GroundShadow.under(self,size.x*1.3,0.0)
	player = get_parent().get_node_or_null("Player") as CharacterBody2D
func _physics_process(delta: float) -> void:
	velocity.x = 0.0
	if not latched and is_instance_valid(player):
		var dx := global_position.x - player.global_position.x
		var axis := Input.get_axis("move_left", "move_right")
		if absf(dx) >= size.x / 2.0 - 1.0 and absf(dx) <= size.x / 2.0 + 26.0 and absf(player.global_position.y-global_position.y) < 16.0 and axis * dx > 0.0:
			velocity.x = signf(axis) * push_speed
	velocity.y = minf(velocity.y + 980.0 * delta, 1100.0)
	move_and_slide()
func respawn() -> void:
	latched = false
	set_deferred("global_position", _home)
	velocity = Vector2.ZERO
