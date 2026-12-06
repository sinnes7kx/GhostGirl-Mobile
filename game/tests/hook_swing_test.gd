extends SceneTree
const Atlases = preload("res://player/animation_atlases.gd")
const Swing = preload("res://player/hook_swing_animation.gd")
var failures := 0
func _initialize() -> void:
	_run.call_deferred()
func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1
func _run() -> void:
	var frames := Atlases.build()
	for row in 2:
		var anim := "hook_swing_right" if row == 0 else "hook_swing_left"
		var ok := frames.has_animation(anim)
		if ok:
			ok = frames.get_frame_count(anim) == 8 and not frames.get_animation_loop(anim)
			for i in frames.get_frame_count(anim):
				var tex := frames.get_frame_texture(anim, i) as AtlasTexture
				ok = ok and tex.region == Rect2(2 + 271*i, 362*row, 271, 362) and tex.filter_clip
		check(ok, anim + " ordered clipped atlas cells")
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	root.add_child(sprite)
	var swing := Swing.new()
	check(swing.present(sprite, Vector2(0,-280), Vector2.ZERO, 1, 1.0/60.0), "overhead pose selected")
	check(sprite.animation == "hook_swing_right" and sprite.frame == 0 and not sprite.is_playing(), "starts with hanging pose")
	var stationary := swing.grip(sprite)
	check(stationary.y < -90.0, "hands above head")
	for i in 30:
		swing.present(sprite, Vector2(0,-280), Vector2(460,0), 1, 1.0/60.0)
	check(sprite.frame == 3, "fast traverse uses flowing hair pose")
	check(swing.grip(sprite).is_equal_approx(stationary), "grip stable across frames")
	for i in 40:
		swing.present(sprite, Vector2(0,-280), Vector2(10,0), 1, 1.0/60.0)
	check(sprite.frame >= 6, "slowing settles into trailing poses")
	for i in 30:
		swing.present(sprite, Vector2(150,-250), Vector2(-350,0), 1, 1.0/60.0)
	check(sprite.animation == "hook_swing_left" and not sprite.flip_h, "reversal uses left row without double mirroring")
	check(sprite.rotation > 0.0 and not sprite.position.is_zero_approx(), "art leans towards ring around torso")
	var expected := sprite.transform * (Swing.GRIP_LEFT - Vector2(Atlases.CELL)/2.0 + sprite.offset)
	check(swing.grip(sprite).is_equal_approx(expected), "chain grip includes scale and tilt")
	swing.reset()
	check(not swing.active, "reset clears swing state")
	print("RESULT %d failures" % failures)
	quit(failures)
