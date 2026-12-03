class_name HintBar
extends Control
## The menu's hint bar (UI_OVERHAUL_SPEC §3): the actions for what is under the cursor on the left, the global ones on
## the right. Every glyph comes from the live bindings (`Bindings.label()`), never from fixed text, so remapping an
## action changes its hint with no other work.
##
## An entry is [actions, text] or [actions, text, mouse_label]: `actions` is one action name or an Array of them (one glyph
## each, e.g. LT and RT); `mouse_label` (a click: "LMB", "RMB", "Wheel") is what keyboard and mouse shows instead of the key
## (M+KB pass, owner 2026-12-03: "Enter / LMB", "Backspace / RMB" read as noise; the keys still work, as in Diablo IV).
## S10: text and glyphs follow the text size; if the entries would not fit they shrink together (never overlap).

const H := 80.0
const GLYPH_H := 32.0
const GAP := 34.0
const MARGIN := 40.0

var left: Array = []
var right: Array = []
var pad := true
## What the bar shows, one "GLYPH[ / GLYPH] text" string per entry, left then right (for tests and the screen reader).
var shown: Array[String] = []
## Where each shown entry was drawn (S10 tests: no two overlap).
var entry_rects: Array[Rect2] = []
var _k := 1.0                         ## the fit factor of the last draw
var _scale_seen := 1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_hints(l: Array, r: Array, use_pad: bool) -> void:
	var s := _strings(l, use_pad) + _strings(r, use_pad)
	if s == shown and use_pad == pad and _scale_seen == UiSkin.text_scale:
		return
	left = l
	right = r
	pad = use_pad
	shown = s
	_scale_seen = UiSkin.text_scale
	queue_redraw()

## The glyph labels for an entry's actions on this device (duplicates and unbound actions left out).
static func glyphs(entry: Array, use_pad: bool) -> Array[String]:
	var out: Array[String] = []
	if not use_pad and entry.size() > 2 and str(entry[2]) != "":
		out.append(str(entry[2]))
		return out
	var acts: Array = entry[0] if entry[0] is Array else [entry[0]]
	for a: String in acts:
		var l := Bindings.label(a, use_pad)
		if l != "" and not out.has(l):
			out.append(l)
	return out

func _strings(entries: Array, use_pad: bool) -> Array[String]:
	var out: Array[String] = []
	for e: Array in entries:
		var g := glyphs(e, use_pad)
		if g.is_empty():
			continue
		out.append("%s %s" % [" / ".join(g), str(e[1])])
	return out

func _gh() -> float:
	return GLYPH_H * minf(UiSkin.text_scale, 1.25) * _k

func _fs() -> int:
	return maxi(12, int(round(20.0 * UiSkin.text_scale * _k)))

func _draw() -> void:
	draw_style_box(UiSkin.box("bar_hide"), Rect2(Vector2.ZERO, size))
	entry_rects.clear()
	# Fit: everything at this text size, else smaller together until it fits the bar.
	_k = 1.0
	for i in 12:
		if _total_width() <= size.x - 2.0 * MARGIN:
			break
		_k *= 0.92
	var y := (H - _gh()) * 0.5
	var x := MARGIN
	for e: Array in left:
		x = _entry(e, x, y) + GAP * _k
	var widths: Array[float] = []
	var total := 0.0
	for e: Array in right:
		var w := _entry_width(e)
		widths.append(w)
		total += w + (GAP * _k if w > 0.0 else 0.0)
	x = size.x - MARGIN - total + GAP * _k
	for i in right.size():
		if widths[i] > 0.0:
			_entry(right[i], x, y)
			x += widths[i] + GAP * _k

func _total_width() -> float:
	var t := 0.0
	for e: Array in left + right:
		var w := _entry_width(e)
		if w > 0.0:
			t += w + GAP * _k
	return t

func _entry_width(e: Array) -> float:
	var g := glyphs(e, pad)
	if g.is_empty():
		return 0.0
	var w := 0.0
	for l in g:
		w += UiSkin.glyph_width(l, _gh()) + 6.0
	return w + 6.0 + UiSkin.text_width(str(e[1]), _fs())

func _entry(e: Array, x: float, y: float) -> float:
	var g := glyphs(e, pad)
	if g.is_empty():
		return x - GAP * _k
	var x0 := x
	for l in g:
		x += UiSkin.draw_glyph(self, Vector2(x, y), l, _gh()) + 6.0
	x += 6.0
	UiSkin.draw_text(self, Vector2(x, y + _gh() * 0.5 + _fs() * 0.36), str(e[1]), UiSkin.TEXT, _fs())
	var end := x + UiSkin.text_width(str(e[1]), _fs())
	entry_rects.append(Rect2(Vector2(x0, y), Vector2(end - x0, _gh())))
	return end
