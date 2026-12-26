extends Node2D
## Moon, gem, ledges and gate of the conservatory. Pictures and light only.
const LIGHT := preload("res://effects/interaction_light.gd")
const PROP_PAINT := preload("res://art/biome_prop_paint.gd")
const GEM := preload("res://art/moon_lock/moon_gem.png")
const LEDGE := preload("res://art/clockwork_nave/moon_gallery.png")
const ART := "res://art/weighed_door/"
const MOON := Vector2(274, 210)
var gate: Gate
var bars: Sprite2D
var _room: Node2D
var _gem := Vector2.ZERO
var _moon: Sprite2D
var _clock := 0.0
var _call := 1.0                   ## moonlight on its way up from the gem
var _tide := false

func _ready() -> void:
	_room = get_parent()
	gate = _room.get_node("Gate") as Gate
	gate.self_modulate.a = 0.0
	_gem = _room.get_node("MoonGem").position
	_moon = $Moon
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bars = _sprite(gate, ART + "gate_bars.png", Vector2(-56, -gate.height), 112.0)
	PROP_PAINT.apply_sprite(bars, "gate", gate.prop_biome, gate.height)
	bars.region_enabled = true
	bars.region_rect = Rect2(Vector2.ZERO, bars.texture.get_size())
	_sprite(gate, ART + "gate_header.png", Vector2(-64, -gate.height - 5), 128.0)

func _sprite(parent: Node2D, path: String, at: Vector2, breadth: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path) as Texture2D
	s.centered = false
	s.position = at
	s.scale = Vector2.ONE * breadth / s.texture.get_width()
	parent.add_child(s)
	return s

func _process(delta: float) -> void:
	_clock += delta
	var tex_size := bars.texture.get_size()
	var progress := clampf(gate._lift / maxf(gate.height - 20.0, 1.0), 0.0, 1.0)
	var cut := minf(progress * tex_size.y, tex_size.y - 1.0)
	bars.region_rect = Rect2(0, cut, tex_size.x, tex_size.y - cut)
	bars.visible = progress < 0.999
	if bool(_room.get("tide_high")) != _tide:
		_tide = not _tide
		_call = 0.0
	_call = minf(1.0, _call + delta / 1.1)
	(_moon.material as ShaderMaterial).set_shader_parameter("phase", lerpf(0.07, 1.0, float(_room.call("moon_phase"))))
	queue_redraw()

func _draw() -> void:
	var phase := float(_room.call("moon_phase"))
	LIGHT.halo(self, MOON, Vector2(560, 560), Color("cdbcff"), 0.10 + 0.34 * phase)
	var breath := 0.75 + 0.25 * sin(_clock * 2.2)
	LIGHT.halo(self, _gem, Vector2(150, 150), Color("c9b0ff"), 0.42 * breath + 0.5 * (1.0 - _call))
	draw_texture_rect(GEM, Rect2(_gem - Vector2(43, 30), Vector2(86, 86.0 * GEM.get_height() / GEM.get_width())), false)
	# A thread of motes between the gem and the moon, brighter when it has just been struck.
	for i in 14:
		var u := fposmod(float(i) / 14.0 + _clock * 0.05, 1.0)
		var at := _gem.lerp(MOON, u) + Vector2(sin(u * PI) * -34.0, 0)
		var flash := clampf(1.0 - absf(u - _call) * 5.0, 0.0, 1.0) if _call < 1.0 else 0.0
		LIGHT.halo(self, at, Vector2.ONE * (10.0 + 26.0 * flash), Color("e6dcff"), (0.20 + 0.75 * flash) * sin(u * PI))
	for ledge in _room.get_node("Ledges").get_children():
		var shape := ledge.get_node("CollisionShape2D") as CollisionShape2D
		var wide := (shape.shape as RectangleShape2D).size.x
		var at: Vector2 = ledge.position + Vector2(-wide * 0.5, -4)
		draw_texture_rect_region(LEDGE, Rect2(at, Vector2(wide, wide * 0.34)), Rect2(0, 18, 200, 68), Color(0.92, 0.88, 1.0))
