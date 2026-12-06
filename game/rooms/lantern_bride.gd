extends Room
## The receiving shrine responds to a settled lantern, not Ghost Girl's weight.
@onready var lantern: Crate = $Crate
@onready var gate: Gate = $Gate
@onready var receiver: Node2D = $Receiver
@onready var player: Player = $Player
const LIGHT_RADIUS := 105.0
var _lit := false
@onready var watch: Node2D = $HiddenWatch

func _physics_process(_delta: float) -> void:
	if is_solved:
		return
	watch.update_watch(player, lantern)
	var offset := lantern.global_position - receiver.global_position
	var lit := not lantern.freeze and lantern.modulate.a > 0.95 and absf(offset.x) <= LIGHT_RADIUS and absf(offset.y) <= 48.0 and lantern.linear_velocity.length() < 45.0
	if lit != _lit:
		_lit = lit
		gate.set_open(lit)

func puzzle_hint() -> String:
	if _lit:
		return "The lantern lights the far shore. Swing across."
	if player.carried == lantern:
		return "Throw the lantern towards the brass shrine across the gap."
	return "Take the lantern. The far doorway is lost in shadow."

func _on_exit() -> void:
	if _lit:
		super._on_exit()

func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"
