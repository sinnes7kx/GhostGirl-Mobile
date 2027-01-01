@tool
extends Node2D
## Editor-only visual guide. Never runs puzzle logic or appears in the game.
const LAUNCHER := preload("res://art/launcher_paint.gd")
const FITTINGS := preload("res://art/fittings.gd")
const LIFT_PAINT := preload("res://art/lift_paint.gd")
const PROP_PAINT := preload("res://art/biome_prop_paint.gd")
@export var kind := "block"
var _last := ""
var _textures: Dictionary = {}
func _ready() -> void:
	if not Engine.is_editor_hint():
		hide()
		set_process(false)
		return
	z_index = 25
	set_process(true)
	queue_redraw()

func _value(key: String, fallback: Variant) -> Variant:
	var parent := get_parent()
	if parent==null:
		return fallback
	var value: Variant = parent.get(key)
	return fallback if value==null else value

func _process(_delta: float) -> void:
	if not Engine.is_editor_hint():
		return
	var signature := kind
	for key in ["size","width","height","length","chain_length","lower_y","upper_y","launch_velocity","cargo_launch_velocity","watch_id","kind","surface_texture","ring_texture","chain_texture","deck_biome","deck_texture","prop_biome","bars_texture"]:
		for property in get_parent().get_property_list():
			if property.name==key:
				signature += str(get_parent().get(key))
				break
	if signature!=_last:
		_last = signature
		_sync_shape()
		queue_redraw()

func _sync_shape() -> void:
	# Preview the same rectangle the runtime script constructs. The generated
	# shape is local to this instance; no shared prefab resource is modified.
	var collider := get_parent().get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collider==null:
		return
	var dimensions := Vector2.ZERO
	var center := Vector2.ZERO
	match kind:
		"block", "zone":
			dimensions = _value("size",Vector2(100,100))
			center = dimensions*0.5
		"gate":
			dimensions = Vector2(30,float(_value("height",220.0)))
			center = Vector2(0,-dimensions.y*0.5)
		"pressure_plate":
			dimensions = Vector2(float(_value("width",120.0)),24)
			center = Vector2(0,-12)
		"moon_bridge":
			dimensions = Vector2(float(_value("length",320.0)),28)
			center = dimensions*0.5
	if dimensions.x>0.0 and dimensions.y>0.0:
		var shape := RectangleShape2D.new()
		shape.size = dimensions
		collider.shape = shape
		collider.position = center

func _texture(path: String) -> Texture2D:
	if not _textures.has(path):
		_textures[path] = load(path) if ResourceLoader.exists(path) else null
	return _textures[path] as Texture2D

func _art(path: String, rect: Rect2, tint := Color.WHITE) -> void:
	var tex := _texture(path)
	if tex!=null:
		draw_texture_rect(tex,rect,false,tint)

func _label_at(at: Vector2, value: String) -> void:
	draw_string(ThemeDB.fallback_font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("f0d7fa"))

func _box(rect: Rect2, ink: Color) -> void:
	draw_rect(rect,Color(ink,0.12))
	draw_rect(rect,Color(ink,0.8),false,1.5)

