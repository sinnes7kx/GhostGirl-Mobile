extends "res://ui/hud.gd"
## Never record a campaign time, grant a reward, or automatically advance this prototype.
func _ready() -> void:
	super._ready()
	_show_hints = true
	_hint.show()

func _on_solved() -> void:
	touch.release_all()
	_title.text = "Relay awakened"
	_hint.text = "Prototype complete · F1 or restart to retry"
	_hint.show()
