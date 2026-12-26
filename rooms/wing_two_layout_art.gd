@tool
extends Node2D
const PROP_PAINT := preload("res://art/biome_prop_paint.gd")
## Painted archive, provisional observatory. Geometry remains independent.
@export var stone_coping := false
const MASONRY := preload("res://art/reflections/masonry.png")
const CARVED := preload("res://art/reflections/carved_stone.png")
const STONE := preload("res://art/clockwork_nave/moon_gallery.png")
const CRATE := preload("res://art/weighed_door/crate.png")
const PLATE := preload("res://art/weighed_door/plate.png")
var _ring_texture: Texture2D
var room: Node2D
var gravity_room := false
var floors: Array[Node2D] = []
var age := 0.0
const BARS := preload("res://art/weighed_door/gate_bars.png")
const HEADER := preload("res://art/weighed_door/gate_header.png")
const DOOR := preload("res://art/clockwork_nave/clock_doorway.png")
var gate: Gate
var bars: Sprite2D
func _ready() -> void:
	if stone_coping:
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	room = get_parent() as Node2D
	_ring_texture = load(HookRing.art_path("ring")) as Texture2D
	gravity_room = room.has_node("Crate")
	_refresh_floors()
	if Engine.is_editor_hint():
		queue_redraw()
		return
	gate = room.get_node("Gate") as Gate
	gate.self_modulate.a = 0.0
	var door := Sprite2D.new()
	door.texture = DOOR
	door.centered = false
	door.position = gate.position + Vector2(-48,-272)
	door.scale = Vector2.ONE*96.0/DOOR.get_width()
	add_child(door)
	bars = Sprite2D.new()
	bars.texture = BARS
	bars.centered = false
	bars.position = Vector2(-39,-gate.height)
	bars.scale = Vector2(78,gate.height)/BARS.get_size()
	bars.region_enabled = true
	bars.region_rect = Rect2(Vector2.ZERO,BARS.get_size())
	gate.add_child(bars)
	PROP_PAINT.apply_sprite(bars,"gate",gate.prop_biome,gate.height)
	var header := Sprite2D.new()
	header.texture = HEADER
	header.centered = false
	header.position = Vector2(-48,-gate.height-8)
	header.scale = Vector2.ONE*96.0/HEADER.get_width()
	gate.add_child(header)
	if gravity_room:
		room.get_node("Crate").self_modulate.a = 0.0
		room.get_node("Plate").self_modulate.a = 0.0
	else:
		room.get_node("Ring").self_modulate.a = 0.0
func _refresh_floors() -> void:
	floors.clear()
	if not is_instance_valid(room):
		return
	for child in room.get_children():
		if child.is_in_group("wing2_floor") and not String(child.name).begins_with("Wall"):
			floors.append(child)

func _process(delta: float) -> void:
	age += delta
	if Engine.is_editor_hint():
		if age >= 0.25:
			age = 0.0
			_refresh_floors()
			queue_redraw()
		return
	var sz := bars.texture.get_size()
	var progress := clampf(gate._lift / maxf(gate.height-20.0,1.0),0.0,1.0)
	var cut := minf(progress*sz.y,sz.y-1.0)
	bars.region_rect = Rect2(0,cut,sz.x,sz.y-cut)
	bars.visible = progress < 0.999
	queue_redraw()
func _seal(pos: Vector2, lit: bool) -> void:
	var ink := Color("e8d1ff") if lit else Color("aa9bbb")
	if lit:
		draw_circle(pos,35,Color(0.7,0.5,1.0,0.12))
	draw_circle(pos,23,Color("32283f"))
	draw_arc(pos,23,0,TAU,48,Color("ba9b71"),2,true)
	draw_arc(pos,13,PI*0.4,PI*1.7,32,ink,3,true)
