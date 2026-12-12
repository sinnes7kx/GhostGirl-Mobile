extends Room
## Cargo opens access to the second circuit. A fresh summoned stone
## interrupts its beam and powers the living spring and final launcher.
var latched := false
var cargo_ready := false
var beam_ready := false
func _ready() -> void:
	super._ready()
	$Plate.changed.connect(_on_plate)
	$Beam.interrupted.connect(_on_beam)
func _on_plate(pressed: bool) -> void:
	if pressed and $Launcher.launches>0 and $Cargo in $Plate.get_overlapping_bodies():
		cargo_ready = true
		$Gate.set_open(true)
		_update_power()
func _on_beam() -> void:
	beam_ready = true
	_update_power()
func _update_power() -> void:
	if cargo_ready and beam_ready:
		latched = true
		$FirstFlight.player_enabled = true
		$SecondFlight.enable_catapult()
func _on_exit() -> void:
	if latched:
		super._on_exit()
