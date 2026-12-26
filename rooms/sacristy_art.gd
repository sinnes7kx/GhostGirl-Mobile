extends Node2D
## Textured props remain children of their physical bodies; all collision stays independent.
const ART := "res://art/weighed_door/"
const CHAIN := preload("res://art/weighed_door/chain.png")
const WING := "res://art/clockwork_nave/"
var _gate: Gate
var _bars: Sprite2D
var _room: Node2D
var _bridge: PhaseBlock
var _shelf: PhaseBlock
var _tiles: Array[Sprite2D] = []
var _plates := {}

func _ready() -> void:
	_room = get_parent() as Node2D
	_gate = _room.get_node("Gate") as Gate
	_bridge = _room.get_node("DarkBridge") as PhaseBlock
	_shelf = _room.get_node("PaleShelf") as PhaseBlock
	_gate.self_modulate.a = 0.0
	_bars = _sprite(_gate, ART + "gate_bars.png", Vector2(-56,-_gate.height), Vector2(112,_gate.height))
	_bars.region_enabled = true
	_bars.region_rect = Rect2(Vector2.ZERO, _bars.texture.get_size())
	_sprite(_gate, ART + "gate_header.png", Vector2(-64,-_gate.height-5), Vector2(128,12), 1)
	for plate_name in ["Plate", "FarPlate"]:
		var plate := _room.get_node(plate_name) as PressurePlate
		plate.self_modulate.a = 0.0
		_plates[plate] = _sprite(plate, ART + "plate.png", Vector2(-42,-14), Vector2(84,21))
	_sprite(_room.get_node("HeavyBlock") as Node2D, WING + "sacristy_stone.png", Vector2(-35,-70), Vector2(70,70), 1)
	# The painted checker floor itself is the bridge: six slices of the hall.
	for i in 6:
		_tiles.append(_sprite(_bridge, WING + "tile_%d.png" % i, Vector2(i * 50, -84), Vector2(50,128)))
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
	for i in _tiles.size():
		# A ripple across the checkerboard; collision changes all at once.
		var here := clampf(_bridge._here * 1.6 - float(i) * 0.12, 0.0, 1.0)
		_tiles[i].modulate = Color(0.80, 0.74, 1.0, here)
		_tiles[i].position.y = -84.0 + (1.0 - here) * 16.0
	for plate: PressurePlate in _plates:
		var art: Sprite2D = _plates[plate]
		art.position.y = -10.0 if plate.pressed else -14.0
		art.modulate = Color(1.25,1.12,0.9) if plate.pressed else Color.WHITE

## Painted chains carry the pale shelf, whether or not it is there today.
func _draw() -> void:
	var link := CHAIN.get_size() * (12.0 / CHAIN.get_width())
	for side in [12.0, _shelf.size.x - 12.0]:
		var y := _shelf.position.y - link.y
		while y > -link.y:
			draw_texture_rect(CHAIN, Rect2(Vector2(_shelf.position.x + side - 6.0, y), link), false, Color(0.86,0.82,0.95))
			y -= link.y
