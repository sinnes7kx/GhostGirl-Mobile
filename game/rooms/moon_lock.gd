extends Room
## Two separate moonlight circuits: the lower one powers a lift; the upper one
## temporarily reveals the Rose Hook anchor. Neither can be triggered remotely.
const REVEAL_SECONDS := 6.0
const CAST_RANGE := 145.0
@onready var player: Player = $Player
@onready var lift: MoonLift = $MoonLift
@onready var ring: HookRing = $Ring
@onready var gate: Gate = $Gate
@onready var lower_sigil: Node2D = $LowerSigil
@onready var upper_sigil: Node2D = $UpperSigil
@onready var watch: Node2D = $HiddenWatch
var lower_powered := false
var upper_powered := false
var revealed_for := 0.0
var crossed_with_hook := false
var _attached := false
func _ready() -> void:
	super._ready()
	ring.hide()
	player.moon_spell_cast.connect(_on_moon_spell)
func _on_moon_spell(origin: Vector2, direction: int) -> void:
	if is_solved:
		return
	if _hits_sigil(origin, direction, lower_sigil.global_position):
		lower_powered = true
		lift.powered = true
	elif lower_powered and _hits_sigil(origin, direction, upper_sigil.global_position):
		upper_powered = true
		revealed_for = REVEAL_SECONDS
		ring.show()
	queue_redraw()
func _hits_sigil(origin: Vector2, direction: int, target: Vector2) -> bool:
	var offset := target - origin
	return offset.length() <= CAST_RANGE and absf(offset.y) <= 65.0 and offset.x * direction >= -12.0
func _physics_process(delta: float) -> void:
	if is_solved:
		return
	var tether := is_instance_valid(player.hook_target) and player.hook_target == ring and player.hook_state != Player.Hook.IDLE
	if player.hook_state == Player.Hook.SWINGING and player.hook_target == ring:
		_attached = true
	if revealed_for > 0.0:
		revealed_for = maxf(0.0, revealed_for - delta)
	ring.visible = revealed_for > 0.0 or tether
	if _attached and player.is_on_floor() and player.position.x >= 1480.0 and absf(player.position.y - 430.0) < 8.0:
		crossed_with_hook = true
		if not gate.is_open:
			gate.set_open(true)
	if player.position.y > 700.0 and not tether:
		_attached = false
	watch.update_reveal(player, lower_powered and watch.global_position.distance_to(player.global_position + Vector2(0,-40)) < 160.0)
func _on_exit() -> void:
	if lower_powered and upper_powered and crossed_with_hook and gate.is_open:
		super._on_exit()
func puzzle_hint() -> String:
	if not lower_powered:
		return "The lift is dormant. Descend to the reservoir and cast toward its moon seal."
	if player.position.y > 700.0:
		return "The lift is awake. Hop onto its brass deck to ascend."
	if not upper_powered or (revealed_for <= 0.0 and not crossed_with_hook):
		return "Face the upper moon seal and cast to reveal the hidden ring."
	if not crossed_with_hook:
		return "Swing across before the ring fades."
	return "The moon-lock is open."
func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"
