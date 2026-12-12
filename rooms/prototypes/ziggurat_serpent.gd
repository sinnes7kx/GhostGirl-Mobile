extends Room
## A real moon projectile fires a loaded stone cradle. The receiving
## socket remembers the cargo and unlocks repeatable traversal.
var latched := false
func _ready() -> void:
	super._ready()
	$Plate.changed.connect(_on_plate)
func _on_plate(pressed: bool) -> void:
	if pressed and $Launcher.cargo_launches>0 and $Cargo in $Plate.get_overlapping_bodies():
		latched = true
		$Gate.set_open(true)
		$FirstFlight.enable_catapult()
		$SecondFlight.enable_catapult()
func _on_exit() -> void:
	if latched:
		super._on_exit()
