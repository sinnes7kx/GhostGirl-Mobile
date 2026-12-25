class_name MourningVeil
extends Area2D
## Lace nobody can carry anything through. She passes; held or thrown keepsakes
## return to where they first stood. Position is the top-left corner.
const GLOW := preload("res://art/effects/moon_glow.tres")
@export var size := Vector2(34, 200)
var _clock := 0.0
var _flash := 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 | 4
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = size * 0.5
	add_child(shape)

func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body is Crate and not (body as Crate)._respawning:
			_dissolve(body as Crate)
		elif body is Player and (body as Player).carried != null:
			var player := body as Player
			var crate := player.carried
			player.drop_keepsake()
			_dissolve(crate)

func _dissolve(crate: Crate) -> void:
	_flash = 1.0
	GameplayFeedback.play_at(self, "spell_miss", crate.global_position)
	crate.respawn()

func _process(delta: float) -> void:
	_clock += delta
	_flash = move_toward(_flash, 0.0, delta * 1.5)
	queue_redraw()

func _draw() -> void:
	var ink := Color("d9b3ff").lerp(Color("ff9ec4"), _flash)
	draw_texture_rect(GLOW, Rect2(-size.x, -24, size.x * 3.0, size.y + 48), false, Color(ink, 0.26 + _flash * 0.4))
	var threads := maxi(3, int(size.x / 7.0))
	for i in threads:
		var points := PackedVector2Array()
		for k in 13:
			var f := float(k) / 12.0
			points.append(Vector2(lerpf(3.0, size.x - 3.0, float(i) / float(threads - 1)) + sin(_clock * 1.6 + f * 5.0 + float(i)) * 5.0 * f, f * size.y))
		draw_polyline(points, Color(ink, 0.50), 1.4, true)
	var y := 12.0
	while y < size.y:
		draw_arc(Vector2(size.x * 0.5 + sin(_clock * 1.6 + y * 0.02) * 4.0, y), size.x * 0.24, 0, TAU, 16, Color(ink, 0.45), 1.2, true)
		y += 26.0
	draw_rect(Rect2(-6, -6, size.x + 12, 8), Color("8d745f"))
