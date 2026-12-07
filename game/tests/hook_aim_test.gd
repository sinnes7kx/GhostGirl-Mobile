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
func aim_mouse(p: Player,point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = p.get_canvas_transform()*point
	Input.parse_input_event(event)
func _run() -> void:
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(1200,40)
	shape.shape = rect
	floor_body.position = Vector2(600,640)
	floor_body.add_child(shape)
	add_child(floor_body)
	var p := Player.new()
	p.position = Vector2(500,620)
	add_child(p)
	var overhead := HookRing.new()
	overhead.position = Vector2(500,340)
	add_child(overhead)
	var diagonal := HookRing.new()
	diagonal.position = Vector2(735,360)
	add_child(diagonal)
	var cube := Crate.new()
	cube.position = Vector2(665,598)
	add_child(cube)
	await frames(15)
	check(p.is_on_floor() and p.candidate==cube,"neutral aim retains nearby target")
	check(cube._selection_light>0.0 and overhead._selection_light==0.0,"only selected crate receives soft glow")
	check(overhead._ring_texture!=null and overhead._chain_texture!=null,"all standalone anchors use imported painted textures")
	for kind in ["ring","chain"]:
		var preferred: String = "res://art/weighed_door/"+str(kind)+"2.png"
		check(HookRing.art_path(kind)==(preferred if ResourceLoader.exists(preferred) else "res://art/weighed_door/"+str(kind)+".png"),"silver artwork preferred when present: "+str(kind))
	aim_mouse(p,overhead.global_position)
	await frames(2)
	check(p.candidate==cube,"moving cursor overhead does not change automatic hook target")
	aim_mouse(p,diagonal.global_position)
	await frames(2)
	check(p.candidate==cube,"diagonal cursor does not redirect hook")
	aim_mouse(p,p.hand_position()+Vector2(-300,0))
	await frames(2)
	check(p.candidate==cube and p._aim_direction()==Vector2.ZERO,"cursor away cannot disable automatic hook")
	var pad := TouchControls.new()
	add_child(pad)
	await frames(2)
	pad._pad_finger = 17
	pad._pad_origin = Vector2(150,550)
	pad._pad_pos = pad._pad_origin+Vector2(0,-65)
	pad._apply_pad()
	await frames(2)
	check(Controls.hook_pad_aim.is_equal_approx(Vector2.UP) and not Input.is_action_pressed("move_left") and not Input.is_action_pressed("move_right"),"vertical pad aims up without horizontal movement")
	check(p.candidate==overhead,"deliberate upward pad selects overhead ring")
	await frames(14)
	check(overhead._selection_light>0.9 and not cube.highlighted,"selected anchor eases to visible light")
	pad._pad_pos = pad._pad_origin
	pad._apply_pad()
	await frames(2)
	check(Controls.hook_pad_aim==Vector2.ZERO and p.candidate==cube,"neutral pad restores automatic hook target")
	pad._pad_pos = pad._pad_origin+Vector2(48,-48)
	pad._apply_pad()
	await frames(2)
	check(p.candidate==diagonal and Input.is_action_pressed("move_right"),"diagonal aim retains horizontal movement")
	pad._pad_pos = pad._pad_origin+Vector2(0,-65)
	pad._apply_pad()
	await frames(8)
	var before := p.global_position
	Input.action_press("hook")
	await frames(2)
	Input.action_release("hook")
	check(p.hook_target==overhead and p.hook_state==Player.Hook.WINDUP,"real hook input selects aimed ring")
	pad._pad_pos = pad._pad_origin+Vector2(65,0)
	pad._apply_pad()
	pad.release_all()
	await frames(35)
	check(p.hook_target==overhead and p.hook_state==Player.Hook.SWINGING,"aim changes cannot redirect an existing tether")
	check(not Controls.hook_pad_active and Controls.hook_pad_aim==Vector2.ZERO,"pad release clears aim")
	p.release_hook(false)
	await frames(30)
	# Reset to isolate occlusion while preserving actual query/collision checks.
	p.global_position = before
	p.velocity = Vector2.ZERO
	await frames(12)
	var wall := Block.new()
	wall.position = Vector2(420,425)
	wall.size = Vector2(170,30)
	add_child(wall)
	await frames(3)
	Controls.hook_pad_active = true
	Controls.hook_pad_aim = Vector2.UP
	await frames(2)
	check(p.candidate!=overhead,"solid ceiling blocks aimed hook")
	Controls.hook_pad_active = false
	Controls.hook_pad_aim = Vector2.ZERO
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
