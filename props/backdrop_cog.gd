@tool
extends Sprite2D
## Decorative painted cog set into a backdrop wall; turns forever. Purely
## visual (no collision, no gameplay state). Mesh neighbours by giving them
## opposite `angular_speed` scaled by the inverse diameter ratio, e.g. a 320
## cog at +0.30 drives a 200 cog at -0.48.
const DEFAULT_ART := preload("res://art/clockwork_nave/background_cog.png")

@export_range(40.0,900.0,1.0) var diameter := 320.0:
	set(value):
		diameter = value
		_fit()
## Radians per second; negative turns counter-clockwise.
@export_range(-3.0,3.0,0.01) var angular_speed := 0.3
## Slight periodic hitch, like an escapement ticking the wheel forward.
@export_range(0.0,1.0,0.01) var tick_strength := 0.35
@export_range(0.2,4.0,0.05) var tick_rate := 1.0
@export var preview_in_editor := false
var _clock := 0.0
var _base_rotation := 0.0

func _ready() -> void:
	if texture == null:
		texture = DEFAULT_ART
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_base_rotation = rotation
	_fit()

func _fit() -> void:
	if texture == null:
		return
	var extent := maxf(float(texture.get_width()), float(texture.get_height()))
	scale = Vector2.ONE * diameter / maxf(extent, 1.0)

func _process(delta: float) -> void:
	if Engine.is_editor_hint() and not preview_in_editor:
		return
	_clock += delta
	# Smooth "tick": speed eases between 1-tick and 1+tick once per beat,
	# integrated so the average speed stays `angular_speed`.
	var beat := _clock * tick_rate * TAU
	var offset := tick_strength * sin(beat) / maxf(tick_rate * TAU, 0.001)
	rotation = _base_rotation + angular_speed * (_clock - offset)
