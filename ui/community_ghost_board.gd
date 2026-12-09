extends Window
## Unranked, opt-in community ghosts. No automatic uploads or account identity.
signal race_requested(tape: Dictionary)
signal local_file_requested
const COMPAT := "campaign-2026-12-09-v1"
const KEY_PATH := "user://ghost_board_owner.cfg"
const ART := preload("res://ui/menu_art.gd")
var _room: OptionButton
var _list: ItemList
var _status: Label
var _race: Button
var _share: Button
var _remove: Button
var _refresh: Button
var _request: HTTPRequest
var _confirm: ConfirmationDialog
var _entries: Array[String] = []
var _operation := ""
var _requested_room := ""
var _selected_id := ""
var _pending_tape: Dictionary = {}
var _endpoint := ""

func _ready() -> void:
	title = "Community echoes"
	transient = true
	exclusive = true
	min_size = Vector2i(430,360)
	close_requested.connect(hide)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,14)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",8)
	margin.add_child(column)
	var heading := Label.new()
	heading.text = "Community echoes · unverified runs"
	column.add_child(heading)
	_room = OptionButton.new()
	for i in StopwatchRecords.ROOMS.size():
		_room.add_item(StopwatchRecords.NAMES[i],i)
	column.add_child(_room)
	_room.item_selected.connect(func(_index: int) -> void: _load_board())
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_status)
	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.custom_minimum_size.y = 90
	column.add_child(_list)
	_list.item_selected.connect(func(_index: int) -> void: _sync_buttons())
	_list.item_activated.connect(func(_index: int) -> void: _race_selected())
	var actions := HBoxContainer.new()
	column.add_child(actions)
	_race = _button(actions,"Race selected",_race_selected)
	_refresh = _button(actions,"Refresh",_load_board)
	var sharing := HBoxContainer.new()
	column.add_child(sharing)
	_share = _button(sharing,"Share my best",_ask_share)
	_remove = _button(sharing,"Remove my shared runs",_ask_remove)
	_button(column,"Open replay file",func() -> void: hide(); local_file_requested.emit())
	_button(column,"Back",hide)
	ART.style_tree(column,ART.font())
	_request = HTTPRequest.new()
	_request.timeout = 12.0
	_request.body_size_limit = GhostTape.MAX_BYTES
	_request.max_redirects = 0
	add_child(_request)
	_request.request_completed.connect(_completed)
	_confirm = ConfirmationDialog.new()
	_confirm.exclusive = true
	_confirm.confirmed.connect(_confirmed)
	_confirm.canceled.connect(func() -> void: _pending_tape = {})
	add_child(_confirm)

