extends Node
const Air = preload("res://player/air_animation.gd")
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func _run() -> void:
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(1800,40)
	shape.shape = rect
	floor_body.position = Vector2(900,640)
	floor_body.add_child(shape)
	add_child(floor_body)
	var player := Player.new()
	player.position = Vector2(500,620)
	add_child(player)
	await frames(12)
	check(player.is_on_floor(), "grounded at start")
	for base in ["hook_jump", "hook_release"]:
		for row in 2:
			var name: String = base + ("_right" if row == 0 else "_left")
			var sf: SpriteFrames = player._sprite.sprite_frames
			var ok := sf.has_animation(name) and sf.get_frame_count(name) == 8 and not sf.get_animation_loop(name)
			if ok:
				for i in 8:
					var tex := sf.get_frame_texture(name,i) as AtlasTexture
					ok = ok and tex.region == Rect2(2+271*i,362*row,271,362) and tex.filter_clip
			check(ok, name + " atlas chronology and regions")
	Input.action_press("jump")
	await frames(2)
	check(not player.is_on_floor() and player.velocity.y < -400 and player._sprite.animation == "hook_jump_right", "immediate physics takeoff and right pose")
	var apex := false
	var falling := false
	var landing := false
	for i in 100:
		await frames(1)
		if not player.is_on_floor() and player._sprite.frame == 3:
			apex = true
		if not player.is_on_floor() and player._sprite.frame == 4:
			falling = true
		if player.is_on_floor() and player._sprite.animation == "hook_jump_right" and player._sprite.frame >= 5:
			landing = true
			break
	Input.action_release("jump")
	check(apex, "apex pose follows velocity")
	check(falling, "fall pose follows velocity")
	check(landing, "ground contact enters landing")
	await frames(20)
	check(player._sprite.animation == "hook_idle_right" and player._sprite.is_playing(), "landing returns to looping idle")
	player.facing = -1
	Input.action_press("jump")
	await frames(2)
	check(player._sprite.animation == "hook_jump_left" and not player._sprite.flip_h, "left jump selects mirrored row")
	Input.action_release("jump")
	await frames(80)
	check(player.is_on_floor() and player._sprite.animation == "hook_idle_left", "short hop returns to left idle")
	var ring := HookRing.new()
	ring.position = Vector2(650,340)
	add_child(ring)
	await frames(5)
	check(player.fire_hook(), "ring launch begins")
	for i in 60:
		await frames(1)
		if player.hook_state == Player.Hook.SWINGING:
			break
	await frames(8)
	check(player.hook_state == Player.Hook.SWINGING and player._hook_swing.active, "real overhead swing")
	player.release_hook(true)
	await frames(2)
	check(String(player._sprite.animation).begins_with("hook_release_") and player._sprite.position.is_zero_approx(), "midair release has dedicated pose and clears swing transform")
	await frames(24)
	check(not String(player._sprite.animation).begins_with("hook_release_"), "release ends without looping")
	player.fade_and_respawn()
	check(not player._air.releasing(), "respawn cancels air recovery")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)
