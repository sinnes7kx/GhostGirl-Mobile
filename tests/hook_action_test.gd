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
	for airborne in [false, true]:
		var clip := "hook_air" if airborne else "spell_cast"
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = load("res://player/ghost_girl_frames.tres")
		root.add_child(sprite)
		var action := Action.new()
		var launch := Atlases.frame_at(clip, Action.LAUNCH[clip])
		check(not sprite.sprite_frames.get_animation_loop(clip + "_right"), "throw never loops")
		action.begin(-1, airborne)
		check(action.update(sprite, true, false, 0.0, -1, 0.0, false) and sprite.frame == Atlases.frame_at("hook_air" if airborne else "hook_use", 0.0 if airborne else Action.RAISED.x) and sprite.animation == ("hook_air" if airborne else "hook_use") + "_left" and sprite.flip_h, "left windup starts at zero")
		action.update(sprite, true, false, 0.11, -1, 0.0, false)
		check(sprite.frame > 3 and sprite.frame < launch and sprite.animation == clip + "_left", "windup advances in order")
		action.update(sprite, false, true, 0.15, -1, 0.07, false)
		check(sprite.frame == launch, "launch shows the hook leaving her hand")
		action.update(sprite, false, true, 0.15, -1, 0.07, false)
		check(sprite.frame > launch, "arm follows through")
		action.update(sprite, false, true, 0.15, -1, 2.0, false)
		action.update(sprite, false, true, 0.15, -1, 1.0, false)
		var held := sprite.frame
		check(held == Atlases.frame_at(clip, Action.HOLD[clip]) and not sprite.is_playing(), "holds tether pose without replay")
		check(action.visual_hand(sprite, Vector2.ZERO).x < 0.0, "left-facing tether starts at hand")
		var recovering := action.update(sprite, false, false, 0.0, 1, 0.08, false)
		if airborne:
			check(not recovering, "falling takes over at once in the air")
		else:
			action.update(sprite, false, false, 0.0, 1, 0.08, false)
			check(recovering and sprite.frame > held and sprite.animation == clip + "_left", "recovery retains launch direction")
			for i in 40:
				action.update(sprite, false, false, 0.0, 1, 0.02, false)
			check(not action.update(sprite, false, false, 0.0, 1, 0.0, false), "returns to locomotion")
			action.begin(1)
			action.update(sprite, false, true, 0.15, 1, 0.0, false)
			action.update(sprite, false, false, 0.0, 1, 0.0, false)
			check(not action.update(sprite, false, false, 0.0, 1, 0.01, false, true), "walking off cuts the recovery short")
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
