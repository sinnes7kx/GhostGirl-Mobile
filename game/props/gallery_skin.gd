@tool
class_name GallerySkin
extends Node2D
## Visual layer only. The Block parent owns physics and editable dimensions.
## Each pixel uses the same scale on both axes. Repeat/crop, never squeeze.
@export_range(0.15,2.0,0.01) var art_scale := 0.55
@onready var deck := $Deck as Sprite2D
@onready var foundation := $Foundation as Sprite2D
var _last_size := Vector2(-1,-1)
var _last_scale := -1.0
func _ready() -> void:
	refresh()
	set_process(true)

func _process(_delta: float) -> void:
	var block := get_parent() as Block
	if block!=null and (block.size!=_last_size or not is_equal_approx(art_scale,_last_scale)):
		refresh()

func refresh() -> void:
	var block := get_parent() as Block
	if block==null or not is_instance_valid(deck) or not is_instance_valid(foundation):
		return
	var dimensions := block.size
	var factor := maxf(0.01,art_scale)
	_last_size = dimensions
	_last_scale = factor
	if deck.texture==null:
		return
	var cap_height := minf(dimensions.y,float(deck.texture.get_height())*factor)
	_configure(deck,Vector2.ZERO,Vector2(dimensions.x,cap_height),factor)
	_configure(foundation,Vector2(0,cap_height),Vector2(dimensions.x,maxf(0.0,dimensions.y-cap_height)),factor)

func _configure(sprite: Sprite2D,at: Vector2,dimensions: Vector2,factor: float) -> void:
	sprite.position = at
	sprite.scale = Vector2.ONE*factor
	sprite.region_rect = Rect2(Vector2.ZERO,dimensions/factor)
	sprite.visible = sprite.texture!=null and dimensions.x>0.0 and dimensions.y>0.0
