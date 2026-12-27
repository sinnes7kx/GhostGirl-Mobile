extends Room
## Optional daily circuit: never expires in play; server time ranks finishes only.
const Generator = preload("res://daily/daily_generator.gd")
const GOTHIC = preload("res://ui/gothic_theme.gd")
const PROFILE := "user://daily_profile.cfg"
var day := ""
var seed_value := 0
var state := 0
var full := 255
var tier := 0
var minimum := 4
var masks: Array[int] = []
var stations: Array[Vector2] = []
var moves: Array[int] = []
var _relay_targets: Array[MoonTarget] = []
var started := false
var started_ms := 0
var elapsed_ms := 0
var token := ""
var player_key := ""
var endpoint := ""
var _name: LineEdit
var _status: Label
var _leaders: Label
var _overlay: CanvasLayer
var _online: Button
var _practice: Button
var _back: Button
var _http: HTTPRequest
var _busy := false
@onready var player: Player = $Player
@onready var gate: Gate = $Gate
@onready var lift = $Lift
@onready var upper_lift = $UpperLift
@onready var hud = $HUD

func _ready() -> void:
	super._ready()
	room_name = "Daily Moon Circuit"
	lift.powered = true
	add_lift_receivers(lift)
	add_lift_receivers(upper_lift)
	_http = HTTPRequest.new()
	_http.timeout = 8.0
	_http.body_size_limit = 65536
	add_child(_http)
	endpoint = str(ProjectSettings.get_setting("daily/leaderboard_url","")).strip_edges().trim_suffix("/")
	if not (endpoint.begins_with("https://") or endpoint.begins_with("http://127.0.0.1:") or endpoint.begins_with("http://localhost:")):
		endpoint = ""
	var profile := ConfigFile.new()
	profile.load(PROFILE)
	player_key = str(profile.get_value("daily","player",""))
	if player_key.length()!=32:
		player_key = Crypto.new().generate_random_bytes(16).hex_encode()
		profile.set_value("daily","player",player_key)
		profile.save(PROFILE)
	day = Time.get_date_string_from_system(true)
	_apply_seed(Generator.day_seed(day))
	_build_overlay(str(profile.get_value("daily","name","Ghost")))
	player.set_physics_process(false)
	hud.touch.hide()
	if not endpoint.is_empty():
		_refresh_board()

func _apply_seed(value: int) -> void:
	seed_value = value
	var spec := Generator.build(value)
	state = int(spec.initial)
	full = int(spec.full)
	tier = int(spec.tier)
	minimum = int(spec.minimum)
	upper_lift.powered = int(spec.count) > 8
	masks.assign(spec.masks)
	stations.assign(spec.positions)
	for old in _relay_targets:
		old.enabled = false
		old.remove_from_group("moon_orb_target")
		old.queue_free()
	_relay_targets.clear()
	for i in stations.size():
		_relay_targets.append(add_spell_target(stations[i],_toggle_relay.bind(i),func() -> bool: return started and not is_solved))
	moves.clear()
	queue_redraw()

func _build_overlay(display_name: String) -> void:
	_overlay = CanvasLayer.new()
	_overlay.layer = 10
	add_child(_overlay)
	var shade := ColorRect.new()
	shade.color = Color("15101e",0.9)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 390
	panel.add_theme_stylebox_override("panel",GOTHIC.panel())
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",8)
	panel.add_child(col)
	var title := Label.new()
	title.text = "Daily Moon Circuit"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",26)
	col.add_child(title)
	_status = Label.new()
	_status.text = _challenge_title()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_status)
	_name = LineEdit.new()
	_name.placeholder_text = "Leaderboard display name"
	_name.text = display_name
	_name.max_length = 20
	col.add_child(_name)
	_online = _button("Start ranked run",col,_begin_online)
	_online.disabled = endpoint.is_empty()
	_practice = _button("Practice offline",col,_begin_practice)
	_leaders = Label.new()
	_leaders.text = "Leaderboard not configured" if endpoint.is_empty() else "Loading today's best times…"
	_leaders.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_leaders)
	_back = _button("Return to main menu",col,_leave)

