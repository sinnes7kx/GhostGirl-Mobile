extends StaticBody2D
## Each tile has independent collision and a falling animation.
@export var tile_index := 0
var _shape: CollisionShape2D
var _sprite: Sprite2D
var fallen := false
func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(50, 20)
	_shape.shape = rect
	_shape.position = Vector2(25, 10)
	add_child(_shape)
	_sprite = Sprite2D.new()
	var path := "res://art/clockwork_nave/tile_%d.png" % tile_index
	if ResourceLoader.exists(path):
		_sprite.texture = load(path) as Texture2D
	else:
		var fallback := Image.create(75, 48, false, Image.FORMAT_RGBA8)
		fallback.fill(Color("514653"))
		_sprite.texture = ImageTexture.create_from_image(fallback)
	_sprite.centered = false
	_sprite.position = Vector2(0, -84) if _sprite.texture.get_height() == 192 else Vector2(0, -32)
	_sprite.scale = Vector2(2.0/3.0, 2.0/3.0)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_sprite)
func collapse(delay: float) -> void:
	if fallen:
		return
	fallen = true
	var t := create_tween()
	t.tween_interval(delay)
	t.tween_callback(func() -> void: GameplayFeedback.play_at(self,"crumble",global_position,1.0))
	t.tween_callback(func() -> void: _shape.set_deferred("disabled", true))
	t.tween_property(_sprite, "position:y", 240.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_sprite, "modulate:a", 0.0, 0.7)
