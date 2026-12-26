extends RefCounted
## Picking up, carrying and throwing. The game's clock is DURATION seconds with the
## object leaving her hands at RELEASE; clips are fitted to it and may finish afterwards.
const Atlases = preload("res://player/animation_atlases.gd")
const DURATION := 0.5
const RELEASE := 0.25
const GRAB := 0.14                 ## game time at which her palms meet the object
const PICKUP_GRAB := 0.36          ## the same moment in the clip
const THROW_RELEASE := 0.29
const CENTER_OFFSET := Vector2(10.0, 3.0)       ## object centre, seen from between her palms
const THROW_ORIGIN := Vector2(47.82, -87.15) ## physics: puzzles rely on it, never on the art
const SET_DOWN := Vector2(44, -24)

static func has_art(sprite: AnimatedSprite2D) -> bool:
	return is_instance_valid(sprite) and sprite.sprite_frames != null and sprite.sprite_frames.has_animation("object_carry_right")

static func mirrored(at: Vector2, facing: int) -> Vector2:
	return Vector2(-at.x if facing < 0 else at.x, at.y)

static func offset_for(base: String, seconds: float, facing: int) -> Vector2:
	return Atlases.offset_at(base, "hands", seconds, facing) + mirrored(CENTER_OFFSET, facing)

static func pickup_time(elapsed: float) -> float:
	if elapsed < GRAB:
		return PICKUP_GRAB * elapsed / GRAB
	return lerpf(PICKUP_GRAB, Atlases.length("object_pickup"), clampf((elapsed - GRAB) / (DURATION - GRAB), 0.0, 1.0))

## Setting down is picking up in reverse, touching the floor as the object is let go.
static func drop_time(elapsed: float) -> float:
	if elapsed < RELEASE:
		return lerpf(Atlases.length("object_pickup"), PICKUP_GRAB, elapsed / RELEASE)
	return PICKUP_GRAB * (1.0 - clampf((elapsed - RELEASE) / (DURATION - RELEASE), 0.0, 1.0))

static func throw_time(elapsed: float) -> float:
	return elapsed * THROW_RELEASE / RELEASE if elapsed < RELEASE else THROW_RELEASE + elapsed - RELEASE

static func pose(sprite: AnimatedSprite2D, base: String, seconds: float, facing: int) -> void:
	Atlases.pose(sprite, base, facing, seconds)
	sprite.rotation = 0.0
	sprite.position = Vector2.ZERO
