extends Node
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func _run() -> void:
	var room := load("res://rooms/lantern_bride.tscn").instantiate() as Room
	var watch := room.get_node("HiddenWatch")
	watch.save_path = "user://lantern_art_fixture.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(watch.save_path))
	add_child(room)
	await frames(20)
	var art := room.get_node("EnvironmentArt")
	var painting := room.get_node("HallPainting") as TextureRect
	var lantern := room.get_node("Crate") as Crate
	var gate := room.get_node("Gate") as Gate
	check(painting.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_COVERED and is_equal_approx(painting.size.aspect(),Vector2(painting.texture.get_size()).aspect()),"original painting proportions and aligned floor preserved")
	check(lantern.get_node("PaintedLantern") is Sprite2D and gate.get_node("Bars") is Sprite2D,"native painted puzzle layers exist")
	check(not watch.get_node("PaintedWatch").visible,"secret texture remains hidden before discovery")
	check(is_zero_approx(float(art.get("_energy"))),"shrine begins unlit")
	lantern.global_position = Vector2(910,970)
	PhysicsServer2D.body_set_state(lantern.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,Transform2D(0.0,lantern.global_position))
	await frames(60)
	check(lantern.global_position.distance_to(Vector2(365,598))<10.0 and not lantern._respawning and not gate.is_open,"lost lantern returns home without opening gate")
	lantern.global_position = Vector2(1240,598)
	PhysicsServer2D.body_set_state(lantern.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,Transform2D(0.0,lantern.global_position))
	await frames(18)
	check(room.get_node("Receiver/ShrineBloom").self_modulate.a>0.02,"first illumination produces a soft textured bloom")
	await frames(72)
	check(is_zero_approx(room.get_node("Receiver/ShrineBloom").self_modulate.a),"illumination bloom settles rather than flashing repeatedly")
	check(gate.is_open and float(art.get("_energy"))>0.95 and room.get_node("Receiver/ShrineHalo").self_modulate.a>0.20,"settled lantern softly lights actual shrine")
	check(gate.get_node("Bars").visible and not gate.raised,"unlocked gate waits for her")
	(room.get_node("Player") as Player).global_position = gate.global_position+Vector2(-120,-1)
	await frames(60)
	check(not gate.get_node("Bars").visible,"gate texture rises clear of doorway")
	check(room.get_node("Receiver/ShrineMotes").self_modulate.a>0.60 and lantern.get_node("LanternMotes") is CPUParticles2D,"native textured motes respond to shrine energy")
	lantern.global_position = Vector2(1090,598)
	PhysicsServer2D.body_set_state(lantern.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,Transform2D(0.0,lantern.global_position))
	await frames(90)
	check(not gate.is_open and float(art.get("_energy"))<0.05 and gate.get_node("Bars").visible,"removing lantern restores darkness and gate")
	check(room.get_node("Receiver/ShrineMotes").self_modulate.a<0.03,"shrine particles fade with light")
	var fall_player := room.get_node("Player") as Player
	fall_player.global_position = Vector2(910,970)
	fall_player.velocity = Vector2.ZERO
	await frames(75)
	check(fall_player.global_position.distance_to(fall_player.spawn_point)<10.0 and not fall_player._fading,"player falling below pit trigger returns to spawn")
	# Enter the exit while the shrine is dark. Retreat remains available,
	# and restoring light must complete without leaving/re-entering.
	fall_player.global_position = Vector2(1570,620)
	fall_player.velocity = Vector2.ZERO
	await frames(20)
	check(gate.is_open and not room.is_solved,"dark exit permits retreat but never grants completion")
	lantern.global_position = Vector2(1240,598)
	PhysicsServer2D.body_set_state(lantern.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,Transform2D(0.0,lantern.global_position))
	lantern.linear_velocity = Vector2.ZERO
	for i in 45:
		if room.is_solved:
			break
		await frames(1)
	check(room.is_solved,"restoring light while already inside exit completes room")
	# Start a completely fresh attempt and play from the true spawn, without
	# moving the player or lantern by assigning transforms.
	room.queue_free()
	await frames(3)
	var fresh := load("res://rooms/lantern_bride.tscn").instantiate() as Room
	var secret := fresh.get_node("HiddenWatch")
	secret.save_path = "user://lantern_art_fixture.cfg"
	add_child(fresh)
	await frames(20)
	var player := fresh.get_node("Player") as Player
	var cargo := fresh.get_node("Crate") as Crate
	check(player.is_on_floor() and absf(player.position.x-120.0)<1.0,"fresh attempt starts at the real spawn")
	await walk_to(player,315.0)
	await tap("hand",50)
	check(player.carried==cargo,"walk to lantern and pick up using input")
	await walk_to(player,145.0)
	check(secret.collected and fresh.route_qualified,"optional secret reachable using ordinary movement")
	await walk_to(player,735.0)
	check(player.is_on_floor() and player.position.x>=710.0,"carry lantern to edge without teleporting")
	await tap("hand",150)
	var fresh_gate := fresh.get_node("Gate") as Gate
	check(player.carried==null and fresh_gate.is_open,"normal throw opens shrine gate")
	if fresh_gate.is_open:
		await frames(5)
		Input.action_press("hook")
		await frames(1)
		Input.action_release("hook")
		Input.action_press("move_right")
		var released := false
		for i in 400:
			await frames(1)
			if not released and player.hook_state==Player.Hook.SWINGING and player.position.x>960.0 and player.velocity.x>0.0:
				Input.action_press("jump")
				await frames(1)
				Input.action_release("jump")
				released = true
			if fresh.is_solved:
				break
		Input.action_release("move_right")
		check(released and fresh.is_solved,"complete Lantern Bride with real player inputs from spawn")
	else:
		check(false,"complete Lantern Bride with real player inputs from spawn")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(secret.save_path))
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)

func walk_to(player: Player,x: float) -> void:
	var right := x>player.position.x
	var action := "move_right" if right else "move_left"
	Input.action_press(action)
	for i in 240:
		if (right and player.position.x>=x) or (not right and player.position.x<=x):
			break
		await frames(1)
	Input.action_release(action)
	await frames(30)

func tap(action: String,settle: int) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(settle)
