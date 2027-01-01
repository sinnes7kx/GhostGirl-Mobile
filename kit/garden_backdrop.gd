@tool
class_name GardenBackdrop
extends Node2D
## The Moon Garden: an open arcade before a night of blossom. The sky, far spires
## and trees follow the camera at their own pace, clouds drift, wisteria sways,
## petals fall and fireflies wander. Give the floors in tiles from the top.
## The layers are painted by tools/paint_moon_garden.py.
const ART := "res://art/moon_garden/"
const SKY := preload(ART + "sky.webp")
const CLOUDS := preload(ART + "clouds.webp")
const SPIRES := preload(ART + "spires.webp")
const GARDEN := preload(ART + "garden.webp")
const HEAD := preload(ART + "arch_head.webp")
const SHAFT := preload(ART + "arch_shaft.webp")
const WISTERIA := preload(ART + "wisteria.webp")
const PETAL := preload(ART + "petal.png")
const GLOW := preload("res://art/effects/moon_glow.tres")
const DRIFT := preload("res://effects/garden_drift.gdshader")
const BAY := 384.0
@export var floors := PackedFloat32Array([10.0]):
	set(value):
		floors = value
		_rebuild()
## Colour of everything outside. Darker keeps the play in front.
@export var night := Color(0.78, 0.75, 0.86):
	set(value):
		night = value
		_rebuild()
@export var stone := Color(0.72, 0.68, 0.84):
	set(value):
		stone = value
		_rebuild()
@export_range(0, 60) var petals := 26
@export_range(0, 40) var fireflies := 16
var _layers: Array[Dictionary] = []
var _petals: CPUParticles2D
var _flies: Node2D
var _comet: Node2D
var _clock := 0.0
var _star := 4.0
var _drawn := Vector2.ZERO

func _ready() -> void:
	_rebuild()

func extent() -> Vector2:
	var tiles: Variant = get_parent().get("tiles") if get_parent() != null else null
	return Vector2(tiles as Vector2i) * 64.0 if tiles is Vector2i else Vector2(1280, 768)

func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child in get_children():
		child.free()
	_layers.clear()
	_drawn = extent()
	var wide := _drawn.x + 800.0
	_layer(SKY, 0.0, Vector2.ZERO, 0.0)
	_comet = Node2D.new()
	_comet.draw.connect(_draw_star)
	add_child(_comet)
	_layer(CLOUDS, 0.05, Vector2(0, -330), wide, 0.0032)
	_layer(SPIRES, 0.12, Vector2(0, -250), wide)
	_layer(GARDEN, 0.26, Vector2(0, -330), wide)
	var ground := ColorRect.new()  # the trees stand on something however low the view goes
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.color = Color8(93, 58, 122)
	ground.position = Vector2(0, 719)
	ground.size = Vector2(wide, 900)
	(_layers.back().node as Sprite2D).add_child(ground)
	var above := 0.0
	for floor_row in floors:
		_arcade(above, floor_row * 64.0)
		above = floor_row * 64.0
	if Engine.is_editor_hint():
		_follow(_drawn * 0.5, Vector2(1280, 720))
		return
	_petals = CPUParticles2D.new()
	_petals.amount = maxi(1, petals)
	_petals.emitting = petals > 0
	_petals.lifetime = 11.0
	_petals.preprocess = 11.0
	_petals.local_coords = false
	_petals.texture = PETAL
	_petals.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_petals.emission_rect_extents = Vector2(820, 40)
	_petals.direction = Vector2(-0.5, 1)
	_petals.spread = 24.0
	_petals.gravity = Vector2(-4, 7)
	_petals.initial_velocity_min = 26.0
	_petals.initial_velocity_max = 62.0
	_petals.angular_velocity_min = -90.0
	_petals.angular_velocity_max = 90.0
	_petals.angle_max = 360.0
	_petals.scale_amount_min = 0.35
	_petals.scale_amount_max = 0.85
	_petals.color = Color(0.92, 0.84, 0.96, 0.75)
	add_child(_petals)
	_flies = Node2D.new()
	_flies.draw.connect(_draw_flies)
	add_child(_flies)

