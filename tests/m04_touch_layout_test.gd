extends Node
## Synthetic safe rectangles exercise layout independently of desktop OS insets.
class MockSafeTouch extends TouchControls:
	var safe := Rect2(0,0,1280,720)
	func _safe_rect() -> Rect2:
		return safe
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func _run() -> void:
	var t := MockSafeTouch.new()
	add_child(t)
	await get_tree().process_frame
	for safe in [Rect2(0,0,1280,720),Rect2(74,20,1452,680),Rect2(42,0,1516,720),Rect2(20,12,920,680),Rect2(26,12,580,310)]:
		t.safe = safe
		for mirror in [false,true]:
			for scale_factor in [0.92,1.2]:
				t.configure(mirror,scale_factor,0.35)
				await get_tree().process_frame
				var centers := t._buttons()
				var valid := true
				for action: String in centers:
					var center: Vector2 = centers[action]
					var radius := t._radius(action)
					valid = valid and safe.encloses(Rect2(center-Vector2.ONE*radius,Vector2.ONE*radius*2.0))
					for other: String in centers:
						if other!=action:
							valid = valid and center.distance_to(centers[other])>=radius+t._radius(other)
				var pad := Rect2(t._pad_art.position,t._pad_art.size)
				valid = valid and safe.encloses(pad)
				for action: String in centers:
					valid = valid and pad.get_center().distance_to(centers[action])>=t._radius(action)+pad.size.x*0.5
				check(valid,"all hit areas separate and inside safe rect %s mirror=%s scale=%s" % [safe,mirror,scale_factor])
	# Check renderer skips identical assignments after fade settles, but reacts
	# to locked-spell changes, carry illumination and new safe area geometry.
	t.safe = Rect2(0,0,1280,720)
	t.configure(false,1.0,0.35)
	t._idle = 10.0
	t._process(0.0)
	var hook_art := t._art_nodes["hook"] as TextureRect
	var original := hook_art.position
	hook_art.position += Vector2(1,0)
	t._process(0.0)
	check(hook_art.position==original+Vector2(1,0),"idle renderer avoids redundant texture property assignments")
	t.spell_enabled = true
	t.hand_label = "Throw"
	t._process(0.0)
	check(hook_art.position==original and t._context.text.is_empty() and not t._context.visible and (t._art_nodes["hand"] as TextureRect).modulate.r>1.0,"carry context refreshes painted hand without text")
	t.safe = Rect2(30,10,1220,690)
	t._process(0.0)
	check(hook_art.position!=original,"safe rectangle change refreshes art")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
