extends KitChamber
## Two towers joined by a pair of portals, and floors that are woven on one side
## whenever they are unravelled on the other. Every fall throws her higher in the
## far tower, so the only way up is down. The same seal is a trapdoor for the weight.
@onready var player: Player = $Player
@onready var gate: Gate = $Gate

## True while the floors of the west tower are woven.
func west_woven() -> bool:
	return ($Seal as MoonSwitch).is_powered()

func puzzle_hint() -> String:
	if gate.is_open:
		return "The gate stands open, high in the far tower. A longer fall flies higher."
	if ($Weight as HangingLoad).is_cut:
		return "The weight rests on woven moonlight. The seal that wove it can let it go."
	return "One seal weaves every floor of this tower, and unravels the other tower's."
