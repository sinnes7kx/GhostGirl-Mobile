extends Node

const SCENES := [
	"res://rooms/prototypes/lucid_spore_room.tscn",
	"res://rooms/prototypes/spore_glasscap.tscn",
	"res://rooms/prototypes/spore_prism_sluice.tscn",
	"res://rooms/prototypes/spore_velvet_reversal.tscn",
	"res://rooms/prototypes/spore_mycelium_heart.tscn",
]
var failures := 0

func _ready() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func enter(index: int) -> Room:
	var room := get_tree().current_scene as Room
	if not is_instance_valid(room) or room.scene_file_path != SCENES[index]:
		room = (load(SCENES[index]) as PackedScene).instantiate() as Room
		get_tree().root.add_child(room)
		get_tree().current_scene = room
	await frames(24)
	var hud := room.get_node("HUD")
	check(StopwatchRecords.SPORE_ROOMS.has(room.scene_file_path.get_file().get_basename()),room.room_name + " tracks a local best")
	check(hud.next_room == (SCENES[index+1] if index+1<SCENES.size() else ""),room.room_name + " connects to the correct continuation")
	var painting := room.get_node("CavernPainting") as TextureRect
	check(is_instance_valid(painting.texture),room.room_name + " loads painted background")
	return room

func capture(label: String) -> void:
	var folder := OS.get_environment("GHOST_GIRL_CAPTURE_DIR")
	if folder.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_png(folder.path_join(label + ".png")) == OK,"capture " + label)

func walk_to(player: Player, x: float) -> void:
	for attempt in 4:
		if absf(player.position.x - x) <= 6.0:
			return
		var forward := x > player.position.x
		var action := "move_right" if forward else "move_left"
		Input.action_press(action)
		for i in 200:
			await frames(1)
			if (player.position.x >= x - 5.0 if forward else player.position.x <= x + 5.0):
				break
		Input.action_release(action)
		await frames(13)

func summon(player: Player, direction: int) -> RigidBody2D:
	var action := "move_right" if direction > 0 else "move_left"
	Input.action_press(action)
	await frames(1)
	Input.action_release(action)
	await frames(7)
	Input.action_press("conjure")
	await frames(2)
	Input.action_release("conjure")
	return player.get("_conjured_stone") as RigidBody2D

func describe_stone(player: Player, stone: RigidBody2D) -> void:
	print("Cast feet: ",player.position," stone: ",stone.position if is_instance_valid(stone) else Vector2.INF)

func hop_right(player: Player, from_x: float) -> void:
	await walk_to(player,from_x)
	Input.action_press("jump")
	Input.action_press("move_right")
	await frames(36)
	Input.action_release("jump")
	Input.action_release("move_right")
	await frames(25)

func run_to_exit(room: Room) -> void:
	Input.action_press("move_right")
	for i in 540:
		await frames(1)
		if room.is_solved:
			break
	Input.action_release("move_right")
	print("Exit feet: ",room.get_node("Player").position)
	check(room.is_solved,"actual exit completes " + room.room_name)
	var next := room.get_node_or_null("HUD/SporeContinue") as Button
	check(next != null and next.text == ("Next room" if StopwatchRecords.next_scene(room.scene_file_path.get_file().get_basename()) != "res://ui/main_menu.tscn" else "Main menu"),"clear shows the correct continuation")
	if is_instance_valid(next) and room.scene_file_path != SCENES.back():
		var destination: String = room.get_node("HUD").next_room
		var record_id := room.scene_file_path.get_file().get_basename()
		check(int(StopwatchRecords.new().entry(record_id).best) > 0,"room completion persists a personal best")
		next.pressed.emit()
		for i in 115:
			await get_tree().process_frame
			if is_instance_valid(get_tree().current_scene) and get_tree().current_scene.scene_file_path == destination and not Controls.scene_veil.active:
				break
		check(is_instance_valid(get_tree().current_scene) and get_tree().current_scene.scene_file_path == destination,"Next room loads the linked scene through the real veil")
	else:
		get_tree().current_scene = self
		room.queue_free()
		await frames(4)

