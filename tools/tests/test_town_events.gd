extends "res://tools/tests/test_base_m4a.gd"
## M4a: Saltwick Hold's people and the two events (GAME_PLAN.md §6 "Vendors, gambling", §4.1 respec, §8 events).
## - Brannoc, Tova and Old Hessa stand in the market, reachable; A next to each opens their panel.
## - Tova heals for free, sells draughts and gives a free respec until level 15.
## - Old Hessa gambles: Magic 88% / Rare 11.5% / Set 0.3% / Unique 0.2% (a seeded sample), item level = your level
##   -4 to +3, price 300 + 150 x level (x1.5 for jewellery: 1,800 at level 10, 2,700 for a ring).
## - Keep the Cairn Lit: hold the fire for 60 s against waves; leave it and it fails. Free the Frozen: thaw three
##   villagers while Rime-Callers re-seal them (World events, 2026-12-03: the cairn starts when you walk in; the
##   villagers thaw by a channel and walk off; a re-seal is a beam you break by hitting the caster; each leaves a
##   chest, once per area reset).
## Writes nothing. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_town_events.tscn
## timeout: 300

func _init() -> void:
	watchdog_s = 290.0

func run() -> void:
	_gamble_rules()
	var w := await make_world()
	await _people(w)
	await _cairn(w)
	await _frozen(w)

func _gamble_rules() -> void:
	check(Gambler.gamble_price("hatchet", 10) == 1800 and Gambler.gamble_price("ring", 10) == 2700 and Gambler.gamble_price("amulet", 10) == 2700,
		"Hessa's prices: 300 + 150 x level (1,800 at level 10), x1.5 for jewellery (2,700 for a ring)")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var n := 200000
	var counts := {"magic": 0, "rare": 0, "set": 0, "unique": 0}
	for i in n:
		counts[Gambler.roll_quality(rng)] += 1
	var ok := true
	var lines: Array[String] = []
	for row: Array in Gambler.ODDS:
		var p: float = row[1]
		var se := sqrt(p * (1.0 - p) / n)
		var got := float(counts[row[0]]) / n
		ok = ok and absf(got - p) <= 4.0 * se
		lines.append("%s %.3f%%" % [row[0], got * 100.0])
	check(ok, "gamble quality over 200,000 seeded rolls within 4 standard errors of 88 / 11.5 / 0.3 / 0.2%% (%s)" % ", ".join(lines))
	var lv_ok := true
	var seen := {}
	for i in 2000:
		var it := Gambler.roll("gutting_lancet", 10, rng)
		lv_ok = lv_ok and it.ilvl >= 6 and it.ilvl <= 13 and it.quality in ["magic", "rare", "set", "unique"]
		seen[it.ilvl] = true
	check(lv_ok and seen.has(6) and seen.has(13), "a gamble's item level is your level -4 to +3 (6-13 at level 10), never Plain")

