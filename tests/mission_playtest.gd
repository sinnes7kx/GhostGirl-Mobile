extends Node
## Graphical, physics-driven campaign playthrough from the authored spawn.
## No teleporting, direct pickup, forced gate state or direct solved signal.
## Input actions are injected by this repeatable test, not a human playtest.
var failures := 0
var _capture_dir := ""
var _record_player: Player
var _record_origin := 0
var _record_last := -3
var _record_count := 0
var _trace: FileAccess
const MOTION_CROP := Vector2i(320,240)
const MOTION_LIMIT := 240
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

func _record_motion() -> void:
	if not is_instance_valid(_record_player) or _trace==null or _record_count>=MOTION_LIMIT:
		return
	var tick := Engine.get_physics_frames()-_record_origin
	if tick-_record_last<3:
		return
	_record_last = tick
	var p := _record_player
	var sprite := p._sprite
	if sprite==null:
		return
	var pixels := get_viewport().get_texture().get_image()
	if pixels.is_empty() or pixels.get_width()<MOTION_CROP.x or pixels.get_height()<MOTION_CROP.y:
		return
	var center := Vector2i(p.get_global_transform_with_canvas().origin)-Vector2i(0,55)
	var corner := center-Vector2i(160,120)
	corner.x = clampi(corner.x,0,pixels.get_width()-MOTION_CROP.x)
	corner.y = clampi(corner.y,0,pixels.get_height()-MOTION_CROP.y)
	var crop := pixels.get_region(Rect2i(corner,MOTION_CROP))
	var name := "frame_%04d.png" % _record_count
	if crop.save_png(_capture_dir.path_join("motion").path_join(name))!=OK:
		failures += 1
		return
	_trace.store_csv_line(PackedStringArray([name,str(tick),str(p.global_position.x),str(p.global_position.y),str(p.velocity.x),str(p.velocity.y),str(sprite.animation),str(sprite.frame),str(sprite.frame_progress),str(p.hook_state),str(p.is_on_floor())]))
	_record_count += 1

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
	if not _capture_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(_capture_dir.path_join("motion"))
		_trace = FileAccess.open(_capture_dir.path_join("motion/trace.csv"),FileAccess.WRITE)
		check(_trace!=null,"motion trace opened")
		if _trace!=null:
			_trace.store_csv_line(PackedStringArray(["frame_file","simulation_tick","x","y","vx","vy","animation","frame","frame_progress","hook_state","grounded"]))
			_record_player = p
			_record_origin = Engine.get_physics_frames()
			RenderingServer.frame_post_draw.connect(_record_motion)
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
	if RenderingServer.frame_post_draw.is_connected(_record_motion):
		RenderingServer.frame_post_draw.disconnect(_record_motion)
		_trace.close()
		check(_record_count>20 and _record_count<=MOTION_LIMIT,"bounded chronological animation capture: %d frames" % _record_count)
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
