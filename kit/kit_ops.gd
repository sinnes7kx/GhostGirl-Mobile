@tool
extends RefCounted
## What the dock's buttons do, kept apart from the dock so tests can run it.
const TILE := 64.0
const SNAP := 32.0
const WIRE := "res://kit/wire.tscn"
const SOURCES := ["res://props/pressure_plate.gd", "res://puzzle/moon_switch.gd", "res://puzzle/moon_receiver.gd", "res://props/moon_rune.gd", "res://puzzle/candle_sconce.gd", "res://kit/moon_crystal.gd", "res://kit/hanging_load.gd", "res://kit/clock_deck.gd", "res://kit/crystal_foothold.gd", "res://kit/moon_lantern.gd", "res://kit/lantern_order.gd"]
const TARGETS := ["res://props/gate.gd", "res://props/moon_lift.gd", "res://props/moon_bridge.gd", "res://props/moon_catapult.gd", "res://puzzle/phase_block.gd", "res://puzzle/light_bridge.gd", "res://puzzle/moon_emitter.gd", "res://kit/updraft.gd"]

static func _is_any(node: Node, paths: Array) -> bool:
	var script := node.get_script() as Script
	while script != null:
		if script.resource_path in paths:
			return true
		script = script.get_base_script()
	return false

static func is_source(node: Node) -> bool:
	return _is_any(node, SOURCES)

static func is_target(node: Node) -> bool:
	return _is_any(node, TARGETS)

static func is_wire(node: Node) -> bool:
	return _is_any(node, ["res://kit/wire.gd"])

static func snapped_position(node: Node2D) -> Vector2:
	return node.position.snapped(Vector2(SNAP, SNAP))

## The property and new value when a piece grows or shrinks by one step, or an
## empty array if it has no such dimension. `axis` 0 is width, 1 is height.
static func resized(node: Node, axis: int, steps: int) -> Array:
	var size: Variant = node.get("size") if node is Node2D else null
	if size is Vector2:
		var extent := size as Vector2
		extent[axis] = maxf(minf(extent[axis], TILE), extent[axis] + TILE * steps)
		return ["size", extent]
	var tiles: Variant = node.get("tiles")
	if tiles is Vector2i:
		var count := tiles as Vector2i
		count[axis] = maxi(6, count[axis] + steps)
		return ["tiles", count]
	for key: String in (["width", "length"] if axis == 0 else ["height", "chain_length", "rise_tiles"]):
		var value: Variant = node.get(key)
		if value is int:
			return [key, maxi(1, int(value) + steps)]
		if value is float:
			var step := SNAP if key == "width" else TILE
			return [key, maxf(minf(float(value), TILE), float(value) + step * steps)]
	return []

## The wire that already drives this piece. Two wires on one piece would argue.
static func wire_to(root: Node, target: Node) -> Node:
	for child in root.get_children():
		if is_wire(child):
			for path: NodePath in child.get("outputs"):
				if child.get_node_or_null(path) == target:
					return child
	return null

static func paths_from(root: Node, nodes: Array) -> Array[NodePath]:
	var found: Array[NodePath] = []
	for node: Node in nodes:
		# A wire is a direct child of the room, one step below it.
		found.append(NodePath("../" + str(root.get_path_to(node))))
	return found
