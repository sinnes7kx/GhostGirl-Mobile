extends Node2D
const PROP_PAINT := preload("res://art/biome_prop_paint.gd")
const ART := "res://art/weighed_door/"
const WING := "res://art/clockwork_nave/"
var room: Node2D
var gate: Gate
var gear: Crate
var bars: Sprite2D
var cog: Sprite2D
var _cog_spinning := false
var _cog_angle := 0.0
var _cog_contact_pending := false
var _cog_contact_cooldown := 0.0
const PAINTED := preload("res://art/painted_texture_source.gd")
const COG := preload("res://art/clockwork_nave/clock_gear.png")
var receiver: Sprite2D
var doorway: Sprite2D
func _ready() -> void:
	room = get_parent() as Node2D
	gate = room.get_node("Gate") as Gate
	gear = room.get_node("Crate") as Crate
	gate.self_modulate.a = 0.0
	doorway = _sprite(self, WING + "clock_doorway.png", Vector2(1468,226), Vector2(120,340), -1)
	doorway.modulate.a = 0.0
	gear.self_modulate.a = 0.0
	cog = Sprite2D.new()
	var painted_cog := PAINTED.clockwork("throwing_cog")
	cog.texture = painted_cog if painted_cog!=null else COG
	cog.scale = Vector2(48,48)/cog.texture.get_size()
	cog.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	cog.z_index = 2
	gear.add_child(cog)
	# Report actual contacts for cosmetic feedback only; no body or shape changes.
	gear.max_contacts_reported = maxi(gear.max_contacts_reported,4)
	gear.contact_monitor = true
	gear.body_entered.connect(_on_cog_contact)
	receiver = _sprite(room.get_node("Socket"), ART + "plate.png", Vector2(-68,-11),Vector2(136,19),1)
	bars = _sprite(gate,ART+"gate_bars.png",Vector2(-56,-gate.height),Vector2(112,gate.height))
	PROP_PAINT.apply_sprite(bars,"gate",gate.prop_biome,gate.height)
	bars.region_enabled = true
	bars.region_rect = Rect2(Vector2.ZERO,bars.texture.get_size())
	_sprite(gate,ART+"gate_header.png",Vector2(-64,-gate.height-5),Vector2(128,12),1)
	_process(0.0)
func _sprite(parent: Node2D,path: String,pos: Vector2,dimensions: Vector2,layer: int = 0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path) as Texture2D
	s.centered = false
	s.position = pos
	s.scale = dimensions / s.texture.get_size()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.z_index = layer
	parent.add_child(s)
	return s
func _on_cog_contact(_body: Node) -> void:
	# Do not create audio/particles from the physics contact callback.
	if _cog_spinning and not gear.freeze and gear.modulate.a>0.95 and bool(room.get("gear_was_thrown")) and not bool(room.get("mechanism_latched")) and _cog_contact_cooldown<=0.0:
		_cog_contact_pending = true

func _process(delta: float) -> void:
	_cog_contact_cooldown = maxf(0.0,_cog_contact_cooldown-delta)
	var tex_size := bars.texture.get_size()
	var progress := clampf(gate._lift / maxf(gate.height-20.0,1.0),0.0,1.0)
	var cut := minf(progress*tex_size.y,tex_size.y-1.0)
	bars.region_rect = Rect2(0,cut,tex_size.x,tex_size.y-cut)
	bars.visible = progress < 0.999
	doorway.modulate.a = progress
	var latched := bool(room.get("mechanism_latched"))
	receiver.modulate = Color(1.35,1.18,0.9) if latched else Color.WHITE
	cog.modulate = Color(1.25,1.12,1.3) if gear.highlighted else Color.WHITE
	var flying := not latched and not gear.freeze and gear.modulate.a>0.95 and bool(room.get("gear_was_thrown")) and gear.linear_velocity.length()>75.0
	if flying:
		_cog_angle = fposmod(_cog_angle+delta*clampf(gear.linear_velocity.x/100.0,-9.0,9.0),TAU)
	if _cog_contact_pending:
		_cog_contact_pending = false
		if not gear.freeze and gear.modulate.a>0.95 and not latched:
			GameplayFeedback.play_at(gear,"land",gear.global_position,0.85)
			_cog_contact_cooldown = 0.18
	if latched or gear.freeze or gear.modulate.a<0.95:
		_cog_angle = 0.0
		_cog_contact_pending = false
		_cog_contact_cooldown = 0.0
	cog.rotation = _cog_angle
	_cog_spinning = flying
