extends Node
## Registers the input actions in code so project.godot stays readable.
## Keyboard is for desktop testing; touch drives the same actions (ui/touch_controls.gd).

var parlour_return_path := ""
var parlour_entry_mode := ""
# Full 2D movement-pad direction. Neutral retains accessible auto-targeting.
var hook_pad_aim := Vector2.ZERO
var hook_pad_active := false

const ACTIONS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE, KEY_W, KEY_UP],
	"hook": [KEY_J, KEY_E],
	"hand": [KEY_K, KEY_F],
	"spell": [KEY_L, KEY_Q],
}

func _enter_tree() -> void:
	for action: String in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for key: int in ACTIONS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)

func _ready() -> void:
	preload("res://ui/menu_preferences.gd").apply_audio()
