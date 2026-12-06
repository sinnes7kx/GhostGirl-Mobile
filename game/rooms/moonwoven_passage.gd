extends Room
## All three rune states are permanent for this attempt; falling never resets them.
var shortcut_used := false
var _shortcut_hooked := false
@onready var player: Player = $Player
@onready var gate: Gate = $Gate
@onready var watch: Node2D = $HiddenWatch

func _ready() -> void:
	super._ready()
	$RuneTwo.unlocked = false
	$RuneThree.unlocked = false
	$RuneOne.illuminated.connect(func() -> void:
		$BridgeOne.materialize()
		$RuneTwo.unlocked = true
		$RuneTwo.queue_redraw())
	$RuneTwo.illuminated.connect(func() -> void:
		$BridgeTwo.materialize()
		$RuneThree.unlocked = true
		$RuneThree.queue_redraw())
	$RuneThree.illuminated.connect(func() -> void: gate.set_open(true))

func _physics_process(_delta: float) -> void:
	if $RuneOne.active and not $RuneTwo.active and player.hook_state == Player.Hook.SWINGING and player.hook_target == $ShortcutRing:
		_shortcut_hooked = true
	if _shortcut_hooked and not $RuneTwo.active and not shortcut_used and player.is_on_floor() and player.global_position.x>1960.0 and absf(player.global_position.y-800.0)<8.0:
		shortcut_used = true
		qualify_route()
		$RuneThree.unlocked = true
		$RuneThree.queue_redraw()
		GameplayFeedback.play_at(self,"collect",player.global_position+Vector2(0,-45),0.7)
	watch.update_reveal(player, $RuneThree.active and watch.global_position.distance_to(player.global_position+Vector2(0,-40))<160.0)

func _on_exit() -> void:
	if $RuneOne.active and ($RuneTwo.active or shortcut_used) and $RuneThree.active and gate.is_open:
		super._on_exit()

func puzzle_hint() -> String:
	if not $RuneOne.active:
		return "Face the far moon rune and cast. Moonlight travels across the gap."
	if not $RuneTwo.active and not shortcut_used:
		return "Illuminate the next rune, or look up for another way across."
	if not $RuneThree.active:
		return "The far bank is reached. Cast toward the final seal."
	return "The passage is open."

func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"

func _draw() -> void:
	super._draw()
	# Original, provisional chamber decoration. No reused stretched painting.
	for center in [Vector2(490,320),Vector2(1320,320),Vector2(2170,320)]:
		for r in [125.0,100.0,74.0]:
			draw_arc(center,r,0,TAU,64,Color(0.62,0.47,0.75,0.22),3.0,true)
		for i in 8:
			var axis := Vector2.from_angle(float(i)*TAU/8.0)
			draw_line(center+axis*30.0,center+axis*100.0,Color("4c405b"),3.0,true)
	for x in [700.0,1550.0,2260.0]:
		draw_line(Vector2(x,800),Vector2(x,747),Color("a98b70"),3.0,true)
		draw_arc(Vector2(x,730),13,0,TAU,24,Color("b69a7f"),2.0,true)
		draw_circle(Vector2(x,730),4,Color("c6b6e3"))
