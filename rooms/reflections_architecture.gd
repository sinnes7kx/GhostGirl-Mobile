@tool
extends Node2D
## Continuous, collision-aligned architecture using original raster surface
## materials plus existing painted masonry, lantern and brass prop assets.
## No stretched room paintings and no 750-unit background-strip seams.
const STONE_PATH := "res://art/clockwork_nave/moon_gallery.png"
const MATERIALS := ["masonry","carved_stone","night_glass"]
const OPTICS := preload("res://art/reflections/optics_source.gd")
const WINDOW_MIST := preload("res://effects/reflection_window_mist.gdshader")
var _sign: Texture2D
var _sign_down: Texture2D
var _stone: Texture2D
var _materials: Array[Texture2D] = []
var _lantern: Texture2D
var _glow: Texture2D
func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_sign = OPTICS.texture("lift_sign")
	_sign_down = OPTICS.texture("lift_sign_down")
	_stone = load(STONE_PATH) as Texture2D
	for name_of_material in MATERIALS:
		_materials.append(load("res://art/reflections/"+name_of_material+".png") as Texture2D)
	_lantern = load("res://art/clockwork_nave/lantern.png") as Texture2D
	_glow = load("res://art/clockwork_nave/lantern_glow.png") as Texture2D
	_install_window_mist()
	queue_redraw()

func _arch(c: Vector2,w: float,h: float) -> PackedVector2Array:
	var points := PackedVector2Array([c+Vector2(-w,0),c+Vector2(-w,-h*0.56)])
	for i in range(1,13):
		var t := float(i)/12.0
		points.append(c+Vector2(-w*(1.0-t*t),-h*(0.56+0.44*t)))
	for i in range(1,13):
		var t := 1.0-float(i)/12.0
		points.append(c+Vector2(w*(1.0-t*t),-h*(0.56+0.44*t)))
	points.append(c+Vector2(w,0))
	return points

func _textured_arch(c: Vector2,w: float,h: float,tex: Texture2D,tint: Color) -> void:
	var points := _arch(c,w,h)
	var uv := PackedVector2Array()
	for p in points:
		uv.append(Vector2((p.x-c.x+w)/(2.0*w),(p.y-c.y+h)/h))
	draw_polygon(points,PackedColorArray([tint]),uv,tex)

func _trim(c: Vector2,w: float,h: float,ink: Color,line_width: float) -> void:
	var points := _arch(c,w,h)
	points.append(points[0])
	draw_polyline(points,ink,line_width,true)

func _column(x: float,top: float,bottom: float) -> void:
	var rect := Rect2(x-30.0,top,60.0,bottom-top)
	draw_texture_rect(_materials[1],rect,false,Color(0.82,0.78,0.91))
	draw_line(Vector2(x-31,top),Vector2(x-31,bottom),Color("211b2c"),5,true)
	draw_line(Vector2(x+29,top),Vector2(x+29,bottom),Color("211b2c"),6,true)
	for k in range(-2,3):
		var px := x+float(k)*10.0
		draw_line(Vector2(px,top+22),Vector2(px,bottom-22),Color(0.7,0.64,0.8,0.12),2,true)
	for y in [top,bottom-22.0]:
		draw_texture_rect(_materials[1],Rect2(x-43,y,86,22),false,Color(1.0,0.94,1.0))
		draw_line(Vector2(x-43,y),Vector2(x+43,y),Color("97859f"),2,true)
		draw_line(Vector2(x-43,y+20),Vector2(x+43,y+20),Color("2d2335"),3,true)

func _window(c: Vector2,w: float,h: float,row: int,variant: int) -> void:
	_textured_arch(c,w+22,h+27,_materials[1],Color(0.53,0.48,0.63))
	_textured_arch(c,w+13,h+16,_materials[1],Color(0.98,0.90,1.0))
	_textured_arch(c,w,h,_materials[2],[Color(0.88,0.87,1.0),Color(0.74,0.83,0.98),Color(0.95,0.76,0.87),Color(0.74,0.72,0.94)][row])
	_trim(c,w+16,h+19,Color("3b3049"),5)
	_trim(c,w+7,h+8,Color("ad96b4"),2)
	var mullion := Color("393043")
	var highlight := Color("8b7895")
	draw_line(c,c+Vector2(0,-h*0.88),mullion,7,true)
	draw_line(c+Vector2(-2,0),c+Vector2(-2,-h*0.88),highlight,1.5,true)
	for side in [-1,1]:
		var inner := c+Vector2(float(side)*w*0.48,0)
		draw_line(inner,inner+Vector2(0,-h*0.58),mullion,6,true)
		var rib := PackedVector2Array([inner+Vector2(0,-h*0.58),c+Vector2(float(side)*w*0.28,-h*0.69),c+Vector2(0,-h*0.87)])
		draw_polyline(rib,mullion,5,true)
	for frac in [0.26,0.53]:
		draw_line(c+Vector2(-w,-h*frac),c+Vector2(w,-h*frac),mullion,5,true)
	var rose := c+Vector2(0,-h*0.69)
	var radius := minf(w*0.40,h*0.115)
	draw_arc(rose,radius,0,TAU,48,mullion,6,true)
	draw_arc(rose,radius+4,0,TAU,48,highlight,1.5,true)
	var petals := 6 if variant%2==0 else 8
	for i in petals:
		var angle := float(i)*TAU/float(petals)
		var petal := rose+Vector2.from_angle(angle)*radius*0.53
		draw_arc(petal,radius*0.42,0,TAU,24,mullion,3,true)
	draw_circle(rose,5,Color("c3a6bf"))
	draw_texture_rect(_materials[1],Rect2(c+Vector2(-w-24,0),Vector2(w*2+48,18)),false,Color(0.85,0.79,0.94))

