extends Room
## A lock, as on a canal. Moonlight on the gem wakes the moon, and the moon draws the tide: the first
## basin always follows it. The second is only joined to it while the sluice is drawn up, and keeps
## whatever water it was given. She needs the one full and the other empty.
const LOW := 962.0
const HIGH := 628.0
const TIDE_PACE := 94.0
const POUR_PACE := 135.0
const MOVING_SOUND := preload("res://effects/moving_sound.gd")
@onready var player: Player = $Player
@onready var float_crate: Crate = $Crate
@onready var gate: Gate = $Gate
@onready var sluice: SluiceDoor = $Sluice
@onready var outer: TideBasin = $OuterBasin
@onready var inner: TideBasin = $InnerBasin
@onready var raft: TideRaft = $Raft
@onready var weight_plate: PressurePlate = $GatePlate
@onready var watch: Node2D = $HiddenWatch
var tide_high := false
var _return_pending := false
var _sound: Node

func _ready() -> void:
	super._ready()
	add_spell_target($MoonGem.position, turn_tide, func() -> bool: return not is_solved)
	$SluiceChain.z_index = 4
	$GateChain.z_index = 1
	_sound = MOVING_SOUND.ride(outer)

func turn_tide() -> void:
	tide_high = not tide_high

## How full the moon is: it goes with the water.
func moon_phase() -> float:
	return clampf(inverse_lerp(LOW, HIGH, outer.level), 0.0, 1.0)

func try_boarded_spell() -> bool:
	if not is_solved and raft.has_rider():
		turn_tide()
		return true
	return super.try_boarded_spell()

func _physics_process(delta: float) -> void:
	if is_solved:
		return
	outer.move_toward_level(HIGH if tide_high else LOW, TIDE_PACE * delta)
	if sluice.lets_water_through():
		inner.move_toward_level(outer.level, POUR_PACE * delta)
	var goes := absf(outer.pace) > 12.0 or absf(inner.pace) > 12.0
	_sound.call("moving", goes, 0.5)
	for basin: TideBasin in [outer, inner]:
		basin.carry(float_crate, delta)
		# She cannot swim. On a raft or a ledge the water never gets this far.
		if basin.over(player.global_position) and player.global_position.y > basin.level + 46.0 and not player._fading:
			player.respawn()
	watch.update_reveal(player, player.global_position.distance_to(watch.global_position) < 260.0)
	if not float_crate.freeze and not float_crate._respawning and float_crate.global_position.x > gate.global_position.x + 8.0 and player.global_position.x < gate.global_position.x and not _return_pending:
		_return_pending = true
		_return_crate.call_deferred()
	# Whoever stands behind the gate may always come back out.
	var should_open := weight_plate.pressed or player.global_position.x > gate.global_position.x + 8.0
	if gate.is_open != should_open:
		gate.set_open(should_open)

func _return_crate() -> void:
	_return_pending = false
	if not is_solved and not float_crate.freeze:
		float_crate.respawn()

func finishes_off_route() -> bool:
	return not weight_plate.pressed

func puzzle_hint() -> String:
	if weight_plate.pressed:
		return "The weight holds the gate. The way is open."
	if player.global_position.x > 1640.0:
		return "The gate wants a weight. What floated up with the water?"
	var held := inner.level < 700.0 and not sluice.powered
	if held and outer.level < 700.0:
		return "The second basin is full and shut. Now the first one is only in the way."
	if held:
		return "The water stays behind the sluice. The empty basin is a road."
	if tide_high:
		return "Water goes where a door is open, and stays where it is shut."
	return "Something in the stone answers to moonlight, and the moon to the water."

func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"
