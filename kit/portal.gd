class_name Portal2D
extends Area2D
## Two linked portals: drop into one and fly out of the other just as fast.
## The CollisionShape2D is the mouth. The portal faces along its own +X, so a
## rotation of -90 degrees lies on the floor and throws upwards.

const PLAYER_HALF := Vector2(16, 40)
const CRATE_HALF := Vector2(22, 22)

@export var linked_portal: Portal2D
@export_range(0.0, 128.0, 1.0) var exit_offset := 16.0
@export_range(0.1, 2.0, 0.05) var cooldown_time := 0.4
## Slowest way out, so that just stepping in still carries her through.
@export_range(0.0, 1200.0, 10.0) var min_exit_speed := 380.0
@export_group("Portal Appearance")
@export var portal_width := 90.0
@export var portal_height := 150.0
@export var portal_color := Color("a77aff")
@export var portal_glow_color := Color("d9baff")

@onready var _mouth: CollisionShape2D = $CollisionShape2D
@onready var _glow := ($Sprite2D as Sprite2D).material as ShaderMaterial
@onready var _rest_energy: float = _glow.get_shader_parameter("energy")
var _pulse: Tween

## Bodies that just came out here; they must leave before they can go back in.
var _leaving: Dictionary = {}
var _last_velocity: Dictionary = {}


func _ready() -> void:
	# After the player and crates have moved, so a landing is seen the same tick.
	process_physics_priority = 10


func normal() -> Vector2:
	return Vector2.RIGHT.rotated(global_rotation)


## Along the mouth, always pointing right (or up), so right stays right.
func tangent() -> Vector2:
	var along := normal().orthogonal()
	if absf(along.x) > 0.01:
		return along if along.x > 0.0 else -along
	return along if along.y < 0.0 else -along


func mouth_center() -> Vector2:
	return _mouth.global_position


func _half_width() -> float:
	return _mouth.shape.get_rect().size.y * 0.5 * absf(global_scale.y)


func _half_depth() -> float:
	return _mouth.shape.get_rect().size.x * 0.5 * absf(global_scale.x)


func _physics_process(delta: float) -> void:
	for id: int in _leaving:
		_leaving[id] = maxf(0.0, _leaving[id] - delta)
	if not is_instance_valid(linked_portal):
		return
	var bodies: Array = get_tree().get_nodes_in_group("carryable")
	bodies.append_array(get_tree().get_nodes_in_group("conjured"))
	bodies.append(get_parent().get_node_or_null("Player"))
	for body: Node2D in bodies:
		if body != null and body.get_parent() == get_parent():
			_consider(body)


## A soft swell of light as something passes.
func flash() -> void:
	if _pulse != null and _pulse.is_valid():
		_pulse.kill()
	_glow.set_shader_parameter("energy", _rest_energy * 2.0)
	_pulse = create_tween()
	_pulse.tween_property(_glow, "shader_parameter/energy", _rest_energy, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)


static func _half(body: Node2D) -> Vector2:
	return PLAYER_HALF if body is Player else CRATE_HALF


static func _center(body: Node2D) -> Vector2:
	return body.global_position - (Vector2(0, PLAYER_HALF.y) if body is Player else Vector2.ZERO)


## How far the body reaches from its middle in this direction.
static func _reach(body: Node2D, direction: Vector2) -> float:
	var half := _half(body)
	return absf(direction.x) * half.x + absf(direction.y) * half.y


func _consider(body: Node2D) -> void:
	var id := body.get_instance_id()
	var velocity: Vector2 = body.velocity if body is Player else body.linear_velocity
	var busy: bool = (body as Player)._fading if body is Player else body.freeze
	if busy:
		_last_velocity.erase(id)
		return
	var offset := _center(body) - mouth_center()
	var distance := offset.dot(normal())
	var touching := (
		distance > 0.0
		and distance <= _reach(body, normal()) + _half_depth()
		and absf(offset.dot(tangent())) <= _half_width()
	)
	if not touching:
		if _leaving.get(id, 0.0) <= 0.0:
			_leaving.erase(id)
		_last_velocity[id] = velocity
		return
	if _leaving.has(id):
		return
	# The floor has already stopped the body; use the speed it landed with.
	var arrival: Vector2 = _last_velocity.get(id, velocity)
	if body is Player:
		arrival.y = maxf(arrival.y, (body as Player)._contact_speed)
	var speed := maxf(arrival.dot(-normal()), velocity.dot(-normal()))
	_last_velocity.erase(id)
	_teleport_body(body, speed, velocity.dot(tangent()), offset.dot(tangent()))


func _teleport_body(body: Node2D, speed: float, slide: float, along: float) -> void:
	var other := linked_portal
	var id := body.get_instance_id()
	_leaving[id] = cooldown_time
	other._leaving[id] = other.cooldown_time
	var limit := maxf(0.0, other._half_width() - _reach(body, other.tangent()))
	var at := (
		other.mouth_center()
		+ other.normal() * (_reach(body, other.normal()) + other.exit_offset)
		+ other.tangent() * clampf(along, -limit, limit)
	)
	var out := other.normal() * maxf(speed, other.min_exit_speed) + other.tangent() * slide
	flash()
	other.flash()
	# A faster fall rings a little stronger. Heard at both ends.
	var strength := clampf(speed / 1100.0, 0.55, 1.0)
	GameplayFeedback.play_at(self, "portal_in", mouth_center(), strength)
	GameplayFeedback.play_at(other, "portal_out", other.mouth_center(), strength)
	if body is Player:
		(body as Player).pass_through_glass(at + Vector2(0, PLAYER_HALF.y), out, 1800.0)
		return
	# The physics server owns a rigid body's place; tell it as well as the node.
	var crate := body as RigidBody2D
	PhysicsServer2D.body_set_state(crate.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(crate.global_rotation, at))
	crate.global_position = at
	PhysicsServer2D.body_set_state(crate.get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, out)
	crate.linear_velocity = out
	crate.sleeping = false
	crate.reset_physics_interpolation()
