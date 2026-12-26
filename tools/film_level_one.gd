extends SceneTree
# Films level 1, by its puzzle (A) or over the gate (B): godot --path . --fixed-fps 60 -s tools/film_level_one.gd -- OUT_DIR A
var p; var room; var n=0; var dir=""; var rec=true
func _init(): run.call_deferred()
func go(k):
	for i in k:
		await physics_frame
		if rec:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%04d.jpg"%[dir,n],0.93)
			n+=1
func tap(a,k=2): Input.action_press(a); await go(k); Input.action_release(a)
func to(x):
	Input.action_press("move_right")
	for i in 260:
		await go(1)
		if p.global_position.x>=x: break
	Input.action_release("move_right")
func run():
	var a := OS.get_cmdline_user_args(); dir=a[0]
	var cos = root.get_node("Cosmetics"); cos.save_path="user://film.json"; cos.reset()
	room = load("res://rooms/weighed_door.tscn").instantiate(); root.add_child(room); current_scene=room; p=room.get_node("Player")
	RenderingServer.render_loop_enabled=false
	for i in 25: await physics_frame
	RenderingServer.render_loop_enabled=true
	room.get_node("HUD").touch.visible=false
	if a[1]=="A":
		await go(30); await to(220); await tap("hook",3); await go(62); await to(735); await go(14); await tap("hand"); await go(80)
		await tap("hook",1); Input.action_press("move_right"); var rel=false
		for i in 300:
			await go(1)
			if not rel and p.hook_state==2 and p.global_position.x>1040 and p.velocity.x>0: Input.action_press("jump"); await go(1); Input.action_release("jump"); rel=true
			if rel and p.global_position.x>1290: break
		Input.action_release("move_right"); await go(40); await tap("spell"); await go(50)
	else:
		p.global_position=Vector2(560,619); await go(25); Input.action_press("move_right"); await go(24); Input.action_press("jump")
		var ring=room.get_node("Ring"); var hooked=false; var let=false; var way=1.0; var swings=1
		for i in 700:
			await go(1)
			if i==14: Input.action_release("jump")
			if i>12 and not hooked and p.candidate==ring: Input.action_press("hook"); await go(1); Input.action_release("hook"); hooked=true
			if hooked and not let and p.hook_state==2 and signf(p.velocity.x)==-way:
				way=-way; swings+=1 if way>0.0 else 0; Input.action_release("move_right"); Input.action_release("move_left"); Input.action_press("move_right" if way>0.0 else "move_left")
			if hooked and not let and swings>=2 and p.hook_state==2 and p.global_position.x>ring.position.x+222 and p.velocity.x>0: Input.action_press("jump"); await go(1); Input.action_release("jump"); let=true
			if room.is_solved: break
		Input.action_release("move_right"); await go(290)
	quit()
