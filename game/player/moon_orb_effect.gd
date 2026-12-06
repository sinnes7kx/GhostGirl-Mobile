extends Node2D
## Visual-only effect, independent from the character frames.
var direction := 1
var _age := 0.0
const DURATION := 0.75

func _process(delta: float) -> void:
	_age += delta
	position.x += direction * delta * 36.0
	position.y -= delta * 12.0
	if _age >= DURATION:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var t := clampf(_age / DURATION, 0.0, 1.0)
	var a := sin(PI * (0.12 + t * 0.88))
	var r := 8.0 + 5.0 * t
	for i in range(4, 0, -1):
		draw_circle(Vector2.ZERO, r + i * 4, Color(0.73, 0.65, 1.0, a * 0.04), true, -1.0, true)
	draw_circle(Vector2.ZERO, r, Color(0.77, 0.73, 0.96, a * 0.8), true, -1.0, true)
	draw_circle(Vector2(-2, -3), r * 0.58, Color(0.95, 0.92, 1.0, a * 0.82), true, -1.0, true)
	draw_arc(Vector2.ZERO, r + 5, 0, TAU, 48, Color(0.95, 0.90, 1.0, a * 0.55), 1.0, true)
	for i in 10:
		var theta := TAU * float(i) / 10.0 + t * 2.0
		var p := Vector2(cos(theta), sin(theta)) * (r + 10 + 24 * t)
		draw_circle(p, 1.6 * (1.0 - t) + 0.4, Color(0.92, 0.85, 1.0, a * 0.7), true, -1.0, true)