func _layer(texture: Texture2D, pace: float, at: Vector2, wide: float, drift := 0.0) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sprite.modulate = night
	if wide > 0.0:
		sprite.region_enabled = true
		sprite.region_rect = Rect2(0, 0, wide, texture.get_height())
	if drift != 0.0:
		sprite.material = _living(drift, 0.0)
	add_child(sprite)
	_layers.append({"node": sprite, "pace": pace, "at": at})

func _living(drift: float, sway: float) -> ShaderMaterial:
	var material_ := ShaderMaterial.new()
	material_.shader = DRIFT
	material_.set_shader_parameter("drift", drift)
	material_.set_shader_parameter("sway", sway)
	return material_

func _strip(texture: Texture2D, area: Rect2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sprite.position = area.position
	sprite.region_enabled = true
	sprite.region_rect = Rect2(Vector2.ZERO, area.size)
	sprite.modulate = stone
	add_child(sprite)
	return sprite

func _arcade(top: float, base: float) -> void:
	var head := minf(float(HEAD.get_height()), base - top)
	var vines := _strip(WISTERIA, Rect2(0, top + 26, _drawn.x, minf(WISTERIA.get_height(), base - top - 60.0)))
	vines.material = _living(0.0, 0.016)
	if base - top > head:
		_strip(SHAFT, Rect2(0, top + head, _drawn.x, base - top - head))
	_strip(HEAD, Rect2(0, top, _drawn.x, head))

func _follow(eye: Vector2, view: Vector2) -> void:
	var middle := _drawn * 0.5
	for layer in _layers:
		var sprite: Sprite2D = layer.node
		if layer.pace == 0.0:
			var fit := maxf(view.x / 1600.0, view.y / 900.0) * 1.02
			sprite.scale = Vector2.ONE * fit
			sprite.position = eye - Vector2(800, 450) * fit
			continue
		var pace: float = layer.pace
		sprite.position = Vector2((eye.x - middle.x) * (1.0 - pace) - 400.0, eye.y - (eye.y - middle.y) * pace * 0.5 + layer.at.y)
	if _petals != null:
		_petals.position = eye + Vector2(120, -view.y * 0.5 - 50)

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		if extent() != _drawn:
			_rebuild()
		return
	_clock += delta
	var camera := get_viewport().get_camera_2d()
	var eye := to_local(camera.get_screen_center_position()) if camera != null else _drawn * 0.5
	_follow(eye, get_viewport_rect().size / (camera.zoom if camera != null else Vector2.ONE))
	_flies.queue_redraw()
	_star -= delta
	if _star < 0.1:
		_comet.position = eye
		_comet.queue_redraw()
	if _star < -0.9:
		_star = 9.0 + 8.0 * absf(sin(_clock * 12.9))

func _draw() -> void:
	draw_rect(Rect2(Vector2(-400, -400), extent() + Vector2(800, 800)), Color(0.11, 0.07, 0.19))

## Now and then a star falls.
func _draw_star() -> void:
	if _star >= 0.0 or _star < -0.9:
		return
	var run := -_star / 0.9
	var head := Vector2(-360.0 + 430.0 * run, -300.0 + 150.0 * run)
	for i in 8:
		var back := float(i) / 8.0
		_comet.draw_line(head - Vector2(92, 32) * back, head - Vector2(92, 32) * (back + 0.13), Color(0.95, 0.88, 1.0, sin(PI * run) * (1.0 - back) * 0.8), 2.2 * (1.0 - back) + 0.4, true)

func _draw_flies() -> void:
	for i in fireflies:
		var seed_ := float(i) * 7.31
		var home := Vector2(fposmod(seed_ * 397.0, _drawn.x), fposmod(seed_ * 211.0, _drawn.y))
		var at := home + Vector2(sin(_clock * 0.31 + seed_) * 90.0, sin(_clock * 0.47 + seed_ * 2.0) * 46.0)
		var glow := 0.25 + 0.75 * pow(0.5 + 0.5 * sin(_clock * 1.3 + seed_ * 3.0), 2.0)
		_flies.draw_texture_rect(GLOW, Rect2(at - Vector2(13, 13), Vector2(26, 26)), false, Color(1.0, 0.86, 0.58, glow * 0.7))
		_flies.draw_circle(at, 1.5, Color(1.0, 0.95, 0.8, glow))
