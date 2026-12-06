class_name Crate
extends RigidBody2D
## A light carved crate: hook-pullable, carryable, throwable, heavy enough for a plate.
## Ghost Girl herself weighs nothing, so only objects press plates.

const SIZE := 44.0
@export_range(0.0,1.0,0.05) var friction := 1.0
@export_range(0.0,1.0,0.05) var bounce := 0.0
@export var surface_texture: Texture2D

var highlighted := false:
	set(v):
		highlighted = v
		queue_redraw()
var _home := Vector2.ZERO
var _respawning := false


func _ready() -> void:
	_home = global_position
	add_to_group("hook_target")
	add_to_group("carryable")
	add_to_group("heavy")
	collision_layer = 4
	collision_mask = 1 | 4
	lock_rotation = true
	continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = friction
	physics_material_override.bounce = bounce
	var shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape==null:
		shape = CollisionShape2D.new()
		shape.name = "CollisionShape2D"
		add_child(shape)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(SIZE, SIZE)
	shape.shape = rect


func start_pull() -> void:
	_set_held(true)


func stop_pull() -> void:
	_set_held(false)


func set_carried(on: bool) -> void:
	_set_held(on)
	if on:
		remove_from_group("hook_target")
	else:
		add_to_group("hook_target")


func _set_held(on: bool) -> void:
	freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	freeze = on
	collision_layer = 0 if on else 4
	collision_mask = 0 if on else (1 | 4)
	linear_velocity = Vector2.ZERO
	sleeping = false


## Fell into a pit: return to where the room placed it, so the room never soft-locks.
func respawn() -> void:
	if _respawning:
		return
	_respawning = true
	call_deferred("set_carried", false)  # called from a physics callback
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.2)
	tw.tween_callback(func() -> void:
		PhysicsServer2D.body_set_state(get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, _home))
		global_position = _home
		linear_velocity = Vector2.ZERO)
	tw.tween_property(self, "modulate:a", 1.0, 0.3)
	tw.tween_callback(func() -> void: _respawning = false)


func _draw() -> void:
	var h := SIZE / 2.0
	if highlighted:
		draw_circle(Vector2.ZERO, SIZE, Color(0.95, 0.78, 0.88, 0.18))
	if surface_texture!=null:
		draw_texture_rect(surface_texture,Rect2(-h,-h,SIZE,SIZE),false)
		return
	draw_rect(Rect2(-h, -h, SIZE, SIZE), Color("6d6170"))
	draw_rect(Rect2(-h, -h, SIZE, SIZE), Color("f3c7e0") if highlighted else Color("d8cfe0"), false, 2.0)
	for p: Vector2 in [Vector2(0, -8), Vector2(0, 8), Vector2(-8, 0), Vector2(8, 0)]:
		draw_circle(p, 6.0, Color("3b3140"))
