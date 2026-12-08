extends Control
const ATLASES := preload("res://player/animation_atlases.gd")
const ACCESSORIES := preload("res://effects/cosmetic_accessories.gd")
var body: AnimatedSprite2D
var accessories: Node2D
var _stage: Node2D
var _hook: Texture2D
var _spell: Texture2D
var _hook_tint := Color.WHITE
var _spell_tint := Color.WHITE
var _clock := 0.0
var look: Dictionary = {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_stage = Node2D.new()
	# Keep behind-body wings above the painted UI backdrop.
	_stage.z_index = 1
	add_child(_stage)
	body = AnimatedSprite2D.new()
	body.sprite_frames = preload("res://player/ghost_girl_frames.tres")
	_stage.add_child(body)
	ATLASES.select(body,"hook_idle",1)
	accessories = ACCESSORIES.new()
	_stage.add_child(accessories)
	accessories.bind_sprite(body)
	accessories.preview_motion = true
	resized.connect(_fit)
	visibility_changed.connect(_visibility)
	_fit()
	_visibility()

func _fit() -> void:
	if _stage==null:
		return
	_stage.position = Vector2(size.x*0.5,size.y*0.82)
	_stage.scale = Vector2.ONE*maxf(0.4,minf(size.x/150.0,size.y/144.0))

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
	body.modulate = Cosmetics.dress_color_for(look.get("dress",{}))
	accessories.set_look(look.get("headpiece",{}),look.get("companion",{}),look.get("wings",{}),look.get("trail",{}))
	var hook_instance: Dictionary = look.get("hook",{})
	_hook = Cosmetics.hook_texture_for(hook_instance) if not hook_instance.is_empty() else null
	_hook_tint = Color.WHITE.lerp(Cosmetics.look_tint(hook_instance),0.30) if str(hook_instance.get("id","")) in ["hook_silver_thorn","hook_moonclasp"] else Color.WHITE
	var spell_instance: Dictionary = look.get("spell_glow",{})
	_spell = Cosmetics.look_texture(str(spell_instance.get("id",""))) if not spell_instance.is_empty() else null
	_spell_tint = Cosmetics.look_tint(spell_instance)
	queue_redraw()

func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()

func _draw() -> void:
	if _hook!=null:
		var at := Vector2(size.x*0.82,size.y*0.57)
		var dims := _hook.get_size()
		var extent := dims/maxf(1.0,maxf(dims.x,dims.y))*minf(52.0,size.x*0.25)
		draw_set_transform(at,sin(_clock*2.0)*0.07)
		draw_texture_rect(_hook,Rect2(-extent*0.5,extent),false,_hook_tint)
		draw_set_transform(Vector2.ZERO)
	if _spell!=null:
		var at := Vector2(size.x*0.18,size.y*0.47+sin(_clock*2.0)*5.0)
		var dims := _spell.get_size()
		var extent := dims/maxf(1.0,maxf(dims.x,dims.y))*minf(48.0,size.x*0.23)
		var rose: bool = str(look.get("spell_glow",{}).get("id",""))=="glow_rose_spark"
		draw_set_transform(at,_clock*0.75 if rose else sin(_clock*2.0)*0.10)
		draw_texture_rect(_spell,Rect2(-extent*0.5,extent),false,Color(Color.WHITE.lerp(_spell_tint,0.35),0.9))
		draw_set_transform(Vector2.ZERO)