func _people(w: Overworld) -> void:
	var st := w.player.state
	for kind: String in ["brannoc", "tova", "hessa", "stash", "fire"]:
		var m := w.current.place(kind.capitalize())
		check(m != null and reachable(w, w.current.start_point(), m.global_position + (Vector3(0, 0, 2.2) if kind == "fire" else Vector3.ZERO)), "%s stands in Saltwick Hold, reachable" % kind)
	# Tova. A new hero's first talk with her is The Relief Sledge's; step past it to reach her menu.
	w.quest_event("talk", ["tova"])
	w.player.life = 10.0
	w.put_hero(w.current.place("Tova").global_position + Vector3(0, 0, -1.5))
	await frames(2)
	var u := w.nearest_use(w.player)
	check(u.get("kind", "") == "tova", "A next to Tova talks to her")
	w.use(u)
	await frames(2)
	check(w.talk.is_open and w.talk.mode == "menu" and w.talk.options.has("service"), "M4f: talking opens her talk panel (her greeting and Talk, Rest and trade, Leave)")
	w.talk.choose(w.talk.options.find("service"))
	await frames(2)
	check(is_equal_approx(w.player.life, w.player.max_life()) and w.menu.is_open() and w.menu.inventory.side == "shop" and w.shop_vendor() == w.healer,
		"Tova heals you for free and opens her stock")
	st.gold = 1000
	st.belt = ["", "", "", ""]
	var draught: Item = w.healer.stock.items()[0]
	var price := w.healer.buy_price(draught, st.level)
	check(w.healer.buy(draught, st) == "" and st.belt[0] == "blood" and st.gold == 1000 - price and w.healer.stock.has(draught),
		"a draught bought from her goes into the belt; her stock never runs out")
	w.menu.close()
	st.level = 8
	st.stats.vitality = Rules.BASE_STATS.vitality + 10
	st.ranks = {"leech_bolt": 3, "clot_shards": 2}
	var pts0 := st.stat_points
	var sk0 := st.skill_points
	check(w.respec() == "" and st.stats.vitality == Rules.BASE_STATS.vitality and st.stat_points == pts0 + 10 and st.skill_points == sk0 + 5 and st.ranks.is_empty() and st.rank("leech_bolt") == 1,
		"Tova's respec hands back every placed point (the free Leech Bolt rank stays)")
	st.level = 15
	check(w.respec() != "", "and is free only below level 15 (§4.1)")
	st.level = 10
	# Hessa.
	w.put_hero(w.current.place("Hessa").global_position + Vector3(0, 0, -1.5))
	await frames(2)
	u = w.nearest_use(w.player)
	w.use(u)
	await frames(2)
	w.talk.choose(w.talk.options.find("service"))
	await frames(2)
	check(u.get("kind", "") == "hessa" and w.shop_vendor() == w.gambler and w.gambler.stock.count() == Item.items_db().bases.size(),
		"A next to Old Hessa opens her ice: one block for each base")
	st.gold = 5000
	st.backpack.clear()
	var block: Item = w.gambler.stock.items()[0]
	var cost := w.gambler.buy_price(block, st.level)
	check(w.gambler.buy(block, st) == "" and st.gold == 5000 - cost and st.backpack.count() == 1 and (st.backpack.items()[0] as Item).id == block.id and (st.backpack.items()[0] as Item).quality != "plain",
		"a gamble costs %d at level 10 and gives an unknown %s, rolled then (%s)" % [cost, block.id, (st.backpack.items()[0] as Item).quality])
	w.menu.close()
	await frames(2)

## M4e (roadmap M4E plan §3.2): the cairn stands off the road on Cairn Head, a dead end over the sea: its clearing (the
## event's hold radius) is all walkable ground, the sea's drop lies just beyond it on the left, and it is reachable.
func _headland(w: Overworld, at: Vector3) -> void:
	var S := preload("res://scripts/world/zones/zone_shape.gd")
	var lay := w.current.layout
	var p := Vector2(at.x, at.z)
	var off_road := S.line_distance(p, [lay.centre])
	var hold := float(GameData.world().events.keep_the_cairn_lit.radius)
	var ground := true
	for k in 12:
		ground = ground and lay.on_ground(p + Vector2.from_angle(TAU * k / 12.0) * (hold - 2.0))
	var sea := INF
	for d: PackedVector2Array in lay.drop_polys():
		sea = minf(sea, S.edge_distance(p, d))
	var spur: Array = lay.paths.filter(func(q: Dictionary) -> bool: return q.id == "cairn_head")
	check(off_road >= 25.0 and not spur.is_empty() and p.distance_to(Vector2(spur[0].centre[-1][0], spur[0].centre[-1][1])) < 10.0,
		"the cairn stands at the end of the Cairn Head spur, %.0f m off the main road" % off_road)
	check(ground and sea < hold + 8.0 and p.x < S.at_distance(lay.centre, S.distance_along(lay.centre, p))[0].x,
		"its clearing (%.0f m round, the hold radius) is all ground, on a headland with the sea's drop %.1f m away on the left" % [hold, sea])
	check(reachable(w, w.current.start_point(), at + Vector3(2.5, 0, 0)), "and it is reachable from the waypoint")

