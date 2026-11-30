class_name ItemMarks
extends RefCounted
## The marks on an item's tile and card that must read without colour (UI_OVERHAUL_SPEC §7 and §12): the rarity frame
## pattern (always), the rarity letter in the corner (D6: on by default), socket pips that differ by shape (a hollow bone
## ring when empty, a glowing coal with a flame tick for a Cinder, a diamond for a gem; joined by a line once a Forging
## formed), and a Cinder's ladder number. Colour only helps.

## Rarity letters in the tile corner (D6: on). The Options switch arrives with the accessibility slice (S10).
static var letters := true

## colour id (Item.colour_id) -> frame pattern (§12's table)
const PATTERNS := {
	"worn": "dotted", "plain": "single", "fine": "tick", "socketed": "single", "magic": "single2", "rare": "double",
	"set": "notched", "unique": "studded", "forging": "ember", "smithed": "single2", "frozen": "dashed",
	"material": "single", "potion": "single", "gold": "single",
}
const LETTERS := {"worn": "W", "fine": "+", "magic": "M", "rare": "R", "set": "S", "unique": "U", "forging": "F", "smithed": "C", "frozen": "*"}
const BONE := Color(0.86, 0.81, 0.7)
const EMBER := Color(0.95, 0.5, 0.18)
const COAL := Color(1.0, 0.82, 0.45)

static func pattern(it: Item) -> String:
	return PATTERNS.get(it.colour_id(), "single")

## The corner letter for `it` ("" for none: Plain and Socketed have none, as in §12).
static func letter(it: Item) -> String:
	return LETTERS.get(it.colour_id(), "")

## The rarity border of a tile in its pattern and colour, and (with letters on) the corner letter.
static func draw_frame(ci: CanvasItem, r: Rect2, it: Item) -> void:
	var c := it.colour()
	var b := r.grow(-1.5)
	match pattern(it):
		"dotted":
			UiSkin.draw_dashed_rect(ci, b, c, 2.0, 3.0, 1.5)
		"single":
			ci.draw_rect(b, c, false, 1.5)
		"tick":
			ci.draw_rect(b, c, false, 1.5)
			ci.draw_line(Vector2(b.end.x - 10, b.position.y + 1), Vector2(b.end.x - 1, b.position.y + 10), c, 2.5)
		"single2":
			ci.draw_rect(b, c, false, 2.5)
		"double":
			ci.draw_rect(b, c, false, 1.5)
			ci.draw_rect(r.grow(-5.5), c, false, 1.5)
		"notched":
			var k := 7.0
			var p := b
			var pts := PackedVector2Array([p.position + Vector2(k, 0), Vector2(p.end.x - k, p.position.y), Vector2(p.end.x, p.position.y + k),
				Vector2(p.end.x, p.end.y - k), Vector2(p.end.x - k, p.end.y), Vector2(p.position.x + k, p.end.y), Vector2(p.position.x, p.end.y - k),
				Vector2(p.position.x, p.position.y + k), p.position + Vector2(k, 0)])
			ci.draw_polyline(pts, c, 2.0, true)
		"studded":
			ci.draw_rect(r.grow(-2), c, false, 3.5)
			for q: Vector2 in [b.position, Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y)]:
				ci.draw_circle(q, 4.0, c)
				ci.draw_circle(q, 1.6, Color(0.1, 0.08, 0.05))
		"ember":
			ci.draw_rect(b, c, false, 2.0)
			var step := 11.0
			var x := b.position.x + step
			while x < b.end.x - 4:
				ci.draw_line(Vector2(x, b.position.y), Vector2(x, b.position.y + 4), c, 1.5)
				ci.draw_line(Vector2(x, b.end.y), Vector2(x, b.end.y - 4), c, 1.5)
				x += step
			var y := b.position.y + step
			while y < b.end.y - 4:
				ci.draw_line(Vector2(b.position.x, y), Vector2(b.position.x + 4, y), c, 1.5)
				ci.draw_line(Vector2(b.end.x, y), Vector2(b.end.x - 4, y), c, 1.5)
				y += step
		"dashed":
			UiSkin.draw_dashed_rect(ci, b, c, 6.0, 4.0, 2.0)
	if letters:
		draw_letter(ci, Vector2(r.end.x - 18, r.position.y + 3), it)