func _draw() -> void:
	if not Engine.is_editor_hint() or get_parent()==null:
		return
	var ink := Color("ceb4ec")
	var root := "res://art/weighed_door/"
	match kind:
		"block":
			_box(Rect2(Vector2.ZERO,_value("size",Vector2(200,100))),Color("8abfce"))
		"crate":
			var biome := str(_value("prop_biome","Gothic"))
			var custom := _value("surface_texture",null) as Texture2D
			var texture := PROP_PAINT.art("weight",biome,custom)
			var rect := PROP_PAINT.weight_rect(texture,44.0) if custom==null and PROP_PAINT.installed("weight",biome)==texture else Rect2(-22,-22,44,44)
			draw_texture_rect(texture,rect,false)
			_box(Rect2(-22,-22,44,44),ink)
		"moon_prism":
			draw_texture_rect(FITTINGS.optic("prism"),Rect2(-24,-83,48,105),false)
		"gate":
			var h: float = _value("height",220.0)
			var biome := str(_value("prop_biome","Gothic"))
			var custom := _value("bars_texture",null) as Texture2D
			var texture := PROP_PAINT.art("gate",biome,custom)
			var rect := PROP_PAINT.gate_rect(texture,h) if custom==null and PROP_PAINT.installed("gate",biome)==texture else Rect2(-24,-h,48,h)
			draw_texture_rect(texture,rect,false)
			_box(Rect2(-15,-h,30,h),ink)
		"pressure_plate":
			var w: float = _value("width",120.0)
			var biome := str(_value("prop_biome","Gothic"))
			var custom := _value("surface_texture",null) as Texture2D
			var texture := PROP_PAINT.art("plate",biome,custom)
			var rect := PROP_PAINT.plate_rect(texture,w) if custom==null and PROP_PAINT.installed("plate",biome)==texture else Rect2(-w*0.5,-12,w,16)
			draw_texture_rect(texture,rect,false)
			_box(Rect2(-w*0.5,-24,w,24),Color("e2be86"))
		"zone":
			var rect := Rect2(Vector2.ZERO,_value("size",Vector2(100,100)))
			var exit: bool = _value("kind",0)==1
			_box(rect,Color("86d8b7") if exit else Color("f18d99"))
			_label_at(Vector2(5,19),"EXIT" if exit else "PIT / RESET")
		"hook_ring":
			var length: float = _value("chain_length",260.0)
			var ring_path := root+"ring2.png" if ResourceLoader.exists(root+"ring2.png") else root+"ring.png"
			var chain_path := root+"chain2.png" if ResourceLoader.exists(root+"chain2.png") else root+"chain.png"
			for y in range(-int(length),-20,46):
				_art(chain_path,Rect2(-5,y,10,48))
			_art(ring_path,Rect2(-21,-22,42,44))
		"hidden_watch":
			_art("res://art/trophies/stopwatch_gold.png",Rect2(-13,-16,26,32))
			_label_at(Vector2(15,-8),"Secret: "+str(_value("watch_id","")))
		"moon_rune","moon_router":
			if kind=="moon_rune":
				FITTINGS.seal(self,Vector2.ZERO,30.0,Color("a99ac6"),0.0)
			else:
				FITTINGS.mirror(self,-PI/4.0 if bool(_value("upper",true)) else PI/4.0)
			_label_at(Vector2(-25,-58),"Rune" if kind=="moon_rune" else "Router")
		"moon_bridge":
			var length: float = _value("length",320.0)
			FITTINGS.railing(self,Rect2(0,0,length,28),Color(1.1,1.04,1.24,0.85))
			_label_at(Vector2(5,-5),"Moon bridge")
		"moon_lift","reflection_lift":
			var biome: String = str(_value("deck_biome","Gothic"))
			var custom: Texture2D = _value("deck_texture",null) as Texture2D
			var deck: Texture2D = LIFT_PAINT.deck(biome,custom)
			draw_texture_rect(deck,LIFT_PAINT.bounds(deck),false)
			var lower: float = _value("lower_y",position.y)
			var upper: float = _value("upper_y",position.y-400.0)
			var y: float = get_parent().position.y
			draw_line(Vector2(0,lower-y),Vector2(0,upper-y),ink,2,true)
			for landing_y in [lower,upper]:
				_box(Rect2(-LIFT_PAINT.WIDTH * 0.5,landing_y-y,LIFT_PAINT.WIDTH,18),ink)
		"clock_hand":
			_art("res://art/clockwork_nave/hand_footplate.png",Rect2(-64,-5,128,83))
		"moon_catapult":
			var w: float = _value("width",100.0)
			var velocity: Vector2 = _value("launch_velocity",Vector2(320,-900))
			if not bool(_value("launch_players",true)):
				velocity = _value("cargo_launch_velocity",Vector2(430,-420))
			LAUNCHER.plate(self,Vector2.ZERO,w,-1.0 if velocity.x<0.0 else 1.0,1,Color("b48cf0"))
			var points := PackedVector2Array()
			for i in 25:
				var t := float(i)*0.035
				points.append(velocity*t+Vector2(0,650*t*t))
			draw_polyline(points,ink,1.5,true)
			_label_at(Vector2(-w*0.5,35),"Approximate launch arc")
		"player":
			var sprite := get_parent().get_node_or_null("Visuals/AnimatedSprite2D") as AnimatedSprite2D
			if sprite==null or sprite.sprite_frames==null:
				for layer in ["body","dress","hair"]:
					var tex := _texture("res://art/player/girl/idle_"+layer+".png")
					if tex!=null:
						draw_texture_rect_region(tex,Rect2(-32.7,-107.6,86.1,110.2),Rect2(0,0,200,256))
			_box(Rect2(-16,-80,32,80),ink)
			_label_at(Vector2(20,-40),"Ghost Girl / spawn")
		"optical_grille":
			draw_texture_rect(FITTINGS.optic("grille"),Rect2(0,0,140,38),false)
		"fragile_tile":
			_box(Rect2(0,0,50,20),ink)
		"sacristy_block":
			var size: Vector2 = _value("size",Vector2(70,70))
			_box(Rect2(Vector2(-size.x*0.5,-size.y),size),ink)
