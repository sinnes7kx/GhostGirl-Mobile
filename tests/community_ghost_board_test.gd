extends Node
var failures := 0
var received: Dictionary = {}
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func deliver(board, op: String, data: Dictionary) -> void:
	board._operation = op
	board._completed(HTTPRequest.RESULT_SUCCESS,200,PackedStringArray(),JSON.stringify(data).to_utf8_buffer())
func _run() -> void:
	var board = preload("res://ui/community_ghost_board.gd").new()
	board.hide()
	add_child(board)
	await get_tree().process_frame
	board._endpoint = ""
	board._load_board()
	check(board._list.item_count==0 and board._race.disabled and board._share.disabled,"offline mode has no fabricated opponents")
	board._endpoint = "http://127.0.0.1:8080"
	board._requested_room = "weighed_door"
	var id := "a".repeat(32)
	deliver(board,"list",{"compat":board.COMPAT,"room":"weighed_door","runs":[{"id":id,"ticks":120},{"id":"bad/path","ticks":120},{"id":"b".repeat(32),"ticks":-1}]})
	check(board._entries==[id] and board._list.item_count==1 and board._list.get_item_text(0).contains("Echo AAAAAA"),"valid community rows only")
	board._list.select(0)
	board._sync_buttons()
	check(not board._race.disabled,"selected valid row can race")
	var a := [0,100,620,"hook_idle_right",0,0,false,24,-122,0.43,0.43,1]
	var b := a.duplicate()
	b[0] = 3
	var tape := {"version":2,"room":"weighed_door","ticks":3,"samples":[a,b]}
	board.race_requested.connect(func(value: Dictionary) -> void: received = value)
	deliver(board,"race",{"compat":"old","tape":tape})
	check(received.is_empty(),"incompatible download does not launch")
	var wrong := tape.duplicate(true)
	wrong.room = "lantern_bride"
	deliver(board,"race",{"compat":board.COMPAT,"tape":wrong})
	check(received.is_empty(),"wrong-room download does not launch")
	board.show()
	deliver(board,"race",{"compat":board.COMPAT,"tape":tape})
	check(received.get("room")=="weighed_door" and not board.visible,"validated download emits direct race and closes picker")
	received = {}
	deliver(board,"race",{"compat":board.COMPAT,"tape":tape})
	check(received.is_empty(),"closed picker cannot launch late reply")
	board._operation = "list"
	board._completed(HTTPRequest.RESULT_CANT_CONNECT,0,PackedStringArray(),PackedByteArray())
	check(board._operation.is_empty() and board._status.text.contains("unavailable"),"network failure is recoverable")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
