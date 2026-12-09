extends Control
## Artwork is independent of every native, scene-owned button and record.
const ART := preload("res://ui/menu_art.gd")
const BACKDROP_FIT := preload("res://effects/backdrop_fit.gd")
const PREFS := preload("res://ui/menu_preferences.gd")
const REFERENCE := preload("res://ui/reference_menu.gd")
var _reference_settings: Control
const RECORD_BOARD := preload("res://ui/reference_records.gd")
var _reference_records: Control
var _record_view: Node
const MENU := "res://ui/main_menu.tscn"
const HUB := "res://rooms/seamstress.tscn"
const DAILY := "res://rooms/daily_moon_circuit.tscn"
@export var background_texture: Texture2D
@export var records_background: Texture2D
@export var records_portrait: Texture2D
@export var settings_frame: Texture2D
@export var interface_font: Font
const LANDSCAPE := preload("res://ui/landscape_menu.tscn")
var landscape: Control
@export var menu_music: AudioStream
@export_range(-40.0,0.0,0.5) var menu_music_gain_db := -17.0
var _home_active := true
var _page_tween: Tween
const MOTION := preload("res://ui/menu_motion.gd")
var _has_shown_page := false
var _art_notice: Label
@export_range(0.0,1.0,0.01) var page_fade_seconds := 0.38
@onready var portrait = $PortraitMenu
@onready var music := $MenuMusic as AudioStreamPlayer
var _face: Font
var _main_art: Texture2D
var _records_art: Texture2D
var _records: StopwatchRecords
var _race_button: Button
var _race_dialog: FileDialog
var _community: Window
var _request: HTTPRequest
var _global := false
var _request_pending := false
@onready var main := $Content/Main as VBoxContainer
@onready var settings := $Content/Settings as VBoxContainer
@onready var times := $Content/Times as VBoxContainer
@onready var levels := $Content/Times/Level as OptionButton
@onready var board := $Content/Times/Scroll/Rows as VBoxContainer
@onready var summary := $Content/Times/Status as Label
@onready var daily := $Content/Times/Daily as Button

func _ready() -> void:
	_face = interface_font if interface_font!=null else ART.font()
	_records = StopwatchRecords.new()
	_main_art = background_texture if background_texture!=null else ART.backdrop("main_backdrop")
	_records_art = records_background if records_background!=null else ART.texture("records_backdrop")
	$Backdrop.texture = _main_art
	# Menu compositions must not use the room edge-extension shader.
	BACKDROP_FIT.attach($Backdrop as TextureRect,true)
	$Backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	$RecordPortrait.texture = records_portrait
	# The recovered pack already paints Ghost Girl into its records backdrop.
	var frame := settings_frame if settings_frame!=null else ART.texture("settings_frame")
	$SettingsFrame.texture = frame
	$RecordPortrait.hide()
	$SettingsFrame.hide()
	ART.style_tree($Content,_face)
	var missing := ART.SOURCE.missing_required()
	if not missing.is_empty():
		push_warning("Menu artwork missing or wrong size: "+", ".join(missing)+" | Project: "+ProjectSettings.globalize_path("res://"))
		_art_notice = Label.new()
		_art_notice.name = "ArtworkMissingNotice"
		_art_notice.text = "Menu artwork unavailable · see Output for missing files"
		_art_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_art_notice.add_theme_color_override("font_color",Color("ead8e4"))
		_art_notice.add_theme_font_size_override("font_size",18)
		_art_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_art_notice)
		_art_notice.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		_art_notice.offset_top = 12.0
		_art_notice.offset_bottom = 42.0
		_art_notice.hide()
	else:
		print("Ghost Girl menu: original artwork loaded from "+ART.SOURCE.source_of("exact_main"))
	ART.style_heading($Content/Settings/Title,_face)
	ART.style_heading($Content/Times/Title,_face)
	for i in StopwatchRecords.ROOMS.size():
		levels.add_item(StopwatchRecords.NAMES[i],i)
	levels.item_selected.connect(func(_index: int) -> void: _personal())
	$Content/Main/Start.pressed.connect(_start)
	$Content/Main/First/Wardrobe.pressed.connect(_open_parlour.bind("wardrobe"))
	$Content/Main/First/BestTimes.pressed.connect(_open_times)
	$Content/Main/Second/Settings.pressed.connect(_open_settings)
	$Content/Main/Second/Shop.pressed.connect(_open_parlour.bind("shop"))
	$Content/Main/Leave.pressed.connect(func() -> void: get_tree().quit())
	$Content/Settings/Back.pressed.connect(_home)
	$Content/Times/Back.pressed.connect(_home)
	$Content/Times/Tabs/Personal.pressed.connect(_personal)
	$Content/Times/Tabs/Global.pressed.connect(_show_global)
	daily.pressed.connect(func() -> void: Controls.scene_to(DAILY))
	$Content/Times/Replay.pressed.connect(_replay)
	_race_button = Button.new()
	_race_button.text = "Race ghost"
	ART.style_button(_race_button,_face)
	times.add_child(_race_button)
	times.move_child(_race_button,$Content/Times/Replay.get_index()+1)
	_race_button.pressed.connect(_open_community)
	_setup_settings()
	_reference_settings = $SettingsMenu
	if _reference_settings.configure("exact_settings"):
		_reference_settings.build_settings(_home,_open_parlour.bind("shop"),_open_parlour.bind("wardrobe"))
	_reference_settings.hide()
	_reference_records = REFERENCE.new()
	add_child(_reference_records)
	if _reference_records.configure("records_backdrop") or _reference_records.configure("exact_records"):
		_record_view = RECORD_BOARD.new()
		_reference_records.add_child(_record_view)
		_record_view.configure(_reference_records,_personal,_show_global,_replay_room,_home,func() -> void: Controls.scene_to(DAILY),_open_community)
	_reference_records.hide()
	_request = HTTPRequest.new()
	_request.timeout = 8.0
	_request.body_size_limit = 65536
	add_child(_request)
	_request.request_completed.connect(_on_board)
	# Portrait art is retained in the pack but is not the title screen.
	portrait.hide()
	landscape = get_node_or_null("LandscapeMenu")
	if landscape==null:
		landscape = LANDSCAPE.instantiate()
		add_child(landscape)
	landscape.configure()
	landscape.action_requested.connect(_portrait_action)
	landscape.hide()
	resized.connect(_update_home_layout)
	_home()
	if landscape.visible:
		landscape.focus_start()
	else:
		$Content/Main/Start.grab_focus()
	_start_music()

