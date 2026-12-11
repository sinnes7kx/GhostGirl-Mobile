extends Room
var latched := false
func _ready() -> void:
	super._ready()
	$Plate.changed.connect(_on_plate)
func _on_plate(pressed: bool) -> void:
	if pressed and $Launcher.launches>0 and $Cargo in $Plate.get_overlapping_bodies():
		latched = true
		$Gate.set_open(true)
func daily_result() -> void:
	pass
func _on_exit() -> void:
	if latched:
		super._on_exit()
