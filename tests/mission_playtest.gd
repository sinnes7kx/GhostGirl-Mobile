extends Node
## Graphical, physics-driven campaign playthrough from the authored spawn.
## No teleporting, direct pickup, forced gate state or direct solved signal.
## Input actions are injected by this repeatable test, not a human playtest.
var failures := 0
var _capture_dir := ""
func _ready() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func capture(label: String) -> void:
	if _capture_dir.is_empty():
		return
	await RenderingServer.frame_post_draw
	var pixels := get_viewport().get_texture().get_image()
	check(not pixels.is_empty() and pixels.save_png(_capture_dir.path_join("Mission_"+label+".png"))==OK,"capture "+label)

func walk_to(p: Player, x: float, limit: int) -> void:
	Input.action_press("move_right")
	for i in limit:
		await frames(1)
		if p.global_position.x>=x:
			break
	Input.action_release("move_right")

func _run() -> void:
	_capture_dir = OS.get_environment("GHOST_GIRL_CAPTURE_DIR")
	var room := load("res://rooms/weighed_door.tscn").instantiate() as Room
	add_child(room)
	var p := room.get_node("Player") as Player
	var cargo := room.get_node("Crate") as Crate
	var gate := room.get_node("Gate") as Gate
	await frames(25)
	check(p.is_on_floor() and absf(p.global_position.x-120.0)<5.0,"actual level spawn, grounded")
	await capture("01_spawn")
	var origin := p.global_position.x
	var movement_ticks := -1
	var walk_pose_ticks := -1
	Input.action_press("move_right")
	for i in 45:
		await frames(1)
		if movement_ticks<0 and p.global_position.x>origin+0.5:
			movement_ticks = i+1
		if walk_pose_ticks<0 and String(p._sprite.animation).contains("walk"):
			walk_pose_ticks = i+1
		if p.global_position.x>=220.0:
			break
	Input.action_release("move_right")
	print("RESPONSE movement_ticks=%d walk_pose_ticks=%d (60Hz simulation, not hardware input latency)" % [movement_ticks,walk_pose_ticks])
	check(movement_ticks>0 and movement_ticks<=4 and walk_pose_ticks>0 and walk_pose_ticks<=6,"movement and walking pose respond promptly")
	await frames(5)
	check(p.candidate==cargo,"hook selects actual crate after walking from spawn")
	await capture("02_walk_to_crate")
	var hook_ticks := -1
	Input.action_press("hook")
	for i in 3:
		await frames(1)
		if hook_ticks<0 and p.hook_state!=Player.Hook.IDLE:
			hook_ticks = i+1
	Input.action_release("hook")
	print("RESPONSE hook_state_ticks=%d" % hook_ticks)
	check(hook_ticks>0,"hook press enters action state")
	await capture("03_hook")
	await frames(65)
	check(p.carried==cargo,"hook retrieves actual cargo")
	await capture("04_carry")
	await walk_to(p,735.0,240)
	await frames(30)
	check(absf(p.global_position.x-735.0)<45.0,"carry reaches safe throw edge")
	Input.action_press("hand")
	await frames(2)
	Input.action_release("hand")
	await frames(12)
	await capture("05_throw")
	await frames(138)
	check(gate.is_open,"physical cargo opens gate")
	await capture("06_open_gate")
	p.facing = 1
	await frames(5)
	check(p.candidate is HookRing,"automatic target selects swing ring")
	Input.action_press("hook")
	await frames(1)
	Input.action_release("hook")
	Input.action_press("move_right")
	var released := false
	var swing_captured := false
	for i in 400:
		await frames(1)
		if not swing_captured and p.hook_state==Player.Hook.SWINGING:
			swing_captured = true
			await capture("07_swing")
		if not released and p.hook_state==Player.Hook.SWINGING and p.global_position.x>960.0 and p.velocity.x>0.0:
			Input.action_press("jump")
			await frames(1)
			Input.action_release("jump")
			released = true
		if room.is_solved:
			break
	Input.action_release("move_right")
	check(released and swing_captured,"real swing and jump release")
	check(room.is_solved,"mission completed through actual exit")
	await capture("08_exit")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
