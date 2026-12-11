extends Room
## Two separate contacts charge the clock: the gear on its socket and Ghost
## Girl on the living plate. The shared pressure switches stay momentary;
## this room alone remembers their combined charge. There is no deadline.
@export_range(0.2,2.0,0.05) var charge_seconds := 0.65
@onready var gear: Crate = $Crate
@onready var hand: ClockHand = $ClockHand
@onready var gate: Gate = $Gate
@onready var socket: PressurePlate = $Socket
@onready var living_plate: PressurePlate = $LivingPlate
@onready var player: Player = $Player
@onready var watch: Node2D = $HiddenWatch
var mechanism_latched := false
var plate_charge := 0.0
var cargo_seated := false
var living_contact := false
var _rode_hand := false
# Track real throws for the existing contact-driven cog sound only.
var gear_was_thrown := false

func _ready() -> void:
	super._ready()
	add_clock_receivers(hand)

func _physics_process(delta: float) -> void:
	if is_solved:
		return
	if gear.freeze or gear._respawning or gear.modulate.a<0.95:
		gear_was_thrown = false
	elif gear.linear_velocity.y < -150.0 and absf(gear.linear_velocity.x)>160.0:
		gear_was_thrown = true
	# Require the actual settled gear, never a held or passing projectile.
	var offset := socket.to_local(gear.global_position)
	cargo_seated = socket.pressed and not gear.freeze and not gear._respawning and gear.modulate.a>0.95 and absf(offset.x)<=(socket.width-Crate.SIZE)*0.5 and absf(offset.y+Crate.SIZE*0.5)<=5.0 and gear.linear_velocity.length()<16.0
	var feet := living_plate.to_local(player.global_position)
	living_contact = living_plate.pressed and player.is_on_floor() and not player._fading and absf(feet.x)<=living_plate.width*0.5 and absf(feet.y)<=9.0
	if not mechanism_latched:
		plate_charge = minf(charge_seconds,plate_charge+delta) if cargo_seated and living_contact else 0.0
		if plate_charge>=charge_seconds:
			mechanism_latched = true
			hand.running = true
			gate.set_open(true)
			GameplayFeedback.play_at(self,"collect",hand.pivot,0.9)
	if mechanism_latched and player.is_on_floor():
		var rel := player.global_position - hand.global_position
		if absf(rel.x)<=59.0 and absf(rel.y)<=10.0 and hand.phase>0.15 and hand.phase<0.85:
			_rode_hand = true
	# SECRET SOLUTION (developer): Put the gear on the left socket and stand
	# on the right pressure plate until both lights charge. Jump onto the
	# clock hand, ride its arc, then walk near (1330,560) on the far bank.
	# Proximity reveals the watch; revisiting qualifies a replay.
	watch.update_reveal(player, mechanism_latched and watch.global_position.distance_to(player.global_position+Vector2(0,-40))<150.0)

func charge_fraction() -> float:
	return clampf(plate_charge/charge_seconds,0.0,1.0)

func _on_exit() -> void:
	if mechanism_latched and gate.is_open and _rode_hand:
		super._on_exit()

func puzzle_hint() -> String:
	if not mechanism_latched:
		return "Stand on the second plate." if cargo_seated else "Place the gear on the first plate."
	if player.global_position.x<1160.0:
		return "The hand waits for you. Shoot the bank crystal to recall it, then board."
	return "The doorway is open." if _rode_hand else "Ride the minute hand through its arc first."

func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"
