extends Room
## Development-only puzzle: drop the conjured weight through a fragile shelf.
const STONE := preload("res://props/conjured_moonstone.gd")
@onready var shelf: StaticBody2D = $FragileShelf
@onready var plate: PressurePlate = $Plate
@onready var gate: Gate = $Gate
var latched := false

func _ready() -> void:
	super._ready()
	plate.changed.connect(_on_plate)

func _physics_process(_delta: float) -> void:
	if bool(shelf.get("fallen")):
		return
	for child in get_children():
		if child.get_script() != STONE:
			continue
		var stone := child as RigidBody2D
		if not bool(stone.get("released")):
			continue
		var offset := stone.global_position - shelf.global_position
		if absf(offset.x-25.0)<45.0 and absf(offset.y+22.0)<12.0:
			shelf.call("collapse",0.0)

func _on_plate(pressed: bool) -> void:
	if pressed and not latched:
		latched = true
		gate.set_open(true)

## Keep this isolated prototype out of campaign reward/transition handling.
func daily_result() -> void:
	pass

func _on_exit() -> void:
	if latched:
		super._on_exit()
