extends Crate
## Carryable optical crystal. The extended upper facet lines up with a beam
## when the physical base is settled in its cradle.
const FACET_OFFSET := Vector2(0,-58)
const OPTICS := preload("res://art/reflections/optics_source.gd")
var _prism_art: Texture2D
var transmitting := false:
	set(value):
		if transmitting != value:
			transmitting = value
			queue_redraw()

func _ready() -> void:
	super._ready()
	OPTICS.soften(self)
	_prism_art = OPTICS.texture("prism")
	collision_mask |= 8

func _set_held(on: bool) -> void:
	super._set_held(on)
	if not on:
		collision_mask |= 8

func optical_center() -> Vector2:
	return global_position + FACET_OFFSET

func _draw() -> void:
	if _prism_art!=null:
		if transmitting or highlighted:
			OPTICS.glow(self,FACET_OFFSET,Vector2(100,110),0.65 if transmitting else 0.32)
		draw_texture_rect(_prism_art,Rect2(-24,-83,48,105),false,Color(1.15,1.05,1.2) if transmitting else Color.WHITE)
		return
	var ink := Color("f5d6ff") if transmitting else Color("a99aca")
	if transmitting or highlighted:
		draw_circle(Vector2(0,-40),48.0,Color(0.73,0.50,0.98,0.12))
	# A rose-cut crystal in a brass foot, with painted-style faceted shading.
	draw_colored_polygon(PackedVector2Array([Vector2(-20,-15),Vector2(-24,-47),Vector2(0,-76),Vector2(24,-47),Vector2(20,-15)]),Color("4a3e68"))
	draw_colored_polygon(PackedVector2Array([Vector2(0,-76),Vector2(-24,-47),Vector2(0,-25)]),Color("a297ca"))
	draw_colored_polygon(PackedVector2Array([Vector2(0,-76),Vector2(0,-25),Vector2(24,-47)]),Color("7166a4"))
	draw_colored_polygon(PackedVector2Array([Vector2(-24,-47),Vector2(0,-25),Vector2(-20,-15)]),Color("74658d"))
	draw_colored_polygon(PackedVector2Array([Vector2(24,-47),Vector2(0,-25),Vector2(20,-15)]),Color("b29ac2"))
	draw_polyline(PackedVector2Array([Vector2(-20,-15),Vector2(-24,-47),Vector2(0,-76),Vector2(24,-47),Vector2(20,-15)]),ink,2.0,true)
	draw_line(Vector2(0,-73),Vector2(0,-26),Color("eee3fa"),2.0,true)
	draw_rect(Rect2(-21,-15,42,35),Color("382d3d"))
	draw_rect(Rect2(-20,10,40,9),Color("a18569"))
	draw_line(Vector2(-20,-14),Vector2(20,-14),Color("d7b78e"),3.0,true)
	draw_arc(Vector2.ZERO,9,0,TAU,24,ink,1.5,true)
