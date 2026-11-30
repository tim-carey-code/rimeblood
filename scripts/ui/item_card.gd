class_name ItemCard
extends Control
## Zone C, the detail card (UI_OVERHAUL_SPEC §5.1 and §7): the held item, else the one under the cursor. The icon, the
## name in its rarity colour with the frame pattern and letter beside the quality word, the base, each socket (a pip of
## its shape, the Forging order number, what it gives), the Forging banner (or the wrong-order note), the stats, the
## requirement (a cross and red when unmet, so not colour only), the item level and the price in a shop; while a Cinder
## or gem is held over a host whose last socket it fills, the Forging that forms if it is already known. The card scrolls
## (RS up / down, PageUp / PageDown, the mouse wheel) when it is longer than the panel.

const PAD := 24.0
const BODY_FS := 18
const SOCKET_PIP := 18.0

var view: InventoryView
var scroll := 0.0
var content_h := 0.0
## The card's text as drawn, top to bottom (tests read it).
var lines_drawn: Array[String] = []
var _shown: Item

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

func max_scroll() -> float:
	return maxf(0.0, content_h - size.y)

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
	if it == null:
		_para(GameData.text("inv_card_empty"), BODY_FS, UiSkin.DIM, PAD, y)
		content_h = 0.0
		return
	y = _header(it, y)
	y = _sockets(it, y)
	y = _stats(it, y)
	y = _requirement(it, y)
	y = _price(it, y)
	y = _socket_preview(it, y)
	y = view.draw_card_extra(self, it, y)
	content_h = y + scroll + PAD
	if content_h > size.y:
		var track := size.y - 16.0
		var h := maxf(30.0, track * size.y / content_h)
		var t := 8.0 + (track - h) * (scroll / max_scroll())
		draw_rect(Rect2(size.x - 7, 8, 3, track), Color(UiSkin.IRON, 0.6))
		draw_rect(Rect2(size.x - 8, t, 5, h), UiSkin.DIM)

## Wrapped text; returns the y under it.
func _para(t: String, fs: int, col: Color, x: float, y: float, w := -1.0, font: Font = null) -> float:
	lines_drawn.append(t)
	var p := TextParagraph.new()
	p.width = (size.x - x - PAD) if w < 0.0 else w
	p.add_string(t, font if font else UiSkin.font(), fs)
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
	var lines := it.describe()
	var skip := [it.display_name(), it.second_line(), GameData.text("tip_req") % it.req_level(), GameData.text("tip_ilvl") % it.ilvl,
		GameData.text("tip_cinder_req") % it.req_level()]
	if it.sockets > 0:
		skip.append(GameData.text("tip_sockets") % [it.sockets, it.empty_sockets()])
	for i in lines.size():
		var l: String = lines[i]
		if (i == 0 and l == it.display_name()) or skip.has(l) or l.begins_with("  "):
			continue
		y = _para(l, BODY_FS, UiSkin.TEXT, PAD, y) + 3.0
	return y + 6.0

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
	if s == null or view.side != "shop":
		return y
	var in_shop: bool = view.cursor.area == "side" and view.held == null
	var price := s.shop_vendor().buy_price(it, view.state().level) if in_shop else Vendor.sell_price(it)
	var t := (GameData.text("tip_price_buy") if in_shop else GameData.text("tip_price_sell")) % price
	return _para("%s    (%s)" % [t, GameData.text("card_gold_have") % view.state().gold], BODY_FS, UiSkin.HEAD, PAD, y) + 8.0

## Holding a Cinder over a host whose last empty socket it would fill: name the Forging that forms, if already known
## (unknown Forgings stay a discovery).
func _socket_preview(it: Item, y: float) -> float:
	var f := view.forging_preview()
	if f == "":
		return y
	return _para(GameData.text("card_completes") % GameData.text("forging_" + f), BODY_FS, UiSkin.HEAD, PAD, y + 4) + 8.0
