class_name MoonLift
extends AnimatableBody2D
## A repeatable, spell-powered lift. Only the deck is solid; rails are scenery.
@export var lower_y := 970.0
@export var upper_y := 430.0
const DECK := preload("res://art/clockwork_nave/clock_deck.png")
const PAINT := preload("res://art/lift_paint.gd")
## Authored deck material varies by biome. Use an imported raster deck texture.
@export_enum("Gothic","Aztec") var deck_biome := "Gothic"
## Optional painted suspension for shaft layouts without existing rail art.
@export var show_suspension := false
@export_range(0.0,400.0,1.0) var suspension_ceiling_offset := 90.0
const CHAIN := preload("res://art/weighed_door/chain.png")
var _painted_deck: Texture2D
const GLOW := preload("res://art/effects/moon_glow.tres")
var _visual_clock := 0.0
const MOVING_SOUND := preload("res://effects/moving_sound.gd")
var _noise: Node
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
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	powered = initially_powered
	_painted_deck = PAINT.deck(deck_biome,deck_texture)
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = false
	# The prefab already authors the walking collider. Do not silently add
	# a second overlapping shape or overwrite an Inspector override.
	# Keep a default for legacy callers that instantiate the script alone.
	var shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape == null:
		shape = CollisionShape2D.new()
		shape.name = "CollisionShape2D"
		var rect := RectangleShape2D.new()
		rect.size = Vector2(PAINT.WIDTH, 18)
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
	return player.is_on_floor() and absf(player.global_position.x - global_position.x) < PAINT.WIDTH * absf(global_scale.x) * 0.5 - 5.0 and absf(player.global_position.y - global_position.y) < 4.0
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
	var travelling := powered and _state in [1,3]
	if travelling and _noise==null:
		_noise = MOVING_SOUND.ride(self)
	if _noise!=null:
		_noise.call("moving",travelling,4.0*phase*(1.0-phase))
	if powered!=_last_powered:
		queue_redraw()
	_last_powered = powered

func _draw() -> void:
	# Optional chain artwork extends from a fixed shaft anchor. It has no body
	# or collision, and stays behind the moving deck.
	if show_suspension:
		_draw_suspension()
	var surface: Texture2D = _painted_deck if _painted_deck!=null else PAINT.deck(deck_biome,deck_texture)
	var rect := PAINT.bounds(surface)
	draw_texture_rect(surface,rect,false)
	if powered:
		var pulse := 0.48+0.10*sin(_visual_clock*2.2)
		var center := PAINT.indicator(deck_biome,rect,deck_texture!=null or surface==DECK)
		var glow := PAINT.glow_color(deck_biome)
		draw_texture_rect(GLOW,Rect2(center-Vector2(12,12),Vector2(24,24)),false,Color(glow,pulse))
		draw_texture_rect(GLOW,Rect2(center-Vector2(3.5,3.5),Vector2(7,7)),false,Color(glow.lerp(Color.WHITE,0.42),pulse*0.8))

func _draw_suspension() -> void:
	var anchor := minf(upper_y,lower_y)-suspension_ceiling_offset
	var length := clampf(position.y-anchor,0.0,3600.0)
	var tint := Color("b4a18c") if deck_biome=="Aztec" else Color("b9a2c2")
	# Preserve the real painted link proportions and clip the last segment.
	var step := 46.0
	var count := ceili(length/step)
	for x in [-PAINT.WIDTH * 0.41, PAINT.WIDTH * 0.41]:
		for i in count:
			var segment := minf(step,length-float(i)*step)
			var region := Rect2(0,0,CHAIN.get_width(),CHAIN.get_height()*segment/step)
			draw_texture_rect_region(CHAIN,Rect2(x-4,-length+float(i)*step,8,segment),region,tint)
