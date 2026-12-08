extends RefCounted
## One timing curve for the entire menu family. No control is moved or locked.
const FADE_SECONDS := 0.38
const FEEDBACK := preload("res://ui/menu_feedback.gd")

static func reveal(page: Control, previous: Tween = null, seconds: float = FADE_SECONDS, audible: bool = false) -> Tween:
	if previous!=null and previous.is_valid():
		previous.kill()
	page.modulate.a = 1.0
	if not page.is_visible_in_tree() or seconds<=0.0:
		return null
	if audible:
		FEEDBACK.play_note(page,"veil")
	page.modulate.a = 0.45
	var motion := page.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	motion.tween_property(page,"modulate:a",1.0,seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return motion
