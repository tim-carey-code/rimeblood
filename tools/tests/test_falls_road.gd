extends "res://tools/tests/test_base_m4a.gd"
## C1 S1: the Falls Road (docs/planning/C1_LAYOUTS.md §3; Tim 2026-12-03, C1-1 and C1-3). The layout as data: levels
## 11-12, 200 trash, 4 champion packs and Old Windlass (the named unique) at the Haul Camp; the gorge as a drop; every
## door, place, cache and the waypoint on the ground; the Mill Head gate on the same line in both zones; the Mirewold edge
## closed. In the world: the gate is shut (its bar holds the hero, a message says why, the Falls Road never loads) until
## quest 8 (the_drag_marks) is active; then it loads, opens and the hero walks through; the Cutters' Yard's waypoint, the
## Undercliff's door, Windlass Head and the Ice Mine's door are reachable from it; the packs and Old Windlass spawn. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_falls_road.tscn
## timeout: 300

const S := preload("res://scripts/world/zones/zone_shape.gd")
const QUEST := "the_drag_marks"

func _init() -> void:
	watchdog_s = 280.0

func run() -> void:
	_layout()
	var w := await make_world()
	w.player.god = true
	await _gate(w)
	await _zone(w)
	await _walk_back(w)
	w.queue_free()
	await frames(2)
	await _practice()

func _layout() -> void:
	var data: Dictionary = GameData.world()
	var z: Dictionary = GameData.zone("falls_road")
	check(z.get("kind") == "outdoor" and int(z.levels[0]) == 11 and int(z.levels[1]) == 12 and int(z.density.trash) == 200 and int(z.density.champion_packs) == 4 and int(z.density.uniques) == 1,
		"the Falls Road is an outdoor zone, levels 11-12, 200 trash, 4 champion packs, 1 named unique (§3)")
	var lay: ZoneLayout = Zone.layout_for("falls_road")
	check(lay.multi_path() and lay.islands.size() == 1 and lay.drops.size() >= 1 and str(lay.drops[0].kind) == "gorge",
		"an M4e layout: one loop round the bluff (the Cutters' Track), the Rimewater gorge and Weeping Falls as a drop")
	var length := lay.length()
	check(length > 480.0 and length < 620.0, "the main road is about 520 m (%.0f m)" % length)
	var packs: Array = lay.packs(z, data.packs)
	var trash := 0
	var champs := 0
	var uniques: Array = []
	for p: Dictionary in packs:
		match str(p.variant):
			"normal":
				for f: String in p.mix:
					trash += int(p.mix[f])
			"champion":
				champs += 1
			"unique":
				uniques.append(p)
	check(trash == 200 and champs == 4 and uniques.size() == 1, "the packs: %d trash, %d champion packs, %d unique (200, 4, 1)" % [trash, champs, uniques.size()])
	check(not uniques.is_empty() and str(uniques[0].title) == "unique_falls_road_0" and GameData.text("unique_falls_road_0") == "Old Windlass"
			and (uniques[0].at as Vector2).distance_to(Vector2(-58, -1446)) < 3.0,
		"Old Windlass (working name) stands at the Haul Camp")
	var spots := {"waypoint": lay.waypoint, "start": lay.hero_start, "event": lay.event.at}
	for p: Dictionary in lay.places:
		spots[str(p.kind)] = p.at
	for c: Dictionary in lay.cellar_doors:
		spots[str(c.id)] = c.at
	for c: Dictionary in lay.caches:
		spots["cache " + str(c.id)] = c.at
	var off := []
	for k: String in spots:
		if not lay.on_ground(spots[k], 0.5) or S.in_any(spots[k], lay.drop_polys(), 0.0):
			off.append(k)
	check(off.is_empty() and spots.has("windlass") and spots.has("mine_door") and spots.has("cellar_falls_1"),
		"the waypoint, Windlass Head, the Ice Mine's door, the Undercliff's door, the caches and the event stand on the ground (off: %s)" % str(off))
	var mill: ZoneLayout = Zone.layout_for("frostgate_mill")
	var a := mill.edge("mill_head")
	var b := lay.edge("mill_head")
	check(not a.is_empty() and not b.is_empty() and (a.at as Vector2) == (b.at as Vector2) and float(a.half) == float(b.half)
			and (a.out as Vector2).dot(b.out as Vector2) < -0.99 and str(a.opens) == QUEST and str(b.opens) == QUEST,
		"the Mill Head gate is one line in both zones, opening with quest 8 (%s)" % QUEST)
	var yard := Vector2(-95, -1056)
	check((a.at as Vector2).distance_to(yard) > 40.0 and (a.at as Vector2).distance_to(Vector2(-95, -1080)) > 14.0 and (a.at as Vector2).distance_to(Vector2(-88, -1087)) > 14.0,
		"the gate stands outside the hound's yard, clear of the fire and the Barrow Door (§3.1, §7)")
	check(str(lay.edge("mirewold_edge").get("closed", "")) != "", "the Mirewold edge is a closed hook (C2)")
	var mill_packs: Array = mill.packs(GameData.zone("frostgate_mill"), data.packs)
	var near_gate := mill_packs.filter(func(p: Dictionary) -> bool: return (p.at as Vector2).distance_to(a.at) < 20.0)
	check(near_gate.is_empty(), "no mill pack stands on the gate road")

