extends Room
## One chain runs through the whole tower and there is never enough of it. On it hang a scale pan,
## a swinging ring and the gate. Whatever weighs more takes chain from what weighs less. A bight of
## it can be laid over the claw on the wall; then that much is gone for all of them.
const MOVING_SOUND := preload("res://effects/moving_sound.gd")
const CHAIN := 400.0               ## all there is, in world units
const BIGHT := 220.0               ## what the claw takes
const ROOM_FOR := {"pan": 400.0, "ring": 180.0, "gate": 220.0}
const PAN_TOP := 560.0
const RING_TOP := 58.0
const LINK_ABOVE := 190.0          ## the link sits this far above the deck
const PACE := 235.0
@onready var player: Player = $Player
@onready var weight: Crate = $Crate
@onready var gate: Gate = $Gate
@onready var pan: ScalePan = $Pan
@onready var ring: HookRing = $Ring
@onready var link: ChainLink = $ChainLink
@onready var watch: Node2D = $HiddenWatch
## How much chain hangs down to each of them.
var paid := {"pan": 0.0, "ring": 180.0, "gate": 220.0}
var bight := 0.0
var looped := false
var _pace := 0.0
var _sound: Node
var _bell: AudioStreamPlayer2D
var _way_over := false

func _ready() -> void:
	super._ready()
	gate.approach_distance = 0.0
	link.drawn.connect(_draw_link)
	_sound = MOVING_SOUND.ride(pan)
	_bell = AudioStreamPlayer2D.new()
	_bell.stream = load("res://audio/ambient_bell_2.wav") as AudioStream
	_bell.bus = &"SFX"
	_bell.volume_db = -15.0
	_bell.max_distance = 2200.0
	ring.add_child(_bell)
	tree_exiting.connect(func() -> void:
		_bell.stop()
		_bell.stream = null)
	_place()

func hangs_on_ring() -> bool:
	return player.hook_target == ring and player.hook_state == Player.Hook.SWINGING

## Heaviest first.
func order() -> Array[String]:
	var out: Array[String] = ["ring", "gate", "pan"]
	if pan.is_loaded():
		out = ["pan", "ring", "gate"]
	if hangs_on_ring():
		out.erase("ring")
		out.push_front("ring")
	return out

## One step: the claw first, then the heaviest draws from the lightest until nothing gives.
func _run_chain(step: float) -> bool:
	var line := order()
	var moved := false
	var left := step
	var want := (BIGHT if looped else 0.0) - bight
	if want > 0.0:
		for i in range(line.size() - 1, -1, -1):
			var part := minf(minf(left, want), paid[line[i]])
			paid[line[i]] -= part
			bight += part
			left -= part
			want -= part
			moved = moved or part > 0.0
	elif want < 0.0:
		for key in line:
			var part := minf(minf(left, -want), ROOM_FOR[key] - paid[key])
			paid[key] += part
			bight -= part
			left -= part
			want += part
			moved = moved or part > 0.0
	for i in line.size():
		for j in range(line.size() - 1, i, -1):
			var part := minf(left, minf(ROOM_FOR[line[i]] - paid[line[i]], paid[line[j]]))
			if part > 0.0:
				paid[line[i]] += part
				paid[line[j]] -= part
				left -= part
				moved = true
	for key: String in paid:
		if absf(paid[key] - snappedf(paid[key], 20.0)) < 0.001:
			paid[key] = snappedf(paid[key], 20.0)
	if absf(bight - snappedf(bight, 20.0)) < 0.001:
		bight = snappedf(bight, 20.0)
	return moved

func gate_raised() -> float:
	return ROOM_FOR["gate"] - float(paid["gate"])

func _place() -> void:
	pan.position.y = PAN_TOP + float(paid["pan"])
	ring.position.y = RING_TOP + float(paid["ring"])
	var hangs := Vector2(pan.position.x, pan.position.y - LINK_ABOVE)
	link.position = hangs.lerp($Claw.position, smoothstep(0.0, 1.0, bight / BIGHT))
	# The bars hang on the chain as well: they stand exactly as high as it holds them.
	gate._lift = gate_raised() * (gate.height - 20.0) / gate.height
	gate._shape.position.y = -gate.height * 0.5 - gate_raised()
	var opened := gate_raised() > 110.0
	if gate.is_open != opened:
		gate.is_open = opened
		gate.raised = opened
		gate.set_process(true)
	gate.queue_redraw()

func _show_target(node: Node2D, on: bool) -> void:
	if on == node.is_in_group("hook_target"):
		return
	if on:
		node.add_to_group("hook_target")
	else:
		node.remove_from_group("hook_target")
		node.set("highlighted", false)

func link_in_reach() -> bool:
	if player.position.y < 900.0 or pan.bears_player():
		return false
	var claw: Vector2 = $Claw.position
	if looped:
		# To lift it off again she has to stand right under it.
		return bight >= BIGHT and absf(player.position.x - claw.x) < 40.0
	# Drawn from beyond the claw, the link falls into it. It has to hang still, and low.
	return bight <= 0.0 and float(paid["pan"]) >= ROOM_FOR["pan"] - 0.5 and player.position.x > claw.x + 20.0

func _draw_link() -> void:
	looped = not looped
	GameplayFeedback.play_at(self, "tock", $Claw.position, 1.0, false)
	player.release_hook.call_deferred(false)

func _physics_process(delta: float) -> void:
	if is_solved:
		return
	_pace = minf(PACE, _pace + 520.0 * delta)
	var ring_was: float = paid["ring"]
	var moved := _run_chain(_pace * delta)
	if not moved:
		_pace = 40.0
	if ring_was > 0.0 and float(paid["ring"]) <= 0.0:
		_bell.play()
		ring.struck(Vector2.UP)
	_place()
	_sound.call("moving", moved, 0.8)
	# Drawn up into the bell the ring cannot be caught.
	_show_target(ring, float(paid["ring"]) > 60.0 or player.hook_target == ring)
	_show_target(link, link_in_reach() or player.hook_target == link)
	# From beyond the claw the hook goes for the link, not past it for the crate on the pan.
	if not weight.freeze:
		_show_target(weight, looped or not link.is_in_group("hook_target"))
	var beside := player.position - watch.position
	watch.update_reveal(player, beside.y > -20.0 and beside.length() < 290.0)
	if player.position.x > gate.position.x + 14.0 and player.position.y < gate.position.y - gate.height * 0.6 and not gate.is_open:
		_way_over = true

func finishes_off_route() -> bool:
	return _way_over and not gate.is_open

func puzzle_hint() -> String:
	if gate.is_open and float(paid["ring"]) > 170.0:
		return "The gate stands open and the ring hangs low."
	if looped:
		return "The claw holds enough chain for the gate. What else still pulls?"
	if pan.is_loaded() and gate.is_open:
		return "The gate is open, but the same chain has taken the ring."
	return "Pan, ring and gate hang on one chain. What sinks lifts the others."

func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"
