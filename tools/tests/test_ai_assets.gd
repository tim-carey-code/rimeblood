extends "res://tools/tests/test_base_m4a.gd"
## M4a's AI-made files (the owner's Gemini images, assets/art/ai/, every one logged in assets/AI_ASSETS.md and
## assets/CREDITS.md): each loads at the size the game uses; the icon switch (Tuning.ai_icons, Options) works both ways
## and falls back to the pipeline's icon; the Meshy hero (2026-12-02) has no inner hood or mantle slot (the porcelain face texture, mask_face.png,
## is retired with the porcelain mask); the beaked mask (the owner's Meshy model) wears its texture with the self-light following it, and its coal breathes; armour leaves his texture as it is; the ward banner prop stands on the
## navmesh in Saltwick Hold without blocking it. M4e: each of the owner's Meshy props (assets/art/props/ai/, made by
## tools/art/build_ai_props.py) loads, stays inside its triangle budget, matches its manifest and has its AI_ASSETS row;
## M4e town dressing: every one of them is set down somewhere (the layouts' ai_props, the great hearth at the mill's fire,
## the ward stone at each waypoint), each placed one has its collider in its zone scene, and Saltwick draws its props in
## their textured look with the stash chest on the stash's spot, which the hero still reaches. Prop plan batch 1
## (2026-12-03): the owner's 10 TRELLIS stones and rocks are in the same manifest (each in its own budget; the rocks and
## the cliff block share one atlas, the standing stones another), and the dressing draws them in place of the Kenney
## ones: the waypoint ring's standing stones, the rocks (one surface per slot in a merged cell), the cliff block, the cairn.
## Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_ai_assets.tscn

const ICONS := {"gutting_lancet": Vector2i(48, 96), "skinning_knife": Vector2i(48, 96), "hatchet": Vector2i(48, 144),
	"wool_hood": Vector2i(96, 96), "quilted_coat": Vector2i(96, 144), "mittens": Vector2i(96, 96), "fur_boots": Vector2i(96, 96),
	"rope_belt": Vector2i(96, 48)}

func run() -> void:
	_files()
	_meshy_props()
	_icons()
	var w := await make_world()
	_hero(w)
	await _banner(w)
	await _placed(w)
	Tuning.ai_icons = true
	Tuning.hero_cloth_ai = true

func _files() -> void:
	var ok := true
	var bad: Array[String] = []
	for id: String in ICONS:
		var t: Texture2D = load("res://assets/art/ai/icons/%s.png" % id)
		var pipe: Texture2D = load("res://assets/art/icons/%s.png" % id)
		if t == null or Vector2i(t.get_width(), t.get_height()) != ICONS[id] or pipe == null or Vector2i(pipe.get_width(), pipe.get_height()) != ICONS[id]:
			ok = false
			bad.append(id)
	check(ok, "the 8 AI icons load at their inventory sizes, the same as the pipeline's (%s)" % ", ".join(bad))
	var keyed := true
	for id: String in ICONS:
		var img := (load("res://assets/art/ai/icons/%s.png" % id) as Texture2D).get_image()
		keyed = keyed and img.get_pixel(0, 0).a < 0.05 and img.get_pixel(img.get_width() - 1, img.get_height() - 1).a < 0.05
	check(keyed, "their white backgrounds are keyed out (corners transparent)")
	var mask: Texture2D = load("res://assets/art/ai/mask_face.png")
	var wool: Texture2D = load("res://assets/art/ai/cloth_wool.png")
	var banner: Texture2D = load("res://assets/art/ai/ward_banner.png")
	check(mask and mask.get_width() == 512 and mask.get_height() == 512, "the mask face texture loads (512 x 512)")
	check(wool and wool.get_width() == 256 and wool.get_height() == 256, "the wool detail loads (256 x 256)")
	var wi := wool.get_image()
	var edge_diff := 0.0
	for y in 256:
		edge_diff = maxf(edge_diff, absf(wi.get_pixel(0, y).r - wi.get_pixel(255, y).r))
	check(edge_diff < 0.35, "the wool tiles: its left and right edges meet (largest step %.2f)" % edge_diff)
	check(banner and banner.get_width() == 512, "the ward banner's canvas loads (512 wide)")
	var bi := banner.get_image()
	var hem_open := 0
	for x in range(0, bi.get_width(), 8):
		if bi.get_pixel(x, bi.get_height() - 4).a < 0.1:
			hem_open += 1
	check(hem_open > 10 and bi.get_pixel(bi.get_width() / 2, bi.get_height() / 3).a > 0.9, "the banner's torn hem is cut out (alpha) and its middle is solid")
	check(not FileAccess.file_exists("res://assets/art/ai/cloth_leather.png"), "the leather swatch (made, not used: its repeat shows) is not in the repo")

