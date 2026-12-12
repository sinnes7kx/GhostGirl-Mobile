extends Room
## Reverse ascent: cargo unlocks a right-hand launcher, then the
## player must return left across two elevated galleries.
var latched := false
func _ready() -> void:
	super._ready()
	$Plate.changed.connect(_on_plate)
func _on_plate(pressed: bool) -> void:
	if pressed and $Launcher.launches>0 and $Cargo in $Plate.get_overlapping_bodies():
		latched = true
		$Gate.set_open(true)
		$FirstFlight.enable_catapult()
func _physics_process(_delta: float) -> void:
	if latched and $FirstFlight.launches>0:
		$SecondFlight.enable_catapult()
func _on_exit() -> void:
	if latched and $FirstFlight.launches>0 and $SecondFlight.launches>0:
		super._on_exit()
