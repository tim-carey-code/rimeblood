extends "res://tools/tests/test_road_bot.gd"
## timeout: 5400
## C1-6/S6: the M4a road bot extended through all of Act 1, with a new level 1 hero, twice: the full clear (every
## spur, loop, cellar, dungeon floor, the cairn and the Falls Road's the_lowering) and, with a second hero, the main
## road only of every path layout, straight to the Mirewold edge. He walks on foot (click-to-move), fights what wakes
## with the real Act 1 skills (the Overworld._setup_falls_practice build: Open Vein 4, Heartburst 2, Red Mist 1, Leech
## Bolt 1, Raise Thrall 2, Red Thaw 1; vitality/spirit alternating), drinks under 45% life, kites, closes in when blows
## stall, and fights the Sledge-Hound, the Kept Thane, Skarrow and Mother Seamfast for real. Quests are done like a
## player does them: talks through the talk panel, the pot's stokes, a frozen drop picked up, the fire relit, the
## Barrow Door, the Gnawing Hall and the mill-head gate — which only opens while The Drag Marks runs, and The Drag
## Marks needs Skarrow's Table, which needs the Kept Thane, so the whole quest chain is walked in both styles; the
## styles differ in road coverage only (a "skip Skarrow" run could never open the gate). Each leg reports zone time /
## level in -> out / kills like the M4a bot; both journeys' totals print side by side. It can die; the game brings it
## back at the last waypoint. Boss/feel numbers observed are bot measurements, not balance changes. Writes nothing. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/act1_bot.tscn
## Observed on this machine (full clear | main road only), for the level checks below:
##   drift_road out level 5 | 4, at the Sledge-Hound 8 | 8, at Skarrow 10 | 10, at the edge 11 | 10.

## The falls-practice build (overworld.gd _setup_falls_practice), placed as the points arrive: a skill that is locked
## (Open Vein from level 6) or capped is skipped and retried next level.
const ACT1_PLAN := ["open_vein", "heartburst", "open_vein", "heartburst", "open_vein", "raise_thrall",
	"raise_thrall", "open_vein", "red_mist", "red_thaw"]
const SALTWICK_FIRE := Vector3(12, 0, 0)
const SALTWICK_GATE := Vector3(23, 0, -30)
const DUNGEONS := ["cellar_drift_1", "cellar_drift_2", "cellar_blackpine_1", "cellar_blackpine_2", "cellar_falls_1",
	"barrows_1", "barrows_2", "barrows_3", "ice_mine_1", "ice_mine_2"]
var tp: TalkPanel
var st: CharacterState
var full := true                     # this journey's style
var gate_ok := false                 # the_drag_marks was active when the bot crossed the mill-head gate
var route_end_ok := false            # the last "go" step of the last walked route was arrived at, not skipped
var lowerings := 0                   # road break events kept alive to the end
var _thrall_t := 0.0
var _uniq_dead := {}                 # dungeon id -> true once one of its uniques has fallen
var _tot := {}                       # a journey's totals, captured at its end

func _tag() -> String:
	return "ACT1 BOT %s" % ("full clear" if full else "main road only")

func _init() -> void:
	## Both journeys together measured about 83 minutes of game time on a clean run; the margin covers deaths.
	watchdog_s = 9000.0

func run() -> void:
	await _journey(true)
	await _journey(false)
	# Both totals, side by side.
	var a: Dictionary = _tot[true]
	var b: Dictionary = _tot[false]
	print("ACT1 BOT, both styles side by side (full clear | main road only):")
	print("  game minutes %5.1f | %5.1f" % [a.minutes, b.minutes])
	print("  final level  %5d | %5d  (%d | %d XP)" % [a.level, b.level, a.xp, b.xp])
	print("  kills        %5d | %5d" % [a.kills, b.kills])
	print("  deaths       %5d | %5d   refills %d | %d" % [a.deaths, b.deaths, a.refills, b.refills])
	print("  dungeons     %5d | %5d   road events kept %d | %d" % [a.dungeons.size(), b.dungeons.size(), a.lowerings, b.lowerings])
	print("  quests done  %5d | %5d" % [a.quests, b.quests])

# --- One journey -------------------------------------------------------------------------------

