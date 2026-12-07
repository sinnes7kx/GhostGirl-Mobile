extends Node
## Real Player/Crate physics and touch-equivalent InputMap actions.
const A = preload("res://player/object_animation.gd")
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func tap(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(2)
func _run() -> void:
	var floor_body := StaticBody2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(2600, 40)
	var shape := CollisionShape2D.new()
	shape.shape = rect
	floor_body.position = Vector2(1300,640)
	floor_body.add_child(shape)
	add_child(floor_body)
	var p := Player.new()
	p.position = Vector2(700,620)
	add_child(p)
	var c := Crate.new()
	c.position = Vector2(744,598)
	add_child(c)
	await frames(12)
	check(A.has_art(p._sprite), "all six directional animations loaded")
	var anchor := A.offset_for("object_carry",2,1)
	var between := A.smooth_offset("object_carry",2.5,1,true)
	check(between.distance_to(anchor)>0.01 and between.distance_to(anchor)<=4.01,"held object interpolates within the displayed grip tolerance")
	check(A.smooth_offset("object_throw",4.0,1).is_equal_approx(A.offset_for("object_throw",4,1)),"release key position stays exact")
	var original_frames := p._sprite.sprite_frames
	var partial := original_frames.duplicate() as SpriteFrames
	partial.remove_animation("object_pickup_left")
	p._sprite.sprite_frames = partial
	check(A.has_art(p._sprite),"one missing direction does not disable object animation")
	A.pose(p._sprite,"object_pickup",3,-1)
	check(p._sprite.animation=="object_pickup_right" and p._sprite.flip_h and p._sprite.frame==3,"fallback pickup retains matching mirrored action and frame")
	p._sprite.sprite_frames = original_frames
	for base: String in ["object_pickup", "object_carry", "object_throw"]:
		for row in 2:
			var name := base + ("_right" if row == 0 else "_left")
			var valid: bool = p._sprite.sprite_frames.get_frame_count(name) == 8
			for i in 8:
				var t := p._sprite.sprite_frames.get_frame_texture(name,i) as AtlasTexture
				valid = valid and t.region == Rect2(2+271*i,362*row,271,362) and t.filter_clip
			check(valid, name + " chronological atlas regions")
	await tap("hand")
	check(p.carried == c and p._object_phase == Player.ObjectPhase.PICKUP and c.freeze, "ground pickup reserves real crate")
	check(p._sprite.animation == "object_pickup_right" and p._sprite.frame < 4, "pickup starts with reach")
	await frames(35)
	check(p._object_phase == Player.ObjectPhase.NONE and p._sprite.animation == "object_carry_right" and p._sprite.frame == 0, "pickup transitions to carry idle")
	check(c.global_position.distance_to(p.global_position + A.offset_for("object_carry",0,1)) < 0.1, "right object matches hand anchor")
	Input.action_press("move_left")
	await frames(16)
	check(p._sprite.animation == "object_carry_left" and p._sprite.frame > 0 and not p._sprite.flip_h, "left carry walk animates without double flip")
	check(c.global_position.distance_to(p.global_position + A.offset_for("object_carry",p._sprite.frame,-1)) < 5.0, "left object follows current frame")
	Input.action_release("move_left")
	await frames(15)
	check(p._sprite.frame == 0, "carry returns to stationary pose")
	var predicted := p.throw_origin()
	check(predicted.x < p.global_position.x and p.find_children("*","Line2D",true,false).is_empty(), "left throw origin preserved without trajectory preview")
	await tap("hand")
	check(p._object_phase == Player.ObjectPhase.THROW and p.carried == c, "throw windup retains object")
	await frames(9)
	check(p.carried == c, "object not released before fifth frame")
	await frames(10)
	check(p.carried == null and not c.freeze and c.linear_velocity.x < 0, "fifth frame launches one leftward physics body")
	check(p._sprite.animation == "object_throw_left", "throw follow-through uses art")
	await frames(20)
	check(p._object_phase == Player.ObjectPhase.NONE and p._sprite.animation == "hook_idle_left", "throw recovers to hook idle")
	await frames(100)
	p.global_position = c.global_position + Vector2(42,22)
	p.velocity = Vector2.ZERO
	await frames(12)
	await tap("hand")
	await frames(35)
	check(p.carried == c and p._sprite.animation == "object_carry_left", "left pickup restores carry")
	Input.action_press("hand")
	await frames(24)
	check(p._object_phase == Player.ObjectPhase.DROP and p.carried == c, "hold starts reverse pickup sequence")
	Input.action_release("hand")
	await frames(35)
	check(p.carried == null and not c.freeze and p._object_phase == Player.ObjectPhase.NONE, "drop releases without throw")
	check(absf(c.linear_velocity.x) < 1.0, "drop has no horizontal launch")
	p.pick_up(c)
	await frames(2)
	p.fade_and_respawn()
	await frames(55)
	check(p.carried == null and p._object_phase == Player.ObjectPhase.NONE and not p._fading, "respawn cleans carried body and animation")
	p.pick_up(c)
	await frames(35)
	var ground_throw := p.throw_velocity().length()
	Input.action_press("jump")
	await frames(8)
	check(not p.is_on_floor() and is_equal_approx(p.throw_velocity().length(),ground_throw),"airborne throw no longer receives the extra forward boost")
	await tap("hand")
	await frames(19)
	Input.action_release("jump")
	check(p.carried==null and not c.freeze,"jump throw releases actual rigid body")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)
