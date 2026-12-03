extends "res://tools/tests/test_base_m2.gd"
## M2's look and the §9 readability rules in the square: the settings exist and hold. The Leeched's eye glow
## (#5fe1ff, the eyes and nothing else) and cold rim; a warm and a rim light on the hero (lighting only him); fog and
## snow thinning within 6 m of the hero; enemy outlines on within 12 m in the Whiteout and off outside it (and off
## without it); item labels drawn on the screen, above the fog, the grade and the bloom; beams without fog; the
## Whiteout toggle and the F9 switch each turning everything of theirs on and off; blood fresh-bright, steaming, gone
## at 30 s; the grade keeps the fire and the blood; the fire is the only warm light. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_look.tscn

const L := preload("res://scripts/world/square_layout.gd")
const HOL := preload("res://data/enemies/hollowed.tres")
const SKEL := preload("res://data/enemies/skeleton_minion.tres")   ## the KayKit minion: eyes as a texture cell (the Rime-Callers' kind)

var sq: Square

func dummy(at: Vector3, life := 1000.0) -> Enemy:
	var map := sq.get_world_3d().navigation_map
	var e := sq.crowd.spawn_enemy(HOL, sq.crowd.ground(NavigationServer3D.map_get_closest_point(map, at)), {"level": 1, "aggro": false})
	e.max_health = life
	e.health = life
	e.move_speed = 0.0
	e.lunge_cd = 1e9
	return e

## Takes a test enemy out of the crowd and frees it.
func remove(e: Enemy) -> void:
	sq.crowd.enemies.erase(e)
	if sq.player.lock_target == e:
		sq.player.lock_target = null
	e.queue_free()

## Everything the Whiteout changes, as a snapshot to compare.
func whiteout_state() -> Dictionary:
	var look := sq.look
	var env := look.env
	return {"fog": env.volumetric_fog_density, "albedo": env.volumetric_fog_albedo, "emission": env.volumetric_fog_emission,
		"moon": look.moon.light_energy, "snow": look.snow_fine.amount_ratio, "snow_big": look.snow_big.amount_ratio,
		"speed": look.snow_fine.speed_scale, "flake": (look.snow_fine.draw_pass_1 as QuadMesh).size.x,
		"clear": look.fog_clear_material.density, "glacier": sq.dressing.glacier_material.get_shader_parameter("brightness"),
		"wound": sq.dressing.glacier_material.get_shader_parameter("wound_glow"), "ambient": env.ambient_light_energy,
		"wind": look.ambience.wind_player.volume_db,
		"gust": float(look.snow_material.get_shader_parameter("gust")),
		"streaks": float(look.drift_materials[0].get_shader_parameter("streaks"))}