func _draw() -> void:
	if _materials.size()!=3 or _materials.has(null):
		return
	# Wall runs behind every gallery and shaft, with no gaps between painted bands.
	var room_bounds: Rect2i = get_parent().get("bounds")
	var width := float(room_bounds.size.x)
	draw_texture_rect(_materials[0],Rect2(room_bounds),true,Color(0.72,0.67,0.82))
	for row in 2:
		var bottom := float([490,980][row])
		var top := 0.0 if row==0 else 546.0
		var h := bottom-top-100.0
		var count := 3
		var span := width/float(count)
		for j in count:
			var x := (float(j)+0.5)*span
			var w := span*0.30
			var base := Vector2(x,bottom-58)
			_window(base,w,h-12.0*float((j+row)%3),row,j+row)
			_column(float(j)*span+30.0,top,bottom-14.0)
			if (j+row)%2==0 and _lantern!=null:
				var lantern_pos := Vector2(float(j)*span+76.0,bottom-178.0)
				if _glow!=null:
					draw_texture_rect(_glow,Rect2(lantern_pos-Vector2(90,80),Vector2(180,160)),false,Color(1.0,0.83,0.7,0.40))
				draw_texture_rect(_lantern,Rect2(lantern_pos-Vector2(17,31),Vector2(34,62)),false)
		draw_texture_rect(_materials[1],Rect2(0,bottom-28,width,16),true,Color(0.65,0.59,0.75))
		draw_line(Vector2(0,bottom-30),Vector2(width,bottom-30),Color("99839a"),2,true)
	for child in get_parent().get_children():
		if not child is Block or String(child.name).begins_with("Wall") or String(child.name)=="Ceiling":
			continue
		var b := child as Block
		var p := b.position
		draw_texture_rect(_materials[0],Rect2(p,b.size),true,Color(0.63,0.56,0.73))
		var coping := minf(16.0,b.size.y)
		draw_texture_rect(_materials[1],Rect2(p,Vector2(b.size.x,coping)),true,Color(0.82,0.74,0.88))
		var fascia := minf(72.0,maxf(0.0,b.size.y-coping))
		if fascia>0.0 and _stone!=null:
			# Retain the painted gothic tracery, but crop away the checkerboard.
			for x in range(0,int(b.size.x),115):
				var w := minf(115.0,b.size.x-x)
				var source := Rect2(0,_stone.get_height()/3.0,_stone.get_width()*w/115.0,_stone.get_height()*2.0/3.0)
				draw_texture_rect_region(_stone,Rect2(p+Vector2(x,coping),Vector2(w,fascia)),source,Color(0.82,0.77,0.92))
		draw_line(p,p+Vector2(b.size.x,0),Color("b4a9bd"),2,true)
	for rail in [Vector3(870,490,980)]:
		for x in [rail.x-150.0,rail.x+150.0]:
			draw_texture_rect(_materials[1],Rect2(x-5,rail.y,10,rail.z-rail.y),true,Color(0.72,0.62,0.77))
		for y in [rail.y,rail.z]:
			for x in [rail.x-106.0,rail.x+106.0]:
				var c := Vector2(x,y-65)
				var sign_art := _sign_down if y==rail.y else _sign
				if sign_art!=null:
					draw_texture_rect(_materials[1],Rect2(c.x-3,c.y+11,6,y-c.y-11),true,Color(0.75,0.65,0.81))
					draw_texture_rect(sign_art,Rect2(c-Vector2(36,15),Vector2(72,30)),false)
					continue
				draw_line(c+Vector2(0,17),Vector2(x,y),Color("7e6755"),4,true)
				draw_circle(c,17,Color("271f31"))
				draw_arc(c,17,0,TAU,24,Color("cfb58c"),2,true)
				draw_line(c+Vector2(0,-8),c+Vector2(0,8),Color("d9ccf1"),2,true)
				draw_line(c+Vector2(-7,-3),c+Vector2(0,-9),Color("d9ccf1"),2,true)
				draw_line(c+Vector2(7,-3),c+Vector2(0,-9),Color("d9ccf1"),2,true)


func _install_window_mist() -> void:
	# Only the recessed glass arches receive moving exterior clouds. The
	# shader masks mullions and rose tracery, and never washes over the player.
	for row in 2:
		var bottom := float([490,980][row])
		var top := 0.0 if row==0 else 546.0
		for j in 3:
			var w := 144.0
			var h := bottom-top-100.0-12.0*float((j+row)%3)
			var center := Vector2((float(j)+0.5)*480.0,bottom-58)
			var pane := Polygon2D.new()
			pane.name = "ExteriorMist%d_%d" % [row,j]
			pane.position = center
			pane.polygon = _arch(Vector2.ZERO,w,h)
			var mat := ShaderMaterial.new()
			mat.shader = WINDOW_MIST
			mat.set_shader_parameter("half_width",w)
			mat.set_shader_parameter("height",h)
			mat.set_shader_parameter("phase",float(row*3+j)*2.1)
			pane.material = mat
			add_child(pane)
