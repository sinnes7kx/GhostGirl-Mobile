@tool
extends Node2D
## A great stained-glass rose window set into a backdrop wall: stone tracery
## petals around a glowing hub, the coloured glass pulsing and the tracery
## turning very slowly, with a soft shaft of light. Decorative only. Cathedral
## theme; place in a plain bay (backdrop_window_pattern "-").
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
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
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
	var rot := _clock * spin
	# Petal tracery: a ring of pointed-arch lobes that slowly turns.
	for i in petals:
		var a := rot + float(i) / float(petals) * TAU
		var c := Vector2(cos(a), sin(a)) * radius * 0.55
		var lobe_r := radius * 0.3
		draw_arc(c, lobe_r, 0.0, TAU, 28, Color(stone, 0.9), 5.0, true)
		draw_arc(c, lobe_r, 0.0, TAU, 28, Color(glass_tint.lerp(Color.WHITE, 0.5), 0.5 * pulse), 2.0, true)
		draw_line(Vector2.ZERO, c, Color(stone, 0.9), 5.0, true)
	# Stone rim.
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 72, Color(stone.darkened(0.2)), 10.0, true)
	draw_arc(Vector2.ZERO, radius - 6.0, 0.0, TAU, 72, Color(stone.lerp(Color.WHITE, 0.3), 0.7), 2.5, true)
	# Glowing hub.
	var hub := radius * 0.16
	draw_circle(Vector2.ZERO, hub, Color(Color.WHITE.lerp(glass_tint, 0.3), pulse))
	draw_arc(Vector2.ZERO, hub + 4.0, 0.0, TAU, 32, Color(stone, 0.9), 3.0, true)
