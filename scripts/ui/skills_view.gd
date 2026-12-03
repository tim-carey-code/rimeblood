class_name SkillsView
extends CursorView
## The Skills tab (UI_OVERHAUL_SPEC §5.4, §4.6 and §9, slice S9): the slot bar (the six slots with their pad glyph and
## key), three trees (Vein, Clot, Thrall Choir) of six rows at the gates 1, 6, 12, 18, 24, 30 with up to two nodes a row
## and prerequisite arrows, and the detail column. All 30 of the class's skills have a node
## (data/skills/leechwright_tree.json); the 18 not yet in the game are locked "later" nodes (name, gate, lock).
## Node states by shape as well as tone: placed (solid border), available (dashed), locked by gate (lock + gate number),
## later (dim + lock); passives have round corners, actives square. An unspent-points badge and nothing else (plan §3).
##
## The d-pad moves node to node, inside and across trees; up from the top row reaches the slot bar. LT / RT go to the
## previous / next tree at its last node. A places a point (refused at the cap or before the gate). X puts the skill on a
## slot (D8): a prompt asks for the slot's own button (A X Y RB LT RT, or the keys), B cancels; A on a slot opens the
## list chooser (also the mouse's way: right click a skill for the prompt, or click a slot for the list). Slot changes
## are refused in combat (GameMenu.assign).

const DATA := "res://data/skills/leechwright_tree.json"
const SLOT_BAR := Rect2(0, 0, 1856, 96)
const TREES := Rect2(0, 112, 1300, 760)
const DETAIL := Rect2(1324, 112, 532, 760)
const COL_W := 420.0
const NODE := Vector2(180, 72)
const ROW_H := 116.0
const TREE_TOP := 64.0

var layout := {}                      ## the tree data
var prompt := ""                      ## the skill waiting for a slot button ("" when not asking)
var chooser := -1                     ## the slot whose list is open (-1 when closed)
var chooser_options: Array[String] = []
var chooser_at := 0
var detail_scroll := 0.0
var _detail_h := 0.0

func _ready() -> void:
	super._ready()
	zones = ["vein", "clot", "choir"]
	layout = JSON.parse_string(FileAccess.get_file_as_string(DATA))

func open() -> void:
	if cursor.is_empty():
		cursor = {"zone": "vein", "key": "leech_bolt"}
	prompt = ""
	chooser = -1
	super.open()

# --- Layout ------------------------------------------------------------------------------------------------

func trees() -> Array:
	return layout.get("trees", [])

func tree_rect(i: int) -> Rect2:
	return Rect2(TREES.position + Vector2(i * (COL_W + 20.0), 0), Vector2(COL_W, TREES.size.y))

func node_rect(tree_i: int, row: int, col: int) -> Rect2:
	var t := tree_rect(tree_i)
	return Rect2(t.position + Vector2(20 + col * (NODE.x + 20), TREE_TOP + row * ROW_H), NODE)

func slot_rect(i: int) -> Rect2:
	var w := (SLOT_BAR.size.x - 7 * 12.0) / 6.0
	return Rect2(SLOT_BAR.position + Vector2(12 + i * (w + 12), 12), Vector2(w, SLOT_BAR.size.y - 24))

func node_info(id: String) -> Dictionary:
	for t: Dictionary in trees():
		for n: Dictionary in t.nodes:
			if n.id == id:
				return n
	return {}

func needs(id: String) -> Array:
	var s := GameData.skill(id)
	if not s.is_empty():
		return s.get("needs", [])
	return node_info(id).get("needs", [])

func gate_of(id: String) -> int:
	var s := GameData.skill(id)
	if not s.is_empty():
		return int(s.get("gate", 1))
	var n := node_info(id)
	return int(layout.gates[int(n.get("row", 0))])

func is_later(id: String) -> bool:
	var s := GameData.skill(id)
	return s.is_empty() or not s.get("in_m1a", false)

func is_passive(id: String) -> bool:
	var s := GameData.skill(id)
	return str(s.get("kind", "")) == "passive" if not s.is_empty() else bool(node_info(id).get("passive", false))

## "placed", "available", "gate" (locked by level), "needs" (a prerequisite missing) or "later".
func node_state(id: String) -> String:
	if is_later(id):
		return "later"
	var st := state()
	if st.placed_rank(id) > 0:
		return "placed"
	if st.level < gate_of(id):
		return "gate"
	for n: String in needs(id):
		if st.placed_rank(n) <= 0:
			return "needs"
	return "available"

