@tool
class_name BalanceScale
extends Node2D
## A great pair of scales. Two decks hang from one chain over two wheels: the heavier
## goes down and the other goes up. She weighs as much as a crate, and carrying one
## she weighs two. The left deck alone is a little heavier than the right.
## A stone on a winch can be hooked onto the right deck: wire a seal to it.
## Position is the middle of the beam the decks hang from.
signal tipped(right_down: bool)
const DECK := preload("res://art/clockwork_nave/elevator_deck_gothic.png")
const CHAIN := preload("res://art/weighed_door/chain.png")
const WHEEL := preload("res://art/clockwork_nave/throwing_cog.png")
const STONE := preload("res://art/clockwork_nave/sacristy_stone.png")
const BEAM := preload("res://art/weighed_door/gate_header.png")
const GLOW := preload("res://art/effects/moon_glow.tres")
const MOVING_SOUND := preload("res://effects/moving_sound.gd")
const OWN := 0.5        ## how much heavier the left deck is
const STONE_WEIGHT := 3.0
const HOOK_UP := 216.0  ## the stone hooks onto the chain this far above the deck
## Where the decks hang, in tiles left and right of the beam's middle.
@export var spread := 5.0
## Deck heights in tiles below the beam.
@export var high := 10.0
@export var low := 17.0
@export_range(128.0, 384.0, 8.0) var width := 240.0
@export_range(40.0, 600.0, 10.0) var speed := 210.0
## The stone hangs on the right deck.
@export var stone_on := false
var right_down := false
var _drop := 0.0           # of the right deck below `high`, in pixels
var _speed := 0.0
var _decks: Array[AnimatableBody2D] = []
var _stone := 0.0          # 0 up at the winch, 1 on its hook
var _clock := 0.0
var _resting := {}
var _noise: Node

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	z_index = 0
	_stone = 1.0 if stone_on else 0.0
	right_down = _load_right() > _load_left()
	_drop = _span() if right_down else 0.0
	if Engine.is_editor_hint():
		return
	for side in 2:
		var deck := AnimatableBody2D.new()
		deck.name = "RightDeck" if side == 1 else "LeftDeck"
		deck.collision_layer = 1
		deck.collision_mask = 0
		deck.sync_to_physics = false
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(width, 18)
		shape.shape = rect
		shape.position = Vector2(0, 9)
		shape.one_way_collision = true
		deck.add_child(shape)
		deck.position = _seat(side)
		add_child(deck)
		_decks.append(deck)

func _span() -> float:
	return (low - high) * 64.0

func _seat(side: int) -> Vector2:
	return Vector2(spread * 64.0 * (1.0 if side == 1 else -1.0), high * 64.0 + (_drop if side == 1 else _span() - _drop))

## For wires and seals: hooks the stone on, or winds it up.
func set_powered(value: bool) -> void:
	if stone_on == value:
		return
	stone_on = value
	if is_inside_tree():
		GameplayFeedback.play_at(self, "chain", to_global(Vector2(spread * 64.0, _seat(1).y - HOOK_UP)), 1.0, false)

func is_powered() -> bool:
	return right_down

func _weigh(side: int) -> float:
	var deck := _decks[side]
	var total := 0.0
	for child in get_parent().get_children():
		var body := child as PhysicsBody2D
		if body == null or not (body is Player or body.is_in_group("heavy")):
			continue
		var feet := body.global_position + (Vector2(0, Crate.SIZE * 0.5) if body is Crate else Vector2.ZERO)
		var gap := feet - deck.global_position
		# A little memory, so that a hop or a bump does not swing the whole machine.
		if absf(gap.x) < width * 0.5 + 8.0 and gap.y > -14.0 and gap.y < 12.0 and not (body is Player and not (body as Player).is_on_floor()):
			_resting[body] = [side, 0.22]
		if _resting.has(body) and _resting[body][0] == side:
			total += 1.0
			if body is Player and (body as Player).carried != null:
				total += 1.0
	return total

func _load_left() -> float:
	return OWN + (_weigh(0) if not _decks.is_empty() else 0.0)

