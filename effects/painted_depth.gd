class_name PaintedDepth
extends Node2D
## A painted room with real depth. Its children are meshes that share one
## ShaderMaterial; this node only tells that material where the viewer stands.
## In the editor nothing moves, so the art lines up with the collision shapes.

## The point from which the room looks exactly as painted.
@export var painted_from := Vector2(800, 410)
## How far the view leans toward her while the camera itself stands still.
@export_range(0.0, 0.6, 0.01) var lean := 0.25
@export_range(0.5, 12.0, 0.1) var lean_speed := 3.0
## The layers are painted wide enough for this much travel, and no more.
@export var reach := Vector2(200, 70)
@export var relief: ShaderMaterial

var _lean := Vector2.ZERO
var _settled := false
@onready var _player := get_node_or_null("../Player") as Node2D


func _process(delta: float) -> void:
	var view := get_viewport()
	var centre := view.get_canvas_transform().affine_inverse() * (view.get_visible_rect().size * 0.5)
	var wanted := (_player.global_position - centre) * lean if is_instance_valid(_player) else Vector2.ZERO
	wanted.y *= 0.35
	_lean = _lean.lerp(wanted, 1.0 - exp(-delta * lean_speed)) if _settled else wanted
	_settled = true
	relief.set_shader_parameter("eye", (centre + _lean - painted_from).clamp(-reach, reach))
