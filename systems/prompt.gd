class_name Prompt
extends RefCounted
## Button prompts in shown text (world events plan, owner-approved 2026-12-03): a string carries `{action}` tokens and
## `fill()` puts in the button bound to that action for the device the hero used last, from the live InputMap
## (`Bindings.label`), so a rebind or the PlayStation glyphs show at once. Written the hint bar's way, "A Thaw".
##
## `{use}` is the world's use button: A on a pad (A interacts when something is in reach), and the left click or the
## interact key on keyboard and mouse ("LMB / F"). Any other `{name}` is the InputMap action of that name; an unknown
## or unbound action is left as written so a typo shows.

static func fill(text: String, pad: bool) -> String:
	if not text.contains("{"):
		return text
	var out := ""
	var i := 0
	while i < text.length():
		var open := text.find("{", i)
		if open < 0:
			out += text.substr(i)
			break
		var close := text.find("}", open)
		if close < 0:
			out += text.substr(i)
			break
		out += text.substr(i, open - i)
		var tok := text.substr(open + 1, close - open - 1)
		var l := button(tok, pad)
		out += l if l != "" else text.substr(open, close - open + 1)
		i = close + 1
	return out

## The shown button for one token (see the header); "" when the action has no binding for that device.
static func button(token: String, pad: bool) -> String:
	if token == "use":
		if pad:
			var a := Bindings.label("basic_attack", true)
			return a if a != "" else "A"      # the tests strip the pad's bindings
		var click := Bindings.label("move_click", false)
		var key := Bindings.label("interact", false)
		if click == "" and key == "":
			return "LMB"
		return click + " / " + key if click != "" and key != "" else click + key
	return Bindings.label(token, pad)

## A thing-to-use hint: "{use} <what>" filled for the device.
static func use_hint(what: String, pad: bool) -> String:
	return fill("{use} " + what, pad)
