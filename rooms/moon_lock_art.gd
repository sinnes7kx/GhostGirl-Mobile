extends Node2D
const FITTINGS := preload("res://art/fittings.gd")
const PROP_PAINT := preload("res://art/biome_prop_paint.gd")
## The physical galleries are separate nodes; this layer draws their textures,
## the two spell seals, lift rails and the independently moving gate.
const ART := "res://art/weighed_door/"
const WING := "res://art/clockwork_nave/"
var room: Node2D
var gate: Gate
var ring: HookRing
var bars: Sprite2D
var ring_art: Sprite2D
var _age := 0.0
func _ready() -> void:
	room = get_parent()
	gate = room.get_node("Gate") as Gate
	ring = room.get_node("Ring") as HookRing
	gate.self_modulate.a = 0.0
	ring.self_modulate.a = 0.0
	ring_art = _sprite(ring, HookRing.art_path("ring"), Vector2(-21,-22), Vector2(42,44))
	ring.turn_sprite(ring_art)
	bars = _sprite(gate, ART + "gate_bars.png", Vector2(-56,-gate.height), Vector2(112,gate.height))
	PROP_PAINT.apply_sprite(bars,"gate",gate.prop_biome,gate.height)
	bars.region_enabled = true
	bars.region_rect = Rect2(Vector2.ZERO, bars.texture.get_size())
	_sprite(gate, ART + "gate_header.png", Vector2(-64,-gate.height-5), Vector2(128,13.6))
func _sprite(parent: Node2D, path: String, p: Vector2, dimensions: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path) as Texture2D
	s.centered = false
	s.position = p
	s.scale = dimensions / s.texture.get_size()
	parent.add_child(s)
	return s
func _process(delta: float) -> void:
	_age += delta
	var tex_size := bars.texture.get_size()
	var progress := clampf(gate._lift / maxf(gate.height-20.0,1.0),0.0,1.0)
	var cut := minf(progress*tex_size.y,tex_size.y-1.0)
	bars.region_rect = Rect2(0,cut,tex_size.x,tex_size.y-cut)
	bars.visible = progress < 0.999
	ring_art.modulate = Color(1.35,1.2,1.4) if ring.highlighted else Color.WHITE
	queue_redraw()
func _draw() -> void:
	if not is_instance_valid(room):
		return
	var lit := bool(room.get("lower_powered"))
	var upper := bool(room.get("upper_powered"))
	for x in [770.0, 1070.0]:
		FITTINGS.bar(self,Vector2(x,360),610.0,9.0,Color(1.1,0.98,0.9))
	_seal(room.get_node("LowerSigil").position, lit)
	_seal(room.get_node("UpperSigil").position, upper)
	if lit:
		draw_line(Vector2(650, 914), Vector2(845,914), Color(0.8,0.65,1.0,0.36), 2, true)
func _seal(p: Vector2, lit: bool) -> void:
	var ink := Color("dcd0ff") if lit else Color("a493b5")
	FITTINGS.seal(self,p,24.0,ink,0.85 if lit else 0.0)
