class_name MoonReceiver
extends Node2D
## Awake only while light actually reaches it.
const OPTICS := preload("res://art/reflections/optics_source.gd")
var lit := false
var _glow := 0.0
var _art: Texture2D

func _ready() -> void:
	add_to_group("moon_receiver")
	OPTICS.soften(self)
	_art = OPTICS.texture("receiver")

func is_powered() -> bool:
	return lit

func set_lit(value: bool) -> void:
	if lit == value:
		return
	lit = value
	GameplayFeedback.play_at(self, "spell_hit" if lit else "spell_miss", global_position, 0.6, false)

func _process(delta: float) -> void:
	_glow = move_toward(_glow, 1.0 if lit else 0.0, delta * 4.0)
	queue_redraw()

func _draw() -> void:
	if _art != null:
		draw_texture_rect(_art, Rect2(-32, -39, 64, 78), false, Color(0.56, 0.52, 0.70).lerp(Color.WHITE, _glow))
	else:
		draw_arc(Vector2.ZERO, 24, 0, TAU, 40, Color("c6aa79"), 4.0, true)
	if _glow > 0.0:
		OPTICS.glow(self, Vector2.ZERO, Vector2(118, 118), 0.6 * _glow)
