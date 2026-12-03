class_name ItemCard
extends Control
## Zone C, the detail card (UI_OVERHAUL_SPEC §5.1 and §7): the held item, else the one under the cursor. The icon, the
## name in its rarity colour with the frame pattern and letter beside the quality word, the base, each socket (a pip of
## its shape, the Forging order number, what it gives), the Forging banner (or the wrong-order note), the stats, the
## requirement (a cross and red when unmet, so not colour only), the item level and the price in a shop; while a Cinder
## or gem is held over a host whose last socket it fills, the Forging that forms if it is already known. The card scrolls
## (RS up / down, PageUp / PageDown, the mouse wheel) when it is longer than the panel.
##
## S4: with compare on (§6) the card becomes the compare view: the Equipped and Selected headers side by side (ring tabs
## for a ring), one aligned table Stat | Equipped | Selected | Change (▲ ▼ = new lost carry the meaning, colour only
## helps), the four totals and the requirement. The footer chip shows the toggle's state and is clickable.

const PAD := 24.0
const BODY_FS := 18
const SOCKET_PIP := 18.0

var view: InventoryView
var scroll := 0.0
var content_h := 0.0
## The card's text as drawn, top to bottom (tests read it).
var lines_drawn: Array[String] = []
var _shown: Item
## The fixed footer under the card's scrolling content (grows with the text size).
func footer_h() -> float:
	return 20.0 + 38.0 * UiSkin.text_scale

var cells_drawn: Array[Rect2] = []      ## the compare table's cells as laid out (S10 tests: nothing overlaps)
var chip_rect := Rect2()                ## the compare chip, card-local (clickable)
var ring_tabs := {}                     ## "ring_l" / "ring_r" -> card-local tab rect (clickable)
var chip_text := ""                     ## what the chip says (tests)
var showing_compare := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

func max_scroll() -> float:
	return maxf(0.0, content_h - size.y)

# --- The compare view (S4) ---------------------------------------------------------------------------

## Stat | Equipped | Selected | Change, from PAD: the three value columns are as wide as their text size needs, the stat
## column takes the rest (its labels wrap), so a bigger text size grows rows, never overlaps (S10).
func col_x(i: int) -> float:
	var vw := 88.0 * UiSkin.text_scale
	var w := size.x - 2.0 * PAD
	return [0.0, w - 3.0 * vw, w - 2.0 * vw, w - vw, w][i]

