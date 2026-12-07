extends Room
## The receiving shrine responds to a settled lantern, not Ghost Girl's weight.
@onready var lantern: Crate = $Crate
@onready var gate: Gate = $Gate
@onready var receiver: Node2D = $Receiver
@onready var player: Player = $Player
@export var receiver_radius := 105.0
@export var receiver_height_tolerance := 48.0
@export var receiver_settle_speed := 45.0
var _lit := false
var _return_pending := false
@export var lantern_recovery_x := 1390.0
@export var lantern_loss_y := 940.0
@onready var watch: Node2D = $HiddenWatch

func _physics_process(_delta: float) -> void:
	if is_solved:
		return
	# Catch any fast missed throw that escaped the existing pit trigger.
	if not lantern.freeze and not lantern._respawning and lantern.global_position.y>lantern_loss_y:
		lantern.respawn()
	# A throw through the temporarily open gate must never strand the lantern.
	if not lantern.freeze and not lantern._respawning and lantern.global_position.x > gate.global_position.x + 8.0 and not _return_pending:
		_return_pending = true
		_return_lantern.call_deferred()
	watch.update_watch(player, lantern)
	var offset := lantern.global_position - receiver.global_position
	var lit := not lantern.freeze and lantern.modulate.a > 0.95 and absf(offset.x) <= receiver_radius and absf(offset.y) <= receiver_height_tolerance and lantern.linear_velocity.length() < receiver_settle_speed
	_lit = lit
	# Allow retreat from the exit side if light goes out while the player is there.
	var should_open := lit or player.global_position.x > gate.global_position.x + 8.0
	if gate.is_open != should_open:
		gate.set_open(should_open)

func _return_lantern() -> void:
	_return_pending = false
	if is_solved or lantern.freeze or lantern._respawning or lantern.global_position.x <= gate.global_position.x + 8.0:
		return
	var safe := Vector2(lantern_recovery_x, receiver.global_position.y - Crate.SIZE * 0.5 - 2.0)
	PhysicsServer2D.body_set_state(lantern.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, safe))
	lantern.global_position = safe
	lantern.linear_velocity = Vector2.ZERO
	lantern.angular_velocity = 0.0
	lantern.sleeping = false

func puzzle_hint() -> String:
	if _lit:
		return "The lantern lights the far shore. Swing across."
	if player.carried == lantern:
		return "Throw the lantern towards the brass shrine across the gap."
	return "Take the lantern. The far doorway is lost in shadow."

func _on_exit() -> void:
	if _lit:
		super._on_exit()

func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"
