class_name UiSkin
extends RefCounted
## The menu's look (docs/planning/UI_STYLE_SHEET.md, LOCKED 2026-11-30): one Theme built from a few texture slots, plus
## the drawing helpers the custom-drawn screens share (panels with bone corners, item slots, the focus rim, button glyphs).
##
## Every texture is a named slot (SLOTS). Each is drawn here in code as a placeholder (seeded noise, so it is the same
## every run). A PNG named `assets/ui/<slot>.png` replaces the placeholder with no code change: the slot's size and
## 9-slice margin are in SLOTS and listed for the art pass in `assets/ui/README.md`. Only the bone corners are corner
## pieces (never stretched); panels and slot frames are 9-slice with a tiled centre.

const UI_DIR := "res://assets/ui/"

# --- Palette (UI_OVERHAUL_SPEC §3; the AD's three-tone rule). Orange is only a frame / glow, never text. ---
const BG := Color("#0b1116")
const PANEL := Color("#111a20")
const INSET := Color("#0d151a")
const IRON := Color("#33434d")
const DIM := Color("#8796a0")
const COLD := Color("#7fb4d0")
const FOCUS := Color("#e8913f")          ## the cursor / focus rim
const PRIMARY := Color("#c8662a")        ## Stoke, confirm: a rim and fill, the label stays bone
const RED := Color("#b3262e")            ## penalties and unmet requirements
const TEXT := Color("#e8e0cf")
const HEAD := Color("#f3ead8")
const GAIN := Color("#6fb3a6")           ## muted teal (compare gains; colour only helps, the arrow carries it)
const LOSS := Color("#b5653f")           ## rust (compare losses)
const PANEL_ALPHA := 0.92                ## panels over the world (spec §12: text never sits on snow)

## The notice dot: a small ember that pulses softly where something waits for the player (unspent points on a tab, on
## the character header and beside the skill tree's count). It replaced the red number badge (owner, 2026-12-02: "looks
## like Facebook notifications"). Every knob of its look is here, so a new look is a change to these numbers only;
## `tools/capture/capture_notice_dot.tscn` renders it in the menu, and any variants given to it, side by side.
static var notice := {
	"core": Color("#ffd27a"),        ## the hot centre (warm yellow)
	"glow": Color("#e8913f"),        ## the halo round it (the ember / focus orange)
	"radius": 4.5,                   ## the centre's radius, px at 1080p
	"glow_radius": 18.0,             ## how far the halo reaches, px
	"glow_alpha": 1.0,               ## the halo's strength at the top of a pulse
	"period": 1.8,                   ## seconds per pulse (0 = steady)
	"pulse": 0.55,                   ## how far the halo dims between peaks (0 = steady, 1 = to nothing)
	"swell": 0.15,                   ## how much the halo grows at the peak (a fraction of glow_radius)
}

## slot -> {size, margin (9-slice, px; 0 = not 9-slice), tile (tile the centre)}
const SLOTS := {
	"panel_hide": {"size": Vector2i(256, 256), "margin": 28, "tile": true},
	"panel_inset": {"size": Vector2i(128, 128), "margin": 14, "tile": true},
	"slot_frame": {"size": Vector2i(64, 64), "margin": 12, "tile": false},
	"chip": {"size": Vector2i(96, 48), "margin": 14, "tile": false},
	"chip_primary": {"size": Vector2i(96, 48), "margin": 14, "tile": false},
	"bar_hide": {"size": Vector2i(256, 84), "margin": 20, "tile": true},
	"corner_bone": {"size": Vector2i(72, 72), "margin": 0, "tile": false},
	"corner_bone_vein": {"size": Vector2i(72, 72), "margin": 0, "tile": false},
	"frost_edge": {"size": Vector2i(1920, 1080), "margin": 240, "tile": false},   # full screen: nothing stretches
	"hearth_glow": {"size": Vector2i(256, 256), "margin": 0, "tile": false},
	"ember_rune": {"size": Vector2i(64, 96), "margin": 0, "tile": false},   # M4f: over a person with a quest talk waiting, the map marker, the Journal
}

