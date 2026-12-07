extends Node2D
const PROP_PAINT := preload("res://art/biome_prop_paint.gd")
## The physical galleries are separate nodes; this layer draws their textures,
## the two spell seals, lift rails and the independently moving gate.
const ART := "res://art/weighed_door/"
const WING := "res://art/clockwork_nave/"
const STONE := preload("res://art/clockwork_nave/moon_gallery.png")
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
	for key in ["StartGallery", "ReservoirFloor", "UpperGallery", "ExitGallery"]:
		var floor_node := room.get_node(key) as Node2D
		var dimensions: Vector2 = floor_node.get("size")
		for x in range(0, int(dimensions.x), 100):
			var w := minf(100.0, dimensions.x - x)
			var s := Sprite2D.new()
			s.texture = STONE
			s.centered = false
			s.position = Vector2(x, 0)
			s.scale = Vector2(w, minf(dimensions.y, 100.0)) / STONE.get_size()
			floor_node.add_child(s)
	for y in range(-int(ring.chain_length), -20, 46):
		_sprite(ring, HookRing.art_path("chain"), Vector2(-5,y), Vector2(10,48))
	ring_art = _sprite(ring, HookRing.art_path("ring"), Vector2(-21,-22), Vector2(42,44))
	bars = _sprite(gate, ART + "gate_bars.png", Vector2(-56,-gate.height), Vector2(112,gate.height))
	PROP_PAINT.apply_sprite(bars,"gate",gate.prop_biome,gate.height)
	bars.region_enabled = true
	bars.region_rect = Rect2(Vector2.ZERO, bars.texture.get_size())
	_sprite(gate, ART + "gate_header.png", Vector2(-64,-gate.height-5), Vector2(128,12))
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
	for x in [845.0, 995.0]:
		draw_line(Vector2(x,360), Vector2(x,970), Color("413443"), 7, true)
		draw_line(Vector2(x,360), Vector2(x,970), Color("9a806f"), 2, true)
		for y in range(370,970,38):
			draw_circle(Vector2(x,y), 2, Color("c4ac88"))
	_seal(room.get_node("LowerSigil").position, lit)
	_seal(room.get_node("UpperSigil").position, upper)
	if lit:
		draw_line(Vector2(650, 914), Vector2(845,914), Color(0.8,0.65,1.0,0.36), 2, true)
func _seal(p: Vector2, lit: bool) -> void:
	var ink := Color("dcd0ff") if lit else Color("a493b5")
	if lit:
		for i in range(4,0,-1):
			draw_circle(p, 26 + 9 * i, Color(0.74,0.62,1.0,0.035), true, -1.0,true)
	draw_circle(p, 24, Color("30293c"), true, -1.0,true)
	draw_arc(p,24,0,TAU,48,Color("c3a880"),2,true)
	draw_arc(p,19,0,TAU,48,ink,1.5,true)
	draw_arc(p,12,PI*0.42,PI*1.72,32,ink,3,true)
	for i in 4:
		var angle := TAU*float(i)/4 + PI/4
		var offset := Vector2(cos(angle),sin(angle))*29
		draw_circle(p+offset,2.4,ink)
