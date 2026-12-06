class_name HookRing
extends Node2D
## A brass ring on a chain from the ceiling. The Rose Hook latches here to swing.

@export var chain_length := 260.0
@export var ring_texture: Texture2D
@export var chain_texture: Texture2D
var highlighted := false:
	set(v):
		highlighted = v
		queue_redraw()
var _t := 0.0
var _ring_texture: Texture2D
var _chain_texture: Texture2D

## Prefer the user's silver anchor artwork, with the original painted assets
## as a clean-checkout fallback until the new PNGs have been committed.
static func art_path(kind: String) -> String:
	var root := "res://art/weighed_door/"
	var silver := root+kind+"2.png"
	return silver if ResourceLoader.exists(silver) else root+kind+".png"


func _ready() -> void:
	add_to_group("hook_target")
	_ring_texture = ring_texture if ring_texture!=null else load(art_path("ring")) as Texture2D
	_chain_texture = chain_texture if chain_texture!=null else load(art_path("chain")) as Texture2D
	queue_redraw()


func _process(delta: float) -> void:
	if highlighted:
		_t += delta
		queue_redraw()


func _draw() -> void:
	if _chain_texture!=null:
		for y in range(-int(chain_length),-20,46):
			draw_texture_rect(_chain_texture,Rect2(-5,y,10,48),false)
	if highlighted:
		var pulse := 0.5 + 0.5 * sin(_t * 5.0)
		draw_circle(Vector2.ZERO, 34.0 + pulse * 6.0, Color(0.95, 0.78, 0.88, 0.16))
		draw_arc(Vector2.ZERO, 30.0, 0, TAU, 32, Color(0.95, 0.78, 0.88, 0.8), 2.0)
	if _ring_texture!=null:
		draw_texture_rect(_ring_texture,Rect2(-21,-22,42,44),false,Color(1.25,1.15,1.30) if highlighted else Color.WHITE)
