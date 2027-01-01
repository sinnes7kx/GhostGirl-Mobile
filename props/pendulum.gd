@tool
extends Node2D
## A great pendulum hanging from the node origin: a silver rod with a weighted
## bob swinging slowly across a plain backdrop bay. Decorative only. Fits
## gravity/anchor/clock rooms. Several at different `phase` values read as a
## row of clock escapements.
const GLOW := preload("res://art/clockwork_nave/lantern_glow.png")
const WEIGHT := preload("res://art/wandering_anchor/rose_pendulum.webp")
const CHAIN := preload("res://art/weighed_door/chain.png")

@export_range(120.0, 1200.0, 1.0) var rod_length := 520.0:
	set(value):
		rod_length = value
		queue_redraw()
@export_range(2.0, 32.0, 0.5) var swing_degrees := 15.0
@export_range(1.5, 10.0, 0.1) var period := 3.4
@export_range(0.0, 1.0, 0.01) var phase := 0.0
@export_range(0.4, 2.5, 0.05) var bob_scale := 1.0:
	set(value):
		bob_scale = value
		queue_redraw()
@export var silver := Color(0.756, 0.776, 0.821, 1.0)
@export var preview_in_editor := false
@export_file("*.webp") var bob_art_path := ""
@export_range(100.0,720.0,1.0) var bob_art_height := 480.0
var _bob_art: Texture2D
var _clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if not bob_art_path.is_empty() and ResourceLoader.exists(bob_art_path,"Texture2D"):
		_bob_art = load(bob_art_path) as Texture2D
	_clock = phase * period
	queue_redraw()

func _process(delta: float) -> void:
	if Engine.is_editor_hint() and not preview_in_editor:
		return
	_clock += delta
	rotation = deg_to_rad(swing_degrees) * sin(_clock / period * TAU)
	queue_redraw()

func custom_bob_rect() -> Rect2:
	if _bob_art==null:
		return Rect2()
	var h := bob_art_height*bob_scale
	var w := h*_bob_art.get_size().aspect()
	# Keep the original suspension pivot and nominal lower extent.
	var bottom := rod_length+108.0*0.9*bob_scale
	return Rect2(-w*0.5,bottom-h,w,h)

func _draw() -> void:
	# Pivot bracket at the origin.
	draw_circle(Vector2.ZERO, 14.0, Color(0.18, 0.15, 0.22))
	draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 24, silver, 2.5, true)
	if _bob_art!=null:
		var rect := custom_bob_rect()
		# The supplied artwork includes the lower chain. Join the existing
		# painted chain to its top; everything rotates with the same pivot.
		var y := 0.0
		while y<rect.position.y:
			var length := minf(64.0,rect.position.y-y)
			draw_texture_rect_region(CHAIN,Rect2(-7.0,y,14.0,length),Rect2(0,0,CHAIN.get_width(),CHAIN.get_height()*length/64.0),Color(0.88,0.82,0.90))
			y += length
		draw_texture_rect(_bob_art,rect,false)
		return
	# Rod.
	var tip := Vector2(0.0, rod_length)
	draw_line(Vector2.ZERO, tip, Color(0.16, 0.13, 0.2), 9.0, true)
	draw_line(Vector2.ZERO, tip, silver, 3.0, true)
	# Bob: the painted weight plus a soft glow so it catches the moonlight.
	var w := Vector2(86.0, 108.0) * bob_scale
	var center := tip + Vector2(0.0, w.y * 0.4)
	draw_texture_rect(GLOW, Rect2(center - w, w * 2.0), false, Color(silver.lerp(Color.WHITE, 0.3), 0.18))
	draw_texture_rect(WEIGHT, Rect2(center - w * 0.5, w), false, Color(0.86, 0.82, 0.9))
