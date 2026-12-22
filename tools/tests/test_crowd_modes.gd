extends "res://tools/tests/test_base.gd"
## Every crowd preset switches at run time without errors and does what it claims: AnimationPlayer or
## AnimationTree per enemy (a, a_tree), reduced update rates by distance and visibility (b), the baked
## vertex-animation far tier with near skeletons (c, c_only), no animation (off), and back to a cleanly. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_crowd_modes.tscn

const N := 60
const RUN := 120

func run() -> void:
	Tuning.enemy_health = 1.0e9      # nobody dies here
	Tuning.enemy_speed = 0.4         # and the crowd stays spread out, so every tier and LOD band is in use
	var arena := await make_arena()
	check(arena.play_preset == "b", "the game's default crowd preset is b (AnimationPlayer + LOD), c in reserve")
	arena.player.god = true
	var crowd := arena.crowd
	crowd.respawn = true
	crowd.spawn_ring = Vector2(3.0, 34.0)
	crowd.set_preset("a")
	crowd.spawn(N)
	check(Crowd.PRESET_ORDER.size() == Crowd.PRESETS.size(), "every preset is in the F2 cycle")

	# The baked far-tier data matches its mesh.
	var vat: VatData = load(crowd.def.vat_path)
	var verts: int = vat.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
	check(vat.pos_tex.get_width() == verts and vat.vertex_count == verts, "VAT texture has one column per mesh vertex (%d)" % verts)
	check(vat.clips.has(String(crowd.def.walk_anim)) and vat.clips.has(String(crowd.def.attack_anim)), "VAT has the walk and attack clips")

	for preset in Crowd.PRESET_ORDER + ["a"]:
		crowd.set_preset(preset)
		for e in crowd.enemies:
			e.anim_advances = 0
		await frames(RUN)
		var adv: Array[int] = []
		var trees := 0
		var hidden := 0
		var reduced := 0
		for e in crowd.enemies:
			adv.append(e.anim_advances)
			if e.anim_tree and e.anim_tree.active:
				trees += 1
			if not e.model.visible:
				hidden += 1
			if e.lod_every > 1:
				reduced += 1
		adv.sort()
		var lo: int = adv[0]
		var hi: int = adv[adv.size() - 1]
		var mm := crowd.multimesh()
		var mm_visible := mm.visible_instance_count if mm else 0
		match preset:
			"a":
				check(lo >= RUN - 2, "a: every enemy animates every frame (min %d of %d)" % [lo, RUN])
				check(trees == 0 and hidden == 0 and mm_visible == 0, "a: AnimationPlayers only, all skinned (trees %d, hidden %d, VAT %d)" % [trees, hidden, mm_visible])
			"a_tree":
				check(trees == N, "a_tree: every enemy has an active AnimationTree (%d)" % trees)
				check(lo >= RUN - 2, "a_tree: every tree advances every frame (min %d)" % lo)
			"b":
				check(trees == 0, "b: back on AnimationPlayers")
				check(reduced > 0 and lo <= RUN / 2, "b: far or off-screen enemies update less often (%d reduced, min %d)" % [reduced, lo])
				check(hi >= RUN - 2, "b: near enemies still animate every frame (max %d)" % hi)
			"c":
				check(crowd.vat_count > 0 and crowd.skinned_count > 0, "c: both tiers in use (%d skinned, %d VAT)" % [crowd.skinned_count, crowd.vat_count])
				check(hidden == crowd.vat_count, "c: each far-tier enemy hides its skeleton (%d of %d)" % [hidden, crowd.vat_count])
				var on_screen := 0
				for e in crowd.enemies:
					if e.tier == 1 and crowd.in_view(e.global_position):
						on_screen += 1
				check(mm_visible == on_screen + crowd.vat_shadow_only and on_screen > 0 and mm_visible < crowd.vat_count,
						"c: only far enemies on screen, or whose shadow reaches the screen, are drawn (%d on screen + %d for their shadow, of %d)" % [on_screen, crowd.vat_shadow_only, crowd.vat_count])
				# M0 review: off-screen far enemies lost their shadows. Every far enemy whose shadow falls on screen
				# is drawn, so its shadow stays (and its shadow point is on screen).
				var off := crowd.shadow_offset()
				var shadow_ok := true
				var shadow_cases := 0
				for e in crowd.enemies:
					if e.tier == 1 and not crowd.in_view(e.global_position) and crowd.in_view(e.global_position + off):
						shadow_cases += 1
						if crowd.far_drawn(e.global_position) != 2:
							shadow_ok = false
				check(off.length() > 0.5, "the far tier knows where shadows fall (%.2f m from the feet)" % off.length())
				check(shadow_ok, "c: off-screen far enemies whose shadow is on screen are drawn for it (%d such now)" % shadow_cases)
				var box := crowd.multimesh_instance().custom_aabb
				var all_in := true
				for e in crowd.enemies:
					if e.tier == 1 and crowd.in_view(e.global_position) and not box.grow(0.01).has_point(e.global_position):
						all_in = false
				check(all_in and box.size.x < 80.0 and box.size.z < 80.0, "c: the far-tier batch has a tight bounding box round its drawn instances (%s)" % box.size)
				var cam := arena.rig.camera
				var ahead := cam.global_position - cam.global_transform.basis.z * 20.0
				check(crowd.in_view(ahead - Vector3(0, 1, 0)) and not crowd.in_view(cam.global_position + cam.global_transform.basis.z * 20.0), "the crowd's view test sees ahead, not behind")
			"c_only":
				check(crowd.vat_count > 0 and reduced == 0, "c_only: VAT tier without LOD (%d VAT, %d reduced)" % [crowd.vat_count, reduced])
			"off":
				check(hi == 0, "off: no enemy animates (max %d)" % hi)
		if preset == "a" and crowd.frame > RUN * 2:
			check(crowd.vat_count == 0 and mm_visible == 0 and hidden == 0, "back to a: the far tier is gone and every skeleton shows")
	check(crowd.enemies.size() == N, "no enemy lost while switching (%d)" % crowd.enemies.size())

	## Freed-instance guards (the Act 1 bot runs: a body freed while the Crowd still holds it in a dictionary, a
	## foe slot or a bolt's source must be dropped silently, never throw). Without the guards each case errors on
	## a typed access; the checks passing is the evidence no error landed.
	crowd.set_preset("a")
	var ghost: Enemy = crowd.enemies[1]
	var thall: Enemy = crowd.spawn_minion(crowd.def, Vector3.ZERO, 6, 1)
	var anchor := crowd.enemies[2]
	var victim := crowd.enemies[3]
	var bolt: Enemy = crowd.enemies[4]
	var hostile_foe: Enemy = crowd.enemies[5]
	var bolt_node := Node3D.new()
	bolt_node.name = "TestAllyBolt"
	crowd.add_child(bolt_node)          # in the tree: an orphan Node3D errors in get_global_transform
	thall.foe = ghost
	hostile_foe.foe = ghost             # exercises _hostile_tick's retarget, not only the ally's
	crowd._ally_bolts.append({"node": bolt_node, "pos": victim.global_position, "target": victim,
			"speed": 20.0, "dmg": 1.0, "src": bolt, "left": 0.5})
	ghost.free()
	bolt.free()
	crowd._attackers[ghost] = 0.0
	crowd._hero_targets[ghost] = 0.0
	crowd.pick_foe_for_ally(anchor)
	check(not crowd._attackers.has(ghost) and not crowd._hero_targets.has(ghost),
			"the Crowd's attacker and hero-target dictionaries drop a freed key (pick_foe_for_ally)")
	# (damage_enemy's own freed-source normalization is defense in depth: a freed Node cannot reach its typed
	# Node parameter at all — Godot rejects the argument at the call, even through call() — so the real path is
	# _tick_ally_bolts passing null for a freed src, exercised by the bolt above.)
	await frames(240)
	check(is_instance_valid(thall) and (thall.foe == null or is_instance_valid(thall.foe)),
			"a Thrall's freed foe is dropped by its next tick")
	check(is_instance_valid(hostile_foe) and (hostile_foe.foe == null or is_instance_valid(hostile_foe.foe)),
			"a hostile's freed foe is dropped by its next tick")
	check(crowd._ally_bolts.is_empty() and victim.alive,
			"an ally bolt with a freed source lands on its target without throwing (source guarded)")
	var freed_left := 0
	for e in crowd.enemies:
		if not is_instance_valid(e):
			freed_left += 1
	check(freed_left == 0, "the freed bodies leave the Crowd's lists on its next tick (_sweep_freed in _process)")
