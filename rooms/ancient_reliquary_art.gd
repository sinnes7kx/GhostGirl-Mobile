extends Node2D
## Original memorial crypt painting with collision-aligned native galleries.
## The previous material architecture is retained as a safe missing-art fallback.
const BASE := "res://art/clockwork_nave/"
const PROP := "res://art/weighed_door/"
const PAINTING_PATH := "res://art/reliquary/memorial_crypt.webp"
const PAINTING_RECT := Rect2(0,0,1600,1550)
@export var painting_override: Texture2D
var _painting: Texture2D
var _stone: Texture2D
var _carved: Texture2D
var _floor: Texture2D
var _lantern: Texture2D
var _glow: Texture2D
var _lamps: Array[Sprite2D] = []
var _halos: Array[Sprite2D] = []
var _lamp_roots: Array[Node2D] = []
var _bars: Sprite2D
var _plate_art: Array[Sprite2D] = []
var _cargo_art: Sprite2D
var _clock := 0.0
var _room: Node2D

func _ready() -> void:
	_room = get_parent() as Node2D
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_painting = painting_override
	if _painting==null and ResourceLoader.exists(PAINTING_PATH,"Texture2D"):
		_painting = load(PAINTING_PATH) as Texture2D
	if _painting!=null and _painting.get_size()!=PAINTING_RECT.size:
		push_warning("Reliquary painting must be 1600 x 1550.")
		_painting = null
	_stone = load("res://art/reflections/masonry.png") as Texture2D
	_carved = load("res://art/reflections/carved_stone.png") as Texture2D
	_floor = load("res://art/reflections/carved_stone.png") as Texture2D
	_lantern = load(BASE+"lantern.png") as Texture2D
	_glow = load(BASE+"lantern_glow.png") as Texture2D
	for at in [Vector2(185,875),Vector2(870,855),Vector2(1410,930),Vector2(200,265),Vector2(1060,185)]:
		var root := Node2D.new()
		root.position = at
		add_child(root)
		_lamp_roots.append(root)
		var chain := load(PROP+"chain.png") as Texture2D
		_sprite(root,chain,Vector2(0,32),Vector2(9,72))
		var halo := _sprite(root,_glow,Vector2(0,82),Vector2(230,210))
		halo.modulate = Color(1.0,0.83,0.62,0.40)
		_halos.append(halo)
		var lamp := _sprite(root,_lantern,Vector2(0,82),Vector2(32,61))
		_lamps.append(lamp)
	var cargo := _room.get_node("Counterweight") as Crate
	cargo.self_modulate.a = 0.0
	_cargo_art = _sprite(cargo,load(PROP+"crate.png") as Texture2D,Vector2.ZERO,Vector2(44,44))
	# Parent-self modulation hides only the old geometry, not textured children.
	for plate_name in ["SocketA","SocketB"]:
		var plate := _room.get_node(plate_name) as PressurePlate
		plate.self_modulate.a = 0.0
		var art := _sprite(plate,load(PROP+"plate.png") as Texture2D,Vector2(0,-5),Vector2(plate.width,21))
		_plate_art.append(art)
	var gate := _room.get_node("Gate") as Gate
	gate.self_modulate.a = 0.0
	_bars = _sprite(gate,load(PROP+"gate_bars.png") as Texture2D,Vector2(0,-gate.height*0.5),Vector2(48,gate.height))
	_bars.centered = false
	_bars.position = Vector2(-24,-gate.height)
	_bars.region_enabled = true
	_bars.region_rect = Rect2(Vector2.ZERO,_bars.texture.get_size())
	_sprite(gate,load(PROP+"gate_header.png") as Texture2D,Vector2(0,-gate.height-4),Vector2(75,16))
	queue_redraw()

