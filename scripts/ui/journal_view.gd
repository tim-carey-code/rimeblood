class_name JournalView
extends CursorView
## M4f (QUESTS_PLAN §7, slice Q-5): the Journal tab (J, or Start then LB / RB). Four pages along the top: Quests,
## Recipes, Lore and Cards (C1). Each page is a list on the left and the chosen entry on the right.
## - Quests: the running main quests, the side quests (none until Q-6), and the done ones under a fold. A on a running
##   quest pins it (the tracker and the map marker follow it); A again unpins it. The page shows each step reached so
##   far, never the steps ahead.
## - Recipes: the Hearth-Pot recipes and the Forgings found, and how many are still to find (the pot's book shows the same).
## - Lore: the lore found (Tim's lines; none until the side quests and the lore finds, Q-6).
## - Cards (C1): each act card seen; A (or a click) plays it again over the Journal, which comes back when it ends.
## The d-pad or the stick moves; LT / RT (or a click on a page's name) turn the page; the wheel or the right stick
## scrolls a long list.

const PAGES: Array[String] = ["quests", "recipes", "lore", "cards"]
const TABS := Rect2(0, 0, 1856, 70)
const LIST := Rect2(0, 90, 720, 790)
const DETAIL := Rect2(744, 90, 1112, 790)
const DONE_FOLD := "journal_done_open"    ## in ui_folds while the done quests are shown (folded by default)

var page := "quests"
var list_scroll := 0.0
var _list_h := 0.0

func _ready() -> void:
	super._ready()
	zones = ["list"]

func open() -> void:
	list_scroll = 0.0
	super.open()
	if node(cursor).is_empty() or cursor.get("zone") == "tab":
		_first_entry()

func row_h() -> float:
	return 26.0 + 26.0 * UiSkin.text_scale

func tab_rect(i: int) -> Rect2:
	return Rect2(TABS.position + Vector2(28 + i * 240, 13), Vector2(220, 46))

# --- Entries --------------------------------------------------------------------------------------------

## The page's rows, top to bottom: {key (a node, or "" for a header line), text, kind: head | quest | fold | recipe |
## forging | lore | none}.
func entries() -> Array:
	var st := state()
	var out: Array = []
	match page:
		"quests":
			out.append({"key": "", "kind": "head", "text": GameData.text("journal_main")})
			var mains := 0
			var sides: Array = []
			for qid in QuestBook.active(st):
				if str(QuestBook.quest(qid).get("kind", "main")) == "main":
					out.append({"key": qid, "kind": "quest", "text": GameData.text("quest_" + qid)})
					mains += 1
				else:
					sides.append(qid)
			if mains == 0:
				out.append({"key": "", "kind": "none", "text": GameData.text("journal_no_main")})
			out.append({"key": "", "kind": "head", "text": GameData.text("journal_side")})
			for qid: String in sides:
				out.append({"key": qid, "kind": "quest", "text": GameData.text("quest_" + qid)})
			if sides.is_empty():
				out.append({"key": "", "kind": "none", "text": GameData.text("journal_no_side")})
			var done := QuestBook.done_ids(st)
			if not done.is_empty():
				out.append({"key": "fold:done", "kind": "fold", "text": GameData.text("journal_done") % done.size()})
				if done_open():
					for qid in done:
						out.append({"key": qid, "kind": "quest", "text": GameData.text("quest_" + qid)})
		"recipes":
			var pot := InventoryView.recipe_rows_for(st, "hearth_pot")
			out.append({"key": "", "kind": "head", "text": GameData.text("recipe_group_hearth_pot") % pot.size()})
			for row: Array in pot:
				out.append({"key": "recipe:" + str(row[0]), "kind": "recipe", "text": GameData.text("recipe_name_" + str(row[0]))})
			out.append({"key": "", "kind": "head", "text": GameData.text("recipe_group_forgings") % st.forgings_known.size()})
			for f: String in st.forgings_known:
				out.append({"key": "forging:" + f, "kind": "forging", "text": GameData.text("forging_" + f)})
			if pot.is_empty() and st.forgings_known.is_empty():
				out.append({"key": "", "kind": "none", "text": GameData.text("pot_recipes_none")})
			var left := InventoryView.recipes_to_find_for(st)
			if left > 0:
				out.append({"key": "", "kind": "none", "text": GameData.text("pot_recipes_more") % left})
		"lore":
			for id: String in st.lore_found:
				out.append({"key": "lore:" + id, "kind": "lore", "text": GameData.text("lore_%s_title" % id)})
			if st.lore_found.is_empty():
				out.append({"key": "", "kind": "none", "text": GameData.text("journal_no_lore")})
		"cards":
			for id in QuestBook.card_ids():
				if st.cards_seen.has(id):
					out.append({"key": "card:" + id, "kind": "card", "text": GameData.text(str(QuestBook.card(id).get("title", "")))})
			if out.is_empty():
				out.append({"key": "", "kind": "none", "text": GameData.text("journal_no_cards")})
	return out

