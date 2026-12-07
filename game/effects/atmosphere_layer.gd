extends CanvasLayer
## Lightweight 2D approximation of volumetric moonlight and drifting mist.
## No screen-texture sampling, physics, or character changes.
@export var light_world_positions: PackedVector2Array = PackedVector2Array([Vector2(280, 120)])
@export_range(0.0, 1.0) var ray_intensity := 0.32
@export_range(0.02, 0.4) var ray_spread := 0.15
@export_range(0.0, 0.4) var smoke_opacity := 0.16
@export var fog_floor := 620.0
## World-space mist vents. X/Y = source, Z = direction (-1/+1).
@export var mist_sources: Array[Vector3] = []
@export_range(0.0,0.3) var seep_opacity := 0.16
@export var smoke_tint := Color(0.62, 0.62, 0.72, 1.0)
@export var ray_tint := Color(0.78, 0.72, 0.94, 1.0)
@export var enabled := true
@export var ambient_profile := ""
@export var ambient_bounds := Rect2()
const AMBIENT := preload("res://effects/room_ambient.gd")
var _ambient: Node2D

const RAYS := preload("res://effects/volumetric_godrays.gdshader")
const SMOKE := preload("res://effects/atmospheric_smoke.gdshader")
var _rays: ShaderMaterial
var _smoke: ShaderMaterial
var _noise: NoiseTexture2D

func _ready() -> void:
	layer = 1
	follow_viewport_enabled = false
	_noise = NoiseTexture2D.new()
	_noise.width = 256
	_noise.height = 256
	_noise.seamless = true
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	_noise.noise = noise
	_smoke = _overlay(SMOKE)
	_smoke.set_shader_parameter("opacity", smoke_opacity)
	_smoke.set_shader_parameter("smoke_tint", smoke_tint)
	_smoke.set_shader_parameter("fog_floor", fog_floor)
	_smoke.set_shader_parameter("seep_opacity", seep_opacity)
	for i in 3:
		var source := Vector4.ZERO
		if i<mist_sources.size():
			var vent := mist_sources[i]
			source = Vector4(vent.x,vent.y,signf(vent.z),1.0)
		_smoke.set_shader_parameter("seep_%d" % (i+1),source)
	_rays = _overlay(RAYS)
	_rays.set_shader_parameter("intensity", ray_intensity)
	_rays.set_shader_parameter("spread", ray_spread)
	_rays.set_shader_parameter("ray_tint", ray_tint)
	if not ambient_profile.is_empty():
		var region := ambient_bounds
		if not region.has_area() and get_parent() is Room:
			region = Rect2((get_parent() as Room).bounds)
		if region.has_area():
			_ambient = AMBIENT.new()
			_ambient.name = "RoomAmbient"
			get_child(1).add_child(_ambient)
			_ambient.configure(ambient_profile,region,self)
	visible = enabled
	visibility_changed.connect(_sync_visibility)
	_sync_visibility()
	_process(0.0)

func _sync_visibility() -> void:
	set_process(enabled and visible)

func _overlay(shader: Shader) -> ShaderMaterial:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("noise_tex", _noise)
	rect.material = mat
	add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return mat

func _process(_delta: float) -> void:
	if not is_instance_valid(_rays):
		return
	var vp := get_viewport()
	var size := vp.get_visible_rect().size
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var canvas := vp.get_canvas_transform()
	var sources := Array(light_world_positions)
	if sources.size()>3:
		var center := canvas.affine_inverse()*(size*0.5)
		sources.sort_custom(func(a: Vector2,b: Vector2) -> bool: return a.distance_squared_to(center)<b.distance_squared_to(center))
	for i in 3:
		var uv := Vector2(-10.0, -10.0)
		if i < sources.size():
			uv = (canvas * (sources[i] as Vector2)) / size
		_rays.set_shader_parameter("light_pos_%d" % (i + 1), uv)
	var inverse := canvas.affine_inverse()
	var origin := inverse * Vector2.ZERO
	_smoke.set_shader_parameter("world_origin", origin)
	var extent := inverse*size-origin
	_smoke.set_shader_parameter("world_extent",extent)
	_rays.set_shader_parameter("world_origin",origin)
	_rays.set_shader_parameter("world_extent",extent)