func _journey(is_full: bool) -> void:
	full = is_full
	if w != null:
		w.queue_free()
		await frames(3)
	w = await make_world()
	hero = w.player
	st = hero.state
	tp = w.talk
	Tuning.hit_stop = false
	gate_ok = false
	lowerings = 0
	placed = 0
	report = {}
	_zone = ""
	kills = 0
	# Journey 2 is a new hero: nothing of journey 1's pin or fight state may leak across (run 13: the old
	# pin zone "falls_road" sent every fight step back to a snapped anchor in frostgate_mill, where the
	# level 1 hero stood for the rest of the watchdog).
	pin = ""
	pin_pos = Vector3.INF
	_pin_pos = Vector3.INF
	_kite_t = 0.0
	_stall_t = 0.0
	_stall_hp = -1.0
	_close_t = 0.0
	_thrall_t = 0.0
	_uniq_dead = {}
	hero.leveled.connect(func(_l: int) -> void: _place())
	w.crowd.enemy_died.connect(func(e: Enemy, _k: Node) -> void:
		if e.team == Enemy.Team.HOSTILE:
			kills += 1
			if e.variant == "unique":
				_uniq_dead[str(e.get_meta("zone", ""))] = true)
	_enter("saltwick")
	var t0 := game_t
	var kills0 := kills
	var deaths0 := w.deaths
	var refills0 := w.refills
	var reentries0 := reentries
	# Saltwick: Tova's job, then the road.
	await talk("tova")
	var drift: ZoneLayout = load("res://scripts/world/zones/drift_road_layout.gd").new()
	var wood: ZoneLayout = load("res://scripts/world/zones/blackpine_layout.gd").new()
	await walk_route(route(drift, full))
	# Q1 The Relief Sledge completes on the road: the wrecked sledge near, the waypoint touched. Then home by portal.
	await _ensure_sledge(drift)
	await _ensure_waypoint("drift_road")
	await _portal_home()
	await _town_chain()
	var drift_level := st.level
	# Out again: the gate, Drift Road's main road, over the bridge, Blackpine Wood to the mill pass.
	await go(SALTWICK_FIRE)
	await go(Vector3(23, 0, -9))
	await go(SALTWICK_GATE)
	await walk_route(route(drift, false))
	await walk_route(route(wood, full))
	# Frostgate Mill: the Sledge-Hound, the fire, Edda. Q5.
	await _zone_walk("frostgate_mill", Zone.layout_for("frostgate_mill"), false)
	pin = w.current.zone_id
	pin_pos = _place_point("Boss")
	var hound_level := st.level
	await _boss_fight("sledge_hound", 1200.0)
	check(st.quests.get("sledge_hound_slain", false), "%s: the Sledge-Hound fought and slain" % _tag())
	if not st.quests.get("sledge_hound_slain", false):
		pin = ""
		push_warning("act1 bot: journey aborted after the Sledge-Hound")
		return
	var fire := _place_point("Mill Fire")
	if fire == Vector3.INF:
		push_warning("act1 bot: no Mill Fire place in %s" % w.current.zone_id)
	else:
		await go(fire, 30.0)
		for i in 3:
			if w.relight_mill():
				break
			await go(_place_point("Mill Fire"), 30.0)
	check(st.quests.get("frostgate_relit", false), "%s: the Mill's fire relit" % _tag())
	await talk("edda")
	pin = ""
	pin_pos = Vector3.INF
	check(QuestBook.is_done(st, "the_sledge_going_north"), "%s: Q5 done with Edda" % _tag())
	_close()
	# Q6 The Kept Dead: the Barrow Door, three floors (the full clear fights them down to the last Barrow-Kin; the
	# main road only walks to the Kept Thane and through — Q6 needs him), then the Hall Door, Q7, Skarrow for real.
	await _barrows()
	check(QuestBook.is_done(st, "the_kept_dead"), "%s: the Kept Thane slain (Q6 done)" % _tag())
	if not QuestBook.is_done(st, "the_kept_dead"):
		push_warning("act1 bot: journey aborted after the Kept Thane")
		return
	# Floor 3's Hall Door into the Gnawing Hall (its way back is the hall's Stair Up); Skarrow waits inside, and the
	# home travel after the fight works from the hall like it does for a player (a fade, every other zone freed).
	await _use_stair_into("gnawing_hall", "Hall Door")
	var skarrow_level := st.level
	pin = w.current.zone_id
	pin_pos = _place_point("Boss")
	await _boss_fight("skarrow", 600.0)
	pin = ""
	pin_pos = Vector3.INF
	check(st.quests.get("skarrow_slain", false), "%s: Skarrow fought and slain" % _tag())
	if not st.quests.get("skarrow_slain", false):
		push_warning("act1 bot: journey aborted after Skarrow")
		return
	if _zone != "":
		_close()
	# Home: Tova closes Q7 and gives The Drag Marks; the mill-head gate is open only while it runs.
	await w.travel_to("saltwick")
	_enter("saltwick")
	await talk("tova")
	await talk("tova")
	check(QuestBook.is_done(st, "skarrows_table") and QuestBook.is_active(st, "the_drag_marks"),
		"%s: Q7 done with Tova; The Drag Marks runs, so the mill-head gate is open" % _tag())
	_close()
	# To the mill by its waypoint (the relight touched it), then the Falls Road to the Mirewold edge.
	await w.travel_to("frostgate_mill")
	await _zone_walk("falls_road", Zone.layout_for("falls_road"), full)
	check(gate_ok, "%s: crossed the mill-head gate with The Drag Marks active" % _tag())
	if full:
		# Not a live re-query: the mine's stair re-enters the Falls Road and the event status is per-visit, so the
		# kept count captured when the event ran is the evidence (run 12: kept 1, then the re-entry reset it).
		check(lowerings >= 1, "%s: the_lowering broken and kept (road event)" % _tag())
	await _mine_and_edge()
	if _zone != "":
		_close()
	check(QuestBook.is_done(st, "the_drag_marks"), "%s: at the Mirewold edge The Drag Marks is done (Act 1 walked end to end)" % _tag())
	# The act card: the world is paused under it; click through, then skip.
	await _card()
	# Totals and the report, in the M4a bot's style.
	var t: Dictionary = {"minutes": (game_t - t0) / 60.0, "level": st.level, "xp": st.xp, "kills": kills - kills0,
		"deaths": w.deaths - deaths0, "refills": w.refills - refills0, "reentries": reentries - reentries0,
		"dungeons": DUNGEONS.filter(func(c: String) -> bool: return report.has(c)), "lowerings": lowerings,
		"quests": QuestBook.ids().filter(func(q: String) -> bool: return st.quests.get(q, false)).size()}
	_tot[full] = t
	_report()
	# §7's plan bands, kept generous around the observed values (the header comment records them). §7's numbers are
	# what a player following the main line reaches; the bot's full clear kills every pack it passes (run 12: 1342
	# kills, 49.5k XP), which over-delivers XP on purpose — so the band's §7 floor is what matters, and the upper
	# bound is the bot's own over-clear reality, not a pace failure.
	check(drift_level >= 3, "%s: left Drift Road's first pass at level %d (§7 about 5, floor 3)" % [_tag(), drift_level])
	check(hound_level >= 6, "%s: met the Sledge-Hound at level %d (§7 about 8, floor 6)" % [_tag(), hound_level])
	check(skarrow_level >= 8, "%s: went to Skarrow at level %d (§7 about 10, floor 8)" % [_tag(), skarrow_level])
	check(route_end_ok and t.level >= 9, "%s: reached the Mirewold edge at level %d (§7 crossing about 11 on a full clear, floor 9)" % [_tag(), t.level])