## S10 text size (UI_OVERHAUL_SPEC §12): 1.0, 1.25 or 1.5 of the 1080p sizes (body 18 / 22 / 27 px). Grids keep their cell
## size; cards and long columns scroll. Set from Options (Tuning.text_size).
static var text_scale := 1.0

## A font size at the current text size.
static func fs(base: int) -> int:
	return int(round(base * text_scale))

static var _tex := {}
static var _theme: Theme
static var _boxes := {}
static var _header_font: Font

# --- Slots ------------------------------------------------------------------------------------------

## The texture in `slot`: the PNG in assets/ui/ if there is one, else the code-drawn placeholder.
static func texture(slot: String) -> Texture2D:
	if not _tex.has(slot):
		var path := UI_DIR + slot + ".png"
		if ResourceLoader.exists(path):
			_tex[slot] = load(path)
		else:
			_tex[slot] = ImageTexture.create_from_image(placeholder(slot))
	return _tex[slot]

## True when `slot` comes from a file (the art pass), false for the code placeholder.
static func is_override(slot: String) -> bool:
	return ResourceLoader.exists(UI_DIR + slot + ".png")

## The code-drawn placeholder for `slot` (also what tools/export_ui_slots.gd writes out as templates).
static func placeholder(slot: String) -> Image:
	match slot:
		"panel_hide": return _hide(SLOTS.panel_hide.size, SLOTS.panel_hide.margin, 11, true)
		"panel_inset": return _inset(SLOTS.panel_inset.size, SLOTS.panel_inset.margin)
		"bar_hide": return _hide(SLOTS.bar_hide.size, SLOTS.bar_hide.margin, 23, false)
		"slot_frame": return _slot_frame(SLOTS.slot_frame.size)
		"chip": return _chip(SLOTS.chip.size, IRON, Color(0.07, 0.1, 0.12))
		"chip_primary": return _chip(SLOTS.chip_primary.size, PRIMARY, Color(0.16, 0.09, 0.06))
		"corner_bone": return _bone_corner(SLOTS.corner_bone.size, false)
		"corner_bone_vein": return _bone_corner(SLOTS.corner_bone_vein.size, true)
		"frost_edge":   # drawn at a quarter size (it is soft noise) and scaled up
			var q := _frost(SLOTS.frost_edge.size / 4, SLOTS.frost_edge.margin / 4)
			q.resize(SLOTS.frost_edge.size.x, SLOTS.frost_edge.size.y, Image.INTERPOLATE_BILINEAR)
			return q
		"hearth_glow": return _glow(SLOTS.hearth_glow.size)
		"ember_rune": return _ember_rune(SLOTS.ember_rune.size)
	push_error("UiSkin: no slot " + slot)
	return Image.create(4, 4, false, Image.FORMAT_RGBA8)

## A 9-slice StyleBox over `slot` (cached).
static func box(slot: String, content := -1.0) -> StyleBoxTexture:
	var key := "%s:%s" % [slot, content]
	if not _boxes.has(key):
		var sb := StyleBoxTexture.new()
		sb.texture = texture(slot)
		var m := float(SLOTS[slot].margin)
		sb.texture_margin_left = m
		sb.texture_margin_right = m
		sb.texture_margin_top = m
		sb.texture_margin_bottom = m
		var c := m * 0.6 if content < 0.0 else content
		sb.content_margin_left = c
		sb.content_margin_right = c
		sb.content_margin_top = c
		sb.content_margin_bottom = c
		if SLOTS[slot].tile:
			sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
			sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		_boxes[key] = sb
	return _boxes[key]

# --- The Theme --------------------------------------------------------------------------------------

static func font() -> Font:
	return ThemeDB.fallback_font

