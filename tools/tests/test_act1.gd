extends "res://tools/tests/test_base_m4a.gd"
## M4f (QUESTS_PLAN §9, slice Q-4): Act 1's seven quests, from a new hero to Skarrow's Table, through the world's own
## hooks: the talk panel, the inventory's pot (open, stoke), Brannoc's shop (buy) and sockets (forge), a pick-up, the
## road's wrecked sledges, a waypoint touched, a town portal home, the mill (reach, the hound, the relight, Edda), the
## Barrow Door and the floors, the Kept Thane, the Gnawing Hall and Skarrow. Fights are not fought here (the fight tests do
## that): each foe falls at once, and the hero moves by travel and stairs. Every main step completes, in order, each
## quest pays once, and a new hero finds the start chest's kit on the road (the relief sledge's coals) and from Brannoc. Never saved. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_act1.tscn
## timeout: 300

var w: Overworld
var st: CharacterState
var tp: TalkPanel

func _init() -> void:
	watchdog_s = 290.0

func run() -> void:
	w = await make_world()
	st = w.player.state
	tp = w.talk
	w.player.god = true
	check(st.chest_opened and not w._places().any(func(p: Dictionary) -> bool: return p.kind == "chest"),
		"a new hero is not offered the start chest: the road and Brannoc give its kit")
	await _relief_sledge()
	await _quay_pot()
	await _tallow_then_soot()
	await _ice_keeps()
	await _sledge_north()
	await _kept_dead()
	await _skarrows_table()
	var done := QuestBook.ids().filter(func(q: String) -> bool: return w.quest_log.has("done:" + q))
	check(done.size() == 7 and QuestBook.active(st) == ["the_drag_marks"], "Q1-Q7 done, once each (%d); The Drag Marks (C1) running" % done.size())
	var doubles := false
	for q in QuestBook.ids():
		doubles = doubles or w.quest_log.count("done:" + q) > 1 or w.quest_log.count("start:" + q) > 1
	check(not doubles, "none started or finished twice")

## Talks to a town person through the panel and reads the quest conversation to its end.
func talk(who: String) -> void:
	var m := w.current.place(who.capitalize())
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, m.global_position + Vector3(0, 0, -1.5))))
	await frames(2)
	var u := w.nearest_use(w.player)
	check(u.get("kind", "") == who, "(setup) next to %s" % who)
	w.use(u)
	await frames(2)
	for i in 12:
		if tp.mode != "pages":
			break
		tp.next_page()
		await frames(1)
	tp.close()
	await frames(4)

func step(q: String) -> int:
	return QuestBook.step_index(st, q)

func take(kind: String, id: String) -> Item:
	for it: Item in st.backpack.items():
		if it.kind == kind and it.id == id:
			st.backpack.remove(it)
			return it
	return null

func _quay_pot() -> void:
	await talk("brannoc")
	check(step("the_quay_pot") == 1 and st.backpack.items().filter(func(it: Item) -> bool: return it.id == "amber_rough").size() == 3,
		"Q2 The Quay Pot: back from the road, Brannoc gives the pot's use and 3 Rough Amber")
	w.menu.open_inventory("pot")
	await frames(2)
	var view := w.menu.inventory
	check(step("the_quay_pot") == 2, "Q2: opening the pot")
	for i in 3:
		st.pot.add(take("cinder", "soot"))
	view.stoke()
	check(step("the_quay_pot") == 3 and st.recipes_known.has("kindle_up"), "Q2: 3 Soot stoked: Kindle Up (found by stoking)")
	var news := GameData.text("msg_quest_step") % [GameData.text("quest_the_quay_pot"), GameData.text("quest_the_quay_pot_bright")]
	check(w.menu.last_message == news or w.menu._queued.has(news), "Q2: the next step shows on the menu's own message line, over the pot (owner playtest)")
	var peat: Item = st.pot.items()[0]
	st.pot.remove(peat)
	st.backpack.add(peat)
	for i in 3:
		st.pot.add(take("gem", "amber_rough"))
	view.stoke()
	check(step("the_quay_pot") == 4, "Q2: 3 Rough Amber stoked: Brighten")
	var cut: Item = st.pot.items()[0]
	st.pot.remove(cut)
	st.backpack.add(cut)
	w.menu.close()
	await frames(2)
	await talk("brannoc")
	check(QuestBook.is_done(st, "the_quay_pot") and st.recipes_known.has("brighten"), "Q2 done: Kindle Up and Brighten known")

