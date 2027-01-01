class_name Gate
extends StaticBody2D
## A portcullis. `is_open` says whether what it waits for is done; the bars then glow and
## rise as she comes near. Position is the gate's bottom centre.

@export var plate: NodePath
@export var height := 220.0
## Open bars: they stop her, crates and the hook, but not moonlight or what she conjures.
@export var bars := false
@export_range(0.05,5.0,0.05) var animation_duration := 0.6
@export var bars_texture: Texture2D
@export var retract_into_floor := false
## How close she must be for an unlocked gate to rise; 0 raises it at once.
@export_range(0.0,1200.0,10.0) var approach_distance := 300.0
@export_enum("Gothic","Aztec") var prop_biome := "Gothic"
## Oblique presentation: compress across the doorway and shear its depth axis.
## Collision remains vertical and unchanged. Zero preserves frontal authored art.
@export_range(-35.0,35.0,1.0) var perspective_degrees := 24.0
const LIGHT := preload("res://effects/interaction_light.gd")
const PAINT := preload("res://art/biome_prop_paint.gd")
var _gate_paint: Texture2D
var is_open := false
var _shape: CollisionShape2D
var _lift := 0.0
var _motion: Tween
var raised := false             ## the bars are up, or on their way
var _glow: Node2D
var _ready_light := 0.0
var _clock := 0.0


func _ready() -> void:
	if bars:
		collision_layer = 8
	_gate_paint = PAINT.art("gate",prop_biome,bars_texture)
	_shape = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if _shape==null:
		_shape = CollisionShape2D.new()
		_shape.name = "CollisionShape2D"
		add_child(_shape)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(30, height)
	_shape.shape = rect
	_shape.position = Vector2(0, -height / 2.0)
	var p := get_node_or_null(plate) as PressurePlate
	if p:
		p.changed.connect(set_open)
	_glow = Node2D.new()
	_glow.name = "ReadyGlow"
	_glow.z_index = 1
	var light := CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = light
	_glow.draw.connect(_draw_ready)
	add_child(_glow)
	set_physics_process(false)
	set_process(false)


func open_gate() -> void:
	set_open(true)

func close_gate() -> void:
	set_open(false)

func set_open(open: bool) -> void:
	if is_open==open:
		return
	is_open = open
	set_process(true)
	if open and not _near():
		# Done, but she is elsewhere: say so, and wait for her.
		GameplayFeedback.play_at(self,"gate_ready",global_position+Vector2(0,-height*0.5),1.0,false)
		set_physics_process(true)
		return
	set_physics_process(false)
	if open or raised:
		_raise(open)

func _physics_process(_delta: float) -> void:
	if _near():
		set_physics_process(false)
		_raise(true)

func _near() -> bool:
	var player := get_parent().get_node_or_null("Player") as Node2D if get_parent()!=null else null
	if player==null or approach_distance<=0.0:
		return true
	var to := player.global_position-global_position
	return Vector2(to.x,to.y-clampf(to.y,-height,0.0)).length()<=approach_distance

func _raise(open: bool) -> void:
	raised = open
	GameplayFeedback.play_at(self,"gate",global_position+Vector2(0,-height*0.5),1.0 if open else 0.7)
	_shape.set_deferred("disabled",open and not retract_into_floor)
	if _motion!=null and _motion.is_valid():
		_motion.kill()
	var travel := height if retract_into_floor else maxf(0.0,height-20.0)
	var target := travel if open else 0.0
	# Continue from the visible position; never let competing tweens fight.
	var duration := maxf(0.025,animation_duration*absf(target-_lift)/maxf(1.0,travel))
	_motion = create_tween()
	if retract_into_floor:
		_motion.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_motion.tween_property(self,"_lift",target,duration).set_trans(Tween.TRANS_SINE)
	_motion.parallel().tween_method(_update_motion,0.0,1.0,duration)
	if retract_into_floor and open:
		_motion.tween_callback(func() -> void: _shape.set_deferred("disabled",true))


func _update_motion(_progress: float) -> void:
	if retract_into_floor:
		_shape.position.y = -height * 0.5 + _lift
	queue_redraw()


## A held breath of rose-gold light behind the bars, and motes rising where she may pass.
func _process(delta: float) -> void:
	_clock += delta
	var target := 1.0 if is_open and not raised else (0.45 if raised else 0.0)
	_ready_light = LIGHT.approach(_ready_light,target,delta,0.45)
	_glow.queue_redraw()
	if _ready_light<=0.0 and target<=0.0:
		set_process(false)

func _draw_ready() -> void:
	if _ready_light<=0.0:
		return
	var warm := Color("ffc58f")
	var breath := 0.8+0.2*sin(_clock*2.6)
	LIGHT.halo(_glow,Vector2(0,-height*0.5),Vector2(170,height*1.35),warm,_ready_light*breath*0.34)
	LIGHT.halo(_glow,Vector2(0,-4),Vector2(190,40),warm,_ready_light*breath*0.5)
	for i in 9:
		var u := fposmod(_clock*0.23+float(i)*0.618,1.0)
		var at := Vector2(sin(float(i)*2.4+_clock*0.9)*34.0,-height*0.92*u)
		LIGHT.halo(_glow,at,Vector2.ONE*(7.0+4.0*sin(float(i))),Color("ffe4c8"),_ready_light*sin(u*PI)*0.8)


func _draw() -> void:
	var image := _gate_paint if _gate_paint!=null else PAINT.art("gate",prop_biome,bars_texture)
	var offset := -_lift if retract_into_floor else _lift
	var rect := Rect2(-48,-height-offset,96,height)
	if bars_texture==null and PAINT.installed("gate",prop_biome)==image:
		rect = PAINT.gate_rect(image,height,offset)
	var angle := deg_to_rad(perspective_degrees)
	# Transform only the paint, about the gate floor anchor. Vertical bars
	# remain upright; horizontal rails recede diagonally into the scene.
	var view := Transform2D(Vector2(cos(angle)*0.68,sin(angle)*0.42),Vector2(0,1),Vector2.ZERO)
	if is_zero_approx(angle):
		view = Transform2D.IDENTITY
	draw_set_transform_matrix(view)
	if not retract_into_floor:
		draw_texture_rect(image,rect,false)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	var visible_height := height - _lift
	if visible_height > 0.0:
		rect.size.y = visible_height
		var source := Rect2(Vector2.ZERO,Vector2(image.get_width(),image.get_height()*visible_height/height))
		draw_texture_rect_region(image,rect,source)

	draw_set_transform_matrix(Transform2D.IDENTITY)
