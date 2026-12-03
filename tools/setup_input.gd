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
		# The close view toggle (Diablo IV style): L3 is free in play (menus use it for compare while open).
		"zoom_toggle": [_pad_button(JOY_BUTTON_LEFT_STICK), _key(KEY_V)],
		# Screens: Start (or Escape) opens the menu on the inventory (Diablo IV's way); I the inventory, C the
		# character sheet, K the skill tree (and the six skill slots).
		"pause": [_pad_button(JOY_BUTTON_START), _key(KEY_ESCAPE)],
		"inventory": [_key(KEY_I)],
		"character": [_key(KEY_C)],
		"skills_menu": [_key(KEY_K)],
		# M4f: J the Journal (quests, recipes, lore); on a gamepad, Start then LB / RB to its tab.
		"journal": [_key(KEY_J)],
		# Item labels: L toggles them (on a gamepad: the Options tab; View / Back is the map since the M4a owner
		# playtest); holding Alt shows them while they are off. Z cycles the loot-filter preset (on a gamepad: Options tab).
		"toggle_labels": [_key(KEY_L)],
		"show_labels": [_key(KEY_ALT)],
		"cycle_filter": [_key(KEY_Z)],
		# M4a: the full map: View / Back on a gamepad (a tap opens and closes it; owner playtest 2026-11-29: the old
		# 0.4 s hold read as "the map does not open"), Tab on the keyboard.
		"map": [_pad_button(JOY_BUTTON_BACK), _key(KEY_TAB)],
		# Owner 2026-11-30: the town portal, free and unlimited (Diablo IV's): hold 2 s. The d-pad is free in play (the
		# belt drinks on LB), so d-pad up; T on the keyboard. Menus read the d-pad only while they are open.
		"town_portal": [_pad_button(JOY_BUTTON_DPAD_UP), _key(KEY_T)],
		# Owner playtest 2026-12-01: items lying on top of each other. D-right picks which one A takes (the next in reach,
		# its label grows). On keyboard and mouse a click on an item's label already picks it, so no key.
		"loot_next": [_pad_button(JOY_BUTTON_DPAD_RIGHT)],
		# Menus (M1b): LB / RB switch tabs, LT / RT the inventory's side panel (Hearth-Pot, stash, shop). In the
		# inventory the d-pad or left stick moves the cursor, A picks up and places, X is the quick move (equip,
		# stash, sell), Y stokes the Hearth-Pot or drinks; the mouse clicks (right click = quick move). The arrow
		# keys and Enter drive the cursor too. The menu takes these from play while it is open.
		"menu_prev_tab": [_pad_button(JOY_BUTTON_LEFT_SHOULDER)],
		"menu_next_tab": [_pad_button(JOY_BUTTON_RIGHT_SHOULDER)],
		"inv_prev_panel": [_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)],
		"inv_next_panel": [_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)],
		"inv_up": [_pad_button(JOY_BUTTON_DPAD_UP), _axis(JOY_AXIS_LEFT_Y, -1.0), _key(KEY_UP)],
		"inv_down": [_pad_button(JOY_BUTTON_DPAD_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0), _key(KEY_DOWN)],
		"inv_left": [_pad_button(JOY_BUTTON_DPAD_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0), _key(KEY_LEFT)],
		"inv_right": [_pad_button(JOY_BUTTON_DPAD_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0), _key(KEY_RIGHT)],
		"inv_select": [_pad_button(JOY_BUTTON_A), _key(KEY_ENTER)],
		"inv_quick": [_pad_button(JOY_BUTTON_X), _key(KEY_BACKSPACE)],
		# Y / F: stoke the Hearth-Pot or drink (M+KB pass, owner 2026-12-03: Delete read as "destroy"; F is the use key in
		# play too, and menus own the buttons while open).
		"inv_use": [_pad_button(JOY_BUTTON_Y), _key(KEY_F)],
		# M4a owner playtest: drop the held or focused item at the hero's feet. On a pad (owner 2026-12-03, R3 went to
		# the sort) hold X for InventoryView.DROP_HOLD: a tap of X is still the quick move (InventoryView._quick_input).
		# G on the keyboard, pressed twice to confirm; the mouse drops by a click outside the panel with an item held.
		"inv_drop": [_key(KEY_G)],
		# Owner 2026-12-01: the Hearth-Pot's found recipes fold open and shut: View / Back (the map only outside menus), R
		# on the keyboard, or a click on the list's header.
		"inv_recipes": [_pad_button(JOY_BUTTON_BACK), _key(KEY_R)],
		# Owner 2026-12-03: Diablo IV's sort, on R3 (the lock in play; menus own the buttons while open): it sorts the
		# backpack, or the stash tab the cursor is on. O on the keyboard (no WASD), or the Sort chip with the mouse.
		"inv_sort": [_pad_button(JOY_BUTTON_RIGHT_STICK), _key(KEY_O)],
		# UI overhaul S3: the right stick (up / down) scrolls the detail card; PageUp / PageDown and the mouse wheel too.
		"menu_scroll_up": [_axis(JOY_AXIS_RIGHT_Y, -1.0), _key(KEY_PAGEUP)],
		"menu_scroll_down": [_axis(JOY_AXIS_RIGHT_Y, 1.0), _key(KEY_PAGEDOWN)],
		# UI overhaul S4: compare on / off (L3; Shift on the keyboard, which only means "stand still" in play; or click the
		# card's chip), and in compare with a ring, the right stick left / right (or [ and ], or a click on a tab) picks
		# the left or right ring.
		"menu_compare": [_pad_button(JOY_BUTTON_LEFT_STICK), _key(KEY_SHIFT)],
		"menu_ring_left": [_axis(JOY_AXIS_RIGHT_X, -1.0), _key(KEY_BRACKETLEFT)],
		"menu_ring_right": [_axis(JOY_AXIS_RIGHT_X, 1.0), _key(KEY_BRACKETRIGHT)],
		# Debug: cycle the crowd mode (Back now toggles item labels, as plan §3 says), the perf overlay, the minion
		# spike (Thrall cap 16), damage numbers, and two M1b debug drops (The Last Wick; a Tallow and a Soot).
		"debug_crowd_mode": [_key(KEY_F2)],
		"debug_overlay": [_key(KEY_F3)],
		"debug_thrall_spike": [_key(KEY_F4)],
		"toggle_damage_numbers": [_key(KEY_F6)],
		"debug_drop_unique": [_key(KEY_F7)],
		"debug_drop_cinders": [_key(KEY_F8)],
		# The Leech Bolt feel pass on / off (sounds, trail, light, flash, recoil, flinch, splash, wisp), to compare.
		"toggle_feel": [_key(KEY_F9)],
		# M2's look test: the Whiteout's look on / off (heavier snow and fog, sight -40%, enemy outlines within 12 m).
		# Also in Options (for the gamepad).
		"debug_whiteout": [_key(KEY_F10)],
		# Test flags in play (debug builds only; DebugFlags): god mode and no monsters on / off. Either one stops saving.
		"debug_god": [_key(KEY_F11)],
		"debug_nomobs": [_key(KEY_F12)],
		# M3's hound viewer (tools/play.sh hound): one key per clip, and the d-pad / arrows step through them; A or
		# Enter replays the clip. Only the viewer reads these.
		"viewer_next": [_pad_button(JOY_BUTTON_DPAD_RIGHT), _key(KEY_RIGHT)],
		"viewer_prev": [_pad_button(JOY_BUTTON_DPAD_LEFT), _key(KEY_LEFT)],
		"viewer_replay": [_pad_button(JOY_BUTTON_A), _key(KEY_ENTER)],
		"viewer_clip_1": [_key(KEY_1)],
		"viewer_clip_2": [_key(KEY_2)],
		"viewer_clip_3": [_key(KEY_3)],
		"viewer_clip_4": [_key(KEY_4)],
		"viewer_clip_5": [_key(KEY_5)],
		"viewer_clip_6": [_key(KEY_6)],
		"viewer_clip_7": [_key(KEY_7)],
		"viewer_clip_8": [_key(KEY_8)],
		# Menus: B (or Escape) cancels. In play B dodges; menus pause play, so they never collide.
		"ui_cancel": [_key(KEY_ESCAPE), _pad_button(JOY_BUTTON_B)],
		# UI overhaul S1: A presses the focused button (Character's +, the skill slots, Options). Godot's built-in
		# ui_accept has only Enter, keypad Enter and Space, so on a real pad A did nothing there (the tests added it).
		"ui_accept": [_key(KEY_ENTER), _key(KEY_KP_ENTER), _key(KEY_SPACE), _pad_button(JOY_BUTTON_A)],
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