func _gate(w: Overworld) -> void:
	var st := w.player.state
	for f: String in ["sledge_hound_slain", "frostgate_relit", "skarrow_slain"]:
		st.quests[f] = true
	st.quest_steps.erase(QUEST)
	st.quests.erase(QUEST)
	st.find_waypoint("frostgate_mill")
	await w.travel_to("frostgate_mill")
	await w.navigation_ready()
	var gate := w.current.layout.edge("mill_head")
	var e: Marker3D = null
	for m in w.current.edge_markers():
		if m.name == "mill_head":
			e = m
	check(e != null and not w.edge_passable(e), "before quest 8 the Mill Head gate is shut")
	var at: Vector2 = gate.at
	var beyond := Vector3(at.x, 0, at.y - 6.0)
	await walk_to(w, beyond, 1.0, 12.0)
	await frames(30)
	check(w.current.zone_id == "frostgate_mill" and w.player.global_position.z > at.y - 0.5,
		"the gate's bar holds him on the mill's side (z %.1f, the line %.1f)" % [w.player.global_position.z, at.y])
	check(not w.zones.has("falls_road") and not w._loading.has("falls_road"), "the Falls Road does not load while the gate is shut")
	check(w.fades == 0 and w.fade_alpha() < 0.01, "no fade at a shut gate")
	# Quest 8 becomes active (Tova's talk; set here directly): the gate opens.
	st.quest_steps[QUEST] = {"step": 1}
	check(w.edge_passable(e), "with quest 8 active the gate is passable")
	var opened := false
	for i in 900:
		if w.zones.has("falls_road") and w.zones["falls_road"].edge_open("mill_head"):
			opened = true
			break
		await frames(1)
	check(opened, "the Falls Road loads and the gate opens")
	var crossed := await walk_to(w, Vector3(-104, 0, -1130), 2.0, 30.0)
	await frames(10)
	check(crossed and w.current.zone_id == "falls_road", "he walks through the gate onto the Falls Road")

