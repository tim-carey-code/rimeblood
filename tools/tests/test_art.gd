extends "res://tools/tests/test_base_m2.gd"
## M3, the art route (GAME_PLAN "M3: art route trial"), in the game, headless (no Blender): the pipeline's hero
## (assets/art/hero/leechwright.glb) has its hand and head sockets and every clip the game needs, each moving the
## skeleton, and Godot imports exactly what assets/art/manifest.json says (bones, material slots, clip lengths); the
## hero replaces the stand-in in the strip and the square; the 3 weapons and the helm go on the right bones and come
## off cleanly when equipped and removed through the inventory (mouse); the armour tints change only their slots,
## by tier and quality; the inventory shows the pipeline's icons; the Sledge-Hound's clips each move its skeleton;
## the hound viewer selects every clip by its key and the code-driven chain lash runs. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_art.tscn

const L := preload("res://scripts/world/square_layout.gd")
const HERO := "res://assets/art/hero/leechwright.glb"
const HOUND := "res://assets/art/hound/sledge_hound.glb"
const MANIFEST := "res://assets/art/manifest.json"
const M3_ICONS := {"gutting_lancet": Vector2i(1, 2), "skinning_knife": Vector2i(1, 2), "hatchet": Vector2i(1, 3), "wool_hood": Vector2i(2, 2),
	"quilted_coat": Vector2i(2, 3), "mittens": Vector2i(2, 2), "fur_boots": Vector2i(2, 2), "rope_belt": Vector2i(2, 1)}

var manifest: Dictionary

func _init() -> void:
	watchdog_s = 240.0

func run() -> void:
	manifest = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	check(manifest != null and manifest.has("glb") and manifest.has("icons"), "the pipeline's manifest is committed and reads")
	await _hero_model()
	await _hound_model()
	await _hero_in_game()
	await _footsteps()
	await _viewer()

# --- Helpers ------------------------------------------------------------------------------------------------

func _pose(sk: Skeleton3D) -> Array:
	var out := []
	for i in sk.get_bone_count():
		out.append(sk.get_bone_pose(i))
	return out

## The largest change of any bone's rotation (rad) or position (m) between two poses.
func _moved(a: Array, b: Array) -> float:
	var m := 0.0
	for i in a.size():
		var ta: Transform3D = a[i]
		var tb: Transform3D = b[i]
		m = maxf(m, ta.basis.get_rotation_quaternion().angle_to(tb.basis.get_rotation_quaternion()))
		m = maxf(m, ta.origin.distance_to(tb.origin))
	return m

## Plays every clip of `ap` and returns {clip: the most any bone moved across 8 samples}.
func _clip_motion(ap: AnimationPlayer, sk: Skeleton3D) -> Dictionary:
	var out := {}
	for c: StringName in ap.get_animation_list():
		if String(c) == "RESET":
			continue
		ap.play(c)
		ap.seek(0.0, true)
		var first := _pose(sk)
		var most := 0.0
		var len := ap.get_animation(c).length
		for k in range(1, 9):
			ap.seek(len * k / 8.0 - 0.001, true)
			most = maxf(most, _moved(first, _pose(sk)))
		out[String(c)] = most
	return out

func _surface_materials(root: Node) -> Dictionary:
	var out := {}
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var names := []
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			names.append(m.resource_name if m else "")
		out[String(mi.name)] = names
	return out

## The imported scene against the manifest's entry: bones (in order), meshes and material slots, clips and lengths.
func _matches_manifest(key: String, root: Node, sk: Skeleton3D, ap: AnimationPlayer) -> void:
	var m: Dictionary = manifest.glb[key]
	var bones := []
	if sk:
		for i in sk.get_bone_count():
			bones.append(sk.get_bone_name(i))
	check(bones == m.joints, "%s: Godot's skeleton has the manifest's %d bones, in order" % [key, (m.joints as Array).size()])
	check(_surface_materials(root) == m.meshes, "%s: the meshes and material slots are the manifest's (%s)" % [key, str(m.meshes.keys())])
	var lens_ok := true
	var names := []
	if ap:
		for c: StringName in ap.get_animation_list():
			if String(c) != "RESET":
				names.append(String(c))
				lens_ok = lens_ok and m.animations.has(String(c)) and absf(ap.get_animation(c).length - float(m.animations[String(c)])) < 0.02
	names.sort()
	var want: Array = m.animations.keys()
	want.sort()
	check(names == want and lens_ok, "%s: the clips and their lengths are the manifest's (%s)" % [key, ", ".join(want)])

