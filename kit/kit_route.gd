@tool
extends RefCounted
## Where a wire runs between two pieces: up from one, along, down to the other.

static func anchor(node: Node2D) -> Vector2:
	var at := node.global_position
	for key: String in ["height", "length", "size"]:
		var value: Variant = node.get(key)
		if value == null:
			continue
		match key:
			"height":
				return at + Vector2(0, -float(value) * 0.5)
			"length":
				if node.get("always_open") == null:
					return at + Vector2(float(value) * 0.5, 14)
			"size":
				var extent := value as Vector2
				# Updrafts stand on their origin; blocks hang from their corner.
				if node.get("rise_speed") != null:
					return at
				return at + extent * 0.5
	return at

static func between(a: Vector2, b: Vector2, lane: float) -> PackedVector2Array:
	var y := minf(a.y, b.y) - lane
	return PackedVector2Array([a, Vector2(a.x, y), Vector2(b.x, y), b])

static func all(wire: Node2D, inputs: Array, outputs: Array, lane: float) -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	for from: NodePath in inputs:
		var a := wire.get_node_or_null(from) as Node2D
		for to: NodePath in outputs:
			var b := wire.get_node_or_null(to) as Node2D
			if a != null and b != null:
				var line := between(anchor(a), anchor(b), lane)
				for i in line.size():
					line[i] = wire.to_local(line[i])
				found.append(line)
	return found
