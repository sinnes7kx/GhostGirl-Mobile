extends RefCounted
## Physics-owned timing: one windup, launch/hold, then recovery. Never loops the throw.
const Atlases = preload("res://player/animation_atlases.gd")
const WINDUP := 0.15
const RECOVERY := 0.14
var active_time := 0.0
var recovery_time := 0.0
var direction := 1
var was_active := false
var recovering := false

func begin(facing: int) -> void:
	direction = facing
	active_time = 0.0
	recovery_time = 0.0
	was_active = true
	recovering = false

func cancel() -> void:
	was_active = false
	recovering = false
	active_time = 0.0
	recovery_time = 0.0

func update(sprite: AnimatedSprite2D, windup: bool, tethered: bool, windup_time: float, facing: int, delta: float, carrying: bool) -> bool:
	if carrying:
		cancel()
		return false
	if windup or tethered:
		if not was_active:
			begin(facing)
		direction = facing
		var index := clampi(int(windup_time / WINDUP * 3.0), 0, 2)
		if tethered:
			index = 3 + clampi(int(active_time * 16.0), 0, 2)
			active_time += delta
		return _pose(sprite, index)
	if was_active:
		was_active = false
		recovering = true
		recovery_time = 0.0
	if recovering:
		if recovery_time >= RECOVERY:
			cancel()
			return false
		var index := 6 + clampi(int(recovery_time / RECOVERY * 2.0), 0, 1)
		recovery_time += delta
		return _pose(sprite, index)
	return false

func _pose(sprite: AnimatedSprite2D, index: int) -> bool:
	if not Atlases.select(sprite,"hook_use",direction,1.0,true):
		return false
	sprite.pause()
	sprite.set_frame_and_progress(index, 0.0)
	return true

func visual_hand(sprite: AnimatedSprite2D, fallback: Vector2) -> Vector2:
	if not String(sprite.animation).begins_with("hook_use_") or sprite.frame < 3 or sprite.frame > 5:
		return fallback
	# The action atlas is normalized to the same foot origin as the other HD art.
	# These are local presentation anchors only, never physics offsets.
	var anchors := [Vector2(29, -48), Vector2(32, -52), Vector2(35, -54)]
	var point: Vector2 = anchors[sprite.frame - 3]
	point.x *= direction
	return point.rotated(sprite.rotation)
