extends Room
## Beam power unlocks a repeatable ascent, with overhead rings providing
## alternate aerial recovery rather than requiring a perfect timed swing.
var latched := false
func _ready() -> void:
	super._ready()
	$Beam.interrupted.connect(_on_power)
func _on_power() -> void:
	latched = true
	$Gate.set_open(true)
	$FirstFlight.enable_catapult()
	$SecondFlight.enable_catapult()
func _on_exit() -> void:
	if latched:
		super._on_exit()
