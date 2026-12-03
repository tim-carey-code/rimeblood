class_name CharacterView
extends CursorView
## The Character tab (UI_OVERHAUL_SPEC §5.3 and §8, slice S8), in the order the player decides with it: the header (class,
## level, XP, unspent points), 1 Survival (Life, Warmth, Defence and what it stops, block, the four resistances as
## bars with the 75% cap tick) in the biggest type, 2 Offence (one row per learned skill, the slotted ones first in slot
## order with their button, then the rest; then cast speed, run speed, life on hit, magic find, dim), 3 Attributes (base
## and gear, what a point gives, the + while points are unspent) and 4 Respec (where it is done; M5 adds Marks).
## The d-pad moves between attribute rows and through the offence rows (which scroll); LT / RT jump between those two
## columns, each remembering its row. A places a point; holding A repeats after 0.4 s and pauses at every 5 points until
## A is pressed again (D9: points are placed at once; respec is the undo). No spending hints (plan §3).

const HEADER := Rect2(0, 0, 1856, 90)
const SURVIVAL := Rect2(0, 110, 600, 620)
const OFFENCE := Rect2(624, 110, 640, 620)
const ATTRS := Rect2(1288, 110, 568, 400)
## Owner playtest 2026-11-30: the Respec text was hard to read (dim 14-15 px in a 140 px box). Body-size text in the body
## colour, in a taller box; Attributes gives up 60 px and the columns still end on one line.
const RESPEC := Rect2(1288, 530, 568, 200)
const STATS: Array[String] = ["strength", "agility", "vitality", "spirit"]
const HOLD_DELAY := 0.4
const HOLD_EVERY := 0.12
const HOLD_STEP := 5

var offence_scroll := 0.0
var _offence_h := 0.0
var _hold_t := 0.0
var _hold_count := 0
var _hold_key: Variant = null              ## the row the hold started on (the mouse may wander off it)
var _hold_paused := false
var placed_by_hold := 0
var respec_bottom := 0.0                  ## where the Respec text ended (tests: it stays in its box)                   ## points the last hold placed (tests)

func _ready() -> void:
	super._ready()
	zones = ["attr", "offence"]

func open() -> void:
	if cursor.is_empty():
		cursor = {"zone": "attr", "key": "vitality"}
	super.open()

# --- Layout --------------------------------------------------------------------------------------------

func attr_rect(i: int) -> Rect2:
	var h := (ATTRS.size.y - 70.0) / 4.0
	return Rect2(ATTRS.position + Vector2(16, 56 + i * h), Vector2(ATTRS.size.x - 32, h - 8))

## The learned skills in Offence's order: slotted ones in slot order, then the rest of the learned ones.
func offence_ids() -> Array[String]:
	var st := state()
	var out: Array[String] = []
	for id: String in st.slots:
		if id != "" and not out.has(id):
			out.append(id)
	for id: String in st.learned_actives():
		if not out.has(id):
			out.append(id)
	return out

func offence_row_h() -> float:
	return 30.0 + 26.0 * UiSkin.text_scale

func offence_rect(i: int) -> Rect2:
	var top := OFFENCE.position.y + 56.0 - offence_scroll
	return Rect2(OFFENCE.position.x + 16, top + i * offence_row_h(), OFFENCE.size.x - 32, offence_row_h() - 6)

func build_nodes() -> void:
	nodes = []
	for i in STATS.size():
		nodes.append({"zone": "attr", "key": STATS[i], "rect": attr_rect(i)})
	var ids := offence_ids()
	for i in ids.size():
		nodes.append({"zone": "offence", "key": ids[i], "rect": offence_rect(i)})

func cursor_moved() -> void:
	if cursor.get("zone") == "offence":
		var i := offence_ids().find(str(cursor.key))
		var view_top := OFFENCE.position.y + 56.0
		var view_bot := OFFENCE.end.y - 12.0
		var r := offence_rect(i)
		if r.position.y < view_top:
			offence_scroll -= view_top - r.position.y
		elif r.end.y > view_bot:
			offence_scroll += r.end.y - view_bot
		offence_scroll = clampf(offence_scroll, 0.0, max_offence_scroll())
		build_nodes()

