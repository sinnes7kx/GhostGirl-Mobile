class_name ClockDeck
extends AnimatableBody2D
## A deck that never rests, gliding between two places like a pendulum. Her spell
## stops the moment: it stays exactly where it is until she casts at it again.
## Riding it, she can cast ahead at the deck itself. Position is the middle of its
## top, at the start of its journey.
signal stilled(frozen: bool)
const PAINT := preload("res://kit/moon_paint.gd")
const REACH := preload("res://kit/spell_reach.gd")
@export_range(96.0, 512.0, 8.0) var width := 256.0
## The far end, in tiles from its position.
@export var travel := Vector2(6, 0)
## Seconds there and back.
@export_range(3.0, 40.0, 0.5) var period := 9.0
@export_range(0.0, 1.0, 0.01) var phase := 0.0
@export var frozen := false
var _home := Vector2.ZERO
var _time := 0.0
var _rate := 1.0
var _ice := 0.0
var _flash := 0.0
var _clock := 0.0

func _ready() -> void:
	add_to_group("moon_orb_target")
	PAINT.soften(self)
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = false
	var shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape == null:
		shape = CollisionShape2D.new()
		shape.name = "CollisionShape2D"
		add_child(shape)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 18)
	shape.shape = rect
	shape.position = Vector2(0, 9)
	shape.one_way_collision = true
	_home = position
	_time = phase * period
	_rate = 0.0 if frozen else 1.0
	_ice = 1.0 if frozen else 0.0
	position = _place(_time)

## Reads as on while it stands still.
func is_powered() -> bool:
	return frozen

func _place(time: float) -> Vector2:
	return _home + travel * 64.0 * (0.5 - 0.5 * cos(time / period * TAU))

func can_receive_moonlight() -> bool:
	return true

func rider() -> Player:
	var her := REACH.player(self)
	if her != null and her.is_on_floor() and absf(her.global_position.x - global_position.x) < width * 0.5 + 12.0 and absf(her.global_position.y - global_position.y) < 6.0:
		return her
	return null

## Something heavy stands right in front of her hands, so no spell could leave them.
func hemmed_in() -> bool:
	var her := rider()
	if her == null:
		return false
	var hand := her.global_position + Vector2(0, -30)
	var query := PhysicsRayQueryParameters2D.create(hand, hand + Vector2(90.0 * her.facing, 0), 1, [her.get_rid()])
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and (hit.collider as Node).is_in_group("heavy")

func moonlight_target_position() -> Vector2:
	var from := REACH.source(self)
	var middle := global_position
	var flying := REACH.orb(self) != null
	if not flying and not frozen:
		# She aims at where it will be when the light arrives.
		var time := from.distance_to(middle) / 800.0
		middle += _place(_time + time) - _place(_time)
	var half := width * 0.5
	var face := Rect2(middle.x - half, middle.y - 5.0, width, 10.0)
	var at := REACH.nearest(face, from)
	var her := rider()
	if her != null and not flying:
		# From on board she casts at the boards ahead of her feet.
		at = Vector2(clampf(from.x + 106.0 * her.facing, face.position.x, face.end.x), face.position.y)
	return at

func receive_moonlight() -> bool:
	frozen = not frozen
	_flash = 1.0
	GameplayFeedback.play_at(self, "support" if frozen else "spell_charge", global_position, 1.0, false)
	stilled.emit(frozen)
	return true

func _physics_process(delta: float) -> void:
	_rate = move_toward(_rate, 0.0 if frozen else 1.0, delta * (7.0 if frozen else 1.6))
	var half := period * 0.5
	var before := floori(_time / half)
	_time += delta * _rate
	position = _place(_time)
	if floori(_time / half) != before:
		_time = fposmod(_time, period)
		GameplayFeedback.play_at(self, "tock", global_position, 0.4, false)

func _process(delta: float) -> void:
	_clock += delta
	_ice = move_toward(_ice, 1.0 if frozen else 0.0, delta * 4.0)
	_flash = move_toward(_flash, 0.0, delta * 2.2)
	queue_redraw()

func _draw() -> void:
	var breath := 0.5 + 0.5 * sin(_clock * 2.1)
	PAINT.glow(self, Vector2(0, 16), Vector2(width * 1.35, 120), Color(0.72, 0.62, 1.0, 0.10 + 0.05 * breath + 0.16 * _ice + _flash * 0.4))
	PAINT.deck(self, width, Color(1.12, 1.06, 1.18).lerp(Color(0.86, 0.90, 1.35), _ice))
	PAINT.glow(self, Vector2(0, width * 0.074), Vector2(30, 30), Color(0.88, 0.72, 1.0, 0.45 + 0.3 * breath))
	if _ice > 0.0:
		# Crystal holds it: below the boards, so that nothing stands in her way.
		var bright := lerpf(1.3, 1.8, breath) + _flash
		for i in 5:
			var side := (float(i) - 2.0) * 0.215
			PAINT.cluster(self, Vector2(side * width, 12), Vector2(46, 58 if i % 2 == 0 else 42), -side * 0.5, bright, _ice)