func build_nodes() -> void:
	nodes = []
	for i in 6:
		nodes.append({"zone": "slots", "key": i, "rect": slot_rect(i)})
	var ts := trees()
	for ti in ts.size():
		for n: Dictionary in ts[ti].nodes:
			nodes.append({"zone": ts[ti].id, "key": n.id, "rect": node_rect(ti, int(n.row), int(n.col))})

# --- Actions -------------------------------------------------------------------------------------------------

func modal() -> bool:
	return prompt != "" or chooser >= 0

func select() -> void:
	if cursor.get("zone") == "slots":
		open_chooser(int(cursor.key))
		return
	var id := str(cursor.get("key", ""))
	if state().place_skill(id):
		if world:
			world.ui_sound("ui_select")
	elif world:
		world.ui_sound("ui_error")

## X: put the focused skill on a slot by pressing that slot's button (D8).
func quick() -> void:
	if cursor.get("zone") == "slots":
		return
	var id := str(cursor.get("key", ""))
	if not state().learned_actives().has(id):
		if world:
			world.ui_sound("ui_error")
		return
	prompt = id
	_armed_prompt = false
	if world:
		world.ui_sound("ui_select")

var _armed_prompt := false

func open_chooser(i: int) -> void:
	chooser = i
	chooser_options = state().learned_actives()
	chooser_options.append("")
	chooser_at = maxi(0, chooser_options.find(state().slots[i]))
	_armed_prompt = false
	if world:
		world.ui_sound("ui_select")

func close_modal() -> void:
	prompt = ""
	chooser = -1

## B: ends the prompt or the list first.
func back() -> bool:
	if modal():
		close_modal()
		return true
	return false

## The prompt and the list read the buttons themselves (the base page's cursor, A, X and triggers wait).
func _process(delta: float) -> void:
	if not active or not is_visible_in_tree():
		return
	if not modal():
		super._process(delta)
		return
	if not _armed_prompt:
		_armed_prompt = not (Input.is_action_pressed("inv_select") or Input.is_action_pressed("inv_quick") or _any_slot_held())
		queue_redraw()
		return
	if prompt != "":
		for i in CharacterState.SLOT_ACTIONS.size():
			if Input.is_action_just_pressed(CharacterState.SLOT_ACTIONS[i]):
				var id := prompt
				prompt = ""
				menu.assign(i, id)
				set_cursor(cursor.zone, cursor.key)
				break
	elif chooser >= 0:
		if Input.is_action_just_pressed("inv_up"):
			chooser_at = wrapi(chooser_at - 1, 0, chooser_options.size())
		if Input.is_action_just_pressed("inv_down"):
			chooser_at = wrapi(chooser_at + 1, 0, chooser_options.size())
		if Input.is_action_just_pressed("inv_select"):
			var i := chooser
			chooser = -1
			menu.assign(i, chooser_options[chooser_at])
	queue_redraw()

func _any_slot_held() -> bool:
	for a: String in CharacterState.SLOT_ACTIONS:
		if Input.is_action_pressed(a):
			return true
	return false

func click(p: Vector2, button: int) -> bool:
	if prompt != "":
		for i in 6:
			if slot_rect(i).has_point(p) and button == MOUSE_BUTTON_LEFT:
				var id := prompt
				prompt = ""
				menu.assign(i, id)
				return true
		return true                     # the prompt keeps the mouse too (B or Esc cancels)
	if chooser >= 0:
		for j in chooser_options.size():
			if chooser_row(j).has_point(p) and button == MOUSE_BUTTON_LEFT:
				var i := chooser
				chooser = -1
				menu.assign(i, chooser_options[j])
				return true
		chooser = -1
		return true
	return false

func chooser_row(j: int) -> Rect2:
	var s := slot_rect(maxi(chooser, 0))
	return Rect2(Vector2(s.position.x, SLOT_BAR.end.y + 8 + j * 40.0 * UiSkin.text_scale), Vector2(maxf(s.size.x, 300.0), 38.0 * UiSkin.text_scale))

func scroll_by(dy: float) -> void:
	detail_scroll = clampf(detail_scroll + dy, 0.0, maxf(0.0, _detail_h - (DETAIL.size.y - 32)))