func max_offence_scroll() -> float:
	return maxf(0.0, _offence_h - (OFFENCE.size.y - 68.0))

func scroll_by(dy: float) -> void:
	offence_scroll = clampf(offence_scroll + dy, 0.0, max_offence_scroll())
	build_nodes()

# --- Actions -------------------------------------------------------------------------------------------

func select() -> void:
	_hold_t = HOLD_DELAY
	_hold_key = cursor.get("key")
	_hold_count = 0
	_hold_paused = false
	placed_by_hold = 0
	_place()

func _place() -> bool:
	if cursor.get("zone") != "attr":
		return false
	if state().place_stat(str(cursor.key)):
		if world:
			world.ui_sound("ui_select")
		_hold_count += 1
		placed_by_hold += 1
		return true
	return false

## Hold A: after 0.4 s a point every 0.12 s, pausing at every 5 until A is pressed again; stops at 0 points.
func tick(delta: float) -> void:
	# M+KB pass (owner 2026-12-03): holding the left button on a + repeats too, while the pointer stays on that row.
	var down := Input.is_action_pressed("inv_select") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if cursor.get("zone") != "attr" or cursor.get("key") != _hold_key or not down or _hold_paused:
		return
	_hold_t -= delta
	if _hold_t > 0.0:
		return
	_hold_t = HOLD_EVERY
	if state().stat_points <= 0:
		return
	if _place() and _hold_count % HOLD_STEP == 0:
		_hold_paused = true

func hints() -> Array:
	var h: Array = []
	if cursor.get("zone") == "attr" and state().stat_points > 0:
		h.append(["inv_select", GameData.text("hint_add_point"), "LMB"])
		h.append(["inv_select", GameData.text("hint_hold_points"), "LMB"])
	h.append([["inv_prev_panel", "inv_next_panel"], GameData.text("hint_columns")])
	if max_offence_scroll() > 0.0:
		h.append([["menu_scroll_up", "menu_scroll_down"], GameData.text("hint_scroll"), "Wheel"])
	return h

# --- Drawing -------------------------------------------------------------------------------------------

func _t(p: Vector2, t: String, c := UiSkin.TEXT, size := 18, w := -1.0) -> void:
	draw_string(UiSkin.font(), p, t, HORIZONTAL_ALIGNMENT_LEFT, w, UiSkin.fs(size), c)

func _draw() -> void:
	if world == null:
		return
	var st := state()
	var p := world.player
	for r: Rect2 in [HEADER, SURVIVAL, OFFENCE, ATTRS, RESPEC]:
		UiSkin.draw_panel(self, r, true, r == SURVIVAL)
	_draw_header(st)
	_draw_survival(st, p)
	_draw_offence(st, p)
	_draw_attrs(st)
	_draw_respec(st)
	var cur := node(cursor)
	if not cur.is_empty():
		UiSkin.draw_focus(self, cur.rect)

func _draw_header(st: CharacterState) -> void:
	var x := HEADER.position.x + 28
	UiSkin.draw_header(self, Vector2(x, 54), "%s · %s" % [GameData.text("class_leechwright"), GameData.text("char_level") % st.level], UiSkin.fs(28))
	var bx := 640.0
	var need := Rules.xp_for_level(st.level + 1) - Rules.xp_for_level(st.level)
	var have := st.xp - Rules.xp_for_level(st.level)
	var bar := Rect2(bx, 30, 520, 18)
	draw_rect(bar, Color(0.02, 0.03, 0.035, 0.9))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(float(have) / maxf(1.0, need), 0.0, 1.0), bar.size.y)), UiSkin.COLD.darkened(0.2))
	draw_rect(bar, UiSkin.IRON, false, 1.0)
	_t(Vector2(bx, 76), GameData.text("char_xp") % [have, need], UiSkin.DIM, 16)
	if world.ticks_play_clock():
		_t(Vector2(1240, 52), GameData.text("char_play_time") % PlayLog.clock_text(st.play.play_s), UiSkin.DIM, 18)
	var pts := GameData.text("char_unspent") % st.stat_points
	var px := HEADER.end.x - 40 - UiSkin.text_width(pts, UiSkin.fs(20)) - 34
	if st.stat_points > 0:
		UiSkin.draw_notice_dot(self, Vector2(px, 44))
	_t(Vector2(px + 20, 52), pts, UiSkin.HEAD if st.stat_points > 0 else UiSkin.DIM, 20)