func _cairn(w: Overworld) -> void:
	w.player.state.find_waypoint("drift_road")
	await w.travel_to("drift_road")
	w.player.god = true
	var at := w.current.place("Event").global_position
	_headland(w, at)
	# World events (2026-12-03): the cairn starts when you walk into its circle; the tracker says what to do.
	w.put_hero(at + Vector3(0, 0, -30))
	await frames(3)
	check(w.events.running == "" and w.events.usables("drift_road").is_empty(), "outside its circle the cairn waits (no start stone to use: it starts by walking in)")
	w.put_hero(at + Vector3(2.5, 0, 0))
	await frames(3)
	check(w.events.running == "drift_road", "walking into the cairn's circle starts Keep the Cairn Lit")
	var o := w.events.objectives("drift_road")
	check(o.get("state", "") == "running" and str(o.lines[0]) == GameData.text("event_obj_defend") and float(o.timer) > 55.0 and float(o.bar) >= 0.0
		and str((o.bonus as Dictionary).get("state", "")) == "open" and w.events.banner.get("kind", "") == "start",
		"the tracker shows the objective, a timer (%.0f s), a bar and the open bonus (%s); a start banner" % [float(o.get("timer", -1)), str(o.get("bonus", {}))])
	var spawned := 0
	var xp0 := w.player.state.xp
	var lvl0 := w.player.state.level
	for i in 64 * 60:
		await frames(1)
		spawned = maxi(spawned, w.crowd.enemies.filter(func(e: Enemy) -> bool: return e.get_meta("event", "") == "drift_road").size())
		if w.events.running == "":
			break
	check(w.events.status("drift_road") == "done" and spawned >= 5, "holding the fire for 60 s while waves come (%d at once) completes it" % spawned)
	check(w.player.state.xp > xp0 or w.player.state.level > lvl0, "it pays XP")
	var chest := w.current.place("Cache_event_keep_the_cairn_lit")
	check(chest != null and w.events.objectives("drift_road").get("state", "") == "done" and w.events.banner.get("kind", "") in ["done", "bonus"],
		"its reward is a chest, and the tracker and banner say it is complete")
	check(not w.events.can_start("drift_road"), "it runs once until the area resets")
	w.reset_area()
	check(w.events.can_start("drift_road"), "after a reset (resting at the town fire) it can be run again")
	# Leaving the cairn fails it, and says why.
	await frames(3)
	check(w.events.running == "drift_road", "standing in its circle after the reset starts it again")
	w.put_hero(at + Vector3(0, 0, -30))
	var warned := false
	for i in 8 * 60:
		await frames(1)
		if str(w.events.objectives("drift_road").get("warn", "")) != "":
			warned = true
		if w.events.running == "":
			break
	check(w.events.status("drift_road") == "failed" and warned and w.events.last.get("reason", "") == "event_fail_away"
		and w.events.objectives("drift_road").get("state", "") == "failed",
		"walking away from the cairn warns, then after 6 s it goes out: failed, \"%s\"" % GameData.text(str(w.events.last.get("reason", ""))))
	await frames(3)
	check(w.events.running == "", "a failed event does not start again until you walk back in")
	w.put_hero(at + Vector3(2.5, 0, 0))
	await frames(3)
	check(w.events.running == "drift_road", "walking back in starts it again")
	w.put_hero(at + Vector3(0, 0, -30))
	for i in 8 * 60:
		await frames(1)
		if w.events.running == "":
			break
	w.crowd.clear_hostiles()
	w.player.god = false

## M4e (roadmap M4E plan §3.3): Free the Frozen stands in the Hollow Pine's clearing, off the main road at the far end of
## its loop, on the lip of the Blackwater Ravine; the villagers' ground is walkable and every villager reachable.
func _hollow_pine(w: Overworld, at: Vector3) -> void:
	var S := preload("res://scripts/world/zones/zone_shape.gd")
	var lay := w.current.layout
	var p := Vector2(at.x, at.z)
	var loop: Array = lay.paths.filter(func(q: Dictionary) -> bool: return q.id == "hollow_pine")
	var ravine := INF
	for d: Dictionary in lay.drops:
		if str(d.kind) == "ravine":
			ravine = minf(ravine, S.edge_distance(p, d.poly))
	var ground := true
	for k in 12:
		ground = ground and lay.on_ground(p + Vector2.from_angle(TAU * k / 12.0) * 6.0)
	check(not loop.is_empty() and S.line_distance(p, [loop[0].centre]) < 6.0 and S.line_distance(p, [lay.centre]) >= 30.0,
		"Free the Frozen stands on the Hollow Pine loop, %.0f m off the main road" % S.line_distance(p, [lay.centre]))
	check(ground and ravine < 20.0 and reachable(w, w.current.start_point(), at), "its clearing is walkable, the ravine's lip %.1f m away, and it is reachable" % ravine)

