class_name SquareDressing
extends Node3D
## What you see in M2's square, built at run time from scripts/world/square_layout.gd (the builder made only the
## colliders and the navmesh from the same table): the snow on the shelf, five houses from Kenney's Fantasy Town Kit
## (CC0) with glowing windows and snowed roofs, props, pine groves and rocks from Kenney's Nature Kit (CC0), the
## rocky cliff lip with a broken fence, the fire (stones, logs, flames, embers, smoke), and the backdrop: the
## valley far below, its mist, the glacier wall and the red wound (ART_DIRECTION sheet 09), with the wound's red
## spilling into the fog over the edge. Models are placeholders (M3 is the art route); the look does the work.

const L := preload("res://scripts/world/square_layout.gd")
## The layout this dressing reads: M2's square (L), or a script with the same rows (M4a's Saltwick Hold,
## scripts/world/zones/saltwick_layout.gd). Set before build().
var lay: Variant = L
const PROP_SHADER := preload("res://systems/look/prop.gdshader")
const GROUND_SHADER := preload("res://systems/look/snow_ground.gdshader")
const BACKDROP_SHADER := preload("res://systems/look/backdrop.gdshader")
const MIST_SHADER := preload("res://systems/look/mist.gdshader")
const FIRE_SHADER := preload("res://systems/look/fire.gdshader")
const KIT := "res://assets/props/kenney_%s.glb"
const AIProps := preload("res://scripts/world/ai_props.gd")
const PINE_MODELS := ["nature/tree_pineTallA", "nature/tree_pineTallB", "nature/tree_pineTallC", "nature/tree_pineTallD",
	"nature/tree_pineDefaultA", "nature/tree_pineDefaultB"]
const WALLS := {
	"plaster": {"wall": "town/wall", "window": "town/wall-window-glass", "door": "town/wall-door"},
	"wood": {"wall": "town/wall-wood", "window": "town/wall-wood-window-glass", "door": "town/wall-wood-door"},
}

var world: Node3D
var ground: MeshInstance3D
var ground_material: ShaderMaterial
var town_material: ShaderMaterial
var window_material: StandardMaterial3D
var glacier: MeshInstance3D
var glacier_material: ShaderMaterial
var mist: MeshInstance3D
var windows := 0                      ## glowing windows (tests)
var pieces := 0                       ## kit pieces placed
var pine_count := 0
var flames: GPUParticles3D
var chimneys: Array[Vector3] = []     ## M4e: each house's chimney (the town's smoke rises from them; zone_dressing.gd)
var _materials := {}                  ## nature-kit material name -> ShaderMaterial
var _meshes := {}                     ## model -> Array of [Mesh, Transform3D]
var _backdrop_mats: Array[ShaderMaterial] = []

## The backdrop's materials (the look dims them in the Whiteout: they carry their own haze, not the fog).
func backdrop_materials() -> Array[ShaderMaterial]:
	return _backdrop_mats

func build(w: Node3D) -> void:
	world = w
	_make_materials()
	_ground()
	for h: Array in lay.HOUSES:
		_house(h)
	for p: Array in lay.PROPS:
		_prop(str(p[0]), Vector3(p[1], 0.0, p[2]), deg_to_rad(float(p[3])), float(p[4]))
	_pines()
	_cliff_lip()
	var fire := w.get_node_or_null("Fire") as Node3D
	if fire:
		_fire(fire)
	_backdrop()

# --- Materials --------------------------------------------------------------------------------------

func _prop_material(albedo: Color, snow := 1.0, snow_from := 0.55, darken := 0.55) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PROP_SHADER
	m.set_shader_parameter("albedo", albedo)
	m.set_shader_parameter("snow", snow)
	m.set_shader_parameter("snow_from", snow_from)
	m.set_shader_parameter("darken", darken)
	return m

