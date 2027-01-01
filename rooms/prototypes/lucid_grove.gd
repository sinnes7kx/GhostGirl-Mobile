extends KitChamber
## The moonstone she conjures hangs still for a breath before it falls. Behind bars
## it is a weight, in the air it is a step, in a wind that lifts only stones it is an
## elevator, and dropped down the well it flies up in the next tower.
@onready var gate: Gate = $Gate

func finishes_off_route() -> bool:
	return not ($ExitGate as Gate).is_open

func puzzle_hint() -> String:
	if not gate.is_open:
		return "Conjure a moonstone: it hangs for a breath and then falls. Bars do not stop her magic."
	if $Player.position.y > 1030.0:
		return "While it hangs, the moonstone bears her weight."
	if $Player.position.y > 500.0:
		return "This wind lifts stones, and never her. What a stone carries is another matter."
	return "What falls far into one portal flies high out of the other."
