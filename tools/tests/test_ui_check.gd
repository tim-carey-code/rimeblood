extends "res://tools/tests/test_base_m4a.gd"
## `tools/play.sh ui` (the UI overhaul's owner pad checks): the world started with `ui_check` gives a new level 11 hero,
## never saved, standing in Saltwick Hold between the stash and Brannoc with points unspent, gold and a kit that covers
## every check of S1-S7. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_ui_check.tscn

func run() -> void:
	Tuning.hit_stop = false
	Tuning.whiteout = false
	var w: Overworld = load("res://scenes/main/world.tscn").instantiate()
	w.ui_check = true
	w.save_path = "user://test_ui_check_unused.json"
	add_child(w)
	for i in 600:
		if w.ready_done:
			break
		await frames(1)
	await frames(2)
	var st := w.player.state
	check(w.ready_done and w.current.zone_id == CharacterState.TOWN, "the ui start wakes in Saltwick Hold")
	check(not w.save_enabled and w.new_hero and not w.load_on_start, "a new hero, never saved (the owner's save is not read or written)")
	check(st.level == 11 and st.stat_points > 0 and st.skill_points > 0 and st.gold >= 1000,
		"level 11 with stat (%d) and skill (%d) points unspent and %d gold" % [st.stat_points, st.skill_points, st.gold])
	var hero := w.player.global_position
	var near_stash := Vector2(hero.x, hero.z).distance_to(Vector2(w.current.place("Stash").global_position.x, w.current.place("Stash").global_position.z))
	var near_smith := Vector2(hero.x, hero.z).distance_to(Vector2(w.current.place("Brannoc").global_position.x, w.current.place("Brannoc").global_position.z))
	var map := w.get_world_3d().navigation_map
	var on_nav := NavigationServer3D.map_get_closest_point(map, hero)
	check(near_stash < 10.0 and near_smith < 10.0 and Vector2(on_nav.x - hero.x, on_nav.z - hero.z).length() < 0.6,
		"he stands on the navmesh %.1f m from the stash and %.1f m from Brannoc" % [near_stash, near_smith])
	check(reachable(w, hero, w.current.place("Stash").global_position) and reachable(w, hero, w.current.place("Brannoc").global_position),
		"both are a walk away")
	var pack := st.backpack.items()
	var has := func(f: Callable) -> bool: return pack.any(f)
	check(has.call(func(i: Item) -> bool: return i.id == "gutting_lancet" and i.sockets == 2 and i.socketed.size() == 1 and i.socketed[0].id == "bale" and i.forging == ""),
		"S3: a Socketed Gutting Lancet with Balefire in one of two sockets")
	var worn_ring: Item = st.equipment.get("ring_l")
	check(worn_ring != null and worn_ring.quality == "magic" and has.call(func(i: Item) -> bool: return i.id == "ring" and i.quality == "rare"),
		"S3 / S4: a Magic ring worn and a Rare ring carried")
	check(has.call(func(i: Item) -> bool: return i.id == "driftwood_staff") and st.equipment.has("off_hand") and (st.equipment.off_hand as Item).id == "clay_vessel",
		"S4 C5: a two-handed staff carried while a vessel is worn off-hand")
	check(has.call(func(i: Item) -> bool: return i.forging == "banked_fire") and st.equipment.has("main_hand"), "S4 C1: a Banked Fire lancet to compare with the worn one")
	check(has.call(func(i: Item) -> bool: return i.quality == "worn") and has.call(func(i: Item) -> bool: return i.quality == "unique"), "a Worn item and a Unique (frame patterns)")
	check(pack.filter(func(i: Item) -> bool: return i.kind == "cinder" and i.id == "smoor").size() == 3 and has.call(func(i: Item) -> bool: return i.kind == "tinder")
		and has.call(func(i: Item) -> bool: return i.kind == "frozen"), "S7: 3 Smoor, Tinder and a Frozen block")
	check(not FileAccess.file_exists(w.save_path), "nothing was written")