func _load_right() -> float:
	return (_weigh(1) if not _decks.is_empty() else 0.0) + (STONE_WEIGHT if _stone > 0.97 else 0.0)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	for body: Variant in _resting.keys():
		if not is_instance_valid(body):
			_resting.erase(body)
			continue
		_resting[body][1] -= delta
		if _resting[body][1] <= 0.0:
			_resting.erase(body)
	var was := _stone
	_stone = move_toward(_stone, 1.0 if stone_on else 0.0, delta * 1.5)
	if was <= 0.97 and _stone > 0.97:
		GameplayFeedback.play_at(self, "crate", to_global(_seat(1) - Vector2(0, HOOK_UP)), 1.0, false)
	var heavier := _load_right() > _load_left()
	if heavier != right_down:
		right_down = heavier
		GameplayFeedback.play_at(self, "creak", global_position, 0.9, false)
		tipped.emit(right_down)
	var goal := _span() if right_down else 0.0
	# Gathers way slowly and settles softly, like something very heavy.
	var wanted := signf(goal - _drop) * minf(speed, 18.0 + absf(goal - _drop) * 2.6)
	_speed = move_toward(_speed, wanted, 340.0 * delta) if not is_equal_approx(goal, _drop) else 0.0
	_drop = clampf(_drop + _speed * delta, 0.0, _span()) if absf(goal - _drop) > absf(_speed) * delta else goal
	for side in 2:
		_decks[side].position = _seat(side)
	if not is_zero_approx(_speed):
		for body: Variant in _resting:  # a sleeping crate would not notice its deck leaving
			if body is RigidBody2D:
				(body as RigidBody2D).sleeping = false
	var travelling := absf(_speed) > 30.0
	if travelling and _noise == null:
		_noise = MOVING_SOUND.ride(self)
	if _noise != null:
		_noise.call("moving", travelling, clampf(absf(_speed) / speed, 0.0, 1.0))

func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()

func _links(from: Vector2, to: Vector2, tint: Color) -> void:
	var length := from.distance_to(to)
	draw_set_transform(from, (to - from).angle() - PI * 0.5)
	var step := 46.0
	for i in ceili(length / step):
		var part := minf(step, length - i * step)
		draw_texture_rect_region(CHAIN, Rect2(-7, i * step, 14, part), Rect2(0, 0, CHAIN.get_width(), CHAIN.get_height() * part / step), tint)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var reach := spread * 64.0
	var iron := Color(1.35, 1.22, 1.5)
	if Engine.is_editor_hint():
		_stone = 1.0 if stone_on else 0.0
		_drop = 0.0
	draw_texture_rect(BEAM, Rect2(-reach - 70, -30, reach * 2.0 + 140, 34), false, Color(0.62, 0.56, 0.72))
	_links(Vector2(-reach, 14), Vector2(reach, 14), iron)
	for side in 2:
		var at := _seat(side)
		var ring := at - Vector2(0, HOOK_UP)
		_links(Vector2(at.x, 14), ring, iron)
		for edge: float in [-1.0, 1.0]:
			_links(ring, at + Vector2(edge * width * 0.44, 4), iron)
		var tall := width * DECK.get_height() / float(DECK.get_width())
		draw_texture_rect(DECK, Rect2(at.x - width * 0.5, at.y, width, tall), false)
		draw_texture_rect(GLOW, Rect2(ring - Vector2(20, 20), Vector2(40, 40)), false, Color(0.77, 0.68, 0.95, 0.4 + 0.1 * sin(_clock * 2.0)))
		draw_set_transform(Vector2(at.x, 0), _drop * 0.012 * (1.0 if side == 1 else 1.0))
		draw_texture_rect(WHEEL, Rect2(-46, -46, 92, 92), false, Color(0.84, 0.76, 0.9))
		draw_set_transform(Vector2.ZERO)
	# The stone: wound up beside the beam, or hooked onto the right deck's chain.
	var hook := _seat(1) - Vector2(0, HOOK_UP)
	var rest := Vector2(reach + 86.0, 150.0)
	var eased := smoothstep(0.0, 1.0, _stone)
	var at_stone := rest.lerp(hook + Vector2(0, 8), eased)
	_links(Vector2(lerpf(rest.x, hook.x, eased), 14), at_stone, Color(1.5, 1.25, 1.0))
	draw_texture_rect(STONE, Rect2(at_stone.x - 35, at_stone.y, 70, 70), false, Color(0.96, 0.9, 1.0))
	draw_texture_rect(GLOW, Rect2(at_stone - Vector2(16, 10), Vector2(32, 32)), false, Color(1.0, 0.82, 0.55, 0.55))