## The rarity letter badge (16 x 16) with its top-left at `at`.
static func draw_letter(ci: CanvasItem, at: Vector2, it: Item, s := 16.0) -> void:
	var l := letter(it)
	if l == "":
		return
	var c := it.colour()
	var box := Rect2(at, Vector2(s, s))
	ci.draw_rect(box, Color(0.03, 0.04, 0.05, 0.92))
	ci.draw_rect(box, Color(c, 0.8), false, 1.0)
	if l == "*":
		_snowflake(ci, box.get_center(), s * 0.36, c)
		return
	var fs := int(s * 0.8)
	var f := UiSkin.font()
	var tw := f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	ci.draw_string(f, Vector2(box.position.x + (s - tw) * 0.5, box.position.y + s * 0.5 + fs * 0.36), l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

static func _snowflake(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	for i in 3:
		var a := Vector2.from_angle(PI / 2.0 + i * PI / 3.0) * r
		ci.draw_line(c - a, c + a, col, 1.5)

# --- Sockets ------------------------------------------------------------------------------------

## What socket `i` holds: "empty", "cinder" or "gem".
static func pip_kind(it: Item, i: int) -> String:
	if i >= it.socketed.size():
		return "empty"
	return "cinder" if (it.socketed[i] as Item).kind == "cinder" else "gem"

## The centres of an item's pips on its tile `r` (left to right along the bottom edge; a narrow tile wraps to two rows).
static func pip_centres(r: Rect2, it: Item, d := 10.0) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var step := d + 4.0
	var per_row := maxi(1, int((r.size.x - 8.0) / step))
	for i in it.sockets:
		var row := i / per_row
		var col := i % per_row
		out.append(Vector2(r.position.x + 6.0 + d * 0.5 + col * step, r.end.y - 6.0 - d * 0.5 - row * step))
	return out

## Socket pips on a tile: 10 px at 64 px cells (§7).
static func draw_pips(ci: CanvasItem, r: Rect2, it: Item, d := 10.0) -> void:
	if it.sockets <= 0:
		return
	var cs := pip_centres(r, it, d)
	if it.forging != "" and cs.size() > 1:
		for i in cs.size() - 1:
			ci.draw_line(cs[i], cs[i + 1], COAL, 2.0)
	for i in cs.size():
		draw_pip(ci, cs[i], d, pip_kind(it, i), it.socketed[i] if i < it.socketed.size() else null)

## One pip: a hollow bone ring (empty), a glowing coal in a bone ring with a flame tick on top (a Cinder), a diamond
## (a gem). The shapes differ, so the cue survives greyscale.
static func draw_pip(ci: CanvasItem, c: Vector2, d: float, kind: String, s: Item) -> void:
	var r := d * 0.5
	ci.draw_circle(c, r + 1.5, Color(0.02, 0.03, 0.035, 0.9))
	match kind:
		"empty":
			ci.draw_arc(c, r - 1.0, 0.0, TAU, 24, BONE, 2.0, true)
		"cinder":
			ci.draw_circle(c, r, EMBER)
			ci.draw_circle(c, r * 0.5, COAL)
			ci.draw_arc(c, r, 0.0, TAU, 24, BONE, 1.0, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r - d * 0.35), c + Vector2(-d * 0.22, -r + 1.0), c + Vector2(d * 0.22, -r + 1.0)]), COAL)
		"gem":
			var col: Color = ItemIcons.GEMS.get(s.gem_type() if s else "", BONE)
			var pts := PackedVector2Array([c + Vector2(0, -r - 1), c + Vector2(r + 1, 0), c + Vector2(0, r + 1), c + Vector2(-r - 1, 0)])
			ci.draw_colored_polygon(pts, col)
			pts.append(pts[0])
			ci.draw_polyline(pts, BONE, 1.2, true)

## A Cinder's ladder number (1-10 now): its place in the data's Cinder order.
static func ladder(it: Item) -> int:
	if it.kind != "cinder":
		return 0
	var i := 0
	for k: String in GameData.items().cinders:
		if k.begins_with("_"):
			continue
		i += 1
		if k == it.id:
			return i
	return 0

static func draw_ladder(ci: CanvasItem, r: Rect2, it: Item) -> void:
	var n := ladder(it)
	if n <= 0:
		return
	var t := str(n)
	var fs := 14
	var tw := UiSkin.text_width(t, fs)
	var box := Rect2(Vector2(r.end.x - tw - 9, r.end.y - 19), Vector2(tw + 6, 16))
	ci.draw_rect(box, Color(0.03, 0.04, 0.05, 0.9))
	ci.draw_string(UiSkin.font(), Vector2(box.position.x + 3, box.end.y - 3), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiSkin.HEAD)
