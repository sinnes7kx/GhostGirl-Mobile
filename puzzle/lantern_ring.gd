class_name LanternRing
extends HookRing
## A ring that hangs in this world only while lantern light reaches it.
var lit := false
var _here := 0.0

func _ready() -> void:
	super._ready()
	remove_from_group("hook_target")
	self_modulate.a = 1.0
	set_process(true)

func is_powered() -> bool:
	return lit

func _physics_process(_delta: float) -> void:
	var now := LanternLight.on(self, global_position) != null
	if now == lit:
		return
	lit = now
	if lit:
		add_to_group("hook_target")
		_turn.y += 9.0
		GameplayFeedback.play_at(self, "bridge", global_position, 0.45, false)
	else:
		remove_from_group("hook_target")
		highlighted = false
		var player := get_parent().get_node_or_null("Player") as Player
		if player != null and player.hook_target == self:
			player.release_hook(false)
	set_process(true)

func _process(delta: float) -> void:
	super._process(delta)
	_here = move_toward(_here, 1.0 if lit else 0.0, delta * 3.5)
	modulate = Color(0.70, 0.66, 1.0, 0.42).lerp(Color.WHITE, smoothstep(0.0, 1.0, _here))
	set_process(true)