func done_open() -> bool:
	return state().ui_folds.has(DONE_FOLD)

func entry_rect(i: int) -> Rect2:
	var top := LIST.position.y + 24.0 - list_scroll
	return Rect2(LIST.position.x + 20, top + i * row_h(), LIST.size.x - 40, row_h() - 6)

func build_nodes() -> void:
	nodes = []
	for i in PAGES.size():
		nodes.append({"zone": "tab", "key": PAGES[i], "rect": tab_rect(i)})
	var es := entries()
	_list_h = es.size() * row_h() + 24.0
	for i in es.size():
		if str(es[i].key) != "":
			var r := entry_rect(i)
			if r.position.y >= LIST.position.y and r.end.y <= LIST.end.y:
				nodes.append({"zone": "list", "key": es[i].key, "rect": r})

func _first_entry() -> void:
	for n: Dictionary in nodes:
		if n.zone == "list":
			cursor = {"zone": "list", "key": n.key}
			return
	cursor = {"zone": "tab", "key": page}

func cursor_moved() -> void:
	if cursor.get("zone") != "list":
		return
	var es := entries()
	var i := -1
	for k in es.size():
		if es[k].key == cursor.get("key"):
			i = k
	if i < 0:
		return
	var r := entry_rect(i)
	if r.position.y < LIST.position.y + 12.0:
		list_scroll -= LIST.position.y + 12.0 - r.position.y
	elif r.end.y > LIST.end.y - 12.0:
		list_scroll += r.end.y - (LIST.end.y - 12.0)
	list_scroll = clampf(list_scroll, 0.0, max_scroll())
	build_nodes()

func max_scroll() -> float:
	return maxf(0.0, _list_h - (LIST.size.y - 24.0))

func scroll_by(dy: float) -> void:
	list_scroll = clampf(list_scroll + dy, 0.0, max_scroll())
	build_nodes()

# --- Actions --------------------------------------------------------------------------------------------

## Turns to a page (LT / RT, A or a click on its name).
func set_page(p: String) -> void:
	if not PAGES.has(p):
		return
	if p != page and world:
		world.ui_sound("ui_tab")
	page = p
	list_scroll = 0.0
	build_nodes()
	_first_entry()
	queue_redraw()

func jump_zone(step: int) -> void:
	set_page(PAGES[wrapi(PAGES.find(page) + step, 0, PAGES.size())])

func select() -> void:
	var k := str(cursor.get("key", ""))
	if cursor.get("zone") == "tab":
		set_page(k)
	elif k == "fold:done":
		toggle_done()
	elif page == "quests" and QuestBook.is_active(state(), k):
		pin(k)
	elif k.begins_with("card:"):
		play_card(k.trim_prefix("card:"))

## A on a card: it plays over the Journal, which stops taking the buttons until the card ends and they are let go.
func play_card(id: String) -> void:
	var ow := world as Overworld
	if ow == null or ow.card == null or not ow.card.show_card(id):
		return
	active = false
	if not ow.card.finished.is_connected(_on_card_finished):
		ow.card.finished.connect(_on_card_finished)

func _on_card_finished(_id: String) -> void:
	if menu and menu.is_open() and menu.tabs.current_tab == menu.TAB_JOURNAL:
		active = true
		_armed = false                     # the A that ended the card must be let go before the Journal acts on it
	queue_redraw()