func _relief_sledge() -> void:
	await talk("tova")
	check(step("the_relief_sledge") == 1, "Q1 The Relief Sledge: Tova's job")
	st.find_waypoint("drift_road")
	await w.travel_to("drift_road")
	await frames(10)
	var z := w.current
	var sledge: Dictionary = {}
	for o: Dictionary in z.layout.obstacles:
		if str(o.model) == "sledge":
			sledge = o
			break
	var at := z.to_global(Vector3((sledge.at as Vector2).x, 0, (sledge.at as Vector2).y))
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, at + Vector3(2.5, 0, 0))))
	await frames(30)
	check(step("the_relief_sledge") == 2 and st.backpack.items().filter(func(it: Item) -> bool: return it.id == "soot").size() == 4
		and st.backpack.items().any(func(it: Item) -> bool: return it.id == "tallow"), "Q1: a wrecked sledge on Drift Road, and its coals (4 Soot, a Tallow)")
	w.touch_waypoint("drift_road")
	await frames(2)
	check(step("the_relief_sledge") == 3, "Q1: the Drift Road waypoint touched")
	var wpp := w.current.waypoint_point()
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, wpp + Vector3(4, 0, 0))))
	await frames(4)
	check(w.tracker.line == GameData.text("quest_the_relief_sledge_portal@waystone"), "Q1: standing by the waystone, the tracker says to use it (%s)" % w.tracker.line)
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, wpp + Vector3(0, 0, 40))))
	await frames(4)
	check(w.tracker.line == GameData.text("quest_the_relief_sledge_portal"), "Q1: away from it, the general way home (a waystone or a portal) (%s, %s)" % [w.tracker.line, w.by_found_waystone()])
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, at + Vector3(4, 0, 4))))
	await w.portal.open_here()
	await frames(4)
	check(w.current.zone_id == "saltwick" and step("the_relief_sledge") == 4, "Q1: a town portal home")
	var stat0 := st.stat_points
	await talk("tova")
	check(QuestBook.is_done(st, "the_relief_sledge") and st.stat_points == stat0 + 2, "Q1 done: 2 stat points")

func _tallow_then_soot() -> void:
	var gold_start := st.gold
	await talk("brannoc")
	var lancet: Item = null
	for it: Item in st.backpack.items():
		if it.id == "gutting_lancet" and it.sockets == 2:
			lancet = it
	check(step("tallow_then_soot") == 1 and lancet != null and st.gold == gold_start,
		"Q3 Tallow, Then Soot: Brannoc gives his 2-socket lancet at once")
	w.menu.open_inventory("pot")
	await frames(2)
	var view := w.menu.inventory
	# Owner 2026-12-03: the wrong order first (Soot, then Tallow) wastes nothing: Brannoc pulls the coals for a fee.
	view.held = take("cinder", "soot")
	view._insert(lancet)
	check(w.tracker.line == GameData.text("quest_tallow_then_soot_forge@wrong_order") and view.last_message == GameData.text("msg_wrong_order"),
		"Q3: Soot first: the tracker and the menu point to Brannoc, who pulls coals for a fee")
	view.held = take("cinder", "tallow")
	view._insert(lancet)
	check(lancet.forging == "" and lancet.empty_sockets() == 0 and step("tallow_then_soot") == 1, "Q3: Soot then Tallow banks nothing")
	w.menu.close()
	await frames(2)
	st.gold += 100
	var gold_before := st.gold
	await talk("brannoc")
	w.use(w.nearest_use(w.player))
	await frames(2)
	check(tp.is_open and tp.mode == "menu" and tp.options.has("pull"), "Q3: Brannoc's menu offers Pull coals")
	tp.choose(tp.options.find("pull"))
	check(tp.mode == "pull" and tp.pull_items == [lancet], "Q3: his list shows the lancet")
	tp.choose(0)
	check(lancet.socketed.is_empty() and st.gold == gold_before - Smith.fee(lancet) and tp.pull_line == "brannoc_pull_done"
		and st.backpack.items().any(func(it: Item) -> bool: return it.id == "tallow"),
		"Q3: he pulls both coals for %d gold, back in the pack" % Smith.fee(lancet))
	check(w.tracker.line == GameData.text("quest_tallow_then_soot_forge"), "Q3: the tracker asks for Tallow, then Soot again")
	tp.close()
	await frames(4)
	w.menu.open_inventory("pot")
	await frames(2)
	view = w.menu.inventory
	view.held = take("cinder", "tallow")
	view._insert(lancet)
	view.held = take("cinder", "soot")
	view._insert(lancet)
	check(lancet.forging == "banked_fire" and step("tallow_then_soot") == 2, "Q3: Tallow then Soot: Banked Fire")
	w.menu.close()
	await frames(2)
	await talk("brannoc")
	check(QuestBook.is_done(st, "tallow_then_soot"), "Q3 done with Brannoc")