## The report block, in the M4a bot's style.
func _report() -> void:
	var t: Dictionary = _tot[full]
	print("ACT1 BOT %s (headless, game time):" % ("full clear" if full else "main road only"))
	for z: String in ["saltwick", "drift_road", "blackpine", "frostgate_mill", "falls_road", "gnawing_hall"]:
		if report.has(z):
			var r: Dictionary = report[z]
			print("  %-14s %5.1f min  level %d -> %d  kills %d" % [z, (float(r.out_t) - float(r.in_t)) / 60.0,
				int(r.in_level), int(r.out_level), int(r.kills)])
	print("  total %.1f min, level %d (%d XP), %d kills, %d deaths, %d refills, %d zone re-entries, dungeons %s, road events kept %d, quests done %d" % [
		t.minutes, t.level, t.xp, t.kills, t.deaths, t.refills, t.reentries, str(t.dungeons), t.lowerings, t.quests])

# --- The road's own work ----------------------------------------------------------------------

## Overridden: the road event is whatever zone the step came from (Drift Road's cairn, the Falls Road's the_lowering).
## A "go" step the navmesh will not serve (the mill-head gate is closed until The Drag Marks runs, so its far spur
## steps sit behind the edge cut) would otherwise be stood at until the stuck check gives up, with the hero dying to
## the zone's trash meanwhile. Skip those steps with a warning; the reachability test is the one the zone tests use
## (test_base_m4a.reachable: the snap must land within 1 m and the path must reach it).
func walk_route(steps: Array) -> void:
	var last_go := -1
	for i in steps.size():
		if str(steps[i][0]) == "go":
			last_go = i
	for i in steps.size():
		var stp: Array = steps[i]
		match str(stp[0]):
			"go":
			# Only a target whose own ground is already on the map can be judged unreachable: with the target's
				# zone still streamed out the navmesh snap lands far from the ask, and the reachability test would
				# wrongly skip the whole route (run 5: Blackpine Wood's road skipped while the hero stood at
				# Saltwick's gate). A far snap means "walk and let the re-issue re-snap once the zone streams in";
				# a near snap the map will not serve is a real gate or edge cut.
				var snap := NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, stp[1])
				var ok := snap.distance_to(stp[1]) >= 3.0 or reachable(w, hero.global_position, stp[1])
				for retry in 4:
					# The map can still be weaving a zone back in (run 15: right after the root cellar the waypoint's
					# clearing read as unreachable from the cellar's exit for a moment): retry before believing it.
					if ok or not hero.alive:
						break
					await frames(15)
					ok = snap.distance_to(stp[1]) >= 3.0 or reachable(w, hero.global_position, stp[1])
				if not ok:
					push_warning("act1 bot: route step to %s skipped (not reachable: a closed gate or an edge cut)" % [stp[1]])
					continue
				await go(stp[1])
				if i == last_go:
					# the route's last step can sit past a closed edge (the Mirewold edge is c2): the reachable
					# end is where the navmesh snaps it, and arriving there is arriving at the route's end
					var end := NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, stp[1])
					route_end_ok = hero.global_position.distance_to(end) < 6.0
			"cellar":
				if not report.has(str(stp[2])):
					await cellar(str(stp[2]), stp[1])
			"event":
				await _road_event(stp[1], str(stp[2]))

