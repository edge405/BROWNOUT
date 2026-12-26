extends Node
## Autoload "Controls". Registers input actions in one place.

const MAP := {
	"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
	"run": [KEY_SHIFT], "crouch": [KEY_C, KEY_CTRL], "use": [KEY_E], "refuse": [KEY_Q], "light": [KEY_F],
	"spend": [KEY_R], "notes": [KEY_TAB], "pause": [KEY_ESCAPE], "calm": [KEY_X], "drop": [KEY_G],
	"slot1": [KEY_1], "slot2": [KEY_2], "slot3": [KEY_3], "slot4": [KEY_4], "slot5": [KEY_5], "slot_next": [], "slot_prev": [],
}

func _enter_tree() -> void:
	for action: String in MAP:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: Key in MAP[action]:
			var e := InputEventKey.new()
			e.physical_keycode = key
			InputMap.action_add_event(action, e)
	for w: Array in [["slot_next", MOUSE_BUTTON_WHEEL_DOWN], ["slot_prev", MOUSE_BUTTON_WHEEL_UP]]:
		var turn := InputEventMouseButton.new()
		turn.button_index = w[1]
		InputMap.action_add_event(w[0], turn)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("use", click)
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("light", right)
