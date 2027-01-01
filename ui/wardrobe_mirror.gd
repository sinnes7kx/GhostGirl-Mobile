extends Control
const ATLASES := preload("res://player/animation_atlases.gd")
const ACCESSORIES := preload("res://effects/cosmetic_accessories.gd")
const DRIFTING := preload("res://effects/drifting_piece.gd")
const HELD_HOOK := preload("res://player/held_hook.gd")
var body: AnimatedSprite2D
var held_hook: HELD_HOOK
var accessories: Node2D
var _stage: Node2D
var _hook: Texture2D
var _pieces: Dictionary = {}   ## slot -> the node of a piece whose colours drift
var _spell: Texture2D
var _hook_tint := Color.WHITE
var _spell_tint := Color.WHITE
var _clock := 0.0
var look: Dictionary = {}
@export var body_anchor := Vector2(0.5,0.82)
@export_range(0.5,2.0,0.05) var body_size_multiplier := 1.0
@export var hook_anchor := Vector2(0.82,0.57)
@export_range(12.0,100.0,1.0) var hook_size := 52.0
@export var spell_anchor := Vector2(0.18,0.47)
@export_range(12.0,100.0,1.0) var spell_size := 48.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_stage = $Stage
	body = $Stage/Body
	ATLASES.select(body,"hook_idle",1)
	held_hook = HELD_HOOK.new()
	held_hook.name = "HeldHook"
	body.add_child(held_hook)
	accessories = $Stage/Accessories
	accessories.bind_sprite(body)
	accessories.preview_motion = true
	resized.connect(_fit)
	visibility_changed.connect(_visibility)
	_fit()
	_visibility()

func _fit() -> void:
	if _stage==null:
		return
	_stage.position = size*body_anchor
	_stage.scale = Vector2.ONE*maxf(0.4,minf(size.x/150.0,size.y/144.0))*body_size_multiplier

func _visibility() -> void:
	set_process(is_visible_in_tree())
	if body!=null:
		if is_visible_in_tree():
			body.play()
		else:
			body.pause()

func set_look(value: Dictionary) -> void:
	look = value.duplicate(true)
	if body==null:
		return
	ATLASES.wear(body,Cosmetics.clothes_for(look))
	accessories.set_look(look.get("headpiece",{}),look.get("companion",{}),look.get("wings",{}),look.get("trail",{}))
	var hook_instance: Dictionary = look.get("hook",{})
	_hook = Cosmetics.hook_texture_for(hook_instance) if not hook_instance.is_empty() else null
	held_hook.set_hook(Cosmetics.hook_appearance_for(hook_instance))
	_hook_tint = Color.WHITE.lerp(Cosmetics.look_tint(hook_instance),0.30) if Cosmetics.painted_hook(str(hook_instance.get("id",""))) else Color.WHITE
	var spell_instance: Dictionary = look.get("spell_glow",{})
	_spell = Cosmetics.wearable_texture(str(spell_instance.get("id",""))) if not spell_instance.is_empty() else null
	_spell_tint = Cosmetics.look_tint(spell_instance)
	queue_redraw()

func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()

## Hook and spell beside her; one whose colours drift has a node of its own.
func _piece(slot: String, texture: Texture2D, area: Rect2, at: Vector2, turn: float, tint: Color) -> void:
	var seconds := Cosmetics.drift(str(look.get(slot,{}).get("id","")))
	if seconds>0.0:
		if not _pieces.has(slot):
			_pieces[slot] = DRIFTING.new()
			add_child(_pieces[slot])
		_pieces[slot].lay(texture,area,at,turn,tint,seconds)
		return
	draw_set_transform(at,turn)
	draw_texture_rect(texture,area,false,tint)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	for piece: Sprite2D in _pieces.values():
		piece.hide()
	# A scythe is long enough to be seen in her hand; a small one beside it would only cross its blade.
	if _hook!=null and held_hook._size<=40.0:
		var at := size*hook_anchor
		var dims := _hook.get_size()
		var extent := dims/maxf(1.0,maxf(dims.x,dims.y))*minf(hook_size,size.x*0.25)
		_piece("hook",_hook,Rect2(-extent*0.5,extent),at,sin(_clock*2.0)*0.07,_hook_tint)
	if _spell!=null:
		var at := size*spell_anchor+Vector2(0,sin(_clock*2.0)*5.0)
		var dims := _spell.get_size()
		var extent := dims/maxf(1.0,maxf(dims.x,dims.y))*minf(spell_size,size.x*0.23)
		var rose: bool = str(look.get("spell_glow",{}).get("id",""))=="glow_rose_spark"
		var spin := 0.75 if rose else float(Cosmetics.item(str(look.get("spell_glow",{}).get("id",""))).get("spin",0.0))*0.4
		_piece("spell_glow",_spell,Rect2(-extent*0.5,extent),at,_clock*spin if spin!=0.0 else sin(_clock*2.0)*0.10,Color(Color.WHITE.lerp(_spell_tint,0.35),0.9))
