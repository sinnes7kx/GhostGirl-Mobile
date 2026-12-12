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
func walk(p: Player,x: float) -> void:
	var action := "move_right" if x>p.position.x else "move_left"
	Input.action_press(action)
	for i in 500:
		await frames(1)
		if (p.position.x>=x if action=="move_right" else p.position.x<=x):
			break
	Input.action_release(action)
	await frames(18)
func tap(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
func drop(p: Player) -> void:
	Input.action_press("hand")
	await frames(ceili(p.hold_to_drop*60.0)+60)
	Input.action_release("hand")
	await frames(48)
func capture(label: String) -> void:
	var directory := OS.get_environment("GHOST_JADE_CAPTURE")
	if directory.is_empty() or DisplayServer.get_name()=="headless":
		return
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_png(directory.path_join(label+".png"))==OK,"actual render "+label)
	RenderingServer.render_loop_enabled = false
func _run() -> void:
	if not OS.get_environment("GHOST_JADE_CAPTURE").is_empty() and DisplayServer.get_name()!="headless":
		RenderingServer.render_loop_enabled = false
	var tree := get_tree()
	var before := FileAccess.get_file_as_string(StopwatchRecords.SAVE_PATH) if FileAccess.file_exists(StopwatchRecords.SAVE_PATH) else ""
	var owned := Cosmetics.owned.duplicate(true)
	var room = load("res://rooms/prototypes/jade_ascent.tscn").instantiate()
	tree.root.add_child(room)
	tree.current_scene = room
	var p: Player = room.player
	await frames(40)
	check(p.is_on_floor() and room.charged==0 and not room.lift.powered and not room.seal.unlocked,"safe locked start")
	await capture("01_lower")
	await walk(p,180.0)
	await tap("hand")
	await frames(50)
	check(p.carried==room.stone,"real input picks up stone")
	await walk(p,446.0)
	await drop(p)
	check(room.charged==0 and room.sockets[1].pressed,"wrong socket does not charge")
	await tap("hand")
	await frames(50)
	await walk(p,384.0)
	await drop(p)
	check(room.charged==1 and not room.lift.powered,"first socket remembered")
	await tap("hand")
	await frames(50)
	await walk(p,446.0)
	await drop(p)
	check(room.charged==2 and room.lift.powered and room.seal.unlocked,"second charge powers lift and seal")
	await walk(p,650.0)
	await frames(280)
	print("LIFT p=",p.position," phase=",room.lift.phase)
	check(room.lift.phase>0.99 and absf(p.position.y-420.0)<8.0,"physical lift ascends with player")
	await capture("02_upper")
	# Walk off the upper gallery, recover by recalling the deck from below.
	await walk(p,1300.0)
	await frames(100)
	check(p.is_on_floor() and absf(p.position.y-1000.0)<8.0,"missed crossing lands safely below")
	await walk(p,845.0)
	await tap("spell")
	await frames(300)
	print("RECALL p=",p.position," phase=",room.lift.phase)
	check(room.lift.phase<0.01,"real moonlight recalls lift")
	await walk(p,650.0)
	await frames(280)
	check(room.lift.phase>0.99 and absf(p.position.y-420.0)<8.0,"recovery lift carries player upstairs")
	await walk(p,880.0)
	await tap("spell")
	await frames(100)
	print("SEAL p=",p.position," seal=",room.seal.active)
	check(room.seal.active and room.gate.is_open,"real moonlight opens gate")
	await capture("03_seal")
	await walk(p,1120.0)
	await tap("hook")
	Input.action_press("move_right")
	var released := false
	for i in 400:
		await frames(1)
		if not released and p.hook_state==Player.Hook.SWINGING and p.position.x>1350.0 and p.velocity.x>0.0:
			await tap("jump")
			released = true
		if room.is_solved:
			break
	Input.action_release("move_right")
	print("CROSS p=",p.position," released=",released," crossed=",room.crossed)
	check(released and room.crossed and room.is_solved,"real swing and walking exit complete room")
	await capture("04_exit")
	check(not room.get_node("HUD")._hint.visible and not Controls.scene_veil.active,"wordless completion stays in prototype")
	var after := FileAccess.get_file_as_string(StopwatchRecords.SAVE_PATH) if FileAccess.file_exists(StopwatchRecords.SAVE_PATH) else ""
	check(before==after and Cosmetics.owned==owned,"no campaign record or cosmetic changes")
	var old_id: int = room.get_instance_id()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F1
	key.pressed = true
	room.get_node("HUD")._unhandled_key_input(key)
	check(Controls.scene_veil.active,"F1 requests actual restart")
	for i in 100:
		await tree.process_frame
	var retry = tree.current_scene
	check(is_instance_valid(retry) and retry.get_instance_id()!=old_id and retry.scene_file_path.ends_with("jade_ascent.tscn"),"restart reloads native scene")
	if is_instance_valid(retry) and retry.scene_file_path.ends_with("jade_ascent.tscn"):
		await frames(30)
		check(retry.charged==0 and not retry.lift.powered and not retry.gate.is_open and not retry.seal.active and not retry.crossed,"restart clears all puzzle state")
		tree.current_scene = self
		retry.queue_free()
	await frames(3)
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
