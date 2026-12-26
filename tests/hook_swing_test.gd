extends SceneTree
const Atlases = preload("res://player/animation_atlases.gd")
const Swing = preload("res://player/hook_swing_animation.gd")
const ROPE := 220.0
var failures := 0
func _initialize() -> void:
	_run.call_deferred()
func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1
func _run() -> void:
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = load("res://player/ghost_girl_frames.tres")
	root.add_child(sprite)
	var swing := Swing.new()
	# A real pendulum, starting far out on the left.
	var angle := 0.9
	var spin := 0.0
	var dt := 1.0 / 60.0
	var held := true
	var last := -1
	var jump := 0
	var turned := 0
	var frames_seen := {}
	var side := 1
	for i in 300:
		spin -= Swing.GRAVITY / ROPE * sin(angle) * dt
		angle += spin * dt
		var ring := Swing.BODY_PIVOT + Vector2(sin(angle), -cos(angle)) * ROPE
		var speed := Vector2(cos(angle), sin(angle)) * -spin * ROPE
		check_quiet(swing.present(sprite, ring, speed, 1, dt))
		if i == 0:
			check(sprite.animation == "hook_swing_right" and not sprite.is_playing(), "first pass goes towards the ring")
		if i > 20:
			var along := (ring - Swing.BODY_PIVOT).normalized()
			var hand := swing.grip(sprite) - Swing.BODY_PIVOT
			held = held and absf(hand.length() - Swing.HAND_REACH) < 0.1 and hand.normalized().dot(along) > 0.98
		if swing.direction != side:
			side = swing.direction
			turned += 1
			last = -1
		elif last >= 0:
			jump = maxi(jump, absi(sprite.frame - last))
		last = sprite.frame
		frames_seen[sprite.frame] = true
	check(turned >= 3, "every way back shows the mirrored pass")
	check(held, "both hands stay on the chain, above the body")
	check(jump <= 3, "passes run without skipping (largest step %d)" % jump)
	check(frames_seen.size() > 34, "the whole clip is used (%d cells)" % frames_seen.size())
	check(sprite.flip_h == (swing.direction < 0), "mirroring follows the direction")
	for i in 90:
		swing.present(sprite, Vector2(0, -260), Vector2(4, 0), 1, dt)
	check(absf(sprite.rotation) < 0.02 and absi(sprite.frame - Atlases.frame_at("hook_swing", 0.55)) <= 1, "hanging still, she simply hangs")
	swing.reset()
	check(not swing.active, "reset clears swing state")
	print("RESULT %d failures" % failures)
	quit(failures)
func check_quiet(ok: bool) -> void:
	if not ok:
		check(false, "swing pose missing")