func _frozen(w: Overworld) -> void:
	w.player.state.find_waypoint("blackpine")
	await w.travel_to("blackpine")
	w.player.god = true
	var z := w.current
	var at := z.place("Event").global_position
	_hollow_pine(w, at)
	w.put_hero(at)
	await frames(2)
	check(z.dressing.event_nodes.size() == 3, "Free the Frozen: three villagers stand frozen in ice")
	var starts := w.events.usables("blackpine").filter(func(u: Dictionary) -> bool: return u.kind == "event")
	check(starts.size() == 1 and str(w.events.objectives("blackpine").get("state", "")) == "near", "near it, the tracker shows the event's card and the start stone is a thing to use")
	w.use(starts[0])
	await frames(2)
	var callers := w.crowd.enemies.filter(func(e: Enemy) -> bool: return e.def.id == &"rime_caller" and e.get_meta("event", "") == "blackpine")
	check(w.events.running == "blackpine" and callers.size() == 3, "starting it wakes 3 Rime-Callers")
	# Thaw one with a channel: it walks off (freed "flee").
	var v0: Node3D = z.dressing.event_nodes[0]
	w.put_hero(v0.global_position + Vector3(1.2, 0, 0))
	await frames(2)
	var u := w.nearest_use(w.player)
	check(u.get("kind", "") == "event_use" and int(u.get("i", -1)) == 0, "next to a villager the thing to use is its ice (Thaw)")
	w.use(u)
	for i in 150:
		await frames(1)
		if w.events.freed_count() == 1:
			break
	check(w.events.freed_count() == 1 and not (v0.get_node("Ice") as Node3D).visible and w.events.leaving_count() == 1 and w.crowd.thrall_count() == 0,
		"a 2 s channel frees a villager, who walks off (not a Thrall)")
	# Moving stops a channel; the thaw drains slowly instead of resetting.
	var v1: Node3D = z.dressing.event_nodes[1]
	w.put_hero(v1.global_position + Vector3(1.2, 0, 0))
	await frames(2)
	w.use(w.nearest_use(w.player))
	for i in 50:
		await frames(1)
	var share := w.events.thaw_share(1)
	w.put_hero(v1.global_position + Vector3(2.0, 0, 0))
	await frames(2)
	check(w.events.channel().is_empty() and share > 0.3 and w.events.thaw_share(1) > 0.0 and w.events.thaw_share(1) < share,
		"moving stops the thaw; it drains slowly (%.2f -> %.2f), not to zero" % [share, w.events.thaw_share(1)])
	# A re-seal: a beam from a Rime-Caller; hitting the caller breaks it.
	w.events._progress[1] = 1.9
	w.events._undo_t = 0.0
	await frames(2)
	var rs := w.events.reseal()
	check(not rs.is_empty() and int(rs.i) == 1 and w.events.markers.beam_shown() and str(w.events.objectives("blackpine").warn) != "",
		"a Rime-Caller starts a re-seal at the half-thawed ice: a beam shows and the tracker warns")
	w.crowd.damage_enemy(rs.caller, 1.0, w.player)
	await frames(2)
	check(w.events.reseal().is_empty() and w.events.reseals_broken == 1 and w.events.bonus_state("blackpine") == "open", "hitting the caster breaks the re-seal; the bonus is still open")
	w.events._progress[1] = 1.9
	w.events._undo_t = 0.0
	for i in 3 * 60:
		await frames(1)
		if w.events.reseals > 0:
			break
	check(w.events.reseals == 1 and w.events.thaw_share(1) == 0.0 and w.events.bonus_state("blackpine") == "lost", "a re-seal that lands undoes the thaw, and the bonus is lost")
	# Kill the callers, free the rest.
	for e in w.crowd.enemies.duplicate():
		if e.get_meta("event", "") == "blackpine":
			w.crowd.damage_enemy(e, 99999.0, w.player)
	for k in [1, 2]:
		var v: Node3D = z.dressing.event_nodes[k]
		w.put_hero(v.global_position + Vector3(1.2, 0, 0))
		await frames(2)
		for i in 400:
			if w.events.running == "" or not w.events.sealed(k):
				break
			if w.events.channel().is_empty():      # a shove from the fight can stop the channel: use it again
				w.put_hero(v.global_position + Vector3(1.2, 0, 0))
				w.use(w.nearest_use(w.player))
			await frames(1)
	check(w.events.status("blackpine") == "done" and z.place("Cache_event_free_the_frozen") != null and not w.events.last.get("bonus", true),
		"with all three free, the event is done: a chest (no bonus: one was re-sealed) (%s, freed %d)" % [w.events.status("blackpine"), w.events.freed_count()])
	w.player.god = false
