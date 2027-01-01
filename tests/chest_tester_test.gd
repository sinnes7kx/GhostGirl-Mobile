extends Node
## The testing button: adds real, openable chests without using up any that are earned.
const WARDROBE := "user://chest_tester_test.json"
var failures := 0

func _ready() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _run() -> void:
	var real_path: String = Cosmetics.save_path
	Cosmetics.save_path = WARDROBE
	Cosmetics.reset()
	var tester := Controls.get_node_or_null("ChestTester")
	check(tester != null, "a debug build has the tester")
	await get_tree().process_frame
	check(not tester.button.visible, "its button stays away while playing")
	get_tree().paused = true
	await get_tree().process_frame
	await get_tree().process_frame
	check(tester.button.visible, "and shows in the pause menu")
	get_tree().paused = false
	tester.button.pressed.emit()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F9
	key.pressed = true
	get_viewport().push_input(key)
	check(Cosmetics.chests == ["test:1", "test:2"], "the button and F9 each add one chest")
	Cosmetics.chests.clear()
	Cosmetics.load_game()
	check(Cosmetics.chests.size() == 2, "they are saved")
	check(Cosmetics.chests_earned.is_empty(), "no earned chest is used up")
	check(Cosmetics.chest_reason("test:1") == "Added for testing.", "the plate says where it came from")
	var got: Dictionary = Cosmetics.open_chest("test:1")
	check(not got.is_empty() and Cosmetics.chests == ["test:2"] and Cosmetics.owned.size() == 1, "one opens like any other and gives its piece")
	tester.add_chest()
	check(Cosmetics.chests == ["test:2", "test:1"], "a free number is used again")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(WARDROBE))
	Cosmetics.save_path = real_path
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)
