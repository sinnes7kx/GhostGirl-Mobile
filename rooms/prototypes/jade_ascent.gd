extends Room
## Two remembered charges, a recoverable lift and a moonlit crossing.
const SETTLE := 0.30
@onready var stone: Crate = $RelayStone
@onready var sockets: Array[PressurePlate] = [$SocketI,$SocketII]
@onready var lift: MoonLift = $Lift
@onready var seal: Node2D = $MoonSeal
@onready var gate: Gate = $Gate
@onready var player: Player = $Player
var charged := 0
var _settled := 0.0
var _clock := 0.0
var crossed := false

func _ready() -> void:
	super._ready()
	seal.illuminated.connect(_seal_opened)
	add_lift_receivers(lift)

func _seated(socket: PressurePlate) -> bool:
	var offset := stone.global_position-socket.global_position
	return socket.pressed and not stone.freeze and not stone._respawning and stone.linear_velocity.length()<12.0 and absf(offset.x)<=(socket.width-Crate.SIZE)*0.5 and absf(offset.y+Crate.SIZE*0.5)<=5.0

func _physics_process(delta: float) -> void:
	if is_solved:
		return
	if not stone.freeze and not Rect2(bounds).grow(Crate.SIZE).has_point(stone.global_position):
		stone.respawn()
	if charged<sockets.size():
		_settled = _settled+delta if _seated(sockets[charged]) else 0.0
		if _settled>=SETTLE:
			var socket := sockets[charged]
			charged += 1
			_settled = 0.0
			(socket.get_node("Chime") as AudioStreamPlayer2D).play()
			if charged==sockets.size():
				lift.enable_lift()
				seal.unlock()
	if seal.active and player.hook_state==Player.Hook.SWINGING and player.global_position.x>1150.0 and player.global_position.y<470.0:
		crossed = true

func _process(delta: float) -> void:
	_clock += delta
	for i in sockets.size():
		var glow := sockets[i].get_node("Glow") as Sprite2D
		if i<charged:
			glow.modulate = Color(0.48,0.95,0.75,0.65)
		elif i==charged:
			glow.modulate = Color(0.48,0.95,0.75,lerpf(0.28+0.12*sin(_clock*3.0),0.90,clampf(_settled/SETTLE,0.0,1.0)))
		elif _seated(sockets[i]):
			glow.modulate = Color(1.0,0.60,0.27,0.35+0.2*sin(_clock*8.0))
		else:
			glow.modulate.a = 0.0
	$LiftBeacon.visible = charged==sockets.size() and not seal.active
	$SealBeacon.visible = charged==sockets.size() and not seal.active
	$RingBeacon.visible = seal.active and not crossed
	for beacon in [$LiftBeacon,$SealBeacon,$RingBeacon]:
		beacon.modulate.a = 0.42+0.16*sin(_clock*3.0)

func _seal_opened() -> void:
	gate.set_open(true)

func _on_exit() -> void:
	if charged==sockets.size() and seal.active and gate.is_open:
		super._on_exit()