func _sprite(parent: Node2D,tex: Texture2D,at: Vector2,dimensions: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.position = at
	if tex!=null:
		sprite.scale = dimensions/tex.get_size()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	parent.add_child(sprite)
	# Sprites attached to puzzle bodies use their parent's world Z rather than
	# the backdrop's Z. All art is collision-free.
	return sprite

func _arch(c: Vector2,w: float,h: float) -> PackedVector2Array:
	var pts := PackedVector2Array([c+Vector2(-w,0),c+Vector2(-w,-h*0.55)])
	for i in range(1,13):
		var t := float(i)/12.0
		pts.append(c+Vector2(-w*(1.0-t*t),-h*(0.55+0.45*t)))
	for i in range(1,13):
		var t := 1.0-float(i)/12.0
		pts.append(c+Vector2(w*(1.0-t*t),-h*(0.55+0.45*t)))
	pts.append(c+Vector2(w,0))
	return pts

func _arch_tex(c: Vector2,w: float,h: float,tex: Texture2D,tint: Color) -> void:
	var pts := _arch(c,w,h)
	var uv := PackedVector2Array()
	for p in pts:
		uv.append(Vector2((p.x-c.x+w)/(2.0*w),(p.y-c.y+h)/h))
	draw_polygon(pts,PackedColorArray([tint]),uv,tex)

func _draw() -> void:
	if _stone==null or _carved==null or _floor==null:
		return
	# Overscan remains textured outside the exact authored room bounds.
	draw_texture_rect(_stone,PAINTING_RECT.grow(400.0),true,Color(0.46,0.40,0.48))
	if _painting!=null:
		draw_texture_rect(_painting,PAINTING_RECT,false,Color(0.88,0.86,0.92))
	else:
		draw_texture_rect(_stone,Rect2(0,0,1600,1550),true,Color(0.76,0.70,0.65))
		# Asymmetric niches; darker recesses have independent stone texture and
		# beveled, layered borders. Upper alcove has a tall engraved surround.
		for info in [Vector4(235,610,175,490),Vector4(640,610,220,515),Vector4(1190,610,245,460),Vector4(315,1260,240,530),Vector4(830,1260,220,480),Vector4(1320,1260,190,535)]:
			var c := Vector2(info.x,info.y)
			_arch_tex(c,info.z+24,info.w+22,_carved,Color(0.60,0.51,0.47))
			_arch_tex(c,info.z+13,info.w+10,_carved,Color(1.02,0.91,0.78))
			_arch_tex(c,info.z,info.w,_stone,Color(0.27,0.24,0.29))
			var outline := _arch(c,info.z+15,info.w+12)
			outline.append(outline[0])
			draw_polyline(outline,Color("4c4143"),4,true)
			draw_texture_rect(_carved,Rect2(c-Vector2(info.z+25,0),Vector2(info.z*2+50,18)),false,Color(0.8,0.70,0.62))
		for x in [42.0,455.0,925.0,1550.0]:
			for pair in [Vector2(40,650),Vector2(700,1300)]:
				draw_texture_rect(_carved,Rect2(x-22,pair.x,44,pair.y-pair.x),false,Color(0.84,0.76,0.72))
				draw_texture_rect(_carved,Rect2(x-38,pair.y-30,76,30),false,Color(0.97,0.86,0.76))
	# Lift tracks and the live energy conduit, with its moving glow separate.
	for x in [275.0,425.0]:
		draw_texture_rect(_carved,Rect2(x-6,650,12,650),false,Color(0.69,0.57,0.50))
	for child in _room.get_children():
		if not child is Block or String(child.name).begins_with("Wall") or child.name=="Ceiling":
			continue
		var block := child as Block
		var at := block.position
		draw_texture_rect(_stone,Rect2(at,block.size),true,Color(0.64,0.56,0.67) if _painting!=null else Color(0.68,0.59,0.57))
		# Continuous stone coping rather than a ballroom checkerboard strip.
		var depth := minf(16.0,block.size.y)
		draw_texture_rect(_floor,Rect2(at,Vector2(block.size.x,depth)),true,Color(0.86,0.76,0.84) if _painting!=null else Color(0.80,0.73,0.70))
		var fascia := minf(12.0,maxf(0.0,block.size.y-depth))
		if fascia>0.0:
			draw_texture_rect(_carved,Rect2(at+Vector2(0,depth),Vector2(block.size.x,fascia)),true,Color(0.56,0.47,0.59) if _painting!=null else Color(0.53,0.45,0.44))
		draw_line(at,at+Vector2(block.size.x,0),Color("b8a5ba") if _painting!=null else Color("a99a95"),2,true)

func _process(delta: float) -> void:
	_clock += delta
	for i in _lamp_roots.size():
		_lamp_roots[i].rotation = sin(_clock*0.69+float(i)*1.27)*0.024
		_halos[i].modulate.a = 0.35+0.045*sin(_clock*2.7+float(i)*1.9)+0.02*sin(_clock*5.1+float(i))
	var cargo := _room.get_node("Counterweight") as Crate
	_cargo_art.modulate = Color(1.18,1.08,1.04) if cargo.highlighted else Color.WHITE
	for i in _plate_art.size():
		var live: bool = _room._a_live if i==0 else _room._b_live
		_plate_art[i].modulate = Color(1.3,1.13,0.8) if live else Color(0.80,0.74,0.70)
	var gate := _room.get_node("Gate") as Gate
	var dimensions := _bars.texture.get_size()
	var progress := clampf(gate._lift/maxf(1.0,gate.height-20.0),0.0,1.0)
	var cut := minf(progress*dimensions.y,dimensions.y-1.0)
	_bars.region_rect = Rect2(0,cut,dimensions.x,dimensions.y-cut)
	_bars.visible = progress<0.999