func _meshy_props() -> void:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/props/ai/manifest.json"))
	var log_text := FileAccess.get_file_as_string("res://assets/AI_ASSETS.md")
	var credits := FileAccess.get_file_as_string("res://assets/CREDITS.md")
	check(man != null and man.size() == 18, "the 8 Meshy and 10 TRELLIS props are in their manifest")
	for id: String in man:
		var e: Dictionary = man[id]
		var tool := str(e.get("tool", "meshy"))
		var px := int(e.texture.px) if not e.texture.has("atlas") else int(e.texture.atlas_px[0])
		var scene: PackedScene = load("res://assets/art/props/ai/%s.glb" % id)
		var tex: Texture2D = load("res://assets/art/props/ai/%s" % str(e.texture.file))
		var tris := 0
		var top := 0.0
		if scene:
			var n := scene.instantiate()
			for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				for k in mi.mesh.get_surface_count():
					var arr := mi.mesh.surface_get_arrays(k)
					var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
					tris += idx.size() / 3 if idx.size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
				top = maxf(top, mi.get_aabb().end.y)
			n.free()
		var budget := int(e.budget)
		check(scene != null and tris == int(e.tris) and tris <= budget and absf(top - float(e.size_m[1])) < 0.02,
			"%s prop %s loads: %d triangles (manifest %d, budget %d), %.2f m tall" % [tool.capitalize(), id, tris, int(e.tris), budget, top])
		var textured := scene != null
		if scene:
			var n2 := scene.instantiate()
			for mi: MeshInstance3D in n2.find_children("*", "MeshInstance3D", true, false):
				for k in mi.mesh.get_surface_count():
					var sm := mi.mesh.surface_get_material(k) as BaseMaterial3D
					textured = textured and sm != null and sm.albedo_texture != null and sm.albedo_texture.get_width() == px
			n2.free()
		check(textured and tex != null and tex.get_width() <= 1024, "it is textured by default: every slot carries its graded texture (%d px%s)" % [
			px, (", atlas " + str(e.texture.atlas)) if e.texture.has("atlas") else ""])
		# Owner playtest 2026-12-03: in the world each one wears the kit's night shader over its own texture (plain lit
		# materials went black at night), lifted by its slot's gain and shared between instances.
		var night_ok := scene != null
		if scene:
			var dz := ZoneDressing.new()
			var a := AI_PROPS.instance(id, Vector2.ZERO, 0.0)
			var b := AI_PROPS.instance(id, Vector2(3, 0), 0.0)
			dz.ai_look(a)
			dz.ai_look(b)
			var mis_a := a.find_children("*", "MeshInstance3D", true, false)
			var mis_b := b.find_children("*", "MeshInstance3D", true, false)
			for j in mis_a.size():
				var mi: MeshInstance3D = mis_a[j]
				for k in mi.mesh.get_surface_count():
					var o := mi.get_surface_override_material(k) as ShaderMaterial
					var sm := mi.mesh.surface_get_material(k) as BaseMaterial3D
					night_ok = night_ok and o != null and o.shader.resource_path.ends_with("look/prop.gdshader") \
						and o.get_shader_parameter("albedo_tex") == sm.albedo_texture \
						and is_equal_approx(float(o.get_shader_parameter("darken")), float(Tuning.ai_prop_gain.get(sm.resource_name, 1.6))
							* float(Tuning.ai_atlas_gain.get(str(e.texture.get("atlas", "")), 1.0))) \
						and (mis_b[j] as MeshInstance3D).get_surface_override_material(k) == o
			a.free()
			b.free()
			dz.free()
		check(night_ok, "in the world it wears the kit's night shader over its texture, lifted by its slot's gain, one material per slot")
		var row := "`assets/art/props/ai/%s.glb`" % id
		check(log_text.contains(row) and credits.contains(row), "it has its AI_ASSETS.md and CREDITS.md rows")

func _icons() -> void:
	var it := Item.make_equip("hatchet")
	Tuning.ai_icons = true
	var a := ItemIcons.texture(it)
	Tuning.ai_icons = false
	var b := ItemIcons.texture(it)
	Tuning.ai_icons = true
	var c := ItemIcons.texture(it)
	check(a and a.resource_path.ends_with("ai/icons/hatchet.png") and b and b.resource_path == "res://assets/art/icons/hatchet.png" and c == a,
		"the icon switch works both ways: the AI set on, the pipeline's set off, and back")
	var staff := Item.make_equip("driftwood_staff")
	check(ItemIcons.texture(staff) == null, "a base with no icon in either set keeps the drawn shape")

