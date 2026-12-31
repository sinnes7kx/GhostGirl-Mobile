class_name CrystalFoothold
extends StaticBody2D
## A bud of amethyst in a wall. Her spell makes it grow into a ledge that stays for
## the rest of the attempt. She can jump up through it; it carries weights too, and
## catches what is dropped on it. Position is the ledge's upper edge at the wall.
signal grown
enum Way { RIGHT, LEFT }
const PAINT := preload("res://kit/moon_paint.gd")
@export var grows := Way.RIGHT
@export_range(64.0, 640.0, 16.0) var length := 160.0
@export var starts_grown := false
var is_grown := false
var _reach := 0.0
var _flash := 0.0
var _clock := 0.0
var _shape: CollisionShape2D

func _ready() -> void:
	add_to_group("moon_orb_target")
	PAINT.soften(self)
	collision_layer = 1
	collision_mask = 0
	_shape = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if _shape == null:
		_shape = CollisionShape2D.new()
		_shape.name = "CollisionShape2D"
		add_child(_shape)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(length, 18)
	_shape.shape = rect
	_shape.position = Vector2(_way() * length * 0.5, 9)
	_shape.one_way_collision = true
	_shape.disabled = not starts_grown
	is_grown = starts_grown
	_reach = 1.0 if is_grown else 0.0

func _way() -> float:
	return 1.0 if grows == Way.RIGHT else -1.0

func is_powered() -> bool:
	return is_grown

func can_receive_moonlight() -> bool:
	return not is_grown

func moonlight_target_position() -> Vector2:
	return to_global(Vector2(_way() * 14.0, 16))

func receive_moonlight() -> bool:
	if is_grown:
		return false
	is_grown = true
	_flash = 1.0
	_shape.set_deferred("disabled", false)
	GameplayFeedback.play_at(self, "bridge", to_global(Vector2(_way() * length * 0.5, 0)), 1.0)
	grown.emit()
	return true

func _process(delta: float) -> void:
	_clock += delta
	_flash = move_toward(_flash, 0.0, delta * 1.8)
	_reach = move_toward(_reach, 1.0 if is_grown else 0.0, delta * 3.6)
	queue_redraw()

func _draw() -> void:
	var breath := 0.5 + 0.5 * sin(_clock * 2.1)
	var bright := lerpf(1.3, 1.95, breath) + _flash
	if _reach < 1.0:
		PAINT.seed(self, _way(), bright)
	if _reach > 0.0:
		PAINT.glow(self, Vector2(_way() * length * 0.5, 14), Vector2(length * 1.4, 130), Color(0.80, 0.58, 1.0, 0.16 + _flash * 0.4))
		PAINT.foothold(self, _way(), length, _reach, lerpf(1.2, 1.5, breath) + _flash)
