class_name Bindings
extends RefCounted
## Shown names for the buttons bound to an action, read from the InputMap (written by tools/setup_input.gd),
## so the HUD follows the bindings and a rebind screen later only has to change InputMap actions.

const PAD_BUTTONS := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_LEFT_STICK: "L3",
	JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_START: "Start", JOY_BUTTON_BACK: "Back",
	JOY_BUTTON_DPAD_UP: "D-up", JOY_BUTTON_DPAD_DOWN: "D-down", JOY_BUTTON_DPAD_LEFT: "D-left", JOY_BUTTON_DPAD_RIGHT: "D-right",
}
## S10: the PlayStation names for the pad's buttons (the sticks, L3 / R3 and the d-pad read the same).
const PLAYSTATION := {"A": "✕", "B": "○", "X": "□", "Y": "△", "LB": "L1", "RB": "R1", "LT": "L2", "RT": "R2", "Start": "Options", "Back": "Create"}
## "xbox" or "playstation" (Options, Tuning.glyph_set).
static var glyph_set := "xbox"

const MOUSE := {
	MOUSE_BUTTON_LEFT: "LMB", MOUSE_BUTTON_RIGHT: "RMB", MOUSE_BUTTON_MIDDLE: "MMB",
	MOUSE_BUTTON_WHEEL_UP: "Wheel up", MOUSE_BUTTON_WHEEL_DOWN: "Wheel down",
}

## Short keycap names for keys whose engine name is long or unclear (M+KB pass, owner 2026-12-03).
const KEY_NAMES := {
	"Escape": "Esc", "BracketLeft": "[", "BracketRight": "]", "PageUp": "PgUp", "PageDown": "PgDn", "Delete": "Del",
	"Comma": ",", "Period": ".", "Slash": "/", "Semicolon": ";", "Apostrophe": "'", "QuoteLeft": "`", "Minus": "-", "Equal": "=",
	"BackSlash": "\\", "Backslash": "\\",
}

## The first binding of `action` for a gamepad (pad = true) or for keyboard and mouse; "" if none.
static func label(action: String, pad: bool) -> String:
	var l := _label(action, pad)
	if pad and glyph_set == "playstation":
		return PLAYSTATION.get(l, l)
	return l

static func _label(action: String, pad: bool) -> String:
	if not InputMap.has_action(action):
		return ""
	for e in InputMap.action_get_events(action):
		if pad and e is InputEventJoypadButton:
			return PAD_BUTTONS.get((e as InputEventJoypadButton).button_index, "Pad %d" % (e as InputEventJoypadButton).button_index)
		if pad and e is InputEventJoypadMotion:
			match (e as InputEventJoypadMotion).axis:
				JOY_AXIS_TRIGGER_LEFT: return "LT"
				JOY_AXIS_TRIGGER_RIGHT: return "RT"
				JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y: return "LS"
				JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y: return "RS"
		if not pad and e is InputEventMouseButton:
			return MOUSE.get((e as InputEventMouseButton).button_index, "Mouse %d" % (e as InputEventMouseButton).button_index)
		if not pad and e is InputEventKey:
			var k := e as InputEventKey
			var n := OS.get_keycode_string(k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode)
			return KEY_NAMES.get(n, n)
	return ""
