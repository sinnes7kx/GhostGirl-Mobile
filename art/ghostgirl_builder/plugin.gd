@tool
extends EditorPlugin
const ITEMS := [
	["Geometry","Stone block","res://props/block.tscn"],
	["Geometry","Kill / reset zone","res://props/zone.tscn"],
	["Geometry","Exit zone","res://props/zone.tscn"],
	["Objects","Cube","res://props/crate.tscn"],
	["Objects","Heavy block","res://props/sacristy_block.tscn"],
	["Objects","Hook ring","res://props/hook_ring.tscn"],
	["Objects","Hidden stopwatch","res://props/hidden_watch.tscn"],
	["Mechanisms","Pressure plate","res://props/pressure_plate.tscn"],
	["Mechanisms","Gate","res://props/gate.tscn"],
	["Mechanisms","Moon rune","res://props/moon_rune.tscn"],
	["Mechanisms","Repeatable spell receiver","res://props/moon_target.tscn"],
	["Mechanisms","Moon bridge","res://props/moon_bridge.tscn"],
	["Mechanisms","Energy router","res://props/moon_router.tscn"],
	["Mechanisms","Lift","res://props/moon_lift.tscn"],
	["Mechanisms","Recallable lift","res://props/reflection_lift.tscn"],
	["Mechanisms","Catapult","res://props/moon_catapult.tscn"],
	["Mechanisms","Prism","res://props/moon_prism.tscn"],
	["Mechanisms","Clock hand","res://props/clock_hand.tscn"],
	["Mechanisms","Fragile tile","res://props/fragile_tile.tscn"],
	["Mechanisms","Optical grille","res://props/optical_grille.tscn"],
	["Scenery","Animated texture / cog","res://props/animated_scenery.tscn"],
	["Character","Player spawn","res://player/player.tscn"]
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
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dock.add_child(scroll)
	palette = VBoxContainer.new()
	palette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(palette)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.text = "Select a room node, then insert a prefab. Move it in the 2D view."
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
	var at := Vector2(200,200)
	var selection := editor.get_selection()
	for selected in selection.get_selected_nodes():
		if selected is Node2D and selected!=root:
			at = root.to_local(selected.global_position)+Vector2(64,0)
			break
	node.position = at.snapped(Vector2(8,8))
	if title=="Exit zone":
		node.set("kind",1)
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
