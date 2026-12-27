class_name KitChamber
extends Room
## A room built from kit pieces. Its size is given in 64-pixel tiles; the outer
## walls, ceiling, camera limits and the drop below come with it.
@export var tiles := Vector2i(20, 12)

func _ready() -> void:
	var extent := tiles * 64
	bounds = Rect2i(Vector2i.ZERO, extent)
	self_modulate.a = 0.0  # the Backdrop piece paints the wall
	_shell("WallLeftEdge", Rect2(-64, -512, 64, extent.y + 1024))
	_shell("WallRightEdge", Rect2(extent.x, -512, 64, extent.y + 1024))
	_shell("WallTopEdge", Rect2(-64, -64, extent.x + 128, 64))
	var abyss := Zone.new()
	abyss.name = "Abyss"
	abyss.position = Vector2(-64, extent.y + 64)
	abyss.size = Vector2(extent.x + 128, 128)
	add_child(abyss)
	var beams := false
	var network := false
	for child in get_children():
		beams = beams or child is MoonEmitter
		network = network or child is MoonlightNetwork
		if child is MoonLift and child.has_method("request_landing"):
			add_lift_receivers(child as MoonLift)
	if beams and not network:
		add_child(MoonlightNetwork.new())
	super()

func _shell(title: String, rect: Rect2) -> void:
	var block := Block.new()
	block.name = title
	block.position = rect.position
	block.size = rect.size
	block.look = Block.Look.WALL
	add_child(block)