func _make_materials() -> void:
	town_material = _prop_material(Color.WHITE, 1.0, 0.6, 0.5)
	town_material.set_shader_parameter("use_texture", true)
	town_material.set_shader_parameter("albedo_tex", load("res://assets/props/kenney_town/Textures/colormap.png"))
	# The nature kit's flat colours, mapped to the night palette by material name.
	_materials = {
		"leafsDark": _prop_material(Color(0.10, 0.20, 0.20), 1.0, 0.12, 0.75),
		"leafs": _prop_material(Color(0.10, 0.20, 0.20), 1.0, 0.12, 0.75),
		"woodBarkDark": _prop_material(Color(0.30, 0.20, 0.16), 0.6, 0.6, 0.7),
		"woodBark": _prop_material(Color(0.36, 0.24, 0.18), 0.8, 0.6, 0.75),
		"woodInner": _prop_material(Color(0.55, 0.42, 0.32), 0.8, 0.6, 0.75),
		"wood": _prop_material(Color(0.36, 0.22, 0.14), 0.0, 0.6, 0.6),
		"woodDark": _prop_material(Color(0.12, 0.08, 0.06), 0.0, 0.6, 0.8),
		"stone": _prop_material(Color(0.42, 0.45, 0.52), 1.0, 0.55, 0.7),
		"dirt": _prop_material(Color(0.24, 0.25, 0.30), 1.0, 0.55, 0.7),
		"grass": _prop_material(Color(0.78, 0.83, 0.89), 1.0, -1.0, 1.0),
		"_defaultMat": _prop_material(Color(0.3, 0.3, 0.34), 1.0, 0.55, 0.7),
	}
	# A lit window: dark glass glowing warm from inside (emission above the bloom threshold).
	window_material = StandardMaterial3D.new()
	window_material.albedo_color = Color(0.05, 0.03, 0.02)
	window_material.emission_enabled = true
	window_material.emission = Color(1.0, 0.58, 0.22)
	window_material.emission_energy_multiplier = 2.6
	window_material.cull_mode = BaseMaterial3D.CULL_DISABLED

## Batch 1 of the 2026-12-03 prop plan (stone and rock): the owner's TRELLIS props (assets/art/props/ai/, made by
## tools/art/build_ai_props.py), named "ai/<id>" wherever a kit model goes (place, the merged cells). Each is the size of
## the Kenney model it replaces at scale 1, so the old placement scales hold; that model stands in if its glb is missing.
const AI_KIT := {
	"ai/standing_stone_a": "nature/stone_tallA", "ai/standing_stone_b": "nature/stone_tallA",
	"ai/standing_stone_c": "nature/stone_tallA",
	"ai/rock_large_a": "nature/rock_largeA", "ai/rock_large_b": "nature/rock_largeB",
	"ai/rock_tall_a": "nature/rock_tallA", "ai/rock_tall_b": "nature/rock_tallB", "ai/rock_tall_c": "nature/rock_tallC",
	"ai/cliff_block": "nature/cliff_block_rock", "ai/event_cairn": "nature/stone_tallA",
}
## Merged rocks squashed in height (owner review 2026-12-03: the large TRELLIS rocks, twice the old Kenney slabs' height
## at the same footprint, made the shoulders and the road look bumpy): y scale on the shoulders' and the road's rocks.
const AI_SQUASH := {"ai/rock_large_a": 0.7, "ai/rock_large_b": 0.7}
## The rocks scattered on a zone's shoulder, its passes and Saltwick's cliff lip (index = the layouts' rock model 0-4).
const ROCK_MODELS := ["ai/rock_large_a", "ai/rock_large_b", "ai/rock_tall_a", "ai/rock_tall_b", "ai/rock_tall_c"]

## Whether the AI prop's glb is there ("ai/<id>" or "<id>").
static func has_ai(model: String) -> bool:
	return ResourceLoader.exists("res://assets/art/props/ai/%s.glb" % model.trim_prefix("ai/"))

