extends Node
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func _run() -> void:
	var room := load("res://rooms/moonwoven_passage.tscn").instantiate() as Room
	add_child(room)
	var p := room.get_node("Player") as Player
	var bank := p.get_node("GameplayFeedback") as GameplayFeedback
	await frames(15)
	check(bank._voices.size()==8,"bounded spatial voice pool")
	for kind in GameplayFeedback.LEVELS:
		var stream := load("res://audio/feedback_"+kind+".wav") as AudioStreamWAV
		check(stream!=null and stream.get_length()>0.1,"imported feedback cue "+kind)
	var before := bank._serial
	Input.action_press("spell")
	await frames(2)
	Input.action_release("spell")
	check(p._cast_released and bank._serial>=before+1,"actual spell releases on first input tick")
	await frames(90)
	before = bank._serial
	Input.action_press("move_right")
	await frames(45)
	Input.action_release("move_right")
	await frames(12)
	check(bank._serial>before and bank._streams.has("step_a") and bank._streams.has("step_b"),"ground movement emits alternating quiet footsteps")
	p.global_position = Vector2(700,800)
	p.velocity = Vector2.ZERO
	p.facing = 1
	await frames(12)
	before = bank._serial
	Input.action_press("spell")
	await frames(2)
	Input.action_release("spell")
	await frames(90)
	check(room.get_node("RuneOne").active and bank._serial>=before+3,"actual projectile contact emits hit and bridge cues")
	before = bank._serial
	var gate := room.get_node("Gate") as Gate
	gate.set_open(true)
	gate.set_open(true)
	check(bank._serial==before+1,"gate sound occurs once per state transition")
	for i in 30:
		bank.trigger("spell_hit",p.global_position)
	check(bank._voices.size()==8 and bank._bursts.size()<=12,"burst and voice budgets stay bounded")
	await frames(90)
	var alive := 0
	for burst in bank._bursts:
		if is_instance_valid(burst):
			alive += 1
	check(alive==0,"cosmetic bursts clean themselves up")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