func _compare(cmp: Dictionary, y: float) -> float:
	var it: Item = cmp.item
	var removed: Array = cmp.removed
	var worn: Item = removed[0]
	var w2 := (size.x - 2.0 * PAD - 14.0) * 0.5
	var left := Vector2(PAD, y)
	var right := Vector2(PAD + w2 + 14.0, y)
	# Header pair: Equipped (or the ring tabs) | Selected.
	if it.base().slot == "ring":
		var tx := left.x
		for s: String in ["ring_l", "ring_r"]:
			var label := GameData.text("cmp_ring_" + s)
			var tw := UiSkin.text_width(label, UiSkin.fs(15)) + 16.0
			var r := Rect2(Vector2(tx, y), Vector2(tw, 26.0 * UiSkin.text_scale))
			ring_tabs[s] = r
			if s == cmp.slot:
				draw_style_box(UiSkin.box("panel_inset"), r)
				draw_line(Vector2(r.position.x + 4, r.end.y - 2), Vector2(r.end.x - 4, r.end.y - 2), UiSkin.FOCUS, 2.0)
			_para(label, 15, UiSkin.HEAD if s == cmp.slot else UiSkin.DIM, r.position.x + 8, r.position.y + 3, tw)
			tx += tw + 4.0
	else:
		_para(GameData.text("cmp_equipped") % GameData.text("slot_" + str(cmp.slot)), 15, UiSkin.DIM, left.x, y, w2)
	var hy := _para(GameData.text("cmp_selected") % view.subject_place(), 15, UiSkin.DIM, right.x, y, w2)
	y = maxf(hy, y + 26.0) + 6.0
	var hl := _mini(worn, Vector2(left.x, y), w2)
	if removed.size() > 1 and removed[1] != null:
		hl = _para("▼ " + GameData.text("cmp_also_removes") % (removed[1] as Item).display_name(), 15, UiSkin.LOSS, left.x, hl + 2, w2) + 2.0
	var hr := _mini(it, Vector2(right.x, y), w2)
	y = maxf(hl, hr) + 12.0
	draw_line(Vector2(PAD, y), Vector2(size.x - PAD, y), Color(UiSkin.IRON, 0.8), 1.0)
	y += 8.0
	# The table.
	var heads := [GameData.text("cmp_col_stat"), GameData.text("cmp_col_equipped"), GameData.text("cmp_col_selected"), GameData.text("cmp_col_change")]
	cells_drawn.clear()
	var hh := 0.0
	for i in 4:
		hh = maxf(hh, _cell(heads[i], 15, UiSkin.DIM, i, y))
	y += hh + 4.0
	for row: Dictionary in cmp.rows:
		var col := UiSkin.TEXT
		match row.change:
			"up", "new": col = UiSkin.GAIN
			"down", "lost": col = UiSkin.LOSS
		var rh := _cell(row.label, 16, UiSkin.TEXT, 0, y)
		rh = maxf(rh, _cell(row.old if row.old != "" else "—", 16, UiSkin.TEXT if row.old != "" else UiSkin.DIM, 1, y))
		rh = maxf(rh, _cell(row.new if row.new != "" else "—", 16, UiSkin.TEXT if row.new != "" else UiSkin.DIM, 2, y))
		rh = maxf(rh, _cell(row.delta, 16, col, 3, y))
		y += rh + 3.0
	if (cmp.rows as Array).is_empty():
		y = _para(GameData.text("tip_no_stat_change"), 16, UiSkin.DIM, PAD, y) + 4.0
	# The four totals on your sheet (D3).
	y += 8.0
	var t: Dictionary = cmp.totals
	var s := UiSkin.text_scale
	var box := Rect2(Vector2(PAD, y), Vector2(size.x - 2.0 * PAD, 34.0 * s + 2.0 * 30.0 * s + 8.0))
	draw_style_box(UiSkin.box("panel_inset"), box)
	_para(GameData.text("cmp_totals"), 14, UiSkin.DIM, PAD + 12, y + 6)
	var entries := [
		[GameData.text("stat_life"), _tot(t.life, "%d")], [GameData.text("resource_warmth"), _tot(t.warmth, "%d")],
		[GameData.text("stat_defence"), _tot(t.defence, "%d")], [GameData.text("cmp_gear") % GameData.text("res_" + str(t.type)), _tot(t.gear, "×%.2f")],
	]
	for i in entries.size():
		var ex := PAD + 12 + (i % 2) * (box.size.x * 0.5)
		var ey := y + 30.0 * s + (i / 2) * 30.0 * s
		_para("%s  %s" % [entries[i][0], entries[i][1]], 17, UiSkin.TEXT, ex, ey, box.size.x * 0.5 - 16)
	y = box.end.y + 10.0
	return _requirement(it, y)

## "98 → 103 ▲" (or "=" when the same).
static func _tot(pair: Array, f: String) -> String:
	var a := float(pair[0])
	var b := float(pair[1])
	var arrow := "="
	if b > a + 0.004:
		arrow = "▲"
	elif b < a - 0.004:
		arrow = "▼"
	if arrow == "=":
		return (f % a) + " ="
	return "%s → %s %s" % [f % a, f % b, arrow]

## One table cell, wrapped inside its column (so a bigger text size grows the row instead of overlapping the next
## column). Returns its height.
func _cell(t: String, fs: int, col: Color, i: int, y: float) -> float:
	lines_drawn.append(t)
	var x := PAD + col_x(i)
	var w := col_x(i + 1) - col_x(i) - 6.0
	var p := TextParagraph.new()
	p.width = w
	p.add_string(t, UiSkin.font(), UiSkin.fs(fs))
	p.draw(get_canvas_item(), Vector2(x, y), col)
	var r := Rect2(Vector2(x, y), Vector2(minf(w, p.get_size().x), p.get_size().y))
	cells_drawn.append(r)
	return p.get_size().y

