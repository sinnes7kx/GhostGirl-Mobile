extends Node2D
const GOTHIC := preload("res://ui/gothic_theme.gd")
const COSMETIC_SCRIPT := preload("res://autoload/cosmetics.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var t := TouchControls.new()
	add_child(t)
	await get_tree().process_frame
	t.configure(false, 1.0, 0.35)
	check(t._art_nodes.size() == 4 and t.get_child_count() == 7, "painted controls and context label")
	check(t._radius("hook") / t._radius("jump") < 1.12, "small hook size difference")
	check(t._art_nodes.hook.texture != null and t._art_nodes.spell.texture != null, "painted skill artwork loaded")
	var buttons := t._buttons()
	t._touch_down(1, buttons.hook)
	t._touch_down(2, buttons.hook)
	t._touch_up(1)
	check(Input.is_action_pressed("hook"), "multiple fingers hold same action")
	t._touch_up(2)
	check(not Input.is_action_pressed("hook"), "last finger releases action")
	t.hide()
	t.show()
	t.configure(true, 1.0, 0.35)
	check(t._buttons().hook.x < get_viewport_rect().get_center().x, "mirrored layout")
	t.spell_enabled = false
	t._touch_down(3, t._buttons().spell)
	check(not Input.is_action_pressed("spell"), "locked spell does not fire")
	var button := Button.new()
	GOTHIC.apply_button(button)
	check(button.get_theme_stylebox("normal") is StyleBoxTexture, "menu uses authored texture")
	button.free()
	# Exercise visual look resolution without touching the actual user's save.
	var wardrobe := COSMETIC_SCRIPT.new()
	var default_look: Dictionary = wardrobe.hook_appearance()
	check(default_look.chain == Color.WHITE, "default chain is polished silver")
	wardrobe.owned.append({"id":"hook_bleeding_heart","tint":1,"wear":0,"shimmer":false})
	wardrobe.equipped["hook"] = 0
	var old_look: Dictionary = wardrobe.hook_appearance()
	check(old_look.chain == Color.WHITE and old_look.head != default_look.head, "legacy hook tint and default chain")
	wardrobe.owned[0]["chain_variant"] = 2
	var new_look: Dictionary = wardrobe.hook_appearance()
	check(new_look.chain != old_look.chain and new_look.head == old_look.head, "one equipped item has independent head and chain appearance")
	wardrobe.free()
	print("RESULT %d failures" % failures)
	get_tree().quit(1 if failures else 0)
