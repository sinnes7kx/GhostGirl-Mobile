extends Node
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
func _run() -> void:
	var room := load("res://rooms/weighed_door.tscn").instantiate() as Room
	add_child(room)
	await frames(12)
	var racer = room.get_node("GhostRace")
	var player := room.get_node("Player") as Player
	check(racer!=null and racer.samples.size()>1,"real campaign room records poses")
	var start := player.position.x
	Input.action_press("move_right")
	await frames(45)
	Input.action_release("move_right")
	await frames(6)
	check(player.position.x>start+20,"real movement recorded")
	var old_ticks: int = racer.ticks
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	await frames(20)
	check(racer.ticks==old_ticks,"pause does not advance race clock")
	get_tree().paused = false
	var directory := "user://ghost_test"
	var path := directory+"/weighed_door.ghost.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var ms: int = racer.finish(directory)
	var tape := GhostTape.read(path)
	check(not tape.is_empty() and GhostTape.milliseconds(int(tape.ticks))==ms,"completed recording round trips")
	if tape.is_empty():
		await preload("res://tests/test_shutdown.gd").finish(self,failures)
		return
	check(not GhostTape.save_best(tape,directory),"equal run cannot overwrite best tape")
	# A recording from before a room was rebuilt steps aside for a new run.
	var moved := tape.duplicate(true)
	moved.room = "checkerboard_sacristy"
	var moved_path := directory.path_join("checkerboard_sacristy.ghost.json")
	var before := FileAccess.open(moved_path,FileAccess.WRITE)
	before.store_string(JSON.stringify(moved))
	before.close()
	check(GhostTape.read(moved_path).is_empty(),"a ghost of the old layout does not race in the rebuilt room")
	check(GhostTape.save_best(moved,directory) and not GhostTape.read(moved_path).is_empty(),"a new run replaces it")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(moved_path))
	var invalid := tape.duplicate(true)
	invalid.samples[0][3] = "res://not_an_animation.gd"
	check(GhostTape.validate(invalid).is_empty(),"unknown animation rejected")
	var old := {"version":1,"room":"weighed_door","ticks":3,"samples":[[0,5,6,"hook_walk_left",4,0,false,0,-154,0.3,0.3,1],[3,9,6,"idle",7,0,true,0,-52,0.92,0.92,1]]}
	var now := GhostTape.validate(old)
	check(not now.is_empty() and now.samples[0][3]=="hook_walk_left" and int(now.samples[0][4])==16 and now.samples[0][6]==true and now.samples[1][3]=="hook_idle_left" and is_equal_approx(now.samples[1][9],0.43056),"races recorded with the old art still run")
	check(not GhostTape.validate(now).is_empty(),"a converted recording is a valid one")
	old.samples[0][4] = 8
	check(GhostTape.validate(old).is_empty(),"old recordings are still checked")
	invalid = tape.duplicate(true)
	invalid.room = "../untrusted"
	check(GhostTape.validate(invalid).is_empty(),"unknown room rejected")
	invalid = tape.duplicate(true)
	invalid.samples[1][0] = 0
	check(GhostTape.validate(invalid).is_empty(),"invalid sample timeline rejected")
	var echo = load("res://progression/ghost_race.gd").new()
	room.add_child(echo)
	echo.configure(player,"weighed_door",tape)
	check(echo.get_child_count()==1 and echo.get_child(0) is Sprite2D and not echo.opponent.is_empty(),"opponent contains visual sprite only")
	check(not echo.get_child(0).is_in_group("heavy") and not echo.get_child(0).is_in_group("hook_target"),"opponent cannot interact with puzzle")
	var initial: Vector2 = echo._ghost.global_position
	await frames(45)
	check(echo._ghost.global_position.x>initial.x+20 and echo._ghost.texture!=null,"opponent reproduces recorded movement and frame art")
	await frames(30)
	check(not echo._ghost.visible,"finished echo disappears")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
