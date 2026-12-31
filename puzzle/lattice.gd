class_name MoonLattice
extends StaticBody2D
## Bars. They stop bodies and keepsakes; moonlight and spells pass between them.
const FITTINGS := preload("res://art/fittings.gd")
@export var size := Vector2(18, 200)

func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = size * 0.5
	add_child(shape)

func _draw() -> void:
	var upright := size.y >= size.x
	var span := size.x if upright else size.y
	var reach := size.y if upright else size.x
	var bars := maxi(2, int(span / 9.0) + 1)
	for i in bars:
		var a := lerpf(3.0, span - 3.0, float(i) / float(bars - 1))
		FITTINGS.bar(self, Vector2(a, 0) if upright else Vector2(0, a), reach, 7.0, Color(1.12, 1.04, 1.22), not upright)
	var t := 0.0
	while t <= reach:
		FITTINGS.bar(self, Vector2(-4, t) if upright else Vector2(t, -4), span + 8.0, 8.0, Color(1.35, 1.10, 0.90), upright)
		t += maxf(24.0, reach / 4.0)