func run() -> void:
	sq = await make_square(false)
	var look := sq.look
	var hero := sq.player
	hero.god = true
	place_hero(sq, Vector3(0.5, 0, -24.0), Vector3(0, 0, -1))
	await frames(3)

	# --- The enemies: cyan eyes (#5fe1ff) and a cold rim, from their material ---
	var mats := sq.crowd.materials_for(HOL, "normal")
	var base := mats[0] as ShaderMaterial
	check(mats.size() == 4 and base != null and base.shader == preload("res://systems/look/enemy_night.gdshader"),
		"the Leeched's night materials: base, tell, hit flash, dying")
	check(Tuning.eye_color.to_html(false) == "5fe1ff" and near_color(base.get_shader_parameter("eye_color"), Tuning.eye_color),
		"their eyes glow #5fe1ff (§9)")
	check(float(base.get_shader_parameter("eye_glow")) > Tuning.look_glow_threshold * 3.0, "bright enough to bloom (%.1f against the threshold %.1f)" % [float(base.get_shader_parameter("eye_glow")), Tuning.look_glow_threshold])
	check(float(base.get_shader_parameter("rim")) > 0.0 and near_color(base.get_shader_parameter("rim_color"), Tuning.enemy_rim_color) and Tuning.enemy_rim_color.b > Tuning.enemy_rim_color.r,
		"a cold rim on their silhouette (blue: %s)" % Tuning.enemy_rim_color.to_html(false))
	var tell := mats[1] as ShaderMaterial
	check(float(tell.get_shader_parameter("body_glow")) > 0.0 and near_color(tell.get_shader_parameter("body_color"), Tuning.eye_color)
		and float(tell.get_shader_parameter("eye_glow")) > float(base.get_shader_parameter("eye_glow")),
		"a tell glows cold cyan over the body and the eyes flare (readable at night)")
	check(float((mats[3] as ShaderMaterial).get_shader_parameter("eye_glow")) == 0.0, "the dying lose their eyes")
	var e := dummy(hero.global_position + Vector3(0, 0, -5))
	await frames(2)
	# The Leeched wear the owner's Meshy body (2026-12-02), whose eyes are painted into its texture: a baked mask in its
	# own UVs (tools/bake_eye_mask.gd) lights them, and nothing but the face's two eyes.
	check(HOL.eye_mask != null and base.get_shader_parameter("eye_masked") == true and base.get_shader_parameter("eye_mask") == HOL.eye_mask,
		"the Leeched's eyes are their baked eye mask (%s)" % (HOL.eye_mask.resource_path if HOL.eye_mask else "none"))
	await _check_eye_mask(e)
	var skel_base := sq.crowd.materials_for(SKEL, "normal")[0] as ShaderMaterial
	check(skel_base.get_shader_parameter("eye_masked") != true, "a KayKit body's eyes are its eye texture cell")
	var eye_cell: Vector4 = skel_base.get_shader_parameter("eye_cell") if skel_base.get_shader_parameter("eye_cell") != null else Vector4(0.875, 0.75, 1.0, 1.0)
	var only_eyes := true
	var eyes_found := false
	# Perf part 2: the body itself is one surface (Tuning.enemy_one_surface), so the eyes are found on the same model's
	# merge with one surface per source material, which keeps the "Glow" material; same vertices, same UVs.
	var tmp: Node = SKEL.model_scene.instantiate()
	ModelPrep.merge_skinned(tmp, SKEL.model_scene.resource_path, false)
	tmp.free()
	var src_mesh: Mesh = (ModelPrep._merged.get(SKEL.model_scene.resource_path, {}) as Dictionary).get("mesh", null)
	for s in src_mesh.get_surface_count():
		var uv: PackedVector2Array = src_mesh.surface_get_arrays(s)[Mesh.ARRAY_TEX_UV]
		var inside := 0
		for u in uv:
			if u.x >= eye_cell.x and u.y >= eye_cell.y and u.x <= eye_cell.z and u.y <= eye_cell.w:
				inside += 1
		var mat := src_mesh.surface_get_material(s)
		var is_eyes := mat != null and mat.resource_name == "Glow"
		if is_eyes:
			eyes_found = inside == uv.size()
		elif inside > 0:
			only_eyes = false
	check(eyes_found and only_eyes, "the glowing texture cell is the model's eyes and nothing else")
	var in_cell := func(m: Mesh) -> int:
		var n := 0
		for si in m.get_surface_count():
			for u: Vector2 in m.surface_get_arrays(si)[Mesh.ARRAY_TEX_UV]:
				if u.x >= eye_cell.x and u.y >= eye_cell.y and u.x <= eye_cell.z and u.y <= eye_cell.w:
					n += 1
		return n
	var sk := sq.crowd.spawn_enemy(SKEL, e.global_position + Vector3(2, 0, 0), {"level": 1, "aggro": false})
	await frames(1)
	check(in_cell.call(sk.mesh.mesh) == in_cell.call(src_mesh) and in_cell.call(src_mesh) > 0,
		"the spawned body carries the same eye UVs (%d vertices in the cell)" % in_cell.call(src_mesh))
	sq.crowd.enemies.erase(sk)
	sk.queue_free()
	check(e.mesh.material_override == base, "a spawned Leeched wears the night material")
	# A tell at night.
	e.aggro = true
	e.global_position = hero.global_position + Vector3(0, 0, -1.6)
	var told := false
	for i in 120:
		await frames(1)
		if e.state == Enemy.State.WINDUP:
			told = e.mesh.material_override == tell
			break
	check(told, "winding up a blow, it shows the tell material")

	# --- The hero: a warm light and a cold rim light, lighting only him ---
	check(look.hero_warm != null and look.hero_rim != null and look.hero_warm.light_energy > 0.0 and look.hero_rim.light_energy > 0.0,
		"the hero has a warm light and a rim light (§9)")
	var wc := look.hero_warm.light_color
	var rc := look.hero_rim.light_color
	check(wc.r > wc.b * 2.0 and rc.b > rc.r, "warm (%s) and cold (%s)" % [wc.to_html(false), rc.to_html(false)])
	check(look.hero_warm.light_cull_mask == NightLook.HERO_LAYER and look.hero_rim.light_cull_mask == NightLook.HERO_LAYER and not look.hero_rim.shadow_enabled,
		"both light only the hero's layer (not the snow round him), without shadows")
	var on_layer := true
	for n in hero.find_children("*", "VisualInstance3D", true, false):
		on_layer = on_layer and ((n as VisualInstance3D).layers & NightLook.HERO_LAYER) != 0
	check(on_layer, "the hero's model, mask and gear are on that layer")
	await frames(2)
	var fwd := sq.rig.ground_forward()
	var to_rim := look.hero_rim.global_position - hero.global_position
	var to_warm := look.hero_warm.global_position - hero.global_position
	check(to_rim.dot(fwd) > 1.0 and to_rim.y > 1.5 and to_warm.dot(fwd) < -1.0, "the rim light is behind him (screen up), the warm light in front (towards the camera)")

	# --- Fog and snow thin within 6 m of the hero ---
	check(Tuning.look_clear_radius == 6.0, "the clearing's radius is 6 m (§9)")
	check(look.fog_clear.shape == RenderingServer.FOG_VOLUME_SHAPE_CYLINDER and near(look.fog_clear.size.x, 12.0) and near(look.fog_clear.size.z, 12.0),
		"a fog-clearing volume 6 m round the hero")
	check(near(look.fog_clear_material.density, -look.fog_density() * Tuning.look_clear_share, 0.00001) and look.fog_clear_material.density < 0.0,
		"it takes away %d%% of the fog (density %.4f)" % [int(100 * Tuning.look_clear_share), look.fog_clear_material.density])
	var fc := look.fog_clear.global_position
	check(Vector2(fc.x - hero.global_position.x, fc.z - hero.global_position.z).length() < 0.05, "and follows the hero")
	check(near(float(look.snow_material.get_shader_parameter("clear_radius")), 6.0) and float(look.snow_material.get_shader_parameter("clear_share")) > 0.5,
		"the falling snow thins within 6 m of him too")
	var hp: Vector3 = look.snow_material.get_shader_parameter("hero_pos")
	check(hp.distance_to(hero.global_position) < 0.05, "the snow shader knows where he is")

	# --- The snow pass: three layers of flakes, blowing snow and mist round the hero ---
	check(look.snow_near != null and look.snow_near.get_parent() == sq.rig.camera and look.snow_near.emitting,
		"a near layer of out-of-focus flakes rides in front of the camera")
	check(float(look.snow_near_material.get_shader_parameter("near")) == 1.0 and float(look.snow_material.get_shader_parameter("near")) == 0.0,
		"drawn soft and faint (the main layers stay in focus)")
	var near_hp: Vector3 = look.snow_near_material.get_shader_parameter("hero_pos")
	check(near_hp.distance_to(hero.global_position) < 0.05, "and it knows where he is too")
	check(look.drift_sheets.size() == NightLook.DRIFT_HEIGHTS.size() and look.drift_sheets.all(func(m: MeshInstance3D) -> bool: return m.visible),
		"%d sheets of blowing snow and mist over the ground" % look.drift_sheets.size())
	var ds := look.drift_sheets[0].global_position
	check(Vector2(ds.x - hero.global_position.x, ds.z - hero.global_position.z).length() <= 0.75 and near(ds.y - hero.global_position.y, NightLook.DRIFT_HEIGHTS[0], 0.01),
		"the lowest sheet follows him, %.2f m over the ground" % NightLook.DRIFT_HEIGHTS[0])
	check(look.weather_on, "it snows in the square (no roof)")
	var gm: ShaderMaterial = sq.dressing.ground_material
	check(gm.shader.code.contains("fbmd") and gm.get_shader_parameter("relief") == null and gm.shader.code.contains("uniform float relief = 1.0"), "the snow on the ground has relief (drifts, ripples, grain)")
	check(look.footprints._decals[0].texture_normal != null, "a footprint is pressed in (a normal map)")

	# --- Labels on the screen, beams without fog ---
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var rare := Loot.make_item("wool_hood", "rare", 3, rng)
	var entry := sq.ground.drop(rare, 0, hero.global_position + Vector3(-1.0, 0, -2.0))
	sq.ground.set_labels(true)
	await frames(2)
	var label: Label3D = entry.label
	check(label.layers == GroundItems.SCREEN_LABEL_LAYER and (sq.rig.camera.cull_mask & GroundItems.SCREEN_LABEL_LAYER) == 0,
		"the 3D label is left out of the camera (no fog, grade or bloom on it)")
	check(look.labels != null and look.labels.shown().has(entry), "the label is drawn on the screen instead")
	var label_layer := look.labels.get_parent() as CanvasLayer
	check(label_layer.layer > (look.vignette.get_parent() as CanvasLayer).layer and label_layer.layer < sq.hud.layer,
		"above the 3D world and the vignette, under the HUD")
	check(label.modulate == entry.decision.colour and entry.decision.colour.r > 0.9 and entry.decision.colour.g > 0.8 and entry.decision.colour.b < 0.5,
		"a Rare's label keeps its yellow (Diablo II's colours, exact)")
	var beam := entry.beam as MeshInstance3D
	check(beam != null and (beam.material_override as StandardMaterial3D).disable_fog, "its beam is drawn without fog (§9)")
	check(sq.beam.material.shader.code.contains("fog_disabled"), "Open Vein's beam is drawn without fog too")
	check((sq.feel._bolt_mesh.surface_get_material(0) as StandardMaterial3D).disable_fog, "and Leech Bolt's bolt")

	# --- The Whiteout: everything on, then everything back ---
	var night := whiteout_state()
	check(not Tuning.whiteout and look.outlined == 0, "the Whiteout starts off")
	var near_e := dummy(hero.global_position + Vector3(4, 0, -6))       # 7.2 m
	var far_e := dummy(hero.global_position + Vector3(-2, 0, 15))       # 15.1 m
	await frames(15)
	check(not NightLook.has_outline(near_e) and not NightLook.has_outline(far_e), "no outlines without the Whiteout")
	# Match night lighting to snowfall (owner 2026-12-03): while it snows there is no moon, only a soft top light.
	var moon := look.moon
	check(look.overcast() and moon.rotation_degrees.x < -80.0 and moon.shadow_opacity < 1.0 and moon.light_volumetric_fog_energy == 0.0,
		"snowing: no moon, a soft light from nearly overhead (pitch %.0f, shadow opacity %.2f)" % [moon.rotation_degrees.x, moon.shadow_opacity])
	check(look.hero_radius.visible and look.hero_radius.light_cull_mask != NightLook.HERO_LAYER, "a faint light radius round the hero lights the world")
	Tuning.look_sky = "clear"
	look.apply()
	check(moon.rotation_degrees.x > -70.0 and moon.shadow_opacity == 1.0 and look.snow_fine.amount_ratio == 0.0,
		"a clear night: the moon is back at its angle and no snow falls")
	Tuning.look_sky = "overcast"
	look.apply()
	check(look.snow_fine.amount_ratio == night.snow, "overcast again: the snow falls")
	await press("debug_whiteout")
	await frames(10)
	var wo := whiteout_state()
	check(Tuning.whiteout, "F10 turns the Whiteout on")
	check(near(look.sight_distance() / (3.0 / Tuning.look_fog_density), 0.6, 0.005), "sight falls by 40%% (%.0f m to %.0f m: fog density / 0.6)" % [3.0 / Tuning.look_fog_density, look.sight_distance()])
	check(wo.fog > night.fog and wo.albedo != night.albedo and wo.emission != night.emission, "denser, paler, brighter fog")
	check(wo.snow > night.snow and wo.snow_big > night.snow_big and wo.speed > night.speed and wo.flake > night.flake, "heavier snow: more flakes, bigger, faster")
	check(wo.moon < night.moon and wo.glacier < night.glacier and wo.wound < night.wound, "the moon dims and the glacier and its wound fade behind the storm")
	check(wo.wind > night.wind, "the wind rises")
	check(wo.gust > night.gust and wo.streaks > night.streaks, "the gusts blow harder and more snow blows along the ground")
	check(NightLook.has_outline(near_e) and not NightLook.has_outline(far_e), "an enemy 7 m away has its outline; one 15 m away does not")
	far_e.global_position = hero.global_position + Vector3(-2, 0, 9)
	await frames(10)
	check(NightLook.has_outline(far_e), "walk within 12 m and its outline comes on")
	far_e.global_position = hero.global_position + Vector3(-2, 0, 13)
	await frames(10)
	check(not NightLook.has_outline(far_e), "back past 12 m it goes")
	check(Tuning.whiteout_outline_range == 12.0 and look.outline_material.get_shader_parameter("width") != null
		and look.outline_material.shader.code.contains("fog_disabled"), "outlines: 12 m, drawn without fog")
	# The menu's switch (the pad's way to it) does the same.
	var ov := sq.menu.options
	var wrow: Dictionary = ov.rows_for("gameplay").filter(func(r: Dictionary) -> bool: return r.id == "gameplay/whiteout").front() if not ov.rows_for("gameplay").filter(func(r: Dictionary) -> bool: return r.id == "gameplay/whiteout").is_empty() else {}
	check(not wrow.is_empty() and ov.value(wrow) == true, "Options has the Whiteout switch, and it shows on")
	ov.set_value(wrow, false)
	await frames(10)
	var back := whiteout_state()
	check(not Tuning.whiteout and look.outlined == 0 and not NightLook.has_outline(near_e), "the switch (or F10) turns it off: no outlines")
	var same := true
	for k: String in night:
		if str(night[k]) != str(back[k]):
			same = false
			print("  whiteout left %s at %s (was %s)" % [k, str(back[k]), str(night[k])])
	check(same, "and every value it changed is back to the night's")
	ov.set_value(wrow, true)
	await frames(5)
	check(Tuning.whiteout and look.outlined >= 1, "the switch turns it on too")
	await press("debug_whiteout")
	await frames(5)
	check(not Tuning.whiteout, "and F10 off again")
	remove(near_e)
	remove(far_e)
	remove(e)
	await frames(3)

	# --- F9: the feel pass at night, all on, all off ---
	var target := dummy(hero.global_position + Vector3(0, 0, -7))
	await frames(5)
	hero.skills.cast("leech_bolt", target)
	var lit := false
	var tails := false
	for i in 30:
		await frames(1)
		for l in sq.feel._wisp_lights:
			lit = lit or l.visible
		for t in sq.feel._wisp_tails:
			tails = tails or t.visible
	check(sq.feel.wisps_spawned > 0 and lit and tails, "at night the wisp glows, with a tail and a small red light")
	check(near(Tuning.wisp_scale_night, 1.7) and Tuning.bolt_glow_night > 3.0, "the night restyle's values are in Tuning")
	check(sq.feel.splashes > 0 and sq.feedback.steaming() > 0, "the hit's blood splash steams")
	hero.skills.cast("leech_bolt", target)
	await frames(5)
	await press("toggle_feel")
	await frames(2)
	var none := sq.feel.visible_effects() == 0
	for l in sq.feel._wisp_lights:
		none = none and not l.visible
	check(not Tuning.combat_feel and none, "F9 off: every effect of the pass is gone at once, the night ones too")
	await frames(30)
	hero.skills.cast("leech_bolt", target)
	await frames(20)
	check(sq.feel.visible_effects() == 0 and sq.projectiles.shots.size() == 0, "and none come back while it is off")
	await press("toggle_feel")
	await frames(30)
	var w0 := sq.feel.wisps_spawned
	hero.skills.cast("leech_bolt", target)
	var lit2 := false
	for i in 30:
		await frames(1)
		for l in sq.feel._wisp_lights:
			lit2 = lit2 or l.visible
	check(Tuning.combat_feel and sq.feel.wisps_spawned > w0 and lit2, "F9 on: the night wisp is back")

	# --- Blood on snow: fresh-bright, steaming, the palette's red, gone at 30 s ---
	var fb := sq.feedback
	fb.blood(hero.global_position + Vector3(2, 0, 0), 1.4)
	var i_new := posmod(fb._next_decal - 1, fb.decals().size())
	var dcl := fb.decals()[i_new]
	var fresh := dcl.modulate
	check(dcl.visible and fresh.r > Feedback.BLOOD.r + 0.2 and dcl.emission_energy > 0.0 and fb.steaming() > 0, "fresh blood is brighter, glows faintly and steams")
	fb._process(Tuning.blood_fresh_time + 0.5)
	check(near_color(dcl.modulate, Feedback.BLOOD) and dcl.emission_energy == 0.0 and Feedback.BLOOD.to_html(false) == "8e0f14",
		"after %.0f s it is the palette's #8e0f14" % Tuning.blood_fresh_time)
	fb._process(Tuning.blood_steam_time)
	check(fb.steaming() == 0, "and has stopped steaming")
	fb._process(Tuning.blood_decal_life - Tuning.blood_fresh_time - Tuning.blood_steam_time - 1.0)
	check(dcl.visible, "it is still there just before 30 s")
	fb._process(1.5)
	check(not dcl.visible and Tuning.blood_decal_life == 30.0, "and gone at 30 s (§9)")

	# --- The post: grade, bloom, vignette; the three tones ---
	var env := look.env
	check(env.glow_enabled and env.volumetric_fog_enabled and env.adjustment_enabled and env.adjustment_color_correction == look.lut and env.ssao_enabled,
		"post: bloom, volumetric fog, a colour grade (3D lookup table), SSAO")
	check(float((look.vignette.material as ShaderMaterial).get_shader_parameter("strength")) > 0.0, "and a vignette")
	var red := NightLook.grade(Color(0.557, 0.059, 0.078), 1.0)
	var fire := NightLook.grade(Color(1.0, 0.54, 0.16), 1.0)
	var grey := NightLook.grade(Color(0.5, 0.5, 0.5), 1.0)
	check(near_color(red, Color(0.557, 0.059, 0.078), 0.02) and near_color(fire, Color(1.0, 0.54, 0.16), 0.02), "the grade keeps the blood and the fire")
	check(grey.b > grey.r + 0.05, "and pulls the rest towards the cold (grey 0.5 -> %s)" % grey.to_html(false))
	check(env.background_color.to_html(false) == "0b0f17", "the night is #0b0f17")
	# The fire is the only warm light (the hero's warm light reaches only him).
	var warm: Array[String] = []
	for n in sq.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		var c := l.light_color
		if c.r > 0.8 and c.g > 0.3 and c.g < 0.75 and c.b < 0.4 and l.light_cull_mask != NightLook.HERO_LAYER:
			warm.append(String(l.name))
	check(warm == ["FireLight"], "the fire is the only warm light (%s)" % str(warm))
	check(look.ambience.started.has("amb_fire") and look.ambience.started.has("amb_wind") and SoundBank.SLOTS.amb_fire.get("loop", false),
		"the fire crackles and the wind blows (two looping sound slots, code-made stand-ins)")
	var ls := SoundBank.loop_stream("amb_wind") as AudioStreamWAV
	check(ls != null and ls.loop_mode == AudioStreamWAV.LOOP_FORWARD and ls.loop_end > 0, "the ambience loops")

	# --- Footprints in the snow (M2's first cut, built) ---
	var fp := look.footprints
	place_hero(sq, Vector3(0.5, 0, -14.0), Vector3(0, 0, -1))
	await frames(3)
	var p0 := fp.placed
	var plants0 := hero.steps
	var start := hero.global_position
	var dir := Vector3(0, 0, -1)
	hero.scripted_stick = Vector2(dir.dot(sq.rig.ground_right()), -dir.dot(sq.rig.ground_forward())).normalized()
	await frames(60)
	hero.scripted_stick = Vector2.ZERO
	var walked := Vector2(hero.global_position.x - start.x, hero.global_position.z - start.z).length()
	var made := fp.placed - p0
	check(made == hero.steps - plants0 and made >= 2, "walking %.1f m leaves %d boot prints, one per foot plant (%d plants)" % [walked, made, hero.steps - plants0])
	var on_path := true
	var sides: Array[float] = []
	for d: Decal in fp.get_children():
		if d.visible:
			var off := d.global_position.x - start.x
			on_path = on_path and absf(off) < 0.6 and d.global_position.z <= start.z + 0.1
			sides.append(signf(off - (hero.global_position.x - start.x) * 0.5))
	check(on_path and sides.has(1.0) and sides.has(-1.0), "they lie along the line he walked, left and right of it")
	var newest: Decal = fp.get_child((fp._next - 1 + fp.pool_size()) % fp.pool_size())
	check(near(fp.newest_life(), Tuning.footprint_life) or fp.newest_life() > Tuning.footprint_life - 1.5, "a print lasts %.0f s at night" % Tuning.footprint_life)
	var ang := Vector3(0, 0, -1).rotated(Vector3.UP, newest.rotation.y)
	check(ang.dot(dir) > 0.9, "its toe points the way he walked")
	for i in 300:
		fp.place(hero.global_position, dir)
	check(fp.pool_size() == Tuning.footprint_pool and fp.showing() <= Tuning.footprint_pool, "a long walk reuses the pool (%d decals)" % fp.pool_size())
	look.set_whiteout(true)
	fp.place(hero.global_position, dir)
	check(near(fp.newest_life(), Tuning.whiteout_footprint_life) and Tuning.whiteout_footprint_life < Tuning.footprint_life,
		"in the Whiteout the storm fills a print in after %.0f s" % Tuning.whiteout_footprint_life)
	look.set_whiteout(false)
	fp.update(hero, Tuning.footprint_life + 0.1)
	check(fp.showing() == 0, "and every print is gone once its time is up")
	sq.queue_free()
	await frames(2)