func _ice_keeps() -> void:
	check(QuestBook.is_active(st, "what_the_ice_keeps") and step("what_the_ice_keeps") == 0 and QuestBook.npcs_waiting(st).has("hessa"),
		"Q4 What the Ice Keeps runs once the road is done: Hessa has the rune (owner: in person)")
	var block := Loot.make_frozen("lancet", 5, 0.0, "normal")
	var e := w.ground.drop(block, 0, w.player.global_position + Vector3(0.5, 0, 0), false, true)
	w.pick_up(e)
	await frames(2)
	check(step("what_the_ice_keeps") == 0, "Q4: a block found first waits for Hessa's talk")
	await talk("hessa")
	check(step("what_the_ice_keeps") == 2, "Q4: Hessa asks; the block in the pack counts")
	w.open_keeper("brannoc")
	await frames(2)
	var view := w.menu.inventory
	st.gold = 1000
	var tinder: Item = w.vendor.stock.items().filter(func(it: Item) -> bool: return it.kind == "tinder")[0]
	view.buy(tinder)
	check(step("what_the_ice_keeps") == 3, "Q4: Tinder bought")
	view.cycle_side(view.sides.find("pot") - view.sides.find(view.side))
	st.pot.clear()
	st.pot.add(take("frozen", block.id))
	st.pot.add(take("tinder", "tinder"))
	view.stoke()
	w.menu.close()
	await frames(2)
	check(step("what_the_ice_keeps") == 4 and st.recipes_known.has("thaw"), "Q4: thawed in the pot; back to Hessa")
	await talk("hessa")
	check(QuestBook.is_done(st, "what_the_ice_keeps"), "Q4 done with Hessa")

func _sledge_north() -> void:
	st.find_waypoint("frostgate_mill")
	await w.travel_to("frostgate_mill")
	await frames(10)
	check(step("the_sledge_going_north") == 1, "Q5 The Sledge Going North: reaching the mill starts it")
	if w.boss == null:
		w.spawn_boss(w.current)
	w.crowd.damage_enemy(w.boss, w.boss.max_health * 2.0, w.player)
	await frames(60)
	check(step("the_sledge_going_north") == 2, "Q5: the Sledge-Hound slain")
	check(w.relight_mill() and step("the_sledge_going_north") == 3, "Q5: the fire relit")
	await frames(4)
	await talk("edda")
	check(QuestBook.is_done(st, "the_sledge_going_north") and QuestBook.is_active(st, "the_kept_dead"), "Q5 done with Edda; Q6 The Kept Dead starts")

func _kept_dead() -> void:
	await w.use_stair(w.current.place("Barrow Door"))
	check(w.current.zone_id == "barrows_1" and step("the_kept_dead") == 1, "Q6: through the Barrow Door")
	await w.use_stair(w.current.place("Stair Down"))
	await w.use_stair(w.current.place("Stair Down"))
	check(w.current.zone_id == "barrows_3" and step("the_kept_dead") == 2, "Q6: the third floor")
	var thane: Enemy = null
	for m in w.current.spawn_markers():
		if m.get_meta("variant") == "unique":
			for e: Enemy in w.spawn_pack(w.current, m):
				if str(e.get_meta("title", "")) == "unique_barrows_3_0":
					thane = e
	check(thane != null and thane.display_name == "The Kept Thane", "(setup) the Kept Thane stands on the third floor")
	var xp0 := st.xp
	w.crowd.damage_enemy(thane, thane.max_health * 3.0, w.player)
	await frames(10)
	check(QuestBook.is_done(st, "the_kept_dead") and st.xp >= xp0 + 200 and QuestBook.is_active(st, "skarrows_table"), "Q6 done: 200 XP; Q7 Skarrow's Table starts")

func _skarrows_table() -> void:
	await w.use_stair(w.current.place("Hall Door"))
	check(w.current.zone_id == "gnawing_hall" and step("skarrows_table") == 1, "Q7: into the Gnawing Hall")
	if w.boss == null:
		w.spawn_boss(w.current)
	w.crowd.damage_enemy(w.boss, w.boss.max_health * 2.0, w.player)
	await frames(60)
	check(st.quests.get("skarrow_slain", false) and step("skarrows_table") == 2, "Q7: Skarrow slain")
	await w.travel_to("saltwick")
	await frames(10)
	var sk0 := st.skill_points
	await talk("tova")
	check(QuestBook.is_done(st, "skarrows_table") and st.skill_points == sk0 + 1, "Q7 done with Tova: 1 skill point")