func _draw_survival(st: CharacterState, p: Player) -> void:
	var x := SURVIVAL.position.x + 28
	var y := SURVIVAL.position.y + 44
	UiSkin.draw_header(self, Vector2(x, y), GameData.text("char_survival"), UiSkin.fs(22))
	y += 18
	var rows := [
		[GameData.text("stat_life"), str(int(p.max_life())), ""],
		[GameData.text("resource_warmth"), str(int(p.max_warmth())), GameData.text("char_warmth_regen")],
		[GameData.text("stat_defence"), str(int(st.defence())), GameData.text("char_defence_stops") % [int(round(100.0 * Rules.defence_reduction(st.defence(), st.level))), st.level]],
		[GameData.text("cmp_stat_block"), "%d%%" % int(st.mod("block")), ""],
	]
	for r: Array in rows:
		y += 10 + 28 * UiSkin.text_scale
		_t(Vector2(x, y), r[0], UiSkin.DIM, 18)
		UiSkin.draw_header(self, Vector2(x + 200 * UiSkin.text_scale, y + 2), r[1], UiSkin.fs(28), UiSkin.HEAD)
		if r[2] != "":
			y += 20 * UiSkin.text_scale
			_t(Vector2(x, y), r[2], UiSkin.DIM, 15, SURVIVAL.size.x - 56)
	y += 22 + 22 * UiSkin.text_scale
	_t(Vector2(x, y), GameData.text("char_resists"), UiSkin.DIM, 18)
	var bw := SURVIVAL.size.x - 56 - 130 * UiSkin.text_scale
	for res: String in ["fire", "cold", "blood", "rot"]:
		y += 10 + 24 * UiSkin.text_scale
		var v := int(st.mod(res + "_resist") + st.mod("all_resist"))
		_t(Vector2(x, y), GameData.text("res_" + res), UiSkin.TEXT, 18)
		var bar := Rect2(x + 90 * UiSkin.text_scale, y - 14, bw, 14)
		draw_rect(bar, Color(0.02, 0.03, 0.035, 0.9))
		var shown := clampf(float(v), 0.0, 100.0) / 100.0
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * shown, bar.size.y)), UiSkin.COLD.darkened(0.25))
		var cap := bar.position.x + bar.size.x * Rules.RESIST_CAP
		draw_line(Vector2(cap, bar.position.y - 4), Vector2(cap, bar.end.y + 4), UiSkin.HEAD, 2.0)
		draw_rect(bar, UiSkin.IRON, false, 1.0)
		var vt := ("%d%%" % v) if v >= 0 else ("−%d%%" % absi(v))
		_t(Vector2(bar.end.x + 10, y), vt, UiSkin.HEAD if v >= 0 else UiSkin.RED.lightened(0.3), 20)
	_t(Vector2(x, y + 14 + 12 * UiSkin.text_scale), GameData.text("char_resist_cap") % int(Rules.RESIST_CAP * 100.0), UiSkin.DIM, 14, SURVIVAL.size.x - 56)

