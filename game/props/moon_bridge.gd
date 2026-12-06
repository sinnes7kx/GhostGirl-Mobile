extends StaticBody2D
## Solid once revealed. The brief materialization is purely visual.
@export var length := 320.0
@export var initially_powered := false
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
		for x in range(0,int(length),24):
			draw_line(Vector2(x,5),Vector2(x+10,5),Color(0.62,0.51,0.77,0.18),1.0,true)
		return
	draw_rect(Rect2(0,0,length,28),Color("322a48"))
	draw_rect(Rect2(0,0,length,6),Color("d4b481") if mechanically_supported else Color("c6b5ec"))
	for x in range(0,int(length),32):
		var w := minf(32.0,length-float(x))
		draw_rect(Rect2(x+1,7,w-2,19),Color("77658f"))
		draw_line(Vector2(x+3,10),Vector2(x+w-4,24),Color("b5a2d0"),1.0,true)
	draw_line(Vector2(0,28),Vector2(length,28),Color("9480ba"),2.0,true)
	if mechanically_supported:
		for x in range(0,int(length),64):
			var end := minf(float(x)+64.0,length)
			draw_line(Vector2(x,28),Vector2((float(x)+end)*0.5,50),Color("b79a71"),4,true)
			draw_line(Vector2((float(x)+end)*0.5,50),Vector2(end,28),Color("b79a71"),4,true)
	else:
		draw_rect(Rect2(0,-5,length,10),Color(0.8,0.62,1.0,0.12+0.25*(1.0-_reveal)))
