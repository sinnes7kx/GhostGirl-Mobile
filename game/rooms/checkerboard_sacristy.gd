extends Room
## Push the stone to the brass socket. Its weight latches the gate and releases the fragile bridge.
var mechanism_latched := false
@onready var stone: CharacterBody2D = $HeavyBlock
@onready var plate: PressurePlate = $Plate
@onready var gate: Gate = $Gate
@onready var player: Player = $Player
@onready var watch: Node2D = $HiddenWatch

func _ready() -> void:
	super._ready()

func _physics_process(_delta: float) -> void:
	if is_solved:
		return
	if not mechanism_latched and plate.pressed and stone.is_on_floor() and absf(stone.position.x - plate.position.x) <= 23.0:
		mechanism_latched = true
		stone.set("latched", true)
		gate.set_open(true)
		for i in 6:
			get_node("Tile%d" % i).collapse(0.10 + i * 0.11)
	watch.update_reveal(player, mechanism_latched and watch.global_position.distance_to(player.global_position + Vector2(0, -40)) <= 150.0)

func _on_exit() -> void:
	if mechanism_latched and gate.is_open:
		super._on_exit()

func puzzle_hint() -> String:
	if not mechanism_latched:
		return "Push the carved stone onto the brass plate."
	if player.global_position.x < 760.0:
		return "The stone is locked. Hop over it, then swing across the fallen tiles."
	return "The far doorway is open."

func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"