func _draw_offence(st: CharacterState, p: Player) -> void:
	var x := OFFENCE.position.x + 28
	UiSkin.draw_header(self, Vector2(x, OFFENCE.position.y + 44), GameData.text("char_offence"), UiSkin.fs(22))
	var ids := offence_ids()
	var view := Rect2(OFFENCE.position.x + 8, OFFENCE.position.y + 54, OFFENCE.size.x - 16, OFFENCE.size.y - 64)
	for i in ids.size():
		var r := offence_rect(i)
		if r.end.y < view.position.y or r.position.y > view.end.y:
			continue
		var slot := st.slots.find(ids[i])
		var tx := r.position.x + 8
		if slot >= 0:
			var g := Bindings.label(CharacterState.SLOT_ACTIONS[slot], pad())
			if g == "" and not pad():
				g = Bindings.label("move_click" if slot == 0 else CharacterState.SLOT_ACTIONS[slot], false)
			tx += UiSkin.draw_glyph(self, Vector2(tx, r.position.y + 4), g, 26.0) + 10
		_t(Vector2(tx, r.position.y + 20 * UiSkin.text_scale), GameData.skill_name(ids[i]), UiSkin.HEAD if slot >= 0 else UiSkin.TEXT, 20 if slot >= 0 else 18)
		_t(Vector2(r.position.x + 8, r.position.y + 20 * UiSkin.text_scale + 24 * UiSkin.text_scale), skill_line(ids[i], p), UiSkin.TEXT if slot >= 0 else UiSkin.DIM, 16, r.size.x - 12)
	var y := offence_rect(ids.size()).position.y + 12
	var extra := [
		GameData.text("char_cast_speed") % int(st.mod("cast_speed")), GameData.text("char_run_speed") % int(st.mod("run_speed")),
		GameData.text("char_life_on_hit") % int(st.mod("life_on_hit")), GameData.text("char_magic_find") % int(st.mod("magic_find")),
	]
	for e: String in extra:
		y += 24 * UiSkin.text_scale
		if y > view.position.y + 10 and y < view.end.y:
			_t(Vector2(x, y), e, UiSkin.DIM, 18)
	_offence_h = y + offence_scroll - (OFFENCE.position.y + 56.0) + 16
	if max_offence_scroll() > 0.0:
		var track := view.size.y - 8
		var h := maxf(30.0, track * view.size.y / _offence_h)
		var t := view.position.y + 4 + (track - h) * offence_scroll / max_offence_scroll()
		draw_rect(Rect2(OFFENCE.end.x - 12, view.position.y + 4, 3, track), Color(UiSkin.IRON, 0.6))
		draw_rect(Rect2(OFFENCE.end.x - 13, t, 5, h), UiSkin.DIM)