## An AI prop's surface in the kit's night look (owner playtest 2026-12-03: under plain lit materials the dark iron and
## wood went black at night while the kit beside them read): its graded texture through prop.gdshader, the same wrapped
## moonlight and blue shadow fill as the houses, a little snow on its top faces, lifted by its slot's gain
## (Tuning.ai_prop_gain) and edged with the pines' cold rim. One material per source material, so instances still batch;
## props that share an atlas (the rocks, the standing stones) share one per slot, so a merged cell of them draws one
## surface per slot.
func ai_material(src: StandardMaterial3D, atlas := "") -> ShaderMaterial:
	var slot := src.resource_name
	var key := ("_ai_%s_%s" % [atlas, slot]) if atlas != "" else "_ai_" + str(src.get_instance_id())
	if not _materials.has(key):
		var gain := float(Tuning.ai_prop_gain.get(slot, 1.6)) * float(Tuning.ai_atlas_gain.get(atlas, 1.0))
		var m := _prop_material(Color.WHITE, 0.0 if slot == "kit_snow" else 0.7, 0.72, gain)
		m.set_shader_parameter("use_texture", true)
		m.set_shader_parameter("albedo_tex", src.albedo_texture)
		m.set_shader_parameter("desaturate", 0.0)          # the build already graded it cold
		m.set_shader_parameter("cold_mix", 0.0)
		m.set_shader_parameter("roughness_value", src.roughness)
		m.set_shader_parameter("rim", Tuning.ai_prop_rim)
		_materials[key] = m
	return _materials[key]

## A kit model's meshes (with their transforms inside the model), with the night materials put on, cached.
func kit(model: String) -> Array:
	if _meshes.has(model):
		return _meshes[model]
	if model.begins_with("ai/"):
		return _ai_kit(model)
	var scene: Node3D = (load(KIT % model) as PackedScene).instantiate()
	var out := []
	for n in scene.find_children("*", "MeshInstance3D"):
		var mi := n as MeshInstance3D
		var mesh: Mesh = mi.mesh.duplicate()
		for s in mesh.get_surface_count():
			var src := mesh.surface_get_material(s)
			var mname := src.resource_name if src else ""
			var mat: Material = town_material if model.begins_with("town/") else _materials.get(mname, _materials["_defaultMat"])
			mesh.surface_set_material(s, mat)
		out.append([mesh, _relative(scene, mi)])
	scene.free()
	_meshes[model] = out
	return out

func _ai_kit(model: String) -> Array:
	if not has_ai(model):
		_meshes[model] = kit(AI_KIT[model])
		return _meshes[model]
	var id := model.trim_prefix("ai/")
	var scene: Node3D = AIProps.scene(id).instantiate()
	var atlas := str(AIProps.row(id).get("texture", {}).get("atlas", ""))
	var out := []
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh.duplicate()
		for k in mesh.get_surface_count():
			var src := mesh.surface_get_material(k) as StandardMaterial3D
			if src and src.albedo_texture:
				mesh.surface_set_material(k, ai_material(src, atlas))
		out.append([mesh, _relative(scene, mi)])
	scene.free()
	_meshes[model] = out
	return out

static func consts_of(layout: Variant) -> Dictionary:
	return (layout as Script).get_script_constant_map()

