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
var landing_duration := LAND_DURATION
var landing_impact := 0.0
var _peak_down_speed := 0.0
var _air_pose := 0

func reset() -> void:
	grounded = true
	initialized = false
	air_time = 0.0
	land_time = LAND_DURATION
	release_time = RELEASE_DURATION
	landing_duration = LAND_DURATION
	landing_impact = 0.0
	_peak_down_speed = 0.0
	_air_pose = 0

func begin_release(direction: int) -> void:
	release_direction = -1 if direction < 0 else 1
	release_time = 0.0

func update(delta: float,on_floor: bool,blocked: bool,impact_speed: float = 0.0,horizontal_speed: float = 0.0) -> void:
	if not initialized:
		initialized = true
		grounded = on_floor
	if on_floor:
		if not grounded and air_time > 0.04 and not blocked:
			land_time = 0.0
			landing_impact = clampf((maxf(_peak_down_speed,impact_speed)-160.0)/540.0,0.0,1.0)
			landing_duration = lerpf(0.13,0.25,landing_impact)
			# Running out of a landing keeps the contact readable without
			# holding the planted pose throughout several walking steps.
			if absf(horizontal_speed)>100.0:
				landing_duration = maxf(0.10,landing_duration*0.65)
		else:
			land_time = minf(landing_duration,land_time+delta)
		_peak_down_speed = 0.0
		_air_pose = 0
		air_time = 0.0
		release_time = RELEASE_DURATION
	else:
		if grounded:
			_peak_down_speed = 0.0
			_air_pose = 0
		_peak_down_speed = maxf(_peak_down_speed,impact_speed)
		air_time = delta if grounded else air_time+delta
		land_time = landing_duration
		release_time = minf(RELEASE_DURATION, release_time + delta)
	grounded = on_floor
	if blocked:
		land_time = landing_duration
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
			index = 0 if air_time<0.045 else (1 if air_time<0.12 else 2)
		elif motion.y<100.0:
			index = 3
		else:
			index = 4
		# A brief ceiling/wall contact or velocity correction must not
		# replay the takeoff pose in the middle of the same airborne arc.
		_air_pose = maxi(index,_air_pose)
		index = _air_pose
	elif land_time<landing_duration:
		index = 5+clampi(int(land_time/landing_duration*3.0),0,2)
	else:
		return false
	var authored_pose := Atlases.select(sprite,base,direction,1.0,true)
	if not authored_pose and releasing():
		authored_pose = Atlases.select(sprite,"hook_jump",direction,1.0,true)
		index = clampi(int(release_time * 15.0),0,4)
	sprite.rotation = 0.0
	sprite.position = Vector2.ZERO
	if not authored_pose:
		if grounded:
			return false
		Atlases.select(sprite,"idle",direction,0.65)
		sprite.rotation = clampf(motion.x / 1800.0, -0.15, 0.15)
		sprite.position.y = -2.0 * sin(minf(air_time * 5.0,PI))
		return true
	sprite.pause()
	sprite.set_frame_and_progress(mini(index,sprite.sprite_frames.get_frame_count(sprite.animation)-1),0.0)
	return true
