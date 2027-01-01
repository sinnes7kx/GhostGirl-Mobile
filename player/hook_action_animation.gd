extends RefCounted
## Physics-owned timing: one windup, launch/hold, then recovery. Never loops the throw.
const Atlases = preload("res://player/animation_atlases.gd")
const WINDUP := 0.15
## Clip times on the ground and in the air: the hook leaves her hand, and the pose she holds while it is out.
const LAUNCH := {"hook_use": 0.27, "hook_air": 0.24, "spell_cast": 0.15}
const HOLD := {"hook_use": 0.86, "hook_air": 0.54, "spell_cast": 0.32}
## On the ground she launches the hook with cells from two of her gestures: her arm goes up as for a toss, then
## both arms push it forward over her head as for a spell. This part of the windup is the way up.
const RAISE := 0.35
const RAISED := Vector2(0.12, 0.23)   ## clip seconds of hook_use
const PUSHED_FROM := 0.04            ## clip seconds of spell_cast
const RECOVERY_SPEED := 1.25
var clip := "hook_use"
var pushing := false
var _windup := 0.0   ## share of it that is over
var active_time := 0.0
var direction := 1
var was_active := false
var recovering := false
var time := 0.0

func begin(facing: int, airborne: bool = false) -> void:
	direction = facing
	pushing = not airborne
	clip = "spell_cast" if pushing else ("hook_air" if airborne else "hook_use")
	_windup = 0.0
	active_time = 0.0
	time = 0.0
	was_active = true
	recovering = false

func cancel() -> void:
	was_active = false
	recovering = false
	active_time = 0.0
	time = 0.0

## Clip seconds of the throw itself at this moment of the windup; below 0 while she only lifts the hook.
func swing_time(windup_time: float) -> float:
	var part := clampf(windup_time / WINDUP, 0.0, 1.0)
	if not pushing:
		return part * LAUNCH[clip]
	return lerpf(PUSHED_FROM, LAUNCH[clip], (part - RAISE) / (1.0 - RAISE)) if part >= RAISE else -1.0

## Where the hook points in her hands during such a launch: up and ahead of her, so the end of a long shaft
## sticks out behind her back and never crosses her face; then forward.
func shaft() -> float:
	if _windup < RAISE:
		return lerpf(-0.5, -0.65, smoothstep(0.0, 1.0, _windup / RAISE))
	return lerpf(-0.65, -0.25, pow((_windup - RAISE) / (1.0 - RAISE), 1.5))

## How far up the shaft her hands have moved, 0..1: a long one then reaches past her back.
func slide() -> float:
	return smoothstep(0.0, 1.0, _windup / RAISE)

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
			_windup = clampf(windup_time / WINDUP, 0.0, 0.98)
			time = swing_time(windup_time)
			if pushing and _windup < RAISE:
				Atlases.pose(sprite, "hook_use", direction, lerpf(RAISED.x, RAISED.y, _windup / RAISE))
				return true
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
