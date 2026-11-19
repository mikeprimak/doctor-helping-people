extends Node
## Registers the input actions from the design doc's control table (§12), for
## keyboard and gamepad together. Done in code so the bindings live in one
## readable place. Either device works at any time; the HUD shows hints for
## whichever one was touched last.

const ALL_DEVICES := -1

var using_gamepad := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Gamepad: X (left face) goes, A (bottom face) slows and reverses, the
	# D-pad or left stick steers. No triggers.
	_action(&"accelerate", [KEY_W, KEY_UP], [JOY_BUTTON_X])
	_action(&"brake", [KEY_S, KEY_DOWN], [JOY_BUTTON_A])
	_action(&"steer_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]])
	_action(&"steer_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]])
	_action(&"boost", [KEY_SPACE], [JOY_BUTTON_B])
	_action(&"drift", [KEY_SHIFT], [JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_Y])
	_action(&"camera_left", [], [], [[JOY_AXIS_RIGHT_X, -1.0]])
	_action(&"camera_right", [], [], [[JOY_AXIS_RIGHT_X, 1.0]])
	_action(&"camera_reset", [KEY_R], [JOY_BUTTON_RIGHT_STICK])
	_action(&"call_prev", [KEY_Q])
	_action(&"call_next", [KEY_E])
	_action(&"pause", [KEY_ESCAPE], [JOY_BUTTON_START])
	_action(&"confirm", [KEY_ENTER, KEY_KP_ENTER], [JOY_BUTTON_A])
	_action(&"back", [KEY_BACKSPACE], [JOY_BUTTON_B])
	# Menus (pause): make sure the gamepad's A presses the focused button and
	# the D-pad moves between buttons, whatever the engine defaults are.
	_add_button(&"ui_accept", JOY_BUTTON_A)
	_add_button(&"ui_up", JOY_BUTTON_DPAD_UP)
	_add_button(&"ui_down", JOY_BUTTON_DPAD_DOWN)
	# With a gamepad plugged in, its picture shows from the start, not only
	# after its first button press.
	using_gamepad = _pad_connected()
	Input.joy_connection_changed.connect(func(_device: int, _connected: bool) -> void: using_gamepad = _pad_connected())


func _pad_connected() -> bool:
	return not Input.get_connected_joypads().is_empty()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		using_gamepad = true
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) > 0.5:
			using_gamepad = true
	elif (event is InputEventKey or event is InputEventMouseButton) and not _pad_connected():
		# A key press (Enter on a card, say) only switches back to keyboard
		# hints when no gamepad is plugged in.
		using_gamepad = false


func _add_button(action: StringName, button: JoyButton) -> void:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and (ev as InputEventJoypadButton).button_index == button:
			return
	var ev := InputEventJoypadButton.new()
	ev.device = ALL_DEVICES
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func _action(action: StringName, keys: Array, buttons: Array = [], axes: Array = []) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.2)
	for key: int in keys:
		var ev := InputEventKey.new()
		ev.device = ALL_DEVICES
		ev.physical_keycode = key as Key
		InputMap.action_add_event(action, ev)
	for button: int in buttons:
		var ev := InputEventJoypadButton.new()
		ev.device = ALL_DEVICES
		ev.button_index = button as JoyButton
		InputMap.action_add_event(action, ev)
	for axis: Array in axes:
		var ev := InputEventJoypadMotion.new()
		ev.device = ALL_DEVICES
		ev.axis = axis[0] as JoyAxis
		ev.axis_value = axis[1]
		InputMap.action_add_event(action, ev)