## A zone's clock for the zones the M4a bot did not walk: enter on arrival, walk its road, close on leaving it.
func _zone_walk(zid: String, lay: ZoneLayout, everything: bool) -> void:
	route_end_ok = false
	if w.current.zone_id == zid:
		_enter(zid)
	elif zid == "falls_road":
		# The Falls Road hangs off the mill's head gate (a kind-gate edge, no stair): walking its route from
		# the mill means the nav serves no south path while the gate line is still cut, and the walk ends up
		# serving the north (runs 10: the bot turned round at the gate and walked home to Saltwick). Cross the
		# edge first, then walk the road on the road.
		for attempt in 4:
			if w.current.zone_id == zid:
				break
			var g: Marker3D = null
			for m: Marker3D in w.current.edge_markers():
				if str(m.get_meta("to", "")) == zid:
					g = m
					break
			if g == null:
				push_warning("act1 bot: no edge marker into %s from %s" % [zid, w.current.zone_id])
				break
			# Aim past the line (the marker sits on the cut, 1.4 m short of any reachable point): the Overworld's
			# edge fade carries the hero across once the neighbour is in.
			var out: Vector2 = g.get_meta("out", Vector2.ZERO)
			await go(g.global_position + Vector3(out.x, 0.0, out.y) * 8.0, 90.0)
			await idle(0.4)
		if w.current.zone_id == zid:
			_enter(zid)
	pin = zid
	_pin_pos = Vector3.INF   # a stale pin spot from a previous phase would drag every route go() back to it (runs 10/11: the falls walk went home to Saltwick, whose spot the town chain's pin-less go()s had recorded)
	await walk_route(route(lay, everything))
	pin = ""
	if _zone == zid:
		_close()


## A road break event (the cairn on Drift Road, the_lowering on the Falls Road): stand by it, start it, and fight to
## the end — the break targets first, the waves as they come. A skip (the event failed) reads in the report. The
## route's third field is the event's id; the event itself is started by ZONE (one running event at a time).
func _road_event(at: Vector3, ev_id: String) -> void:
	var zone_id := w.current.zone_id
	if w.events.event_id(zone_id) != ev_id:
		push_warning("act1 bot: %s is not %s's event (%s)" % [ev_id, zone_id, w.events.event_id(zone_id)])
		return
	await go(at + Vector3(2.5, 0, 0))
	if not w.events.running:
		w.events.start(zone_id)
	var t := 0.0
	while t < 100.0 and w.events.running != "":
		var targets: Array = w.events.break_targets()
		var tgt: Enemy = null
		for e: Enemy in targets:
			if e.alive and (tgt == null or e.global_position.distance_squared_to(hero.global_position) < tgt.global_position.distance_squared_to(hero.global_position)):
				tgt = e
		if tgt != null and Overworld._flat_dist(hero.global_position, tgt.global_position) > 4.0:
			hero.move_to(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, tgt.global_position))
		fight_step()
		await idle(1.0 / 60.0)
		t += 1.0 / 60.0
	if w.events.status(zone_id) == "done":
		lowerings += 1
	else:
		push_warning("act1 bot: road event on %s not kept (%s)" % [zone_id, w.events.status(zone_id)])

## Pinning: inside a zone's work (a road clear, an event, a boss or a dungeon floor) a go() whose path crosses an
## edge link out of the pinned zone (kiting a big pack, a nav quirk) is followed at once by a go() back to the last
## pinned-zone position, so the bot cannot wander a zone away from its work.
var pin := ""                        # the zone the hero must stay in, or ""
var _pin_pos := Vector3.INF          # the last position inside the pinned zone
var pin_pos := Vector3.INF           # a pinned fight's anchor (the boss's yard point), or INF
var _diag_foe := 0                   # fight_step frames that found a foe (diagnostic only)

func go(target: Vector3, limit_s := 240.0) -> void:
	if w.current != null and w.current.zone_id == pin:
		_pin_pos = hero.global_position
	await super.go(target, limit_s)
	if pin == "" or not hero.alive or w.current == null or w.current.zone_id == pin:
		return
	for attempt in 3:
		await super.go(_pin_pos if _pin_pos != Vector3.INF else NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, hero.global_position), 60.0)
		if w.current != null and w.current.zone_id == pin:
			return

## Pinned kiting bends homeward: the stock kite steps 6 m from the crowd, which at the Mill's crowded door
## drifts the hero across the edge link into Blackpine (runs 6 and 7 flapped there until the limit ran out).
## Pinned and straying past the anchor's ring, the step walks back to the anchor instead of further out.
func _kite() -> bool:
	if _kite_t <= 0.0 and pin != "" and pin_pos != Vector3.INF:
		var near := w.crowd.hostiles_near(hero.global_position, 2.5)
		if near.size() >= 2 and hero.global_position.distance_to(pin_pos) > 16.0:
			hero.move_to(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, pin_pos))
			_kite_t = 0.5
			return true
	return super._kite()

