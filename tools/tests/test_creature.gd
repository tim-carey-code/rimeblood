extends "res://tools/tests/test_base_m4a.gd"
## C0, the creature spike (docs/C0_RESULTS.md): the owner's rigged Meshy Hollowed (hollow_rigged.glb, cleaned by
## tools/art/build_creature.py) as a game creature, and the far tier baked at import. Checked: the model as Godot imports
## it (one skinned body inside the monster budget of 6,000 triangles, Godot's vertex count under the far tier's 16,384
## texture columns, Meshy's Mixamo-named rig, every clip moving it, the attack trimmed to one swipe), its EnemyDef plays the
## Hollowed's numbers on its own clips, every far-tier descriptor is current and its import holds each family's walk and
## attack clips with the model's vertex count, the `swap=` flag, and the Meshy Hollowed fighting on the M1 strip in the
## Crowd's loop (strikes land, the burst kills, corpses lie, the far tier draws it). Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_creature.tscn

const MESHY := preload("res://data/enemies/hollowed_meshy.tres")
const HOLLOWED := preload("res://data/enemies/hollowed.tres")
const BUDGET_TRIS := 6000
const VAT_MAX_VERTS := 16384        ## a texture is at most 16,384 wide: one column per vertex
const CLIPS := ["idle", "walk", "run", "shamble", "attack", "slash", "death", "feast"]

