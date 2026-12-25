class_name MemoryEcho
extends Node2D
## Her recorded past. It walks its memory once and then holds the final pose
## forever: heavy enough for a plate, solid enough to stand on, and once still
## (even in mid-air) firm enough for the Rose Hook.
const WEIGHT_LAYER := 32
const STEP_LAYER := 16
const TINT := Color(0.50, 0.82, 1.0)
const GLOW := preload("res://art/effects/moon_glow.tres")
var highlighted := false
var tape: Array = []
var frames: SpriteFrames
var tick := 0
var finished := false
var _sprite: Sprite2D
var _weight: AnimatableBody2D
var _step: AnimatableBody2D
var _clock := 0.0

func _ready() -> void:
	process_physics_priority = -5
	add_to_group("memory_echo")
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_sprite)
	_weight = _body(WEIGHT_LAYER, Vector2(26, 76), Vector2(0, -39), false)
	_weight.add_to_group("heavy")
	_step = _body(STEP_LAYER, Vector2(46, 10), Vector2(0, -75), true)
	_show()

func _body(layer: int, extent: Vector2, at: Vector2, one_way: bool) -> AnimatableBody2D:
	var body := AnimatableBody2D.new()
	body.sync_to_physics = false
	body.collision_layer = layer
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = extent
	shape.shape = rect
	shape.position = at
	shape.one_way_collision = one_way
	body.add_child(shape)
	add_child(body)
	return body

func _physics_process(_delta: float) -> void:
	if finished:
		return
	tick += 1
	if tick >= tape.size() - 1:
		tick = tape.size() - 1
		finished = true
		add_to_group("hook_target")
	_show()

func _show() -> void:
	var s: Array = tape[tick]
	position = s[0]
	var animation := StringName(s[1])
	if frames.has_animation(animation):
		_sprite.texture = frames.get_frame_texture(animation, mini(int(s[2]), frames.get_frame_count(animation) - 1))
	_sprite.flip_h = s[3]
	_sprite.position = s[4]
	_sprite.offset = s[5]
	_sprite.scale = s[6]
	_sprite.rotation = s[7]

func _process(delta: float) -> void:
	_clock += delta
	_sprite.modulate = Color(TINT, (0.78 if finished else 0.62) + 0.06 * sin(_clock * 3.0))
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(GLOW, Rect2(-56, -108, 112, 124), false, Color(TINT, 0.34 if highlighted else 0.2))
	if finished:
		draw_line(Vector2(-22, -80), Vector2(22, -80), Color(TINT.lerp(Color.WHITE, 0.5), 0.55), 2.0, true)
	if highlighted:
		draw_arc(Vector2(0, -44), 34, 0, TAU, 40, Color("e4bddd", 0.7), 1.6, true)
