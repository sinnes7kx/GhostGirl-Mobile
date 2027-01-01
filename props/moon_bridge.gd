extends StaticBody2D
## Solid once revealed. The brief materialization is purely visual.
const FITTINGS := preload("res://art/fittings.gd")
@export var length := 320.0
@export var initially_powered := false
## Rise through it from below and land on top.
@export var one_way := false
var active := false
var mechanically_supported := false
var _reveal := 0.0
var _shape: CollisionShape2D

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_shape = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if _shape==null:
		_shape = CollisionShape2D.new()
		_shape.name = "CollisionShape2D"
		add_child(_shape)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(length,28)
	_shape.shape = rect
	_shape.position = Vector2(length*0.5,14)
	_shape.disabled = true
	_shape.one_way_collision = one_way
	set_process(false)
	if initially_powered:
		set_powered(true)

func dematerialize() -> void:
	set_powered(false)

func materialize() -> void:
	set_powered(true)

func set_powered(powered: bool) -> void:
	var desired := powered or mechanically_supported
	if active == desired:
		return
	active = desired
	GameplayFeedback.play_at(self,"bridge" if active else "spell_miss",global_position+Vector2(length*0.5,0),0.9)
	_reveal = 0.0
	_shape.set_deferred("disabled",not active)
	set_process(active)
	queue_redraw()

func install_support() -> void:
	mechanically_supported = true
	GameplayFeedback.play_at(self,"support",global_position+Vector2(length*0.5,0))
	set_powered(true)
	queue_redraw()

func _process(delta: float) -> void:
	_reveal = minf(1.0,_reveal+delta*3.0)
	queue_redraw()
	if _reveal >= 1.0:
		set_process(false)

func _draw() -> void:
	if not active:
		# Asleep: only a breath of the railing, so the gap still reads as a gap.
		FITTINGS.railing(self,Rect2(0,0,length,28),Color(0.62,0.54,0.92,0.17))
		return
	var glow := Rect2(0,0,length,28).grow_individual(26,24,26,22)
	if mechanically_supported:
		FITTINGS.railing(self,Rect2(0,0,length,28),Color(1.12,0.98,0.84))
		var braces := maxi(1,roundi(length/64.0))
		for i in braces+1:
			FITTINGS.bar(self,Vector2(lerpf(4.0,length-4.0,float(i)/float(braces)),24),22.0,7.0,Color(1.15,1.0,0.86))
		FITTINGS.bar(self,Vector2(0,46),length,7.0,Color(1.15,1.0,0.86),true)
	else:
		draw_texture_rect(FITTINGS.GLOW,glow,false,Color(0.77,0.60,1.0,0.30+0.55*(1.0-_reveal)))
		FITTINGS.railing(self,Rect2(0,0,length,28),Color(1.18,1.10,1.36,0.35+0.65*_reveal))
	# The edge she walks on.
	draw_rect(Rect2(0,0,length,2),Color("e9c88f") if mechanically_supported else Color("e6d8ff"))