func _button(parent: Container, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func open_board(room: String) -> void:
	_room.select(maxi(0,StopwatchRecords.ROOMS.find(room)))
	_endpoint = str(ProjectSettings.get_setting("daily/leaderboard_url","")).strip_edges().trim_suffix("/")
	popup_centered(Vector2i(680,520))
	if _operation.is_empty():
		_load_board()

func _room_id() -> String:
	return StopwatchRecords.ROOMS[clampi(_room.selected,0,StopwatchRecords.ROOMS.size()-1)]

func _configured() -> bool:
	return _endpoint.begins_with("https://") or _endpoint.begins_with("http://127.0.0.1:") or _endpoint.begins_with("http://localhost:")

func _key(create: bool = false) -> String:
	var config := ConfigFile.new()
	config.load(KEY_PATH)
	var key := str(config.get_value("private","owner",""))
	var pattern := RegEx.new()
	pattern.compile("^[a-f0-9]{64}$")
	if pattern.search(key)!=null:
		return key
	if not create:
		return ""
	key = Crypto.new().generate_random_bytes(32).hex_encode()
	if key.length()!=64:
		return ""
	config.set_value("private","owner",key)
	return key if config.save(KEY_PATH)==OK else ""

func _sync_buttons() -> void:
	var idle := _operation.is_empty()
	var online := idle and _configured()
	_room.disabled = not idle
	_refresh.disabled = not online
	_race.disabled = not online or _list.get_selected_items().is_empty()
	_share.disabled = not online or not FileAccess.file_exists(GhostTape.DIRECTORY.path_join(_room_id()+".ghost.json"))
	_remove.disabled = not online or _key().is_empty()

func _load_board() -> void:
	if not _operation.is_empty():
		return
	_entries.clear()
	_list.clear()
	if not _configured():
		_status.text = "Community service not configured. Local replay files still work."
		_sync_buttons()
		return
	_requested_room = _room_id()
	_send("list","/v1/ghosts?room="+_requested_room+"&compat="+COMPAT)

func _send(operation: String, path: String, data: Dictionary = {}) -> void:
	if not _operation.is_empty() or not _configured():
		return
	_operation = operation
	_status.text = "Contacting the community…"
	_sync_buttons()
	var error: Error
	if data.is_empty():
		error = _request.request(_endpoint+path)
	else:
		error = _request.request(_endpoint+path,PackedStringArray(["Content-Type: application/json"]),HTTPClient.METHOD_POST,JSON.stringify(data))
	if error!=OK:
		_operation = ""
		_status.text = "Community service unavailable."
		_sync_buttons()

func _race_selected() -> void:
	var selected := _list.get_selected_items()
	if not _operation.is_empty() or selected.is_empty() or selected[0]>=_entries.size():
		return
	_requested_room = _room_id()
	_selected_id = _entries[selected[0]]
	_send("race","/v1/ghosts/"+_selected_id+"?compat="+COMPAT)

func _ask_share() -> void:
	if not _operation.is_empty():
		return
	_pending_tape = GhostTape.read(GhostTape.DIRECTORY.path_join(_room_id()+".ghost.json"))
	if _pending_tape.is_empty() or _pending_tape.get("room")!=_room_id():
		_status.text = "Complete this room to record a compatible replay."
		return
	_confirm.title = "Publish replay?"
	_confirm.dialog_text = "Anyone can download and race this recorded movement. No real name is shared. Your previous share for this room is replaced. Expires after 30 days; remove your shares at any time."
	_confirm.ok_button_text = "Publish"
	_confirm.popup_centered(Vector2i(460,220))

func _ask_remove() -> void:
	_pending_tape = {}
	_confirm.title = "Remove shared replays?"
	_confirm.dialog_text = "Remove all replays published from this installation. Copies already downloaded by other players cannot be recalled."
	_confirm.ok_button_text = "Remove"
	_confirm.popup_centered(Vector2i(460,180))

func _confirmed() -> void:
	var sharing := not _pending_tape.is_empty()
	var key := _key(sharing)
	if key.is_empty():
		_status.text = "Could not read or save your private removal key."
		return
	var data := {"compat":COMPAT,"owner":key}
	if sharing:
		data["consent"] = true
		data["tape"] = _pending_tape
		_pending_tape = {}
		_send("share","/v1/ghosts/share",data)
	else:
		_send("remove","/v1/ghosts/remove",data)

func _completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var operation := _operation
	_operation = ""
	if result!=HTTPRequest.RESULT_SUCCESS or code!=200:
		_status.text = "Community unavailable or incompatible. Try again later."
		_sync_buttons()
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not parsed is Dictionary:
		_status.text = "Community unavailable or incompatible. Try again later."
		_sync_buttons()
		return
	if operation=="list":
		_entries.clear()
		_list.clear()
		var rows: Variant = parsed.get("runs")
		if parsed.get("compat")!=COMPAT or parsed.get("room")!=_requested_room or not rows is Array:
			_status.text = "Incompatible community list."
			_sync_buttons()
			return
		var pattern := RegEx.new()
		pattern.compile("^[a-f0-9]{32}$")
		for row in rows.slice(0,30):
			if not row is Dictionary or not row.get("id") is String or pattern.search(row.id)==null or not GhostTape.number(row.get("ticks"),1,GhostTape.MAX_TICKS,true):
				continue
			_entries.append(row.id)
			_list.add_item("Echo "+row.id.left(6).to_upper()+"     ·     "+StopwatchRecords.format_time(GhostTape.milliseconds(int(row.ticks))))
		_status.text = "No shared runs for this room yet." if _entries.is_empty() else "Choose an echo to race."
	elif operation=="race":
		var tape := GhostTape.validate(parsed.get("tape"))
		if parsed.get("compat")!=COMPAT or tape.is_empty() or tape.get("room")!=_requested_room:
			_status.text = "This replay is invalid or incompatible."
		elif visible:
			hide()
			race_requested.emit(tape)
	elif operation in ["share","remove"]:
		_load_board()
		return
	_sync_buttons()
