extends Node2D
## Painted scenery is independent of the puzzle bodies.
const ART := "res://art/weighed_door/"
const WING := "res://art/clockwork_nave/"
@export var lantern_room := false
var _room: Node2D
var _gate: Gate
var _ring: HookRing
var _cargo: Crate
var _bars: Sprite2D
var _ring_sprite: Sprite2D
var _cargo_sprite: Sprite2D
var _plate_sprite: Sprite2D
var _veil: ShaderMaterial
var _receiver: Node2D

func _ready() -> void:
	_room = get_parent() as Node2D
	_gate = _room.get_node("Gate") as Gate
	_ring = _room.get_node("Ring") as HookRing
	_cargo = _room.get_node("Crate") as Crate
	for n in [_gate, _ring, _cargo]:
		n.self_modulate.a = 0.0
	for y in range(-int(_ring.chain_length), -20, 46):
		_sprite(_ring, HookRing.art_path("chain"), Vector2(-5,y), Vector2(10,48))
	_ring_sprite = _sprite(_ring, HookRing.art_path("ring"), Vector2(-21,-22), Vector2(42,44))
	var height := _gate.height
	_bars = _sprite(_gate, ART + "gate_bars.png", Vector2(-56,-height), Vector2(112,height))
	_bars.region_enabled = true
	_bars.region_rect = Rect2(Vector2.ZERO, _bars.texture.get_size())
	_sprite(_gate, ART + "gate_header.png", Vector2(-64,-height-5), Vector2(128,12), 1)
	if lantern_room:
		_cargo_sprite = _sprite(_cargo, WING + "lantern.png", Vector2(-14,-31), Vector2(28,53), 2)
		_sprite(_cargo, WING + "lantern_glow.png", Vector2(-95,-104), Vector2(190,190), 1)
		_receiver = _room.get_node("Receiver") as Node2D
		_plate_sprite = _sprite(_receiver, ART + "plate.png", Vector2(-50,-10), Vector2(100,16))
		var veil := ColorRect.new()
		veil.size = Vector2(1600,1000)
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		veil.z_index = 5
		var shader := Shader.new()
		shader.code = "shader_type canvas_item; uniform vec2 lamp=vec2(0.0); void fragment(){vec2 p=UV*vec2(1600.0,1000.0); float dark=smoothstep(1000.0,1170.0,p.x)*0.82; float lit=1.0-smoothstep(90.0,330.0,distance(p,lamp)); COLOR=vec4(0.025,0.017,0.04,dark*(1.0-lit));}"
		_veil = ShaderMaterial.new()
		_veil.shader = shader
		veil.material = _veil
		add_child(veil)
	else:
		_cargo_sprite = _sprite(_cargo, ART + "crate.png", Vector2(-22,-22), Vector2(44,44), 1)
		var plate := _room.get_node("Plate") as Node2D
		plate.self_modulate.a = 0.0
		_plate_sprite = _sprite(plate, ART + "plate.png", Vector2(-60,-14), Vector2(120,21))
		for x in range(760,1060,60):
			_sprite(self, ART + "spikes.png", Vector2(x,677), Vector2(60,75), -1)
	_process(0.0)

func _sprite(parent: Node2D, path: String, pos: Vector2, dimensions: Vector2, layer: int = 0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path) as Texture2D
	s.centered = false
	s.position = pos
	s.scale = dimensions / s.texture.get_size()
	s.z_index = layer
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	parent.add_child(s)
	return s

func _process(_delta: float) -> void:
	var tex_size := _bars.texture.get_size()
	var progress := clampf(_gate._lift / maxf(_gate.height-20.0,1.0),0.0,1.0)
	var cut := minf(progress*tex_size.y,tex_size.y-1.0)
	_bars.region_rect = Rect2(0,cut,tex_size.x,tex_size.y-cut)
	_bars.visible = progress < 0.999
	_ring_sprite.modulate = Color(1.35,1.2,1.4) if _ring.highlighted else Color.WHITE
	_cargo_sprite.modulate = Color(1.2,1.1,1.25) if _cargo.highlighted else Color.WHITE
	if lantern_room:
		_veil.set_shader_parameter("lamp", to_local(_cargo.global_position))
		_plate_sprite.modulate = Color(1.35,1.18,0.92) if _gate.is_open else Color(0.7,0.7,0.8)
	else:
		var pressed := bool(_room.get_node("Plate").get("pressed"))
		_plate_sprite.position.y = -10.0 if pressed else -14.0
		_plate_sprite.modulate = Color(1.25,1.12,0.9) if pressed else Color.WHITE
