extends RefCounted
## Presentation only. Motion and contacts remain owned by CharacterBody2D.
## Clip times: hook_jump leaves the ground, peaks at APEX, reaches for the floor until
## REACH and has landed from TOUCH on; land_tidy continues where it ends.
const Atlases = preload("res://player/animation_atlases.gd")
const LAND_DURATION := 0.21
const RELEASE_DURATION := 0.42
const APEX := 0.34
const REACH := 0.72
const TOUCH := 0.76
const TAKEOFF_SPEED := 560.0
const TIDY_AFTER := 0.32          ## airtime worth straightening the dress for
var grounded := true
var initialized := false
var air_time := 0.0
var land_time := LAND_DURATION
var release_time := RELEASE_DURATION
var release_direction := 1
var landing_duration := LAND_DURATION
var landing_impact := 0.0
var tidy_time := -1.0              ## runs while she makes sure nobody saw that
var _peak_down_speed := 0.0
var _air_pose := 0.0
var _drifting := false             ## after a swing she sails down instead of jumping
var _fall_time := 0.0

func reset() -> void:
	grounded = true
	initialized = false
	air_time = 0.0
	land_time = LAND_DURATION
	release_time = RELEASE_DURATION
	landing_duration = LAND_DURATION
	landing_impact = 0.0
	tidy_time = -1.0
	_peak_down_speed = 0.0
	_air_pose = 0.0
	_drifting = false
	_fall_time = 0.0

func begin_release(direction: int) -> void:
	release_direction = -1 if direction < 0 else 1
	release_time = 0.0
	_drifting = true
	_fall_time = 0.0

func update(delta: float,on_floor: bool,blocked: bool,impact_speed: float = 0.0,horizontal_speed: float = 0.0) -> void:
	if not initialized:
		initialized = true
		grounded = on_floor
	if on_floor:
		if not grounded and air_time > 0.04 and not blocked:
			land_time = 0.0
			tidy_time = 0.0 if air_time > TIDY_AFTER else -1.0
			landing_impact = clampf((maxf(_peak_down_speed,impact_speed)-160.0)/540.0,0.0,1.0)
			landing_duration = lerpf(0.16,0.30,landing_impact)
			# Running out of a landing keeps the contact readable without
			# holding the planted pose throughout several walking steps.
			if absf(horizontal_speed)>100.0:
				landing_duration = maxf(0.10,landing_duration*0.5)
		elif land_time < landing_duration:
			land_time = minf(landing_duration,land_time+delta)
		elif tidy_time >= 0.0:
			tidy_time += delta
			if tidy_time >= Atlases.length("land_tidy"):
				tidy_time = -1.0
		if absf(horizontal_speed) > 30.0:
			tidy_time = -1.0
		_peak_down_speed = 0.0
		_air_pose = 0.0
		_drifting = false
		_fall_time = 0.0
		air_time = 0.0
		release_time = RELEASE_DURATION
	else:
		if grounded:
			_peak_down_speed = 0.0
			_air_pose = 0.0
			_fall_time = 0.0
		_peak_down_speed = maxf(_peak_down_speed,impact_speed)
		air_time = delta if grounded else air_time+delta
		land_time = landing_duration
		tidy_time = -1.0
		release_time = minf(RELEASE_DURATION, release_time + delta)
	grounded = on_floor
	if blocked:
		land_time = landing_duration
		release_time = RELEASE_DURATION
		tidy_time = -1.0
	if not on_floor and not releasing():
		_fall_time += delta

func releasing() -> bool:
	return not grounded and release_time < RELEASE_DURATION

func present(sprite: AnimatedSprite2D, motion: Vector2, facing: int) -> bool:
	if releasing():
		Atlases.pose(sprite,"hook_release",release_direction,release_time*1.5)
	elif not grounded:
		var target := 0.0
		if motion.y < 0.0:
			target = APEX*(1.0-clampf(-motion.y/TAKEOFF_SPEED,0.0,1.0))
		else:
			target = lerpf(APEX,REACH,clampf(motion.y/TAKEOFF_SPEED,0.0,1.0))
		# A brief ceiling/wall contact or velocity correction must not
		# replay the takeoff pose in the middle of the same airborne arc.
		_air_pose = maxf(target,_air_pose)
		if _drifting or motion.y > TAKEOFF_SPEED*1.35:
			_drifting = true
			Atlases.pose(sprite,"fall",facing,_fall_time)
		else:
			Atlases.pose(sprite,"hook_jump",facing,_air_pose)
	elif land_time<landing_duration:
		Atlases.pose(sprite,"hook_jump",facing,lerpf(TOUCH,Atlases.length("hook_jump"),land_time/landing_duration))
	elif tidy_time >= 0.0:
		Atlases.pose(sprite,"land_tidy",facing,tidy_time)
	else:
		return false
	sprite.rotation = 0.0
	sprite.position = Vector2.ZERO
	return true