static func _relative(root: Node3D, n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur and cur != root:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t

## Places a kit model; returns its root.
func place(model: String, pos: Vector3, rot_y: float, scale_f: float, parent: Node3D = null) -> Node3D:
	var root := Node3D.new()
	root.name = model.get_file().replace("-", "_")
	(parent if parent else self).add_child(root)
	root.position = pos
	root.rotation.y = rot_y
	root.scale = Vector3.ONE * scale_f
	for part: Array in kit(model):
		var mi := MeshInstance3D.new()
		mi.mesh = part[0]
		mi.transform = part[1]
		root.add_child(mi)
	pieces += 1
	return root

# --- The shelf, houses, props, pines, the cliff lip -------------------------------------------------

func _ground() -> void:
	var poly: PackedVector2Array = lay.vec2_array(lay.SHELF)
	var idx := Geometry2D.triangulate_polygon(poly)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, idx.size(), 3):
		var t: Array[Vector3] = []
		for k in 3:
			var v: Vector2 = poly[idx[i + k]]
			t.append(Vector3(v.x, 0.0, v.y))
		if (t[1] - t[0]).cross(t[2] - t[0]).y > 0.0:
			t = [t[0], t[2], t[1]]
		for v in t:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v.x, v.z) * 0.1)
			st.add_vertex(v)
	ground = MeshInstance3D.new()
	ground.name = "Snow"
	ground.mesh = st.commit()
	ground_material = ShaderMaterial.new()
	ground_material.shader = GROUND_SHADER
	var road: Array[Vector4] = []
	for i in lay.ROAD.size() - 1:
		var a: Vector2 = lay.ROAD[i]
		var b: Vector2 = lay.ROAD[i + 1]
		road.append(Vector4(a.x, a.y, b.x, b.y))
	var consts: Dictionary = (lay as Script).get_script_constant_map()
	for seg: Vector4 in consts.get("ROAD_EXTRA", []):
		road.append(seg)
	ground_material.set_shader_parameter("road", road)
	ground_material.set_shader_parameter("road_count", road.size())
	var fire_at: Vector3 = lay.FIRE
	ground_material.set_shader_parameter("fire_xz", Vector2(fire_at.x, fire_at.z))
	ground.material_override = ground_material
	add_child(ground)

func _house(h: Array) -> void:
	var house := Node3D.new()
	house.name = String(h[0])
	add_child(house)
	var x0 := float(h[1])
	var z0 := float(h[2])
	var cx: int = h[3]
	var cz: int = h[4]
	var floors: int = h[5]
	var door: String = h[6]
	var kit_set: Dictionary = WALLS[h[7]]
	var c: float = lay.CELL
	# A stone plinth under the walls.
	var plinth := MeshInstance3D.new()
	var pb := BoxMesh.new()
	pb.size = Vector3(cx * c + 0.3, 0.35, cz * c + 0.3)
	plinth.mesh = pb
	plinth.material_override = _prop_material(Color(0.32, 0.33, 0.38), 1.0, 0.6, 0.65)
	plinth.position = Vector3(x0 + cx * c * 0.5, 0.1, z0 + cz * c * 0.5)
	house.add_child(plinth)
	# Walls: [side, rotation, cells along it, centre of cell i].
	var sides := {
		"+x": [0.0, cz, func(i: int) -> Vector2: return Vector2(x0 + (cx - 0.5) * c, z0 + (i + 0.5) * c)],
		"-x": [PI, cz, func(i: int) -> Vector2: return Vector2(x0 + 0.5 * c, z0 + (i + 0.5) * c)],
		"+z": [-PI * 0.5, cx, func(i: int) -> Vector2: return Vector2(x0 + (i + 0.5) * c, z0 + (cz - 0.5) * c)],
		"-z": [PI * 0.5, cx, func(i: int) -> Vector2: return Vector2(x0 + (i + 0.5) * c, z0 + 0.5 * c)],
	}
	for side: String in sides:
		var s: Array = sides[side]
		var n: int = s[1]
		var seen := side == "+x" or side == "+z" or side == door
		for f in floors:
			for i in n:
				var piece: String = kit_set.wall
				if f == 0 and side == door and i == n / 2:
					piece = kit_set.door
				elif seen and (i + f) % 2 == (0 if side == door else 1):
					piece = kit_set.window
				elif seen and n == 1:
					piece = kit_set.window
				var p: Vector2 = (s[2] as Callable).call(i)
				var node := place(piece, Vector3(p.x, f * c, p.y), s[0], c, house)
				if piece == kit_set.window:
					_window(node)
	# The roof: a gable along the longer side, snow on its slopes (the prop shader settles it on upward faces).
	var w := cx * c
	var d := cz * c
	var along_x := w > d
	var span := (d if along_x else w) + 0.9
	var length := (w if along_x else d) + 0.9
	var roof := MeshInstance3D.new()
	roof.name = "Roof"
	var pm := PrismMesh.new()
	pm.size = Vector3(span, span * 0.5, length)
	roof.mesh = pm
	roof.material_override = _prop_material(Color(0.26, 0.19, 0.16), 1.0, 0.45, 0.6)
	roof.position = Vector3(x0 + w * 0.5, floors * c + span * 0.25, z0 + d * 0.5)
	if along_x:
		roof.rotation.y = PI * 0.5
	house.add_child(roof)
	# A chimney through the roof near one end.
	var ch := Vector3(x0 + w * (0.75 if along_x else 0.3), floors * c + span * 0.1, z0 + d * (0.3 if along_x else 0.75))
	place("town/chimney", ch, 0.0, c * 0.9, house)
	chimneys.append(ch)

