extends Node2D
## Permanent, one-use puzzle rune. No timers and no resource cost.
signal illuminated
const FITTINGS := preload("res://art/fittings.gd")
var active := false
@export var unlocked := true
var _bloom := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_to_group("moon_orb_target")
	set_process(false)

func unlock() -> void:
	unlocked = true
	queue_redraw()

func lock() -> void:
	unlocked = false
	queue_redraw()

func is_powered() -> bool:
	return active

func can_receive_moonlight() -> bool:
	return unlocked and not active

func receive_moonlight() -> bool:
	if not can_receive_moonlight():
		return false
	active = true
	_bloom = 1.0
	set_process(true)
	queue_redraw()
	illuminated.emit()
	return true

func _process(delta: float) -> void:
	_bloom = maxf(0.0,_bloom-delta*1.6)
	queue_redraw()
	if _bloom <= 0.0:
		set_process(false)

func _draw() -> void:
	var ink := Color("efd6ff") if active else Color("a99ac6")
	var metal := Color.WHITE if unlocked or active else Color(0.55,0.52,0.62)
	FITTINGS.seal(self,Vector2.ZERO,30.0,ink if unlocked or active else Color(ink,0.25),0.75+_bloom*0.25 if active else 0.0,metal)
	if _bloom>0.0:
		var reach := 35.0+(1.0-_bloom)*52.0
		draw_texture_rect(FITTINGS.GLOW,Rect2(-Vector2.ONE*reach,Vector2.ONE*reach*2.0),false,Color(ink,_bloom*0.8))
