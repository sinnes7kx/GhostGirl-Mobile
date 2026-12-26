class_name GroundShadow
extends Node2D
## A soft shadow on whatever floor lies below something: firm right under it, smaller and fainter the
## higher it flies. It ends where the floor ends. For the eye only; it never touches the body it belongs to.
const FLOOR := 1 | 4 | 8 | 16 | 64   ## masonry, keepsakes, bars, an echo's shoulders, light bridges
const REACH := 520.0
const INK := Color(0.055, 0.025, 0.115)
const DARK := 0.9
static var _soft: GradientTexture2D

var width := 46.0          ## how wide it lies when the thing stands on the floor
var foot := 0.0            ## from the parent's origin down to its lower edge
var body: CollisionObject2D
var faded: CanvasItem      ## when this fades, so does the shadow
var height := -1.0         ## how far above the floor it is now, -1 with no floor below
var _span := Vector2.ZERO  ## left and right end, from the middle
var _alpha := 0.0

static func under(thing: CollisionObject2D, wide: float, lower_edge: float, fades: CanvasItem = null) -> GroundShadow:
	var shadow := GroundShadow.new()
	shadow.name = "GroundShadow"
	shadow.body = thing
	shadow.width = wide
	shadow.foot = lower_edge
	shadow.faded = fades
	shadow.show_behind_parent = true
	thing.add_child(shadow)
	return shadow

func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	if _soft == null:
		var fall := Gradient.new()
		fall.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		fall.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.78), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)])
		_soft = GradientTexture2D.new()
		_soft.gradient = fall
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 64
		_soft.height = 64

func _floor_at(space: PhysicsDirectSpaceState2D, x: float, from_y: float, to_y: float) -> float:
	var query := PhysicsRayQueryParameters2D.create(Vector2(x, from_y), Vector2(x, to_y), FLOOR, [body.get_rid()])
	var hit := space.intersect_ray(query)
	return (hit.position as Vector2).y if not hit.is_empty() and (hit.normal as Vector2).y < -0.5 else INF

## How far the same floor goes on to one side, up to `half`.
func _edge(space: PhysicsDirectSpaceState2D, x: float, y: float, half: float) -> float:
	if absf(_floor_at(space, x + half, y - 8.0, y + 8.0) - y) < 6.0:
		return half
	var good := 0.0
	var bad := half
	for i in 4:
		var mid := (good + bad) * 0.5
		if absf(_floor_at(space, x + mid, y - 8.0, y + 8.0) - y) < 6.0:
			good = mid
		else:
			bad = mid
	return good

func _physics_process(_delta: float) -> void:
	if body == null or not body.is_inside_tree():
		return
	var at := body.global_position
	var space := body.get_world_2d().direct_space_state
	var y := INF
	var from := at.y + foot - 7.0
	var middle := at.x
	# At a ledge her middle may already be over the drop while a foot still stands.
	for side: float in [0.0, -0.3, 0.3]:
		var hit := _floor_at(space, at.x + side * width, from, from + REACH)
		if hit < y - 6.0:
			y = hit
			middle = at.x + side * width
	var was := height
	if y == INF:
		height = -1.0
	else:
		height = maxf(0.0, y - at.y - foot)
		var far := height / REACH
		var half := width * 0.5 * (1.0 - 0.55 * sqrt(far))
		var left := _edge(space, middle, y, -half - (middle - at.x))
		var right := _edge(space, middle, y, half - (middle - at.x))
		_span = Vector2(middle - at.x + left, middle - at.x + right)
		position = Vector2(0, y - at.y)
		_alpha = DARK * (0.34 + 0.66 * exp(-height / 170.0)) * (1.0 - smoothstep(0.7, 1.0, far))
		if faded != null:
			_alpha *= faded.modulate.a
	visible = height >= 0.0
	if was < 0.0 or absf(was - height) > 48.0:
		reset_physics_interpolation()   # another floor lies below now; it does not slide there
	queue_redraw()

func _draw() -> void:
	if height < 0.0 or _alpha <= 0.0:
		return
	var half := width * 0.5 * (1.0 - 0.55 * sqrt(height / REACH))
	var deep := half * 0.27
	# The part of the round shadow that has floor under it; a tighter, darker one where she touches.
	for part: Vector2 in [Vector2(1.0, 0.7), Vector2(0.62, 0.6 * exp(-height / 26.0))]:
		var w := half * part.x
		var a := clampf(_span.x, -w, w)
		var b := clampf(_span.y, -w, w)
		if b - a < 1.0:
			continue
		var tex := Rect2((a / w + 1.0) * 32.0, 0.0, (b - a) / w * 32.0, 64.0)
		draw_texture_rect_region(_soft, Rect2(a, -deep * part.x, b - a, deep * part.x * 2.0), tex, Color(INK, _alpha * part.y / 0.7))