## Headers and tab names: a serif (the style sheet asks for a hand-cut rough serif; the pick is an open item). A font
## file `assets/ui/font_header.ttf` / `.otf` replaces the system serif.
static func header_font() -> Font:
	if _header_font == null:
		for ext: String in ["ttf", "otf"]:
			if ResourceLoader.exists(UI_DIR + "font_header." + ext):
				_header_font = load(UI_DIR + "font_header." + ext)
				return _header_font
		var sf := SystemFont.new()
		sf.font_names = PackedStringArray(["Noto Serif", "Liberation Serif", "DejaVu Serif", "serif"])
		sf.font_weight = 600
		sf.fallbacks = [ThemeDB.fallback_font]
		_header_font = sf
	return _header_font

## The one Theme every menu screen uses.
static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 18
	t.set_color("font_color", "Label", TEXT)
	t.set_type_variation("HeaderLabel", "Label")
	t.set_font("font", "HeaderLabel", header_font())
	t.set_font_size("font_size", "HeaderLabel", 26)
	t.set_color("font_color", "HeaderLabel", HEAD)
	t.set_type_variation("DimLabel", "Label")
	t.set_color("font_color", "DimLabel", DIM)
	t.set_stylebox("panel", "PanelContainer", box("panel_hide", 24))
	t.set_stylebox("panel", "Panel", box("panel_hide", 24))
	t.set_stylebox("panel", "TabContainer", StyleBoxEmpty.new())
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_border_width_all(2)
	focus.border_color = FOCUS
	focus.set_corner_radius_all(4)
	focus.expand_margin_left = 3
	focus.expand_margin_right = 3
	focus.expand_margin_top = 3
	focus.expand_margin_bottom = 3
	for type: String in ["Button", "CheckButton", "OptionButton"]:
		t.set_stylebox("normal", type, box("chip", 10))
		t.set_stylebox("hover", type, box("chip", 10))
		t.set_stylebox("pressed", type, box("chip_primary", 10))
		t.set_stylebox("hover_pressed", type, box("chip_primary", 10))
		t.set_stylebox("disabled", type, box("chip", 10))
		t.set_stylebox("focus", type, focus)
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, HEAD)
		t.set_color("font_pressed_color", type, HEAD)
		t.set_color("font_hover_pressed_color", type, HEAD)
		t.set_color("font_focus_color", type, HEAD)
		t.set_color("font_disabled_color", type, Color(DIM, 0.6))
		t.set_font_size("font_size", type, 18)
	_theme = t
	return t

# --- Drawing helpers (custom-drawn screens) ----------------------------------------------------------

## A hide panel with bone corners (the top-left one may carry the one red-vein accent a screen allows).
static func draw_panel(ci: CanvasItem, r: Rect2, corners := true, vein := false) -> void:
	# An opaque base under the hide (owner playtest 2026-11-30: the textures' own alpha let map text bleed through).
	ci.draw_rect(r.grow(-6), Color(BG, 0.97))
	ci.draw_style_box(box("panel_hide"), r)
	if corners:
		draw_corners(ci, r, vein)

