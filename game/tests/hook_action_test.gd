extends SceneTree
const Atlases = preload("res://player/animation_atlases.gd")
const Action = preload("res://player/hook_action_animation.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1

func _run() -> void:
	for use_art in [false, true]:
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = Atlases.build(use_art)
		root.add_child(sprite)
		var action := Action.new()
		check(sprite.sprite_frames.get_frame_count("hook_use_right") == 8 and sprite.sprite_frames.get_frame_count("hook_use_left") == 8, "eight frames per direction")
		check(not sprite.sprite_frames.get_animation_loop("hook_use_right"), "throw never loops")
		action.begin(-1)
		check(action.update(sprite, true, false, 0.0, -1, 0.0, false) and sprite.frame == 0 and sprite.animation == "hook_use_left" and not sprite.flip_h, "left windup starts at zero")
		action.update(sprite, true, false, 0.11, -1, 0.0, false)
		check(sprite.frame == 2, "windup advances in order")
		action.update(sprite, false, true, 0.15, -1, 0.07, false)
		check(sprite.frame == 3, "launch starts on fourth frame")
		action.update(sprite, false, true, 0.15, -1, 0.07, false)
		check(sprite.frame == 4, "launch advances to fifth frame")
		action.update(sprite, false, true, 0.15, -1, 2.0, false)
		action.update(sprite, false, true, 0.15, -1, 1.0, false)
		check(sprite.frame == 5 and not sprite.is_playing(), "holds tether pose without replay")
		check(action.visual_hand(sprite, Vector2.ZERO).x < 0.0, "left-facing tether starts at hand")
		action.update(sprite, false, false, 0.0, 1, 0.08, false)
		check(sprite.frame == 6 and sprite.animation == "hook_use_left", "recovery retains launch direction")
		action.update(sprite, false, false, 0.0, 1, 0.08, false)
		check(sprite.frame == 7, "recovery reaches final frame")
		check(not action.update(sprite, false, false, 0.0, 1, 0.0, false), "returns to locomotion")
		Atlases.select(sprite, "hook_idle", 1)
		check(sprite.is_playing(), "idle resumes normally")
		action.begin(1)
		action.update(sprite, false, true, 0.15, 1, 0.0, false)
		check(not action.update(sprite, false, false, 0.0, 1, 0.0, true), "carrying cancels hook recovery")
		action.begin(1)
		action.cancel()
		check(not action.update(sprite, false, false, 0.0, 1, 0.0, false), "respawn cancellation resets action")
		sprite.queue_free()
	await process_frame
	print("RESULT %d failures" % failures)
	quit(failures)