func cursor_moved() -> void:
	detail_scroll = 0.0

func hints() -> Array:
	var h: Array = []
	if prompt != "":
		h.append([CharacterState.SLOT_ACTIONS.duplicate(), GameData.text("hint_press_slot")])
		return h
	if chooser >= 0:
		h.append(["inv_select", GameData.text("hint_choose"), "LMB"])
		return h
	if cursor.get("zone") == "slots":
		h.append(["inv_select", GameData.text("hint_choose_skill"), "LMB"])
	else:
		var id := str(cursor.get("key", ""))
		if state().can_place_skill(id):
			h.append(["inv_select", GameData.text("hint_place_point"), "LMB"])
		if state().learned_actives().has(id):
			h.append(["inv_quick", GameData.text("hint_put_on_slot"), "RMB"])
	h.append([["inv_prev_panel", "inv_next_panel"], GameData.text("hint_trees")])
	if _detail_h > DETAIL.size.y - 32:
		h.append([["menu_scroll_up", "menu_scroll_down"], GameData.text("hint_scroll"), "Wheel"])
	return h

# --- Drawing ----------------------------------------------------------------------------------------------

func _t(p: Vector2, t: String, c := UiSkin.TEXT, size := 18, w := -1.0) -> void:
	draw_string(UiSkin.font(), p, t, HORIZONTAL_ALIGNMENT_LEFT, w, UiSkin.fs(size), c)

func _draw() -> void:
	if world == null:
		return
	var st := state()
	UiSkin.draw_panel(self, SLOT_BAR, true)
	_draw_slots(st)
	var ts := trees()
	for ti in ts.size():
		_draw_tree(ti, ts[ti], st)
	UiSkin.draw_panel(self, DETAIL)
	_draw_detail(st)
	var cur := node(cursor)
	if not cur.is_empty() and not modal():
		UiSkin.draw_focus(self, cur.rect)
	if prompt != "":
		_draw_prompt()
	elif chooser >= 0:
		_draw_chooser(st)

func slot_glyph(i: int) -> String:
	var action := CharacterState.SLOT_ACTIONS[i]
	if pad():
		return Bindings.label(action, true)
	return Bindings.label("move_click" if action == "basic_attack" else action, false)

func _draw_slots(st: CharacterState) -> void:
	for i in 6:
		var r := slot_rect(i)
		draw_style_box(UiSkin.box("panel_inset"), r)
		var x := r.position.x + 10
		x += UiSkin.draw_glyph(self, Vector2(x, r.position.y + (r.size.y - 30) * 0.5), slot_glyph(i), 30.0) + 10
		_t(Vector2(x, r.position.y + 26), GameData.text(GameMenu.SLOT_NAMES[i]), UiSkin.DIM, 15, r.end.x - x - 6)
		var id := st.slots[i]
		_t(Vector2(x, r.position.y + 52), GameData.skill_name(id) if id != "" else GameData.text("slots_empty"), UiSkin.HEAD if id != "" else UiSkin.DIM, 18, r.end.x - x - 6)