# --- The hero's model ---------------------------------------------------------------------------------------

func _hero_model() -> void:
	var root: Node3D = (load(HERO) as PackedScene).instantiate()
	add_child(root)
	await frames(1)
	var sk: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = root.find_children("*", "AnimationPlayer", true, false)[0]
	_matches_manifest("hero/leechwright.glb", root, sk, ap)
	for pair in [["socket_hand_r", "hand_r"], ["socket_hand_l", "hand_l"], ["socket_head", "Head"]]:
		var i := sk.find_bone(pair[0])
		check(i >= 0 and sk.get_bone_name(sk.get_bone_parent(i)) == pair[1], "the hero has a %s socket on the %s bone" % [pair[0], pair[1]])
	# a socket sits in the palm, near its hand bone; the head socket at the crown
	var hr := sk.get_bone_global_rest(sk.find_bone("hand_r")).origin
	var sr := sk.get_bone_global_rest(sk.find_bone("socket_hand_r")).origin
	check(hr.distance_to(sr) > 0.04 and hr.distance_to(sr) < 0.16, "the right-hand socket sits in the palm (%.3f m from the wrist)" % hr.distance_to(sr))
	var sh := sk.get_bone_global_rest(sk.find_bone("socket_head")).origin
	check(sh.y > 2.15 and sh.y < 2.4, "the head socket is at the crown of the 2.25 m hero (%.2f m)" % sh.y)
	var fwd := sk.get_bone_global_rest(sk.find_bone("socket_hand_r")).basis.y.normalized()
	check(fwd.z > 0.8, "a blade on the right-hand socket points forward from the fist in the rest pose (y axis %s)" % str(fwd))
	var motion := _clip_motion(ap, sk)
	var missing := []
	for c: StringName in Player.CLIPS:
		if not motion.has(String(c)):
			missing.append(String(c))
	check(missing.is_empty(), "the hero has every clip the game plays: %s (missing: %s)" % [", ".join(Player.CLIPS), str(missing)])
	for c: String in ["idle", "run", "cast", "attack", "hit", "death"]:
		check(motion.get(c, 0.0) > 0.05, "the hero's %s clip moves the skeleton (most %.2f)" % [c, motion.get(c, 0.0)])
	var mask := root.find_children("Mask", "MeshInstance3D", true, false)
	check(mask.size() == 1, "the mask is one mesh")
	var mats := _surface_materials(root)
	check(mats.get("Mask", []) == ["mask", "mask_coal"] and mats.get("Body", []) == ["coat", "gloves", "boots", "belt", "hood"],
		"the mask (the owner's Meshy model) has its textured metal and its coal; the body the four tint slots and the hood")
	var mm := (mask[0] as MeshInstance3D).mesh
	var metal: StandardMaterial3D = mm.surface_get_material(0)
	check(metal and metal.albedo_texture != null and not metal.emission_enabled,
		"the mask (the owner's Meshy model) carries its own texture and no glow of its own (the lenses are dark in it)")
	var tris := 0
	for k in mm.get_surface_count():
		tris += (mm.surface_get_array_index_len(k) if mm.surface_get_array_index_len(k) > 0 else mm.surface_get_array_len(k)) / 3
	check(tris > 800 and tris < 4100, "the mask keeps its detail within its budget (%d triangles)" % tris)
	var body_mesh := (root.find_children("Body", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	var body_tris := 0
	for k in body_mesh.get_surface_count():
		body_tris += body_mesh.surface_get_array_index_len(k) / 3
	check(body_tris + tris < 15100, "the whole hero is within its 15,000-triangle budget (%d)" % (body_tris + tris))
	check(body_mesh.get_aabb().end.y > 2.15 and body_mesh.get_aabb().end.y < 2.35, "the hero stands 2.25 m to the hood's peak (%.2f m)" % body_mesh.get_aabb().end.y)
	# sheet 13's beak: the mask reaches well forward of the face (the silhouette that reads from above)
	var box := mm.get_aabb()
	check(box.size.z > 0.3, "the beak stands out from the face (the mask is %.2f m deep)" % box.size.z)
	var coal := mm.surface_get_material(1) as StandardMaterial3D
	check(coal and coal.emission_enabled, "the breathing-coal in the beak carries its glow")
	root.queue_free()
	await frames(1)

# --- The hound's model --------------------------------------------------------------------------------------

func _hound_model() -> void:
	var root: Node3D = (load(HOUND) as PackedScene).instantiate()
	add_child(root)
	await frames(1)
	var sk: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = root.find_children("*", "AnimationPlayer", true, false)[0]
	_matches_manifest("hound/sledge_hound.glb", root, sk, ap)
	var motion := _clip_motion(ap, sk)
	for c: String in ["idle", "run", "walk", "bite", "hit", "death", "pounce"]:
		check(motion.get(c, 0.0) > 0.05, "the Sledge-Hound's %s clip plays and moves the skeleton (most %.2f)" % [c, motion.get(c, 0.0)])
	check(sk.find_bone("socket_chain") >= 0 and sk.find_bone("socket_jaw") >= 0, "the hound has its chain and jaw sockets")
	var body: MeshInstance3D = root.find_children("HoundBody", "MeshInstance3D", true, false)[0]
	var h := body.get_aabb().size.y
	check(h > 2.3 and h < 3.2, "the hound is boss-sized: %.2f m tall (the hero is about 1.9 m with his hood)" % h)
	root.queue_free()
	await frames(1)

# --- The hero in the game, gear through the inventory --------------------------------------------------------

func _hero_in_game() -> void:
	var sq: Square = load("res://scenes/main/square.tscn").instantiate()
	sq.gear_kit = true
	sq.auto_spawn = false
	sq.save_enabled = false
	Tuning.hit_stop = false
	Tuning.whiteout = false
	add_child(sq)
	await sq.navigation_ready()
	await frames(3)
	var hero := sq.player
	var st := hero.state
	var gv := hero.gear_view
	var sk := gv.skeleton()
	check(sk != null and sk.find_bone("socket_hand_r") >= 0 and hero.model_scale == 1.0, "the square's hero is the pipeline's Leechwright (the owner's Meshy hero, 2.25 m at scale 1: ART_DIRECTION \"Scale\")")
	var strip: Strip = load("res://scenes/main/strip.tscn").instantiate()
	var arena: Node = load("res://scenes/main/arena.tscn").instantiate()
	check((strip.get_node("Player") as Player).model_scene.resource_path == HERO and (arena.get_node("Player") as Player).model_scene.resource_path == HERO,
		"the M1 strip and the M0 arena use it too (the Kenney stand-in is gone from every scene)")
	strip.free()
	arena.free()
	check(gv.surfaces("hood_inner").is_empty() and hero.find_children("Hood*", "MeshInstance3D", true, false).is_empty(),
		"the Meshy hero wears his hood in his own mesh (no separate hood or inner hood)")
	check(st.equipment.size() == 2 and st.backpack.count() == 8 and not sq.save_enabled,
		"the gear kit: a plain coat worn with the lancet, 8 M3 items in the backpack, nothing saved")
	for slot: String in ["body"]:
		var it: Item = st.equipment[slot]
		var surf := gv.surfaces(HeroTints.material_slot(slot))
		var ok := surf.size() > 0
		for s: Array in surf:
			var m := (s[0] as MeshInstance3D).get_surface_override_material(s[1]) as StandardMaterial3D
			ok = ok and m != null and m.albedo_color.is_equal_approx(_tinted(s, slot, it.quality)) and m.albedo_texture != null
		check(ok, "the worn plain %s tints the model's %s slot (%d surfaces)" % [it.id, HeroTints.material_slot(slot), surf.size()])
	var lancet: Node3D = gv.main_node
	check(lancet != null and lancet.name == "Item_gutting_lancet" and lancet.get_parent() == gv.main_attachment
		and gv.main_attachment.bone_name == "socket_hand_r" and gv.main_attachment.get_parent() == sk,
		"the Gutting Lancet (the pipeline's model) hangs on the right-hand socket")
	# --- The inventory, with the mouse ---
	await press_key("inventory")
	check(sq.menu.is_open(), "I opens the inventory")
	var view: InventoryView = sq.menu.inventory
	await frames(6)
	for e: Array in [["hatchet", "plain"], ["skinning_knife", "plain"], ["gutting_lancet", "plain"]]:
		var it := _pack_item(st, e[0], e[1])
		if e[0] == "gutting_lancet":
			it = _pack_item(st, "gutting_lancet", "plain")
		check(it != null, "%s is in the backpack" % e[0])
		if it == null:
			continue
		await _right_click(view, InventoryView.PACK_ORIGIN + (Vector2(st.backpack.pos_of(it)) + Vector2(0.5, 0.5)) * InventoryView.C)
		if st.equipment.get("main_hand", null) != it:
			print("  cursor %s %s held %s pos %s msg" % [view.cursor.area, str(view.cursor.key), str(view.held), str(st.backpack.pos_of(it))])
		check(st.equipment.get("main_hand", null) == it, "right click equips the %s" % e[0])
		await frames(2)
		var n: Node3D = gv.main_node
		var on_socket: bool = n != null and n.name == "Item_" + e[0] and n.get_parent() == gv.main_attachment
		var others := gv.main_attachment.get_children().filter(func(c: Node) -> bool: return c != n and not c.is_queued_for_deletion())
		check(on_socket and others.is_empty(), "the %s's model is on the right-hand socket, alone (the old weapon is gone)" % e[0])
		var bone_at := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("socket_hand_r"))).origin
		check(gv.main_attachment.global_position.distance_to(bone_at) < 0.01, "the %s follows the socket bone" % e[0])
	# the weapon swings with the arm
	hero.play_action(&"attack")
	var p0 := gv.main_node.global_position
	await frames(20)
	check(gv.main_node.global_position.distance_to(p0) > 0.1, "the weapon moves with the hand when the hero attacks (%.2f m)" % gv.main_node.global_position.distance_to(p0))
	# take the weapon off on the paper doll: nothing left on the socket
	await _right_click(view, InventoryView.doll_rect("main_hand").get_center())
	await frames(2)
	check(not st.equipment.has("main_hand") and gv.main_node == null and gv.main_attachment.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()).is_empty(),
		"right click on the doll takes the weapon off; the socket is empty")
	# the helm: worn and counted, but not drawn over the Meshy hero's own hood
	var helm := _pack_item(st, "wool_hood", "plain")
	await _right_click(view, InventoryView.PACK_ORIGIN + (Vector2(st.backpack.pos_of(helm)) + Vector2(0.5, 0.5)) * InventoryView.C)
	await frames(2)
	var mask: MeshInstance3D = hero.find_children("Mask", "MeshInstance3D", true, false)[0]
	check(st.equipment.get("helm", null) == helm and not gv.wears_helm_model() and gv.head_node == null and mask.visible,
		"the Wool Hood is worn, but no helm model sits over the hero's own hood; his hood and mask stay")
	await _right_click(view, InventoryView.doll_rect("helm").get_center())
	await frames(2)
	check(not st.equipment.has("helm") and gv.head_node == null and mask.visible, "taken off: nothing changes on the model")
	# the armour tints: plain, magic, rare
	var cols := []
	for q: String in ["magic", "rare"]:
		var coat := _pack_item(st, "quilted_coat", q)
		var before := _snapshot(gv)
		await _right_click(view, InventoryView.PACK_ORIGIN + (Vector2(st.backpack.pos_of(coat)) + Vector2(0.5, 0.5)) * InventoryView.C)
		await frames(2)
		var after := _snapshot(gv)
		var changed := []
		for k: String in after:
			if after[k] != before[k]:
				changed.append(k)
		var surf := gv.surfaces("coat")
		var m := (surf[0][0] as MeshInstance3D).get_surface_override_material(surf[0][1]) as StandardMaterial3D
		check(st.equipment.get("body", null) == coat and m.albedo_color.is_equal_approx(_tinted(surf[0], "body", q)) and m.albedo_texture != null,
			"the %s Quilted Coat tints the coat over its texture (%s)" % [q.capitalize(), m.albedo_color.to_html(false)])
		check(changed.size() > 0 and changed.all(func(k: String) -> bool: return k.ends_with("/coat")), "only the coat surfaces changed (%s)" % ", ".join(changed))
	for q: String in ["plain", "magic", "rare"]:
		cols.append(HeroTints.colour("body", 0, q))
	check(not cols[0].is_equal_approx(cols[1]) and not cols[1].is_equal_approx(cols[2]) and not cols[0].is_equal_approx(cols[2]),
		"the three armour tints differ (plain %s, magic %s, rare %s)" % [cols[0].to_html(false), cols[1].to_html(false), cols[2].to_html(false)])
	check(HeroTints.tier_count() == 3 and not HeroTints.colour("body", 0, "plain").is_equal_approx(HeroTints.colour("body", 1, "plain"))
		and not HeroTints.colour("body", 1, "plain").is_equal_approx(HeroTints.colour("body", 2, "plain")),
		"the tint table has a row per tier (Homespun, Raider, Rimeforged), each its own colour")
	check(float(HeroTints.trim("unique")[1]) > 0.0 and float(HeroTints.trim("set")[1]) > 0.0 and float(HeroTints.trim("rare")[1]) == 0.0,
		"sets and uniques carry a glow trim, other qualities none")
	# gloves, boots and belt: the Rare ones tint only their own slot
	for e: Array in [["mittens", "gloves"], ["fur_boots", "boots"], ["rope_belt", "belt"]]:
		var it := _pack_item(st, e[0], "rare")
		var before := _snapshot(gv)
		await _right_click(view, InventoryView.PACK_ORIGIN + (Vector2(st.backpack.pos_of(it)) + Vector2(0.5, 0.5)) * InventoryView.C)
		await frames(2)
		var after := _snapshot(gv)
		var changed := []
		for k: String in after:
			if after[k] != before[k]:
				changed.append(k)
		check(st.equipment.get(e[1], null) == it and changed.size() > 0 and changed.all(func(k: String) -> bool: return k.ends_with("/" + e[1])),
			"the Rare %s tints only the %s slot (%s)" % [e[0], e[1], ", ".join(changed)])
	# take the body armour off: the coat is the model's own again
	await _right_click(view, InventoryView.doll_rect("body").get_center())
	await frames(2)
	var coat_surf := gv.surfaces("coat")
	check(not st.equipment.has("body") and coat_surf.all(func(s: Array) -> bool: return (s[0] as MeshInstance3D).get_surface_override_material(s[1]) == null),
		"without body armour the coat is the model's own colour again")
	# the icons
	var icons_ok := true
	for b: String in M3_ICONS:
		var tex := ItemIcons.texture(Item.make_equip(b))
		icons_ok = icons_ok and tex != null and tex.get_size() == Vector2(M3_ICONS[b] * 48.0)
	check(icons_ok, "the pipeline's icons exist for the 8 M3 bases, each at its inventory size (48 px a cell)")
	check(ItemIcons.texture(Item.make_equip("driftwood_staff")) == null, "a base without a pipeline icon keeps its drawn icon")
	check((manifest.icons as Dictionary).size() == M3_ICONS.size(), "the manifest lists those 8 icons")
	await press_key("inventory")
	# the gear stays on the hero-only light layer at night
	await press_key("inventory")
	await _right_click(view, InventoryView.PACK_ORIGIN + (Vector2(st.backpack.pos_of(_pack_item(st, "hatchet", "plain"))) + Vector2(0.5, 0.5)) * InventoryView.C)
	await press_key("inventory")
	await frames(3)
	var on_layer := true
	for n in hero.find_children("*", "VisualInstance3D", true, false):
		on_layer = on_layer and ((n as VisualInstance3D).layers & NightLook.HERO_LAYER) != 0
	if not on_layer:
		for n in hero.find_children("*", "VisualInstance3D", true, false):
			if ((n as VisualInstance3D).layers & NightLook.HERO_LAYER) == 0:
				print("  not on the hero layer: ", hero.get_path_to(n))
	check(on_layer and gv.main_node != null, "every mesh of the hero and his gear is on the hero-only light layer (M2's hero lights)")
	# the glow check's kit (tools/play.sh glows): Set armour worn, a Unique of each piece and a Magic and a Rare coat packed
	GearKit.apply(st, "glows")
	await frames(2)
	var glowing := true
	for slot: String in ["body", "gloves", "boots", "belt"]:
		for s: Array in gv.surfaces(HeroTints.material_slot(slot)):
			var m := (s[0] as MeshInstance3D).get_surface_override_material(s[1]) as StandardMaterial3D
			glowing = glowing and m != null and m.albedo_texture != null and m.emission_enabled and m.emission.is_equal_approx(HeroTints.texture_glow("set")[0]) and m.emission_texture == m.albedo_texture and not m.rim_enabled
	var packed := st.backpack.items().map(func(it: Item) -> String: return "%s:%s" % [it.id, it.quality])
	var named := st.backpack.items().all(func(it: Item) -> bool: return it.quality != "unique" or it.display_name() == GameData.text("unique_glow_test"))
	check(glowing and st.equipment.size() == 5 and packed.size() == 6 and packed.has("quilted_coat:unique") and packed.has("rope_belt:unique") and named,
		"the glow kit: Set coat, mittens, boots and belt worn, each with the green light following the texture (not a flat glow); Uniques and a Magic and a Rare coat packed (%s)" % ", ".join(packed))
	sq.queue_free()
	await frames(2)

