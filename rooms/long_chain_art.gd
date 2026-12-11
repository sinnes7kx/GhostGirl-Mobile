extends Node2D
const PROP_PAINT := preload("res://art/biome_prop_paint.gd")
## Presentation only: floors, rings, gate and receiver follow the existing puzzle bodies.
const ART := "res://art/weighed_door/"
const WING := "res://art/clockwork_nave/"
const STONE := preload("res://art/clockwork_nave/moon_gallery.png")
var room: Node2D
var gate: Gate
var bars: Sprite2D
var plate_art: Sprite2D
var cargo_art: Sprite2D
var lower_art: Sprite2D
var upper_art: Sprite2D
var age := 0.0

func _ready() -> void:
	room = get_parent() as Node2D
	gate = room.get_node("Gate") as Gate
	var lower := room.get_node("LowerRing") as HookRing
	var upper := room.get_node("UpperRing") as HookRing
	var plate := room.get_node("Plate") as Node2D
	var cargo := room.get_node("Crate") as Crate
	for item in [gate,lower,upper,plate,cargo]:
		item.self_modulate.a = 0.0
	for key in ["LowerWest", "LowerEast", "LowerEastDockCatch", "UpperWest", "UpperEast"]:
		var floor_node := room.get_node(key) as Node2D
		var dimensions: Vector2 = floor_node.get("size")
		for x in range(0,int(dimensions.x),115):
			var w := minf(115.0,dimensions.x-x)
			var s := Sprite2D.new()
			s.texture = STONE
			s.centered = false
			s.position = Vector2(x,0)
			s.region_enabled = true
			s.region_rect = Rect2(0,0,STONE.get_width()*w/115.0,STONE.get_height())
			s.scale = Vector2(115.0/STONE.get_width(),minf(dimensions.y,150.0)/STONE.get_height())
			floor_node.add_child(s)
		if dimensions.y > 150.0:
			for x in range(0,int(dimensions.x),115):
				var w := minf(115.0,dimensions.x-x)
				var stone_base := Sprite2D.new()
				stone_base.texture = STONE
				stone_base.centered = false
				stone_base.position = Vector2(x,150)
				stone_base.region_enabled = true
				stone_base.region_rect = Rect2(0,86,STONE.get_width()*w/115.0,94)
				stone_base.scale = Vector2(115.0/STONE.get_width(),(dimensions.y-150.0)/94.0)
				stone_base.modulate = Color(0.57,0.54,0.65)
				floor_node.add_child(stone_base)
	lower_art = _ring(lower)
	upper_art = _ring(upper)
	cargo_art = _sprite(cargo,ART+"crate.png",Vector2(-22,-22),Vector2(44,44),1)
	plate_art = _sprite(plate,ART+"plate.png",Vector2(-90,-12),Vector2(180,18))
	# The doorway is scenery, the narrow gate collision stays unchanged.
	_sprite(self,WING+"clock_doorway.png",Vector2(130,160),Vector2(120,230),-1)
	bars = _sprite(gate,ART+"gate_bars.png",Vector2(-39,-gate.height),Vector2(78,gate.height),1)
	PROP_PAINT.apply_sprite(cargo_art,"weight",cargo.prop_biome,44.0)
	PROP_PAINT.apply_sprite(plate_art,"plate",str(plate.get("prop_biome")),float(plate.get("width")))
	PROP_PAINT.apply_sprite(bars,"gate",gate.prop_biome,gate.height)
	bars.region_enabled = true
	bars.region_rect = Rect2(Vector2.ZERO,bars.texture.get_size())
	_sprite(gate,ART+"gate_header.png",Vector2(-48,-gate.height-8),Vector2(96,15),2)
	_process(0.0)

func _sprite(parent: Node2D,path: String,p: Vector2,dimensions: Vector2,layer: int = 0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path) as Texture2D
	s.centered = false
	s.position = p
	s.scale = dimensions / s.texture.get_size()
	s.z_index = layer
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	parent.add_child(s)
	return s

func _ring(ring: HookRing) -> Sprite2D:
	for y in range(-int(ring.chain_length),-20,46):
		_sprite(ring,HookRing.art_path("chain"),Vector2(-5,y),Vector2(10,48))
	return _sprite(ring,HookRing.art_path("ring"),Vector2(-21,-22),Vector2(42,44),1)

func _process(delta: float) -> void:
	age += delta
	var tex_size := bars.texture.get_size()
	var progress := clampf(gate._lift / maxf(gate.height-20.0,1.0),0.0,1.0)
	var cut := minf(progress*tex_size.y,tex_size.y-1.0)
	bars.region_rect = Rect2(0,cut,tex_size.x,tex_size.y-cut)
	bars.visible = progress < 0.999
	var low: HookRing = room.get_node("LowerRing")
	var high: HookRing = room.get_node("UpperRing")
	lower_art.modulate = Color(1.45,1.26,1.40) if low.highlighted else Color.WHITE
	upper_art.modulate = Color(1.4,1.25,1.75) if high.highlighted else Color(0.92,0.82,1.25)
	cargo_art.modulate = Color(1.25,1.12,1.36) if room.get_node("Crate").highlighted else Color.WHITE
	plate_art.modulate = Color(1.40,1.2,0.82) if room.get("counterweight_ready") else Color.WHITE
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(room):
		return
	var powered := bool(room.get_node("MoonLift").powered)
	var lit := bool(room.get("upper_revealed"))
	for x in [1385.0,1535.0]:
		draw_line(Vector2(x,345),Vector2(x,850),Color("3a3038"),8,true)
		draw_line(Vector2(x,345),Vector2(x,850),Color("9b7e5d"),3,true)
		for y in range(350,850,33):
			draw_circle(Vector2(x,y),2.1,Color("c7a87c"))
	if powered:
		draw_polyline(PackedVector2Array([Vector2(1240,839),Vector2(1385,839),Vector2(1385,350)]),Color(0.84,0.70,0.46,0.50),2,true)
	var seal: Vector2 = room.get_node("MoonSeal").position
	var ink := Color("e4d7ff") if lit else Color("aa9bbb")
	if lit:
		for i in range(4,0,-1):
			draw_circle(seal,26+i*10,Color(0.65,0.50,1.0,0.045))
	draw_circle(seal,24,Color("30283d"))
	draw_arc(seal,24,0,TAU,48,Color("c3a880"),2,true)
	draw_arc(seal,19,0,TAU,48,ink,1.3,true)
	draw_arc(seal,12,PI*0.42,PI*1.72,32,ink,3,true)
	for i in 4:
		var a := TAU*float(i)/4 + PI/4
		draw_circle(seal+Vector2(cos(a),sin(a))*29,2.1,ink)
	for key in ["LowerRing","UpperRing"]:
		var ring: HookRing = room.get_node(key)
		if not ring.visible or not ring.highlighted:
			continue
		var pulse := sin(age*4.0)*3.0
		draw_arc(ring.position,29+pulse,0,TAU,48,Color(0.91,0.77,1.0,0.68),1.6,true)
	# Small drifting motes, kept behind the actors and controls.
	for i in 34:
		var x := fposmod(float(i)*137.3+age*7.0,1600.0)
		var y := fposmod(float(i)*239.7-age*5.0,1080.0)
		var alpha := 0.11+0.07*sin(age*1.4+i)
		draw_circle(Vector2(x,y),1.1+float(i%3)*0.45,Color(0.86,0.81,0.99,alpha))
