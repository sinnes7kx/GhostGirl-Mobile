class_name PhaseBlock
extends StaticBody2D
## Masonry that is only here in one phase. Position is the top-left corner.
const GLOW := preload("res://art/effects/moon_glow.tres")
const PAINTED := preload("res://art/painted_surfaces.gd")
@export var size := Vector2(140, 26)
@export var solid_when_powered := true
@export var tint := Color("ffd08c")
## Your own picture instead of the painted ledge, and how wide one repeat of it is (0 stretches it).
@export var surface_texture: Texture2D
@export_range(0.0, 1024.0, 8.0, "or_greater") var texture_size := 128.0
var powered := false
var _shape: CollisionShape2D
var _here := 0.0
var _clock := 0.0

func _ready() -> void:
	PAINTED.prepare(self)
	add_to_group("no_wall_catwalk")
	collision_layer = 1
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.position = size * 0.5
	_shape.disabled = not is_solid()
	add_child(_shape)
	_here = 1.0 if is_solid() else 0.0

func is_solid() -> bool:
	return powered == solid_when_powered

func is_powered() -> bool:
	return is_solid()

func set_powered(value: bool) -> void:
	if powered == value:
		return
	powered = value
	if _shape == null:
		return
	_shape.set_deferred("disabled", not is_solid())
	# A sleeping weight must notice that its floor has gone.
	for node in get_tree().get_nodes_in_group("carryable"):
		(node as RigidBody2D).sleeping = false
	GameplayFeedback.play_at(self, "bridge" if is_solid() else "spell_miss", global_position + size * 0.5, 0.45, false)

func _process(delta: float) -> void:
	_clock += delta
	_here = move_toward(_here, 1.0 if is_solid() else 0.0, delta * 5.0)
	queue_redraw()

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if _here > 0.0:
		if surface_texture != null:
			PAINTED.picture(self, rect, surface_texture, texture_size, Color(1, 1, 1, _here))
		else:
			PAINTED.ledge(self, rect, PAINTED.MASONRY, Color(0.62, 0.56, 0.72, _here), Color(tint.lerp(Color.WHITE, 0.4), _here))
		draw_texture_rect(GLOW, rect.grow_individual(18, 18, 18, 10), false, Color(tint, 0.34 * _here))
	if _here < 1.0:
		var ghost := 1.0 - _here
		# The masonry it will be, seen as if through water, with a lit upper edge.
		var breath := 0.5 + 0.5 * sin(_clock * 1.7)
		draw_texture_rect(PAINTED.MASONRY, rect, true, Color(tint.lerp(Color.WHITE, 0.3), (0.26 + 0.08 * breath) * ghost))
		draw_texture_rect(GLOW, Rect2(-14, -11, size.x + 28, 22), false, Color(tint, (0.62 + 0.2 * breath) * ghost))
		draw_texture_rect(GLOW, Rect2(-14, size.y - 9, size.x + 28, 18), false, Color(tint, 0.34 * ghost))
