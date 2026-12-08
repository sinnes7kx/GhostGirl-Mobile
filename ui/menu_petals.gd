extends Control
## A handful of original painted rose petals, moving only while the page is visible.
## Input and existing art are untouched; no particle nodes or fullscreen shader.
const SOURCE := preload("res://ui/menu_texture_source.gd")
var _petal: Texture2D
var _clock := 0.0
var _phase := 0.0
var _rng := RandomNumberGenerator.new()
var _seeds: Array[Vector4] = []
var _density := 9

static func attach(parent: Control) -> void:
	if parent.has_node("LivingPetals") or SOURCE.texture("menu_petal")==null:
		return
	var layer := Control.new()
	layer.set_script(load("res://ui/menu_petals.gd"))
	layer.name = "LivingPetals"
	parent.add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	clip_contents = true
	_petal = SOURCE.texture("menu_petal")
	set_density(_density)
	visibility_changed.connect(_visibility)
	_visibility()

func set_density(count: int) -> void:
	_density = clampi(count,1,36)
	_rng.seed = 6317
	_seeds.clear()
	for i in _density:
		_seeds.append(Vector4(_rng.randf_range(0.04,0.96),_rng.randf(),_rng.randf_range(0.48,1.65),_rng.randf_range(0.0,TAU)))
	queue_redraw()

func _visibility() -> void:
	set_process(is_visible_in_tree() and _petal!=null)

func _process(delta: float) -> void:
	_clock += minf(delta,0.1)
	queue_redraw()

func _draw() -> void:
	if _petal==null or size.x<=0.0 or size.y<=0.0:
		return
	var unit := minf(size.x/850.0,size.y/928.0)
	for seed in _seeds:
		var cycle := fposmod(seed.y+_clock*(0.014+seed.z*0.009),1.0)
		var x := fposmod(seed.x+_clock*0.004*seed.z+sin(_clock*0.35+seed.w)*0.024,1.0)*size.x
		var y := (cycle*1.12-0.06)*size.y
		var fade := smoothstep(0.0,0.13,cycle)*(1.0-smoothstep(0.83,1.0,cycle))
		var opacity := fade*(0.18+seed.z*0.20)*smoothstep(0.0,0.05,x/size.x)*(1.0-smoothstep(0.95,1.0,x/size.x))
		var width := 27.0*unit*seed.z
		var height := width*0.46*(0.55+0.45*absf(cos(_clock*0.8+seed.w)))
		draw_set_transform(Vector2(x,y),sin(_clock*0.55+seed.w)*0.85+seed.w)
		draw_texture_rect(_petal,Rect2(-width*0.5,-height*0.5,width,height),false,Color(1.0,0.85,0.94,opacity))
	draw_set_transform(Vector2.ZERO)
