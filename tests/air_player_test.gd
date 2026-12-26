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
	var atlases = preload("res://player/animation_atlases.gd")
	# Presentation-only fixtures compare actual authored contact poses under
	# controlled impact inputs. Full player jump/hook fixtures follow below.
	var gentle := Air.new()
	gentle.update(0.02,true,false)
	gentle.update(0.10,false,false,200.0)
	gentle.update(0.016,true,false,220.0)
	var hard := Air.new()
	hard.update(0.02,true,false)
	hard.update(0.25,false,false,730.0)
	hard.update(0.016,true,false,730.0)
	var moving := Air.new()
	moving.update(0.02,true,false)
	moving.update(0.25,false,false,730.0)
	moving.update(0.016,true,false,730.0,260.0)
	check(gentle.landing_duration<hard.landing_duration and hard.landing_impact>gentle.landing_impact,"landing recovery reflects actual fall severity")
	check(moving.landing_duration<hard.landing_duration and moving.landing_duration>=0.10,"running landing shortens presentation recovery")
	var arc := Air.new()
	arc.update(0.02,true,false)
	arc.update(0.20,false,false,0.0)
	arc.present(player._sprite,Vector2(0,200),1)
	arc.present(player._sprite,Vector2(0,-120),1)
	check(player._sprite.frame>=atlases.frame_at("hook_jump",0.45),"midair correction never rewinds takeoff animation")
	arc.reset()
	check(arc._air_pose==0 and arc.landing_impact==0.0,"reset clears presentation impact and arc chronology")
	await frames(2)
	player._sprite.pause()
	atlases.select(player._sprite,"hook_idle",1)
	check(player._sprite.is_playing(),"paused same-name idle resumes")
	var starting_x := player.position.x
	Input.action_press("move_right")
	await frames(24)
	var walking_frame := player._sprite.frame
	check(player._sprite.animation=="hook_walk_right" and walking_frame>0 and player.position.x>starting_x,"distance-driven authored walk advances")
	Input.action_release("move_right")
	await frames(16)
	check(player._sprite.animation=="hook_idle_right" and player._sprite.is_playing(),"stopping restores animated idle")
	# A solid wall prevents both gait progress and audible foot contacts.
	var wall := StaticBody2D.new()
	var wall_shape := CollisionShape2D.new()
	var wall_rect := RectangleShape2D.new()
	wall_rect.size = Vector2(20,300)
	wall_shape.shape = wall_rect
	wall.add_child(wall_shape)
	wall.position = player.position+Vector2(45,-110)
	add_child(wall)
	Input.action_press("move_right")
	await frames(30)
	var stalled_x := player.position.x
	var bank := player.get_node("GameplayFeedback") as GameplayFeedback
	var cues := bank._serial
	await frames(24)
	check(absf(player.position.x-stalled_x)<0.2 and player._sprite.animation=="hook_idle_right" and bank._serial==cues,"blocked feet do not run or trigger footsteps")
	Input.action_release("move_right")
	wall.queue_free()
	player.position = Vector2(500,620)
	player.velocity = Vector2.ZERO
	await frames(12)
	Input.action_press("move_right",0.45)
	await frames(24)
	check(player._sprite.animation=="stroll_right" and player.velocity.x<150.0,"a tilted stick is a stroll")
	Input.action_release("move_right")
	await frames(16)
	player.position = Vector2(500,620)
	player._idle_time = player.nail_check_after-0.05
	await frames(8)
	check(player._sprite.animation=="idle_nails_right","left alone, she checks her nails")
	Input.action_press("move_right")
	await frames(4)
	check(player._sprite.animation=="hook_walk_right","and drops it the moment she is needed")
	Input.action_release("move_right")
	await frames(16)
	Input.action_press("jump")
	await frames(2)
	check(not player.is_on_floor() and player.velocity.y < -400 and player._sprite.animation == "hook_jump_right", "immediate physics takeoff and right pose")
	var apex := false
	var falling := false
	var landing := false
	var previous := -1
	var steady := true
	for i in 100:
		await frames(1)
		var at := player._sprite.frame
		if not player.is_on_floor():
			steady = steady and at>=previous and player._sprite.animation=="hook_jump_right"
			previous = at
			apex = apex or absi(at-atlases.frame_at("hook_jump",0.34))<=1
			falling = falling or at>atlases.frame_at("hook_jump",0.55)
		elif player._sprite.animation == "hook_jump_right" and at >= atlases.frame_at("hook_jump",0.76):
			landing = true
			break
	check(steady,"one jump, one unbroken motion")
	Input.action_release("jump")
	check(apex, "apex pose follows velocity")
	check(falling, "fall pose follows velocity")
	check(landing, "ground contact enters landing")
	await frames(40)
	check(player._sprite.animation == "land_tidy_right", "standing still after a jump, she hopes nobody saw that")
	await frames(170)
	check(player._sprite.animation == "hook_idle_right" and player._sprite.is_playing(), "landing returns to looping idle")
	player.facing = -1
	Input.action_press("jump")
	await frames(2)
	check(player._sprite.animation == "hook_jump_left" and player._sprite.flip_h, "left jump faces left")
	Input.action_release("jump")
	await frames(240)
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
	await frames(28)
	check(not String(player._sprite.animation).begins_with("hook_release_"), "release ends without looping")
	player.fade_and_respawn()
	check(not player._air.releasing(), "respawn cancels air recovery")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)
