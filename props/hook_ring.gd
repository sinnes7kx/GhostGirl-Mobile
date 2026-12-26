class_name HookRing
extends Node2D
## A brass ring on a chain from the ceiling. The Rose Hook latches here to swing.

const CHAIN_MOTION := preload("res://effects/rigid_chain.gdshader")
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
const MOTION := preload("res://effects/cosmetic_motion.gd")
var _t := 0.0
var _turn := Vector2.ZERO        ## it hangs free: angle about its chain, and that speed
var _swing := Vector2.ZERO       ## tilt after a blow
var _ring_texture: Texture2D
var _chain_texture: Texture2D

## Prefer the user's silver anchor artwork, with the original painted assets
## as a clean-checkout fallback until the new PNGs have been committed.
const TURNING := "res://art/weighed_door/ring_turn.png"
const TURNS := 24                ## angles over half a turn; from behind it looks the same
const ACROSS := 6
var _turning: Texture2D
var _faces: Array[Sprite2D] = []

## Which part of `ring_turn.png` shows the ring as far round as it is now.
func turn_region() -> Rect2:
	var cell := _turning.get_size()/Vector2(ACROSS,TURNS/float(ACROSS))
	var frame := posmod(roundi(_turn.x/PI*TURNS),TURNS)
	return Rect2(Vector2(frame%ACROSS,frame/ACROSS)*cell,cell)

## A room that shows the ring with a sprite of its own hands it over here, so it turns as well.
func turn_sprite(face: Sprite2D) -> void:
	if _turning==null or face==null:
		return
	face.texture = _turning
	face.region_enabled = true
	face.centered = true
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_faces.append(face)
	_show_turn()

func _show_turn() -> void:
	for face in _faces:
		if is_instance_valid(face):
			face.region_rect = turn_region()
			face.transform = ring_transform()*Transform2D(0.0,Vector2(42,44)/face.region_rect.size,0.0,Vector2.ZERO)

static func art_path(kind: String) -> String:
	var root := "res://art/weighed_door/"
	var silver := root+kind+"2.png"
	return silver if ResourceLoader.exists(silver) else root+kind+".png"


func _ready() -> void:
	add_to_group("hook_target")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_ring_texture = ring_texture if ring_texture!=null else load(art_path("ring")) as Texture2D
	if ring_texture==null and ResourceLoader.exists(TURNING):
		_turning = load(TURNING) as Texture2D
	_chain_texture = chain_texture if chain_texture!=null else load(art_path("chain")) as Texture2D
	_build_chain_art()
	set_process(highlighted)
	queue_redraw()


func _build_chain_art() -> void:
	if _chain_texture == null or chain_length <= 20.0:
		return
	var chain := get_node_or_null("PaintedChain") as Sprite2D
	if chain == null:
		chain = Sprite2D.new()
		chain.name = "ChainArt"
		chain.show_behind_parent = true
		add_child(chain)
	var texture_width := float(_chain_texture.get_width())
	var factor := 10.0 / texture_width
	var span := (chain_length - 20.0) / factor
	chain.texture = _chain_texture
	chain.centered = false
	chain.position = Vector2(-5.0,-chain_length)
	chain.scale = Vector2.ONE * factor
	chain.region_enabled = true
	chain.region_rect = Rect2(0,0,texture_width,span)
	chain.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var motion := ShaderMaterial.new()
	motion.shader = CHAIN_MOTION
	motion.set_shader_parameter("chain_width",texture_width)
	motion.set_shader_parameter("chain_span",span)
	motion.set_shader_parameter("phase",fposmod(global_position.x * 0.041,TAU))
	chain.material = motion

## The hook has just bitten: the ring jerks, tilts and settles.
func struck(along: Vector2) -> void:
	_turn.y += 15.0 if along.x>=0.0 else -15.0
	_swing.y += 5.0 if along.x>=0.0 else -5.0
	set_process(true)

func ring_transform() -> Transform2D:
	# Seen in perspective, a ring turning about its chain only gets narrower.
	var pivot := Transform2D(0.0,Vector2(0,-22))
	# With pictures of the turned ring at hand, they show it truly turning instead.
	return pivot*Transform2D(_swing.x,Vector2(1.0 if _turning!=null else cos(clampf(_turn.x,-1.2,1.2)),1.0),0.0,Vector2.ZERO)*pivot.affine_inverse()

func _settling() -> bool:
	return absf(_turn.x)+absf(_turn.y)*0.05+absf(_swing.x)+absf(_swing.y)*0.05>0.002

func _process(delta: float) -> void:
	_t += delta
	if _settling():
		_turn = MOTION.spring(_turn,0.0,delta,60.0,3.2)
		_swing = MOTION.spring(_swing,0.0,delta,130.0,6.0)
	else:
		_turn = Vector2.ZERO
		_swing = Vector2.ZERO
	_selection_light = LIGHT.approach(_selection_light,1.0 if highlighted else 0.0,delta,0.20 if highlighted else 0.32)
	queue_redraw()
	if not highlighted and _selection_light<=0.0 and not _settling():
		set_process(false)


func _draw() -> void:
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
		draw_set_transform_matrix(ring_transform())
		var ink := Color.WHITE.lerp(Color(1.22,1.12,1.25),light)
		if _turning!=null:
			draw_texture_rect_region(_turning,Rect2(-21,-22,42,44),turn_region(),ink)
		else:
			draw_texture_rect(_ring_texture,Rect2(-21,-22,42,44),false,ink)
