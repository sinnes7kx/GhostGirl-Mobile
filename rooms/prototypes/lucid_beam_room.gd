extends Room
var latched := false
func _ready() -> void:
	super._ready()
	$Beam.interrupted.connect(_on_interrupted)
func _on_interrupted() -> void:
	latched = true
	$Gate.set_open(true)
func daily_result() -> void:
	pass
func _on_exit() -> void:
	if latched:
		super._on_exit()
