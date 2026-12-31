extends Node2D
## Decorative wrought-iron balustrade and lip; the painted stone below stays bare. No physics or navigation nodes.
## Local origin is the exact top-left of the existing walkable surface.
const FITTINGS := preload("res://art/fittings.gd")
var extent := Vector2.ZERO

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	queue_redraw()

func _draw() -> void:
	var w := extent.x
	var h := extent.y
	if w < 40.0 or h <= 0.0:
		return
	# Recessed rear edge and subdued wrought-iron balustrade.
	var rail_h := minf(38.0, w * 0.24)
	var inset := minf(7.0, w * 0.1)
	FITTINGS.balustrade(self, Rect2(inset, -rail_h, w - inset * 2.0, rail_h), Color(0.66,0.60,0.72))
	# Fascia stays at the original collision top, with a slim metal lip.
	FITTINGS.bar(self, Vector2(0, minf(h-1.0, 8.0)), w, 7.0, Color(0.95,0.86,0.92), true)