## The painted gallery at its own proportions: shallow floors crop its arches,
## deep ones repeat them in shadow.
func _gallery(at: Vector2, dimensions: Vector2) -> void:
	const PX := 0.575
	var y := 0.0
	var row := 0
	while y < dimensions.y-0.5:
		var top := 0.0 if row == 0 else 86.0
		var tall := minf((STONE.get_height()-top)*PX,dimensions.y-y)
		var tint := Color.WHITE if row == 0 else Color(0.57,0.54,0.65).darkened(minf(0.16*float(row-1),0.64))
		var x := 0.0
		while x < dimensions.x-0.5:
			var w := minf(STONE.get_width()*PX,dimensions.x-x)
			draw_texture_rect_region(STONE,Rect2(at+Vector2(x,y),Vector2(w,tall)),Rect2(0,top,w/PX,tall/PX),tint)
			x += STONE.get_width()*PX
		y += (STONE.get_height()-top)*PX
		row += 1
func _draw() -> void:
	if not is_instance_valid(room):
		return
	# Non-gravity rooms show the room's painted fallback hall and its
	# clockwork set-pieces behind these floors (see Room._draw).
	for floor_node in floors:
		if not is_instance_valid(floor_node):
			continue
		var dimensions: Vector2 = floor_node.get("size")
		var p := floor_node.position
		if stone_coping:
			# Continuous textured stone at the actual collider top, not tiles
			# baked into the background or a stretched checkerboard cap.
			draw_texture_rect(MASONRY,Rect2(p,dimensions),true,Color(0.62,0.55,0.66))
			var cap := minf(22.0,dimensions.y)
			draw_texture_rect(CARVED,Rect2(p,Vector2(dimensions.x,cap)),true,Color(0.87,0.78,0.83))
			draw_line(p,p+Vector2(dimensions.x,0),Color("c9b9c9"),2.0,true)
			continue
		draw_rect(Rect2(p,dimensions),Color("37303f"))
		_gallery(p,dimensions)
		draw_line(p,p+Vector2(dimensions.x,0),Color("c3b5bc"),2,true)
	if Engine.is_editor_hint():
		return
	if gravity_room:
		for x in [25.0,175.0]:
			draw_line(Vector2(x,390),Vector2(x,850),Color("a18a69"),3,true)
		var cargo: Crate = room.get_node("Crate")
		var plate: PressurePlate = room.get_node("Plate")
		var weight := PROP_PAINT.installed("weight",cargo.prop_biome)
		var pad := PROP_PAINT.installed("plate",plate.prop_biome)
		var weight_rect := PROP_PAINT.weight_rect(weight,44.0) if weight!=null else Rect2(-22,-22,44,44)
		var pad_rect := PROP_PAINT.plate_rect(pad,plate.width) if pad!=null else Rect2(-105,-12,210,18)
		weight_rect.position += cargo.position
		pad_rect.position += plate.position
		draw_texture_rect(weight if weight!=null else CRATE,weight_rect,false,Color(1.2,1.1,1.25) if cargo.highlighted else Color.WHITE)
		draw_texture_rect(pad if pad!=null else PLATE,pad_rect,false,Color(1.4,1.2,0.8) if room.get("receiver_latched") else Color.WHITE)
		# Vertical guide marks convey the drop shaft, not a fake trajectory.
		for y in range(410,800,55):
			draw_line(Vector2(710,y),Vector2(710,y+15),Color(0.82,0.71,0.55,0.45),2,true)
	else:
		for rail in [Vector3(150,620,1080),Vector3(1450,160,620)]:
			for x in [rail.x-150,rail.x+150]:
				draw_line(Vector2(x,rail.y),Vector2(x,rail.z),Color("8c7358"),4,true)
		_seal(room.get_node("LowerSeal").position,bool(room.get("entry_powered")))
		_seal(room.get_node("UpperSeal").position,int(room.get("stage")) >= 6)
		var ring: HookRing = room.get_node("Ring")
		draw_line(Vector2(870,190),Vector2(1400,190),Color("745e4c"),8,true)
		for x in [910.0,1290.0,1370.0]:
			draw_circle(Vector2(x,190),8,Color("c3a77c"))
		if _ring_texture!=null:
			draw_texture_rect(_ring_texture,Rect2(ring.position-Vector2(21,22),Vector2(42,44)),false,Color(1.5,1.3,1.5) if ring.highlighted else Color.WHITE)
		var stage: int = room.get("stage")
		_seal(room.get_node("WestSeal").position,stage >= 1)
		_seal(room.get_node("EastSeal").position,stage >= 4)
