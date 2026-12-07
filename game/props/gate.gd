class_name Gate
extends StaticBody2D
## A portcullis that rises while its plate is pressed. Position is the gate's bottom centre.

@export var plate: NodePath
@export var height := 220.0
@export_range(0.05,5.0,0.05) var animation_duration := 0.6
@export var bars_texture: Texture2D
var is_open := false
var _shape: CollisionShape2D
var _lift := 0.0
var _motion: Tween


func _ready() -> void:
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


func open_gate() -> void:
	set_open(true)

func close_gate() -> void:
	set_open(false)

func set_open(open: bool) -> void:
	if is_open==open:
		return
	GameplayFeedback.play_at(self,"gate",global_position+Vector2(0,-height*0.5),1.0 if open else 0.7)
	is_open = open
	_shape.set_deferred("disabled", open)
	if _motion!=null and _motion.is_valid():
		_motion.kill()
	var target := maxf(0.0,height-20.0) if open else 0.0
	# Continue from the visible position; never let competing tweens fight.
	var duration := maxf(0.025,animation_duration*absf(target-_lift)/maxf(1.0,height-20.0))
	_motion = create_tween()
	_motion.tween_property(self,"_lift",target,duration).set_trans(Tween.TRANS_SINE)
	_motion.parallel().tween_method(func(_v: float) -> void: queue_redraw(),0.0,1.0,duration)


func _draw() -> void:
	var top := -height - _lift
	var r := Rect2(-15, top, 30, height)
	if bars_texture!=null:
		draw_texture_rect(bars_texture,Rect2(-48,top,96,height),false)
		return
	draw_rect(r, Color("2a2430"))
	for x in [-7.0, 0.0, 7.0]:
		draw_line(Vector2(x, top), Vector2(x, top + height), Color("8a7c96"), 2.0)
	for y in [0.25, 0.65]:
		draw_line(Vector2(-15, top + height * y), Vector2(15, top + height * y), Color("c9a96e"), 3.0)
	draw_rect(r, Color("8a7c96"), false, 2.0)
