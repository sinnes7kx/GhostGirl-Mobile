extends RefCounted
## Where a spell is coming from, for pieces that can be hit anywhere on their length.
const ORB := preload("res://player/moon_orb_effect.gd")

static func orb(piece: Node2D) -> Node2D:
	var best: Node2D = null
	for sibling in piece.get_parent().get_children():
		if sibling.get_script() == ORB and not sibling._impact:
			if best == null or sibling.global_position.distance_to(piece.global_position) < best.global_position.distance_to(piece.global_position):
				best = sibling
	return best

static func player(piece: Node2D) -> Player:
	return piece.get_parent().get_node_or_null("Player") as Player

## The spell in flight, or her hand while she is still choosing where to cast.
static func source(piece: Node2D) -> Vector2:
	var flying := orb(piece)
	if flying != null:
		return flying.global_position
	var her := player(piece)
	return her.global_position + Vector2(30.0 * her.facing, -66.0) if her != null else piece.global_position

## 1.0 when the spell flies to the right, -1.0 to the left.
static func heading(piece: Node2D) -> float:
	var flying := orb(piece)
	return -1.0 if flying != null and flying._axis().x < 0.0 else 1.0

static func nearest(rect: Rect2, at: Vector2) -> Vector2:
	return at.clamp(rect.position, rect.end)
