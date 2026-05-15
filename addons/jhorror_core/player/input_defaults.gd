class_name JHInputDefaults
extends RefCounted
## Registers the default input actions used by the core, if the project has not defined them.
## Keeps project.godot free of long serialized input lists and makes the core drop-in reusable.

const KEYS: Dictionary = {
	&"move_forward": [KEY_W, KEY_UP],
	&"move_back": [KEY_S, KEY_DOWN],
	&"move_left": [KEY_A, KEY_LEFT],
	&"move_right": [KEY_D, KEY_RIGHT],
	&"interact": [KEY_E],
	&"cancel": [],
	&"phone_light": [KEY_F],
	&"camcorder": [KEY_C],
	&"camcorder_reload": [KEY_R],
	&"sprint": [KEY_SHIFT],
	&"open_note": [KEY_TAB],
	&"pause": [KEY_ESCAPE],
}

const MOUSE: Dictionary = {
	&"interact": [MOUSE_BUTTON_LEFT],
	&"cancel": [MOUSE_BUTTON_RIGHT],
	&"camcorder": [MOUSE_BUTTON_RIGHT],
}

const PAD_BUTTONS: Dictionary = {
	&"interact": [JOY_BUTTON_A],
	&"cancel": [JOY_BUTTON_B],
	&"phone_light": [JOY_BUTTON_Y],
	&"camcorder": [JOY_BUTTON_LEFT_SHOULDER],
	&"camcorder_reload": [JOY_BUTTON_X],
	&"sprint": [JOY_BUTTON_LEFT_STICK],
	&"open_note": [JOY_BUTTON_BACK],
	&"pause": [JOY_BUTTON_START],
}

## Left stick axes: action -> [axis, direction]
const PAD_AXES: Dictionary = {
	&"move_forward": [JOY_AXIS_LEFT_Y, -1.0],
	&"move_back": [JOY_AXIS_LEFT_Y, 1.0],
	&"move_left": [JOY_AXIS_LEFT_X, -1.0],
	&"move_right": [JOY_AXIS_LEFT_X, 1.0],
	&"look_up": [JOY_AXIS_RIGHT_Y, -1.0],
	&"look_down": [JOY_AXIS_RIGHT_Y, 1.0],
	&"look_left": [JOY_AXIS_RIGHT_X, -1.0],
	&"look_right": [JOY_AXIS_RIGHT_X, 1.0],
}


static func ensure_actions() -> void:
	var all: Array = []
	for d: Dictionary in [KEYS, MOUSE, PAD_BUTTONS, PAD_AXES]:
		for a: StringName in d.keys():
			if not all.has(a):
				all.append(a)
	for action: StringName in all:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		for k: Key in KEYS.get(action, []):
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
		for b: MouseButton in MOUSE.get(action, []):
			var mb := InputEventMouseButton.new()
			mb.button_index = b
			InputMap.action_add_event(action, mb)
		for j: JoyButton in PAD_BUTTONS.get(action, []):
			var jb := InputEventJoypadButton.new()
			jb.button_index = j
			InputMap.action_add_event(action, jb)
		if PAD_AXES.has(action):
			var jm := InputEventJoypadMotion.new()
			jm.axis = PAD_AXES[action][0]
			jm.axis_value = PAD_AXES[action][1]
			InputMap.action_add_event(action, jm)
