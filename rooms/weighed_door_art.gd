extends Node2D
const PROP_PAINT := preload("res://art/biome_prop_paint.gd")
## Scene-owned art only: no runtime-created architectural sprites or collision.
## The original puzzle stays intact. Move/replace the visible nodes in Godot.
@export_range(0.05,0.6,0.01) var plate_response_seconds := 0.18
@export_range(0.0,1.0,0.05) var anchor_highlight := 0.22
@onready var gate := get_node("../Gate") as Gate
@onready var plate := get_node("../Plate") as PressurePlate
@onready var crate := get_node("../Crate") as Crate
@onready var bars := get_node("../Gate/Bars") as Sprite2D
@onready var plate_art := get_node("../Plate/PaintedPlate") as Sprite2D
@onready var plate_light := get_node("../Plate/ContactLight") as Sprite2D
@onready var crate_art := get_node("../Crate/PaintedCrate") as Sprite2D
@export_range(0.0,0.3,0.01) var near_drift := 0.05
@onready var near_spikes := $SpikesFront as Sprite2D
@onready var _spikes_rest: float = near_spikes.position.x
var _rings: Array[HookRing] = []
var _plate_rest := Vector2.ZERO
var _plate_energy := 0.0

func _ready() -> void:
	# EnvironmentArt precedes the optional SecretRing in the scene tree.
	# Resolve both imported ring textures after every sibling has run _ready.
	set_process(false)
	_initialize.call_deferred()

func _initialize() -> void:
	PROP_PAINT.apply_sprite(crate_art,"weight",crate.prop_biome,44.0)
	PROP_PAINT.apply_sprite(plate_art,"plate",plate.prop_biome,plate.width)
	PROP_PAINT.apply_sprite(bars,"gate",gate.prop_biome,gate.height)
	_plate_rest = plate_art.position
	for path in ["../Ring","../SecretRing"]:
		var ring := get_node(path) as HookRing
		_rings.append(ring)
		# Prefer the user-supplied silver artwork when it exists; honor the
		# ring Inspector overrides, without changing any latch coordinates.
		var face := ring.get_node("PaintedRing") as Sprite2D
		face.texture = ring._ring_texture
		if face.texture!=null:
			var size := face.texture.get_size()
			face.set_meta("fit",minf(42.0/size.x,44.0/size.y))
	_process(0.0)
	set_process(true)

func _process(delta: float) -> void:
	if not is_instance_valid(gate):
		return
	var tex_size := bars.texture.get_size()
	var progress := clampf(gate._lift/maxf(1.0,gate.height-20.0),0.0,1.0)
	var cut := minf(progress*tex_size.y,tex_size.y-1.0)
	bars.region_rect = Rect2(0,cut,tex_size.x,tex_size.y-cut)
	bars.visible = progress<0.999
	# Frame-rate independent, restrained light response.
	var blend := 1.0-exp(-delta/maxf(0.01,plate_response_seconds)*4.0)
	_plate_energy = lerpf(_plate_energy,1.0 if plate.pressed else 0.0,blend)
	plate_art.position = _plate_rest+Vector2(0,3.0*_plate_energy)
	plate_art.modulate = Color.WHITE.lerp(Color(1.14,1.05,0.93),_plate_energy)
	plate_light.self_modulate.a = 0.18*_plate_energy
	crate_art.modulate = crate_art.modulate.lerp(Color(1.13,1.06,1.17) if crate.highlighted else Color.WHITE,blend)
	# The near spikes slide a little against the room: they stand between it and her audience.
	var view := get_viewport().get_camera_2d()
	if view!=null:
		near_spikes.position.x = _spikes_rest+clampf((_spikes_rest+145.0-view.get_screen_center_position().x)*near_drift,-10.0,10.0)
	for ring in _rings:
		var face := ring.get_node("PaintedRing") as Sprite2D
		var glow := ring.get_node("FocusLight") as Sprite2D
		face.transform = ring.ring_transform()*Transform2D(0.0,Vector2.ONE*face.get_meta("fit",0.15),0.0,Vector2.ZERO)
		face.modulate = face.modulate.lerp(Color(1.18,1.12,1.22) if ring.highlighted else Color.WHITE,blend)
		glow.self_modulate.a = lerpf(glow.self_modulate.a,anchor_highlight if ring.highlighted else 0.0,blend)
