extends Node
## Exercises the actual Player, Crate and HookRing scripts with real Godot physics.
var failures := 0

func _ready() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _run() -> void:
	var floor_body := StaticBody2D.new()
	var floor_shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(1200, 40)
	floor_shape.shape = rect
	floor_body.position = Vector2(600, 640)
	floor_body.add_child(floor_shape)
	add_child(floor_body)
	var player := Player.new()
	player.position = Vector2(300, 620)
	add_child(player)
	var ring := HookRing.new()
	ring.position = Vector2(450, 340)
	add_child(ring)
	await frames(12)
	check(player.is_on_floor() and player.candidate == ring, "ring targets normally")
	check(player._hook_audio._voices.size() == 6, "six reusable spatial chain voices")
	for voice: AudioStreamPlayer2D in player._hook_audio._voices.values():
		check(voice.stream is AudioStreamWAV and voice.stream.get_length() > 0.1, "metallic cue imported")
	var launch := player._hook_audio._voices["launch"] as AudioStreamPlayer2D
	var optional_path := "res://audio/hook_launch_rope.wav"
	var expected_path := optional_path if ResourceLoader.exists(optional_path,"AudioStream") else "res://audio/hook_launch.wav"
	check(launch.stream.resource_path==expected_path,"hook launch uses installed rope cue or original fallback")
	check(player.fire_hook(), "player starts hook action")
	check(player._hook_audio._serial > 0, "windup sound begins with input")
	await frames(2)
	check(player.hook_state == Player.Hook.WINDUP and player._sprite.animation == "hook_use_right" and player._sprite.frame < Player.AnimationAtlases.frame_at("hook_use",0.27) and player._held_hook.strength() > 0.0, "windup uses actual right action atlas")
	await frames(10)
	check(player.hook_state == Player.Hook.FLYING and player._sprite.animation == "spell_cast_right" and player._sprite.frame >= Player.AnimationAtlases.frame_at("spell_cast",0.15) and player._held_hook.strength() == 0.0, "flight starts after windup, and the hook has left her hand")
	check(player._hook_trail.size() > 0 and player._hook_trail.size() <= Player.HOOK_TRAIL_LIMIT, "flight trail is bounded")
	for i in 45:
		if player.hook_state == Player.Hook.SWINGING:
			break
		await frames(1)
	check(player.hook_state == Player.Hook.SWINGING, "hook latches onto ring")
	check(player._hook_impact_left > 0.0 and player._hook_impact_origin.distance_to(ring.global_position) < 2.0, "confirmed contact produces world-space impact")
	check(player._hook_trail.is_empty(), "flight trail clears on latch")
	var impact_before: float = player._hook_impact_left
	await frames(9)
	check(player._hook_impact_left < impact_before, "sustained latch does not retrigger burst")
	check(player.hook_state == Player.Hook.SWINGING and String(player._sprite.animation).begins_with("hook_swing_") and player._hook_swing.active, "swing uses dedicated overhead art")
	var local_grip: Vector2 = player._hook_swing.grip(player._sprite)
	check(local_grip.y < -55.0, "overhead grip is above torso")
	player.release_hook(true)
	check(player._hook_cooldown>0.0 and not player.fire_hook(),"short cooldown prevents immediate hook spam")
	await frames(2)
	check(player.hook_state == Player.Hook.IDLE and String(player._sprite.animation).begins_with("hook_release_") and player._sprite.position.is_zero_approx() and not player._hook_swing.active, "release enters airborne recovery and clears swing transform")
	await frames(12)
	check(String(player._sprite.animation).begins_with("hook_idle_") or String(player._sprite.animation).begins_with("hook_walk_") or String(player._sprite.animation).begins_with("hook_release_") or String(player._sprite.animation).begins_with("hook_jump_"), "airborne locomotion or release continues")
	check(is_zero_approx(player._hook_impact_left), "impact expires after release")
	ring.queue_free()
	player.global_position = Vector2(500, 620)
	player.velocity = Vector2.ZERO
	var crate := Crate.new()
	crate.position = Vector2(300, 598)
	add_child(crate)
	await frames(12)
	check(player.candidate == crate and player.fire_hook(), "left crate remains targetable")
	await frames(2)
	check(player._sprite.animation == "hook_use_left" and player._sprite.flip_h, "left action faces left")
	await frames(70)
	check(player.carried == crate and player.hook_state == Player.Hook.IDLE, "real crate pulled into carry state")
	check(not String(player._sprite.animation).begins_with("hook_use_") and not String(player._sprite.animation).begins_with("spell_cast_"), "carry clears hook animation")
	player.set_down()
	await frames(8)
	check(player.carried == null, "set-down still works")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)
