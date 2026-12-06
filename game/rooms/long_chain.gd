extends Room
## Finale greybox: transport a counterweight, swing east, ascend, then swing west.
const REVEAL_SECONDS := 6.0
@onready var player: Player = $Player
@onready var plate: PressurePlate = $Plate
@onready var weight: Crate = $Crate
@onready var lift: MoonLift = $MoonLift
@onready var lower_ring: HookRing = $LowerRing
@onready var upper_ring: HookRing = $UpperRing
@onready var gate: Gate = $Gate
@onready var watch: Node2D = $HiddenWatch
var counterweight_ready := false
var lower_crossed := false
var upper_crossed := false
var revealed_for := 0.0
var _lower_attached := false
var _upper_attached := false

func _ready() -> void:
	super._ready()
	upper_ring.hide()
	player.moon_spell_cast.connect(_on_moon_spell)
	player.faded.connect(_on_faded)

func _on_faded() -> void:
	_lower_attached = false
	_upper_attached = false

func _on_moon_spell(origin: Vector2, direction: int) -> void:
	var offset: Vector2 = $MoonSeal.global_position - origin
	if not is_solved and lower_crossed and counterweight_ready and offset.length() <= 145.0 and absf(offset.y) <= 65.0 and offset.x * direction >= -12.0:
		revealed_for = REVEAL_SECONDS
		upper_ring.show()

func _physics_process(delta: float) -> void:
	if is_solved:
		return
	if not counterweight_ready and plate.pressed and not weight.freeze and weight.linear_velocity.length() < 45.0 and absf(weight.position.x - plate.position.x) <= 100.0:
		counterweight_ready = true
		weight.freeze = true
		weight.remove_from_group("carryable")
		weight.remove_from_group("hook_target")
		weight.highlighted = false
	if player.hook_state == Player.Hook.SWINGING:
		if player.hook_target == lower_ring:
			_lower_attached = true
		elif player.hook_target == upper_ring:
			_upper_attached = true
	if _lower_attached and player.is_on_floor() and player.position.x >= 1060.0 and absf(player.position.y - 850.0) < 8.0:
		lower_crossed = true
	if counterweight_ready and lower_crossed:
		lift.powered = true
	# Once upstairs, the lower anchor stays visible but cannot steal targeting.
	# Returning to the lower floor re-enables it, including after a missed swing.
	if lower_crossed and player.position.y < 600.0:
		if lower_ring.is_in_group("hook_target"):
			lower_ring.remove_from_group("hook_target")
	else:
		if not lower_ring.is_in_group("hook_target"):
			lower_ring.add_to_group("hook_target")
	revealed_for = maxf(0.0, revealed_for - delta)
	var tether := player.hook_target == upper_ring and player.hook_state != Player.Hook.IDLE
	upper_ring.visible = revealed_for > 0.0 or tether
	if _upper_attached and player.is_on_floor() and player.position.x <= 760.0 and absf(player.position.y - 390.0) < 8.0:
		upper_crossed = true
		if not gate.is_open:
			gate.set_open(true)
	if player.position.y > 700.0 and not tether:
		_upper_attached = false
	watch.update_reveal(player, lower_crossed and watch.global_position.distance_to(player.global_position + Vector2(0,-40)) < 150.0)
	queue_redraw()

func _on_exit() -> void:
	if counterweight_ready and lower_crossed and upper_crossed and gate.is_open:
		super._on_exit()

func puzzle_hint() -> String:
	if not counterweight_ready:
		return "Send the counterweight to the brass plate across the lower gap."
	if not lower_crossed:
		return "Follow the counterweight. Swing to the east bank."
	if player.position.y > 700.0:
		return "The lift is powered. Hop onto its deck to reach the upper gallery."
	if not upper_crossed:
		return "Face left at the moon seal. Reveal the upper ring and swing back west."
	return "The west door is open."

func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"

func _draw() -> void:
	# Intentional greybox: colliders are authored as separate, editable scene nodes.
	draw_rect(Rect2(0,0,1600,1080), Color("252331"))
	for y in [390.0,850.0]:
		draw_line(Vector2(0,y),Vector2(1600,y),Color("4b4256"),1.0)
	for key in ["LowerWest", "LowerEast", "UpperWest", "UpperEast", "UpperAlcove"]:
		var floor_node := get_node_or_null(key) as Node2D
		if floor_node == null:
			continue
		var dimensions: Vector2 = floor_node.get("size")
		var r := Rect2(floor_node.position,dimensions)
		draw_rect(r,Color("484453"))
		for x in range(0,int(dimensions.x),40):
			if (x / 40) % 2 == 0:
				draw_rect(Rect2(r.position+Vector2(x,0),Vector2(minf(40,dimensions.x-x),20)),Color("8c8390"))
		draw_line(r.position,r.position+Vector2(dimensions.x,0),Color("c7bdc8"),2.0)
	for x in [1385.0,1535.0]:
		draw_line(Vector2(x,345),Vector2(x,850),Color("76685d"),3.0,true)
	var seal: Vector2 = $MoonSeal.position
	var ink := Color("e4d7ff") if revealed_for > 0.0 else Color("aa9bbb")
	draw_circle(seal,24,Color("373046"))
	draw_arc(seal,24,0,TAU,48,Color("bca580"),2,true)
	draw_arc(seal,13,PI*0.4,PI*1.7,32,ink,3,true)
