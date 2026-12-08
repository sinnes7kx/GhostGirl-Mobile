extends Node
const Atlases = preload("res://player/animation_atlases.gd")
const Orb = preload("res://player/moon_orb_effect.gd")
var failures := 0

func _ready() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1

func _run() -> void:
	var frames := Atlases.build()
	for anim in ["hook_idle", "hook_walk", "spell_cast"]:
		for row in 2:
			var name: String = anim + ("_right" if row == 0 else "_left")
			if not frames.has_animation(name):
				check(false, name + " missing")
				continue
			var ok: bool = frames.get_frame_count(name) == 8 and frames.get_animation_loop(name) == (anim != "spell_cast")
			for i in frames.get_frame_count(name):
				var frame := frames.get_frame_texture(name, i) as AtlasTexture
				ok = ok and frame.region == Rect2(2 + 271 * i, 362 * row, 271, 362) and frame.filter_clip
			check(ok, name + " regions, order and loop")
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	add_child(sprite)
	check(Atlases.select(sprite, "hook_idle", -1) and sprite.animation == "hook_idle_left" and not sprite.flip_h, "left row uses authored mirror only")
	check(is_equal_approx((335.0 - 362.0/2.0 + sprite.offset.y) * sprite.scale.y, 0.0), "foot anchor at origin")
	check(Atlases.select(sprite, "spell_cast", 1) and sprite.animation == "spell_cast_right", "cast selected")
	await get_tree().create_timer(0.9).timeout
	check(not sprite.is_playing() and sprite.frame == 7, "cast completes once on last frame")
	var orb := Orb.new()
	add_child(orb)
	await get_tree().create_timer(0.25).timeout
	check(is_instance_valid(orb) and orb.position.x>0.0, "separate orb travels before expiry")
	await get_tree().create_timer(1.75).timeout
	check(not is_instance_valid(orb), "separate orb expires after flight and impact")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