func _draw_tree(ti: int, t: Dictionary, st: CharacterState) -> void:
	var tr := tree_rect(ti)
	UiSkin.draw_panel(self, tr, true, ti == 0)
	UiSkin.draw_header(self, tr.position + Vector2(20, 40), GameData.text("tab_" + str(t.id)), UiSkin.fs(24))
	if st.skill_points > 0 and ti == 0:
		var b := GameData.text("skills_unspent") % st.skill_points
		var bw := UiSkin.text_width(b, UiSkin.fs(16)) + 36
		var br := Rect2(Vector2(TREES.end.x - bw - 10, TREES.position.y - 6 + 4), Vector2(bw, 30))
		UiSkin.draw_notice_dot(self, br.position + Vector2(14, 15))
		_t(br.position + Vector2(30, 21), b, UiSkin.HEAD, 16)
	# Gate labels down the tree's left edge.
	for row in 6:
		var y := tr.position.y + TREE_TOP + row * ROW_H - 6
		draw_string(UiSkin.font(), Vector2(tr.position.x + 20, y), GameData.text("skills_gate") % int(layout.gates[row]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(UiSkin.DIM, 0.8))
	var focused := str(cursor.get("key", ""))
	# Arrows first (under the nodes): from each prerequisite's bottom to the skill's top; they bend across columns.
	for n: Dictionary in t.nodes:
		var to := node_rect(ti, int(n.row), int(n.col))
		for need: String in needs(str(n.id)):
			var src := node_info(need)
			if src.is_empty():
				continue
			var from := node_rect(ti, int(src.row), int(src.col))
			var lit := focused == str(n.id)
			var col := UiSkin.HEAD if lit else Color(UiSkin.IRON.lightened(0.25), 0.9)
			var a := Vector2(from.get_center().x, from.end.y)
			var b := Vector2(to.get_center().x, to.position.y)
			if absf(a.x - b.x) < 1.0:
				draw_line(a, b - Vector2(0, 6), col, 2.0 if lit else 1.5)
			else:
				var mid := (a.y + b.y) * 0.5 if int(n.row) - int(src.row) == 1 else b.y - 18.0
				draw_polyline(PackedVector2Array([a, Vector2(a.x, mid), Vector2(b.x, mid), b - Vector2(0, 6)]), col, 2.0 if lit else 1.5)
			draw_colored_polygon(PackedVector2Array([b, b + Vector2(-5, -8), b + Vector2(5, -8)]), col)
	for n: Dictionary in t.nodes:
		_draw_node(node_rect(ti, int(n.row), int(n.col)), str(n.id), st)

func _draw_node(r: Rect2, id: String, st: CharacterState) -> void:
	var s := node_state(id)
	var passive := is_passive(id)
	var fill := Color(0.05, 0.07, 0.08, 0.95) if s != "later" else Color(0.03, 0.04, 0.045, 0.85)
	var border := UiSkin.TEXT
	match s:
		"placed": border = UiSkin.HEAD
		"available": border = UiSkin.COLD
		"gate", "needs": border = UiSkin.DIM
		"later": border = Color(UiSkin.IRON, 0.9)
	if passive:
		var sb := StyleBoxFlat.new()
		sb.bg_color = fill
		sb.set_corner_radius_all(14)
		sb.draw_center = true
		draw_style_box(sb, r)
	else:
		draw_rect(r, fill)
	# The border by state: placed solid, available dashed, locked thin.
	match s:
		"placed":
			_border(r, border, 2.5, passive)
		"available":
			if passive:
				_border(r, border, 1.5, true)
			UiSkin.draw_dashed_rect(self, r.grow(-1), border, 7.0, 5.0, 2.0)
		_:
			_border(r, border, 1.0, passive)
	var name_c := UiSkin.HEAD if s == "placed" or s == "available" else UiSkin.DIM
	var slot0 := st.slots.find(id)
	# Nodes keep their size like grid cells (S10): their text grows to 120% at most and trims with an ellipsis; the
	# detail column shows it all.
	var nfs := mini(UiSkin.fs(17), 20)
	_fit(r.position + Vector2(10, 6), GameData.skill_name(id), nfs, r.size.x - (52.0 if slot0 >= 0 else 18.0), name_c)
	var sub := ""
	match s:
		"placed", "available":
			sub = GameData.text("skills_rank") % [st.placed_rank(id), 20]
		"gate":
			sub = GameData.text("skills_gate_node") % gate_of(id)
		"needs":
			sub = GameData.text("skills_needs_short")
		"later":
			sub = GameData.text("skills_later_short") % gate_of(id)
	_fit(r.position + Vector2(10, r.size.y - 10 - mini(UiSkin.fs(14), 17) * 1.3), sub, mini(UiSkin.fs(14), 17), r.size.x - 40, UiSkin.TEXT if s == "placed" else UiSkin.DIM)
	if s == "gate" or s == "later" or s == "needs":
		_lock(Vector2(r.end.x - 20, r.end.y - 22))
	var slot := st.slots.find(id)
	if slot >= 0:
		UiSkin.draw_glyph(self, Vector2(r.end.x - 34, r.position.y + 6), slot_glyph(slot), 24.0)
	# One small diamond per prerequisite met.
	var nx := r.end.x - 12.0
	for n: String in needs(id):
		if st.placed_rank(n) > 0:
			var c := Vector2(nx, r.position.y + 10) if slot < 0 else Vector2(nx - 40, r.position.y + 10)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(4, 0), c + Vector2(0, 4), c + Vector2(-4, 0)]), UiSkin.COLD)
			nx -= 11.0