func run() -> void:
	# --- The model as Godot imports it ---
	var m: Node3D = MESHY.model_scene.instantiate()
	add_child(m)
	var parts := ModelPrep.skinned_parts(m)
	check(parts.size() == 1, "one skinned body (%d)" % parts.size())
	var tris := 0
	var verts := 0
	for s in parts[0].mesh.get_surface_count():
		tris += parts[0].mesh.surface_get_array_index_len(s) / 3
		verts += parts[0].mesh.surface_get_array_len(s)
	check(tris <= BUDGET_TRIS and tris > BUDGET_TRIS * 0.9, "%d triangles, inside the monster budget of %d" % [tris, BUDGET_TRIS])
	check(verts < VAT_MAX_VERTS, "%d vertices once Godot splits the seams: the far tier can bake it (under %d)" % [verts, VAT_MAX_VERTS])
	var skel := parts[0].get_parent() as Skeleton3D
	check(skel != null and skel.find_bone("mixamorig_Hips") >= 0 and skel.find_bone("mixamorig_RightHand") >= 0,
		"Meshy's own rig, Mixamo-named (Godot turns mixamorig: into mixamorig_; %d bones)" % (skel.get_bone_count() if skel else 0))
	var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer")[0]
	var missing := CLIPS.filter(func(c: String) -> bool: return not ap.has_animation(c))
	check(missing.is_empty(), "the clips are named for the game (%s; missing %s)" % [", ".join(CLIPS), missing])
	var still: Array[String] = []
	var hand := skel.find_bone("mixamorig_RightHand")
	for c: String in CLIPS:
		if not ap.has_animation(c):
			continue
		ap.play(c)
		ap.seek(0.0, true)
		var a := skel.get_bone_global_pose(hand).origin
		ap.seek(ap.get_animation(c).length * 0.5, true)
		var b := skel.get_bone_global_pose(hand).origin
		if a.distance_to(b) < 0.01:
			still.append(c)
	check(still.is_empty(), "every clip moves the hand (still: %s)" % [still])
	check(ap.has_animation("attack") and absf(ap.get_animation("attack").length - 1.2) < 0.05,
		"the attack is one swipe, trimmed from Meshy's 4 s claw flurry (%.2f s)" % ap.get_animation("attack").length)
	var hips := skel.find_bone("mixamorig_Hips")
	ap.play("shamble")
	ap.seek(0.0, true)
	var h0 := skel.get_bone_global_pose(hips).origin
	ap.seek(ap.get_animation("shamble").length * 0.9, true)
	var h1 := skel.get_bone_global_pose(hips).origin
	check(Vector2(h1.x - h0.x, h1.z - h0.z).length() < 0.15, "the shamble is kept in place (Meshy's walks off %.2f m; now %.2f m)" % [2.4, Vector2(h1.x - h0.x, h1.z - h0.z).length()])
	m.queue_free()
	# --- Its EnemyDef: the Hollowed's numbers, its own clips ---
	var same := true
	for k in ["life_mult", "hit_share", "attack_interval", "tell", "attack_range", "speed", "lunge_speed", "radius", "xp_mult"]:
		if not near(float(MESHY.get(k)), float(HOLLOWED.get(k))):
			same = false
	check(same and MESHY.name_id == HOLLOWED.name_id and MESHY.tint == HOLLOWED.tint, "hollowed_meshy plays the Hollowed's numbers, name and tint")
	check(MESHY.walk_anim == &"shamble" and MESHY.attack_anim == &"attack" and MESHY.idle_anim == &"idle" and MESHY.death_anim == &"death",
		"it shambles on Meshy's zombie walk (owner 2026-12-02), strikes with the trimmed claw, idles and dies on its own clips")
	# --- The far tier, baked at import ---
	var want: Dictionary = load("res://tools/vat_descriptors.gd").wanted("res://data/enemies/", Tuning.vat_fps)
	var stale: Array = []
	for path: String in want:
		var text: String = JSON.stringify(want[path], " ", false) + "\n"
		if not FileAccess.file_exists(path) or FileAccess.get_file_as_string(path) != text:
			stale.append(path)
	check(stale.is_empty(), "every far-tier descriptor matches its families and its model's bytes (%d; stale: %s; run tools/bake_vat.gd)" % [want.size(), stale])
	check(not DirAccess.dir_exists_absolute("res://assets/vat") or Array(DirAccess.get_files_at("res://assets/vat")).filter(
		func(f: String) -> bool: return f.ends_with(".res")).is_empty(), "no baked VAT is committed (assets/vat/ holds descriptors only)")
	var bad: Array = []
	for f: String in DirAccess.get_files_at("res://data/enemies/"):
		if not f.ends_with(".tres"):
			continue
		var d: EnemyDef = load("res://data/enemies/" + f)
		if d.vat_path == "":
			continue
		var data: VatData = load(d.vat_path) as VatData
		if data == null or not data.clips.has(String(d.walk_anim)) or not data.clips.has(String(d.attack_anim)) or data.mesh == null \
				or data.mesh.surface_get_array_len(0) != data.vertex_count or data.pos_tex.get_width() != data.vertex_count:
			bad.append(String(d.id))
	check(bad.is_empty(), "each family's far tier imports with its walk and attack clips (bad: %s)" % [bad])
	var mv: VatData = load(MESHY.vat_path)
	check(mv != null and mv.vertex_count == verts, "the Meshy Hollowed's far tier: %d vertices x %d frames" % [mv.vertex_count if mv else 0, mv.pos_tex.get_height() if mv else 0])
	# --- The test flag ---
	var sw := GameData.parse_swaps(PackedStringArray(["swap=hollowed:hollowed_meshy", "swap=hollowed", "swap=rime_caller:nobody"]))
	check(sw == {"hollowed": "hollowed_meshy"}, "`swap=hollowed:hollowed_meshy` parses; a malformed or unknown swap is ignored (%s)" % [sw])
	GameData.set_swaps(sw)
	check(GameData.enemy_def("hollowed").id == &"hollowed_meshy", "with the flag, the Hollowed spawn in the Meshy body")
	# --- It fights on the strip, in the Crowd's loop ---
	var strip := await make_strip("", false)
	var hero := strip.player
	var c := strip.crowd
	var map := strip.get_world_3d().navigation_map
	hero.god = true
	var es: Array[Enemy] = []
	for i in 4:
		var at := c.ground(NavigationServer3D.map_get_closest_point(map, hero.global_position + Vector3(cos(i * 1.6) * 5.0, 0, sin(i * 1.6) * 5.0)))
		es.append(c.spawn_enemy(GameData.enemy_def("hollowed"), at, {"level": 3, "aggro": true}))
	await frames(2)
	check(es.all(func(e: Enemy) -> bool: return e.def == MESHY and not e.is_processing() and c.enemies.has(e)), "four Meshy Hollowed spawn, ticked by the Crowd")
	var t := 0.0
	while t < 8.0 and es.any(func(e: Enemy) -> bool: return e.strikes == 0):
		await frames(1)
		t += 1.0 / 60.0
	check(es.all(func(e: Enemy) -> bool: return e.strikes > 0), "each reaches the hero and strikes (in %.1f s)" % t)
	check(near(es[0].hit_damage, 0.05 * Rules.ref_life(3), 0.01), "a blow is the Hollowed's 5%% of R(3) (%.1f)" % es[0].hit_damage)
	var before := c.corpses.count()
	for e in es:
		c.damage_enemy(e, 1e6, hero)
	var dt := es[0].death_time()
	await frames(int(dt * 60.0) + 30)
	check(c.corpses.count() >= before + 4, "killed, each plays its whole %.1f s death clip and leaves a corpse (%d)" % [dt, c.corpses.count() - before])
	# Owner playtest 2026-12-02: the corpses stood hunched (the death cut at 1.6 s, before Meshy's fall at 2.1 s).
	var baked: Dictionary = c.corpses._baked.get(MESHY.id, {})
	var top := 9.9
	if baked.has("mesh"):
		var box: AABB = baked.rel * (baked.mesh as ArrayMesh).get_aabb()
		top = box.end.y
	check(MESHY.full_death_anim and top < 0.8, "the corpse lies on the ground (its top %.2f m above the feet, under 0.8)" % top)
	# The far tier draws it beyond Tuning.vat_distance.
	c.set_preset("c")
	var far := c.spawn_enemy(MESHY, c.ground(NavigationServer3D.map_get_closest_point(map, hero.global_position + Vector3(0, 0, -(Tuning.vat_distance + 8.0)))), {"level": 3, "aggro": false})
	await frames(10)
	check(far.tier == 1 and c.multimesh(MESHY) != null, "beyond %.0f m it drops to the far tier (tier %d)" % [Tuning.vat_distance, far.tier])
	GameData.set_swaps({})
	strip.queue_free()
	await frames(2)
