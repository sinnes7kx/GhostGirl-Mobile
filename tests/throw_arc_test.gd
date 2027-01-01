extends "res://tests/cosmetic_motion_render_test.gd"
## The streak of light behind a throw lies on the path of her hand, in whichever animation she plays.
const ATLASES := preload("res://player/animation_atlases.gd")
var player: Player

func _run() -> void:
	capture_dir = OS.get_environment("GHOST_GIRL_CAPTURE_DIR")
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	var cos := get_tree().root.get_node("Cosmetics")
	cos.save_path = "user://throw_arc_fixture.json"
	cos.reset()
	for clip: String in MoonArc.SWINGS:
		var swing: Vector2 = MoonArc.SWINGS[clip]
		var way := MoonArc.path(clip)
		check(way[0].is_equal_approx(ATLASES.offset_at(clip,"grip",swing.x,1)) and way[-1].is_equal_approx(ATLASES.offset_at(clip,"grip",swing.y,1)),"begins and ends at her hand: "+clip)
		var off := 0.0
		for i in way.size():
			off = maxf(off,way[i].distance_to(ATLASES.offset_at(clip,"grip",lerpf(swing.x,swing.y,float(i)/(way.size()-1)),1)))
		check(off<5.0,"stays on her hand's path, %.1f pixels at most: %s" % [off,clip])
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(3000,40)
	shape.shape = rect
	floor_body.position = Vector2(600,640)
	floor_body.add_child(shape)
	add_child(floor_body)
	player = load("res://player/player.tscn").instantiate() as Player
	player.position = Vector2(400,620)
	add_child(player)
	player._cam.enabled = false
	var ring := HookRing.new()
	ring.position = Vector2(620,420)
	add_child(ring)
	await frames(12)
	check(player.fire_hook(),"throws the hook from the ground")
	await film("spell_cast","hook_ground")
	player.release_hook(false)
	await frames(60)
	player.position = Vector2(400,560)
	player.velocity = Vector2(0,-260)
	await frames(3)
	check(not player.is_on_floor() and player.fire_hook(),"throws the hook in the air")
	await film("hook_air")
	player.release_hook(false)
	await frames(90)
	ring.queue_free()
	player.position = Vector2(400,620)
	player.velocity = Vector2.ZERO
	player.facing = -1
	await frames(20)
	check(player.start_spell_cast(),"casts")
	await film("spell_cast")
	await frames(70)
	var crate := Crate.new()
	crate.position = player.position+Vector2(44*player.facing,-22)
	add_child(crate)
	await frames(12)
	Input.action_press("hand")
	await frames(2)
	Input.action_release("hand")
	await frames(45)
	check(player.carried==crate,"holds a crate")
	Input.action_press("hand")
	await frames(2)
	Input.action_release("hand")
	await frames(8)
	await film("object_throw")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)

## Follow the whole swing, two physics frames at a time.
func film(clip: String, title := "") -> void:
	var seen := false
	var farthest := 0.0
	for i in 16:
		get_viewport().canvas_transform = Transform2D(0.0,Vector2.ONE*3.0,0.0,Vector2(640,520)-player.global_position*3.0)
		var arc := player._moon_arc
		if arc.active():
			seen = true
			check(arc._clip==clip and signf(arc.transform.x.x)==float(player.facing),"the streak of %s, on her side" % clip) if i==4 else null
			var swing: Vector2 = MoonArc.SWINGS[clip]
			if ATLASES.base_of(player._sprite.animation)==clip and arc._time>=swing.x and arc._time<=swing.y:
				var tip := MoonArc.path(clip)[roundi(inverse_lerp(swing.x,swing.y,arc._time)*MoonArc.PIECES)]
				farthest = maxf(farthest,(arc.transform*tip).distance_to(ATLASES.point(player._sprite,"grip")))
		await capture("%s_%02d" % [title if title!="" else clip,i])
		await frames(1)
	check(seen and farthest<7.0,"its tip keeps to her hand, %.1f pixels at most: %s" % [farthest,clip])
	await frames(20)
	check(not player._moon_arc.active(),"and is gone soon after: "+clip)