## One skill's numbers on the sheet (the same sums as the hero's own: LeechwrightSkills).
static func skill_line(id: String, p: Player) -> String:
	var st := p.state
	match id:
		"basic_attack":
			var w := st.weapon_damage()
			var enh := (st.weapon().enhanced_damage() / 100.0) if st.weapon() else 0.0
			return GameData.text("char_line_basic") % [Rules.attack_hit(w.x, st.stat("strength"), enh, st.mod("adds_fire_min"), 0.0, st.attack_gear()),
				Rules.attack_hit(w.y, st.stat("strength"), enh, st.mod("adds_fire_max"), 0.0, st.attack_gear())]
		"leech_bolt":
			var lb := p.skills.leech_bolt_sheet()
			return GameData.text("char_line_hit") % [lb[0], lb[1], GameData.text("res_blood"), lb[2]]
		"open_vein":
			var ov := p.skills.open_vein_sheet()
			return GameData.text("char_line_open_vein") % [ov[0], ov[1], int(ov[2]), ov[3]]
		"clot_shards":
			var cs := GameData.skill("clot_shards")
			var g := st.spell_gear("physical")
			return GameData.text("char_line_hit") % [Rules.spell_hit(float(cs.damage[0]), float(cs.per_rank), st.rank("clot_shards"), st.synergy("clot_shards"), g),
				Rules.spell_hit(float(cs.damage[1]), float(cs.per_rank), st.rank("clot_shards"), st.synergy("clot_shards"), g), GameData.text("char_physical"), 1.0 + g]
		"heartburst":
			var hb := GameData.skill("heartburst")
			return GameData.text("char_line_burst") % [p.skills.heartburst_hit(float(hb.damage[0])), p.skills.heartburst_hit(float(hb.damage[1]))]
		"spine_wall":
			var sw := GameData.skill("spine_wall")
			return GameData.text("char_line_wall") % [p.skills.spine_wall_length(), p.skills.spine_wall_hit(float(sw.damage[0])), p.skills.spine_wall_hit(float(sw.damage[1]))]
		"clot_shell":
			return GameData.text("char_line_shell") % int(p.skills.clot_shell_absorb())
		"red_thaw":
			return GameData.text("char_line_thaw") % int(round(100.0 * p.skills.red_thaw_share()))
		"red_slush":
			return GameData.text("char_line_slush") % [p.skills.red_slush_dps(), int(round(100.0 * p.skills.red_slush_slow())), p.skills.red_slush_time()]
		"gorge":
			return GameData.text("char_line_gorge") % int(round(100.0 * p.skills.gorge_bonus()))
		"raise_thrall", "raise_wailer":
			return GameData.text("char_line_minions") % [p.skills.minion_count(id), p.skills.minion_limit(id)]
	var s := GameData.skill(id)
	return GameData.text("char_line_cost") % int(s.get("cost", 0)) if s.has("cost") else ""

func _draw_attrs(st: CharacterState) -> void:
	UiSkin.draw_header(self, ATTRS.position + Vector2(28, 44), GameData.text("char_attributes"), UiSkin.fs(22))
	for i in STATS.size():
		var stat := STATS[i]
		var r := attr_rect(i)
		var bonus := st.stat(stat) - int(st.stats[stat])
		var y := r.position.y + 26 * UiSkin.text_scale
		_t(Vector2(r.position.x + 8, y), GameData.text("stat_" + stat), UiSkin.TEXT, 20)
		UiSkin.draw_header(self, Vector2(r.position.x + 190 * UiSkin.text_scale, y + 2), str(st.stat(stat)), UiSkin.fs(26), UiSkin.HEAD)
		if bonus > 0:
			_t(Vector2(r.position.x + 250 * UiSkin.text_scale, y), "(+%d)" % bonus, UiSkin.DIM, 18)
		_t(Vector2(r.position.x + 8, y + 24 * UiSkin.text_scale), GameData.text("char_per_point_" + stat), UiSkin.DIM, 15, r.size.x - 70)
		if st.stat_points > 0:
			var b := Rect2(Vector2(r.end.x - 52, r.position.y + (r.size.y - 40) * 0.5), Vector2(44, 40))
			UiSkin.draw_chip(self, b, "+", cursor.get("key") == stat, UiSkin.fs(24))

func _draw_respec(_st: CharacterState) -> void:
	UiSkin.draw_header(self, RESPEC.position + Vector2(28, 40), GameData.text("char_respec"), UiSkin.fs(20))
	var y := _wrap(RESPEC.position + Vector2(28, 56), GameData.text("char_respec_where") % Healer.RESPEC_FREE_UNTIL, 18, RESPEC.size.x - 56, UiSkin.TEXT)
	_wrap(Vector2(RESPEC.position.x + 28, y + 8), GameData.text("char_respec_m5"), 17, RESPEC.size.x - 56, UiSkin.TEXT)

## Wrapped text with its top at `p`; returns the y under it.
func _wrap(p: Vector2, t: String, size: int, w: float, c := UiSkin.DIM) -> float:
	var para := TextParagraph.new()
	para.width = w
	para.add_string(t, UiSkin.font(), UiSkin.fs(size))
	para.draw(get_canvas_item(), p, c)
	respec_bottom = maxf(respec_bottom, p.y + para.get_size().y)
	return p.y + para.get_size().y
