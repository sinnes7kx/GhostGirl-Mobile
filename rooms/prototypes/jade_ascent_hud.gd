extends "res://ui/hud.gd"
## Development room: no records, rewards or campaign transitions.
func _ready() -> void:
	super._ready()
	_hint.hide()

func _on_solved() -> void:
	if StopwatchRecords.ROOMS.has(get_parent().scene_file_path.get_file().get_basename()):
		super._on_solved()
		return
	touch.release_all()
	_hint.hide()