func _start_music() -> void:
	var track := menu_music
	var path := "res://audio/moonlit_menu.ogg"
	if track==null and ResourceLoader.exists(path):
		track = load(path) as AudioStream
	if track==null:
		return
	if track is AudioStreamOggVorbis:
		track = track.duplicate() as AudioStreamOggVorbis
		track.loop = true
	music.stream = track
	music.bus = &"Music"
	music.volume_db = menu_music_gain_db
	music.play()

func _exit_tree() -> void:
	if is_instance_valid(music):
		music.stop()
		music.stream = null

func _portrait_action(action: String) -> void:
	match action:
		"Start": _start()
		"Wardrobe": _open_parlour("wardrobe")
		"BestTimes": _open_times()
		"Settings": _open_settings()
		"Shop": _open_parlour("shop")
		"Leave": get_tree().quit()

func _update_home_layout() -> void:
	var use_landscape: bool = _home_active and is_instance_valid(landscape) and landscape.available
	portrait.hide()
	if is_instance_valid(landscape):
		landscape.visible = use_landscape
	main.visible = _home_active and not use_landscape
	$Backdrop.visible = not use_landscape and not _home_active
	if is_instance_valid(_art_notice):
		_art_notice.visible = _home_active and not use_landscape
	var narrow := size.x/ maxf(size.y,1.0) < 1.15
	$Content.anchor_left = 0.06 if narrow else 0.39
	$Content.anchor_right = 0.94
	$SettingsFrame.anchor_left = 0.035 if narrow else 0.37
	$SettingsFrame.anchor_right = 0.965 if narrow else 0.96
	$Content.anchor_top = 0.10
	$Content.anchor_bottom = 0.90

func _setup_settings() -> void:
	for name in PREFS.BUSES:
		var slider := settings.get_node(name+"/Slider") as HSlider
		var value := settings.get_node(name+"/Value") as Label
		slider.set_value_no_signal(PREFS.volume(name))
		value.text = "%d%%" % roundi(slider.value*100.0)
		slider.value_changed.connect(func(v: float) -> void:
			PREFS.set_volume(name,v)
			value.text = "%d%%" % roundi(v*100.0))
	var tutorials := $Content/Settings/Tutorials/Toggle as CheckButton
	tutorials.text = ""
	tutorials.set_pressed_no_signal(PREFS.tutorials())
	tutorials.toggled.connect(PREFS.set_tutorials)

