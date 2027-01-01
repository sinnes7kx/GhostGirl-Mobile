extends CanvasLayer
## For testing only: puts a Memory Chest aside with a button or F9. Controls adds it in debug
## builds (the editor and debug exports); a release build never has it.
## These chests are extra: they never use up one that is earned by playing.
## A second button gives her every piece she is missing; the wardrobe from before is kept beside the save.

const PARLOUR := "res://rooms/seamstress.tscn"
const SOURCE := "test:"

var button: Button
var all_button: Button
var _note: Label
var _note_left := 0.0

func _ready() -> void:
	name = "ChestTester"
	layer = 110                                # over the menus, under the veil between scenes
	process_mode = Node.PROCESS_MODE_ALWAYS
	button = _button("+ Chest (test)", 92, add_chest)          # clear of the pause buttons and the Parlour's row
	all_button = _button("Get all cosmetics (test)", 128, get_all)
	_note = Label.new()
	_note.add_theme_color_override("font_color", Color("f3c7e0"))
	_note.add_theme_color_override("font_outline_color", Color("17121e"))
	_note.add_theme_constant_override("outline_size", 6)
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_note)
	_note.position = Vector2(14, 166)
	_note.hide()

func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	button.visible = get_tree().paused or scene != null and scene.scene_file_path == PARLOUR
	all_button.visible = button.visible
	if _note_left > 0.0:
		_note_left -= delta
		_note.modulate.a = clampf(_note_left * 2.0, 0.0, 1.0)
		_note.visible = _note_left > 0.0

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_F9:
		get_viewport().set_input_as_handled()
		add_chest()

func add_chest() -> void:
	var number := 1
	while SOURCE + str(number) in Cosmetics.chests:
		number += 1
	Cosmetics.chests.append(SOURCE + str(number))
	Cosmetics.save_game()
	Cosmetics.collection_changed.emit()
	_say("Test chest added. %d waiting in the Parlour." % Cosmetics.chests.size())

## One of each piece she does not have, in its first colour. Shoes that are only drawn for the mirror stay out.
func get_all() -> void:
	var missing := Cosmetics.CATALOG.filter(func(entry: Dictionary) -> bool: return not entry.get("preview_only", false) and not Cosmetics.has_seen(entry.id))
	if missing.is_empty():
		_say("She already has every piece.")
		return
	var backup := Cosmetics.save_path + ".before_all"
	if FileAccess.file_exists(Cosmetics.save_path) and not FileAccess.file_exists(backup):
		if DirAccess.copy_absolute(Cosmetics.save_path, backup) != OK:
			_say("Could not save a copy of the wardrobe first, so nothing was added.")
			return
	for entry: Dictionary in missing:
		var instance := {"id": entry.id, "tier": int(entry.tier), "tint": 0, "wear": 0, "shimmer": false, "source": "test", "roll_seed": 0}
		if entry.slot == "hook":
			instance["chain_variant"] = 0
		instance["code"] = Cosmetics.roll_code(instance)
		Cosmetics.owned.append(instance)
	Cosmetics.save_game()
	Cosmetics.collection_changed.emit()
	_say("%d new pieces are in the Wardrobe." % missing.size())

func _button(text: String, y: float, action: Callable) -> Button:
	var made := Button.new()
	made.text = text
	made.focus_mode = Control.FOCUS_NONE
	made.modulate.a = 0.85
	made.pressed.connect(action)
	made.hide()
	add_child(made)
	made.position = Vector2(14, y)
	return made

func _say(text: String) -> void:
	_note.text = text
	_note.show()
	_note_left = 2.5
