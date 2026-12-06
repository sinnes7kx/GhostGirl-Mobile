@tool
extends Sprite2D
## Native Sprite2D: swap Texture, move, scale, modulate and set Z Index in the
## Inspector. Animation is visual only, never a puzzle timer or collision.
@export_group("Ambient Motion")
@export_range(-180.0,180.0,0.1) var spin_degrees_per_second := 0.0
@export_range(0.0,45.0,0.1) var sway_degrees := 0.0
@export_range(0.1,30.0,0.1) var sway_period := 5.0
@export var drift_pixels := Vector2.ZERO
@export_range(0.1,30.0,0.1) var drift_period := 8.0
@export_range(0.0,0.5,0.01) var flicker_strength := 0.0
var _time := 0.0
var _draw_base := Transform2D.IDENTITY
var _base_alpha := 1.0
func _ready() -> void:
	_draw_base = transform
	_base_alpha = self_modulate.a
func _process(delta: float) -> void:
	# Leave authored transforms unchanged in the editor.
	if Engine.is_editor_hint():
		return
	_time += delta
	rotation = _draw_base.get_rotation()+deg_to_rad(spin_degrees_per_second*_time+sway_degrees*sin(TAU*_time/sway_period))
	position = _draw_base.origin+drift_pixels*sin(TAU*_time/drift_period)
	self_modulate.a = clampf(_base_alpha*(1.0-flicker_strength*(0.5+0.5*sin(_time*4.2))),0.0,1.0)
