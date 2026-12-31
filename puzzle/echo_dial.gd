class_name EchoDial
extends Node2D
## Stand here and cast to begin a memory; cast again to end it, wherever she is,
## even falling. She returns to the dial, keepsakes return with her, and the
## memory plays itself out. Position = floor level.
const MAX_TICKS := 40 * 60
const FITTINGS := preload("res://art/fittings.gd")
const GLOW := preload("res://art/effects/moon_glow.tres")
const FACE := preload("res://art/trophies/stopwatch_rose_gold.png")
@export var reach := 58.0
var recording := false
var echo: MemoryEcho
var _tape: Array = []
var _crates := {}
var _origin := Vector2.ZERO
var _clock := 0.0
@onready var player: Player = get_parent().get_node("Player")

func _ready() -> void:
	add_to_group("echo_dial")
	process_physics_priority = 8
	player.faded.connect(cancel)

func in_reach() -> bool:
	return player.is_on_floor() and absf(player.global_position.x - global_position.x) <= reach and absf(player.global_position.y - global_position.y) <= 10.0

func is_powered() -> bool:
	return is_instance_valid(echo)

## Called by the room before an orb is released. True consumes the cast.
func try_cast() -> bool:
	if recording or not in_reach() or _other_recording():
		return false
	begin()
	return true

func _other_recording() -> bool:
	for dial in get_tree().get_nodes_in_group("echo_dial"):
		if dial.get_parent() == get_parent() and dial.recording:
			return true
	return false

func begin() -> void:
	for old in get_tree().get_nodes_in_group("memory_echo"):
		if old.get_parent() == get_parent():
			if player.hook_target == old:
				player.release_hook(false)
			old.queue_free()
	_tape.clear()
	_crates.clear()
	_origin = player.global_position
	for crate: Crate in get_tree().get_nodes_in_group("carryable"):
		if crate.get_parent() == get_parent():
			_crates[crate] = crate.global_position
	recording = true
	GameplayFeedback.play_at(self, "spell_charge", global_position + Vector2(0, -50))

func cancel() -> void:
	recording = false
	_tape.clear()

func finish() -> void:
	recording = false
	player.drop_keepsake()
	player.release_hook(false)
	player.pass_through_glass(_origin, Vector2.ZERO, 0.0)
	for crate: Crate in _crates:
		if not is_instance_valid(crate):
			continue
		crate.set_carried(false)
		PhysicsServer2D.body_set_state(crate.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, _crates[crate]))
		crate.global_position = _crates[crate]
		crate.linear_velocity = Vector2.ZERO
	echo = MemoryEcho.new()
	echo.name = "Echo"
	echo.tape = _tape.duplicate()
	echo.frames = player._sprite.sprite_frames
	echo.clothes = player.AnimationAtlases.clothes_of(player._sprite)
	get_parent().add_child(echo, true)
	GameplayFeedback.play_at(self, "collect", global_position + Vector2(0, -50), 0.9)

func _physics_process(_delta: float) -> void:
	if not recording:
		return
	var sprite := player._sprite
	_tape.append([get_parent().to_local(player.global_position), String(sprite.animation), sprite.frame, sprite.flip_h, sprite.position, sprite.offset, sprite.scale, sprite.rotation])
	if _tape.size() > 12 and Input.is_action_just_pressed("spell") or _tape.size() >= MAX_TICKS:
		player.cancel_cast()
		finish()

func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()

func _draw() -> void:
	var ink := Color("ff9ec4") if recording else Color(0.50, 0.82, 1.0)
	var beat := 0.5 + 0.5 * sin(_clock * (6.0 if recording else 2.0))
	draw_texture_rect(GLOW, Rect2(-reach * 1.3, -22, reach * 2.6, 44), false, Color(ink, 0.34 + 0.2 * beat))
	draw_arc(Vector2(0, 2), reach, PI * 1.02, PI * 1.98, 40, Color(ink, 0.16 + 0.1 * beat), 1.5, true)
	FITTINGS.strut(self, Vector2(0, -98), Vector2(0, -2), 7.0, Color(1.15, 1.02, 1.12))
	FITTINGS.railing(self, Rect2(-reach, -3, reach * 2.0, 14), Color.WHITE)
	draw_line(Vector2(-reach, -3), Vector2(reach, -3), Color(ink, 0.9), 2.0, true)
	var bob := sin(_clock * 1.7) * 3.0
	draw_texture_rect(FACE, Rect2(-22, -142 + bob, 44, 55), false, Color.WHITE)
	draw_texture_rect(GLOW, Rect2(-46, -160 + bob, 92, 92), false, Color(ink, 0.35 + 0.3 * beat * (1.0 if recording else 0.4)))
