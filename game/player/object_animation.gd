extends RefCounted
## Art-space hand anchors, measured on the right-facing atlas cells.
const Atlases = preload("res://player/animation_atlases.gd")
const FPS := 16.0
const RELEASE_FRAME := 4
const CENTER_OFFSET := Vector2(12, -12)
const OBJECT_PICKUP := [Vector2(140.4, 215.8), Vector2(207.4, 222.0), Vector2(210.2, 269.6), Vector2(212.7, 290.6), Vector2(210.0, 230.3), Vector2(214.6, 190.7), Vector2(203.6, 169.0), Vector2(189.1, 166.2)]
const OBJECT_CARRY := [Vector2(194.6, 162.4), Vector2(189.8, 161.0), Vector2(192.2, 169.4), Vector2(209.8, 173.8), Vector2(216.2, 170.8), Vector2(230.0, 168.7), Vector2(231.4, 171.2), Vector2(205.6, 169.7)]
const OBJECT_THROW := [Vector2(195.2, 175.2), Vector2(198.0, 161.0), Vector2(210.1, 153.3), Vector2(252.3, 115.2), Vector2(254.9, 84.5), Vector2(253.6, 97.0), Vector2(222.8, 187.9), Vector2(169.9, 216.8)]

static func has_art(sprite: AnimatedSprite2D) -> bool:
	if not is_instance_valid(sprite) or sprite.sprite_frames == null:
		return false
	for base in ["object_pickup","object_carry","object_throw"]:
		if not sprite.sprite_frames.has_animation(base+"_right") and not sprite.sprite_frames.has_animation(base+"_left"):
			return false
	return true

static func offset_for(base: String, frame: int, facing: int) -> Vector2:
	var points: Array = OBJECT_CARRY
	if base == "object_pickup":
		points = OBJECT_PICKUP
	elif base == "object_throw":
		points = OBJECT_THROW
	var point: Vector2 = points[clampi(frame, 0, 7)]
	var local := (point - Vector2(Atlases.CELL.x * 0.5, Atlases.BASELINE)) * Atlases.ART_SCALE + CENTER_OFFSET
	local.x *= -1.0 if facing < 0 else 1.0
	return local

## Only the held object's presentation is interpolated. The authored sprite
## remains crisp, and the rigid-body release still uses the exact key pose.
static func smooth_offset(base: String,phase: float,facing: int,loop: bool = false) -> Vector2:
	var value := fposmod(phase,8.0) if loop else clampf(phase,0.0,7.0)
	var index := floori(value)
	var next := (index+1)%8 if loop else mini(index+1,7)
	var first := offset_for(base,index,facing)
	var second := offset_for(base,next,facing)
	# Limit the anticipation to four world pixels so the object cannot drift
	# far away from the currently displayed hands.
	var travel := (second-first)*smoothstep(0.0,1.0,value-float(index))
	return first+travel.limit_length(4.0)

static func pose(sprite: AnimatedSprite2D, base: String, frame: int, facing: int) -> void:
	Atlases.select(sprite,base,facing,1.0,true)
	sprite.rotation = 0.0
	sprite.position = Vector2.ZERO
	sprite.pause()
	sprite.set_frame_and_progress(clampi(frame, 0, 7), 0.0)
