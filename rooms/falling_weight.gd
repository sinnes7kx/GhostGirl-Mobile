extends Room
## Cargo must travel down the open shaft; the lower receiver alone is not enough.
@onready var player: Player = $Player
@onready var cargo: Crate = $Crate
@onready var plate: PressurePlate = $Plate
@onready var gate: Gate = $Gate
@onready var watch: Node2D = $HiddenWatch
var cargo_descended := false
var receiver_latched := false
var _previous_cargo := Vector2.ZERO

func _ready() -> void:
	super._ready()
	_previous_cargo = cargo.position
	$MoonLift.powered = true

func _physics_process(_delta: float) -> void:
	if is_solved:
		return
	if not cargo.freeze and cargo.modulate.a > 0.95 and _previous_cargo.y < 575.0 and cargo.position.y >= 575.0 and cargo.position.x >= 665.0 and cargo.linear_velocity.y > 0.0:
		cargo_descended = true
	_previous_cargo = cargo.position
	if not receiver_latched and cargo_descended and plate.pressed and not cargo.freeze and cargo.linear_velocity.length() < 45.0 and absf(cargo.position.x - plate.position.x) <= plate.width * 0.5:
		receiver_latched = true
		cargo.freeze = true
		cargo.remove_from_group("carryable")
		cargo.remove_from_group("hook_target")
		cargo.highlighted = false
		gate.set_open(true)
	watch.update_reveal(player, receiver_latched and watch.global_position.distance_to(player.global_position + Vector2(0,-40)) < 150.0)

func _on_exit() -> void:
	if receiver_latched and gate.is_open:
		super._on_exit()

func puzzle_hint() -> String:
	if receiver_latched:
		return "The lower lock is open. Follow the gallery."
	if player.position.y > 650.0:
		return "The weight must fall through the opening. Use the return lift if needed."
	return "Throw the weight through the floor opening to the receiver below."

func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"
