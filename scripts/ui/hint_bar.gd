class_name HintBar
extends Control
## The menu's hint bar (UI_OVERHAUL_SPEC §3): the actions for what is under the cursor on the left, the global ones on
## the right. Every glyph comes from the live bindings (`Bindings.label()`), never from fixed text, so remapping an
## action changes its hint with no other work.
##
## An entry is [actions, text] or [actions, text, mouse_label]: `actions` is one action name or an Array of them (one glyph
## each, e.g. LT and RT); `mouse_label` (a click: "LMB") is added after the key on keyboard and mouse.

const H := 80.0
const GLYPH_H := 32.0

var left: Array = []
var right: Array = []
var pad := true
## What the bar shows, one "GLYPH[ / GLYPH] text" string per entry, left then right (for tests and the screen reader).
var shown: Array[String] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_hints(l: Array, r: Array, use_pad: bool) -> void:
	var s := _strings(l, use_pad) + _strings(r, use_pad)
	if s == shown and use_pad == pad:
		return
	left = l
	right = r
	pad = use_pad
	shown = s
	queue_redraw()

## The glyph labels for an entry's actions on this device (duplicates and unbound actions left out).
static func glyphs(entry: Array, use_pad: bool) -> Array[String]:
	var out: Array[String] = []
	var acts: Array = entry[0] if entry[0] is Array else [entry[0]]
	for a: String in acts:
		var l := Bindings.label(a, use_pad)
		if l != "" and not out.has(l):
			out.append(l)
	if not use_pad and entry.size() > 2 and str(entry[2]) != "":
		out.append(str(entry[2]))
	return out

func _strings(entries: Array, use_pad: bool) -> Array[String]:
	var out: Array[String] = []
	for e: Array in entries:
		var g := glyphs(e, use_pad)
		if g.is_empty():
			continue
		out.append("%s %s" % [" / ".join(g), str(e[1])])
	return out

func _draw() -> void:
	draw_style_box(UiSkin.box("bar_hide"), Rect2(Vector2.ZERO, size))
	var y := (H - GLYPH_H) * 0.5
	var x := 40.0
	for e: Array in left:
		x = _entry(e, x, y) + 34.0
	# the global ones, right-aligned
	var widths: Array[float] = []
	var total := 0.0
	for e: Array in right:
		var w := _entry_width(e)
		widths.append(w)
		total += w + (34.0 if w > 0.0 else 0.0)
	x = size.x - 40.0 - total + 34.0
	for i in right.size():
		if widths[i] > 0.0:
			_entry(right[i], x, y)
			x += widths[i] + 34.0

func _entry_width(e: Array) -> float:
	var g := glyphs(e, pad)
	if g.is_empty():
		return 0.0
	var w := 0.0
	for l in g:
		w += UiSkin.glyph_width(l, GLYPH_H) + 6.0
	return w + 6.0 + UiSkin.text_width(str(e[1]), 20)

func _entry(e: Array, x: float, y: float) -> float:
	var g := glyphs(e, pad)
	if g.is_empty():
		return x - 34.0
	for l in g:
		x += UiSkin.draw_glyph(self, Vector2(x, y), l, GLYPH_H) + 6.0
	x += 6.0
	UiSkin.draw_text(self, Vector2(x, y + GLYPH_H * 0.5 + 7.0), str(e[1]), UiSkin.TEXT, 20)
	return x + UiSkin.text_width(str(e[1]), 20)
