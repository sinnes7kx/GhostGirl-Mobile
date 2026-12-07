extends Node2D
## Cosmetic head ornament and floating companion; never participate in physics.
var head: Texture2D
var companion: Texture2D
var head_tint := Color.WHITE
var companion_tint := Color.WHITE
var facing := 1
var _clock := 0.0

func set_look(head_instance: Dictionary, companion_instance: Dictionary) -> void:
	head = Cosmetics.look_texture(str(head_instance.get("id",""))) if not head_instance.is_empty() else null
	companion = Cosmetics.look_texture(str(companion_instance.get("id",""))) if not companion_instance.is_empty() else null
	head_tint = Cosmetics.look_tint(head_instance)
	companion_tint = Cosmetics.look_tint(companion_instance)
	set_process(head!=null or companion!=null)
	queue_redraw()

func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()

func _draw() -> void:
	if head!=null:
		var at := Vector2(0,-100.0+sin(_clock*1.6)*1.5)
		draw_texture_rect(head,Rect2(at-Vector2(19,19),Vector2(38,38)),false,head_tint)
	if companion!=null:
		var at := Vector2(-float(facing)*45.0,-62.0+sin(_clock*2.0)*5.0)
		draw_texture_rect(companion,Rect2(at-Vector2(13,13),Vector2(26,26)),false,companion_tint)
