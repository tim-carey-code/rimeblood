extends SceneTree
## Writes the input map into project.godot. Edit the table below and re-run:
##   godot --headless --audio-driver Dummy --path . -s res://tools/setup_input.gd
## Gamepad first, keyboard and mouse second; every action works on both. Layout: Diablo IV's (owner, 2026-11-28).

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
	# The Diablo IV-style layout the owner chose (2026-11-28). Every binding lives here, as InputMap actions,
	# so a rebind screen later only has to edit actions. R3 / middle mouse lock is ours (Diablo IV has none).
	return {
		# Movement: the left stick on a gamepad; on keyboard and mouse, the left mouse button (click-to-move
		# replaced WASD). The right stick aims and flicks the lock; the mouse cursor aims.
		"move_left": [_axis(JOY_AXIS_LEFT_X, -1.0)],
		"move_right": [_axis(JOY_AXIS_LEFT_X, 1.0)],
		"move_up": [_axis(JOY_AXIS_LEFT_Y, -1.0)],
		"move_down": [_axis(JOY_AXIS_LEFT_Y, 1.0)],
		"aim_left": [_axis(JOY_AXIS_RIGHT_X, -1.0)],
		"aim_right": [_axis(JOY_AXIS_RIGHT_X, 1.0)],
		"aim_up": [_axis(JOY_AXIS_RIGHT_Y, -1.0)],
		"aim_down": [_axis(JOY_AXIS_RIGHT_Y, 1.0)],
		# Left mouse: move, interact and basic attack in one (click an enemy: walk into reach and attack; hold:
		# keep moving or attacking). Hold stand_still (Shift) to attack in place.
		"move_click": [_mouse(MOUSE_BUTTON_LEFT)],
		"stand_still": [_key(KEY_SHIFT)],
		# Gamepad A: basic attack, or interact when next to something (the fire).
		"basic_attack": [_pad_button(JOY_BUTTON_A)],
		# Skill slots: core (Leech Bolt), then slots 1-4 (Clot Shards, Raise Thrall, Red Mist, empty).
		"skill_1": [_pad_button(JOY_BUTTON_X), _mouse(MOUSE_BUTTON_RIGHT)],
		"skill_2": [_pad_button(JOY_BUTTON_Y), _key(KEY_1)],
		"skill_3": [_pad_button(JOY_BUTTON_RIGHT_SHOULDER), _key(KEY_2)],
		"skill_4": [_axis(JOY_AXIS_TRIGGER_LEFT, 1.0), _key(KEY_3)],
		"skill_5": [_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0), _key(KEY_4)],
		# Dodge (towards the cursor on keyboard and mouse, along the left stick on a gamepad).
		"dodge": [_pad_button(JOY_BUTTON_B), _key(KEY_SPACE)],
		# Drink the next draught in the belt, left to right.
		"drink": [_pad_button(JOY_BUTTON_LEFT_SHOULDER), _key(KEY_Q)],
		# Target lock (ours, not Diablo IV's).
		"lock": [_pad_button(JOY_BUTTON_RIGHT_STICK), _mouse(MOUSE_BUTTON_MIDDLE)],
		# Force-interact (resting at the fire is also a left click on it, or A next to it).
		"interact": [_key(KEY_F)],
		# Camera zoom (mouse wheel), within a small range.
		"zoom_in": [_mouse(MOUSE_BUTTON_WHEEL_UP)],
		"zoom_out": [_mouse(MOUSE_BUTTON_WHEEL_DOWN)],
		# Screens: Start (or Escape) opens the menu; C the character sheet, K the skill tree.
		"pause": [_pad_button(JOY_BUTTON_START), _key(KEY_ESCAPE)],
		"character": [_key(KEY_C)],
		"skills_menu": [_key(KEY_K)],
		# Debug: cycle the crowd mode, the perf overlay, the minion spike (Thrall cap 16), damage numbers.
		"debug_crowd_mode": [_pad_button(JOY_BUTTON_BACK), _key(KEY_F2)],
		"debug_overlay": [_key(KEY_F3)],
		"debug_thrall_spike": [_key(KEY_F4)],
		"toggle_damage_numbers": [_key(KEY_F6)],
		# Menus: B (or Escape) cancels. In play B dodges; menus pause play, so they never collide.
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