func _run() -> void:
	var opener := await enter(0)
	var first_player := opener.get_node("Player") as Player
	await walk_to(first_player,405)
	await summon(first_player,1)
	await frames(950)
	await run_to_exit(opener)

	var room := (await enter(1)) as SporeTrial
	var p := room.get_node("Player") as Player
	await capture("02 Glasscap Steps")
	await walk_to(p,405)
	var stone := await summon(p,1)
	await frames(190)
	describe_stone(p,stone)
	check(room.latched and room.get_node("WeightCatapult").launches == 1,"moonstone weight fires the catapult and sends the cube to the raised socket")
	await hop_right(p,750)
	Input.action_press("move_right")
	for i in 240:
		await frames(1)
		if room.get_node("StepCap").bounces > 0 and p.velocity.y < -200.0:
			break
	Input.action_release("move_right")
	var initial_speed := p.velocity.x
	Input.action_press("move_left")
	await frames(10)
	Input.action_release("move_left")
	check(p.velocity.x > 0.0 and p.velocity.x < initial_speed - 10.0,"back input trims launch speed while preserving forward momentum")
	await run_to_exit(room)

	room = (await enter(2)) as SporeTrial
	p = room.get_node("Player") as Player
	await capture("03 Prism Sluice")
	await summon(p,1)
	await frames(70)
	check(room.get_node("BeamA").committed and room.get_node("InnerGate").is_open and not room.latched,"first beam powers only the inner gate")
	await walk_to(p,960)
	await frames(165)
	print("Second beam casting ledge: ",p.position)
	check(p.is_on_floor() and absf(p.position.y-470.0)<3.0,"spring carries actual player to the elevated casting ledge")
	await walk_to(p,980)
	await summon(p,1)
	await frames(76)
	var vent := room.get_node("CubeVent") as SporeVent
	check(room.get_node("BeamB").committed and vent.enabled and not room.latched,"second beam starts the vent before the exit can open")
	await walk_to(p,1148)
	await frames(36)
	Input.action_press("hand")
	await frames(2)
	Input.action_release("hand")
	await frames(63)
	check(p.carried == vent.cargo,"hand input picks up the vent cube")
	await walk_to(p,1216)
	Input.action_press("hand")
	await frames(100)
	Input.action_release("hand")
	await frames(82)
	print("Vent cube feet: ",vent.cargo.position," player: ",p.position)
	check(vent.launches == 1 and room.latched,"vent throws the placed cube into the high receiver")
	await hop_right(p,1289)
	await run_to_exit(room)

	room = (await enter(3)) as SporeTrial
	p = room.get_node("Player") as Player
	await capture("04 Velvet Reversal")
	var wind_ring := room.get_node("WindRing") as HookRing
	var at_start := wind_ring.global_position
	var max_sway := 0.0
	var max_turn := 0.0
	for i in 45:
		await frames(1)
		max_sway = maxf(max_sway,wind_ring.global_position.distance_to(at_start))
		max_turn = maxf(max_turn,absf(wind_ring.rotation))
	check(max_sway > 10.0 and max_turn > 0.03,"ambient vent swings the hook ring")
	Input.action_press("hook")
	await frames(2)
	Input.action_release("hook")
	for i in 45:
		await frames(1)
		if p.hook_state == Player.Hook.SWINGING:
			break
	check(p.hook_state == Player.Hook.SWINGING and p.hook_target == wind_ring,"real hook latches to the moving ring")
	p.fade_and_respawn()
	await frames(72)
	await walk_to(p,669)
	stone = await summon(p,1)
	await frames(173)
	describe_stone(p,stone)
	check(room.get_node("LeftSocket/Charged").visible and not room.latched,"west half sends cargo to the left socket")
	Input.action_press("jump")
	Input.action_press("move_right")
	for i in 70:
		await frames(1)
		if p.position.x >= 870.0:
			break
	Input.action_release("move_right")
	Input.action_release("jump")
	await frames(70)
	await walk_to(p,811)
	stone = await summon(p,-1)
	await frames(174)
	describe_stone(p,stone)
	check(room.get_node("RightSocket/Charged").visible and room.latched,"east half reverses the trajectory and completes both sockets")
	check(not room.get_node("HiddenWatch").revealed,"the normal west-first solution keeps the secret hidden")
	await run_to_exit(room)

	room = (await enter(4)) as SporeTrial
	p = room.get_node("Player") as Player
	await capture("05 The Mycelium Heart")
	await walk_to(p,405)
	stone = await summon(p,1)
	await frames(52)
	check(room.get_node("HeartBeam").committed,"first cast trips the beam")
	stone.queue_free()
	await frames(12)
	check(not room.get_node("HeartBeam").committed,"the beam rearms after the first stone expires")
	await summon(p,1)
	await frames(52)
	check(room.get_node("HeartBeam").committed and not room.latched,"interruption alone does not open the final gate")
	await frames(105)
	check(room.get_node("HeartSocket/Charged").visible and room.latched,"same stone interrupts the beam and lands in the raised socket")
	await hop_right(p,735)
	await run_to_exit(room)
	await verify_reverse_route()
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)

func verify_reverse_route() -> void:
	var room := (load(SCENES[3]) as PackedScene).instantiate() as SporeTrial
	var p := room.get_node("Player") as Player
	var watch := room.get_node("HiddenWatch")
	watch.save_path = "user://test_spore_wing_secrets.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(watch.save_path))
	# Start the alternate-route fixture on the east ledge. Both moonstones and
	# the return to the watch still use the real room input and physics.
	p.position = Vector2(811,490)
	add_child(room)
	await frames(24)
	await summon(p,-1)
	await frames(225)
	check(room.get_node("RightSocket/Charged").visible and not room.latched,"secret route charges the east socket first")
	p.position = Vector2(670,490)
	p.velocity = Vector2.ZERO
	await frames(24)
	await summon(p,1)
	await frames(188)
	check(room.latched and watch.revealed and not watch.collected,"reversed order reveals the watch but does not award it on-route")
	await walk_to(p,115)
	await frames(15)
	check(watch.collected,"actual westward detour collects the revealed watch")
	room.queue_free()
	await frames(4)