## One side of the header pair: icon, name in its colour, letter and quality word, pips. Returns the y under it.
func _mini(it: Item, at: Vector2, w: float) -> float:
	if it == null:
		return _para(GameData.text("tip_empty_slot"), 17, UiSkin.DIM, at.x, at.y + 4, w) + 4.0
	var cell := 30.0
	var isz := Vector2(it.size()) * cell
	if isz.y > 4 * cell:
		isz *= (4 * cell) / isz.y
	var icon := Rect2(at, isz)
	UiSkin.draw_slot(self, icon)
	ItemIcons.draw(self, it, icon.grow(-4))
	ItemMarks.draw_frame(self, icon, it)
	ItemMarks.draw_pips(self, icon, it, 7.0)
	var x := at.x + isz.x + 10.0
	var tw := w - isz.x - 10.0
	var y := _para(it.display_name(), 18, it.colour(), x, at.y - 2, tw, UiSkin.header_font())
	if ItemMarks.letter(it) != "":
		ItemMarks.draw_letter(self, Vector2(x, y + 3), it, 16.0)
		y = _para(quality_word(it), 15, UiSkin.TEXT, x + 22, y + 1, tw - 22)
	else:
		y = _para(quality_word(it), 15, UiSkin.TEXT, x, y + 1, tw)
	return maxf(icon.end.y, y)

func scroll_by(dy: float) -> void:
	var s := clampf(scroll + dy, 0.0, max_scroll())
	if s != scroll:
		scroll = s
		queue_redraw()

func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()

func _draw() -> void:
	lines_drawn.clear()
	if view == null or view.world == null:
		return
	var it := view.card_item()
	if it != _shown:
		_shown = it
		scroll = 0.0
	var y := PAD - scroll
	ring_tabs = {}
	var cmp := view.compare_view()
	showing_compare = not cmp.is_empty()
	if it == null:
		_para(GameData.text("inv_card_empty"), BODY_FS, UiSkin.DIM, PAD, y)
		content_h = 0.0
		_footer(null)
		return
	if showing_compare:
		y = _compare(cmp, y)
	else:
		y = _header(it, y)
		y = _sockets(it, y)
		y = _stats(it, y)
		y = _requirement(it, y)
		y = _price(it, y)
		y = _socket_preview(it, y)
		y = view.draw_card_extra(self, it, y)
	content_h = y + scroll + PAD + footer_h()
	var view_h := size.y - footer_h()
	if content_h > size.y:
		var track := view_h - 16.0
		var h := maxf(30.0, track * view_h / (content_h - footer_h()))
		var t := 8.0 + (track - h) * (scroll / max_scroll())
		draw_rect(Rect2(size.x - 7, 8, 3, track), Color(UiSkin.IRON, 0.6))
		draw_rect(Rect2(size.x - 8, t, 5, h), UiSkin.DIM)
	_footer(it)

## The footer: the compare chip (L3 Compare / Compare on / nothing to compare), fixed under the scrolling content.
func _footer(it: Item) -> void:
	var top := size.y - footer_h()
	chip_rect = Rect2()
	chip_text = ""
	draw_rect(Rect2(0, top, size.x, footer_h()), Color(UiSkin.PANEL, 1.0))
	draw_line(Vector2(PAD, top), Vector2(size.x - PAD, top), Color(UiSkin.IRON, 0.8), 1.0)
	var subject := view.compare_subject()
	if subject == null and it != null and not it.is_equipment():
		return   # a draught, Cinder, gem, Tinder or Frozen block has nothing to compare: no chip at all
	if not view.compare and subject == null:
		return
	var pad := view.world.player.device == Player.Device.PAD
	var glyph := Bindings.label("menu_compare", pad)
	if not view.compare:
		chip_text = GameData.text("cmp_chip_off")
	elif subject:
		chip_text = GameData.text("cmp_chip_on")
	else:
		chip_text = GameData.text("cmp_chip_nothing")
	var fs := UiSkin.fs(18)
	var gh := 28.0 * UiSkin.text_scale
	var w := UiSkin.text_width(chip_text, fs) + 40.0 + UiSkin.glyph_width(glyph, gh)
	chip_rect = Rect2(PAD, top + 10, w, 38.0 * UiSkin.text_scale)
	UiSkin.draw_chip(self, chip_rect, "", view.compare and subject != null)
	UiSkin.draw_glyph(self, chip_rect.position + Vector2(8, (chip_rect.size.y - gh) * 0.5), glyph, gh)
	UiSkin.draw_text(self, chip_rect.position + Vector2(18 + UiSkin.glyph_width(glyph, gh), chip_rect.size.y * 0.5 + fs * 0.36), chip_text, UiSkin.HEAD, fs)
	lines_drawn.append(chip_text)