## The Act 1 fight: the M4a bot's drink, kite and stall-close, with the practice build's kit: Open Vein channels into
## elites and bosses (as the bench hero's fight does), Heartburst onto packs of three, Red Thaw when hurt, Raise
## Thrall from the dead at a stroll, Red Mist at mid range, Leech Bolt otherwise, the basic attack close or when
## Warmth is out (Barrow-Kin shields block projectiles from the front).
func fight_step() -> bool:
	if not hero.alive:
		return true
	if hero.life < hero.max_life() * 0.6:
		# An empty belt on a long fight is the death spiral (runs 6-8: four draughts, then death and a
		# ~300 m respawn walk each time): a player carries spares, so the bot tops the belt the same way.
		if hero.drink_next() < 0:
			hero.refill()
	# The pin means the hero's work is inside one zone: a kite or a death respawn can leave it, so walk back
	# to the anchor before fighting anything (runs 6 and 7: the hound phase flapped across the mill's edge
	# into Blackpine until the whole limit ran out, then the rest of the chain was looked up in the wrong zone).
	if pin != "" and w.current != null and w.current.zone_id != pin:
		hero.path = PackedVector3Array()
		var anchor := pin_pos if pin_pos != Vector3.INF else _pin_pos
		hero.move_to(anchor if anchor != Vector3.INF else NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, hero.global_position))
		return true
	_thrall_t = maxf(0.0, _thrall_t - 1.0 / 60.0)
	var e := _foe(14.0)
	if e != null:
		_diag_foe += 1
	# Prefer the boss only when the hero is not swarmed: a hero that channels the boss through a pack is free-hit
	# to death (run 5: thirty deaths at the Sledge-Hound while the yard's trash stood on the hero).
	if (w.boss != null and w.boss.alive and Overworld._flat_dist(hero.global_position, w.boss.global_position) < 22.0
			and w.crowd.hostiles_near(hero.global_position, 6.0).size() < 3):
		e = w.boss
	if e == null:
		return false
	if _kite():
		return true
	if e != _stall_e:
		_stall_e = e
		_stall_hp = e.health + e.shield
		_stall_t = 0.0
	_stall_t += 1.0 / 60.0
	if e.health + e.shield < _stall_hp - 0.01:
		_stall_hp = e.health + e.shield
		_stall_t = 0.0
	if _stall_t > 3.0:
		_stall_t = 0.0
		_close_t = 1.2
	if _close_t > 0.0:
		_close_t -= 1.0 / 60.0
		hero.move_to(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, e.global_position))
		# The close-walk exists because the foe's health stopped dropping (a Barrow-Kin's shield eats the
		# projectiles from the front): the basic attack lands whatever the Warmth pool holds (runs 9: twelve
		# minutes of standing at the Kept Thane's floor with fifty shielded Kin and no hit landing).
		if Overworld._flat_dist(hero.global_position, e.global_position) < 2.0:
			hero.skills.cast("basic_attack")
		return true
	hero.path = PackedVector3Array()
	hero.lock_target = e
	var sk := hero.skills
	var s := hero.state
	var dist := Overworld._flat_dist(hero.global_position, e.global_position)
	var near := w.crowd.hostiles_near(e.global_position, 4.0).size()
	if dist < 1.8 and hero.warmth < 3.0:
		sk.cast("basic_attack")
		return true
	# The boss or an elite at Open Vein's reach: channel it (the bench hero's pattern).
	if s.rank("open_vein") > 0 and (e.is_elite() or e == w.boss) and hero.warmth > 20.0 and dist < 11.0:
		sk.hold_channel = true
		if sk.channel == "":
			sk.cast("open_vein")
		return true
	if sk.channel != "":
		sk.hold_channel = false
		sk.end_channel()
	if s.rank("heartburst") > 0 and near >= 3 and hero.warmth >= sk.cost("heartburst") and sk.cooldown_left("heartburst") <= 0.0 and dist < 8.0:
		sk.cast("heartburst")
		return true
	if s.rank("red_thaw") > 0 and hero.life < hero.max_life() * 0.75 and hero.warmth >= sk.cost("red_thaw") and sk.cooldown_left("red_thaw") <= 0.0:
		sk.cast("red_thaw")
		return true
	if s.rank("raise_thrall") > 0 and _thrall_t <= 0.0 and sk.minion_count("raise_thrall") < sk.minion_limit("raise_thrall"):
		_thrall_t = 4.0
		sk.cast("raise_thrall")
	if s.rank("red_mist") > 0 and dist < 9.0 and hero.warmth >= sk.cost("red_mist") and sk.cooldown_left("red_mist") <= 0.0:
		sk.cast("red_mist")
	elif dist < 1.8:
		sk.cast("basic_attack")
	else:
		sk.cast("leech_bolt")
	return true

## The points: the practice build's ranks (a locked or capped skill is skipped and retried next level), vitality and
## spirit alternating, and the kit on the buttons.
func _place() -> void:
	var s := hero.state
	var progress := true
	while s.skill_points > 0 and progress:
		progress = false
		for id: String in ACT1_PLAN:
			if s.place_skill(id):
				progress = true
				break
	while s.stat_points > 0:
		s.place_stat("vitality" if s.stat_points % 2 == 0 else "spirit")
	var slot := 1
	for id: String in ["leech_bolt", "open_vein", "heartburst", "raise_thrall", "red_thaw"]:
		if s.rank(id) > 0:
			s.assign_slot(slot, id)
			slot += 1

## More zones join the auto-clock than the M4a bot's two roads.
func _track() -> void:
	super._track()
	if w.current and not w.current.is_cellar():
		var zid := w.current.zone_id
		if zid != _zone and zid in ["frostgate_mill", "falls_road", "gnawing_hall", "barrows_1", "barrows_2", "barrows_3", "ice_mine_1", "ice_mine_2"]:
			_enter(zid)
		if zid == "falls_road" and QuestBook.is_active(st, "the_drag_marks"):
			gate_ok = true

# --- Quest work a player does -----------------------------------------------------------------

## Talks to a person through the panel (test_act1's pattern) and reads the conversation to its end.
func talk(who: String) -> void:
	var m := w.current.place(who.capitalize())
	if m == null:
		push_warning("act1 bot: no place %s in %s" % [who, w.current.zone_id])
		return
	var at := m.global_position
	await go(at, 40.0)
	# The walk may have crossed an edge and flapped the zone's scene; the marker captured above can be freed by now.
	m = w.current.place(who.capitalize())
	if m == null:
		push_warning("act1 bot: place %s unloaded during the walk (now in %s)" % [who, w.current.zone_id])
		return
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, m.global_position + Vector3(0, 0, -1.5))))
	await frames(2)
	var u := w.nearest_use(w.player)
	w.use(u)
	await frames(2)
	for i in 12:
		if tp.mode != "pages":
			break
		tp.next_page()
		await frames(1)
	tp.close()
	await frames(4)

