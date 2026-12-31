extends CanvasLayer
## For testing only: puts a Memory Chest aside with a button or F9. Controls adds it in debug
## builds (the editor and debug exports); a release build never has it.
## These chests are extra: they never use up one that is earned by playing.

const PARLOUR := "res://rooms/seamstress.tscn"
const SOURCE := "test:"

var button: Button
var _note: Label
var _note_left := 0.0

func _ready() -> void:
	name = "ChestTester"
	layer = 110                                # over the menus, under the veil between scenes
	process_mode = Node.PROCESS_MODE_ALWAYS
	button = Button.new()
	button.text = "+ Chest (test)"
	button.focus_mode = Control.FOCUS_NONE
	button.modulate.a = 0.85
	button.pressed.connect(add_chest)
	button.hide()
	add_child(button)
	button.position = Vector2(14, 92)          # clear of the pause buttons and the Parlour's row
	_note = Label.new()
	_note.add_theme_color_override("font_color", Color("f3c7e0"))
	_note.add_theme_color_override("font_outline_color", Color("17121e"))
	_note.add_theme_constant_override("outline_size", 6)
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_note)
	_note.position = Vector2(14, 128)
	_note.hide()

func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	button.visible = get_tree().paused or scene != null and scene.scene_file_path == PARLOUR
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
	_note.text = "Test chest added. %d waiting in the Parlour." % Cosmetics.chests.size()
	_note.show()
	_note_left = 2.5