func _page(page: Control) -> void:
	_home_active = page==main
	_update_home_layout()
	settings.visible = page==settings
	times.visible = page==times
	$Backdrop.texture = _records_art if page==times and _records_art!=null else _main_art
	$RecordPortrait.visible = page==times and records_portrait!=null
	var exact_settings: bool = page==settings and _reference_settings.available
	_reference_settings.visible = exact_settings
	var exact_times := page==times and is_instance_valid(_record_view)
	_reference_records.visible = exact_times
	$Content.visible = not exact_settings and not exact_times
	if exact_settings:
		_reference_settings.sync_settings()
	$SettingsFrame.visible = page==settings and not exact_settings and $SettingsFrame.texture!=null
	$Backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	BACKDROP_FIT.refresh($Backdrop as TextureRect)
	if exact_times:
		$RecordPortrait.hide()
	$Content/Times/Title.visible = not exact_times
	_update_home_layout()
	if _page_tween!=null and _page_tween.is_valid():
		_page_tween.kill()
	for panel in [main,settings,times,portrait,landscape,_reference_settings,_reference_records]:
		panel.modulate.a = 1.0
	var target: Control = _reference_settings if exact_settings else (_reference_records if exact_times else (landscape if page==main and landscape.visible else page))
	_page_tween = MOTION.reveal(target,_page_tween,page_fade_seconds,_has_shown_page)
	_has_shown_page = true

func home_art_button(action: String) -> BaseButton:
	if landscape.visible:
		return landscape.art.get_node_or_null(action) as BaseButton
	return null

func _home() -> void:
	_page(main)

func _open_settings() -> void:
	_page(settings)

func _open_times() -> void:
	_records = StopwatchRecords.new()
	_page(times)
	_personal()

func _start() -> void:
	var records := StopwatchRecords.new()
	var id: String = StopwatchRecords.ROOMS[0]
	for room_id: String in StopwatchRecords.ROOMS:
		if int(records.entry(room_id).clears)==0:
			id = room_id
			break
	Controls.scene_to("res://rooms/"+id+".tscn")

func _open_parlour(mode: String) -> void:
	Controls.parlour_return_path = MENU
	Controls.parlour_entry_mode = mode
	Controls.scene_to(HUB)

func _clear_rows() -> void:
	for child in board.get_children():
		board.remove_child(child)
		child.queue_free()

func _row(left: String,right: String,accent := Color("eee3ec")) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",ART.record_row())
	panel.custom_minimum_size.y = 42.0
	board.add_child(panel)
	var item := HBoxContainer.new()
	panel.add_child(item)
	for i in 2:
		var label := Label.new()
		label.text = left if i==0 else right
		label.add_theme_font_override("font",_face)
		label.add_theme_font_size_override("font_size",23)
		label.add_theme_color_override("font_color",accent)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL if i==0 else Control.SIZE_SHRINK_END
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		item.add_child(label)

func _personal() -> void:
	_global = false
	if is_instance_valid(_record_view):
		_record_view.show_personal(_records)
	levels.show()
	daily.hide()
	$Content/Times/Replay.show()
	_race_button.show()
	$Content/Times/Tabs/Personal.set_pressed_no_signal(true)
	$Content/Times/Tabs/Global.set_pressed_no_signal(false)
	_clear_rows()
	var id: String = StopwatchRecords.ROOMS[clampi(levels.selected,0,StopwatchRecords.ROOMS.size()-1)]
	var entry := _records.entry(id)
	summary.text = "Your personal best"
	_row("Best time",StopwatchRecords.format_time(int(entry.best)))
	_row("Completed runs",str(entry.clears))
	if int(entry.tier)>=0:
		_row("Stopwatch",StopwatchRecords.TIERS[int(entry.tier)],StopwatchRecords.COLORS[int(entry.tier)])
		_row("Mastery time",StopwatchRecords.format_time(int(entry.route_best)))
	if int(entry.best)==0:
		summary.text = "No recorded time yet"

func _replay() -> void:
	var index := clampi(levels.selected,0,StopwatchRecords.ROOMS.size()-1)
	_replay_room(StopwatchRecords.ROOMS[index])

func _replay_room(room: String) -> void:
	if StopwatchRecords.ROOMS.has(room):
		Controls.race_tape = {}
		Controls.scene_to("res://rooms/"+room+".tscn")

