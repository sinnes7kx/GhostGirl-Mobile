extends "res://tests/cosmetic_motion_render_test.gd"
## The Eternal scythe is seen from all round: it rolls in her fist, whirls when thrown, and is a real model in the 3D view.
const ID := "hook_soul_reaper"
const ATLASES := preload("res://player/animation_atlases.gd")

func _run() -> void:
	capture_dir = OS.get_environment("GHOST_GIRL_CAPTURE_DIR")
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	var cos := get_tree().root.get_node("Cosmetics")
	cos.save_path = "user://turning_scythe_fixture.json"
	cos.reset()
	cos.owned.append({"id":ID,"tier":4,"tint":0,"wear":0,"shimmer":false,"roll_seed":1})
	cos.equip(cos.owned.size()-1)
	var sheet: Texture2D = cos.look_texture(ID)
	var cells: Vector2i = cos.cells(ID)
	check(cells.x*cells.y==48 and sheet.get_width()%cells.x==0 and sheet.get_height()%cells.y==0,"48 whole views")
	check(cos.hook_texture_for(cos.worn_instance("hook"))==cos.wardrobe_icon(ID),"cards show one scythe, not all views")
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(3000,40)
	shape.shape = rect
	floor_body.position = Vector2(600,640)
	floor_body.add_child(shape)
	add_child(floor_body)
	var player := load("res://player/player.tscn").instantiate() as Player
	player.position = Vector2(400,620)
	add_child(player)
	player._cam.enabled = false
	var ring := HookRing.new()
	ring.position = Vector2(620,420)
	add_child(ring)
	get_viewport().canvas_transform = Transform2D(0.0,Vector2.ONE*3.0,0.0,Vector2(480,600)-player.position*3.0)
	await frames(12)
	var seen := {}
	for i in 360:
		await frames(1)
		seen[player._held_hook._used.position] = true
		if i%60==0: await capture("held_%d" % (i/60))
	check(seen.size()>=8,"it rolls in her fist, %d views" % seen.size())
	check(player.fire_hook(),"throws it")
	var poses := []
	var behind := true
	var swung := 0
	for i in 30:
		var base: String = ATLASES.base_of(player._sprite.animation)
		if poses.is_empty() or poses[-1]!=base: poses.append(base)
		if player.hook_state==Player.Hook.WINDUP and not is_nan(player._held_hook.swing):
			behind = behind and player._held_hook.show_behind_parent
			swung += 1
		await capture("flight_%02d" % i)
		if player.hook_state==Player.Hook.SWINGING: break
		await frames(1)
	check(player.hook_state==Player.Hook.SWINGING,"it latches")
	check(poses.slice(-3).has("spell_cast") and poses.has("hook_use"),"lifted, then pushed forward over her head: "+str(poses))
	check(swung>4 and behind and not player._held_hook.show_behind_parent,"its shaft stays behind her while she swings it, and only then")
	await frames(20)
	await capture("latched")
	player.release_hook(false)
	player.queue_free()
	ring.queue_free()
	floor_body.queue_free()
	get_viewport().canvas_transform = Transform2D.IDENTITY
	var stage: Control = load("res://ui/wardrobe_stage_3d.tscn").instantiate()
	stage.size = Vector2(700,700)
	add_child(stage)
	await frames(4)
	stage.finish_loading()
	stage.touched = true
	stage.set_look({"hook":cos.worn_instance("hook")})
	check(not (stage.pieces.hook as Node3D).find_children("*","MeshInstance3D",true,false).is_empty() and (stage.pieces.hook as Node3D).get_child(0) is Node3D and not stage.pieces.hook.get_child(0) is MeshInstance3D,"a model in her hand in the 3D view")
	for i in 4:
		stage.yaw = -0.5+i*0.9
		await frames(6)
		await capture("stage_%d" % i)
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
