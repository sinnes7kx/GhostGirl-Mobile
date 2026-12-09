extends Room
## Development-only Sunken Ziggurat relay. One physical stone, three remembered sockets.
const SETTLE_SECONDS := 0.30
@onready var stone: Crate = $RelayStone
@onready var sockets: Array[PressurePlate] = [$SocketI, $SocketII, $SocketIII]
@onready var labels: Array[Label] = [$SocketI/Inscription, $SocketII/Inscription, $SocketIII/Inscription]
@onready var gate: Gate = $Gate
var charged := 0
var _settled := 0.0

func _ready() -> void:
	super._ready()
	_update_inscriptions()

func _physics_process(delta: float) -> void:
	if is_solved or charged >= sockets.size():
		return
	var socket := sockets[charged]
	# Only the intended stone, resting fully on this socket, may charge it.
	# A passing throw, held cargo, or the weight of the player does not count.
	var offset := stone.global_position - socket.global_position
	var seated := socket.pressed and not stone.freeze and not stone._respawning and stone.linear_velocity.length() < 12.0 and absf(offset.x) <= (socket.width-Crate.SIZE)*0.5 and absf(offset.y+Crate.SIZE*0.5) <= 5.0
	_settled = _settled + delta if seated else 0.0
	if _settled < SETTLE_SECONDS:
		return
	charged += 1
	_settled = 0.0
	_update_inscriptions()
	# One restrained activation pulse, retaining the resting jade glow.
	var glow := socket.get_node("ChargeGlow") as Sprite2D
	glow.self_modulate.a = 0.92
	var pulse := create_tween()
	pulse.tween_property(glow,"self_modulate:a",0.55,0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if charged == sockets.size():
		gate.set_open(true)

func _update_inscriptions() -> void:
	for i in labels.size():
		labels[i].text = ["I", "II", "III"][i] + ("  ·  Charged" if i < charged else ("  ·  Next" if i == charged else "  ·  Dormant"))
		labels[i].modulate = Color("c4f2dc") if i <= charged else Color("91867c")
		sockets[i].get_node("ChargeGlow").visible = i < charged

func puzzle_hint() -> String:
	if charged >= sockets.size():
		return "All three sockets remember the stone. The passage is open."
	return "Carry the stone to socket %s. Hold Hand to set it down and let it settle." % ["I", "II", "III"][charged]

func _on_exit() -> void:
	if charged == sockets.size() and gate.is_open:
		super._on_exit()
