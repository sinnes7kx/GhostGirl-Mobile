extends RefCounted
## She hangs by both hands and the picture turns around them with the chain. One clip
## covers one pass from turning point to turning point; coming back shows it mirrored.
## Presentation only: never changes rope length, velocity, collisions or position.
const Atlases = preload("res://player/animation_atlases.gd")
const TURN_SPEED := 28.0
const BODY_PIVOT := Vector2(0, -40)
const HAND_REACH := 66.0           ## hands above the body's centre, along the chain
const GRAVITY := 1280.0            ## what pulls on her while swinging (player.gd)
const CATCH := 0.24                ## the first pass begins in full stretch
var active := false
var direction := 1
var _pass := 0.0                   ## 0..1 through the current pass
var _tilt := 0.0
var _hand := Vector2.ZERO

func reset() -> void:
	active = false
	_pass = 0.0
	_tilt = 0.0

func present(sprite: AnimatedSprite2D, anchor_delta: Vector2, motion: Vector2, fallback_facing: int, delta: float) -> bool:
	var toward := anchor_delta - BODY_PIVOT
	var reach := maxf(1.0, toward.length())
	var angle := atan2(toward.x, -toward.y)       # positive: she is left of the ring
	var along := motion.dot(Vector2(cos(angle), sin(angle)))   # positive: swinging to the right
	if not active:
		active = true
		direction = -1 if fallback_facing < 0 else 1
		if absf(along) > TURN_SPEED:
			direction = -1 if along < 0.0 else 1
		_pass = CATCH
		_tilt = sprite.rotation
	elif absf(along) > TURN_SPEED and signf(along) != float(direction):
		direction = -direction
		_pass = 0.0
	# How far this pass will carry her, from what she has now.
	var widest := acos(clampf(cos(angle) - along * along / (2.0 * GRAVITY * reach), -1.0, 1.0))
	var target := 0.5
	if widest > 0.12:
		target = acos(clampf(float(direction) * angle / widest, -1.0, 1.0)) / PI
	target = lerpf(0.5, target, smoothstep(0.12, 0.35, widest))
	_pass = move_toward(_pass, maxf(_pass, target) if widest > 0.35 else target, 4.0 * delta)
	Atlases.pose(sprite, "hook_swing", direction, _pass * Atlases.length("hook_swing"))
	_tilt = lerp_angle(_tilt, angle, 1.0 - exp(-18.0 * delta))
	sprite.rotation = _tilt
	sprite.position = Vector2.ZERO
	var held := Atlases.point(sprite, "grip")
	_hand = BODY_PIVOT + Vector2(0, -HAND_REACH).rotated(_tilt)
	sprite.position = _hand - held
	return true

func grip(sprite: AnimatedSprite2D) -> Vector2:
	return Atlases.point(sprite, "grip")
