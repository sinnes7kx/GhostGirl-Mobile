@tool
extends Node2D
## A great stained-glass rose window set into a backdrop wall: stone tracery
## petals around a glowing hub, the coloured glass pulsing and the tracery
## turning very slowly, with a soft shaft of light. Decorative only. Cathedral
## theme; place in a plain bay (backdrop_window_pattern "-").
const FITTINGS := preload("res://art/fittings.gd")
const GLASS := preload("res://art/reflections/night_glass.png")
const GLOW := preload("res://art/clockwork_nave/lantern_glow.png")

@export_range(120.0, 900.0, 1.0) var radius := 320.0:
	set(value):
		radius = value
		queue_redraw()
@export_range(0, 12, 1) var petals := 8
@export_range(-0.5, 0.5, 0.01) var spin := 0.04
@export var stone := Color(0.52, 0.47, 0.6)
@export var glass_tint := Color(0.78, 0.66, 0.95)
@export var preview_in_editor := false
var _clock := 0.0

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	queue_redraw()

func _process(delta: float) -> void:
	if Engine.is_editor_hint() and not preview_in_editor:
		return
	_clock += delta
	queue_redraw()

func _draw() -> void:
	var pulse := 0.78 + 0.22 * (0.5 + 0.5 * sin(_clock * 1.1))
	# Outer glow / borrowed light pooling through the glass.
	draw_texture_rect(GLOW, Rect2(Vector2(-radius, -radius) * 1.15, Vector2(radius, radius) * 2.3), false, Color(glass_tint.lerp(Color.WHITE, 0.2), 0.16 * pulse))
	# Glass disc, tinted.
	draw_texture_rect(GLASS, Rect2(Vector2(-radius, -radius), Vector2(radius, radius) * 2.0), false, Color(glass_tint, 0.5 * pulse))
	# Carved tracery, turning so slowly that only the light gives it away.
	draw_set_transform(Vector2.ZERO, _clock * spin)
	FITTINGS.tracery(self, Vector2.ZERO, radius, Color(stone.lerp(Color.WHITE, 0.45), 0.97))
	draw_set_transform(Vector2.ZERO)
	# Glowing hub.
	var hub := radius * 0.16
	draw_texture_rect(FITTINGS.GLOW, Rect2(Vector2(-hub, -hub) * 2.0, Vector2(hub, hub) * 4.0), false, Color(glass_tint.lerp(Color.WHITE, 0.4), 0.8 * pulse))
