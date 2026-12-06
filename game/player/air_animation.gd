extends RefCounted
## Presentation only. Motion and contacts remain owned by CharacterBody2D.
const Atlases = preload("res://player/animation_atlases.gd")
const LAND_DURATION := 0.21
const RELEASE_DURATION := 0.34
var grounded := true
var initialized := false
var air_time := 0.0
var land_time := LAND_DURATION
var release_time := RELEASE_DURATION
var release_direction := 1

func reset() -> void:
	grounded = true
	initialized = false
	air_time = 0.0
	land_time = LAND_DURATION
	release_time = RELEASE_DURATION

func begin_release(direction: int) -> void:
	release_direction = -1 if direction < 0 else 1
	release_time = 0.0

func update(delta: float, on_floor: bool, blocked: bool) -> void:
	if not initialized:
		initialized = true
		grounded = on_floor
	if on_floor:
		if not grounded and air_time > 0.04 and not blocked:
			land_time = 0.0
		else:
			land_time = minf(LAND_DURATION, land_time + delta)
		air_time = 0.0
		release_time = RELEASE_DURATION
	else:
		air_time = delta if grounded else air_time + delta
		land_time = LAND_DURATION
		release_time = minf(RELEASE_DURATION, release_time + delta)
	grounded = on_floor
	if blocked:
		land_time = LAND_DURATION
		release_time = RELEASE_DURATION

func releasing() -> bool:
	return not grounded and release_time < RELEASE_DURATION

func present(sprite: AnimatedSprite2D, motion: Vector2, facing: int) -> bool:
	var base := "hook_jump"
	var direction := facing
	var index := 0
	if releasing():
		base = "hook_release"
		direction = release_direction
		index = clampi(int(release_time / RELEASE_DURATION * 8.0), 0, 7)
	elif not grounded:
		if motion.y < -100.0:
			index = 0 if air_time < 0.045 else (1 if air_time < 0.12 else 2)
		elif motion.y < 100.0:
			index = 3
		else:
			index = 4
	elif land_time < LAND_DURATION:
		index = 5 + clampi(int(land_time / LAND_DURATION * 3.0), 0, 2)
	else:
		return false
	var name := base + ("_left" if direction < 0 else "_right")
	if not sprite.sprite_frames.has_animation(name):
		return false
	Atlases.select(sprite, base, direction)
	sprite.rotation = 0.0
	sprite.position = Vector2.ZERO
	sprite.pause()
	sprite.set_frame_and_progress(index, 0.0)
	return true
