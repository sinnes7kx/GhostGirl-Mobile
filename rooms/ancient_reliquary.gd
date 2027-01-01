extends KitChamber
## One pair of scales. To rise on the west side the far deck must be made heavier; to
## rise on the east side the same stone must be taken away, and something else must
## already be waiting on the deck she left.
@onready var scale_: Node2D = $Scale

func puzzle_hint() -> String:
	if scale_.get("right_down") and $Player.position.y < 1000.0:
		return "She and a crate weigh the same, and the west deck is a little heavier by itself."
	if $Player.position.x > 1060.0:
		return "The stone that lifted her holds this deck down. What could lift it without the stone?"
	return "The heavier deck sinks and the other rises. The seal hooks a stone onto the far one."