func _hero(w: Overworld) -> void:
	var hero := w.player
	var mask: MeshInstance3D = hero.find_children("Mask", "MeshInstance3D", true, false)[0]
	var face := mask.get_surface_override_material(0) as StandardMaterial3D
	check(face and face.albedo_texture != null and face.emission_enabled and face.emission_texture == face.albedo_texture,
		"the mask (the owner's Meshy model) wears its texture, its faint self-light following it so the lenses stay dark")
	check(mask.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV, "the pipeline gives the mask a UVMap")
	var coal_ok := false
	for k in mask.mesh.get_surface_count():
		var m := mask.mesh.surface_get_material(k)
		if m and m.resource_name == "mask_coal":
			var o := mask.get_surface_override_material(k) as ShaderMaterial
			coal_ok = o != null and o.shader.resource_path.ends_with("mask_coal.gdshader") and float(o.get_shader_parameter("energy")) == Tuning.hero_coal_glow
	check(coal_ok, "the breathing-coal in the beak glows with its slow breath (mask_coal.gdshader)")
	var slots := []
	for mi: MeshInstance3D in hero.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(k)
			if m:
				slots.append(m.resource_name)
	check(not slots.has("hood_inner") and not slots.has("mantle"),
		"the owner's Meshy hero carries his hood and fur mantle in his own texture (no inner hood or wool-detail mantle slot)")
	# Tints still change only their own slot with the textures on.
	var st := hero.state
	var coat := st.new_item(Item.make_equip("quilted_coat", "rare", 5))
	st.equip(coat, "body")
	st.gear_changed()
	var coat_tinted := false
	for mi: MeshInstance3D in hero.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(k)
			if m and m.resource_name == "coat" and mi.get_surface_override_material(k) != null:
				coat_tinted = true
	check(not coat_tinted and mask.get_surface_override_material(0) != null, "a Rare coat leaves the Meshy hero's coat as it is, and the mask keeps its metal")

func _banner(w: Overworld) -> void:
	var d: ZoneDressing = w.current.dressing
	check(d.banners.size() == 2, "two ward banners stand in Saltwick Hold")
	var map := w.get_world_3d().navigation_map
	var all_ok := true
	for b in d.banners:
		var q := NavigationServer3D.map_get_closest_point(map, b.global_position)
		var on := Vector2(q.x - b.global_position.x, q.z - b.global_position.z).length() < 0.6
		var around := true
		for k in 4:
			var a := TAU * k / 4.0
			var p := b.global_position + Vector3(cos(a), 0, sin(a)) * 1.5
			around = around and reachable(w, w.current.start_point(), p)
		var cloth := false
		for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			for k in mi.mesh.get_surface_count():
				var o := mi.get_surface_override_material(k) as StandardMaterial3D
				if o and o.albedo_texture and o.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
					cloth = true
		var blocks := b.find_children("*", "CollisionObject3D", true, false).size() > 0
		all_ok = all_ok and on and around and cloth and not blocks
		if not (on and around and cloth and not blocks):
			print("banner %s: on %s around %s cloth %s blocks %s" % [b.global_position, on, around, cloth, blocks])
	check(all_ok, "each stands on the navmesh, walkable all round (no collider), its cloth the AI canvas alpha-cut")
	# The hero walks right past one.
	var b0 := d.banners[0]
	w.put_hero(b0.global_position + Vector3(-3, 0, 0))
	var past := await walk_to(w, b0.global_position + Vector3(3, 0, 0.3), 1.0, 6.0)
	check(past, "the hero walks past a banner without being stopped")

const AI_PROPS := preload("res://scripts/world/ai_props.gd")