static func draw_inset(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_style_box(box("panel_inset"), r)

## The four bone corners of `r` (the slot is the top-left piece; the others are its mirror images).
static func draw_corners(ci: CanvasItem, r: Rect2, vein := false, size := 44.0) -> void:
	var o := 10.0
	var sz := Vector2(size, size)
	ci.draw_texture_rect(_mirrored("corner_bone_vein" if vein else "corner_bone", false, false), Rect2(r.position - Vector2(o, o), sz), false)
	ci.draw_texture_rect(_mirrored("corner_bone", true, false), Rect2(Vector2(r.end.x - size + o, r.position.y - o), sz), false)
	ci.draw_texture_rect(_mirrored("corner_bone", false, true), Rect2(Vector2(r.position.x - o, r.end.y - size + o), sz), false)
	ci.draw_texture_rect(_mirrored("corner_bone", true, true), Rect2(r.end - Vector2(size - o, size - o), sz), false)

## The corner slot mirrored for the other three corners (cached).
static func _mirrored(slot: String, fx: bool, fy: bool) -> Texture2D:
	if not fx and not fy:
		return texture(slot)
	var key := "%s#%s%s" % [slot, "x" if fx else "", "y" if fy else ""]
	if not _tex.has(key):
		var img: Image = texture(slot).get_image() if is_override(slot) else placeholder(slot)
		if img == null:
			return texture(slot)
		if img.is_compressed():
			img.decompress()
		if fx:
			img.flip_x()
		if fy:
			img.flip_y()
		_tex[key] = ImageTexture.create_from_image(img)
	return _tex[key]

## An item slot box (the same bone-cornered frame everywhere; the rarity border is drawn on top by the caller).
static func draw_slot(ci: CanvasItem, r: Rect2, see_through := false) -> void:
	ci.draw_style_box(_see_through_slot() if see_through else box("slot_frame"), r)

## The slot frame at 75% (the paper doll's slots, so the dimmed figure behind them reads through).
static func _see_through_slot() -> StyleBoxTexture:
	if not _boxes.has("slot_frame:see"):
		var sb := box("slot_frame").duplicate() as StyleBoxTexture
		sb.modulate_color = Color(1, 1, 1, 0.75)
		_boxes["slot_frame:see"] = sb
	return _boxes["slot_frame:see"]

## The focus: a hearth-orange rim with a dashed, ember-flecked outline outside it (style sheet 6).
## dim = a remembered spot (the shop's other cursor, the compared doll slot): a dashed outline only, so it reads as
## "where you would land", never as the cursor.
static func draw_focus(ci: CanvasItem, r: Rect2, dim := false) -> void:
	if dim:
		ci.draw_rect(r.grow(2), Color(0.02, 0.03, 0.035, 0.7), false, 4.0)
		draw_dashed_rect(ci, r.grow(2), Color(FOCUS, 0.85), 5.0, 4.0, 2.0)
		return
	ci.draw_rect(r.grow(1), FOCUS, false, 3.0)
	draw_dashed_rect(ci, r.grow(5), Color(FOCUS, 0.75), 6.0, 5.0, 1.5)

static func draw_dashed_rect(ci: CanvasItem, r: Rect2, c: Color, dash := 6.0, gap := 4.0, w := 1.0) -> void:
	var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for i in 4:
		ci.draw_dashed_line(pts[i], pts[i + 1], c, w, dash, true)

## A button glyph: round for face buttons and sticks, a pill for shoulders, triggers and Start / View, a keycap for
## keyboard and mouse. `label` is what Bindings.label() returned. Returns the width drawn.
static func draw_glyph(ci: CanvasItem, at: Vector2, label: String, h := 30.0) -> float:
	if label == "":
		return 0.0
	var f := font()
	var fs := int(h * 0.5)
	var tw := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var kind := glyph_kind(label)
	var w := h
	var r := Rect2(at, Vector2(h, h))
	match kind:
		"round":
			ci.draw_circle(r.get_center(), h * 0.5, Color(0.05, 0.07, 0.08))
			ci.draw_arc(r.get_center(), h * 0.5 - 1.0, 0.0, TAU, 32, TEXT, 1.5, true)
		"pill":
			w = maxf(h * 1.5, tw + h * 0.7)
			r.size.x = w
			_pill(ci, r, Color(0.05, 0.07, 0.08), TEXT)
		_:
			w = maxf(h, tw + 14.0)
			r.size.x = w
			ci.draw_rect(r, Color(0.07, 0.09, 0.1))
			ci.draw_rect(r, DIM, false, 1.5)
			ci.draw_line(Vector2(r.position.x + 2, r.end.y - 3), Vector2(r.end.x - 2, r.end.y - 3), Color(DIM, 0.5), 2.0)
	if label in ["✕", "○", "□", "△"]:
		_ps_face(ci, r.get_center(), h * 0.22, label)     # drawn, so no font needs the symbols
		return w
	ci.draw_string(f, Vector2(r.position.x + (w - tw) * 0.5, r.position.y + h * 0.5 + fs * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, HEAD)
	return w

static func _ps_face(ci: CanvasItem, c: Vector2, s: float, label: String) -> void:
	match label:
		"✕":
			ci.draw_line(c + Vector2(-s, -s), c + Vector2(s, s), HEAD, 2.0, true)
			ci.draw_line(c + Vector2(-s, s), c + Vector2(s, -s), HEAD, 2.0, true)
		"○":
			ci.draw_arc(c, s, 0.0, TAU, 24, HEAD, 2.0, true)
		"□":
			ci.draw_rect(Rect2(c - Vector2(s, s) * 0.9, Vector2(s, s) * 1.8), HEAD, false, 2.0)
		"△":
			var pts := PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, s * 0.75), c + Vector2(-s, s * 0.75), c + Vector2(0, -s)])
			ci.draw_polyline(pts, HEAD, 2.0, true)

