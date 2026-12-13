class_name LucidBeam
extends Node2D
## A real ray, obstructed by solid geometry. Only a summoned stone charges the receiver.
signal interrupted
@export var endpoint := Vector2(0,240)
@export var required_seconds := 0.6
@export var repeatable := false
const STONE := preload("res://props/conjured_moonstone.gd")
const GLOW := preload("res://art/effects/moon_glow.tres")
var charge := 0.0
var committed := false
var interrupted_by: WeakRef
var visible_end := Vector2.ZERO

func _physics_process(delta: float) -> void:
	var query := PhysicsRayQueryParameters2D.create(global_position,to_global(endpoint),5)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	visible_end = endpoint if hit.is_empty() else to_local(hit.position)
	var collider := hit.get("collider") as Node
	var blocked: bool = is_instance_valid(collider) and collider.get_script() == STONE
	if repeatable and committed and interrupted_by.get_ref() == null:
		committed = false
		charge = 0.0
	if not committed:
		charge = charge+delta if blocked else 0.0
		if charge>=required_seconds:
			committed = true
			interrupted_by = weakref(collider)
			interrupted.emit()
	queue_redraw()

func _draw() -> void:
	var tint := Color("87e4c9") if committed else Color("cc8fea")
	draw_line(Vector2.ZERO,visible_end,Color(tint,0.12),12.0,true)
	draw_line(Vector2.ZERO,visible_end,Color(tint,0.75),3.0,true)
	draw_texture_rect(GLOW,Rect2(-24,-24,48,48),false,Color(tint,0.7))
	draw_texture_rect(GLOW,Rect2(endpoint-Vector2(24,24),Vector2(48,48)),false,Color(tint,0.7))