## The colour a first-tier tint gives a surface: over its texture (the Meshy hero) or flat.
func _tinted(s: Array, slot: String, q: String) -> Color:
	var own := (s[0] as MeshInstance3D).mesh.surface_get_material(int(s[1])) as StandardMaterial3D
	if own and own.albedo_texture:
		return own.albedo_color * HeroTints.tint_factor(slot, 0, q)
	return HeroTints.colour(slot, 0, q)

func _pack_item(st: CharacterState, base: String, q: String) -> Item:
	for it: Item in st.backpack.items():
		if it.id == base and it.quality == q:
			return it
	return null

## {"<mesh>#<surface>/<material slot>": the override's id} for every surface of the hero's own meshes.
func _snapshot(gv: HeroGear) -> Dictionary:
	var out := {}
	for n in gv.hero.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if gv._is_gear(mi) or mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			var o := mi.get_surface_override_material(i)
			out["%s#%d/%s" % [mi.name, i, m.resource_name if m else ""]] = o.get_instance_id() if o else 0
	return out

func press_key(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await frames(2)
	e = InputEventAction.new()
	e.action = action
	e.pressed = false
	Input.parse_input_event(e)
	await frames(2)

func _right_click(view: InventoryView, local: Vector2) -> void:
	var gp := view.get_global_rect().position + local
	var m := InputEventMouseMotion.new()
	m.position = gp
	m.global_position = gp
	Input.parse_input_event(m)
	await frames(1)
	for pressed in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_RIGHT
		b.pressed = pressed
		b.position = gp
		b.global_position = gp
		Input.parse_input_event(b)
		await frames(1)
	await frames(1)

# --- Footsteps from the clip's foot plants (owner's M3 defect: sound, prints and feet kept separate beats) ---

## Foot plants found in Godot from the imported clip itself (independent of the pipeline's gait.json): the lower of
## each foot's ankle and ball dropping into the lowest 15% of its travel. [[t, foot], ...] over one cycle.
func _plants_in_clip(ap: AnimationPlayer, sk: Skeleton3D, clip: StringName) -> Array:
	var anim := ap.get_animation(clip)
	var n := 120
	var low := {"l": [], "r": []}
	ap.play(clip)
	for i in n:
		ap.seek(anim.length * i / n, true)
		for f: String in ["l", "r"]:
			var a := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("foot_" + f))).origin.y
			var b := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("ball_" + f))).origin.y
			low[f].append(minf(a, b))
	var out := []
	for f: String in ["l", "r"]:
		var h: Array = low[f]
		var lo: float = h.min()
		var cut: float = lo + (float(h.max()) - lo) * 0.15
		for i in n:
			if float(h[i - 1]) > cut and float(h[i]) <= cut:
				out.append([anim.length * i / n, f])
	return out

