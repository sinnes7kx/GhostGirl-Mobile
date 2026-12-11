extends Room

const STONE := preload("res://props/conjured_moonstone.gd")
const GLOW := preload("res://art/effects/moon_glow.tres")
var latched := false
var bounced_stone := false
var _launched_stone: WeakRef
var _spores := 0.0

func _ready() -> void:
	super._ready()
	$Mushroom.bounced.connect(_on_bounced)

func _on_bounced(body: Node2D) -> void:
	if body.get_script() == STONE:
		_launched_stone = weakref(body)
		bounced_stone = true

func _physics_process(_delta: float) -> void:
	if latched or _launched_stone == null:
		return
	var stone := _launched_stone.get_ref() as RigidBody2D
	if not is_instance_valid(stone) or not $Plate.overlaps_body(stone):
		return
	# A flyover should not count. The stone has to settle against the floor.
	var extent: Vector2 = stone.get("extent")
	if absf(stone.global_position.y + extent.y * 0.5 - $Plate.global_position.y) > 3.0 or absf(stone.linear_velocity.y) > 30.0:
		return
	latched = true
	$Gate.set_open(true)
	$CrownMushroom.player_enabled = true
	GameplayFeedback.play_at($CrownMushroom, "spell_charge", $CrownMushroom.global_position, 0.65, false)

func _process(delta: float) -> void:
	_spores += delta
	queue_redraw()

func _draw() -> void:
	for i in 28:
		var x := fposmod(float(i * 181) + _spores * (8.0 + float(i % 4)), 1280.0)
		var y := 55.0 + fposmod(float(i * 89) - _spores * 8.0, 545.0) + sin(_spores + i) * 7.0
		draw_circle(Vector2(x,y),1.2 + float(i % 3) * 0.5,Color(0.68,0.82,1.0,0.17 + sin(_spores * 1.5 + i) * 0.10),true,-1.0,true)
	if not latched:
		var mark := Vector2(405,485)
		var alpha := 0.62 + sin(_spores * 2.0) * 0.14
		var tint := Color(0.78,0.65,1.0,alpha)
		draw_texture_rect(GLOW,Rect2(mark - Vector2(33,14),Vector2(66,28)),false,tint)
		draw_polyline(PackedVector2Array([mark + Vector2(-9,0),mark + Vector2(0,-7),mark + Vector2(9,0),mark + Vector2(0,4),mark + Vector2(-9,0)]),tint,1.5,true)

func daily_result() -> void:
	pass

func _on_exit() -> void:
	if latched:
		super._on_exit()