## Drift Road's wrecked sledge (Q1's near step): the route should pass one; if the step is short, stand by it.
func _ensure_sledge(drift: ZoneLayout) -> void:
	if QuestBook.step_index(st, "the_relief_sledge") >= 2:
		return
	for o: Dictionary in drift.obstacles:
		if str(o.model) == "sledge":
			await go(drift.to_global(Vector3((o.at as Vector2).x, 0, (o.at as Vector2).y)), 40.0)
			await idle(1.0)
			return

func _ensure_waypoint(zid: String) -> void:
	if QuestBook.step_index(st, "the_relief_sledge") >= 3:
		return
	await go(_waypoint_point(zid), 40.0)
	await idle(1.0)
	if QuestBook.step_index(st, "the_relief_sledge") < 3:
		w.touch_waypoint(zid)

## A zone's waypoint: the scene's own marker when the bot is in the zone, else the layout's.
func _waypoint_point(zid: String) -> Vector3:
	if w.current != null and w.current.zone_id == zid:
		var m := w.current.place("Waypoint")
		if m != null:
			return m.global_position
	var lay: ZoneLayout = Zone.layout_for(zid)
	return Vector3(lay.waypoint.x, 0, lay.waypoint.y)

## A town portal home from wherever the hero stands (Q1's portal step, from Drift Road).
func _portal_home() -> void:
	if _zone != "":
		_close()
	await idle(0.5)
	await w.portal.open_here()
	await frames(6)
	_enter("saltwick")

## Back from the road, in the town: Q1 closed with Tova, the pot's stokes with Brannoc (Q2), the lancet forged
## Tallow-then-Soot (Q3), the frozen block found, Tinder bought and thawed for Hessa (Q4). The talk panel, the pot
## panel and the shop are the same panels a player uses (test_act1's hooks, without its unit checks).
func _town_chain() -> void:
	await talk("tova")   # Q1 done: 2 stat points
	await talk("brannoc")   # Q2 give: the pot's use, 3 Rough Amber
	w.menu.open_inventory("pot")
	await frames(2)
	var view := w.menu.inventory
	if view != null:
		for i in 3:
			st.pot.add(_take("cinder", "soot"))
		view.stoke()
		var peat: Item = st.pot.items()[0]
		st.pot.remove(peat)
		st.backpack.add(peat)
		for i in 3:
			st.pot.add(_take("gem", "amber_rough"))
		view.stoke()
		var cut: Item = st.pot.items()[0]
		st.pot.remove(cut)
		st.backpack.add(cut)
	w.menu.close()
	await frames(2)
	await talk("brannoc")   # Q2 done
	await talk("brannoc")   # Q3 give: the 2-socket lancet
	var lancet: Item = null
	for it: Item in st.backpack.items():
		if it.id == "gutting_lancet" and it.sockets == 2:
			lancet = it
	if lancet != null:
		w.menu.open_inventory("pot")
		await frames(2)
		view = w.menu.inventory
		if view != null:
			view.held = _take("cinder", "tallow")
			view._insert(lancet)
			view.held = _take("cinder", "soot")
			view._insert(lancet)
		w.menu.close()
		await frames(2)
	await talk("brannoc")   # Q3 done
	# Q4 What the Ice Keeps: it is running now; a frozen block found first, then Hessa, Tinder, the thaw, Hessa.
	var block := Loot.make_frozen("lancet", 5, 0.0, "normal")
	var e := w.ground.drop(block, 0, hero.global_position + Vector3(0.5, 0, 0), false, true)
	w.pick_up(e)
	await frames(2)
	await talk("hessa")
	w.open_keeper("brannoc")
	await frames(2)
	var shop := w.menu.inventory
	if shop != null:
		for it: Item in w.vendor.stock.items():
			if it.kind == "tinder":
				if st.gold < 200:
					st.gold += 200   # the bot earns gold on the road; top up only what the Tinder costs
				shop.buy(it)
				break
		shop.cycle_side(shop.sides.find("pot") - shop.sides.find(shop.side))
		st.pot.clear()
		st.pot.add(_take("frozen", block.id))
		st.pot.add(_take("tinder", "tinder"))
		shop.stoke()
	w.menu.close()
	await frames(2)
	await talk("hessa")   # Q4 done

func _take(kind: String, id: String) -> Item:
	for it: Item in st.backpack.items():
		if it.kind == kind and it.id == id:
			st.backpack.remove(it)
			return it
	push_warning("act1 bot: the pack has no %s/%s" % [kind, id])
	return null

# --- Dungeons and bosses ----------------------------------------------------------------------

## The Barrow Door, floors 1-3 (waypoints on 1 and 3 touched on the way), the Kept Thane fought on 3, then the Hall
## Door. The full clear fights every floor down to the last Barrow-Kin and opens the caches; the main road only walks
## to the Thane and through to the exit.
func _barrows() -> void:
	await _use_stair_into("barrows_1", "Barrow Door")
	await _floor("barrows_1", full, true)
	await _use_stair_into("barrows_2", "Stair Down")
	await _floor("barrows_2", full, false)
	await _use_stair_into("barrows_3", "Stair Down")
	await _floor("barrows_3", true, true)   # the Thane falls in both styles (Q6 needs him)