func _footsteps() -> void:
	var sq := await make_square(false)
	var hero := sq.player
	var fp := sq.look.footprints
	var feel := sq.feel
	var sk: Skeleton3D = hero.find_children("*", "Skeleton3D", true, false)[0]
	var ap := hero.anim_player()
	check(hero.gait.has("run") and hero.gait.has("walk"), "the hero's gait (the pipeline's assets/art/hero/gait.json) is loaded: plants for run and walk")
	# the clip's own contacts, found in Godot, agree with the pipeline's
	for clip: StringName in [&"run", &"walk"]:
		var mine := _plants_in_clip(ap, sk, clip)
		var theirs: Array = hero.gait[String(clip)].plants
		var agree := mine.size() == theirs.size()
		if agree:
			for p: Dictionary in theirs:
				agree = agree and mine.any(func(m: Array) -> bool: return m[1] == p.foot and absf(float(m[0]) - float(p.t)) < 2.0 / 30.0)
		check(agree and mine.size() == 2, "the %s clip plants each foot once a cycle, as the pipeline found (%s)" % [clip, str(mine)])
	ap.play(&"idle")
	await frames(5)
	for setup: Array in [[&"run", Tuning.player_speed], [&"walk", 1.4]]:
		var clip: StringName = setup[0]
		var speed_was := Tuning.player_speed
		var anim_was := hero.walk_anim
		hero.walk_anim = clip
		Tuning.player_speed = float(setup[1])
		place_hero(sq, L.HERO_START + Vector3(0, 0, -3.0), Vector3(0, 0, -1))
		await frames(10)
		var events := []            # [frame, "sound" | "print", data]
		var plants := []            # [frame, foot, foot position at the plant]
		var on_plant := func(foot: String, at: Vector3, _d: Vector3) -> void:
			var b := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("foot_" + foot))).origin
			plants.append([Engine.get_process_frames(), foot, b, at])
		hero.foot_planted.connect(on_plant)
		var sounds0 := feel.sfx_log.count("footstep")
		var prints0 := fp.placed
		var clip_time := 0.0
		var last_pos := -1.0
		var dir := Vector3(0, 0, -1)
		hero.scripted_stick = Vector2(dir.dot(sq.rig.ground_right()), -dir.dot(sq.rig.ground_forward())).normalized()
		var frames_n := 150 if clip == &"run" else 240
		for i in frames_n:
			await frames(1)
			var s_now := feel.sfx_log.count("footstep")
			if s_now > sounds0 + events.filter(func(e: Array) -> bool: return e[1] == "sound").size():
				events.append([Engine.get_process_frames(), "sound"])
			if fp.placed > prints0 + events.filter(func(e: Array) -> bool: return e[1] == "print").size():
				events.append([Engine.get_process_frames(), "print", (fp.get_child((fp._next - 1 + fp.pool_size()) % fp.pool_size()) as Decal).global_position])
			if ap.current_animation == clip:
				var pos := ap.current_animation_position
				if last_pos >= 0.0:
					clip_time += pos - last_pos if pos >= last_pos else pos + ap.get_animation(clip).length - last_pos
				last_pos = pos
			else:
				last_pos = -1.0
		hero.scripted_stick = Vector2.ZERO
		hero.foot_planted.disconnect(on_plant)
		var sounds := events.filter(func(e: Array) -> bool: return e[1] == "sound")
		var prints := events.filter(func(e: Array) -> bool: return e[1] == "print")
		var g: Dictionary = hero.gait[String(clip)]
		var expected := clip_time / float(g.length) * (g.plants as Array).size()
		check(absf(sounds.size() - expected) <= 1.0 and sounds.size() >= 3,
			"a straight %s: %d footstep sounds for %.1f foot contacts in the clip played (±1)" % [clip, sounds.size(), expected])
		var paired := sounds.size() == prints.size() and prints.size() == plants.size()
		for k in mini(sounds.size(), prints.size()):
			paired = paired and absi(int(sounds[k][0]) - int(prints[k][0])) <= 1
		check(paired, "%s: each footprint goes down within a frame of its sound (%d sounds, %d prints)" % [clip, sounds.size(), prints.size()])
		var under := plants.size() > 0
		var alternate := true
		for k in plants.size():
			var foot_at: Vector3 = plants[k][2]
			var print_at: Vector3 = prints[k][2] if k < prints.size() else Vector3.INF
			under = under and Vector2(print_at.x - foot_at.x, print_at.z - foot_at.z).length() < 0.06
			# the first plant can fall inside the 0.15 s blend from the last clip (the foot still coming down)
			under = under and (k == 0 or foot_at.y - hero.global_position.y < 0.25)
			if k > 0:
				alternate = alternate and plants[k][1] != plants[k - 1][1]
		check(under and alternate, "%s: each print lands under the foot that planted (that foot low, at the ground), left and right in turn" % clip)
		hero.walk_anim = anim_was
		Tuning.player_speed = speed_was
	# --- no steps standing, casting in place or dodging ---
	await frames(20)
	var n0 := hero.steps
	await frames(90)
	check(hero.steps == n0, "no steps while standing")
	for i in 4:
		hero.skills.cast("leech_bolt")
		await frames(20)
	check(hero.steps == n0, "no steps while casting in place")
	hero.scripted_stick = Vector2(0, -1)
	await frames(1)
	var before_dodge := hero.steps
	hero.dodge()
	var dodge_steps := 0
	while hero.mode == Player.Mode.DODGING:
		var s0 := hero.steps
		await frames(1)
		if hero.mode == Player.Mode.DODGING:
			dodge_steps += hero.steps - s0
	hero.scripted_stick = Vector2.ZERO
	check(dodge_steps == 0, "no steps during the dodge roll (it has no clip that plants a foot)")
	await frames(10)
	var p_before := fp.placed
	fp.plant(hero, "l", hero.global_position, Vector3.FORWARD)
	check(fp.placed == p_before + 1, "a plant leaves a print")
	hero.mode = Player.Mode.MISTING
	fp.plant(hero, "r", hero.global_position, Vector3.FORWARD)
	hero.mode = Player.Mode.NORMAL
	hero.alive = false
	fp.plant(hero, "r", hero.global_position, Vector3.FORWARD)
	hero.alive = true
	check(fp.placed == p_before + 1, "no print in Red Mist or when dead (M2's rules kept)")
	sq.queue_free()
	await frames(2)

