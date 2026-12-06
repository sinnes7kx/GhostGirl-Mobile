extends Node2D
## Quiet first-room onboarding. No text, no timer challenge, no secret hint.
@export_range(0.0,30.0,0.5) var delay_seconds := 4.5
@export var ink := Color(0.70,0.47,1.0,0.80)
@export_range(1.0,6.0,0.25) var stroke_width := 2.0
@export_range(3.0,22.0,1.0) var corner_length := 12.0
@export var outline_size := Vector2(52,52)
var _elapsed := 0.0
var _opacity := 0.0
var completed := false
var tutorials_enabled := true
@onready var cargo := get_parent() as Crate
@onready var player := cargo.get_parent().get_node_or_null("Player") as Player

func _ready() -> void:
	set_tutorial_enabled(preload("res://ui/menu_preferences.gd").tutorials())

func set_tutorial_enabled(value: bool) -> void:
	tutorials_enabled = value
	if not value:
		_opacity = 0.0
		queue_redraw()
	set_process(value and not completed)

func _process(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(cargo):
		return
	if player.carried==cargo or (player.hook_target==cargo and player.hook_state!=Player.Hook.IDLE):
		completed = true
	_elapsed += delta
	var desired := 0.0
	if not completed and _elapsed>=delay_seconds:
		desired = 0.80+0.20*sin((_elapsed-delay_seconds)*1.6)
	_opacity = move_toward(_opacity,desired,delta*2.0)
	queue_redraw()
	if completed and _opacity<=0.0:
		set_process(false)

func _draw() -> void:
	if _opacity<=0.0:
		return
	var half := outline_size*0.5
	var col := Color(ink,ink.a*_opacity)
	for x in [-1.0,1.0]:
		for y in [-1.0,1.0]:
			var at := Vector2(x*half.x,y*half.y)
			draw_polyline(PackedVector2Array([at-Vector2(0,y*corner_length),at,at-Vector2(x*corner_length,0)]),col,stroke_width,true)
