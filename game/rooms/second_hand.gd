extends Room
## A thrown gear powers the clock. The minute hand waits until boarded or called.
@onready var gear: Crate = $Crate
@onready var hand: ClockHand = $ClockHand
@onready var gate: Gate = $Gate
@onready var socket: Node2D = $Socket
@onready var player: Player = $Player
@onready var watch: Node2D = $HiddenWatch
var mechanism_latched := false
var gear_was_thrown := false
var _settled := 0.0
var _rode_hand := false

func _ready() -> void:
	super._ready()
	player.moon_spell_cast.connect(_call_hand)

func _call_hand(_origin: Vector2, _direction: int) -> void:
	if not mechanism_latched or hand._moving:
		return
	if hand.has_rider():
		hand.request_bank(hand.phase < 0.5)
	elif player.global_position.x < 740.0 and player.global_position.x > 560.0:
		hand.request_bank(false)
	elif player.global_position.x > 1160.0 and player.global_position.x < 1350.0:
		hand.request_bank(true)

func _physics_process(delta: float) -> void:
	if is_solved:
		return
	if not mechanism_latched:
		if gear.freeze or gear.modulate.a < 0.95:
			gear_was_thrown = false
			_settled = 0.0
		elif gear.linear_velocity.y < -150.0 and absf(gear.linear_velocity.x) > 160.0:
			gear_was_thrown = true
		var offset := gear.global_position - socket.global_position
		if gear_was_thrown and not gear.freeze and gear.modulate.a > 0.95 and absf(offset.x) <= 68.0 and absf(offset.y + 22.0) <= 12.0 and gear.linear_velocity.length() < 45.0:
			_settled += delta
		else:
			_settled = 0.0
		if _settled >= 0.12:
			mechanism_latched = true
			gear.set_carried(true)
			gear.remove_from_group("carryable")
			gear.global_position = socket.global_position + Vector2(0, -22)
			PhysicsServer2D.body_set_state(gear.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, gear.global_position))
			hand.running = true
			gate.set_open(true)
	if mechanism_latched and player.is_on_floor():
		var rel := player.global_position - hand.global_position
		if absf(rel.x) <= 59.0 and absf(rel.y) <= 10.0 and hand.phase > 0.15 and hand.phase < 0.85:
			_rode_hand = true
	watch.update_reveal(player, mechanism_latched and watch.global_position.distance_to(player.global_position + Vector2(0,-40)) < 150.0)

func _on_exit() -> void:
	if mechanism_latched and gate.is_open and _rode_hand:
		super._on_exit()

func puzzle_hint() -> String:
	if not mechanism_latched:
		if player.carried == gear:
			return "Throw the gear into the brass socket. Follow the dotted arc."
		return "The clock has lost a gear. Bring its missing piece to the socket."
	if player.global_position.x < 1160.0:
		return "The hand waits for you. Cast near the bank to recall it, then board."
	return "The doorway is open." if _rode_hand else "Ride the minute hand through its arc first."

func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"
