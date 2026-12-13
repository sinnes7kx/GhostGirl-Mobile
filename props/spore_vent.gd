class_name SporeVent
extends Node2D
signal cargo_lifted(cargo: Crate)
@export var cargo_path: NodePath
@export var ring_path: NodePath
@export var enabled := true
@export var intake := Rect2(-31,-39,62,47)
@export var lift_velocity := Vector2(150,-520)
@export_range(0.0,45.0,0.5) var sway_degrees := 25.0
@export_range(0.8,12.0,0.1) var sway_period := 3.2
@onready var cargo := get_node_or_null(cargo_path) as Crate
@onready var ring := get_node_or_null(ring_path) as HookRing
@onready var mist := $Mist as CPUParticles2D
var launches := 0
var _occupied := false
var _clock := 0.0
var _pivot := Vector2.ZERO

func _ready() -> void:
	mist.emitting = enabled
	if ring != null:
		_pivot = ring.global_position - Vector2(0,ring.chain_length)

func _physics_process(delta: float) -> void:
	mist.emitting = enabled
	if not enabled:
		return
	if is_instance_valid(ring):
		_clock = fposmod(_clock + delta,sway_period)
		var angle := sin(TAU * _clock / sway_period) * deg_to_rad(sway_degrees)
		ring.rotation = angle
		ring.global_position = _pivot + Vector2(0,ring.chain_length).rotated(angle)
	if is_instance_valid(cargo):
		var inside := not cargo.freeze and not cargo._respawning and intake.has_point(to_local(cargo.global_position))
		if inside and not _occupied:
			launches += 1
			cargo.sleeping = false
			cargo.linear_velocity = lift_velocity
			GameplayFeedback.play_at(self,"support",global_position,0.66,false)
			cargo_lifted.emit(cargo)
		_occupied = inside
