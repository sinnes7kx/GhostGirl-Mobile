@tool
extends Node2D
## Eight original vector architecture tiles, separated from geometry/optics.
const STONE_PATH := "res://art/clockwork_nave/moon_gallery.png"
var _stone: Texture2D
var _tiles: Array[Texture2D] = []
func _ready() -> void:
	_stone = load(STONE_PATH) as Texture2D
	for floor_index in 4:
		for side in 2:
			_tiles.append(load("res://art/reflections/gallery_%d_%d.svg" % [floor_index, side]) as Texture2D)
	queue_redraw()
func _draw() -> void:
	for i in _tiles.size():
		if _tiles[i] != null:
			draw_texture_rect(_tiles[i],Rect2(float(i%2)*2100.0,float(floori(float(i)/2.0))*750.0,2100,750),false)
	for child in get_parent().get_children():
		if not child is Block or String(child.name).begins_with("Wall") or String(child.name) == "Ceiling":
			continue
		var b := child as Block
		var p := b.position
		draw_rect(Rect2(p,b.size),Color("292434"))
		if _stone != null:
			for x in range(0,int(b.size.x),115):
				var w := minf(115.0,b.size.x-x)
				draw_texture_rect_region(_stone,Rect2(p+Vector2(x,0),Vector2(w,minf(b.size.y,95.0))),Rect2(0,0,_stone.get_width()*w/115.0,_stone.get_height()),Color(0.87,0.83,0.95))
		draw_line(p,p+Vector2(b.size.x,0),Color("b4a9bd"),2,true)
		draw_line(p+Vector2(0,6),p+Vector2(b.size.x,6),Color("53465e"),3,true)
	for rail in [Vector3(400,1900,2600),Vector3(2100,1200,1900),Vector3(400,500,1200)]:
		for x in [rail.x-77.0,rail.x+77.0]:
			draw_line(Vector2(x,rail.y),Vector2(x,rail.z),Color("372b35"),9,true)
			draw_line(Vector2(x,rail.y),Vector2(x,rail.z),Color("a28a69"),3,true)
		for y in [rail.y,rail.z]:
			for x in [rail.x-106.0,rail.x+106.0]:
				var c := Vector2(x,y-65)
				draw_line(c+Vector2(0,17),Vector2(x,y),Color("7e6755"),4,true)
				draw_circle(c,17,Color("271f31"))
				draw_arc(c,17,0,TAU,24,Color("cfb58c"),2,true)
				draw_line(c+Vector2(0,-8),c+Vector2(0,8),Color("d9ccf1"),2,true)
				draw_line(c+Vector2(-7,-3),c+Vector2(0,-9),Color("d9ccf1"),2,true)
				draw_line(c+Vector2(7,-3),c+Vector2(0,-9),Color("d9ccf1"),2,true)
