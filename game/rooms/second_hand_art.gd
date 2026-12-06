extends Node2D
const ART := "res://art/weighed_door/"
const WING := "res://art/clockwork_nave/"
var room: Node2D
var gate: Gate
var gear: Crate
var bars: Sprite2D
var cog: Sprite2D
var receiver: Sprite2D
var doorway: Sprite2D
var _cog_age := 0.0
var _cog_materials: Array[ShaderMaterial] = []
const COG_SPEEDS := [0.18, -0.23, 0.12]
func _ready() -> void:
	room = get_parent() as Node2D
	gate = room.get_node("Gate") as Gate
	gear = room.get_node("Crate") as Crate
	for i in 3:
		var wheel := room.get_node("BackgroundCog%d" % i) as TextureRect
		_cog_materials.append(wheel.material as ShaderMaterial)
	gate.self_modulate.a = 0.0
	doorway = _sprite(self, WING + "clock_doorway.png", Vector2(1468,226), Vector2(120,340), -1)
	doorway.modulate.a = 0.0
	gear.self_modulate.a = 0.0
	cog = _sprite(gear, WING + "clock_gear.png", Vector2(-24,-24),Vector2(48,48), 2)
	receiver = _sprite(room.get_node("Socket"), ART + "plate.png", Vector2(-68,-11),Vector2(136,19),1)
	bars = _sprite(gate,ART+"gate_bars.png",Vector2(-56,-gate.height),Vector2(112,gate.height))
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
func _process(delta: float) -> void:
	var tex_size := bars.texture.get_size()
	var progress := clampf(gate._lift / maxf(gate.height-20.0,1.0),0.0,1.0)
	var cut := minf(progress*tex_size.y,tex_size.y-1.0)
	bars.region_rect = Rect2(0,cut,tex_size.x,tex_size.y-cut)
	bars.visible = progress < 0.999
	doorway.modulate.a = progress
	var latched := bool(room.get("mechanism_latched"))
	if latched:
		_cog_age += delta
		for i in _cog_materials.size():
			_cog_materials[i].set_shader_parameter("angle", fposmod(_cog_age * COG_SPEEDS[i], TAU))
	receiver.modulate = Color(1.35,1.18,0.9) if latched else Color.WHITE
	cog.modulate = Color(1.25,1.12,1.3) if gear.highlighted else Color.WHITE
