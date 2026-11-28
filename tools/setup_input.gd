extends SceneTree
## Writes the input map into project.godot. Edit the table below and re-run:
##   godot --headless --audio-driver Dummy --path . -s res://tools/setup_input.gd
## Gamepad first, keyboard and mouse second; every action works on both.

const DEADZONE := 0.2

func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e

func _mouse(button: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	return e

func _pad_button(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.device = -1
	return e

func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	e.device = -1
	return e

func _actions() -> Dictionary:
	return {
		# Left stick or WASD: move.
		"move_left": [_axis(JOY_AXIS_LEFT_X, -1.0), _key(KEY_A)],
		"move_right": [_axis(JOY_AXIS_LEFT_X, 1.0), _key(KEY_D)],
		"move_up": [_axis(JOY_AXIS_LEFT_Y, -1.0), _key(KEY_W)],
		"move_down": [_axis(JOY_AXIS_LEFT_Y, 1.0), _key(KEY_S)],
		# Right stick: face a direction (the mouse cursor does the same on keyboard and mouse).
		"aim_left": [_axis(JOY_AXIS_RIGHT_X, -1.0)],
		"aim_right": [_axis(JOY_AXIS_RIGHT_X, 1.0)],
		"aim_up": [_axis(JOY_AXIS_RIGHT_Y, -1.0)],
		"aim_down": [_axis(JOY_AXIS_RIGHT_Y, 1.0)],
		# Click on the ground: walk there on the navmesh.
		"move_click": [_mouse(MOUSE_BUTTON_LEFT)],
		# The M0 test skill (an area burst around the player).
		"skill_1": [_pad_button(JOY_BUTTON_A), _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0), _mouse(MOUSE_BUTTON_RIGHT), _key(KEY_Q), _key(KEY_SPACE)],
		# Debug: cycle the crowd mode, toggle the perf overlay.
		"debug_crowd_mode": [_pad_button(JOY_BUTTON_BACK), _key(KEY_F2)],
		"debug_overlay": [_key(KEY_F3)],
		# Menus: B (or Escape) cancels, Start (or Escape) pauses. R3 (right stick press) is kept free for
		# target lock (owner's request), so nothing here may bind JOY_BUTTON_RIGHT_STICK.
		"ui_cancel": [_key(KEY_ESCAPE), _pad_button(JOY_BUTTON_B)],
		"pause": [_pad_button(JOY_BUTTON_START), _key(KEY_ESCAPE)],
	}

func _init() -> void:
	# Clear every custom action first so removed ones do not linger.
	for prop in ProjectSettings.get_property_list():
		var n: String = prop.name
		if n.begins_with("input/") and not n.begins_with("input/ui_") :
			ProjectSettings.clear(n)
	var actions := _actions()
	for action: String in actions:
		ProjectSettings.set_setting("input/" + action, {"deadzone": DEADZONE, "events": actions[action]})
	var err := ProjectSettings.save()
	print("setup_input: wrote %d actions (%s)" % [actions.size(), error_string(err)])
	quit(0 if err == OK else 1)
