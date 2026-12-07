class_name MoonLift
extends AnimatableBody2D
## A repeatable, spell-powered lift. Only the deck is solid; rails are scenery.
@export var lower_y := 962.0
@export var upper_y := 430.0
const DECK := preload("res://art/clockwork_nave/clock_deck.png")
const PAINTED := preload("res://art/painted_texture_source.gd")
## Authored deck material varies by biome. Use an imported raster deck texture.
@export_enum("Gothic","Aztec") var deck_biome := "Gothic"
var _painted_deck: Texture2D
const GLOW := preload("res://art/effects/moon_glow.tres")
var _visual_clock := 0.0
var _last_visual_state := 0
var _last_powered := false
const TRAVEL := 3.6
const DWELL := 5.0
@export_range(0.1,30.0,0.1) var travel_seconds := TRAVEL
@export_range(0.0,60.0,0.1) var dwell_seconds := DWELL
@export var deck_texture: Texture2D
@export var initially_powered := false
var powered := false
var phase := 0.0
var _state := 0 # bottom, ascending, top, descending
var _time := 0.0
@onready var player: Player = get_parent().get_node("Player")
func _ready() -> void:
	powered = initially_powered
	_painted_deck = PAINTED.clockwork("elevator_deck_"+deck_biome.to_lower())
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(150, 18)
	shape.shape = rect
	shape.position = Vector2(0, 9)
	shape.one_way_collision = true
	add_child(shape)
	position.y = lower_y
func enable_lift() -> void:
	powered = true
	queue_redraw()

func disable_lift() -> void:
	powered = false
	queue_redraw()

func reset_to_bottom() -> void:
	powered = false
	phase = 0.0
	_state = 0
	_time = 0.0
	position.y = lower_y
	queue_redraw()
func has_rider() -> bool:
	return player.is_on_floor() and absf(player.global_position.x - global_position.x) < 70.0 and absf(player.global_position.y - global_position.y) < 4.0
func _physics_process(delta: float) -> void:
	if not powered:
		return
	match _state:
		0:
			if has_rider():
				_state = 1
				_time = 0.0
		1:
			_time += delta
			phase = smoothstep(0.0, 1.0, clampf(_time / travel_seconds, 0.0, 1.0))
			if _time >= travel_seconds:
				_state = 2
				_time = 0.0
		2:
			if has_rider():
				_time = 0.0
			else:
				_time += delta
			if _time >= dwell_seconds:
				_state = 3
				_time = 0.0
		3:
			_time += delta
			phase = 1.0 - smoothstep(0.0, 1.0, clampf(_time / travel_seconds, 0.0, 1.0))
			if _time >= travel_seconds:
				_state = 0
				_time = 0.0
	position.y = lerpf(lower_y, upper_y, phase)
	queue_redraw()
func _process(delta: float) -> void:
	if powered:
		_visual_clock += delta
		queue_redraw()
	if powered and not _last_powered:
		GameplayFeedback.play_at(self,"spell_charge",global_position,0.42,false)
	if powered and _state!=_last_visual_state and _state in [0,2]:
		GameplayFeedback.play_at(self,"spell_hit",global_position,0.40,false)
	if powered!=_last_powered:
		queue_redraw()
	_last_powered = powered
	_last_visual_state = _state

func _draw() -> void:
	# Preserve the exact collision deck and authored texture; the trim is cosmetic.
	var surface: Texture2D = deck_texture if deck_texture!=null else (_painted_deck if _painted_deck!=null else DECK)
	draw_texture_rect(surface,Rect2(-75,0,150,28),false)
	if powered:
		var pulse := 0.64+0.12*sin(_visual_clock*2.2)
		draw_texture_rect(GLOW,Rect2(-20,5,40,36),false,Color("c4adf2",pulse))
		draw_circle(Vector2(0,23),2.1,Color("f7e7ff",pulse))
