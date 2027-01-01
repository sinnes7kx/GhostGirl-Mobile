@tool
extends EditorPlugin
const OPS := preload("res://kit/kit_ops.gd")
const ITEMS := [
	["Structure","Floor","res://kit/floor.tscn"],
	["Structure","Wall","res://kit/wall.tscn"],
	["Structure","Platform (jump through)","res://kit/platform.tscn"],
	["Structure","Stone ledge","res://kit/ledge.tscn"],
	["Structure","Pit with spikes","res://kit/pit.tscn"],
	["Structure","Exit door","res://kit/exit_door.tscn"],
	["Structure","Player spawn","res://player/player.tscn"],
	["Hook targets","Hook ring","res://kit/hook_ring.tscn"],
	["Hook targets","Chandelier","res://kit/chandelier.tscn"],
	["Movement","Updraft (low gravity)","res://kit/updraft.tscn"],
	["Movement","Elevator","res://kit/elevator.tscn"],
	["Movement","Catapult","res://kit/catapult.tscn"],
	["Movement","Looking glass (portal)","res://kit/looking_glass.tscn"],
	["Movement","Light bridge","res://kit/light_bridge.tscn"],
	["Movement","Moon bridge","res://props/moon_bridge.tscn"],
	["Movement","Phase block","res://kit/phase_block.tscn"],
	["Movement","Elastic mushroom","res://props/spore_mushroom.tscn"],
	["Switches and gates","Gate","res://kit/gate.tscn"],
	["Switches and gates","Pressure plate","res://kit/plate.tscn"],
	["Switches and gates","Weight-only plate","res://kit/weight_plate.tscn"],
	["Switches and gates","Moon seal (on / off)","res://kit/moon_switch.tscn"],
	["Switches and gates","Moon rune (once)","res://props/moon_rune.tscn"],
	["Switches and gates","Moonbeam emitter","res://kit/moon_emitter.tscn"],
	["Switches and gates","Moonbeam receiver","res://kit/moon_receiver.tscn"],
	["Objects","Crate","res://props/crate.tscn"],
	["Objects","Moon crystal (weight inside)","res://kit/moon_crystal.tscn"],
	["Objects","Crystal wall (spell breaks it)","res://kit/crystal_wall.tscn"],
	["Moon magic","Hanging weight (spell cuts it)","res://kit/hanging_weight.tscn"],
	["Moon magic","Weight on a rail (spell pushes, cuts)","res://kit/rail_weight.tscn"],
	["Moon magic","Clock deck (spell freezes it)","res://kit/clock_deck.tscn"],
	["Moon magic","Crystal foothold (spell grows it)","res://kit/crystal_foothold.tscn"],
	["Moon magic","Moon lantern","res://kit/moon_lantern.tscn"],
	["Moon magic","Lantern order (frieze)","res://kit/lantern_order.tscn"],
	["Objects","Heavy block","res://props/sacristy_block.tscn"],
	["Objects","Hidden stopwatch","res://props/hidden_watch.tscn"],
	["Mechanisms","Balance scale","res://kit/balance_scale.tscn"],
	["Backdrops","Painted hall","res://kit/backdrop_hall.tscn"],
	["Backdrops","Moon garden (living)","res://kit/backdrop_moon_garden.tscn"],
	["Backdrops","Bell cloister","res://kit/backdrop_bell_cloister.tscn"],
	["Backdrops","Rose clocktower","res://kit/backdrop_rose_clocktower.tscn"],
	["Backdrops","Glasscap grotto","res://kit/backdrop_glasscap_grotto.tscn"],
	["Backdrops","Mycelium heart","res://kit/backdrop_mycelium_heart.tscn"],
	["Backdrops","Coral caps","res://kit/backdrop_coral_caps.tscn"],
	["Backdrops","Violet marsh","res://kit/backdrop_violet_marsh.tscn"],
	["Backdrops","Spore sea","res://kit/backdrop_spore_sea.tscn"],
	["Scenery","Window","res://kit/decor_window.tscn"],
	["Scenery","Column","res://kit/decor_column.tscn"],
	["Scenery","Blind arch","res://kit/decor_arch.tscn"],
	["Scenery","Candles","res://kit/decor_candles.tscn"],
	["Scenery","Lace drape","res://kit/decor_lace.tscn"],
	["Scenery","Moonlight shaft","res://kit/decor_moonshaft.tscn"],
	["Scenery","Hanging lantern","res://props/swinging_lantern.tscn"],
	["Scenery","Rose window","res://props/rose_window.tscn"],
	["Scenery","Pendulum","res://props/pendulum.tscn"],
	["Scenery","Orrery","res://props/orrery.tscn"],
	["Scenery","Turning cog","res://props/backdrop_cog.tscn"],
	["Scenery","Animated texture","res://props/animated_scenery.tscn"],
	["Design blocks","Stone","res://kit/design_stone.tscn"],
	["Design blocks","Gothic arcade","res://kit/design_arcade.tscn"],
	["Design blocks","Quatrefoil","res://kit/design_quatrefoil.tscn"],
	["Design blocks","Night glass","res://kit/design_night.tscn"],
	["Design blocks","Pillar","res://kit/design_pillar.tscn"],
	["Other","Plain block","res://props/block.tscn"],
	["Other","Reset zone","res://props/zone.tscn"],
	["Other","Plain exit zone","res://props/zone.tscn"],
	["Other","Repeatable spell receiver","res://props/moon_target.tscn"],
	["Other","Energy router","res://props/moon_router.tscn"],
	["Other","Lift (absolute heights)","res://props/moon_lift.tscn"],
	["Other","Prism","res://props/moon_prism.tscn"],
	["Other","Clock hand","res://props/clock_hand.tscn"],
	["Other","Fragile tile","res://props/fragile_tile.tscn"],
	["Other","Optical grille","res://props/optical_grille.tscn"]
]
var dock: VBoxContainer
var palette: VBoxContainer
var search: LineEdit
var status: Label
func _enter_tree() -> void:
	dock = VBoxContainer.new()
	dock.name = "Ghost Girl"
	var heading := Label.new()
	heading.text = "Room Builder"
	dock.add_child(heading)
	search = LineEdit.new()
	search.placeholder_text = "Find a prefab…"
	dock.add_child(search)
	var tools := GridContainer.new()
	tools.columns = 3
	dock.add_child(tools)
	_tool(tools,"Connect","Select switches and what they work, then press.",_connect_selected)
	_tool(tools,"Wider","One tile wider.",_resize.bind(0,1))
	_tool(tools,"Taller","One tile taller, longer or higher.",_resize.bind(1,1))
	_tool(tools,"Snap","Move the selection onto the half-tile grid.",_snap_selected)
	_tool(tools,"Narrower","One tile narrower.",_resize.bind(0,-1))
	_tool(tools,"Shorter","One tile shorter or lower.",_resize.bind(1,-1))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dock.add_child(scroll)
	palette = VBoxContainer.new()
	palette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(palette)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.text = "Click a piece to add it in the middle of the 2D view, or beside what is selected."
	dock.add_child(status)
	search.text_changed.connect(_refresh)
	_refresh("")
	add_control_to_dock(DOCK_SLOT_RIGHT_UL,dock)
