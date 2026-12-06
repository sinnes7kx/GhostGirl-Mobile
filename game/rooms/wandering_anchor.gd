extends Room
## The moon seals command a brass rail. The hook is only available at a dock.
@onready var player: Player = $Player
@onready var ring: HookRing = $Ring
@onready var gate: Gate = $Gate
@onready var watch: Node2D = $HiddenWatch
const PARK := Vector2(1370,300)
const CROSS := Vector2(910,300)
const FINAL := Vector2(1290,300)
var stage := 0 # parked, moving to crossing, ready, crossing complete, returning, open
var _attached := false

func _ready() -> void:
	super._ready()
	ring.remove_from_group("hook_target")
	player.moon_spell_cast.connect(_on_spell)
	player.faded.connect(func() -> void: _attached = false)

func _hits(origin: Vector2, direction: int, seal: Node2D) -> bool:
	var offset := seal.global_position - origin
	return offset.length() <= 145.0 and absf(offset.y) <= 65.0 and offset.x * direction >= -12.0

func _on_spell(origin: Vector2, direction: int) -> void:
	if is_solved:
		return
	if stage == 0 and _hits(origin, direction, $WestSeal):
		stage = 1
	elif stage == 3 and _hits(origin, direction, $EastSeal) and player.hook_state == Player.Hook.IDLE:
		stage = 4
		ring.remove_from_group("hook_target")
		ring.highlighted = false

func _physics_process(delta: float) -> void:
	if is_solved:
		return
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
			gate.set_open(true)
	watch.update_reveal(player, stage >= 3 and watch.global_position.distance_to(player.global_position + Vector2(0,-40)) < 150.0)

func _on_exit() -> void:
	if stage == 5 and gate.is_open:
		super._on_exit()

func puzzle_hint() -> String:
	match stage:
		0: return "Cast at the west seal to bring the ring over the gap."
		1: return "Wait for the ring to dock."
		2: return "The ring is docked. Swing across."
		3: return "Cast at the east seal to return the ring to its lock."
		4: return "The ring is returning to its lock."
	return "The east door is open."

func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"