## One line of text in a fixed width, trimmed with an ellipsis (its top at `p`).
func _fit(p: Vector2, t: String, size: int, w: float, c: Color) -> void:
	var line := TextLine.new()
	line.width = w
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_string(t, UiSkin.font(), size)
	line.draw(get_canvas_item(), p, c)

func _border(r: Rect2, c: Color, w: float, round: bool) -> void:
	if round:
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.set_corner_radius_all(14)
		sb.set_border_width_all(int(ceil(w)))
		sb.border_color = c
		draw_style_box(sb, r)
	else:
		draw_rect(r.grow(-w * 0.5), c, false, w)

func _lock(at: Vector2) -> void:
	var c := UiSkin.DIM
	draw_rect(Rect2(at + Vector2(-6, 0), Vector2(12, 9)), c)
	draw_arc(at, 4.0, PI, TAU, 10, c, 1.8, true)

func _draw_detail(st: CharacterState) -> void:
	var x := DETAIL.position.x + 24
	var y := DETAIL.position.y + 40 - detail_scroll
	var w := DETAIL.size.x - 48
	var id := str(cursor.get("key", "")) if cursor.get("zone") != "slots" else st.slots[int(cursor.get("key", 0))]
	if id == "":
		_t(Vector2(x, y), GameData.text("slots_empty"), UiSkin.DIM, 18)
		_detail_h = 0.0
		return
	var lines: Array = []   ## [text, size, colour]
	lines.append([GameData.skill_name(id), 26, UiSkin.HEAD])
	var s := node_state(id)
	if s == "later":
		lines.append([GameData.text("skills_gate") % gate_of(id), 18, UiSkin.DIM])
		lines.append([GameData.text("desc_later"), 18, UiSkin.TEXT])
	else:
		var sd := GameData.skill(id)
		lines.append([GameData.text("skills_rank") % [st.placed_rank(id), 20] + ("  ·  " + GameData.text("skills_passive") if is_passive(id) else ""), 20, UiSkin.TEXT])
		if GameData.has_text("desc_" + id):
			lines.append([GameData.text("desc_" + id), 18, UiSkin.TEXT])
		for l: String in rank_lines(id, st):
			lines.append([l, 18, UiSkin.TEXT])
		if sd.has("cost") and float(sd.cost) > 0.0:
			lines.append([GameData.text("skills_cost") % int(sd.cost), 17, UiSkin.DIM])
		elif sd.has("cost_per_s"):
			lines.append([GameData.text("skills_cost_s") % int(sd.cost_per_s), 17, UiSkin.DIM])
		var syn: Dictionary = sd.get("synergy", {})
		for src: String in syn:
			var pts := int(st.ranks.get(src, 0))
			lines.append([GameData.text("skills_synergy") % [int(round(float(syn[src]) * 100.0)), GameData.skill_name(src), pts, int(round(float(syn[src]) * 100.0 * pts))], 17, UiSkin.TEXT])
		var tsyn: Dictionary = sd.get("time_synergy", {})      # Red Slush: seconds a placed point, not damage
		for src: String in tsyn:
			var pts := int(st.ranks.get(src, 0))
			lines.append([GameData.text("skills_synergy_time") % [float(tsyn[src]), GameData.skill_name(src), pts, float(tsyn[src]) * pts], 17, UiSkin.TEXT])
		if sd.get("free_rank", false):
			lines.append([GameData.text("skills_free_rank"), 16, UiSkin.DIM])
	var nd := needs(id)
	if not nd.is_empty():
		var names: Array[String] = []
		for n: String in nd:
			names.append(GameData.skill_name(n) + (" ✓" if st.placed_rank(n) > 0 else " ✕"))
		lines.append([GameData.text("skills_needs") % ", ".join(names), 17, UiSkin.DIM])
	# Owner playtest 2026-12-01: "Unlocks at level n" only while it is still locked (the hero's own level is on the top bar).
	if st.level < gate_of(id):
		lines.append([GameData.text("skills_gate_line") % gate_of(id), 16, UiSkin.DIM])
	var top := y
	for l: Array in lines:
		var p := TextParagraph.new()
		p.width = w
		p.add_string(str(l[0]), UiSkin.header_font() if int(l[1]) >= 26 else UiSkin.font(), UiSkin.fs(int(l[1])))
		if y + p.get_size().y > DETAIL.position.y + 8 and y < DETAIL.end.y - 8:
			p.draw(get_canvas_item(), Vector2(x, y - UiSkin.fs(int(l[1])) * 0.8), l[2])
		y += p.get_size().y + 8
	_detail_h = y - top + 40