# --- The hound viewer ---------------------------------------------------------------------------------------

func _viewer() -> void:
	var v: HoundViewer = load("res://scenes/viewer/hound_viewer.tscn").instantiate()
	add_child(v)
	await frames(3)
	check(v.clip_count() == 8 and v.clip_name(7) == &"chain_lash", "the viewer lists 8 clips: 7 library clips and the code-driven chain lash")
	for k in v.clip_count():
		await press_key("viewer_clip_%d" % (k + 1))
		var c := v.clip_name(k)
		var ok := v.current == k
		if c == &"chain_lash":
			ok = ok and v.lash.busy()
		else:
			ok = ok and v.anim.current_animation == c
		var before := _pose(v.skeleton)
		await frames(12)
		check(ok and _moved(before, _pose(v.skeleton)) > 0.01, "key %d plays %s and the hound moves" % [k + 1, c])
	await press_key("viewer_next")
	check(v.current == 0, "the d-pad / right arrow steps on (round to the first clip)")
	await press_key("viewer_prev")
	check(v.current == 7, "and back")
	# the chain lash, start to end
	v.select(7)
	var phases := {}
	var glow_max := 0.0
	var reach_max := 0.0
	var bite_seen := false
	for i in int((ChainLash.length() + 0.3) * 60.0):
		await frames(1)
		phases[v.lash.phase] = true
		glow_max = maxf(glow_max, v.lash._mat.emission_energy_multiplier)
		var d := v.lash.tip() - v.lash.anchor()
		d.y = 0.0
		reach_max = maxf(reach_max, d.length())
		bite_seen = bite_seen or v.anim.current_animation == &"bite"
	check(phases.has("tell") and phases.has("sweep") and phases.has("recover"), "the chain lash runs its tell, sweep and recovery")
	check(v.lash.swept_deg >= 115.0 and v.lash.swept_deg <= 125.0, "the chain sweeps 120° (%.0f°)" % v.lash.swept_deg)
	check(glow_max > 2.0 and bite_seen and reach_max > 5.0, "the chain glows in the tell (%.1f), the bite clip whips the head, the chain reaches %.1f m" % [glow_max, reach_max])
	check(v.lash.in_arc(v.hound.global_position + v.hound.global_transform.basis.z * 4.0) and not v.lash.in_arc(v.hound.global_position - v.hound.global_transform.basis.z * 4.0),
		"its arc is in front of the hound (for M4's hit test)")
	v.queue_free()
	await frames(2)
