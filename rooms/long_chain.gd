extends Room
## Wing finale: transport a counterweight, swing east, ascend, then swing west.
@onready var player: Player = $Player
@onready var plate: PressurePlate = $Plate
@onready var weight: Crate = $Crate
@onready var lift: MoonLift = $MoonLift
@onready var lower_ring: HookRing = $LowerRing
@onready var upper_ring: HookRing = $UpperRing
@onready var gate: Gate = $Gate
@onready var watch: Node2D = $HiddenWatch
var counterweight_ready := false
var lower_crossed := false
var upper_crossed := false
var upper_revealed := false
## Up over the broken end of the catwalk straight from the lower ring: no counterweight, lift or seal.
var skipped := false
var _lower_attached := false
var _upper_attached := false

func _ready() -> void:
	super._ready()
	upper_ring.hide()
	add_spell_target($MoonSeal.position,_reveal_upper,func() -> bool: return not is_solved and lower_crossed and counterweight_ready and not upper_revealed)
	player.faded.connect(_on_faded)

func _on_faded() -> void:
	_lower_attached = false
	_upper_attached = false

func _reveal_upper() -> void:
	upper_revealed = true
	upper_ring.show()

func _physics_process(_delta: float) -> void:
	if is_solved:
		return
	if not counterweight_ready and plate.pressed and not weight.freeze and weight.linear_velocity.length() < 45.0 and absf(weight.position.x - plate.position.x) <= 100.0:
		counterweight_ready = true
		weight.freeze = true
		weight.remove_from_group("carryable")
		weight.remove_from_group("hook_target")
		weight.highlighted = false
	if player.hook_state == Player.Hook.SWINGING:
		if player.hook_target == lower_ring:
			_lower_attached = true
		elif player.hook_target == upper_ring:
			_upper_attached = true
	if _lower_attached and player.is_on_floor() and player.position.x >= 1060.0 and absf(player.position.y - 850.0) < 8.0:
		lower_crossed = true
	if counterweight_ready and lower_crossed:
		lift.powered = true
	# Once upstairs, the lower anchor stays visible but cannot steal targeting.
	# Returning to the lower floor re-enables it, including after a missed swing.
	if lower_crossed and player.position.y < 600.0:
		if lower_ring.is_in_group("hook_target"):
			lower_ring.remove_from_group("hook_target")
	else:
		if not lower_ring.is_in_group("hook_target"):
			lower_ring.add_to_group("hook_target")
	var tether := player.hook_target == upper_ring and player.hook_state != Player.Hook.IDLE
	upper_ring.visible = upper_revealed or tether
	if _upper_attached and player.is_on_floor() and player.position.x <= 760.0 and absf(player.position.y - 390.0) < 8.0:
		upper_crossed = true
		if not gate.is_open:
			gate.set_open(true)
	if _lower_attached and not lift.powered and player.is_on_floor() and player.position.x <= 680.0 and absf(player.position.y - 390.0) < 8.0:
		skipped = true
		if not gate.is_open:
			gate.set_open(true)
	if player.position.y > 700.0 and not tether:
		_upper_attached = false
	watch.update_reveal(player, lower_crossed)

func _on_exit() -> void:
	if skipped or (counterweight_ready and lower_crossed and upper_crossed and gate.is_open):
		super._on_exit()

func finishes_off_route() -> bool:
	return skipped and not upper_crossed

func puzzle_hint() -> String:
	if skipped:
		return "The west door is open."
	if not counterweight_ready:
		return "Send the counterweight to the brass plate across the lower gap."
	if not lower_crossed:
		return "Follow the counterweight. Swing to the east bank."
	if lift.has_rider() and lift.phase < 0.999:
		return "Ride the lift to the upper gallery."
	if player.position.y > 700.0:
		return "The lift is powered. Hop onto its deck to reach the upper gallery."
	if not upper_crossed:
		if player.hook_target == upper_ring and player.hook_state != Player.Hook.IDLE:
			return ""
		if upper_revealed:
			return "The upper ring is revealed. Swing west."
		return "Face left at the moon seal. Reveal the upper ring and swing back west."
	return "The west door is open."

func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"
