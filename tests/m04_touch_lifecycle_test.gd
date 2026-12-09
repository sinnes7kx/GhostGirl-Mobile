extends Node
## Real room and synthetic viewport touch events; no device claims.
var failures := 0
var room: Room
var touch: TouchControls
var player: Player
var hud: CanvasLayer
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func finger(index: int, pos: Vector2, pressed: bool, canceled := false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	e.canceled = canceled
	get_viewport().push_input(e,true)
func drag(index: int, pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	get_viewport().push_input(e,true)
func held_hand() -> void:
	finger(1,touch._buttons()["hand"],true)
	await frames(3)
func still_carrying() -> bool:
	return player.carried!=null and player._hand_down_time<0.0 and player._object_phase==Player.ObjectPhase.NONE
func restore_crate() -> void:
	player._cancel_object_action()
	if player.carried==null:
		player.pick_up(room.get_node("Crate") as Crate)
func _run() -> void:
	room = load("res://rooms/weighed_door.tscn").instantiate() as Room
	get_tree().root.add_child(room)
	get_tree().current_scene = room
	hud = room.get_node("HUD")
	touch = hud.touch
	player = room.get_node("Player") as Player
	await frames(40)
	player.pick_up(room.get_node("Crate") as Crate)
	await frames(3)
	await held_hand()
	check(player._hand_down_time>=0.0,"touch arms normal hand gesture")
	finger(1,touch._buttons()["hand"],false,true)
	await frames(4)
	check(still_carrying(),"canceled hand does not throw")
	restore_crate()
	await held_hand()
	var pad := touch._safe_rect().position + Vector2(150, touch._safe_rect().size.y-120)
	finger(3,pad,true)
	drag(3,pad+Vector2(45,-25))
	check(Controls.hook_pad_active and Input.is_action_pressed("move_right") and Input.is_action_pressed("hand"),"movement and hand both held before pause")
	hud._open_pause()
	await get_tree().process_frame
	check(get_tree().paused and not Input.is_action_pressed("hand") and not Input.is_action_pressed("move_right") and not Controls.hook_pad_active,"pause releases both held fingers")
	hud._close_pause()
	drag(3,pad+Vector2(65,-25))
	finger(3,pad,false)
	finger(1,touch._buttons()["hand"],false)
	await frames(4)
	check(not Input.is_action_pressed("move_right") and not Controls.hook_pad_active,"stale finger motion after resume stays neutral")
	check(still_carrying(),"resume does not throw held crate")
	restore_crate()
	await held_hand()
	touch.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(4)
	check(still_carrying(),"focus loss cancels hand without throwing")
	restore_crate()
	await held_hand()
	touch.configure(true,1.2,0.35)
	await frames(4)
	check(still_carrying(),"layout change cancels hand without throwing")
	restore_crate()
	await held_hand()
	finger(2,touch._buttons()["hand"],true)
	finger(1,touch._buttons()["hand"],false,true)
	check(Input.is_action_pressed("hand"),"canceling first duplicate finger retains hand")
	finger(2,touch._buttons()["hand"],false,true)
	await frames(4)
	check(still_carrying(),"canceling final duplicate finger preserves crate")
	restore_crate()
	await held_hand()
	finger(1,touch._buttons()["hand"],false)
	await frames(4)
	check(player._object_phase==Player.ObjectPhase.THROW or player.carried==null,"intentional tap still throws")
	await frames(65)
	restore_crate()
	finger(1,touch._buttons()["hand"],true)
	await frames(ceili(player.hold_to_drop*60.0)+5)
	check(player._object_phase==Player.ObjectPhase.DROP or player.carried==null,"intentional long press still drops")
	finger(1,touch._buttons()["hand"],false)
	await frames(65)
	touch.configure(false,1.0,0.35)
	pad = touch._safe_rect().position + Vector2(150,touch._safe_rect().size.y-120)
	finger(3,pad,true)
	drag(3,pad+Vector2(45,-25))
	finger(4,touch._buttons()["hook"],true)
	check(Input.is_action_pressed("move_right") and Input.is_action_pressed("hook"),"two held fingers before real restart")
	var old_id := room.get_instance_id()
	hud._restart_room()
	check(Controls.scene_veil.active,"restart begins real scene transition")
	finger(5,touch._buttons()["jump"],true)
	check(not Input.is_action_pressed("jump"),"new gesture rejected while transition active")
	for i in 100:
		await get_tree().process_frame
	room = get_tree().current_scene as Room
	check(is_instance_valid(room) and room.get_instance_id()!=old_id and not Controls.scene_veil.active,"restart replaces room and completes transition")
	check(not Input.is_action_pressed("move_right") and not Input.is_action_pressed("hook") and not Controls.hook_pad_active,"restart clears all held input and aim")
	hud = room.get_node("HUD")
	touch = hud.touch
	finger(6,touch._buttons()["jump"],true)
	check(Input.is_action_pressed("jump"),"fresh touch works in restarted room")
	finger(6,touch._buttons()["jump"],false)
	get_tree().current_scene = self
	room.queue_free()
	await get_tree().process_frame
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
