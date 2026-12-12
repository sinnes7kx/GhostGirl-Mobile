extends Room
## The moon seals command a brass rail. The hook is only available at a dock.
@onready var player: Player = $Player
@onready var ring: HookRing = $Ring
@onready var gate: Gate = $Gate
@onready var watch: Node2D = $HiddenWatch
const PARK := Vector2(1370,300)
const CROSS := Vector2(910,300)
const FINAL := Vector2(1290,300)
var entry_powered := false
var stage := 0 # parked, moving, docked, crossed, returning, lift powered, exit open
var _attached := false

func _ready() -> void:
	super._ready()
	ring.remove_from_group("hook_target")
	add_spell_target($LowerSeal.position,_activate_seal.bind(0),_seal_available.bind(0))
	add_spell_target($WestSeal.position,_activate_seal.bind(1),_seal_available.bind(1))
	add_spell_target($EastSeal.position,_activate_seal.bind(2),_seal_available.bind(2))
	add_spell_target($UpperSeal.position,_activate_seal.bind(3),_seal_available.bind(3))
	player.faded.connect(_reset_route)

func _draw() -> void:
	# The dedicated background node owns the room painting. A root draw
	# would cover negative-z gallery art and the decorative pendulum.
	pass

func _reset_route() -> void:
	_attached = false
	if is_solved:
		return
	stage = 0
	ring.position = PARK
	if ring.is_in_group("hook_target"):
		ring.remove_from_group("hook_target")
	ring.highlighted = false
	$ExitLift.reset_to_bottom()
	if gate.is_open:
		gate.set_open(false)

func _seal_available(index: int) -> bool:
	if is_solved:
		return false
	match index:
		0: return not entry_powered
		1: return entry_powered and stage == 0
		2: return stage == 3 and player.hook_state == Player.Hook.IDLE
		3: return stage == 5
	return false

func _activate_seal(index: int) -> void:
	match index:
		0:
			entry_powered = true
			$EntryLift.powered = true
		1:
			stage = 1
		2:
			stage = 4
			ring.remove_from_group("hook_target")
			ring.highlighted = false
		3:
			stage = 6
			gate.set_open(true)

func _physics_process(delta: float) -> void:
	if is_solved:
		return
	if stage >= 3 and player.is_on_floor() and player.position.y > 1050.0:
		_reset_route()
	if stage == 1:
		ring.position = ring.position.move_toward(CROSS, 220.0 * delta)
		if ring.position.is_equal_approx(CROSS):
			stage = 2
			ring.add_to_group("hook_target")
	elif stage == 2:
		if player.hook_state == Player.Hook.SWINGING and player.hook_target == ring:
			_attached = true
		if _attached and player.is_on_floor() and player.position.x >= 1060.0 and absf(player.position.y - 620.0) < 8.0:
			stage = 3
	elif stage == 4:
		ring.position = ring.position.move_toward(FINAL, 220.0 * delta)
		if ring.position.is_equal_approx(FINAL):
			stage = 5
			$ExitLift.powered = true
	watch.update_reveal(player, stage >= 3 and watch.global_position.distance_to(player.global_position + Vector2(0,-40)) < 150.0)

func _on_exit() -> void:
	if stage == 6 and gate.is_open:
		super._on_exit()

func puzzle_hint() -> String:
	if not entry_powered:
		return "Cast at the lower moon seal to awaken the first lift."
	if player.position.y > 700.0:
		return "Walk onto the brass deck to reach the central gallery."
	match stage:
		0: return "Cast at the west seal to bring the ring over the gap."
		1: return "Wait for the ring to dock."
		2: return "The ring is docked. Swing across."
		3: return "Cast at the east seal to return the ring to its lock."
		4: return "The ring is returning to its lock."
		5: return "Ride the east lift to the upper seal, then cast to open the exit."
	return "The upper door is open."

func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"
