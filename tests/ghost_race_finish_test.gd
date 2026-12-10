extends Node
## Two real input-driven clears, then retry and leave. Use disposable user data.
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func walk_to(p: Player, x: float, limit: int) -> void:
	Input.action_press("move_right")
	for i in limit:
		await frames(1)
		if p.global_position.x>=x:
			break
	Input.action_release("move_right")
func solve(room: Room) -> bool:
	var p := room.get_node("Player") as Player
	var cargo := room.get_node("Crate") as Crate
	var gate := room.get_node("Gate") as Gate
	await frames(25)
	await walk_to(p,220.0,45)
	await frames(5)
	Input.action_press("hook")
	await frames(3)
	Input.action_release("hook")
	await frames(65)
	check(p.carried==cargo,"hook retrieves physical cargo")
	await walk_to(p,735.0,240)
	await frames(30)
	Input.action_press("hand")
	await frames(2)
	Input.action_release("hand")
	await frames(150)
	check(gate.is_open,"actual throw opens gate")
	p.facing = 1
	await frames(5)
	Input.action_press("hook")
	await frames(1)
	Input.action_release("hook")
	Input.action_press("move_right")
	var released := false
	for i in 400:
		await frames(1)
		if not released and p.hook_state==Player.Hook.SWINGING and p.global_position.x>960.0 and p.velocity.x>0.0:
			Input.action_press("jump")
			await frames(1)
			Input.action_release("jump")
			released = true
		if room.is_solved:
			break
	Input.action_release("move_right")
	return released and room.is_solved
func wait_room(path: String) -> bool:
	for i in 240:
		await get_tree().process_frame
		if is_instance_valid(get_tree().current_scene) and get_tree().current_scene.scene_file_path==path and not Controls.scene_veil.active:
			return true
	return false
func _run() -> void:
	var tree := get_tree()
	var path := "res://rooms/weighed_door.tscn"
	var replay_path := GhostTape.DIRECTORY.path_join("weighed_door.ghost.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(replay_path))
	Controls.race_tape = {}
	var room := load(path).instantiate() as Room
	tree.root.add_child(room)
	tree.current_scene = room
	var prior := int(StopwatchRecords.new().entry("weighed_door").clears)
	check(await solve(room),"ordinary attempt solves through real exit")
	var tape := GhostTape.read(replay_path)
	check(not tape.is_empty(),"ordinary clear saves real replay")
	check(await wait_room("res://rooms/lantern_bride.tscn"),"ordinary clear advances normally")
	Controls.race_tape = tape
	check(Controls.scene_to(path,0.0,0.0),"start race against saved recording")
	check(await wait_room(path),"race room ready")
	room = tree.current_scene as Room
	var race = room.get_node("GhostRace")
	check(not race.opponent.is_empty(),"actual completed opponent loaded")
	check(await solve(room),"racing attempt solves through real exit")
	# A newly earned prestige milestone may briefly show its wordless reveal.
	await frames(65)
	var result := room.get_node("HUD").get_node_or_null("GhostRaceResult") as ConfirmationDialog
	check(is_instance_valid(result) and result.visible and not Controls.scene_veil.active,"race result remains in room instead of advancing")
	check(race._done and int(StopwatchRecords.new().entry("weighed_door").clears)==prior+2,"both clears counted exactly once")
	if is_instance_valid(result):
		var own := GhostTape.milliseconds(race.ticks)
		var other := GhostTape.milliseconds(int(tape.ticks))
		var expected := "You win" if own<other else ("A tie" if own==other else "The echo wins")
		check(result.dialog_text.begins_with(expected) and result.dialog_text.contains(StopwatchRecords.format_time(own)) and result.dialog_text.contains(StopwatchRecords.format_time(other)),"result uses actual active race times")
		result.confirmed.emit()
		check(await wait_room(path),"rematch reloads room")
		var retry := tree.current_scene as Room
		var retry_race = retry.get_node("GhostRace")
		check(not retry.is_solved and not retry_race.opponent.is_empty() and retry_race.ticks<10,"rematch retains opponent and resets clock")
		check(Controls.scene_to("res://ui/main_menu.tscn",0.0,0.0),"leave race for main menu")
		check(await wait_room("res://ui/main_menu.tscn") and Controls.race_tape.is_empty(),"leaving clears race selection")
	if is_instance_valid(tree.current_scene) and tree.current_scene!=self:
		var current := tree.current_scene
		tree.current_scene = self
		current.queue_free()
	await tree.process_frame
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
