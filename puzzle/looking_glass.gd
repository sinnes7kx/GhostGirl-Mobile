class_name LookingGlass
extends Node2D
## A silvered pane. Cast at two panes and they become one doorway: bodies keep
## their momentum, and moon orbs, moonbeams and light bridges pass through.
## Opening a third pane closes the oldest one that is not `always_open`.
signal opened
enum Facing { RIGHT, LEFT, UP, DOWN }
const NORMALS := [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]
const GLOW := preload("res://art/effects/moon_glow.tres")
const STONE_TRIM := preload("res://art/clockwork_nave/clock_deck.png")
const MIN_EXIT := 230.0
const FLING_STEERING := 260.0
## Out of the pane, towards the room.
@export var facing := Facing.RIGHT:
	set(v):
		facing = v
		queue_redraw()
@export_range(100.0,240.0,2.0) var length := 124.0:
	set(v):
		length = v
		queue_redraw()
## Permanently awake: only its partner has to be chosen.
@export var always_open := false
## Awake when the room begins, but closes like any other pane.
@export var starts_open := false
static var _serials := 0
var open := false
var serial := 0
var _tint := Color("8fb6ff")
var _clock := 0.0
var _flash := 0.0
var _last_velocity := {}
var _leaving := {}

func _ready() -> void:
	add_to_group("looking_glass")
	add_to_group("moon_orb_target")
	process_physics_priority = 10
	if always_open or starts_open:
		_open()

func normal() -> Vector2:
	return NORMALS[facing]

## World-canonical, so up stays up and right stays right between any two panes.
func tangent() -> Vector2:
	return Vector2.UP if is_wall() else Vector2.RIGHT

func is_wall() -> bool:
	return facing == Facing.RIGHT or facing == Facing.LEFT

func can_receive_moonlight() -> bool:
	return not open

func moonlight_target_position() -> Vector2:
	return global_position + normal() * 8.0

func receive_moonlight() -> bool:
	if open:
		return false
	_open()
	var awake := siblings().filter(func(p: LookingGlass) -> bool: return p.open)
	while awake.size() > 2:
		var oldest: LookingGlass = null
		for pane: LookingGlass in awake:
			if not pane.always_open and pane != self and (oldest == null or pane.serial < oldest.serial):
				oldest = pane
		if oldest == null:
			break
		oldest.close()
		awake.erase(oldest)
	opened.emit()
	return true

func _open() -> void:
	open = true
	_serials += 1
	serial = _serials
	_flash = 1.0
	queue_redraw()

func close() -> void:
	open = false
	_flash = 0.4
	_last_velocity.clear()
	_leaving.clear()

func siblings() -> Array:
	return get_tree().get_nodes_in_group("looking_glass").filter(func(p: Node) -> bool: return p.get_parent() == get_parent())

func partner() -> LookingGlass:
	if not open:
		return null
	for pane: LookingGlass in siblings():
		if pane != self and pane.open:
			return pane
	return null

## The open, linked pane of this room that a ray arriving at `at` would enter.
static func at_contact(room: Node, at: Vector2, direction: Vector2) -> LookingGlass:
	for pane: LookingGlass in room.get_tree().get_nodes_in_group("looking_glass"):
		if pane.get_parent() != room or not pane.open or direction.dot(pane.normal()) >= -0.05:
			continue
		var offset := at - pane.global_position
		if absf(offset.dot(pane.normal())) <= 5.0 and absf(offset.dot(pane.tangent())) <= pane.length * 0.5 and pane.partner() != null:
			return pane
	return null

func carry_point(at: Vector2) -> Vector2:
	var other := partner()
	return other.global_position + other.tangent() * (at - global_position).dot(tangent()) + other.normal() * 2.0

func carry_direction(v: Vector2) -> Vector2:
	var other := partner()
	return other.normal() * v.dot(-normal()) + other.tangent() * v.dot(tangent())

func _physics_process(delta: float) -> void:
	if not open:
		return
	var other := partner()
	if other == null:
		_last_velocity.clear()
		return
	var bodies: Array = get_tree().get_nodes_in_group("carryable")
	bodies.append(get_parent().get_node_or_null("Player"))
	for body: Node2D in bodies:
		if body == null or body.get_parent() != get_parent():
			continue
		_consider(body, other, delta)

static func _half(body: Node2D) -> Vector2:
	return Vector2(16, 40) if body is Player else Vector2(22, 22)

static func _center(body: Node2D) -> Vector2:
	return body.global_position + (Vector2(0, -40) if body is Player else Vector2.ZERO)

