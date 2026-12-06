extends Room
## Borrowed light: one reversible optical routing decision, one independent
## mechanical support, and a receiver that must remain supplied at the exit.
const SOURCE := Vector2(1450,2134)
const CRADLE := Vector2(1300,800)
var upper_route := true
var support_latched := false
var receiver_latched := false
var _recovering := false
@onready var player: Player = $Player
@onready var cargo: Crate = $Counterweight
@onready var plate: PressurePlate = $Plate
@onready var gate: Gate = $Gate
@onready var watch: Node2D = $HiddenWatch

func _ready() -> void:
	super._ready()
	$Router.route_changed.connect(_route_changed)
	$GalleryReceiver.illuminated.connect(_receiver_hit)
	player.moon_spell_cast.connect(_call_lift)
	for deck: MoonLift in [$EntryLift,$CrownLift]:
		deck.powered = true
	_apply_circuit()

func _route_changed(upper: bool) -> void:
	upper_route = upper
	_apply_circuit()

func _receiver_hit() -> void:
	if not upper_route:
		receiver_latched = true
	_apply_circuit()

func _apply_circuit() -> void:
	$UpperBridge.set_powered(upper_route)
	$LowerBridge.set_powered(not upper_route)
	$GalleryReceiver.unlocked = not upper_route
	$GalleryReceiver.queue_redraw()
	# The final lock needs the gallery's LIVE supply, not merely a previous cast.
	var open := support_latched and receiver_latched and not upper_route
	if gate.is_open != open:
		gate.set_open(open)
	queue_redraw()

func _call_lift(origin: Vector2,_direction: int) -> void:
	for deck in [$EntryLift,$CrownLift]:
		if absf(origin.x-deck.global_position.x)>160.0:
			continue
		var top: bool = absf(player.global_position.y-deck.upper_y)<20.0
		var bottom: bool = absf(player.global_position.y-deck.lower_y)<20.0
		if top or bottom:
			deck.request_landing(not top if deck.has_rider() else top)
			return

func _physics_process(_delta: float) -> void:
	if is_solved:
		return
	if not support_latched:
		if _recovering and cargo.global_position.distance_to(cargo._home)<70.0 and cargo.modulate.a>0.95:
			_recovering = false
		if not cargo.freeze and not _recovering and (cargo.global_position.y>1000.0 or cargo.global_position.x<0.0 or cargo.global_position.x>3000.0):
			_recovering = true
			cargo.respawn()
		if not _recovering and not cargo.freeze and cargo.modulate.a>0.95 and plate.pressed and cargo.linear_velocity.length()<35.0 and absf(cargo.global_position.x-CRADLE.x)<65.0 and absf(cargo.global_position.y-778.0)<12.0:
			support_latched = true
			cargo.set_carried(true)
			cargo.remove_from_group("carryable")
			cargo.global_position = CRADLE+Vector2(0,-22)
			PhysicsServer2D.body_set_state(cargo.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,Transform2D(0.0,cargo.global_position))
			$UpperBridge.install_support()
			_apply_circuit()
	watch.update_reveal(player,support_latched and receiver_latched and watch.global_position.distance_to(player.global_position+Vector2(0,-40))<160.0)

func _on_exit() -> void:
	if support_latched and receiver_latched and not upper_route and gate.is_open:
		super._on_exit()

func puzzle_hint() -> String:
	if not support_latched:
		return "One source, two routes. The crown's counterweight can support a bridge without moonlight."
	if not receiver_latched:
		return "The crown bridge has a mechanical support. The gallery receiver needs moonlight."
	if upper_route:
		return "The exit requires the gallery's live supply."
	return "Both routes can coexist now. Return to the crown."

func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"

func _draw() -> void:
	super._draw()
	# Fixed visible conduits communicate the same shared routing state as collision.
	# These are magical transmission cables, not free-space optical raycasts.
	var split := Vector2(1410,2134)
	var upper_path := PackedVector2Array([SOURCE,split,Vector2(1410,760),Vector2(1450,760),Vector2(1450,800)])
	var lower_path := PackedVector2Array([SOURCE,split,Vector2(1410,1460),Vector2(1450,1460),Vector2(1450,1500)])
	for path in [upper_path,lower_path]:
		draw_polyline(path,Color("3b3046"),10,true)
		draw_polyline(path,Color("8b7596"),2,true)
	var live := upper_path if upper_route else lower_path
	draw_polyline(live,Color(0.71,0.51,0.96,0.15),19,true)
	draw_polyline(live,Color("d4b8fb"),3,true)
	# Mechanical cable from the cradle to the crown support.
	var support := PackedVector2Array([CRADLE+Vector2(0,18),Vector2(1300,870),Vector2(1450,870),Vector2(1450,828)])
	draw_polyline(support,Color("5c4a49"),8,true)
	draw_polyline(support,Color("d5b47e") if support_latched else Color("806e68"),3,true)
	var font := ThemeDB.fallback_font
	for station in [{"p":Vector2(210,2100),"label":"I · SOURCE"},{"p":Vector2(210,1400),"label":"II · GALLERY"},{"p":Vector2(210,700),"label":"III · CROWN"}]:
		draw_string(font,station.p,station.label,HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color("c7b1ca"))
	draw_string(font,Vector2(1210,732),"SUPPORT",HORIZONTAL_ALIGNMENT_CENTER,180,17,Color("d1b995"))
	draw_string(font,Vector2(2170,1360),"GALLERY RECEIVER",HORIZONTAL_ALIGNMENT_CENTER,260,17,Color("cbb6e8"))