## A lit window: a warm glowing pane set in the kit piece's window hole (local coordinates of the 1 m piece).
func _window(piece: Node3D) -> void:
	var q := MeshInstance3D.new()
	q.name = "Glow"
	var qm := QuadMesh.new()
	qm.size = Vector2(0.32, 0.52)
	q.mesh = qm
	q.material_override = window_material
	q.position = Vector3(0.415, 0.5, 0.0)
	q.rotation.y = PI * 0.5
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.add_child(q)
	windows += 1

func _prop(model: String, pos: Vector3, rot: float, s: float) -> void:
	place(model, pos, rot, s)

## Pines: one MultiMesh per model (seeded positions from the layout).
func _pines() -> void:
	var by_model := {}
	for p: Array in lay.pines():
		var k: int = p[2]
		if not by_model.has(k):
			by_model[k] = []
		by_model[k].append(p)
	for k: int in by_model:
		var parts := kit(PINE_MODELS[k])
		var list: Array = by_model[k]
		for part: Array in parts:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = part[0]
			mm.instance_count = list.size()
			for i in list.size():
				var p: Array = list[i]
				var t := Transform3D(Basis(Vector3.UP, float(p[4])).scaled(Vector3.ONE * float(p[3])), Vector3(p[0], 0.0, p[1]))
				mm.set_instance_transform(i, t * (part[1] as Transform3D))
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "Pines%d" % k
			mmi.multimesh = mm
			add_child(mmi)
		pine_count += list.size()

## The cliff's lip: rocks along the edge (snow on top), a few dead pines leaning out, and a broken fence on the
## walkable side so the edge reads before you reach it.
func _cliff_lip() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var lip := Node3D.new()
	lip.name = "CliffLip"
	add_child(lip)
	for i in range(lay.EDGE_FROM, lay.EDGE_TO):
		var a: Vector2 = lay.SHELF[i]
		var b: Vector2 = lay.SHELF[i + 1]
		var len := a.distance_to(b)
		var dir := (b - a) / len
		var out := Vector2(dir.y, -dir.x)          # the SHELF runs clockwise: its outside is on the left of travel
		var steps := maxi(1, int(len / 2.2))
		for s in steps:
			var p := a.lerp(b, (s + rng.randf()) / steps) + out * rng.randf_range(-0.2, 0.5)
			var model: String = ROCK_MODELS[rng.randi() % 5]
			var big := model.contains("large")
			place(model, Vector3(p.x, rng.randf_range(-0.45, -0.2), p.y), rng.randf() * TAU, rng.randf_range(1.3, 2.0) if big else rng.randf_range(0.8, 1.4), lip)
	# The broken fence along the road's cliff side and round the overlook (the walkable edge, just outside it).
	for i in range(int(consts_of(lay).get("FENCE_FROM", 4)), int(consts_of(lay).get("FENCE_TO", 12))):
		var a: Vector2 = lay.WALK[i]
		var b: Vector2 = lay.WALK[i + 1]
		var len := a.distance_to(b)
		var dir := (b - a) / len
		var out := Vector2(dir.y, -dir.x)          # WALK runs the same way round: its outside is on the left
		var seg := 2.2
		var k := 0.0
		while k + seg <= len:
			if rng.randf() < 0.8:
				var p := a + dir * (k + seg * 0.5) + out * 0.45
				var model := "town/fence" if rng.randf() < 0.45 else "town/fence-broken"
				place(model, Vector3(p.x, 0.0, p.y), atan2(dir.x, dir.y), seg, lip)
			k += seg