## Prop plan batch 1: the dressing draws the TRELLIS stones and rocks from their glbs (no Kenney stand-in), shared per atlas.
func _batch1(d: ZoneDressing, used: Dictionary) -> void:
	var ring: Array = d.waypoint_fire.get_children().filter(func(n: Node) -> bool: return str(n.name).begins_with("Ring"))
	var kinds := {}
	for n: Node in ring:
		kinds[str(n.name).get_slice("standing_stone_", 1).left(1)] = true
	check(ring.size() == 5 and kinds.keys() == ["a", "c"], "Saltwick's waypoint ring is five of the owner's two tall standing stones, a and c (%d: %s)" % [ring.size(), ", ".join(kinds.keys())])
	var boulder := d.find_children("standing_stone_b*", "Node3D", false, false)
	check(boulder.size() == 1, "the broad standing stone (b) stands in Saltwick's market as a carved boulder")
	var squash_ok := true
	for m: String in ["ai/rock_large_a", "ai/rock_large_b"]:
		squash_ok = squash_ok and is_equal_approx(float(ZoneDressing.AI_SQUASH.get(m, 1.0)), 0.7)
	check(squash_ok, "the large rocks merged on the shoulders and the road are squashed to 0.7 of their height")
	var from_glb := true
	var mats := {}
	for id: String in ["standing_stone_a", "standing_stone_b", "standing_stone_c", "rock_large_a", "rock_large_b", "rock_tall_a",
			"rock_tall_b", "rock_tall_c", "cliff_block", "event_cairn"]:
		from_glb = from_glb and ZoneDressing.has_ai(id)
		for part: Array in d.kit("ai/" + id):
			var mesh: Mesh = part[0]
			for k in mesh.get_surface_count():
				var m := mesh.surface_get_material(k) as ShaderMaterial
				from_glb = from_glb and m != null and bool(m.get_shader_parameter("use_texture"))
				if id.begins_with("rock") or id == "cliff_block":
					mats[m] = true
		used[id] = true
	check(from_glb, "the 10 TRELLIS props draw from their glbs in the night look (not the Kenney stand-ins)")
	check(mats.size() <= 2, "the rocks and the cliff block share their atlas: %d materials for all six (one per slot)" % mats.size())
	var lip := d.get_node_or_null("CliffLip")
	check(lip != null and lip.get_children().any(func(n: Node) -> bool: return str(n.name).begins_with("rock_")),
		"Saltwick's cliff lip is the owner's rocks")
	var cairn := load("res://scripts/world/zones/drift_road_layout.gd").new() as ZoneLayout
	check(str(cairn.event.get("id", "")) == "keep_the_cairn_lit" and ZoneDressing.has_ai("event_cairn"), "Drift Road's Keep the Cairn Lit has the owner's cairn")

func _placed(w: Overworld) -> void:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/props/ai/manifest.json"))
	var used := {"great_hearth": true, "ward_stone": true}     # the mill's great fire and every waypoint (zone_dressing.gd)
	var cols_ok := true
	for zid: String in ["saltwick", "drift_road", "frostgate_mill"]:
		var lay: ZoneLayout = load("res://scripts/world/zones/%s_layout.gd" % zid).new()
		var scene := (load("res://scenes/zones/%s.tscn" % zid) as PackedScene).instantiate()
		for i in lay.ai_props.size():
			var ap: Dictionary = lay.ai_props[i]
			used[ap.id] = true
			var body := scene.get_node_or_null("NavRegion/AIProp%02d_%s" % [i, ap.id])
			if man.get(ap.id) == null or AI_PROPS.collider(ap).is_empty() or body == null:
				cols_ok = false
				print("Meshy prop %s in %s: manifest %s, collider node %s" % [ap.id, zid, man.has(ap.id), body != null])
		scene.free()
	check(cols_ok, "every Meshy prop a layout sets down has its manifest row and its collider in the zone scene")
	var d: ZoneDressing = w.current.dressing
	_batch1(d, used)
	check(man.keys().all(func(id: String) -> bool: return used.has(id)), "all 18 AI props stand somewhere in the world (%s)" % ", ".join(used.keys()))
	var chest: Node3D = null
	var textured := d.ai_nodes.size() == w.current.layout.ai_props.size()
	for n in d.ai_nodes:
		if str(n.name).begins_with("stash_chest"):
			chest = n
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var m := mi.mesh.surface_get_material(0) as BaseMaterial3D
			var o := mi.get_surface_override_material(0) as ShaderMaterial
			textured = textured and m != null and m.albedo_texture != null and o != null \
				and o.get_shader_parameter("albedo_tex") == m.albedo_texture
	check(textured, "Saltwick draws its %d Meshy props in their own textured look (through the kit's night shader)" % d.ai_nodes.size())
	var stash := w.current.place("Stash").global_position
	check(chest != null and Vector2(chest.global_position.x - stash.x, chest.global_position.z - stash.z).length() < 1.0
			and d.get_node_or_null("Market/StashChest") == null, "the Meshy chest stands at the stash's spot (the grey box is gone)")
	check(reachable(w, w.current.start_point(), stash), "the hero still reaches the stash")
