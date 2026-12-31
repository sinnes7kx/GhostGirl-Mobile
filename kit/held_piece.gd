extends RefCounted
## An object kept out of play inside another piece (frozen in crystal, hung on a
## chain): only a picture until it is let go, with no body, weight or groups.
const GROUPS := &"held_groups"

static func hold(host: Node, contents: PackedScene, at: Vector2) -> Node2D:
	var held := contents.instantiate() as Node2D if contents != null else null
	if held == null:
		return null
	held.position = at
	held.process_mode = Node.PROCESS_MODE_DISABLED
	host.add_child(held)
	_disarm(held)
	return held

static func _disarm(held: Node2D) -> void:
	var names: Array[StringName] = []
	for group in held.get_groups():
		if not String(group).begins_with("_"):
			names.append(group)
			held.remove_from_group(group)
	held.set_meta(GROUPS, names)
	_shadow(held, false)

static func _shadow(held: Node2D, seen: bool) -> void:
	var shadow := held.get_node_or_null("GroundShadow") as CanvasItem
	if shadow != null:
		shadow.visible = seen

static func let_go(held: Node2D, room: Node) -> void:
	_shadow(held, true)
	held.reparent(room)
	for group: StringName in held.get_meta(GROUPS, []):
		held.add_to_group(group)
	# Heavy blocks look for her when they are made, which was inside the other piece.
	if "player" in held:
		held.set("player", room.get_node_or_null("Player"))
	held.process_mode = Node.PROCESS_MODE_INHERIT
	held.reset_physics_interpolation()

static func take_back(held: Node2D, host: Node, at: Vector2) -> void:
	held.process_mode = Node.PROCESS_MODE_DISABLED
	_disarm(held)
	for key in ["velocity", "linear_velocity"]:
		if key in held:
			held.set(key, Vector2.ZERO)
	held.reparent(host, false)
	held.position = at
	held.rotation = 0.0
	held.reset_physics_interpolation()
