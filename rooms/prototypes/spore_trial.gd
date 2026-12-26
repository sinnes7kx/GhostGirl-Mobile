class_name SporeTrial
extends Room
## Beam and socket stages are independently earned. Cargo sockets accept a
## settled stone launched by an authored cap, never a direct summon or footstep.

const STONE := preload("res://props/conjured_moonstone.gd")
const LIGHT := preload("res://art/effects/moon_glow.tres")
@export var casting_sites := PackedVector2Array()
@export var cargo_caps: Array[NodePath] = []
@export var catapult_path: NodePath
@export var cargo_vent_path: NodePath
@export var reward_caps: Array[NodePath] = []
@export var sockets: Array[NodePath] = []
@export var beams: Array[NodePath] = []
@export var inner_gate_path: NodePath
@export var same_stone_required := false
@export var secret_first_socket: NodePath
@export var spore_colour := Color("bd86fa")

var latched := false
var _launch: WeakRef
var _plates: Array[PressurePlate] = []
var _charged: Array[PressurePlate] = []
var _beams: Array[LucidBeam] = []
var _powered_beams: Array[LucidBeam] = []
var _gate: Gate
var _catapult: LucidWeightCatapult
var _vent: SporeVent
var _age := 0.0
@onready var _secret_watch := get_node_or_null("HiddenWatch")
@onready var _hero := $Player as Player


func _ready() -> void:
	super._ready()
	_gate = get_node("Gate") as Gate
	_catapult = get_node_or_null(catapult_path) as LucidWeightCatapult
	_vent = get_node_or_null(cargo_vent_path) as SporeVent
	if is_instance_valid(_catapult):
		_catapult.fired.connect(func() -> void: _remember_launch(_catapult.cargo))
	if is_instance_valid(_vent):
		_vent.cargo_lifted.connect(_remember_launch)
	for path in sockets:
		_plates.append(get_node(path) as PressurePlate)
	for path in cargo_caps:
		(get_node(path) as ElasticMushroom).bounced.connect(_remember_launch)
	for path in beams:
		var beam := get_node(path) as LucidBeam
		_beams.append(beam)
		beam.interrupted.connect(_charge_beam.bind(beam))


func _remember_launch(body: Node2D) -> void:
	if body is Crate or body.get_script() == STONE:
		_launch = weakref(body)


func _charge_beam(beam: LucidBeam) -> void:
	if beam not in _powered_beams:
		_powered_beams.append(beam)
	var inner := get_node_or_null(inner_gate_path) as Gate
	if is_instance_valid(inner) and beam == _beams[0]:
		inner.set_open(true)
	if is_instance_valid(_vent) and _powered_beams.size() == _beams.size():
		_vent.enabled = true
	_update_route()


func _physics_process(_delta: float) -> void:
	if is_instance_valid(_secret_watch) and latched and not _charged.is_empty():
		var reversed := _charged[0] == get_node_or_null(secret_first_socket)
		_secret_watch.update_reveal(_hero,reversed)
	if latched or _launch == null:
		return
	var stone := _launch.get_ref() as RigidBody2D
	if not is_instance_valid(stone) or absf(stone.linear_velocity.y) > 30.0:
		return
	if same_stone_required:
		var blocker := _beams[0].interrupted_by
		if blocker == null or blocker.get_ref() != stone:
			return
	var extent: Vector2 = Vector2.ONE * Crate.SIZE if stone is Crate else stone.get("extent")
	for plate in _plates:
		if plate in _charged or not plate.overlaps_body(stone):
			continue
		if absf(stone.global_position.y + extent.y * 0.5 - plate.global_position.y) > 3.0:
			continue
		_charged.append(plate)
		plate.get_node("Charged").show()
		GameplayFeedback.play_at(plate,"collect",plate.global_position,0.64,false)
		_update_route()
		break


func _update_route() -> void:
	if latched or _powered_beams.size() != _beams.size() or _charged.size() != _plates.size():
		return
	latched = true
	_gate.set_open(true)
	if is_instance_valid(_catapult):
		_catapult.reload_missed_cargo = false
	for beam in _beams:
		beam.repeatable = false
	for path in reward_caps:
		var cap := get_node(path) as ElasticMushroom
		cap.player_enabled = true
		GameplayFeedback.play_at(cap,"spell_charge",cap.global_position,0.60,false)


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


func _draw() -> void:
	if latched:
		return
	var ink := Color(spore_colour,0.64 + sin(_age * 2.2) * 0.16)
	for site in casting_sites:
		draw_texture_rect(LIGHT,Rect2(site - Vector2(26,12),Vector2(52,24)),false,ink)
		draw_polyline(PackedVector2Array([site + Vector2(-9,0),site + Vector2(0,-6),site + Vector2(9,0),site + Vector2(0,4),site + Vector2(-9,0)]),ink,1.5,true)


## Behind a gate that never opened she can only have come over it, and that counts.
func _on_exit() -> void:
	if latched or (not _gate.is_open and _hero.global_position.x > _gate.global_position.x + 24.0):
		super._on_exit()
