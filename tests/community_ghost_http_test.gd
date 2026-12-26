extends Node
## Requires a disposable localhost service and fresh XDG data/config.
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func idle(board) -> bool:
	var deadline := Time.get_ticks_msec()+15000
	while is_instance_valid(board) and not board._operation.is_empty() and Time.get_ticks_msec()<deadline:
		await get_tree().create_timer(0.02,true,false,true).timeout
	return is_instance_valid(board) and board._operation.is_empty()
func _run() -> void:
	var endpoint := OS.get_environment("GHOST_BOARD_TEST_URL")
	if not endpoint.begins_with("http://127.0.0.1:"):
		check(false,"disposable localhost service required")
		await preload("res://tests/test_shutdown.gd").finish(self,failures)
		return
	ProjectSettings.set_setting("daily/leaderboard_url",endpoint)
	var a := [0,100,620,"hook_idle_right",0,0,false,24,-122,0.43,0.43,1]
	var b := a.duplicate()
	b[0] = 3
	var tape := {"version":2,"room":"weighed_door","ticks":3,"samples":[a,b]}
	check(GhostTape.save_best(tape),"local replay saved in disposable profile")
	var tree := get_tree()
	var menu = load("res://ui/main_menu.tscn").instantiate()
	tree.root.add_child(menu)
	tree.current_scene = menu
	await tree.process_frame
	menu._open_times()
	menu._open_community()
	var board = menu._community
	check(await idle(board),"real list request completes")
	check(board._list.item_count==0 and not board._share.disabled,"empty server and available local share")
	board._share.pressed.emit()
	check(board._confirm.visible and board._operation.is_empty() and board._key().is_empty(),"publish requires explicit confirmation")
	board._confirm.canceled.emit()
	board._confirm.hide()
	check(board._pending_tape.is_empty() and board._list.item_count==0,"cancel leaves replay private")
	board._share.pressed.emit()
	board._confirm.confirmed.emit()
	board._confirm.hide()
	check(await idle(board),"real publish and refresh complete")
	check(board._list.item_count==1 and board._key().length()==64,"public anonymous run and local removal key")
	board._remove.pressed.emit()
	board._confirm.confirmed.emit()
	board._confirm.hide()
	check(await idle(board),"real removal and refresh complete")
	check(board._list.item_count==0,"removed recording no longer listed")
	board._share.pressed.emit()
	board._confirm.confirmed.emit()
	board._confirm.hide()
	check(await idle(board) and board._list.item_count==1,"re-publish succeeds")
	if board._list.item_count>0:
		board._list.select(0)
		board._sync_buttons()
		board._race.pressed.emit()
		var deadline := Time.get_ticks_msec()+15000
		while (tree.current_scene==menu or Controls.scene_veil.active) and Time.get_ticks_msec()<deadline:
			await tree.create_timer(0.02,true,false,true).timeout
		var room := tree.current_scene
		check(is_instance_valid(room) and room.scene_file_path.ends_with("weighed_door.tscn"),"real download launches selected campaign room")
		if is_instance_valid(room) and room.scene_file_path.ends_with("weighed_door.tscn"):
			var race = room.get_node_or_null("GhostRace")
			check(race!=null and not race.opponent.is_empty(),"downloaded opponent reaches real race controller")
	if is_instance_valid(tree.current_scene) and tree.current_scene!=self:
		var current := tree.current_scene
		tree.current_scene = self
		current.queue_free()
	await tree.process_frame
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