static func glyph_kind(label: String) -> String:
	if label in ["A", "B", "X", "Y", "L3", "R3", "LS", "RS", "✕", "○", "□", "△"]:
		return "round"
	if label in ["LB", "RB", "LT", "RT", "Start", "Back", "View", "L1", "R1", "L2", "R2", "Options", "Create"]:
		return "pill"
	return "key"

static func glyph_width(label: String, h := 30.0) -> float:
	if label == "":
		return 0.0
	var tw := font().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.5)).x
	match glyph_kind(label):
		"round": return h
		"pill": return maxf(h * 1.5, tw + h * 0.7)
	return maxf(h, tw + 14.0)

static func _pill(ci: CanvasItem, r: Rect2, fill: Color, rim: Color) -> void:
	var rad := r.size.y * 0.5
	ci.draw_rect(Rect2(r.position + Vector2(rad, 0), Vector2(r.size.x - 2 * rad, r.size.y)), fill)
	ci.draw_circle(r.position + Vector2(rad, rad), rad, fill)
	ci.draw_circle(Vector2(r.end.x - rad, r.position.y + rad), rad, fill)
	ci.draw_line(r.position + Vector2(rad, 0.75), Vector2(r.end.x - rad, r.position.y + 0.75), rim, 1.5)
	ci.draw_line(Vector2(r.position.x + rad, r.end.y - 0.75), r.end - Vector2(rad, 0.75), rim, 1.5)
	ci.draw_arc(r.position + Vector2(rad, rad), rad - 0.75, PI * 0.5, PI * 1.5, 16, rim, 1.5, true)
	ci.draw_arc(Vector2(r.end.x - rad, r.position.y + rad), rad - 0.75, -PI * 0.5, PI * 0.5, 16, rim, 1.5, true)

