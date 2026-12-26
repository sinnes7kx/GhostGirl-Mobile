extends Room
## Midnight opens the door. Moonlight turns the long hand a quarter, and it carries her; the hour
## hand comes along only while the cog lies in the clockwork, and then the other way round. So
## the two never meet at twelve until the cog has been put in, and taken out again in time.
const MIDNIGHT := Vector2(965, 344)
@onready var gear: Crate = $Crate
@onready var hand: ClockHand = $ClockHand
@onready var gate: Gate = $Gate
@onready var socket: PressurePlate = $Socket
@onready var player: Player = $Player
@onready var watch: Node2D = $HiddenWatch
var mechanism_latched := false     ## it has struck twelve
var cargo_seated := false
var _return_pending := false

func _ready() -> void:
	super._ready()
	hand.coupled = func() -> bool: return cargo_seated
	hand.arrived.connect(_on_arrived)
	# The gem on the axle, and the rose window that crowns the dial: one of them is in reach
	# from either bank, from the gallery and from the deck itself.
	add_spell_target(hand.pivot, hand.request_turn, _can_turn)
	add_spell_target($Crown.position, hand.request_turn, _can_turn)

func _can_turn() -> bool:
	return not is_solved and hand.can_turn()

func _physics_process(_delta: float) -> void:
	if is_solved:
		return
	# Only the cog itself, lying still in its place: not one flying past.
	var offset := socket.to_local(gear.global_position)
	cargo_seated = socket.pressed and not gear.freeze and not gear._respawning and absf(offset.x) <= (socket.width - Crate.SIZE) * 0.5 + 8.0 and absf(offset.y + Crate.SIZE * 0.5) <= 6.0 and gear.linear_velocity.length() < 16.0
	if not gear.freeze and not gear._respawning and gear.global_position.x > gate.global_position.x + 8.0 and player.global_position.x < gate.global_position.x and not _return_pending:
		_return_pending = true
		_return_gear.call_deferred()
	# The watch hangs under the dial, and shows only when the hand points down at it.
	watch.update_reveal(player, not hand.turning and hand.at_minute() == 2)
	# Whoever stands behind the gate may always come back out.
	var should_open := mechanism_latched or player.global_position.x > gate.global_position.x + 8.0
	if gate.is_open != should_open:
		gate.set_open(should_open)

func _return_gear() -> void:
	_return_pending = false
	if not is_solved and not gear.freeze:
		gear.respawn()

func _on_arrived() -> void:
	if mechanism_latched or not hand.midnight():
		return
	mechanism_latched = true
	GameplayFeedback.play_at(self, "toll", MIDNIGHT, 1.0, false)
	player.kick_camera(Vector2(0, -1), 0.9)

func finishes_off_route() -> bool:
	return not mechanism_latched

func puzzle_hint() -> String:
	if mechanism_latched:
		return "It has struck midnight. The doorway is open."
	if hand.at_hour() == 0:
		return "The hour is right. It must not move again while the long hand comes round." if cargo_seated else "The hour is right. Now bring the long hand to it."
	if cargo_seated:
		return "With the cog in place, the hour hand turns against the long one."
	if player.is_on_floor() and player.global_position.y < 300.0 and player.global_position.x < 780.0:
		return "The Rose Hook can reach down from here."
	return "The dial above the door shows an hour. Moonlight turns the clock."

func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"
