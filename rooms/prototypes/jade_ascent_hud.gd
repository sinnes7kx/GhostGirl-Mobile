extends "res://ui/hud.gd"
## Campaign HUD with room-specific visual guidance.
func _ready() -> void:
	super._ready()
	_hint.hide()

func _on_solved() -> void:
	super._on_solved()