func quick() -> void:
	select()

## A on a running quest: pinned (the tracker and the map marker follow it), or unpinned if it was.
func pin(qid: String) -> void:
	QuestBook.track(state(), qid)
	if world:
		world.ui_sound("ui_select")
		var t: Variant = world.get("tracker")
		if t:
			(t as QuestTracker).refresh(true)
	queue_redraw()

func toggle_done() -> void:
	var f := state().ui_folds
	if f.has(DONE_FOLD):
		f.erase(DONE_FOLD)
	else:
		f.append(DONE_FOLD)
	if world:
		world.ui_sound("ui_select")
	build_nodes()
	queue_redraw()

func hints() -> Array:
	var h: Array = []
	var k := str(cursor.get("key", ""))
	if cursor.get("zone") == "tab":
		h.append(["inv_select", GameData.text("journal_hint_page"), "LMB"])
	elif k == "fold:done":
		h.append(["inv_select", GameData.text("journal_hint_fold"), "LMB"])
	elif page == "quests" and QuestBook.is_active(state(), k):
		h.append(["inv_select", GameData.text("journal_hint_unpin" if state().tracked == k else "journal_hint_pin"), "LMB"])
	elif k.begins_with("card:"):
		h.append(["inv_select", GameData.text("journal_hint_card"), "LMB"])
	h.append([["inv_prev_panel", "inv_next_panel"], GameData.text("journal_hint_pages")])
	if max_scroll() > 0.0:
		h.append([["menu_scroll_up", "menu_scroll_down"], GameData.text("hint_scroll"), "Wheel"])
	return h

# --- Drawing --------------------------------------------------------------------------------------------

func _draw() -> void:
	if world == null:
		return
	UiSkin.draw_panel(self, TABS, false)
	for i in PAGES.size():
		UiSkin.draw_chip(self, tab_rect(i), GameData.text("journal_page_" + PAGES[i]), PAGES[i] == page, UiSkin.fs(20))
	UiSkin.draw_panel(self, LIST, true)
	UiSkin.draw_panel(self, DETAIL, true, true)
	var es := entries()
	var tracked := QuestBook.tracked(state())
	var rune := UiSkin.texture("ember_rune")
	for i in es.size():
		var r := entry_rect(i)
		if r.position.y < LIST.position.y + 4.0 or r.end.y > LIST.end.y - 4.0:
			continue
		var e: Dictionary = es[i]
		var ty := r.position.y + r.size.y * 0.5 + UiSkin.fs(18) * 0.35
		match str(e.kind):
			"head":
				UiSkin.draw_header(self, Vector2(r.position.x, ty), e.text, UiSkin.fs(22))
			"none":
				UiSkin.draw_text(self, Vector2(r.position.x + 16, ty), e.text, UiSkin.DIM, UiSkin.fs(18), r.size.x - 16)
			"fold":
				var arrow := "▾ " if done_open() else "▸ "
				UiSkin.draw_header(self, Vector2(r.position.x, ty), arrow + str(e.text), UiSkin.fs(20), UiSkin.DIM)
			_:
				var done := page == "quests" and QuestBook.is_done(state(), str(e.key))
				UiSkin.draw_text(self, Vector2(r.position.x + 40, ty), e.text, UiSkin.DIM if done else UiSkin.TEXT, UiSkin.fs(19), r.size.x - 48)
				if page == "quests" and str(e.key) == tracked:
					var h := minf(r.size.y - 8.0, 36.0)
					draw_texture_rect(rune, Rect2(r.position + Vector2(12, (r.size.y - h) * 0.5), Vector2(h * 0.667, h)), false)
	if max_scroll() > 0.0:
		var bar := LIST.size.y - 40.0
		var knob := bar * (LIST.size.y / maxf(_list_h, 1.0))
		var y := LIST.position.y + 20.0 + (bar - knob) * (list_scroll / max_scroll())
		draw_rect(Rect2(LIST.end.x - 12, y, 4, knob), UiSkin.IRON)
	_draw_detail()
	var cur := node(cursor)
	if not cur.is_empty():
		UiSkin.draw_focus(self, cur.rect)