func _zone(w: Overworld) -> void:
	var lay := w.current.layout
	var wp := Vector3(lay.waypoint.x, 0, lay.waypoint.y)
	var ok := {}
	ok["Waypoint"] = reachable(w, w.player.global_position, waypoint_spot(wp))    # its stone is solid: the spot beside it
	for name: String in ["Windlass", "Mine Door", "Event"]:
		var m := w.current.place(name)
		ok[name] = m != null and reachable(w, w.player.global_position, m.global_position)
	var door := w.current.place("Door_cellar_falls_1")
	ok["Undercliff"] = door != null and reachable(w, w.player.global_position, door.global_position)
	var mire := w.current.layout.edge("mirewold_edge")
	ok["Mirewold edge"] = reachable(w, w.player.global_position, Vector3((mire.at as Vector2).x, 0, (mire.at as Vector2).y + 3.0))
	check(not ok.values().has(false), "from the gate he can reach the waypoint, Windlass Head, the event, the Ice Mine's door, the Undercliff and the Mirewold edge %s" % str(ok))
	# The packs on the road wake as he goes; Old Windlass is among the Spawns with his title.
	var titled := w.current.spawn_markers().filter(func(m: Marker3D) -> bool: return str(m.get_meta("title", "")) == "unique_falls_road_0")
	check(titled.size() == 1, "Old Windlass has his spawn marker")
	var lv := w.current.spawn_markers().map(func(m: Marker3D) -> int: return w.current.monster_level(float(m.get_meta("progress"))))
	check(lv.min() >= 11 and lv.max() <= 12, "packs are levels 11-12 (%d-%d)" % [lv.min(), lv.max()])
	# The Lowering: a break event whose three anchors stand on the layout's spots on the falls' lip.
	check(w.events.can_start("falls_road") and str(w.events.cfg("falls_road").get("template", "")) == "break", "the Lowering (a break event) can start here")
	w.events.start("falls_road")
	await frames(5)
	var spots: Array = lay.event.targets
	var on := 0
	for t: Variant in w.events._targets:
		if t != null and spots.any(func(p: Vector2) -> bool: return Vector2((t as Node3D).global_position.x, (t as Node3D).global_position.z).distance_to(p) < 1.5):
			on += 1
	check(on == 3, "its three rope anchors stand on the lip's spots (%d of 3)" % on)
	w.events.reset()
	await frames(2)
	# The Cutters' Yard waypoint lights when touched.
	await walk_to(w, waypoint_spot(wp), 0.8, 40.0)
	for i in 60:
		if w.player.state.waypoints.has("falls_road"):
			break
		await frames(1)
	check(w.player.state.waypoints.has("falls_road"), "the Cutters' Yard waypoint is found")

## Review of PR #59 (B1, B2): the way back. Far up the road the mill is freed (its bar comes down with it); walking back,
## the mill loads again and the gate opens, and he walks through into the yard. Before quest 8's data is on this branch a
## hand-set step is dropped at the next quest event, so the quest counts as done here (the gate's rule is "active or
## done").
func _walk_back(w: Overworld) -> void:
	var st := w.player.state
	if QuestBook.quest(QUEST).is_empty():
		st.quests[QUEST] = true
	var far := await walk_to(w, Vector3(-102, 0, -1236), 3.0, 60.0)
	for i in 30:
		await frames(1)
	check(far and not w.zones.has("frostgate_mill"), "far up the road the mill is freed")
	var back := await walk_to(w, Vector3(-100, 0, -1086), 2.0, 60.0)
	await frames(10)
	check(back and w.current.zone_id == "frostgate_mill", "he walks back through the gate into the mill's yard")

## `tools/play.sh falls_road`: a level 11 hero by the mill's fire with the gate open, and it stays open once he is
## through (a quest event on the way must not shut it).
func _practice() -> void:
	Tuning.hit_stop = false
	Tuning.whiteout = false
	var w: Overworld = load("res://scenes/main/world.tscn").instantiate()
	w.falls_practice = true
	w.save_enabled = false
	w.load_on_start = false
	add_child(w)
	for i in 600:
		if w.ready_done:
			break
		await frames(1)
	await frames(2)
	var gate: Marker3D = null
	for m in w.current.edge_markers():
		if m.name == "mill_head":
			gate = m
	check(w.current.zone_id == "frostgate_mill" and w.player.state.level == 11 and not w.save_enabled and gate != null and w.edge_passable(gate),
		"the falls_road start: a level 11 hero in the mill, unsaved, the gate open")
	w.quest_event("reach", ["falls_road"])
	w.quest_event("kill", ["hollowed"])
	check(w.edge_passable(gate), "the gate stays open after quest events")
	w.queue_free()
	await frames(2)
