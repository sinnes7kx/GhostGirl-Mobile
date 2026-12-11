extends MoonLift
## Hall-only bidirectional lift. A spell at either landing calls the deck;
## a spell on a docked deck requests the opposite floor. Existing lifts unchanged.
@export var auto_depart_on_board := true
const OPTICS := preload("res://art/reflections/optics_source.gd")
var _optical_deck: Texture2D

func _ready() -> void:
	super._ready()
	_optical_deck = OPTICS.texture("lift_deck") if get_parent().name=="HallOfReflections" and deck_texture==null else null
var _destination := -1
var _auto_board_armed := true

func request_landing(top: bool) -> void:
	if not powered:
		return
	var desired := 1 if top else 0
	_destination = desired


func _physics_process(delta: float) -> void:
	if not powered:
		return
	if _state == 0:
		if not has_rider():
			_auto_board_armed = true
		if _destination == 1 or (_destination == -1 and auto_depart_on_board and _auto_board_armed and has_rider()):
			_state = 1
			_auto_board_armed = false
			_time = 0.0
			_destination = -1
		elif _destination == 0:
			_destination = -1
	elif _state == 1:
		_time += delta
		phase = smoothstep(0.0, 1.0, clampf(_time / travel_seconds, 0.0, 1.0))
		if _time >= travel_seconds:
			_state = 2
			_time = 0.0
	elif _state == 2:
		if _destination == 0:
			_state = 3
			_time = 0.0
			_destination = -1
		elif _destination == 1:
			_destination = -1
	elif _state == 3:
		_time += delta
		phase = 1.0 - smoothstep(0.0, 1.0, clampf(_time / travel_seconds, 0.0, 1.0))
		if _time >= travel_seconds:
			_state = 0
			_auto_board_armed = false
			_time = 0.0
	position.y = lerpf(lower_y, upper_y, phase)
	queue_redraw()

func _draw() -> void:
	if _optical_deck==null:
		super._draw()
		return
	draw_texture_rect(_optical_deck,Rect2(-75,0,150,28),false)
	if powered:
		OPTICS.glow(self,Vector2(0,14),Vector2(44,34),0.48+0.10*sin(_visual_clock*2.2))
