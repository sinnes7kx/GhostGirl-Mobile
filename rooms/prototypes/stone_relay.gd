extends Room
## Development-only Sunken Ziggurat relay. One physical stone, three remembered sockets.
signal charge_committed(index: int)
const SETTLE_SECONDS := 0.30
const NUMERALS := ["I", "II", "III"]
const READY_TINT := Color("c4f2dc")
const DORMANT_TINT := Color("b2aaa0")
const WRONG_TINT := Color("e5bf90")
@onready var stone: Crate = $RelayStone
@onready var sockets: Array[PressurePlate] = [$SocketI, $SocketII, $SocketIII]
@onready var labels: Array[Label] = [$SocketI/Inscription, $SocketII/Inscription, $SocketIII/Inscription]
@onready var gate: Gate = $Gate
var charged := 0
var _settled := 0.0
var _wrong_socket := -1
var _charging := false

func _ready() -> void:
	super._ready()
	_update_inscriptions()

func _stone_seated(socket: PressurePlate) -> bool:
	# Only the intended stone, resting fully on this socket, may charge it.
	# A passing throw, held cargo, or the weight of the player does not count.
	var offset := stone.global_position - socket.global_position
	return socket.pressed and not stone.freeze and not stone._respawning and stone.linear_velocity.length() < 12.0 and absf(offset.x) <= (socket.width-Crate.SIZE)*0.5 and absf(offset.y+Crate.SIZE*0.5) <= 5.0

func _physics_process(delta: float) -> void:
	if is_solved or charged >= sockets.size():
		return
	var socket := sockets[charged]
	var seated := _stone_seated(socket)
	_settled = _settled + delta if seated else 0.0
	var wrong := -1
	if not seated:
		for i in range(charged+1,sockets.size()):
			if _stone_seated(sockets[i]):
				wrong = i
				break
	if wrong != _wrong_socket or seated != _charging:
		_wrong_socket = wrong
		_charging = seated
		_update_inscriptions()
	# The same clock that qualifies a charge drives its visual buildup.
	# It cannot grant a charge or alter the required dwell duration.
	if seated:
		var preview := socket.get_node("ChargeGlow") as Sprite2D
		preview.self_modulate.a = lerpf(0.16,0.82,clampf(_settled/SETTLE_SECONDS,0.0,1.0))
	if _settled < SETTLE_SECONDS:
		return
	var index := charged
	charged += 1
	_settled = 0.0
	_charging = false
	_wrong_socket = -1
	_update_inscriptions()
	# One restrained activation pulse, retaining the resting jade glow.
	var glow := socket.get_node("ChargeGlow") as Sprite2D
	glow.self_modulate.a = 0.92
	var pulse := create_tween()
	pulse.tween_property(glow,"self_modulate:a",0.55,0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var chime := socket.get_node("ChargeChime") as AudioStreamPlayer2D
	chime.play()
	charge_committed.emit(index)
	if charged == sockets.size():
		gate.set_open(true)

func _update_inscriptions() -> void:
	for i in labels.size():
		var status := "Dormant"
		var tint := DORMANT_TINT
		var glow := sockets[i].get_node("ChargeGlow") as Sprite2D
		if i < charged:
			status = "Charged"
			tint = READY_TINT
			glow.visible = true
			# Do not overwrite another socket's active commitment tween.
		elif i == charged:
			status = "Charging" if _charging else "Next"
			tint = READY_TINT
			glow.visible = true
			glow.self_modulate.a = 0.16
		else:
			if i == _wrong_socket:
				status = "Not yet"
				tint = WRONG_TINT
			glow.visible = false
			glow.self_modulate.a = 0.55
		labels[i].text = NUMERALS[i] + "  ·  " + status
		labels[i].modulate = tint

func puzzle_hint() -> String:
	if charged >= sockets.size():
		return "All three sockets remember the stone. The passage is open."
	if _wrong_socket >= 0:
		return "Socket %s is dormant. Charge socket %s first." % [NUMERALS[_wrong_socket],NUMERALS[charged]]
	if _charging:
		return "Let the stone settle. The socket is awakening."
	return "Carry the stone to socket %s. Hold Hand to set it down and let it settle." % NUMERALS[charged]

func _on_exit() -> void:
	if charged == sockets.size() and gate.is_open:
		super._on_exit()
