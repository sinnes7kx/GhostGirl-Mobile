extends Room
## Cargo must travel down the open shaft; the lower receiver alone is not enough.
@onready var player: Player = $Player
@onready var cargo: Crate = $Crate
@onready var plate: PressurePlate = $Plate
@onready var gate: Gate = $Gate
@onready var watch: Node2D = $HiddenWatch

func _ready() -> void:
	super._ready()

func _physics_process(_delta: float) -> void:
	if is_solved:
		return

func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"
