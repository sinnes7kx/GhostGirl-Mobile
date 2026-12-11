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
const GLOW := preload("res://art/effects/moon_glow.tres")
var _plate_lights: Array[Sprite2D] = []
var _hub_lights: Array[Sprite2D] = []
var _gear_mark: Sprite2D
var _visual_clock := 0.0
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
	var socket := room.get_node("Socket") as PressurePlate
	var living := room.get_node("LivingPlate") as PressurePlate
	_gear_mark = Sprite2D.new()
	_gear_mark.texture = cog.texture
	_gear_mark.position = Vector2(0,-25)
	_gear_mark.scale = Vector2(30,30)/cog.texture.get_size()
	_gear_mark.z_index = 1
	socket.add_child(_gear_mark)
	for plate in [socket,living]:
		_plate_lights.append(_light(plate,Vector2(0,-7),Vector2(plate.width*1.35,40)))
	var hub: Vector2 = room.get_node("ClockHand").pivot
	for side in [-1.0,1.0]:
		_hub_lights.append(_light(self,hub+Vector2(side*27.0,-11),Vector2(42,42)))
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
func _light(parent: Node2D,at: Vector2,extent: Vector2) -> Sprite2D:
	var light := Sprite2D.new()
	light.texture = GLOW
	light.position = at
	light.scale = extent/GLOW.get_size()
	light.z_index = 2
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.material = mat
	parent.add_child(light)
	return light
func _on_cog_contact(_body: Node) -> void:
	# Do not create audio/particles from the physics contact callback.
	if _cog_spinning and not gear.freeze and gear.modulate.a>0.95 and bool(room.get("gear_was_thrown")) and _cog_contact_cooldown<=0.0:
		_cog_contact_pending = true

func _process(delta: float) -> void:
	_visual_clock += delta
	_cog_contact_cooldown = maxf(0.0,_cog_contact_cooldown-delta)
	var tex_size := bars.texture.get_size()
	var progress := clampf(gate._lift / maxf(gate.height-20.0,1.0),0.0,1.0)
	var cut := minf(progress*tex_size.y,tex_size.y-1.0)
	bars.region_rect = Rect2(0,cut,tex_size.x,tex_size.y-cut)
	bars.visible = progress < 0.999
	doorway.modulate.a = progress
	var latched := bool(room.get("mechanism_latched"))
	var charge := float(room.call("charge_fraction"))
	var contacts := [bool(room.get("cargo_seated")),bool(room.get("living_contact"))]
	_gear_mark.visible = not contacts[0] and not latched
	_gear_mark.modulate = Color(0.80,0.72,0.95,0.42+0.12*sin(_visual_clock*2.5))
	for i in 2:
		_plate_lights[i].modulate = Color(1.0,0.73,0.32,0.70 if latched else charge*0.55)
		_hub_lights[i].modulate = Color(1.0,0.74,0.35,0.95 if latched else (0.50+charge*0.35 if contacts[i] else 0.0))
		if not latched and not contacts[i]:
			_hub_lights[i].modulate = Color(0.56,0.60,0.95,0.16)
	cog.modulate = Color(1.25,1.12,1.3) if gear.highlighted else Color.WHITE
	var flying := not gear.freeze and gear.modulate.a>0.95 and bool(room.get("gear_was_thrown")) and gear.linear_velocity.length()>75.0
	if flying:
		_cog_angle = fposmod(_cog_angle+delta*clampf(gear.linear_velocity.x/100.0,-9.0,9.0),TAU)
	if _cog_contact_pending:
		_cog_contact_pending = false
		if not gear.freeze and gear.modulate.a>0.95:
			GameplayFeedback.play_at(gear,"land",gear.global_position,0.85)
			_cog_contact_cooldown = 0.18
	if gear.freeze or gear._respawning or gear.modulate.a<0.95:
		_cog_angle = 0.0
		_cog_contact_pending = false
		_cog_contact_cooldown = 0.0
	cog.rotation = _cog_angle
	_cog_spinning = flying
