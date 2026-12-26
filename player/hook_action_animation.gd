extends RefCounted
## Physics-owned timing: one windup, launch/hold, then recovery. Never loops the throw.
const Atlases = preload("res://player/animation_atlases.gd")
const WINDUP := 0.15
## Clip times on the ground and in the air: the hook leaves her hand, and the pose she holds while it is out.
const LAUNCH := {"hook_use": 0.27, "hook_air": 0.24}
const HOLD := {"hook_use": 0.86, "hook_air": 0.54}
const RECOVERY_SPEED := 1.25
var clip := "hook_use"
var active_time := 0.0
var direction := 1
var was_active := false
var recovering := false
var time := 0.0

func begin(facing: int, airborne: bool = false) -> void:
	direction = facing
	clip = "hook_air" if airborne else "hook_use"
	active_time = 0.0
	time = 0.0
	was_active = true
	recovering = false

func cancel() -> void:
	was_active = false
	recovering = false
	active_time = 0.0
	time = 0.0

## `busy` is anything better to do than put the hook away gracefully (walking, falling).
func update(sprite: AnimatedSprite2D, windup: bool, tethered: bool, windup_time: float, facing: int, delta: float, carrying: bool, busy: bool = false) -> bool:
	if carrying:
		cancel()
		return false
	if windup or tethered:
		if not was_active:
			begin(facing)
		direction = facing
		if tethered:
			time = minf(HOLD[clip], LAUNCH[clip] + active_time)
			active_time += delta
		else:
			time = clampf(windup_time / WINDUP, 0.0, 0.98) * LAUNCH[clip]
		return _pose(sprite)
	if was_active:
		was_active = false
		recovering = true
		time = HOLD[clip]
	if recovering:
		if busy or clip == "hook_air" or time >= Atlases.length(clip):
			cancel()
			return false
		_pose(sprite)
		time += delta * RECOVERY_SPEED
		return true
	return false

func _pose(sprite: AnimatedSprite2D) -> bool:
	Atlases.pose(sprite, clip, direction, time)
	return true

## Hand that throws the chain, in the space of the sprite's parent.
func visual_hand(sprite: AnimatedSprite2D, fallback: Vector2) -> Vector2:
	var base := Atlases.base_of(sprite.animation)
	if not LAUNCH.has(base) or sprite.frame < Atlases.frame_at(base, LAUNCH[base]):
		return fallback
	return Atlases.point(sprite, "grip")
