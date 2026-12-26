extends Node2D
## Presentation only; all art layers are native scene-owned sprites.
@export_range(0.05,1.0,0.01) var light_response_seconds := 0.24
@export_range(0.0,0.8,0.01) var chapel_darkness := 0.62
@export_range(0.0,0.5,0.01) var lantern_glow := 0.23
@export_range(0.0,1.0,0.05) var mote_strength := 0.66
@onready var room := get_parent() as Room
@onready var cargo := room.get_node("Crate") as Crate
@onready var light := cargo.get_node("LanternLight") as LanternLight
@onready var gate := room.get_node("Gate") as Gate
@onready var watch := room.get_node("HiddenWatch") as Node2D
@onready var bars := room.get_node("Gate/Bars") as Sprite2D
@onready var lantern_art := cargo.get_node("PaintedLantern") as Sprite2D
@onready var lamp_glow := cargo.get_node("LanternHalo") as Sprite2D
@onready var high := room.get_node("HighCandles") as CandleSconce
@onready var low := room.get_node("LowCandles") as CandleSconce
@onready var watch_art := watch.get_node("PaintedWatch") as Sprite2D
@onready var veil := $Darkness as ColorRect
@onready var lantern_motes := cargo.get_node("LanternMotes") as CPUParticles2D
var _clock := 0.0

func _ready() -> void:
	set_process(false)
	_initialize.call_deferred()

func _initialize() -> void:
	veil.material = veil.material.duplicate() as ShaderMaterial
	_process(0.0)
	set_process(true)

func _process(delta: float) -> void:
	_clock += delta
	var blend := 1.0-exp(-4.0*delta/maxf(0.01,light_response_seconds))
	var dimensions := bars.texture.get_size()
	var progress := clampf(gate._lift/maxf(1.0,gate.height-20.0),0.0,1.0)
	var cut := minf(progress*dimensions.y,dimensions.y-1.0)
	bars.region_rect = Rect2(0,cut,dimensions.x,dimensions.y-cut)
	bars.visible = progress<0.999
	var flicker := 0.95+0.035*sin(_clock*4.1)+0.015*sin(_clock*7.7)
	lamp_glow.self_modulate.a = lantern_glow*flicker
	lantern_art.modulate = lantern_art.modulate.lerp(Color(1.13,1.06,1.12) if cargo.highlighted else Color.WHITE,blend)
	lantern_motes.self_modulate.a = mote_strength*flicker
	watch_art.visible = bool(watch.get("revealed")) and not bool(watch.get("collected"))
	var material := veil.material as ShaderMaterial
	material.set_shader_parameter("room_size",veil.size)
	material.set_shader_parameter("lamp",to_local(cargo.global_position))
	material.set_shader_parameter("lamp_energy",clampf(cargo.modulate.a,0.0,1.0))
	material.set_shader_parameter("lamp_radius",light.radius)
	material.set_shader_parameter("candle_a",to_local(high.global_position))
	material.set_shader_parameter("candle_b",to_local(low.global_position))
	material.set_shader_parameter("candle_energy",Vector2(high.energy,low.energy))
	material.set_shader_parameter("darkness",chapel_darkness*(1.0-0.35*high.energy*low.energy))