func _exit_tree() -> void:
	remove_control_from_docks(dock)
	dock.queue_free()
func _refresh(query: String) -> void:
	for child in palette.get_children():
		palette.remove_child(child)
		child.queue_free()
	var previous := ""
	for item in ITEMS:
		if not query.is_empty() and not (str(item[0])+" "+str(item[1])).to_lower().contains(query.to_lower()):
			continue
		if str(item[0])!=previous:
			var heading := Label.new()
			heading.text = str(item[0])
			palette.add_child(heading)
			previous = str(item[0])
		var button := Button.new()
		button.text = str(item[1])
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_insert.bind(str(item[1]),str(item[2])))
		palette.add_child(button)
func _insert(title: String,path: String) -> void:
	var editor := get_editor_interface()
	var root := editor.get_edited_scene_root() as Node2D
	if root==null:
		status.text = "Open a 2D room scene first."
		return
	var packed := load(path) as PackedScene
	if packed==null:
		status.text = "Could not load "+path
		return
	var node := packed.instantiate() as Node2D
	if node==null:
		return
	var selection := editor.get_selection()
	if title.begins_with("Plain exit"):
		node.set("kind",1)
		node.name = "Exit"
	var place := _view_center(root)
	for selected in selection.get_selected_nodes():
		if selected is Node2D and selected!=root:
			var extent: Variant = selected.get("size")
			place = root.to_local(selected.global_position)+Vector2(extent.x if extent is Vector2 else 128.0,0)
			break
	# Backdrops fill the chamber from its corner.
	node.position = Vector2.ZERO if path.contains("/backdrop_") and path.begins_with("res://kit/") else place.snapped(Vector2.ONE*OPS.SNAP)
	var undo := get_undo_redo()
	undo.create_action("Insert "+title)
	undo.add_do_method(root,"add_child",node,true)
	undo.add_do_method(node,"set_owner",root)
	undo.add_do_reference(node)
	undo.add_undo_method(root,"remove_child",node)
	undo.commit_action()
	selection.clear()
	selection.add_node(node)
	editor.edit_node(node)
	status.text = title+" inserted. Edit its Inspector properties and signals."

