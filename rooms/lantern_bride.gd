extends Room
## What the lantern lights is real; what it leaves is a memory. Lace, and the ring
## above the chasm, exist only in its circle, and it takes both her hands to carry.
## So the light must be left behind to cross, and brought over from the other side.
const BANK := 1085.0
const FAR_BANK := 1416.0
@onready var lantern: Crate = $Crate
@onready var gate: Gate = $Gate
@onready var player: Player = $Player
@onready var watch: Node2D = $HiddenWatch
@onready var candles: Array[CandleSconce] = [$HighCandles, $LowCandles]
## Where a lantern lost on the far side comes back.
@export var far_home := Vector2(1486, 598)
@export var loss_y := 940.0
var _first_home := Vector2.ZERO
var _return_pending := false

func _ready() -> void:
	super._ready()
	_first_home = lantern.position
	player.faded.connect(_on_faded)
	add_spell_target($RecallSeal.position, lantern.respawn, can_recall, true)

func candles_lit() -> bool:
	return candles[0].lit and candles[1].lit

## From the first bank only: over there the hook and her hands are enough.
func can_recall() -> bool:
	return not is_solved and player.carried == null and not lantern._respawning and player.global_position.x < BANK and lantern.position.distance_to(_first_home) > 90.0

## She wakes at the start, so a light left beyond the chasm must not stay there.
func _on_faded() -> void:
	lantern._home = _first_home
	if lantern.position.x > FAR_BANK - 20.0:
		lantern.respawn.call_deferred()

func _physics_process(_delta: float) -> void:
	if is_solved:
		return
	if player.global_position.y > loss_y and not player._fading:
		player.respawn()
	if player.is_on_floor() and not player._fading:
		lantern._home = far_home if player.global_position.x > FAR_BANK - 10.0 else _first_home
	if not lantern.freeze and not lantern._respawning:
		if lantern.global_position.y > loss_y:
			lantern.respawn()
		elif lantern.global_position.x > gate.global_position.x + 8.0 and player.global_position.x < gate.global_position.x and not _return_pending:
			_return_pending = true
			_return_lantern.call_deferred()
	watch.update_watch(player, lantern)
	# Whoever stands behind the gate may always come back out.
	var should_open := candles_lit() or player.global_position.x > gate.global_position.x + 8.0
	if gate.is_open != should_open:
		gate.set_open(should_open)

func _return_lantern() -> void:
	_return_pending = false
	if not is_solved and not lantern.freeze:
		lantern.respawn()

## The gate also opens to let her out again, so ask the candles.
func finishes_off_route() -> bool:
	return not candles_lit()

func puzzle_hint() -> String:
	if candles_lit():
		return "Both candles burn. The doorway is open."
	if player.global_position.x > FAR_BANK - 10.0:
		if lantern.position.x < FAR_BANK - 20.0:
			return "The light stayed behind. How far does the Rose Hook reach?"
		return "Two candles, one light. Where would it reach them both?"
	if player.carried == lantern:
		return "Lace and silver wake where the light falls. It may even hold its own floor."
	if $Ring.lit:
		return "The ring is real for as long as the light stays near it."
	return "Take the lantern, and watch what wakes around it."

func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"
