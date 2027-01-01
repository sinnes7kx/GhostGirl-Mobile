extends KitChamber
## One lamp and one road of light, and three floors that want them. The glass takes
## the light, the road and whoever walks on it to one place at a time; the exit needs
## the light too, so what was borrowed to cross must be given back.
@onready var gate: Gate = $Gate

func _ready() -> void:
	super()
	# Beside the lamp there is always a way to send the light to the gallery again.
	add_spell_target(Vector2(560, 1146), $GlassGallery.receive_moonlight, func() -> bool: return not $GlassGallery.open, true)

func puzzle_hint() -> String:
	if gate.is_open:
		return "The light is back where it belongs, and the gate is open."
	if not $Plate.pressed:
		return "The road of light goes wherever the glass sends it, and so does she. The crown wants a weight."
	return "The light that carried her across is the light the exit is waiting for. Give it back."