## Wrapped text; returns the y under it.
func _para(t: String, fs: int, col: Color, x: float, y: float, w := -1.0, font: Font = null) -> float:
	lines_drawn.append(t)
	var p := TextParagraph.new()
	p.width = (size.x - x - PAD) if w < 0.0 else w
	p.add_string(t, font if font else UiSkin.font(), UiSkin.fs(fs))
	p.draw(get_canvas_item(), Vector2(x, y), col)
	return y + p.get_size().y

func _header(it: Item, y: float) -> float:
	var cell := 44.0
	var isz := Vector2(it.size()) * cell
	var icon := Rect2(Vector2(PAD, y), isz)
	UiSkin.draw_slot(self, icon)
	ItemIcons.draw(self, it, icon.grow(-6))
	ItemMarks.draw_frame(self, icon, it)
	ItemMarks.draw_pips(self, icon, it)
	var x := PAD + isz.x + 18.0
	var ty := _para(it.display_name(), 26, it.colour(), x, y - 2.0, -1.0, UiSkin.header_font())
	# The rarity's frame pattern as a swatch, its letter, and the quality word (the card always prints it, §12).
	var sw := Rect2(Vector2(x, ty + 4), Vector2(26, 26))
	draw_rect(sw, Color(0.03, 0.04, 0.05, 0.9))
	ItemMarks.draw_frame(self, sw.grow(-1), it)
	var word := quality_word(it)
	var ly := ty + 4
	if ItemMarks.letter(it) != "":
		ItemMarks.draw_letter(self, Vector2(x + 34, ly + 4), it, 18.0)
		_para(word, BODY_FS, UiSkin.TEXT, x + 60, ly + 2)
	else:
		_para(word, BODY_FS, UiSkin.TEXT, x + 34, ly + 2)
	ty = ly + 32.0
	if it.second_line() != "":
		ty = _para(it.second_line(), BODY_FS, UiSkin.DIM, x, ty)
	y = maxf(icon.end.y, ty) + 14.0
	draw_line(Vector2(PAD, y), Vector2(size.x - PAD, y), Color(UiSkin.IRON, 0.8), 1.0)
	return y + 12.0

## The quality word for the card: "Magic", "Rare", "Forging"...; a Cinder's ladder rung; "Frozen".
static func quality_word(it: Item) -> String:
	match it.kind:
		"cinder": return GameData.text("card_cinder") % ItemMarks.ladder(it)
		"gem": return GameData.text("card_gem")
		"tinder": return GameData.text("card_tinder")
		"potion": return GameData.text("card_potion")
		"frozen": return GameData.text("card_frozen")
	var id := it.colour_id()
	return GameData.text("quality_" + id) if GameData.has_text("quality_" + id) else id.capitalize()

func _sockets(it: Item, y: float) -> float:
	if it.sockets <= 0:
		return y
	if it.forging != "":
		var order: Array[String] = []
		for s: Item in it.socketed:
			order.append(GameData.text("cinder_" + s.id) if s.kind == "cinder" else s.display_name())
		var banner := Rect2(Vector2(PAD, y), Vector2(size.x - 2 * PAD, 36))
		draw_rect(banner, Color(0.14, 0.07, 0.05, 0.85))
		ItemMarks.draw_frame(self, banner, it)
		_para(GameData.text("card_forging_banner") % [GameData.text("forging_" + it.forging), " → ".join(order)], BODY_FS, UiSkin.HEAD, PAD + 12, y + 6)
		y += 46.0
	var ctx := it.socket_context()
	for i in it.sockets:
		var kind := ItemMarks.pip_kind(it, i)
		var c := Vector2(PAD + SOCKET_PIP * 0.5 + 2, y + 13)
		ItemMarks.draw_pip(self, c, SOCKET_PIP, kind, it.socketed[i] if i < it.socketed.size() else null)
		var t := ""
		match kind:
			"empty": t = GameData.text("card_socket_empty")
			_:
				var s: Item = it.socketed[i]
				var gives := ", ".join(Item._mod_lines(s.socket_mods(ctx)))
				var name := GameData.text("cinder_" + s.id) if s.kind == "cinder" else s.display_name()
				t = "%s — %s" % [name, gives] if gives != "" else name
				if it.forging != "" and s.kind == "cinder":
					t = "%d. %s" % [i + 1, t]
		y = maxf(_para(t, BODY_FS, UiSkin.TEXT if kind != "empty" else UiSkin.DIM, PAD + SOCKET_PIP + 14, y + 1), y + 26) + 4.0
	if wrong_order(it):
		y = _para(GameData.text("card_wrong_order"), 16, UiSkin.DIM, PAD, y + 2) + 2.0
	return y + 8.0