func _tool(parent: Control,title: String,hint: String,action: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.tooltip_text = hint
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	parent.add_child(button)

func _view_center(root: Node2D) -> Vector2:
	var view := EditorInterface.get_editor_viewport_2d()
	if view==null:
		return Vector2(200,200)
	return root.to_local(view.global_canvas_transform.affine_inverse()*(Vector2(view.size)*0.5))

func _selected() -> Array[Node]:
	return get_editor_interface().get_selection().get_selected_nodes()

func _connect_selected() -> void:
	var root := get_editor_interface().get_edited_scene_root() as Node2D
	if root==null:
		return
	var inputs: Array[Node] = _selected().filter(OPS.is_source)
	var outputs: Array[Node] = _selected().filter(OPS.is_target)
	if inputs.is_empty() or outputs.is_empty():
		status.text = "Select at least one switch or plate and one gate, elevator, updraft, bridge, catapult or beam."
		return
	var undo := get_undo_redo()
	undo.create_action("Connect pieces")
	var fresh: Array[Node] = []
	for target in outputs:
		var wire := OPS.wire_to(root,target)
		if wire==null:
			fresh.append(target)
			continue
		# Already driven: these switches join the ones it has.
		var before: Array[NodePath] = wire.get("inputs")
		var after := before.duplicate()
		for path in OPS.paths_from(root,inputs):
			if wire.get_node_or_null(path)!=null and not after.has(path):
				after.append(path)
		undo.add_do_property(wire,"inputs",after)
		undo.add_undo_property(wire,"inputs",before)
	if not fresh.is_empty():
		var wire := (load(OPS.WIRE) as PackedScene).instantiate() as Node2D
		wire.set("inputs",OPS.paths_from(root,inputs))
		wire.set("outputs",OPS.paths_from(root,fresh))
		undo.add_do_method(root,"add_child",wire,true)
		undo.add_do_method(wire,"set_owner",root)
		undo.add_do_reference(wire)
		undo.add_undo_method(root,"remove_child",wire)
	undo.commit_action()
	status.text = "Connected. Select the wire to require any input instead of all, invert it, or keep it on."

func _resize(axis: int,steps: int) -> void:
	var undo := get_undo_redo()
	var changes: Array = []
	for node in _selected():
		var change := OPS.resized(node,axis,steps)
		if not change.is_empty():
			changes.append([node,change[0],change[1],node.get(change[0])])
	if changes.is_empty():
		status.text = "Nothing selected can change size that way."
		return
	undo.create_action("Resize pieces")
	for change: Array in changes:
		undo.add_do_property(change[0],change[1],change[2])
		undo.add_undo_property(change[0],change[1],change[3])
	undo.commit_action()

func _snap_selected() -> void:
	var undo := get_undo_redo()
	undo.create_action("Snap pieces to grid")
	for node in _selected():
		if node is Node2D:
			undo.add_do_property(node,"position",OPS.snapped_position(node))
			undo.add_undo_property(node,"position",node.position)
	undo.commit_action()
