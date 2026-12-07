class_name HookRing
extends Node2D
## A brass ring on a chain from the ceiling. The Rose Hook latches here to swing.

const LIGHT := preload("res://effects/interaction_light.gd")
var _selection_light := 0.0

@export var chain_length := 260.0
@export var ring_texture: Texture2D
@export var chain_texture: Texture2D
var highlighted := false:
	set(v):
		if highlighted==v:
			return
		highlighted = v
		set_process(true)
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
	set_process(highlighted)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	_selection_light = LIGHT.approach(_selection_light,1.0 if highlighted else 0.0,delta,0.20 if highlighted else 0.32)
	queue_redraw()
	if not highlighted and _selection_light<=0.0:
		set_process(false)


func _draw() -> void:
	if _chain_texture!=null:
		for y in range(-int(chain_length),-20,46):
			draw_texture_rect(_chain_texture,Rect2(-5,y,10,48),false)
	var light := smoothstep(0.0,1.0,_selection_light)
	var pulse := 0.84+0.16*sin(_t*3.0)
	var rose := Color("e4bddd")
	if light>0.0:
		LIGHT.halo(self,Vector2.ZERO,Vector2(112,112),rose,light*pulse*0.55)
		# Four quiet arcs and star points distinguish the selected anchor.
		for i in 4:
			var angle := float(i)*TAU/4.0+_t*0.22
			draw_arc(Vector2.ZERO,29.0,angle-0.20,angle+0.20,12,Color(rose,light*0.7),1.25,true)
			LIGHT.diamond(self,Vector2.from_angle(angle)*34.0,1.9,Color("f9e9ff",light*pulse*0.8))
	if _ring_texture!=null:
		draw_texture_rect(_ring_texture,Rect2(-21,-22,42,44),false,Color.WHITE.lerp(Color(1.22,1.12,1.25),light))
