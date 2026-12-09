extends Room
## One counterweight, two competing sockets. Socket A permits a permanent
## lift release; socket B supplies the final seal. No deadlines.
var lift_released := false
var seal_released := false
var _recovering := false
var _a_live := false
var _b_live := false
@onready var player: Player = $Player
@onready var cargo: Crate = $Counterweight
@onready var a: PressurePlate = $SocketA
@onready var b: PressurePlate = $SocketB
@onready var lift = $Lift
@onready var gate: Gate = $Gate
@onready var watch: Node2D = $HiddenWatch

func _ready() -> void:
	super._ready()
	$LiftSeal.unlocked = false
	$ExitSeal.unlocked = false
	$LiftSeal.illuminated.connect(_release_lift)
	$ExitSeal.illuminated.connect(_release_seal)
	add_lift_receivers(lift)

func _release_lift() -> void:
	if _a_live:
		lift_released = true
		lift.powered = true

func _release_seal() -> void:
	if _b_live and lift_released:
		seal_released = true

func _socket_live(socket: PressurePlate) -> bool:
	return socket.pressed and not cargo.freeze and not _recovering and cargo.modulate.a>0.95 and cargo.linear_velocity.length()<35.0 and absf(cargo.global_position.x-socket.global_position.x)<55.0 and absf(cargo.global_position.y-(socket.global_position.y-22.0))<12.0

func _cargo_outside_room() -> bool:
	# A normal throw can rise above the lower gallery. Both galleries and
	# the lift shaft are valid cargo space; only recover truly lost cargo.
	return not Rect2(bounds).grow(Crate.SIZE).has_point(cargo.global_position)

func _physics_process(_delta: float) -> void:
	if is_solved:
		return
	if _recovering and cargo.global_position.distance_to(cargo._home)<60.0 and cargo.modulate.a>0.95:
		_recovering = false
	if not cargo.freeze and not _recovering and (_cargo_outside_room()):
		_recovering = true
		cargo.respawn()
	_a_live = _socket_live(a)
	_b_live = _socket_live(b)
	if $LiftSeal.unlocked!=_a_live:
		$LiftSeal.unlocked = _a_live
		$LiftSeal.queue_redraw()
	var upper_live := _b_live and lift_released
	if $ExitSeal.unlocked!=upper_live:
		$ExitSeal.unlocked = upper_live
		$ExitSeal.queue_redraw()
	var open := seal_released and upper_live
	if gate.is_open!=open:
		gate.set_open(open)
	$Catapult.powered = upper_live and seal_released
	$CargoCatapult.powered = lift_released
	var high := player.is_on_floor() and absf(player.global_position.y-430.0)<8.0
	watch.update_reveal(player,high and upper_live and seal_released)

func _on_exit() -> void:
	if lift_released and seal_released and _b_live and gate.is_open:
		super._on_exit()

func puzzle_hint() -> String:
	if not lift_released:
		return "Set the weight on the first socket. Its light awakens the lift seal."
	if not _b_live and cargo.global_position.y<900.0:
		return "Both sockets are downstairs. Carry the weight back down on the lift."
	if not _b_live:
		return "The lift remembers its release. Cast from a distance at the loaded catapult, or carry the weight to the other socket."
	if not seal_released:
		return "Recall the lift with moonlight and awaken the upper seal."
	return "The exit is open. The old alcove above the gallery holds a secret."
