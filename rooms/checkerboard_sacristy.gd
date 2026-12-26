extends Room
## One plate, two floors that are never both real. Weight on the plate wakes the
## dark bridge and dissolves the pale shelf holding the heavy stone. Whatever
## frees the stone must also stay behind to catch it; then the two weights swap.
const BANK := 1102.0
const FAR_BANK := 1537.0
@onready var stone: CharacterBody2D = $HeavyBlock
@onready var crate: Crate = $Crate
@onready var plate: PressurePlate = $Plate
@onready var far_plate: PressurePlate = $FarPlate
@onready var gate: Gate = $Gate
@onready var player: Player = $Player
@onready var watch: Node2D = $HiddenWatch
var _stone_home := Vector2.ZERO
var _crate_home := Vector2.ZERO

func _ready() -> void:
	super._ready()
	_stone_home = stone.position
	_crate_home = crate.position
	add_spell_target($RecallSeal.position, recall_weights, can_recall, true)

func _physics_process(_delta: float) -> void:
	if is_solved:
		return
	watch.update_reveal(player, stone.position.x > FAR_BANK and stone.is_on_floor())

## Only from the first bank, so a recall can never strand her on the far one.
func can_recall() -> bool:
	if is_solved or player.carried != null or player.global_position.x > BANK:
		return false
	return stone.position.distance_to(_stone_home) > 60.0 or crate.position.distance_to(_crate_home) > 60.0

func recall_weights() -> void:
	# The crate leaves the plate first, so the pale shelf is real again before
	# the stone needs it.
	crate.respawn()
	var order := create_tween()
	order.tween_interval(0.35)
	order.tween_callback(_return_stone)

func _return_stone() -> void:
	if stone.position.x > plate.position.x - 80.0 and stone.position.x < plate.position.x + 80.0:
		# It was holding the plate itself: let the shelf wake beneath it.
		stone.set_physics_process(false)
		get_tree().create_timer(0.1, true, true).timeout.connect(stone.set_physics_process.bind(true))
	stone.call("respawn")

func _on_exit() -> void:
	if gate.is_open:
		super._on_exit()

func puzzle_hint() -> String:
	if gate.is_open:
		return "The far doorway is open."
	var stone_home := stone.position.distance_to(_stone_home) < 60.0
	if stone_home:
		return "The plate wakes one floor and dissolves another. Step on it and watch the stone." if not plate.pressed else "The stone only stays while the plate is held. What else could hold it?"
	if stone.position.x > FAR_BANK:
		return "The stone cannot climb the far step. It is more use on the first bank."
	if stone.position.x > BANK - 35.0:
		return "Hop over the stone and push it back to the first bank."
	return "Two weights, two plates. Only one of them can be carried."

func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"
