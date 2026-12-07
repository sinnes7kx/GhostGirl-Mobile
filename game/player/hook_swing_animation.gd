extends RefCounted
## Motion-driven overhead pose. Presentation only: never changes rope length,
## velocity, collisions or player position. Grip is fixed across all eight cells.
const Atlases = preload("res://player/animation_atlases.gd")
const GRIP_RIGHT := Vector2(172, 22)
const GRIP_LEFT := Vector2(98, 22)
const TURN_SPEED := 45.0
const FULL_FLOW_SPEED := 420.0
const BODY_PIVOT := Vector2(0, -40)
var active := false
var direction := 1
var _speed := 0.0
var _peak := 0.0
var _falling := false
var _phase := 0.0
var _tilt := 0.0

func reset() -> void:
	active = false
	_speed = 0.0
	_peak = 0.0
	_falling = false
	_phase = 0.0
	_tilt = 0.0

func present(sprite: AnimatedSprite2D, anchor_delta: Vector2, motion: Vector2, fallback_facing: int, delta: float) -> bool:
	if not sprite.sprite_frames.has_animation("hook_swing_right") and not sprite.sprite_frames.has_animation("hook_swing_left"):
		reset()
		return false
	if not active:
		direction = -1 if fallback_facing < 0 else 1
		active = true
	if absf(motion.x) > TURN_SPEED:
		var travel := -1 if motion.x < 0.0 else 1
		if travel != direction:
			direction = travel
			_peak = 0.0
			_falling = false
			# Retain the silhouette phase when reversing; the authored left/right
			# rows use matching chronological poses.
	var radial := (anchor_delta - BODY_PIVOT).normalized()
	var tangent_speed := absf(motion.dot(radial.orthogonal())) if radial.length_squared() > 0.0 else motion.length()
	_speed = move_toward(_speed, tangent_speed, 2400.0 * delta)
	if _speed > _peak + 15.0:
		_peak = _speed
		_falling = false
	elif _peak - _speed > 35.0:
		_falling = true
	if _speed < 25.0 and _falling:
		_peak = 0.0
	var strength := clampf(_speed / FULL_FLOW_SPEED, 0.0, 1.0)
	var target_phase := (7.0 - 3.0 * strength) if _falling else (3.0 * strength)
	_phase = move_toward(_phase, target_phase, 24.0 * delta)
	Atlases.select(sprite,"hook_swing",direction,1.0,true)
	sprite.pause()
	sprite.set_frame_and_progress(clampi(roundi(_phase), 0, 7), 0.0)
	# Lean toward the anchor, rotating the artwork around her torso rather than
	# moving the physics body. A bounded tilt keeps her silhouette readable.
	var toward := anchor_delta - BODY_PIVOT
	var angle := clampf(atan2(toward.x,-toward.y),-0.75,0.75)
	_tilt = lerp_angle(_tilt,angle,1.0-exp(-18.0*delta))
	sprite.rotation = _tilt
	sprite.position = BODY_PIVOT-BODY_PIVOT.rotated(_tilt)
	return true

func grip(sprite: AnimatedSprite2D) -> Vector2:
	var point := GRIP_LEFT if String(sprite.animation).ends_with("_left") else GRIP_RIGHT
	var local := point-Vector2(Atlases.CELL)/2.0
	if sprite.flip_h:
		local.x = -local.x
	return sprite.transform*(local+sprite.offset)
