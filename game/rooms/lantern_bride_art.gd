extends Node2D
## Presentation only; all art layers are native scene-owned sprites.
@export_range(0.05,1.0,0.01) var light_response_seconds := 0.24
@export_range(0.0,0.8,0.01) var far_bank_darkness := 0.57
@export_range(80.0,600.0,1.0) var lantern_radius := 310.0
@export_range(0.0,0.5,0.01) var lantern_glow := 0.23
@export_range(0.0,0.5,0.01) var shrine_glow := 0.26
@onready var room := get_parent() as Room
@onready var cargo := room.get_node("Crate") as Crate
@onready var gate := room.get_node("Gate") as Gate
@onready var ring := room.get_node("Ring") as HookRing
@onready var watch := room.get_node("HiddenWatch") as Node2D
@onready var bars := room.get_node("Gate/Bars") as Sprite2D
@onready var lantern_art := cargo.get_node("PaintedLantern") as Sprite2D
@onready var lamp_glow := cargo.get_node("LanternHalo") as Sprite2D
@onready var receiver := room.get_node("Receiver") as Node2D
@onready var shrine_art := receiver.get_node("PaintedShrine") as Sprite2D
@onready var shrine_light := receiver.get_node("ShrineHalo") as Sprite2D
@onready var shrine_bloom := receiver.get_node("ShrineBloom") as Sprite2D
@onready var ring_art := ring.get_node("PaintedRing") as Sprite2D
@onready var ring_chain := ring.get_node("PaintedChain") as Sprite2D
@onready var ring_light := ring.get_node("FocusLight") as Sprite2D
@onready var watch_art := watch.get_node("PaintedWatch") as Sprite2D
@onready var veil := $Darkness as ColorRect
@onready var lantern_motes := cargo.get_node("LanternMotes") as CPUParticles2D
@onready var shrine_motes := receiver.get_node("ShrineMotes") as CPUParticles2D
@export_range(0.0,1.0,0.05) var mote_strength := 0.66
var _energy := 0.0
var _clock := 0.0
@export_range(0.1,2.0,0.05) var bloom_seconds := 0.9
@export_range(0.0,0.5,0.01) var bloom_strength := 0.25
var _bloom_age := 10.0
var _was_lit := false

func _ready() -> void:
	set_process(false)
	_initialize.call_deferred()

func _initialize() -> void:
	veil.material = veil.material.duplicate() as ShaderMaterial
	ring_art.texture = ring._ring_texture
	ring_chain.texture = ring._chain_texture
	if ring_art.texture!=null:
		var dim := ring_art.texture.get_size()
		ring_art.scale = Vector2.ONE*minf(42.0/dim.x,44.0/dim.y)
	if ring_chain.texture!=null:
		var factor := 10.0/ring_chain.texture.get_width()
		ring_chain.position = Vector2(-5.0,-ring.chain_length)
		ring_chain.scale = Vector2.ONE*factor
		ring_chain.region_rect = Rect2(Vector2.ZERO,Vector2(ring_chain.texture.get_width(),maxf(0.0,ring.chain_length-20.0)/factor))
	_process(0.0)
	set_process(true)

func _process(delta: float) -> void:
	_clock += delta
	var blend := 1.0-exp(-4.0*delta/maxf(0.01,light_response_seconds))
	var lit := bool(room.get("_lit"))
	if lit and not _was_lit:
		_bloom_age = 0.0
	_was_lit = lit
	_bloom_age += delta
	var t := clampf(_bloom_age/maxf(0.01,bloom_seconds),0.0,1.0)
	var pulse := sin(PI*t)*(1.0-t)
	shrine_bloom.self_modulate.a = bloom_strength*pulse if lit and t<1.0 else 0.0
	shrine_bloom.scale = Vector2.ONE*(1.0+1.5*(1.0-exp(-3.0*t)))
	_energy = lerpf(_energy,1.0 if lit else 0.0,blend)
	var dimensions := bars.texture.get_size()
	var progress := clampf(gate._lift/maxf(1.0,gate.height-20.0),0.0,1.0)
	var cut := minf(progress*dimensions.y,dimensions.y-1.0)
	bars.region_rect = Rect2(0,cut,dimensions.x,dimensions.y-cut)
	bars.visible = progress<0.999
	var flicker := 0.95+0.035*sin(_clock*4.1)+0.015*sin(_clock*7.7)
	lamp_glow.self_modulate.a = lantern_glow*flicker
	lantern_art.modulate = lantern_art.modulate.lerp(Color(1.13,1.06,1.12) if cargo.highlighted else Color.WHITE,blend)
	shrine_art.modulate = Color(0.72,0.69,0.80).lerp(Color(1.13,1.04,0.92),_energy)
	shrine_light.self_modulate.a = shrine_glow*_energy
	lantern_motes.self_modulate.a = mote_strength*flicker
	shrine_motes.self_modulate.a = mote_strength*_energy
	ring_art.modulate = ring_art.modulate.lerp(Color(1.18,1.12,1.22) if ring.highlighted else Color.WHITE,blend)
	ring_light.self_modulate.a = lerpf(ring_light.self_modulate.a,0.18 if ring.highlighted else 0.0,blend)
	watch_art.visible = bool(watch.get("revealed")) and not bool(watch.get("collected"))
	var material := veil.material as ShaderMaterial
	material.set_shader_parameter("room_size",veil.size)
	material.set_shader_parameter("lamp",to_local(cargo.global_position)+Vector2(0,-12))
	material.set_shader_parameter("shrine",to_local(receiver.global_position)+Vector2(0,-15))
	material.set_shader_parameter("lamp_energy",clampf(cargo.modulate.a,0.0,1.0))
	material.set_shader_parameter("shrine_energy",_energy)
	material.set_shader_parameter("darkness",far_bank_darkness)
	material.set_shader_parameter("lamp_radius",lantern_radius)
