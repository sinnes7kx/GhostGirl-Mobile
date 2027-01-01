class_name MoonTarget
extends Node2D
## Reusable, repeatable projectile receiver. Connect activated in the editor,
## or bind a controller callback and condition for an existing puzzle.
signal activated
const FITTINGS := preload("res://art/fittings.gd")
const LIGHT := preload("res://effects/interaction_light.gd")
var _afterglow := 0.0
@export var enabled := true
@export var show_marker := true
var condition := Callable()
var action := Callable()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_to_group("moon_orb_target")
	set_process(false)

func can_receive_moonlight() -> bool:
	return enabled and (not condition.is_valid() or bool(condition.call()))

func receive_moonlight() -> bool:
	if not can_receive_moonlight():
		return false
	if action.is_valid():
		action.call()
	# Only a real accepted hit starts the effect; invisible legacy receivers
	# remain invisible even when successfully activated.
	if show_marker:
		_afterglow = 1.0
		set_process(true)
		queue_redraw()
	activated.emit()
	return true

func _process(delta: float) -> void:
	_afterglow = LIGHT.approach(_afterglow,0.0,delta,0.85)
	queue_redraw()
	if _afterglow<=0.0:
		set_process(false)

func _draw() -> void:
	if not show_marker:
		return
	var life := smoothstep(0.0,1.0,_afterglow)
	LIGHT.halo(self,Vector2.ZERO,Vector2(55,55),Color("c4a6f1"),0.19 if enabled else 0.04)
	if life>0.0:
		LIGHT.halo(self,Vector2.ZERO,Vector2.ONE*(70.0+34.0*(1.0-life)),Color("e6c9ff"),life*0.68)
		draw_arc(Vector2.ZERO,15.0+30.0*(1.0-life),0,TAU,48,Color("f0dcff",life*0.58),1.3,true)
	FITTINGS.seal(self,Vector2.ZERO,13.0,Color("d9bdf5"),(0.35+0.65*life) if enabled else 0.0,Color.WHITE if enabled else Color(0.6,0.57,0.66))
