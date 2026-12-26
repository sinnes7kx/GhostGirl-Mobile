extends Node2D
## Steel on steel: a white glint, a fan of hot sparks and a ring of light, all born in the
## frame of contact. Everything is a function of age, so it is smooth at any frame rate.
const GLOW := preload("res://art/effects/moon_glow.tres")
const DRAG := 5.5
const FALL := 620.0
var direction := Vector2.RIGHT   ## the way the blow was travelling
var tint := Color("ffd9a0")      ## what the sparks cool down to
var power := 1.0                 ## 1 is the full clash; softer contacts use less
var age := 0.0
var duration := 0.62
var _sparks: PackedVector4Array = []   # velocity x, y, life, width

static func strike(host: Node, at: Vector2, along: Vector2, color: Color, strength: float = 1.0) -> Node2D:
	var burst := (load("res://effects/spark_burst.gd") as GDScript).new() as Node2D
	burst.set("direction", along.normalized() if not along.is_zero_approx() else Vector2.RIGHT)
	burst.set("tint", color)
	burst.set("power", clampf(strength, 0.2, 1.0))
	burst.top_level = true
	burst.z_index = 6
	burst.position = at
	host.add_child(burst)
	return burst

static func _h(i: int, salt: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(salt) * 78.233) * 43758.5453, 1.0)

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var light := CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = light
	duration *= lerpf(0.75, 1.0, power)
	for i in roundi(26.0 * power):
		# Two sheets of sparks along the edge that was struck, and a few straight back.
		var side := -1.0 if i % 2 == 0 else 1.0
		var spread := (0.35 + 1.0 * _h(i, 1)) if i % 5 != 0 else (2.5 + 1.2 * _h(i, 2))
		var v := Vector2.from_angle((-direction).angle() + side * spread) * lerpf(260.0, 980.0, pow(_h(i, 3), 1.6)) * lerpf(0.55, 1.0, power)
		_sparks.append(Vector4(v.x, v.y, lerpf(0.22, 0.95, _h(i, 4)) * duration, lerpf(1.2, 3.0, _h(i, 5)) * lerpf(0.7, 1.0, power)))

func _process(delta: float) -> void:
	age += delta
	if age >= duration:
		queue_free()
	else:
		queue_redraw()

func _at(v: Vector2, seconds: float) -> Vector2:
	var s := maxf(0.0, seconds)
	return v * (1.0 - exp(-DRAG * s)) / DRAG + Vector2(0, FALL * s * s * 0.5)

func _draw() -> void:
	var t := age / duration
	var size := lerpf(0.45, 1.0, power)
	# The flash is gone after a tenth of a second; it is what the eye reads as impact.
	var flash := clampf(1.0 - age / 0.11, 0.0, 1.0)
	if flash > 0.0:
		var glow := Vector2.ONE * (150.0 + 90.0 * (1.0 - flash)) * size
		draw_texture_rect(GLOW, Rect2(-glow * 0.5, glow), false, Color(1.0, 0.93, 0.86, 0.95 * flash))
		var turn := direction.angle() + PI * 0.5
		_glint(turn, (120.0 + 60.0 * (1.0 - flash)) * size, 7.0 * size * flash, flash)
		_glint(turn + PI * 0.5, 62.0 * size, 5.0 * size * flash, flash)
		_glint(turn + PI * 0.27, 40.0 * size, 3.0 * size * flash, flash * 0.8)
	var ring := 1.0 - pow(1.0 - clampf(age / 0.30, 0.0, 1.0), 3.0)
	var fade := pow(1.0 - clampf(age / 0.30, 0.0, 1.0), 2.0)
	if fade > 0.0:
		draw_arc(Vector2.ZERO, (8.0 + 62.0 * ring) * size, 0.0, TAU, 48, Color(tint.lerp(Color.WHITE, 0.5), 0.6 * fade), 1.0 + 3.0 * fade * size, true)
	var warm := Vector2.ONE * 130.0 * size
	draw_texture_rect(GLOW, Rect2(-warm * 0.5, warm), false, Color(tint, 0.35 * pow(1.0 - t, 2.0)))
	for i in _sparks.size():
		var s := _sparks[i]
		var life := 1.0 - age / s.z
		if life <= 0.0:
			continue
		var v := Vector2(s.x, s.y)
		var head := _at(v, age)
		var tail := _at(v, age - lerpf(0.018, 0.045, life))
		var heat := Color(1, 1, 1).lerp(tint, smoothstep(0.95, 0.55, life)).lerp(Color("e0567c"), smoothstep(0.45, 0.0, life))
		var side := (head - tail).orthogonal().normalized() * s.w * (0.35 + 0.65 * life)
		if head.distance_squared_to(tail) > 0.5:
			draw_polygon(PackedVector2Array([tail, head - side, head + (head - tail).normalized() * s.w, head + side]), PackedColorArray([Color(heat, 0.0), Color(heat, life), Color(1, 1, 1, life), Color(heat, life)]))
		var halo := Vector2.ONE * s.w * 7.0 * life
		draw_texture_rect(GLOW, Rect2(head - halo * 0.5, halo), false, Color(heat, 0.5 * life))

func _glint(angle: float, reach: float, width: float, light: float) -> void:
	var along := Vector2.from_angle(angle) * reach
	var across := along.orthogonal().normalized() * width
	for end in [along, -along]:
		draw_polygon(PackedVector2Array([-across, end, across]), PackedColorArray([Color(1, 1, 1, light), Color(1, 1, 1, 0), Color(1, 1, 1, light)]))