## A chip (a rimmed box with bone text); primary = the orange-rimmed action (the label stays bone, never orange).
static func draw_chip(ci: CanvasItem, r: Rect2, text: String, primary := false, fs := 18) -> void:
	ci.draw_style_box(box("chip_primary" if primary else "chip"), r)
	var tw := font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	ci.draw_string(font(), Vector2(r.position.x + (r.size.x - tw) * 0.5, r.get_center().y + fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, HEAD)

static func draw_text(ci: CanvasItem, p: Vector2, t: String, c := TEXT, fs := 18, width := -1.0) -> void:
	ci.draw_string(font(), p, t, HORIZONTAL_ALIGNMENT_LEFT, width, fs, c)

static func draw_header(ci: CanvasItem, p: Vector2, t: String, fs := 24, c := HEAD) -> void:
	ci.draw_string(header_font(), p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

## The notice dot centred on `c` (see `notice`). Draw it from a view that redraws every frame, or it will not pulse.
static func draw_notice_dot(ci: CanvasItem, c: Vector2, scale := 1.0) -> void:
	var period := float(notice.period)
	var k := 1.0
	if period > 0.0:
		var t := notice_time if notice_time >= 0.0 else Time.get_ticks_msec() / 1000.0
		k = 0.5 + 0.5 * sin(t * TAU / period)          # 0 .. 1, peak at 1
	var halo := float(notice.glow_radius) * scale * (1.0 + float(notice.swell) * k)
	var a := float(notice.glow_alpha) * (1.0 - float(notice.pulse) * (1.0 - k))
	var hr := Rect2(c - Vector2(halo, halo), Vector2(halo, halo) * 2.0)
	ci.draw_texture_rect(_halo_texture(), hr, false, Color(notice.glow, a))
	ci.draw_texture_rect(_halo_texture(), hr.grow(-halo * 0.45), false, Color(notice.core, a * 0.6))   # a warmer inner glow
	var r := float(notice.radius) * scale
	ci.draw_circle(c, r, Color(notice.core).lerp(Color.WHITE, 0.15 * k), true, -1.0, true)
	ci.draw_circle(c, r, Color(notice.glow, 0.9), false, 1.2, true)

static var _halo: Texture2D
## A fixed clock for the pulse (seconds) when >= 0: captures use it to step through one pulse evenly.
static var notice_time := -1.0

## A white radial falloff, tinted when drawn (the notice dot's halo).
static func _halo_texture() -> Texture2D:
	if _halo == null:
		var n := 64
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var ctr := Vector2(n, n) * 0.5
		for y in n:
			for x in n:
				var d := clampf(Vector2(x + 0.5, y + 0.5).distance_to(ctr) / (n * 0.5), 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, exp(-d * d * 5.0) * (1.0 - d)))
		_halo = ImageTexture.create_from_image(img)
	return _halo

static func text_width(t: String, fs := 18) -> float:
	return font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x

## Applies the S10 options (Tuning: text size, rarity letters, glyph set) to the menu's look.
static func apply_options() -> void:
	text_scale = clampf(Tuning.text_size, 1.0, 1.5)
	ItemMarks.letters = Tuning.rarity_letters
	Bindings.glyph_set = Tuning.glyph_set
	var t := theme()
	t.default_font_size = fs(18)
	t.set_font_size("font_size", "HeaderLabel", fs(26))
	for type: String in ["Button", "CheckButton", "OptionButton"]:
		t.set_font_size("font_size", type, fs(18))

# --- Placeholders (code-drawn; seeded) ----------------------------------------------------------------

static func _noise(size: Vector2i, seed_: int, freq: float, seamless: bool) -> Image:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = freq
	n.fractal_octaves = 4
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	return n.get_seamless_image(size.x, size.y) if seamless else n.get_image(size.x, size.y)

## Worn dark hide: cool-leaning, low contrast grain; a darker stitched leather border with sinew-coloured stitches.
static func _hide(size: Vector2i, m: int, seed_: int, stitches: bool) -> Image:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var grain := _noise(size, seed_, 0.06, true)
	var fine := _noise(size, seed_ + 7, 0.35, true)
	var base := Color(0.075, 0.105, 0.125)
	var leather := Color(0.05, 0.062, 0.07)
	for y in size.y:
		for x in size.x:
			var g := grain.get_pixel(x, y).r
			var f := fine.get_pixel(x, y).r
			var edge := mini(mini(x, y), mini(size.x - 1 - x, size.y - 1 - y))
			var c: Color
			if edge < m:
				c = leather * (0.8 + 0.45 * g + 0.15 * f)
				if edge < 2:
					c = Color(0.02, 0.025, 0.03)
				elif edge == m - 1 or edge == m - 2:
					c = Color(0.16, 0.2, 0.22)
				elif edge == 3:
					c = c.lightened(0.12)
				if stitches and edge >= m / 2 - 1 and edge <= m / 2:
					var along := x if (y == edge or size.y - 1 - y == edge) else y
					if posmod(along, 16) < 7:
						c = Color(0.25, 0.23, 0.2)
			else:
				c = base * (0.72 + 0.5 * g + 0.14 * f)
			c.a = PANEL_ALPHA
			img.set_pixel(x, y, c)
	return img

static func _inset(size: Vector2i, m: int) -> Image:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var grain := _noise(size, 31, 0.08, true)
	for y in size.y:
		for x in size.x:
			var edge := mini(mini(x, y), mini(size.x - 1 - x, size.y - 1 - y))
			var c := INSET * (0.85 + 0.3 * grain.get_pixel(x, y).r)
			if edge == 0:
				c = Color(0.02, 0.03, 0.035)
			elif edge == 1 and (x < size.x / 2 or y < size.y / 2):
				c = Color(0.03, 0.04, 0.05)
			elif edge < m / 2:
				c = c.darkened(0.25)
			c.a = 0.94
			img.set_pixel(x, y, c)
	return img

## An item box: a dark inset with a thin iron rim and small bone ticks at its corners.
static func _slot_frame(size: Vector2i) -> Image:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var grain := _noise(size, 41, 0.12, false)
	var bone := Color(0.78, 0.73, 0.62)
	for y in size.y:
		for x in size.x:
			var edge := mini(mini(x, y), mini(size.x - 1 - x, size.y - 1 - y))
			var corner := (x < 9 or x > size.x - 10) and (y < 9 or y > size.y - 10)
			var c := Color(0.035, 0.05, 0.06) * (0.9 + 0.25 * grain.get_pixel(x, y).r)
			if edge <= 1:
				c = bone.darkened(0.15) if corner else Color(0.2, 0.26, 0.3)
			elif edge == 2 and corner:
				c = bone.darkened(0.4)
			elif edge < 5:
				c = c.darkened(0.3)
			c.a = 0.95
			img.set_pixel(x, y, c)
	return img

static func _chip(size: Vector2i, rim: Color, fill: Color) -> Image:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var rad := 7.0
	for y in size.y:
		for x in size.x:
			var p := Vector2(x + 0.5, y + 0.5)
			var q := Vector2(maxf(absf(p.x - size.x * 0.5) - (size.x * 0.5 - rad), 0.0), maxf(absf(p.y - size.y * 0.5) - (size.y * 0.5 - rad), 0.0))
			var d := q.length() - rad          # < 0 inside
			if d > 0.5:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var c := fill.lerp(fill.lightened(0.12), 1.0 - float(y) / size.y)
			if d > -2.0:
				c = rim
			c.a = clampf(0.5 - d, 0.0, 1.0) * 0.96
			img.set_pixel(x, y, c)
	return img

## A carved bone corner (the top-left piece): an L of two bone bars with a knuckle at the joint, notches cut across
## them and an antler tine; `vein` adds thin red veins (the one red accent a screen may have).
static func _bone_corner(size: Vector2i, vein: bool) -> Image:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var grain := _noise(size, 53, 0.18, false)
	var s := float(size.x)
	var bone := Color(0.84, 0.79, 0.68)
	for y in size.y:
		for x in size.x:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := INF
			d = minf(d, _seg(p, Vector2(10, 12), Vector2(s - 6, 9), 5.5 - p.x / s * 2.5))     # top bar, tapering
			d = minf(d, _seg(p, Vector2(12, 10), Vector2(9, s - 6), 5.5 - p.y / s * 2.5))     # left bar
			d = minf(d, p.distance_to(Vector2(13, 13)) - 10.0)                                 # the knuckle
			d = minf(d, _seg(p, Vector2(18, 18), Vector2(30, 30), 3.0 - p.distance_to(Vector2(18, 18)) * 0.07))   # antler tine
			if d > 0.8:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var g := grain.get_pixel(x, y).r
			var c := bone * (0.72 + 0.35 * g)
			var shade := clampf(-d / 5.0, 0.0, 1.0)
			c = c.darkened(0.45 * (1.0 - shade))
			if d > -1.2:
				c = Color(0.18, 0.15, 0.12)
			# notches across the bars
			if (posmod(int(p.x), 11) == 0 and p.y < 18 and p.x > 26) or (posmod(int(p.y), 11) == 0 and p.x < 18 and p.y > 26):
				c = c.darkened(0.5)
			if vein:
				var v1 := absf(p.y - (11.0 + 2.2 * sin(p.x * 0.35))) < 0.7 and p.x > 6 and p.x < s * 0.75
				var v2 := absf(p.x - (11.0 + 2.0 * sin(p.y * 0.4 + 1.0))) < 0.7 and p.y > 8 and p.y < s * 0.6
				if (v1 or v2) and d < -1.5:
					c = Color(0.6, 0.1, 0.12)
			c.a = clampf(0.8 - d, 0.0, 1.0)
			img.set_pixel(x, y, c)
	return img

static func _seg(p: Vector2, a: Vector2, b: Vector2, r: float) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t) - r

