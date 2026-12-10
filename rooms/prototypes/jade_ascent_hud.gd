extends "res://ui/hud.gd"
## Development room: no records, rewards or campaign transitions.
func _ready() -> void:
	super._ready()
	_hint.hide()

func _on_solved() -> void:
	touch.release_all()
	_hint.hide()
