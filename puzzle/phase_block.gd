class_name PhaseBlock
extends StaticBody2D
## Masonry that is only here in one phase. Position is the top-left corner.
const GLOW := preload("res://art/effects/moon_glow.tres")
const PAINTED := preload("res://art/painted_surfaces.gd")
@export var size := Vector2(140, 26)
@export var solid_when_powered := true
@export var tint := Color("ffd08c")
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
		PAINTED.ledge(self, rect, PAINTED.MASONRY, Color(0.62, 0.56, 0.72, _here), Color(tint.lerp(Color.WHITE, 0.4), _here))
		draw_texture_rect(GLOW, rect.grow_individual(18, 18, 18, 10), false, Color(tint, 0.34 * _here))
	if _here < 1.0:
		var ghost := 1.0 - _here
		draw_rect(rect, Color(tint, 0.05 * ghost))
		var step := 16.0
		var x := fposmod(_clock * 9.0, step) - step
		while x < size.x:
			var a := maxf(x, 0.0)
			var b := minf(x + 8.0, size.x)
			if b > a:
				draw_line(Vector2(a, 0), Vector2(b, 0), Color(tint, 0.6 * ghost), 1.5)
				draw_line(Vector2(a, size.y), Vector2(b, size.y), Color(tint, 0.35 * ghost), 1.5)
			x += step