## Rime frost creeping in from the outer edge, cold blue-teal; transparent in the middle (a 9-slice that keeps to the
## margin, so it never lies over text or slots).
static func _frost(size: Vector2i, m: int) -> Image:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var n1 := _noise(size, 61, 0.05, false)
	var n2 := _noise(size, 67, 0.22, false)
	var deep := Color(0.24, 0.42, 0.5)
	var rime := Color(0.78, 0.9, 0.95)
	for y in size.y:
		for x in size.x:
			var edge := float(mini(mini(x, y), mini(size.x - 1 - x, size.y - 1 - y)))
			var a1 := n1.get_pixel(x, y).r
			var a2 := n2.get_pixel(x, y).r
			var reach := float(m) * (0.35 + 0.55 * a1)       # how far the frost creeps in here
			var t := clampf(1.0 - edge / reach, 0.0, 1.0)
			t = t * t * (3.0 - 2.0 * t)
			var c := deep.lerp(rime, clampf(t * 0.6 + (a2 - 0.5) * 0.8, 0.0, 1.0))
			var crystal := 1.0 if a2 > 0.68 and t > 0.25 else 0.0
			c = c.lerp(rime, crystal * 0.6)
			c.a = clampf(t * (0.55 + 0.35 * a2) + crystal * 0.2 * t, 0.0, 0.85)
			img.set_pixel(x, y, c)
	return img

