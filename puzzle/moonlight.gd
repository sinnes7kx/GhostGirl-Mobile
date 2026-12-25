class_name MoonlightNetwork
extends Node2D
## All light in a room. Emitters throw a straight beam, looking-glasses carry
## it, and a settled prism standing in light passes it to everything it can see.
const REACH := 1100.0
const CATCH := 24.0
const BLOCKERS := 5  # masonry and keepsakes; bars and light bridges are open
var _segments: Array[PackedVector2Array] = []
var _clock := 0.0

func _ready() -> void:
	process_physics_priority = 15
	z_index = 1

func _of(group: String) -> Array:
	return get_tree().get_nodes_in_group(group).filter(func(n: Node) -> bool: return n.get_parent() == get_parent())

func _sees(a: Vector2, b: Vector2, skip: Array[RID]) -> bool:
	if a.distance_to(b) > REACH:
		return false
	var query := PhysicsRayQueryParameters2D.create(a, b, BLOCKERS)
	query.exclude = skip
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _physics_process(_delta: float) -> void:
	_segments.clear()
	var prisms := _of("moon_relay").filter(func(p: Node) -> bool: return bool(p.call("settled")))
	var receivers := _of("moon_receiver")
	var lit_receivers := {}
	var lit := {}
	var queue: Array = []
	for emitter in _of("moon_emitter"):
		if emitter.powered:
			_trace(emitter, prisms, receivers, lit, queue, lit_receivers)
	while not queue.is_empty():
		var prism: Crate = queue.pop_front()
		var from: Vector2 = prism.call("optical_center")
		for other: Crate in prisms:
			if lit.has(other):
				continue
			var to: Vector2 = other.call("optical_center")
			if _sees(from, to, [prism.get_rid(), other.get_rid()]):
				lit[other] = true
				queue.append(other)
				_segments.append(PackedVector2Array([from, to]))
		for receiver: Node2D in receivers:
			if _sees(from, receiver.global_position, [prism.get_rid()]):
				lit_receivers[receiver] = true
				_segments.append(PackedVector2Array([from, receiver.global_position]))
	for prism in _of("moon_relay"):
		prism.transmitting = lit.has(prism)
	for receiver in receivers:
		receiver.set_lit(lit_receivers.has(receiver))

func _trace(emitter: Node2D, prisms: Array, receivers: Array, lit: Dictionary, queue: Array, lit_receivers: Dictionary) -> void:
	var start := emitter.global_position
	var direction: Vector2 = emitter.call("direction")
	for bounce in 6:
		var query := PhysicsRayQueryParameters2D.create(start, start + direction * 2400.0, BLOCKERS)
		var hit := get_world_2d().direct_space_state.intersect_ray(query)
		var reach := 2400.0 if hit.is_empty() else start.distance_to(hit.position)
		var stop: Node2D = null
		for node: Node2D in prisms + receivers:
			var at: Vector2 = node.call("optical_center") if node.is_in_group("moon_relay") else node.global_position
			var along := (at - start).dot(direction)
			if along > 1.0 and along < reach and absf((at - start).dot(direction.orthogonal())) <= CATCH:
				reach = along
				stop = node
		var finish := start + direction * reach
		_segments.append(PackedVector2Array([start, finish]))
		if stop != null:
			if stop.is_in_group("moon_relay"):
				if not lit.has(stop):
					lit[stop] = true
					queue.append(stop)
			else:
				lit_receivers[stop] = true
			return
		var pane := LookingGlass.at_contact(get_parent(), finish, direction)
		if pane == null:
			return
		start = pane.carry_point(finish)
		direction = pane.carry_direction(direction).normalized()

func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()

func _draw() -> void:
	var pulse := 1.0 + 0.12 * sin(_clock * 3.0)
	for line in _segments:
		draw_polyline(line, Color(0.62, 0.50, 0.97, 0.12), 26.0 * pulse, true)
		draw_polyline(line, Color(0.73, 0.63, 1.0, 0.30), 11.0 * pulse, true)
		draw_polyline(line, Color("efe9ff"), 2.6, true)