func _open_community() -> void:
	if not is_instance_valid(_community):
		_community = preload("res://ui/community_ghost_board.gd").new()
		_community.hide()
		add_child(_community)
		_community.race_requested.connect(_start_ghost_tape)
		_community.local_file_requested.connect(_open_ghost_file)
	var room: String = StopwatchRecords.ROOMS[clampi(levels.selected,0,StopwatchRecords.ROOMS.size()-1)]
	if is_instance_valid(_record_view) and StopwatchRecords.ROOMS.has(_record_view._selected_room):
		room = _record_view._selected_room
	_community.open_board(room)

func _open_ghost_file() -> void:
	if not is_instance_valid(_race_dialog):
		_race_dialog = FileDialog.new()
		_race_dialog.title = "Choose a ghost replay"
		_race_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_race_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_race_dialog.filters = PackedStringArray(["*.ghost.json ; Ghost replay"])
		add_child(_race_dialog)
		_race_dialog.file_selected.connect(_race_file_selected)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(GhostTape.DIRECTORY))
	_race_dialog.current_dir = ProjectSettings.globalize_path(GhostTape.DIRECTORY)
	_race_dialog.popup_centered_ratio(0.82)

func _race_file_selected(path: String) -> void:
	var tape := GhostTape.read(path)
	if tape.is_empty():
		var notice := AcceptDialog.new()
		notice.title = "Replay unavailable"
		notice.dialog_text = "This replay is invalid or incompatible with this version."
		add_child(notice)
		notice.confirmed.connect(notice.queue_free)
		notice.canceled.connect(notice.queue_free)
		notice.popup_centered()
		return
	_start_ghost_tape(tape)

func _start_ghost_tape(tape: Dictionary) -> void:
	var previous: Dictionary = Controls.race_tape
	Controls.race_tape = tape
	if not Controls.scene_to("res://rooms/"+str(tape.room)+".tscn"):
		Controls.race_tape = previous

func _record_status(message: String, day: String = "") -> void:
	if is_instance_valid(_record_view):
		_record_view.show_global_status(message,day)

func _show_global() -> void:
	_global = true
	levels.hide()
	daily.show()
	$Content/Times/Replay.hide()
	_race_button.hide()
	$Content/Times/Tabs/Personal.set_pressed_no_signal(false)
	$Content/Times/Tabs/Global.set_pressed_no_signal(true)
	_clear_rows()
	summary.text = "Daily Moon Circuit · "+Time.get_date_string_from_system(true)+" UTC"
	var endpoint := str(ProjectSettings.get_setting("daily/leaderboard_url","")).strip_edges().trim_suffix("/")
	if not (endpoint.begins_with("https://") or endpoint.begins_with("http://127.0.0.1:") or endpoint.begins_with("http://localhost:")):
		_row("Online leaderboard not configured","")
		_record_status("Online leaderboard not configured")
		return
	_row("Loading today's best times…","")
	_record_status("Loading today's best times…",Time.get_date_string_from_system(true)+" UTC")
	if _request_pending:
		return
	_request_pending = true
	if _request.request(endpoint+"/v1/daily")!=OK:
		_request_pending = false
		_clear_rows()
		_row("Leaderboard unavailable","")
		_record_status("Leaderboard unavailable")

func _on_board(result: int,code: int,_headers: PackedStringArray,body: PackedByteArray) -> void:
	_request_pending = false
	if not _global or not times.visible:
		return
	_clear_rows()
	if result!=HTTPRequest.RESULT_SUCCESS or code!=200:
		_row("Leaderboard unavailable","")
		_record_status("Leaderboard unavailable")
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not parsed is Dictionary or not parsed.get("leaders",[]) is Array:
		_row("Leaderboard unavailable","")
		_record_status("Leaderboard unavailable")
		return
	var rows: Array = parsed.get("leaders",[])
	if is_instance_valid(_record_view):
		_record_view.show_global_rows(rows,str(parsed.get("day",Time.get_date_string_from_system(true)))+" UTC")
	summary.text = "Daily Moon Circuit · "+str(parsed.get("day",Time.get_date_string_from_system(true)))+" UTC"
	for i in mini(10,rows.size()):
		if not rows[i] is Dictionary:
			continue
		var data: Dictionary = rows[i]
		var accent := Color("eee3ec")
		if i<3:
			accent = [Color("e3c484"),Color("d4d7e5"),Color("c99c87")][i]
		_row("%d.  %s" % [i+1,str(data.get("name","Ghost"))],StopwatchRecords.format_time(int(data.get("ms",0))),accent)
	if rows.is_empty():
		_row("No ranked runs yet","")

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _home_active:
		_home()
		get_viewport().set_input_as_handled()
