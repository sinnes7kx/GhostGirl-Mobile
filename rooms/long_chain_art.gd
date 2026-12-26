extends Node2D
## The chain itself, wheels, bell, claw and gate. Pictures and light only; all lengths come from the room.
const LIGHT := preload("res://effects/interaction_light.gd")
const PROP_PAINT := preload("res://art/biome_prop_paint.gd")
const LEDGE := preload("res://art/clockwork_nave/moon_gallery.png")
const LINKS := preload("res://art/weighed_door/chain.png")
const SHEAVE := preload("res://art/long_chain/sheave.png")
const CLAW := preload("res://art/long_chain/claw.png")
const BELL := preload("res://art/long_chain/bell.png")
const MOUTH := preload("res://art/long_chain/bell_mouth.png")
const ART := "res://art/weighed_door/"
const BEAM := -62.0                ## the axles of the four wheels
const RADIUS := 39.0
const APART := 11.0                ## the two strands the ring hangs in
const BELL_SCALE := 0.62
const THICK := 12.0
var gate: Gate
var bars: Sprite2D
var _room: Node2D
var _clock := 0.0
var _front: Node2D

func _ready() -> void:
	_room = get_parent()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	gate = _room.get_node("Gate") as Gate
	gate.self_modulate.a = 0.0
	bars = _sprite(gate, ART + "gate_bars.png", Vector2(-56, -gate.height), 112.0)
	PROP_PAINT.apply_sprite(bars, "gate", gate.prop_biome, gate.height)
	bars.region_enabled = true
	bars.region_rect = Rect2(Vector2.ZERO, bars.texture.get_size())
	_sprite(gate, ART + "gate_header.png", Vector2(-64, -gate.height - 5), 128.0)
	# The metal of the bell hangs in front of the ring, its dark mouth behind.
	_front = Node2D.new()
	_front.z_index = 3
	_front.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_front.draw.connect(_draw_bell)
	add_child(_front)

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
	var cut := minf(clampf(float(_room.call("gate_raised")) / gate.height, 0.0, 1.0) * tex_size.y, tex_size.y - 1.0)
	bars.region_rect = Rect2(0, cut, tex_size.x, tex_size.y - cut)
	bars.visible = cut < tex_size.y - 3.0
	queue_redraw()

func _bell_rect() -> Rect2:
	var ring: Node2D = _room.get_node("Ring")
	return Rect2(ring.position.x - 90.0 * BELL_SCALE, -6.0, 180.0 * BELL_SCALE, 166.0 * BELL_SCALE)

func _draw_bell() -> void:
	_front.draw_texture_rect(BELL, _bell_rect(), false)

## A run of chain from a to b; `run` is how far it has slipped along that way.
func _chain(a: Vector2, b: Vector2, run: float) -> void:
	var along := b - a
	if along.length() < 1.0:
		return
	var k := LINKS.get_width() / THICK
	draw_set_transform(a, along.angle() - PI * 0.5)
	draw_texture_rect_region(LINKS, Rect2(-THICK * 0.5, 0, THICK, along.length()), Rect2(0, fposmod(-run * k, LINKS.get_height()), LINKS.get_width(), along.length() * k), Color(0.88, 0.84, 0.94))
	draw_set_transform(Vector2.ZERO)

func _wheel(at: Vector2, turned: float) -> void:
	draw_set_transform(at, turned)
	draw_texture_rect(SHEAVE, Rect2(-41, -41, 82, 82), false, Color(0.90, 0.86, 0.94))
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var paid: Dictionary = _room.get("paid")
	var pan: Node2D = _room.get_node("Pan")
	var ring: Node2D = _room.get_node("Ring")
	var link: Node2D = _room.get_node("ChainLink")
	var claw: Vector2 = _room.get_node("Claw").position
	var bight: float = _room.get("bight")
	var down: float = paid["pan"]
	var up: float = paid["gate"]
	var pan_run := down + bight
	var x_pan := pan.position.x
	var x_ring := ring.position.x
	var x_gate := gate.position.x
	# Claw and everything of the pan's own end.
	draw_texture_rect(CLAW, Rect2(claw + Vector2(-30, -31), Vector2(60, 95)), false)
	LIGHT.halo(self, claw, Vector2(90, 90), Color("d9b8ff"), 0.16 + 0.10 * sin(_clock * 1.7))
	var yoke := pan.position + Vector2(0, -122)
	for side: float in [-1.0, 1.0]:
		_chain(yoke, pan.position + Vector2(side * 68, 2), 0.0)
	_chain(link.position, yoke, 0.0)
	_chain(Vector2(x_pan, BEAM), link.position, pan_run)
	# Along the beam, over the wheels, through the bell and down to the gate.
	var top := BEAM - RADIUS
	_chain(Vector2(x_pan + RADIUS, top), Vector2(x_ring - APART - RADIUS, top), -pan_run)
	_chain(Vector2(x_ring - APART, BEAM), Vector2(x_ring - APART, ring.position.y - 24), -pan_run)
	_chain(Vector2(x_ring + APART, BEAM), Vector2(x_ring + APART, ring.position.y - 24), up)
	_chain(Vector2(x_ring + APART + RADIUS, top), Vector2(x_gate - RADIUS, top), up)
	_chain(Vector2(x_gate, BEAM), gate.position + Vector2(0, -gate.height), up)
	_wheel(Vector2(x_pan + RADIUS, BEAM), -pan_run / RADIUS)
	_wheel(Vector2(x_ring - APART - RADIUS, BEAM), -pan_run / RADIUS)
	_wheel(Vector2(x_ring + APART + RADIUS, BEAM), up / RADIUS)
	_wheel(Vector2(x_gate - RADIUS, BEAM), up / RADIUS)
	draw_texture_rect(MOUTH, _bell_rect(), false)
	if ring.position.y > 100.0:
		for side: float in [-1.0, 1.0]:              # seen again below the mouth
			_chain(Vector2(x_ring + side * APART, 62), Vector2(x_ring + side * 5.0, ring.position.y - 21), up if side > 0 else -pan_run)
	for ledge in _room.get_node("Ledges").get_children():
		var shape := ledge.get_node("CollisionShape2D") as CollisionShape2D
		var wide := (shape.shape as RectangleShape2D).size.x
		var x := 0.0
		while x < wide - 0.5:                        # always the same size of stone
			var part := minf(92.0, wide - x)
			draw_texture_rect_region(LEDGE, Rect2(ledge.position + Vector2(x - wide * 0.5, -4), Vector2(part, 31)), Rect2(0, 18, part / 0.46, 31.0 / 0.46), Color(0.92, 0.88, 1.0))
			x += part