## This rank's and the next rank's numbers (the plan's formulas, the hero's gear and synergies).
func rank_lines(id: String, st: CharacterState) -> Array[String]:
	var out: Array[String] = []
	var sd := GameData.skill(id)
	var r := st.rank(id)
	var g := st.spell_gear(str(sd.get("type", "blood")))
	var syn := st.synergy(id)
	if sd.has("damage") and sd.has("per_rank"):
		var d: Array = sd.damage
		var now := [Rules.spell_hit(float(d[0]), float(sd.per_rank), maxi(r, 1), syn, g), Rules.spell_hit(float(d[1]), float(sd.per_rank), maxi(r, 1), syn, g)]
		var nxt := [Rules.spell_hit(float(d[0]), float(sd.per_rank), r + 1, syn, g), Rules.spell_hit(float(d[1]), float(sd.per_rank), r + 1, syn, g)]
		out.append(GameData.text("skills_now_next") % ["%.1f–%.1f" % now if r > 0 else "—", "%.1f–%.1f" % nxt])
	elif sd.has("dps") and sd.has("per_rank"):
		var now_d := Rules.spell_hit(float(sd.dps), float(sd.per_rank), maxi(r, 1), syn, g)
		var nxt_d := Rules.spell_hit(float(sd.dps), float(sd.per_rank), r + 1, syn, g)
		out.append(GameData.text("skills_now_next_s") % ["%.1f" % now_d if r > 0 else "—", "%.1f" % nxt_d])
	if id == "red_slush":
		out.append(GameData.text("skills_slow_next") % ["%d%%" % int(round(100.0 * LeechwrightSkills.slush_slow_at(maxi(r, 1)))) if r > 0 else "—",
			"%d%%" % int(round(100.0 * LeechwrightSkills.slush_slow_at(r + 1)))])
	elif id == "gorge":
		out.append(GameData.text("skills_gorge_next") % ["%d%%" % int(round(100.0 * LeechwrightSkills.gorge_bonus_at(maxi(r, 1)))) if r > 0 else "—",
			"%d%%" % int(round(100.0 * LeechwrightSkills.gorge_bonus_at(r + 1)))])
	return out

func _draw_prompt() -> void:
	var r := Rect2(TREES.position + Vector2(200, 220), Vector2(900, 200))
	UiSkin.draw_panel(self, r)
	UiSkin.draw_header(self, r.position + Vector2(32, 52), GameData.text("skills_assign_title") % GameData.skill_name(prompt), UiSkin.fs(24))
	var x := r.position.x + 32
	_t(Vector2(x, r.position.y + 96), GameData.text("skills_assign_press"), UiSkin.TEXT, 18)
	var gx := x
	for i in 6:
		gx += UiSkin.draw_glyph(self, Vector2(gx, r.position.y + 112), slot_glyph(i), 36.0) + 14
	var cancel_l := Bindings.label("ui_cancel", pad())
	_t(Vector2(x, r.end.y - 22), GameData.text("skills_assign_cancel") % cancel_l, UiSkin.DIM, 16)

func _draw_chooser(st: CharacterState) -> void:
	var r0 := chooser_row(0)
	var box := Rect2(r0.position - Vector2(8, 8), Vector2(r0.size.x + 16, chooser_options.size() * 40.0 * UiSkin.text_scale + 16))
	UiSkin.draw_panel(self, box, false)
	for j in chooser_options.size():
		var rr := chooser_row(j)
		var id := chooser_options[j]
		var t := GameData.skill_name(id) if id != "" else GameData.text("slots_empty")
		var on := st.slot_of(id) if id != "" else -1
		if on >= 0 and on != chooser:
			t += "   " + GameData.text("skills_now_on") % GameData.text(GameMenu.SLOT_NAMES[on])
		_t(rr.position + Vector2(10, rr.size.y * 0.7), t, UiSkin.HEAD if j == chooser_at else UiSkin.TEXT, 18, rr.size.x - 20)
		if j == chooser_at:
			UiSkin.draw_focus(self, rr)
