class_name LaceBlock
extends StaticBody2D
## Bridal lace that bears weight only while lantern light touches it. A lantern
## that lands on it keeps it real; take the lantern away and it is a memory again.
## Position is the top-left corner. She can jump up through it.
const LACE := preload("res://art/lantern_bride/lace.png")
const GLOW := preload("res://art/effects/moon_glow.tres")
const LAYER := 64
## World size of a texture pixel. The veil was painted a third too narrow; this undoes it.
const WEAVE := Vector2(0.27, 0.185)
@export var size := Vector2(110, 14)
## Length of the silk threads it hangs from.
@export var threads := 70.0
var lit := false
var _shape: CollisionShape2D
var _catch: Area2D
var _here := 0.0
var _clock := 0.0
var _sag := 0.0

func _ready() -> void:
	add_to_group("no_wall_catwalk")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	process_physics_priority = -2
	collision_layer = LAYER
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.position = size * 0.5
	_shape.one_way_collision = true
	_shape.disabled = true
	add_child(_shape)
	_catch = Area2D.new()
	_catch.collision_layer = 0
	_catch.collision_mask = 4
	var above := CollisionShape2D.new()
	var zone := RectangleShape2D.new()
	zone.size = Vector2(size.x, 10)
	above.shape = zone
	above.position = Vector2(size.x * 0.5, -4)
	_catch.add_child(above)
	add_child(_catch)

func is_powered() -> bool:
	return lit

func nearest(to: Vector2) -> Vector2:
	return to.clamp(global_position, global_position + size)

func _reached() -> bool:
	for light: LanternLight in get_tree().get_nodes_in_group("lantern_light"):
		if light.keepsake() != null and LanternLight.on(self, nearest(light.keepsake().global_position)) != null:
			return true
	return false

func _physics_process(_delta: float) -> void:
	var now := _reached()
	if now != lit:
		lit = now
		_shape.set_deferred("disabled", not lit)
		for node in get_tree().get_nodes_in_group("carryable"):
			(node as RigidBody2D).sleeping = false
		GameplayFeedback.play_at(self, "bridge" if lit else "spell_miss", global_position + size * 0.5, 0.35, false)
	if not lit:
		return
	# Cloth, not stone: what lands here stays where it lands.
	for body in _catch.get_overlapping_bodies():
		var crate := body as Crate
		if crate != null and not crate.freeze and crate.linear_velocity.y > -5.0 and absf(crate.linear_velocity.x) > 1.0 and absf(crate.global_position.y + Crate.SIZE * 0.5 - global_position.y) < 4.0:
			if absf(crate.linear_velocity.x) > 120.0:
				_sag = 1.0
			crate.linear_velocity.x *= 0.62

func _process(delta: float) -> void:
	_clock += delta
	_here = move_toward(_here, 1.0 if lit else 0.0, delta * (5.0 if lit else 2.6))
	_sag = move_toward(_sag, 0.0, delta * 2.4)
	queue_redraw()

func _draw() -> void:
	# One scale for every length: a shorter shelf shows less of the pattern, never a squeezed one.
	var w := size.x + 8.0
	var span := minf(float(LACE.get_width()), w / WEAVE.x)
	var from := (float(LACE.get_width()) - span) * 0.5
	var drop := float(LACE.get_height()) * WEAVE.y
	var here := smoothstep(0.0, 1.0, _here)
	var ink := Color(0.62, 0.57, 0.95, 0.27 + 0.06 * sin(_clock * 1.3 + position.x)).lerp(Color(1.0, 0.95, 0.93, 1.0), here)
	for x: float in [2.0, size.x - 2.0]:
		for i in 6:
			var a := 0.55 * (1.0 - float(i) / 6.0)
			draw_line(Vector2(x, -threads * float(i) / 6.0), Vector2(x, -threads * float(i + 1) / 6.0), Color(ink, ink.a * a), 1.3, true)
	if here > 0.0:
		draw_texture_rect(GLOW, Rect2(-w * 0.25, -34, w * 1.5, 92), false, Color(1.0, 0.80, 0.66, 0.30 * here))
	# Slices, so the hem can stir and give under a landing.
	var slices := 22
	var step := w / float(slices)
	for i in slices:
		var u := (float(i) + 0.5) / float(slices)
		var give := sin(u * PI) * 7.0 * sin(_sag * PI)
		var sway := sin(_clock * 1.5 + u * 5.0) * 1.2
		var source := Rect2(from + span * float(i) / float(slices), 0, span / float(slices), LACE.get_height())
		draw_texture_rect_region(LACE, Rect2(-4.0 + step * float(i), -1.0 + give, step + 0.3, drop + sway), source, ink)
	if here > 0.0:
		draw_line(Vector2(-3, 0.5), Vector2(size.x + 3, 0.5), Color(1.0, 0.93, 0.86, 0.85 * here), 2.2, true)
