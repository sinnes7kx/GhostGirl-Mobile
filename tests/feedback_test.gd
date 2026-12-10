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
	await _interaction_fixture()
	_test_painted_props()
	var room := load("res://rooms/moonwoven_passage.tscn").instantiate() as Room
	add_child(room)
	var p := room.get_node("Player") as Player
	var bank := p.get_node("GameplayFeedback") as GameplayFeedback
	await frames(15)
	check(bank._voices.size()==8,"bounded spatial voice pool")
	for kind in GameplayFeedback.LEVELS:
		# Kinds without their own sample borrow one via STREAM_ALIAS.
		var file: String = GameplayFeedback.STREAM_ALIAS.get(kind,kind)
		var stream := load("res://audio/feedback_"+file+".wav") as AudioStreamWAV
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

func _interaction_fixture() -> void:
	var target := MoonTarget.new()
	add_child(target)
	target.enabled = false
	check(not target.receive_moonlight() and target._afterglow==0.0,"rejected receiver never lights")
	target.enabled = true
	check(target.receive_moonlight() and target._afterglow==1.0,"accepted receiver starts afterglow")
	target._process(0.3)
	check(target._afterglow>0.0 and target._afterglow<1.0,"receiver glow fades softly")
	target._process(1.0)
	check(target._afterglow==0.0 and not target.is_processing(),"receiver sleeps after glow")
	target.show_marker = false
	check(target.receive_moonlight() and target._afterglow==0.0,"invisible receiver stays invisible")
	target.queue_free()
	var ring := HookRing.new()
	add_child(ring)
	ring.highlighted = true
	ring._process(0.1)
	check(is_equal_approx(ring._selection_light,0.5),"anchor highlight fades in instead of popping")
	ring.highlighted = false
	ring._process(0.4)
	check(ring._selection_light==0.0 and not ring.is_processing(),"unselected anchor stops animating")
	ring.queue_free()
	var plate := PressurePlate.new()
	add_child(plate)
	plate.pressed = true
	plate._process(0.08)
	check(is_equal_approx(plate._contact_light,0.5),"plate display eases without delaying pressed state")
	plate.pressed = false
	plate._process(0.5)
	check(plate._contact_light==0.0 and not plate.is_processing(),"plate sleeps after release")
	plate.queue_free()
	await frames(2)

func _test_painted_props() -> void:
	var paint := preload("res://art/biome_prop_paint.gd")
	for biome: String in ["Gothic","Aztec"]:
		for kind: String in ["gate","plate","weight"]:
			var tex: Texture2D = paint.art(kind,biome)
			check(tex!=null,"raster prop art "+biome+" "+kind)
			if OS.get_environment("GHOST_GIRL_REQUIRE_PAINTED_PROPS")=="1":
				var installed: Texture2D = paint.installed(kind,biome)
				check(installed!=null and installed.get_image().detect_alpha()!=Image.ALPHA_NONE,"installed transparent painting "+biome+" "+kind)
		var weight := paint.weight_rect(paint.art("weight",biome),44.0)
		check(is_equal_approx(weight.end.y,22.0) and is_equal_approx(weight.size.x,44.0),"weight painting fits collision footprint "+biome)
		var gate := paint.gate_rect(paint.art("gate",biome),220.0,20.0)
		check(is_equal_approx(gate.end.y,-20.0),"gate painting follows actual lift "+biome)
	check(paint.art("gate","Aztec",paint.OLD_GATE)==paint.OLD_GATE,"custom texture override remains authoritative")
