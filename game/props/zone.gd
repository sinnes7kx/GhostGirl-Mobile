class_name Zone
extends Area2D
## A trigger rectangle (position = top-left). KILL respawns whatever falls in; EXIT finishes the room.

signal player_entered

enum Kind { KILL, EXIT }

@export var kind := Kind.KILL
@export var size := Vector2(100, 100)


func _ready() -> void:
	collision_mask = 2 | 4
	var shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape==null:
		shape = CollisionShape2D.new()
		shape.name = "CollisionShape2D"
		add_child(shape)
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = size / 2.0
	body_entered.connect(_on_body)


func _on_body(body: Node) -> void:
	if kind == Kind.KILL and body.has_method("respawn"):
		# Area2D body_entered runs during physics query flushing. Respawn
		# may release a held crate or a pulled rigid body; defer the entire
		# operation, not individual freeze/collision properties.
		body.call_deferred("respawn")
	elif kind == Kind.EXIT and body is Player:
		player_entered.emit()