# --- The fire -----------------------------------------------------------------------------------------

func _fire(fire: Node3D) -> void:
	place("nature/campfire_stones", Vector3.ZERO, 0.4, 3.6, fire)
	place("nature/campfire_logs", Vector3(0, 0.05, 0), 1.1, 3.4, fire)
	_fire_flames(fire)

## The fire's flames, embers and smoke without its stones and logs (M4e: Frostgate Mill's great hearth brings its own).
func _fire_flames(fire: Node3D, base_y := 0.0) -> void:
	flames = _particles("Flames", 34, 0.7, Vector3(0, 0.3 + base_y, 0), 0.3, Vector2(1.2, 2.2), Vector3(0, 0.6, 0), 0.42,
			[Color(1.0, 0.85, 0.45, 0.0), Color(1.0, 0.62, 0.2, 0.9), Color(1.0, 0.36, 0.08, 0.7), Color(0.6, 0.08, 0.02, 0.0)], 1.5)
	fire.add_child(flames)
	var embers := _particles("Embers", 28, 2.4, Vector3(0, 0.6 + base_y, 0), 0.4, Vector2(1.2, 2.8), Vector3(0.2, 0.3, 0.0), 0.07,
			[Color(1.0, 0.7, 0.3, 1.0), Color(1.0, 0.45, 0.1, 0.9), Color(0.8, 0.15, 0.05, 0.0)], 6.0)
	(embers.process_material as ParticleProcessMaterial).turbulence_enabled = true
	(embers.process_material as ParticleProcessMaterial).turbulence_noise_strength = 1.2
	fire.add_child(embers)
	var smoke := Feedback.make_steam()
	smoke.name = "Smoke"
	smoke.top_level = false
	smoke.amount = 18
	smoke.lifetime = 4.5
	smoke.position = Vector3(0, 1.8 + base_y, 0)
	smoke.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 12, 8))
	var spm := smoke.process_material as ParticleProcessMaterial
	spm.initial_velocity_min = 0.6
	spm.initial_velocity_max = 1.0
	spm.gravity = Vector3(0.25, 0.3, 0.1)
	var g := Gradient.new()
	g.set_color(0, Color(0.16, 0.17, 0.2, 0.0))
	g.set_color(1, Color(0.16, 0.17, 0.2, 0.0))
	g.add_point(0.25, Color(0.2, 0.21, 0.25, 0.16))
	(spm.color_ramp as GradientTexture1D).gradient = g
	(smoke.draw_pass_1 as QuadMesh).size = Vector2(2.6, 2.6)
	smoke.emitting = true
	fire.add_child(smoke)

func _particles(name: String, amount: int, life: float, at: Vector3, radius: float, speed: Vector2, gravity: Vector3,
		size: float, ramp: Array, energy: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = name
	p.amount = amount
	p.lifetime = life
	p.position = at
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 8, 6))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = speed.x
	pm.initial_velocity_max = speed.y
	pm.gravity = gravity
	pm.scale_min = 0.7
	pm.scale_max = 1.3
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, 0.25))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	var gr := Gradient.new()
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in ramp.size():
		offs.append(float(i) / (ramp.size() - 1))
		cols.append(ramp[i])
	gr.offsets = offs
	gr.colors = cols
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(size, size) * 2.0
	var m := ShaderMaterial.new()
	m.shader = FIRE_SHADER
	m.set_shader_parameter("energy", energy)
	q.material = m
	p.draw_pass_1 = q
	p.emitting = true
	return p

