class_name LightBridge
extends Node2D
## A projector of solid moonlight. The road runs until masonry or a keepsake
## stops it, and continues through looking-glasses.
const LAYER := 64
const THICK := 12.0
@export var facing := LookingGlass.Facing.RIGHT
@export var powered := true
var _bodies: Array[StaticBody2D] = []
var _spans: Array[PackedVector2Array] = []
var _clock := 0.0
var _fade := 0.0

func _ready() -> void:
	process_physics_priority = 12

func set_powered(value: bool) -> void:
	powered = value

func is_powered() -> bool:
	return powered

func _physics_process(_delta: float) -> void:
	var spans: Array[PackedVector2Array] = []
	if powered:
		var start := global_position
		var direction: Vector2 = LookingGlass.NORMALS[facing]
		for bounce in 5:
			var query := PhysicsRayQueryParameters2D.create(start, start + direction * 2600.0, 1)
			var hit := get_world_2d().direct_space_state.intersect_ray(query)
			var finish: Vector2 = start + direction * 2600.0 if hit.is_empty() else hit.position
			spans.append(PackedVector2Array([start, finish]))
			var pane := LookingGlass.at_contact(get_parent(), finish, direction)
			if pane == null:
				break
			start = pane.carry_point(finish)
			direction = pane.carry_direction(direction).normalized()
	if spans == _spans:
		return
	if spans.size() > _spans.size():
		GameplayFeedback.play_at(self, "bridge", global_position, 0.6, false)
	_spans = spans
	_fade = 0.0
	for body in _bodies:
		body.queue_free()
	_bodies.clear()
	for span in _spans:
		var body := StaticBody2D.new()
		body.collision_layer = LAYER
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		var along := (span[1] - span[0]).abs()
		var flat := along.x >= along.y
		rect.size = Vector2(maxf(2.0, along.x), THICK) if flat else Vector2(THICK, maxf(2.0, along.y))
		shape.shape = rect
		body.add_child(shape)
		body.top_level = true
		body.position = (span[0] + span[1]) * 0.5 + (Vector2(0, THICK * 0.5) if flat else Vector2.ZERO)
		add_child(body)
		_bodies.append(body)
	for node in get_tree().get_nodes_in_group("carryable"):
		(node as RigidBody2D).sleeping = false

func _process(delta: float) -> void:
	_clock += delta
	_fade = minf(1.0, _fade + delta * 4.0)
	queue_redraw()

func _draw() -> void:
	var axis: Vector2 = LookingGlass.NORMALS[facing]
	for span in _spans:
		var a := to_local(span[0])
		var b := to_local(span[1])
		var down := Vector2(0, THICK * 0.5) if absf(b.x - a.x) >= absf(b.y - a.y) else Vector2.ZERO
		draw_line(a + down, b + down, Color(0.55, 0.78, 1.0, 0.13 * _fade), 38.0)
		draw_line(a + down, b + down, Color(0.60, 0.74, 1.0, 0.42 * _fade), THICK)
		draw_line(a, b, Color(0.90, 0.95, 1.0, 0.95 * _fade), 2.4)
		var length := a.distance_to(b)
		var t := fposmod(_clock * 60.0, 34.0)
		while t < length:
			var p := a.lerp(b, t / length) + down
			draw_line(p - (b - a).normalized() * 9.0, p, Color(1, 1, 1, 0.5 * _fade), 2.0)
			t += 34.0
	draw_rect(Rect2(-13, -10, 26, 32), Color("2a2036"))
	draw_rect(Rect2(-13, -10, 26, 32), Color("b99a72"), false, 3.0)
	draw_circle(Vector2(0, 6) + axis * 5.0, 7.0, Color("dbe8ff") if powered else Color("57506a"))