func _button(caption: String,parent: VBoxContainer,action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 42
	preload("res://ui/menu_art.gd").style_button(button,preload("res://ui/menu_art.gd").font())
	parent.add_child(button)
	button.pressed.connect(action)
	return button

func _leave() -> void:
	get_tree().paused = false
	Controls.scene_to("res://ui/main_menu.tscn")

func _begin_practice() -> void:
	if _busy:
		return
	day = Time.get_date_string_from_system(true)
	token = ""
	_apply_seed(Generator.day_seed(day))
	_begin()

func _challenge_title() -> String:
	return "%s UTC · %s · %d relays" % [day,Generator.NAMES[tier],stations.size()]

func _begin() -> void:
	started = true
	started_ms = Time.get_ticks_msec()
	_overlay.hide()
	player.set_physics_process(true)
	hud.touch.show()

func _request(path: String,payload: Dictionary = {}) -> Dictionary:
	if endpoint.is_empty() or _busy:
		return {}
	_busy = true
	var method := HTTPClient.METHOD_GET if payload.is_empty() else HTTPClient.METHOD_POST
	var headers := PackedStringArray(["Content-Type: application/json"])
	var err := _http.request(endpoint+path,headers,method,"" if payload.is_empty() else JSON.stringify(payload))
	if err != OK:
		_busy = false
		return {}
	var response: Array = await _http.request_completed
	_busy = false
	if int(response[0]) != HTTPRequest.RESULT_SUCCESS or int(response[1]) != 200:
		return {}
	var body: PackedByteArray = response[3]
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	return parsed if parsed is Dictionary else {}

func _refresh_board() -> void:
	_online.disabled = true
	var data := await _request("/v1/daily")
	_online.disabled = false
	if data.is_empty():
		_leaders.text = "Leaderboard unavailable · practice is still playable"
		return
	if int(data.get("version",0)) == Generator.VERSION and not started:
		day = str(data.get("day",day))
		_apply_seed(int(data.get("seed",seed_value)))
		_status.text = _challenge_title()
	_day_board(data)

func _day_board(data: Dictionary) -> void:
	var lines := PackedStringArray(["Best times · " + str(data.get("day",day)) + " UTC"])
	var leaders: Array = data.get("leaders",[])
	for i in mini(5,leaders.size()):
		var row: Dictionary = leaders[i]
		lines.append("%d. %s    %s" % [i+1,str(row.get("name","Ghost")),_format_time(int(row.get("ms",0)))])
	if leaders.is_empty():
		lines.append("No ranked runs yet")
	_leaders.text = "\n".join(lines)

func _begin_online() -> void:
	if _busy:
		return
	var display := _name.text.strip_edges()
	var valid := RegEx.new()
	valid.compile("^[A-Za-z0-9 _.-]{1,20}$")
	if valid.search(display)==null:
		_status.text = "Enter a 1–20 character name (letters, numbers, spaces, . _ -)"
		return
	_online.disabled = true
	_practice.disabled = true
	var data := await _request("/v1/start",{"player":player_key,"name":display,"version":Generator.VERSION})
	_online.disabled = false
	_practice.disabled = false
	if data.is_empty() or int(data.get("version",0))!=Generator.VERSION:
		_status.text = "Ranked service unavailable. Try again or practice offline."
		return
	var server_day := str(data.get("day",""))
	var server_seed := int(data.get("seed",0))
	var expected := Generator.build(server_seed)
	if server_day.is_empty() or Generator.day_seed(server_day)!=server_seed or int(data.get("initial",-1))!=int(expected.initial) or str(data.get("token","")).length()!=48:
		_status.text = "Server challenge version mismatch"
		return
	var server_masks: Array = data.get("masks",[])
	if server_masks.size()!=int(expected.count) or int(data.get("tier",-1))!=int(expected.tier) or int(data.get("full",-1))!=int(expected.full) or int(data.get("minimum",-1))!=int(expected.minimum):
		_status.text = "Server challenge version mismatch"
		return
	for i in server_masks.size():
		if int(server_masks[i])!=int(expected.masks[i]):
			_status.text = "Server challenge version mismatch"
			return
	var profile := ConfigFile.new()
	profile.load(PROFILE)
	profile.set_value("daily","player",player_key)
	profile.set_value("daily","name",display)
	profile.save(PROFILE)
	day = server_day
	token = str(data.token)
	_apply_seed(server_seed)
	_begin()

func _toggle_relay(index: int) -> void:
	state ^= masks[index]
	moves.append(index)
	gate.set_open(state==full)
	queue_redraw()

func _on_exit() -> void:
	if started and state==full and gate.is_open:
		elapsed_ms = Time.get_ticks_msec()-started_ms
		super._on_exit()

func daily_result() -> void:
	_overlay.show()
	# The day's watch, once a day; the chest it may bring waits in the Parlour, away from the clock.
	var keepsake := ""
	if get_tree().current_scene==self and Cosmetics.count_daily(day):
		keepsake = "\nToday's pocket watch is yours."
		if not Cosmetics.check_chest_rewards().is_empty():
			keepsake += " A Memory Chest waits in the Wardrobe."
	_status.text = "Circuit solved · " + _format_time(elapsed_ms) + (" · practice" if token.is_empty() else " · submitting") + keepsake
	_name.hide()
	_online.hide()
	_practice.text = "Replay daily"
	if _practice.pressed.is_connected(_begin_practice):
		_practice.pressed.disconnect(_begin_practice)
		_practice.pressed.connect(func() -> void: Controls.restart_scene())
	if not token.is_empty():
		_practice.disabled = true
		_back.disabled = true
		var data := await _request("/v1/finish",{"player":player_key,"token":token,"version":Generator.VERSION,"moves":moves})
		if data.is_empty():
			_status.text = "Circuit solved · " + _format_time(elapsed_ms) + " · score not submitted" + keepsake
		else:
			_status.text = "Ranked finish · " + _format_time(int(data.ms)) + keepsake
			_day_board(data)
		token = ""
		_practice.disabled = false
		_back.disabled = false

func _format_time(ms: int) -> String:
	var seconds := float(ms)/1000.0
	return "%d:%06.3f" % [floori(seconds/60.0),fmod(seconds,60.0)]

func puzzle_hint() -> String:
	return "%s · Light all %d relays. Each spell toggles the numbered relays on its plaque. Shoot a lift landing crystal to recall it, or while aboard to change floors." % [Generator.NAMES[tier],stations.size()]

func watch_count() -> String:
	var count := 0
	for i in stations.size():
		if (state & (1<<i)) != 0:
			count += 1
	return "%d/%d" % [count,stations.size()]

func _draw() -> void:
	super._draw()
	for i in stations.size():
		var c := stations[i]
		var lit := (state & (1<<i))!=0
		draw_circle(c,30,Color("d9b6fa") if lit else Color("42344e"))
		draw_arc(c,34,0,TAU,40,Color("b49a7b"),3,true)
		var font := ThemeDB.fallback_font
		draw_string(font,c+Vector2(-24,8),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,48,22,Color("25182f") if lit else Color("e1cee9"))
		var neighbors := PackedStringArray()
		for j in stations.size():
			if (masks[i] & (1<<j)) != 0:
				neighbors.append(str(j+1))
		draw_string(font,c+Vector2(-66,-43)," / ".join(neighbors),HORIZONTAL_ALIGNMENT_CENTER,132,18,Color("d4bda1"))
		draw_line(c+Vector2(0,34),c+Vector2(0,80),Color("8b6e61"),4,true)