# --- The backdrop ----------------------------------------------------------------------------------

## The glacier wall square to the camera's view, far below the shelf (sheet 09), with the wound; the valley mist in
## front of its foot, red under the wound; and the red spill in the fog just over the cliff edge.
func _backdrop() -> void:
	var right := Vector3(0.7071, 0.0, -0.7071)      # screen right on the ground (the camera's fixed yaw)
	var toward := Vector3(0.7071, 0.0, 0.7071)      # towards the camera
	var c: Vector3 = lay.GLACIER_CENTRE
	var glen: float = lay.GLACIER_LENGTH
	var gh: float = lay.GLACIER_HEIGHT
	var wu: float = lay.WOUND_U
	var vy: float = lay.VALLEY_Y
	var n := 160
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4401
	var crest := PackedFloat32Array()
	for i in n + 1:
		crest.append(0.0)
	var noise := FastNoiseLite.new()
	noise.seed = 77
	noise.frequency = 0.012
	for i in n + 1:
		var u := float(i) / n
		var x := (u - 0.5) * glen
		var h := 0.74 + 0.2 * noise.get_noise_1d(x) + 0.06 * noise.get_noise_1d(x * 5.3)
		var dwound := absf(u - wu) * glen
		h -= 0.18 * exp(-dwound / 9.0)              # the crest splits where the wound is
		crest[i] = clampf(h, 0.4, 1.0)
	for i in n:
		for j: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 0], [i + 1, 1], [i, 1]]:
			var ji: int = j[0]
			var u := float(ji) / n
			var top: bool = j[1] == 1
			var bend := pow((u - 0.5) * 2.0, 2.0) * 60.0
			var p := c + right * (u - 0.5) * glen + toward * bend
			p.y = c.y - 12.0 + (crest[ji] * gh + 12.0 if top else 0.0)
			st.set_uv(Vector2(u, 1.0 if top else 0.0))
			st.set_normal(toward)
			st.add_vertex(p)
	glacier = MeshInstance3D.new()
	glacier.name = "Glacier"
	glacier.mesh = st.commit()
	glacier_material = ShaderMaterial.new()
	glacier_material.shader = BACKDROP_SHADER
	glacier_material.set_shader_parameter("wound", true)
	glacier_material.set_shader_parameter("wound_u", wu)
	glacier_material.set_shader_parameter("brightness", 1.0)
	glacier_material.set_shader_parameter("wound_glow", 6.0)
	glacier.material_override = glacier_material
	_backdrop_mats.append(glacier_material)
	glacier.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glacier.extra_cull_margin = 200.0
	add_child(glacier)
	# The valley floor and its mist, in front of the glacier's foot.
	var wound := c + right * (wu - 0.5) * glen
	for layer in [[0.0, 1.0, Color(0.11, 0.13, 0.19)], [7.0, 0.55, Color(0.26, 0.31, 0.40)], [16.0, 0.3, Color(0.30, 0.35, 0.44)]]:
		var plane := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(1600.0, 1600.0)
		plane.mesh = pm
		var m := ShaderMaterial.new()
		m.shader = MIST_SHADER
		m.set_shader_parameter("mist_color", layer[2])
		m.set_shader_parameter("opacity", layer[1])
		m.set_shader_parameter("wound_xz", Vector2(wound.x, wound.z))
		m.set_shader_parameter("red_glow", 1.6)
		m.set_shader_parameter("solid", 1.0 if layer[0] == 0.0 else 0.0)
		_backdrop_mats.append(m)
		plane.material_override = m
		plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plane.position = Vector3(c.x + 300.0, vy + float(layer[0]), c.z + 300.0)
		plane.name = "Valley" if layer[0] == 0.0 else "Mist"
		if layer[0] == 0.0:
			plane.add_to_group("shadow_floor")     # seen far below the shelf: the moon's shadow keeps its reach (NightLook)
		add_child(plane)
		if layer[0] == 7.0:
			mist = plane
