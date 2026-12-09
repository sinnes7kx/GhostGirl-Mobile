extends Node
var failures := 0
var charges: Array[int] = []
var saw_charging := false
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func walk(p: Player, x: float) -> void:
	var action := "move_right" if x > p.position.x else "move_left"
	Input.action_press(action)
	for i in 500:
		await frames(1)
		if (p.position.x >= x if action == "move_right" else p.position.x <= x):
			break
	Input.action_release(action)
	await frames(18)
func grab(p: Player) -> void:
	Input.action_press("hand")
	await frames(2)
	Input.action_release("hand")
	await frames(48)
	check(p.carried!=null,"picked up the real stone")
func drop(p: Player) -> void:
	var room = p.get_parent()
	saw_charging = false
	Input.action_press("hand")
	for i in ceili(p.hold_to_drop*60.0)+60:
		await frames(1)
		if room._charging:
			saw_charging = saw_charging or (room.labels[room.charged].text.ends_with("Charging") and room._settled < room.SETTLE_SECONDS)
	Input.action_release("hand")
	await frames(48)
	check(p.carried==null,"set down via actual held hand input")
func capture(name: String) -> void:
	var directory := OS.get_environment("GHOST_GIRL_RELAY_CAPTURE")
	if directory.is_empty() or DisplayServer.get_name()=="headless":
		return
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_png(directory.path_join(name+".png"))==OK,"actual render "+name)
	RenderingServer.render_loop_enabled = false
func _run() -> void:
	var tree := get_tree()
	var record_existed := FileAccess.file_exists(StopwatchRecords.SAVE_PATH)
	var record_before := FileAccess.get_file_as_string(StopwatchRecords.SAVE_PATH) if record_existed else ""
	var wardrobe_before := Cosmetics.owned.duplicate(true)
	if not OS.get_environment("GHOST_GIRL_RELAY_CAPTURE").is_empty() and DisplayServer.get_name()!="headless":
		RenderingServer.render_loop_enabled = false
	var room = load("res://rooms/prototypes/stone_relay.tscn").instantiate()
	tree.root.add_child(room)
	tree.current_scene = room
	room.charge_committed.connect(func(index: int) -> void: charges.append(index))
	var p: Player = room.get_node("Player")
	var stone: Crate = room.get_node("RelayStone")
	await frames(30)
	check(p.is_on_floor() and room.charged==0 and not room.gate.is_open,"safe uncharged starting state")
	check(stone.prop_biome=="Aztec" and room.gate.prop_biome=="Aztec","approved biome props selected")
	check(room.sockets[0].get_node("ChargeGlow").visible and not room.sockets[1].get_node("ChargeGlow").visible and room.labels[0].text.ends_with("Next"),"only next socket is highlighted at start")
	var pitches: Array[float] = []
	for socket in room.sockets:
		var chime := socket.get_node("ChargeChime") as AudioStreamPlayer2D
		check(chime.stream!=null and chime.bus==&"SFX" and not chime.playing,"charge voice ready but silent")
		pitches.append(chime.pitch_scale)
	check(pitches[0]<pitches[1] and pitches[1]<pitches[2],"three ascending charge pitches")
	var painting := room.get_node("Architecture/SanctuaryPainting") as TextureRect
	var installed := ResourceLoader.exists("res://art/sunken_ziggurat/stone_relay_sanctuary.webp","Texture2D")
	check(painting.visible==installed and room.get_node("Architecture/StoneWall").visible!=installed,"painting and fallback are mutually exclusive")
	check(painting.position==Vector2.ZERO and painting.size==Vector2(1600,820) and room.get_node("Floor").position.y==620.0 and absf(p.position.y-620.0)<3.0,"painted tread and physical floor share registered coordinates")
	if installed:
		check(painting.texture.get_size()==Vector2(1600,820) and painting.material is ShaderMaterial,"original aspect ratio and localized water shader")
	await frames(40)
	await capture("01_start")
	await walk(p,180.0)
	await grab(p)
	await walk(p,656.0)
	check(room.charged==0,"carried stone crossing sockets does not charge them")
	await drop(p)
	check(room.charged==0 and room.sockets[1].pressed,"out-of-order socket cannot advance relay")
	check(room.labels[1].text.ends_with("Not yet") and room.puzzle_hint().contains("Charge socket I first") and charges.is_empty() and not saw_charging,"wrong socket gives clear guidance without charge or chime")
	await capture("02_wrong_socket")
	await grab(p)
	await walk(p,404.0)
	await drop(p)
	check(room.charged==1 and room.sockets[0].pressed,"first socket charges from real resting stone")
	check(charges==[0] and room.labels[1].text.ends_with("Next"),"first charge emits once and advances guidance")
	check(saw_charging,"settling shows charging state before commitment")
	await grab(p)
	await walk(p,656.0)
	await drop(p)
	check(room.charged==2 and not room.sockets[0].pressed and room.sockets[1].pressed,"first charge retained after relocation")
	await grab(p)
	await walk(p,996.0)
	await drop(p)
	check(room.charged==3 and room.gate.is_open,"third charge opens gate")
	check(room.sockets[0].get_node("ChargeGlow").visible and room.sockets[1].get_node("ChargeGlow").visible and room.sockets[2].get_node("ChargeGlow").visible,"all charged glows remain visible")
	await frames(60)
	for socket in room.sockets:
		check(is_equal_approx(socket.get_node("ChargeGlow").self_modulate.a,0.55),"activation pulse settles to persistent glow")
	check(charges==[0,1,2],"exactly one commitment per socket in order")
	await capture("03_charged")
	await walk(p,1520.0)
	check(room.is_solved,"actual walking exit solves prototype")
	check(not Controls.scene_veil.active,"prototype completion does not advance campaign")
	check(FileAccess.file_exists(StopwatchRecords.SAVE_PATH)==record_existed and (not record_existed or FileAccess.get_file_as_string(StopwatchRecords.SAVE_PATH)==record_before) and Cosmetics.owned==wardrobe_before,"no campaign record or cosmetic reward written")
	var old_id: int = room.get_instance_id()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F1
	key.pressed = true
	room.get_node("HUD")._unhandled_key_input(key)
	check(Controls.scene_veil.active,"F1 requests an actual prototype restart")
	for i in 100:
		await tree.process_frame
	var retry = tree.current_scene
	check(is_instance_valid(retry) and retry.get_instance_id()!=old_id and retry.scene_file_path.ends_with("stone_relay.tscn"),"restart reloads the actual prototype scene")
	if is_instance_valid(retry) and retry.scene_file_path.ends_with("stone_relay.tscn"):
		await frames(30)
		check(retry.charged==0 and not retry.gate.is_open and retry.stone.position.distance_to(Vector2(220,598))<4.0,"restart resets relay, gate and stone")
		check(retry.labels[0].text.ends_with("Next") and not retry.sockets[1].get_node("ChargeGlow").visible,"restart clears feedback and restores next socket")
		tree.current_scene = self
		retry.queue_free()
	await frames(3)
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