## Every socket holds a Cinder, a Forging exists for this base and socket count, and none formed: the order was wrong
## (plan §6 rule 5).
static func wrong_order(it: Item) -> bool:
	if not it.is_equipment() or it.forging != "" or it.sockets < 2 or it.empty_sockets() > 0:
		return false
	if not (it.quality == "plain" or it.quality == "fine"):
		return false
	for s: Item in it.socketed:
		if s.kind != "cinder":
			return false
	for fid: String in GameData.items().forgings:
		var f: Dictionary = GameData.items().forgings[fid]
		if f is Dictionary and (f.get("types", []) as Array).has(it.type()) and int(f.get("sockets", 0)) == it.sockets:
			return true
	return false

## The stat lines (the item's own description without the lines the card shows elsewhere).
func _stats(it: Item, y: float) -> float:
	var lines := it.describe(int(view.state().mod("potion_effect")) if it.kind == "potion" else 0)
	var skip := [it.display_name(), it.second_line(), GameData.text("tip_req") % it.req_level(), GameData.text("tip_ilvl") % it.ilvl,
		GameData.text("tip_cinder_req") % it.req_level()]
	if it.sockets > 0:
		skip.append(GameData.text("tip_sockets") % [it.sockets, it.empty_sockets()])
	for i in lines.size():
		var l: String = lines[i]
		if (i == 0 and l == it.display_name()) or skip.has(l) or l.begins_with("  "):
			continue
		y = _para(l, BODY_FS, UiSkin.TEXT, PAD, y) + 3.0
		if it.kind == "potion" and l.begins_with(GameData.text("tip_potion_fireside").get_slice("%", 0)):
			y = _fireside_now(it, y)
	return y + 6.0

## Under a Fireside Draught's share: what that is for the hero now, in points.
func _fireside_now(it: Item, y: float) -> float:
	var e := it.potion_effect(int(view.state().mod("potion_effect")))
	var hero := view.world.player if view.world else null
	if not e.has("share") or hero == null:
		return y
	var share := float(e.share)
	return _para(GameData.text("tip_potion_now") % [int(round(hero.max_life() * share)), int(round(hero.max_warmth() * share))], BODY_FS, UiSkin.DIM, PAD, y) + 3.0

func _requirement(it: Item, y: float) -> float:
	if not (it.is_equipment() or it.kind == "cinder"):
		return y
	var lvl := view.state().level
	var req := it.req_level()
	if req > lvl:
		y = _para(GameData.text("card_req_unmet") % [req, lvl], BODY_FS, UiSkin.RED.lightened(0.25), PAD, y)
	else:
		y = _para(GameData.text("card_req_met") % [req, lvl], BODY_FS, UiSkin.DIM, PAD, y)
	if it.is_equipment():
		y = _para(GameData.text("tip_ilvl") % it.ilvl, 16, UiSkin.DIM, PAD, y + 2)
	return y + 8.0

func _price(it: Item, y: float) -> float:
	var s := view.strip()
	if s == null or not view.in_vendor():
		return y
	var in_shop: bool = view.cursor.area == "side" and view.held == null
	var t := ""
	if in_shop and view.side == "buyback":
		t = GameData.text("tip_price_buy_back") % s.buyback.price_of(it)
	else:
		var price := s.shop_vendor().buy_price(it, view.state().level) if in_shop else Vendor.sell_price(it)
		t = (GameData.text("tip_price_buy") if in_shop else GameData.text("tip_price_sell")) % price
	return _para("%s    (%s)" % [t, GameData.text("card_gold_have") % view.state().gold], BODY_FS, UiSkin.HEAD, PAD, y) + 8.0

## Holding a Cinder over a host whose last empty socket it would fill: name the Forging that forms, if already known
## (unknown Forgings stay a discovery).
func _socket_preview(it: Item, y: float) -> float:
	var f := view.forging_preview()
	if f == "":
		return y
	return _para(GameData.text("card_completes") % GameData.text("forging_" + f), BODY_FS, UiSkin.HEAD, PAD, y + 4) + 8.0