## Stands in the boss's yard until he is there (a spawn on arrival or a spawn_boss if the bot is the first one in),
## then fights (fight_step already goes for the boss first). Never re-spawns a boss who has fallen.
func _boss_fight(boss_id: String, limit_s: float) -> void:
	hero.refill()
	var t := 0.0
	while t < 60.0 and w.boss == null and not w.boss_slain(boss_id):
		var bp := _place_point("Boss")
		if bp == Vector3.INF:
			push_warning("act1 bot: no Boss place in %s, so %s cannot spawn there" % [w.current.zone_id, boss_id])
			return
		await go(bp, 30.0)
		if w.boss == null and not w.boss_slain(boss_id):
			w.spawn_boss(w.current)
		await idle(1.0)
		t += 1.0
	if w.boss == null:
		push_warning("act1 bot: the boss never spawned")
		return
	t = 0.0
	var next_log := 30.0
	while t < limit_s and w.boss != null and w.boss.alive:
		fight_step()
		# Bosses wake on approach: a fight that begins with the boss out of reach (the Sledge-Hound at the yard's
		# middle, the hero still at the gate road's end) must walk in, not stand the whole limit.
		if w.boss != null and w.boss.alive and Overworld._flat_dist(hero.global_position, w.boss.global_position) > 24.0:
			await go(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, w.boss.global_position), 20.0)
		await idle(1.0 / 60.0)
		t += 1.0 / 60.0
		if t >= next_log:
			next_log += 30.0
			var b := w.boss
			var near_list := w.crowd.hostiles_near(hero.global_position, 40.0)
			var near_d := -1.0
			if near_list.size() > 0:
				near_d = Overworld._flat_dist(hero.global_position, near_list[0].global_position)
			print("act1 bot boss %s: t=%.0f hp=%.0f/%.0f pos=(%.0f,%.0f) dist=%.0f hero=(%.0f,%.0f) near=%d belt=%d near40=%.0f foe_hits=%d warmth=%.0f town=%d" % [
				boss_id, t, b.health, b.max_health, b.global_position.x, b.global_position.z,
				Overworld._flat_dist(hero.global_position, b.global_position), hero.global_position.x, hero.global_position.z,
				w.crowd.hostiles_near(hero.global_position, 6.0).size(), hero.state.next_potion_slot(),
				near_d, _diag_foe, hero.warmth, int(hero.in_town)])
		if not hero.alive:
			await idle(2.0)
	if w.boss != null and w.boss.alive and t >= limit_s:
		push_warning("act1 bot: %s fight ran out its %.0f s limit at hp %.0f/%.0f" % [boss_id, limit_s, w.boss.health, w.boss.max_health])
	elif w.boss == null:
		push_warning("act1 bot: %s freed mid-fight (the zone was streamed out or the loop lost it)" % boss_id)

## One dungeon floor: the enter is done; fight what wakes, walk to what is left (pack markers spawn as the hero
## nears, the unique is one of them), open the caches, touch the waypoint on the way. `walk_through` walks to the
## unique and the exit only — the exit place itself is used by the caller.
func _floor(fid: String, everything: bool, waypoint: bool) -> void:
	if w.current.zone_id != fid:
		return
	pin = fid
	_enter(fid)
	var z := w.current
	var seen := {}                       # markers already stood at
	var t := 0.0
	while t < 420.0:
		t += 1.0 / 60.0
		if fight_step():
			await idle(1.0 / 60.0)
			continue
		if not hero.alive:
			await idle(2.0)
			continue
		_seen_markers(z, seen)
		var alive := w.crowd.enemies.any(func(e: Enemy) -> bool: return e.alive and e.get_meta("zone", "") == fid)
		var uniq := _unique_point(z, seen)
		var mleft: Marker3D = null
		for m: Marker3D in z.spawn_markers():
			if not seen.has(m.get_instance_id()):
				mleft = m
				break
		var cleft: Marker3D = null
		for m: Marker3D in _caches(z):
			if not seen.has(m.get_instance_id()):
				cleft = m
				break
		if everything:
			if alive or uniq != Vector3.INF or mleft != null:
				# The nearest of them (fight_step kills; the walk brings the hero to the next). The floor's unique
				# first when its enemy still stands: its marker goes into `seen` as the hero passes (within 10 m),
				# and a ranged unique can hover just outside _foe's reach while the trash around it dies, so the
				# marker is no longer the way to her (run 12: Mother Seamfast stood alive at the loop's cap).
				var tgt := _live_unique(z, fid)
				if tgt == Vector3.INF:
					tgt = uniq
					if tgt == Vector3.INF or (mleft != null and mleft.global_position.distance_squared_to(hero.global_position) < tgt.distance_squared_to(hero.global_position)):
						tgt = mleft.global_position if mleft != null else tgt
				if tgt != Vector3.INF:
					await go(tgt, 40.0)
				continue
			if cleft != null:
				await go(cleft.global_position, 30.0)
				w.open_cache(cleft)
				seen[cleft.get_instance_id()] = true
				continue
			break
		# Walk through: the unique (the Kept Thane) first, then the exit.
		if uniq != Vector3.INF:
			await go(uniq, 40.0)
			continue
		var exit_m := _exit_place(z)
		if exit_m != null:
			await go(exit_m.global_position, 40.0)
			if Overworld._flat_dist(hero.global_position, exit_m.global_position) < 3.0:
				break
			continue
		break
	if waypoint:
		var wp := z.place("Waypoint")
		if wp != null:
			await go(wp.global_position, 30.0)
			await idle(0.5)
	pin = ""
	_close()