## The soft warm hearth glow behind the doll figure (no flames): a radial falloff.
static func _glow(size: Vector2i) -> Image:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var c0 := Color(0.91, 0.52, 0.22)
	var ctr := Vector2(size) * 0.5
	for y in size.y:
		for x in size.x:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(ctr) / (size.x * 0.5)
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * 0.55
			img.set_pixel(x, y, Color(c0, a))
	return img

## M4f's ember rune (placeholder until the Art Director's): a stave through a pointed ember, two feet like a hearth's
## firedogs and a spark above, white-hot in the stroke, ember at its edge, a dark rim (it reads on snow) and a warm glow.
## Not "!" or "?" (QUESTS_PLAN §7).
static func _ember_rune(size: Vector2i) -> Image:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var k := size.x / 64.0
	var segs: Array = []
	for pair: Array in [[[32, 16], [32, 82]], [[32, 24], [47, 48]], [[47, 48], [32, 72]], [[32, 72], [17, 48]], [[17, 48], [32, 24]],
			[[32, 82], [20, 90]], [[32, 82], [44, 90]]]:
		segs.append([Vector2(pair[0][0], pair[0][1]) * k, Vector2(pair[1][0], pair[1][1]) * k])
	var spark := Vector2(32, 8) * k
	var w := 3.2 * k
	var hot := Color(1.0, 0.94, 0.74)
	var ember := Color(0.95, 0.47, 0.13)
	for y in size.y:
		for x in size.x:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(spark) - 2.6 * k
			for sg: Array in segs:
				d = minf(d, _seg(p, sg[0], sg[1], 0.0))
			var c := Color(0, 0, 0, 0)
			var glow := clampf(1.0 - d / (14.0 * k), 0.0, 1.0)
			c = Color(ember, glow * glow * 0.55)
			if d < w + 2.0 * k:
				var rim := clampf((w + 2.0 * k - d) / (1.2 * k), 0.0, 1.0)
				c = c.lerp(Color(0.08, 0.03, 0.02, 0.85), rim)
			if d < w:
				var t := clampf(1.0 - d / w, 0.0, 1.0)
				c = c.lerp(ember.lerp(hot, t * t), clampf((w - d) / (0.9 * k), 0.0, 1.0))
			img.set_pixel(x, y, c)
	return img