func _consider(body: Node2D, other: LookingGlass, _delta: float) -> void:
	var id := body.get_instance_id()
	var velocity: Vector2 = body.get("velocity") if body is Player else body.get("linear_velocity")
	if body is Crate and (body as Crate).freeze or body is Player and (body as Player)._fading:
		_last_velocity.erase(id)
		return
	var half := _half(body)
	var offset := _center(body) - global_position
	var deep := half.x if is_wall() else half.y
	var wide := half.y if is_wall() else half.x
	var distance := offset.dot(normal())
	var slack := 10.0 if body is Player else 4.0
	var touching := distance > -deep and distance <= deep + 4.0 and absf(offset.dot(tangent())) <= length * 0.5 - wide + slack
	if not touching:
		_leaving.erase(id)
		_last_velocity[id] = velocity
		return
	if _leaving.has(id):
		return
	# Contact has already zeroed the normal speed; use the tick before it.
	var arrival: Vector2 = _last_velocity.get(id, velocity)
	if body is Player:
		arrival.y = maxf(arrival.y, (body as Player)._contact_speed)
	var speed := maxf(arrival.dot(-normal()), velocity.dot(-normal()))
	if is_wall():
		var pushing := body is Player and Input.get_axis("move_left", "move_right") * -normal().x > 0.1
		if speed < 30.0 and not pushing:
			return
	if not other._clear_for(body):
		return
	var slide := velocity.dot(tangent()) if is_wall() == other.is_wall() else 0.0
	_last_velocity.erase(id)
	other._emit(body, maxf(speed, MIN_EXIT if other.is_wall() else 0.0), slide, offset.dot(tangent()))
	_flash = 0.7

func _exit_center(body: Node2D, along: float) -> Vector2:
	var half := _half(body)
	var deep := half.x if is_wall() else half.y
	var limit := maxf(0.0, length * 0.5 - (half.y if is_wall() else half.x))
	return global_position + normal() * (deep + 5.0) + tangent() * clampf(along, -limit, limit)

func _clear_for(body: Node2D) -> bool:
	var shape := RectangleShape2D.new()
	shape.size = _half(body) * 2.0 - Vector2(10, 10)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, _exit_center(body, 0.0))
	query.collision_mask = 5
	query.exclude = [(body as CollisionObject2D).get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

func _emit(body: Node2D, speed: float, slide: float, along: float) -> void:
	var at := _exit_center(body, along)
	var out := normal() * speed + tangent() * slide
	if facing == Facing.UP:
		out.y = -maxf(speed, 380.0)
	_leaving[body.get_instance_id()] = true
	_flash = 1.0
	GameplayFeedback.play_at(self, "portal", global_position, 0.9)
	if body is Player:
		var player := body as Player
		if facing == Facing.UP:
			# Falls are heavier than rises: keep the height, not the raw speed.
			out.y *= sqrt(player.rise_gravity / player.fall_gravity)
		player.pass_through_glass(at + Vector2(0, 40), out, FLING_STEERING)
	else:
		var crate := body as Crate
		PhysicsServer2D.body_set_state(crate.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, at))
		crate.global_position = at
		PhysicsServer2D.body_set_state(crate.get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, out)
		crate.linear_velocity = out
		crate.sleeping = false

func _process(delta: float) -> void:
	_clock += delta
	_flash = move_toward(_flash, 0.0, delta * 1.8)
	queue_redraw()

func _draw() -> void:
	# Local frame: x along the pane, -y out into the room.
	draw_set_transform(Vector2.ZERO, normal().angle() + PI * 0.5)
	var h := length * 0.5
	draw_texture_rect(STONE_TRIM, Rect2(-h - 8, -4, length + 16, 17), false, Color(0.80, 0.74, 0.92))
	var linked := open and partner() != null
	var tint := Color("ffb7d8") if linked and partner().serial > serial else Color("9fc0ff")
	if open:
		_tint = _tint.lerp(tint, 0.2)
		var breath := 0.5 + 0.08 * sin(_clock * 2.4) + _flash * 0.5
		draw_texture_rect(GLOW, Rect2(-h * 1.25, -46, h * 2.5, 76), false, Color(_tint, breath * (1.0 if linked else 0.5)))
		draw_rect(Rect2(-h, -5, length, 6), Color(_tint.lerp(Color.WHITE, 0.45), 0.92))
		for i in 7:
			var t := fposmod(float(i) / 7.0 + _clock * 0.09, 1.0)
			var rise := fposmod(_clock * (0.35 + 0.05 * float(i % 3)) + float(i) * 0.37, 1.0)
			draw_circle(Vector2(lerpf(-h, h, t), -6.0 - rise * 26.0), 1.8 * (1.0 - rise) + 0.5, Color(_tint.lerp(Color.WHITE, 0.5), 0.8 * (1.0 - rise)))
	else:
		draw_rect(Rect2(-h, -4, length, 5), Color("5f5f86"))
		var sweep := fposmod(_clock * 0.22, 1.4)
		draw_rect(Rect2(lerpf(-h, h - 18.0, minf(sweep, 1.0)), -4, 18, 5), Color(0.86, 0.88, 1.0, 0.6 if sweep < 1.0 else 0.0))
		draw_texture_rect(GLOW, Rect2(-h, -20, length, 34), false, Color(0.72, 0.74, 1.0, 0.16 + _flash * 0.4))
	draw_set_transform(Vector2.ZERO)