## Every point of the Meshy body that the mask lights lies within the eye discs on the front of the face (rest pose),
## and both eyes are lit. Points: each triangle's corners and centre.
func _check_eye_mask(e: Enemy) -> void:
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/art/creatures.json"))
	var eyes: Dictionary = {}
	for c: Dictionary in cfg.creatures:
		if c.id == "hollow_meshy":
			eyes = c.eyes
	var img: Image = HOL.eye_mask.get_image()
	if img.is_compressed():
		img.decompress()
	var r := float(eyes.radius)
	var stray := 0
	var lit := [0, 0]
	var m: Node3D = HOL.model_scene.instantiate()
	var mi: MeshInstance3D = m.find_children("*", "MeshInstance3D")[0]
	for si in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for t in range(0, idx.size(), 3):
			var pts := [[v[idx[t]], uv[idx[t]]], [v[idx[t + 1]], uv[idx[t + 1]]], [v[idx[t + 2]], uv[idx[t + 2]]],
				[(v[idx[t]] + v[idx[t + 1]] + v[idx[t + 2]]) / 3.0, (uv[idx[t]] + uv[idx[t + 1]] + uv[idx[t + 2]]) / 3.0]]
			for pt: Array in pts:
				var p: Vector3 = pt[0]
				var u: Vector2 = pt[1]
				var val := img.get_pixel(clampi(int(u.x * img.get_width()), 0, img.get_width() - 1), clampi(int(u.y * img.get_height()), 0, img.get_height() - 1)).r
				if val < 0.5:
					continue
				var best := 1e9
				var which := 0
				for k in (eyes.centres as Array).size():
					var c: Array = eyes.centres[k]
					var d := Vector2(p.x, p.y).distance_to(Vector2(float(c[0]), float(c[1])))
					if d < best:
						best = d
						which = k
				if best > r * 1.5 or p.z < float(eyes.min_z):
					stray += 1
				else:
					lit[which] += 1
	m.free()
	check(stray == 0 and lit[0] > 0 and lit[1] > 0, "the mask lights both eyes (%d, %d points) and nothing else on the body (%d stray)" % [lit[0], lit[1], stray])
	check(e.mesh.material_override != null, "the Meshy Leeched wears a material (%s)" % e.mesh.material_override)
