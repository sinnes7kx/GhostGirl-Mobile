extends Node2D
## Textured props remain children of their physical bodies; all collision stays independent.
const ART := "res://art/weighed_door/"
const WING := "res://art/clockwork_nave/"
var _gate: Gate
var _ring: HookRing
var _bars: Sprite2D
var _ring_art: Sprite2D
var _plate_art: Sprite2D
var _room: Node2D
var _plate: PressurePlate

func _ready() -> void:
	_room = get_parent() as Node2D
	_gate = _room.get_node("Gate") as Gate
	_ring = _room.get_node("Ring") as HookRing
	_plate = _room.get_node("Plate") as PressurePlate
	var stone := _room.get_node("HeavyBlock") as Node2D
	for n in [_gate, _ring, _plate]:
		n.self_modulate.a = 0.0
	for y in range(-int(_ring.chain_length), -20, 46):
		_sprite(_ring, HookRing.art_path("chain"), Vector2(-5, y), Vector2(10,48))
	_ring_art = _sprite(_ring, HookRing.art_path("ring"), Vector2(-21,-22), Vector2(42,44))
	_bars = _sprite(_gate, ART + "gate_bars.png", Vector2(-56,-_gate.height), Vector2(112,_gate.height))
	_bars.region_enabled = true
	_bars.region_rect = Rect2(Vector2.ZERO, _bars.texture.get_size())
	_sprite(_gate, ART + "gate_header.png", Vector2(-64,-_gate.height-5), Vector2(128,12), 1)
	_plate_art = _sprite(_plate, ART + "plate.png", Vector2(-42,-14), Vector2(84,21))
	_sprite(stone, WING + "sacristy_stone.png", Vector2(-35,-70), Vector2(70,70), 1)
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
	_ring_art.modulate = Color(1.35,1.2,1.4) if _ring.highlighted else Color.WHITE
	var latched := bool(_room.get("mechanism_latched"))
	_plate_art.position.y = -10.0 if latched else -14.0
	_plate_art.modulate = Color(1.25,1.12,0.9) if latched else Color.WHITE