## The entry under the cursor (or the page's first one) on the right.
func detail_key() -> String:
	if cursor.get("zone") == "list":
		return str(cursor.key)
	for n: Dictionary in nodes:
		if n.zone == "list" and not str(n.key).begins_with("fold:"):
			return str(n.key)
	return ""

## The detail panel's lines as drawn (tests): [text, colour name].
var detail_lines: Array = []

func _draw_detail() -> void:
	detail_lines = []
	var k := detail_key()
	var x := DETAIL.position.x + 36
	var w := DETAIL.size.x - 72
	var y := DETAIL.position.y + 56
	if k == "" or k.begins_with("fold:"):
		return
	var st := state()
	if page == "quests":
		var q := QuestBook.quest(k)
		UiSkin.draw_header(self, Vector2(x, y), GameData.text("quest_" + k), UiSkin.fs(30))
		y += 24
		var status := "journal_done_one" if QuestBook.is_done(st, k) else ("journal_tracked" if QuestBook.tracked(st) == k else "journal_running")
		y = _para(Vector2(x, y), GameData.text("journal_from") % [GameData.text("npc_" + str(q.get("giver", ""))), GameData.text(status)], 18, w, UiSkin.DIM)
		y += 18
		for s: Array in QuestBook.journal_steps(st, k):
			var now: bool = s[1] == "now"
			y = _para(Vector2(x, y), ("▸ " if now else "✓ ") + GameData.text(str(s[0])), 20 if now else 18, w, UiSkin.HEAD if now else UiSkin.DIM) + 8
		var reward := QuestBook.reward_text(q.get("reward", {}))
		if reward != "":
			y += 14
			_para(Vector2(x, y), GameData.text("journal_reward") % reward, 18, w, UiSkin.COLD)
	elif k.begins_with("recipe:"):
		var r := k.trim_prefix("recipe:")
		UiSkin.draw_header(self, Vector2(x, y), GameData.text("recipe_name_" + r), UiSkin.fs(30))
		_para(Vector2(x, y + 24), GameData.text("recipe_" + r), 20, w, UiSkin.TEXT)
	elif k.begins_with("forging:"):
		var f := k.trim_prefix("forging:")
		var fd: Dictionary = GameData.items().forgings[f]
		var order: Array[String] = []
		for c: String in fd.order:
			order.append(GameData.text("cinder_" + c))
		var types: Array[String] = []
		for t: String in fd.types:
			types.append(GameData.text("type_" + t))
		UiSkin.draw_header(self, Vector2(x, y), GameData.text("forging_" + f), UiSkin.fs(30))
		y = _para(Vector2(x, y + 24), " → ".join(order), 20, w, UiSkin.TEXT) + 10
		_para(Vector2(x, y), GameData.text("journal_forging_where") % [int(fd.sockets), " / ".join(types), int(fd.req)], 18, w, UiSkin.DIM)
	elif k.begins_with("lore:"):
		var id := k.trim_prefix("lore:")
		UiSkin.draw_header(self, Vector2(x, y), GameData.text("lore_%s_title" % id), UiSkin.fs(30))
		_para(Vector2(x, y + 24), GameData.text("lore_" + id), 20, w, UiSkin.TEXT)
	elif k.begins_with("card:"):
		var c := QuestBook.card(k.trim_prefix("card:"))
		UiSkin.draw_header(self, Vector2(x, y), GameData.text(str(c.get("title", ""))), UiSkin.fs(30))
		y += 24
		for l: String in c.get("lines", []):
			y = _para(Vector2(x, y), GameData.text(l), 20, w, UiSkin.TEXT) + 10

## Wrapped text with its top at `p`; returns the y under it.
func _para(p: Vector2, t: String, size: int, w: float, c: Color) -> float:
	detail_lines.append(t)
	var para := TextParagraph.new()
	para.width = w
	para.add_string(t, UiSkin.font(), UiSkin.fs(size))
	para.draw(get_canvas_item(), p, c)
	return p.y + para.get_size().y

func click(p: Vector2, button: int) -> bool:
	if button != MOUSE_BUTTON_LEFT:
		return false
	for i in PAGES.size():
		if tab_rect(i).has_point(p):
			set_page(PAGES[i])
			return true
	return false
