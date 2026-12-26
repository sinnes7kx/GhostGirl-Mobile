class_name ChainLink
extends HookRing
## A ring let into a chain. The Rose Hook does not swing from it: it draws it along.
signal drawn

func struck(along: Vector2) -> void:
	super.struck(along)
	drawn.emit()
