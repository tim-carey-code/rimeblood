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
		# Click on the ground: walk there on the navmesh (on an enemy: the basic attack; on the fire: rest).
		"move_click": [_mouse(MOUSE_BUTTON_LEFT)],
		# Combat (GAME_PLAN.md §3). A: basic attack (or rest when next to the fire). X, Y, B, RB, RT: skills
		# 1-5, the movement skill (Red Mist) on RB. LT: dodge. R3: target lock (and nothing else).
		# Keyboard: WASD moves (kept from M0), so the skill keys are right mouse, Q, E, R; Space dodges;
		# middle mouse or T locks; F rests at the fire; 1-4 drink.
		"basic_attack": [_pad_button(JOY_BUTTON_A)],
		"skill_1": [_pad_button(JOY_BUTTON_X), _mouse(MOUSE_BUTTON_RIGHT)],
		"skill_2": [_pad_button(JOY_BUTTON_Y), _key(KEY_Q)],
		"skill_3": [_pad_button(JOY_BUTTON_B), _key(KEY_E)],
		"skill_4": [_pad_button(JOY_BUTTON_RIGHT_SHOULDER), _key(KEY_R)],
		"skill_5": [_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)],
		"dodge": [_axis(JOY_AXIS_TRIGGER_LEFT, 1.0), _key(KEY_SPACE)],
		"lock": [_pad_button(JOY_BUTTON_RIGHT_STICK), _mouse(MOUSE_BUTTON_MIDDLE), _key(KEY_T)],
		"interact": [_key(KEY_F)],
		# The 1-row belt: d-pad left, up, right, down = slots 1-4 (keys 1-4).
		"belt_1": [_pad_button(JOY_BUTTON_DPAD_LEFT), _key(KEY_1)],
		"belt_2": [_pad_button(JOY_BUTTON_DPAD_UP), _key(KEY_2)],
		"belt_3": [_pad_button(JOY_BUTTON_DPAD_RIGHT), _key(KEY_3)],
		"belt_4": [_pad_button(JOY_BUTTON_DPAD_DOWN), _key(KEY_4)],
		# Screens: Start (or Escape) opens the menu; C the character sheet, K the skill tree.
		"pause": [_pad_button(JOY_BUTTON_START), _key(KEY_ESCAPE)],
		"character": [_key(KEY_C)],
		"skills_menu": [_key(KEY_K)],
		# Debug: cycle the crowd mode, the perf overlay, the minion spike (Thrall cap 16), damage numbers.
		"debug_crowd_mode": [_pad_button(JOY_BUTTON_BACK), _key(KEY_F2)],
		"debug_overlay": [_key(KEY_F3)],
		"debug_thrall_spike": [_key(KEY_F4)],
		"toggle_damage_numbers": [_key(KEY_F6)],
		# Menus: B (or Escape) cancels. R3 (right stick press) is target lock only (owner's request).
		"ui_cancel": [_key(KEY_ESCAPE), _pad_button(JOY_BUTTON_B)],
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