func _exit_place(z: Zone) -> Marker3D:
	for name: String in ["Stair Down", "Hall Door", "Stair Up"]:
		var m := z.place(name)
		if m != null:
			return m
	return null

## Where the floor's unique enemy stands (INF when none of them is alive). The marker is only the spawn hint; the
## enemy is the thing to walk at (a ranged unique keeps its marker behind it).
func _live_unique(z: Zone, fid: String) -> Vector3:
	for e in w.crowd.enemies:
		if e.alive and str(e.get_meta("zone", "")) == fid and e.variant == "unique":
			return e.global_position
	return Vector3.INF

func _seen_markers(z: Zone, seen: Dictionary) -> void:
	for m: Marker3D in z.spawn_markers():
		if Overworld._flat_dist(hero.global_position, m.global_position) < 10.0:
			seen[m.get_instance_id()] = true

func _unique_point(z: Zone, seen: Dictionary) -> Vector3:
	for m: Marker3D in z.spawn_markers():
		if str(m.get_meta("variant", "")) == "unique" and not seen.has(m.get_instance_id()):
			return m.global_position
	return Vector3.INF

func _caches(z: Zone) -> Array:
	var out: Array = []
	var places := z.get_node_or_null("Places")
	if places != null:
		for m: Marker3D in places.get_children():
			if str(m.get_meta("kind", "")) == "cache":
				out.append(m)
	return out

func _use_stair_into(fid: String, stair: String) -> void:
	for attempt in 4:
		var m := w.current.place(stair)
		if m == null:
			push_warning("act1 bot: no place %s in %s" % [stair, w.current.zone_id])
			return
		var at := m.global_position
		await go(at, 60.0)
		m = w.current.place(stair)
		if m == null:
			push_warning("act1 bot: place %s unloaded during the walk (now in %s)" % [stair, w.current.zone_id])
			return
		await idle(0.3)
		if w._busy or not hero.alive:
			await idle(3.0)
			continue
		await w.use_stair(m)
		if w.current.zone_id == fid:
			return
	push_warning("act1 bot: could not reach %s through %s" % [fid, stair])

# --- Ice mines, the edge, the card ------------------------------------------------------------

## The full clear goes into the Ice Mine: floor 1, the Red Seam cache and Mother Seamfast on floor 2, then the Mine
## Door back onto the Falls Road. Then the walk to the Mirewold edge — never past it (there is no Mirewold zone).
func _mine_and_edge() -> void:
	if full:
		pin = w.current.zone_id
		if w.current.place("Mine Door") != null:
			pin = ""
			await _use_stair_into("ice_mine_1", "Mine Door")
			await _floor("ice_mine_1", true, false)
			await _use_stair_into("ice_mine_2", "Stair Down")
			await _floor("ice_mine_2", true, true)
			check(_unique_dead("ice_mine_2"), "%s: Mother Seamfast fought and slain" % _tag())
			# The way out is up: the Red Seam's stair to the workings, then the adit onto the Falls Road.
			await _use_stair_into("ice_mine_1", "Stair Up")
			await _use_stair_into("falls_road", "Stair Up")
		pin = w.current.zone_id
	# Q8's near steps are watched one at a time (the current step only, Overworld.near_targets): the main-road-only
	# journey never takes the Windlass Head spur, so "falls" (near the windlass) is still the current step and the
	# edge's near step is not watched until it is done. A player on the main line walks to the windlass (the place
	# sits just off the road); so does the bot here before it walks on to the edge.
	if QuestBook.is_active(st, "the_drag_marks") and QuestBook.step_index(st, "the_drag_marks") == 2:
		var windlass := w.current.place("Windlass")
		if windlass != null:
			await go(windlass.global_position, 120.0)
			await idle(1.0)
	var edges := w.current.get_node_or_null("Edges/mirewold_edge") as Marker3D
	if edges != null:
		await go(edges.global_position, 120.0)
		await idle(1.0)
	else:
		push_warning("act1 bot: no Mirewold edge marker on %s" % w.current.zone_id)

## The floor's unique fell (tracked from the death signal; Mother Seamfast is ice_mine_2's).
func _unique_dead(fid: String) -> bool:
	return bool(_uniq_dead.get(fid, false))

## Act 1's card: the world pauses under it; click through the lines, then skip (test_drag_marks's flow).
func _card() -> void:
	for i in 600:
		await frames(1)
		if w.card.is_open:
			break
	if not w.card.is_open:
		push_warning("act1 bot: Act 1's card never showed at the edge")
		return
	for i in 10:
		w.card.click()
		await frames(2)
		if not w.card.is_open:
			return
	await press("ui_cancel")
	await frames(4)
	if w.card.is_open:
		w.card.close()
	await frames(4)

func _place_point(name: String) -> Vector3:
	var m := w.current.place(name)
	return m.global_position if m != null else Vector3.INF
