class_name ZoneDressing
extends SquareDressing
## What you see in an M4a zone, built at run time from its layout (scripts/world/zones/*_layout.gd; the builder made
## only colliders, the navmesh and markers from the same table). Saltwick Hold is M2's square dressing over the
## town's rows (houses, props, pines, the cliff, the backdrop), plus the market's new things. Drift Road and
## Blackpine Wood: snow over the shoulder, pines and rocks (one MultiMesh per model), wrecked sledges, drifts, logs,
## woodcutter huts (M2's kit houses), frozen streams, the sea ice below Drift Road, each edge's gate, bridge or pass,
## the waypoint (a cold blue-white ward flame on a carved stone in a ring of standing stones; M4a owner playtest), cellar doors and the event's props.
## A cellar: a stone room with torches.
## The work is split into steps (steps()) so a zone loading near an edge can build a few each frame (Zone).
## Kenney kits (CC0), re-tinted by M2's prop shader; the look does the work.

const S := preload("res://scripts/world/zones/zone_shape.gd")
const AI_PROPS := preload("res://scripts/world/ai_props.gd")
const ICE_COLOR := Color(0.16, 0.24, 0.34)

var zl: ZoneLayout                    ## the zone's layout instance
var y_offset := 0.0                   ## the snow sits a hair lower in each zone so overlapping grounds never fight
var waypoint_fire: Node3D
var waypoint_light: OmniLight3D
var event_nodes: Array[Node3D] = []   ## the event's props (the cairn, the frozen villagers, a break's target stand-ins)
var torches := 0
var ai_nodes: Array[Node3D] = []      ## M4e: the owner's Meshy props set down in this zone (the layout's ai_props)
var braziers: Array[Node3D] = []      ## M4e: Frostgate Mill's braziers (lit with the great fire)
var trees_placed := 0
var rocks_placed := 0
var _tree_list: Array = []
var _near_list: Array = []

## The build, as a list of steps (callables); run them all for a synchronous build.
func steps(w: Node3D, layout: ZoneLayout) -> Array[Callable]:
	world = w
	zl = layout
	var out: Array[Callable] = []
	if zl.kind == "town":
		lay = zl.get_script()
		out.append(_make_materials)
		out.append(_ground)
		var consts: Dictionary = (lay as Script).get_script_constant_map()
		for h: Array in consts.HOUSES:
			out.append(_house.bind(h))
		out.append(func() -> void:
			for p: Array in consts.PROPS:
				_prop(str(p[0]), Vector3(p[1], 0.0, p[2]), deg_to_rad(float(p[3])), float(p[4])))
		out.append(_pines)
		out.append(_cliff_lip)
		out.append(func() -> void:
			var fire := w.get_node_or_null("Fire") as Node3D
			if fire and fire.get_node_or_null("Flames") == null:
				_fire(fire))
		out.append(_backdrop)
		out.append(_town_extras)
		out.append(_chimney_smoke)
		if not zl.lanterns.is_empty():
			out.append(_wayfinding)
		if consts.has("WHALE_GATE_FEET"):
			out.append(_whale_gate.bind(consts.WHALE_GATE_FEET))
		out.append(_banners)
	elif zl.kind == "cellar":
		out.append(_make_materials)
		out.append(_cellar)
	elif zl.kind == "dungeon" and zl.mood == "mine":
		out.append(_make_materials)
		out.append(_mine_floor)
		out.append(_mine_walls)
		out.append(_mine_props)
	elif zl.kind == "dungeon" or zl.kind == "arena":
		out.append(_make_materials)
		out.append(_barrow_floor)
		out.append(_barrow_walls)
		out.append(_barrow_props)
	else:
		out.append(_make_materials)
		out.append(_outdoor_ground)
		# The trees are placed in their own step (the seeded scatter takes a few ms), then built in chunks.
		var chunk := 150
		var cell_chunk := 70              # perf: merging costs about 22 us a tree; ~1.5 ms a step
		out.append(func() -> void: _near_list = zl.near_trees())
		out.append(func() -> void: _tree_list = zl.wide_trees())
		out.append(func() -> void: _tree_list = zl.merge_trees(_near_list, _tree_list))
		# Perf (perf/world-frames): the pines are merged per square cell of the ground (TREE_CELL), so the camera and
		# each of the moon's shadow splits draw only the cells they see, two or three draws a cell. The same number
		# of steps as before, each building cells until it has placed about `cell_chunk` trees.
		out.append(func() -> void: _tree_cells = _cells_of(_tree_list))
		var n_steps := ceili(float(zl.tree_count + zl.near_tree_count) / cell_chunk)
		for i in n_steps:
			out.append(_tree_step.bind(cell_chunk, i == n_steps - 1))
		# The owner's TRELLIS rocks (prop plan batch 1) are about ten times the Kenney rocks' triangles: fewer a step.
		out.append(func() -> void: _rock_cells = _cells_of(zl.rocks()))
		for i in ceili(float(zl.rock_count) / ROCK_CHUNK):
			out.append(_rock_step.bind(ROCK_CHUNK))
		out.append(_rock_step.bind(1 << 30))
		for h: Array in zl.huts:
			out.append(_house.bind(h))
		for i in range(0, zl.obstacles.size(), OBSTACLE_CHUNK):
			out.append(_obstacles.bind(i))
		out.append(_merged_obstacles)
		out.append(_drifts)
		out.append(_streams)
		if zl.sea_side != 0 or not zl.drops.is_empty():
			out.append(_sea)
		if not zl.islands.is_empty():
			out.append(_islands)
		if zl.sea_side != 0 or not zl.drops.is_empty() or not zl.islands.is_empty():
			for i in BLOCK_STEPS:
				out.append(_block_step.bind(BLOCK_CHUNK, i == BLOCK_STEPS - 1))
		if not zl.lanterns.is_empty() or zl.guide_rope:
			out.append(_wayfinding)
	if zl.kind == "stronghold":
		out.append(_mill)
	out.append(_edges)
	out.append(_waypoint)
	out.append(_cellar_doors)
	out.append(_event_props)
	if not zl.caches.is_empty():
		out.append(_caches)
	if not zl.ai_props.is_empty():
		out.append(_ai_props)
	return out

## M4e town dressing: the owner's Meshy props (scripts/world/ai_props.gd), each in its own textured look; the builder made
## their colliders from the same table.
func _ai_props() -> void:
	var holder := Node3D.new()
	holder.name = "AIProps"
	add_child(holder)
	for i in zl.ai_props.size():
		var p: Dictionary = zl.ai_props[i]
		var n := AI_PROPS.instance(str(p.id), p.at, float(p.get("rot", 0.0)), float(p.get("scale", 1.0)))
		if n == null:
			continue
		n.name = "%s_%d" % [p.id, i]
		n.position.y = y_offset
		ai_look(n)
		holder.add_child(n)
		ai_nodes.append(n)
		if p.id == "mill_brazier":
			braziers.append(n)
	if fire_lit:
		_light_braziers()

## An AI prop in the kit's night look (SquareDressing.ai_material): one material per source material (per slot for
## props that share an atlas), so instances still batch.
func ai_look(n: Node3D) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var atlas := ""
		var id := str(n.get_meta("ai_id", ""))
		if id != "":
			atlas = str(AI_PROPS.row(id).get("texture", {}).get("atlas", ""))
		for k in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(k) as StandardMaterial3D
			if src == null or src.albedo_texture == null:
				continue
			mi.set_surface_override_material(k, ai_material(src, atlas))

## M4e (plan §3.1 "Life"): a thin plume of smoke from every chimney in town (the great fire keeps the only open flame).
func _chimney_smoke() -> void:
	for i in chimneys.size():
		var at := chimneys[i]
		var smoke := Feedback.make_steam()
		smoke.name = "ChimneySmoke%d" % i
		smoke.top_level = false
		smoke.amount = 10
		smoke.lifetime = 5.0
		smoke.position = at + Vector3(0, 1.4, 0)
		smoke.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 10, 8))
		smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var spm := (smoke.process_material as ParticleProcessMaterial).duplicate() as ParticleProcessMaterial
		spm.initial_velocity_min = 0.35
		spm.initial_velocity_max = 0.6
		spm.gravity = Vector3(0.3, 0.2, 0.08)
		var g := Gradient.new()
		g.set_color(0, Color(0.4, 0.42, 0.48, 0.0))      # moonlit grey: it reads against the night sky, not as a light
		g.set_color(1, Color(0.4, 0.42, 0.48, 0.0))
		g.add_point(0.25, Color(0.44, 0.46, 0.52, 0.2))
		var ramp := GradientTexture1D.new()
		ramp.gradient = g
		spm.color_ramp = ramp
		smoke.process_material = spm
		(smoke.draw_pass_1 as QuadMesh).size = Vector2(2.0, 2.0)
		smoke.emitting = true
		add_child(smoke)

## M4e (D6): each cache, a small iron-bound chest in the open at a dead end (low, so no collider: you stand at it to open
## it). The owner's Meshy stash chest a size smaller (2026-12-03 prop plan); the grey box only if its glb is missing.
func _caches() -> void:
	for c: Dictionary in zl.caches:
		var at: Vector2 = c.at
		_chest(self, "Cache_" + str(c.id), at, 0.4, 0.8, Vector3(1.1, 0.7, 0.75))

## A chest you open (a cache, a cellar's chest): the Meshy stash chest, looks only (the builder places the marker), at
## `scale_f`; the M4e grey box of `fallback` size if the glb is missing.
func _chest(parent: Node3D, n: String, at: Vector2, rot: float, scale_f: float, fallback: Vector3) -> Node3D:
	var chest := AI_PROPS.instance("stash_chest", at, rot, scale_f)
	if chest == null:
		chest = _box(parent, n, Vector3(at.x, 0, at.y), fallback, Color(0.34, 0.23, 0.14))
		chest.rotation.y = rot
		return chest
	chest.name = n
	chest.position.y = y_offset
	ai_look(chest)
	parent.add_child(chest)
	return chest

func build_all(w: Node3D, layout: ZoneLayout) -> void:
	for s in steps(w, layout):
		s.call()

func _ready() -> void:
	# A dressing that is a zone's child reads the zone's CELL through `lay` for the huts (M2's _house).
	pass

# --- Outdoor --------------------------------------------------------------------------------------

func _outdoor_ground() -> void:
	lay = zl
	# M4e: no snow over a drop (the ground falls away there: the sea ice shows below).
	var polys: Array = [zl.shoulder]
	for d: Dictionary in zl.drops:
		var next := []
		for q: PackedVector2Array in polys:
			var cut := Geometry2D.clip_polygons(q, d.poly)
			if cut.any(func(r: PackedVector2Array) -> bool: return Geometry2D.is_polygon_clockwise(r)):
				push_error("ZoneDressing: %s: a drop lies wholly inside the snow; it must reach past the shoulder" % zl.id)
				next.append(q)
				continue
			next.append_array(cut)
		polys = next
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for poly: PackedVector2Array in polys:
		var idx := Geometry2D.triangulate_polygon(poly)
		for i in range(0, idx.size(), 3):
			var t: Array[Vector3] = []
			for k in 3:
				var v: Vector2 = poly[idx[i + k]]
				t.append(Vector3(v.x, y_offset, v.y))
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
	# The snow shader treads at most 16 segments: the road's centre line, simplified to fit.
	var line := zl.centre
	var road: Array[Vector4] = []
	var step := maxi(1, int(ceil(float(line.size() - 1) / 16.0)))
	var i := 0
	while i < line.size() - 1:
		var j := mini(i + step, line.size() - 1)
		road.append(Vector4(line[i][0], line[i][1], line[j][0], line[j][1]))
		i = j
	ground_material.set_shader_parameter("road", road)
	ground_material.set_shader_parameter("road_count", road.size())
	ground_material.set_shader_parameter("road_width", zl.road_width)
	ground_material.set_shader_parameter("fire_xz", Vector2(9999.0, 9999.0))
	var gm := ground_map()
	if gm:
		var box: Rect2 = get_parent().get_meta("ground_box")
		ground_material.set_shader_parameter("use_ground_map", true)
		ground_material.set_shader_parameter("ground_map", gm)
		ground_material.set_shader_parameter("ground_box", Vector4(box.position.x, box.position.y, 1.0 / box.size.x, 1.0 / box.size.y))
	ground.material_override = ground_material
	add_child(ground)

## M4e: the zone's baked ground (tools/build_zones.gd, ZoneLayout.bake_ground()) as a texture, or null (an M4a zone, or
## a dressing built outside its zone).
func ground_map() -> ImageTexture:
	var z := get_parent()
	if z == null or not z.has_meta("ground"):
		return null
	var size: Vector2i = z.get_meta("ground_size")
	var raw := Marshalls.base64_to_raw(str(z.get_meta("ground"))).decompress(size.x * size.y * 4, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != size.x * size.y * 4:
		push_error("ZoneDressing: %s: the baked ground does not unpack" % zl.id)
		return null
	return ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, raw))

## Pines (black and close in Blackpine Wood): merged per cell (perf/world-frames; was a MultiMesh per model per
## chunk of 150, each as wide as the zone, so every pine was drawn in every pass wherever the camera was).
const TREE_CELL := 24.0               ## m: the side of a merged cell of pines or rocks
var _tree_cells: Array = []           ## [[cell, [tree...]], ...] still to build
var tree_cells := 0                   ## merged cells built (tests)

func _pine_materials() -> void:
	if zl.mood == "wood" and not _materials.has("_wood_done"):
		_materials["leafsDark"] = _prop_material(Color(0.045, 0.085, 0.09), 1.0, 0.18, 0.82)
		_materials["leafs"] = _prop_material(Color(0.05, 0.10, 0.10), 1.0, 0.18, 0.82)
		_materials["_wood_done"] = true
	if not _materials.has("_rim_done"):
		# A faint cold rim on the needles (M4a owner playtest: pines read as dark blobs at night): Tuning.pine_rim.
		for m: String in ["leafsDark", "leafs"]:
			if _materials.has(m):
				(_materials[m] as ShaderMaterial).set_shader_parameter("rim", Tuning.pine_rim)
		_materials["_rim_done"] = true

## Builds cells of pines until about `chunk` trees are placed (all that are left when `last`).
func _tree_step(chunk: int, last: bool) -> void:
	_pine_materials()
	var placed := 0
	while not _tree_cells.is_empty() and (last or placed < chunk):
		var c: Array = _tree_cells.pop_front()
		_merged_cell(PINE_MODELS, c[1], c[0], "Trees_%d_%d" % [(c[0] as Vector2i).x, (c[0] as Vector2i).y])
		placed += (c[1] as Array).size()
		trees_placed += (c[1] as Array).size()
		tree_cells += 1
	pine_count = trees_placed

## Pines or rocks [x, z, model, scale, rotation] by cell, in a stable order (along x, then z).
func _cells_of(list: Array) -> Array:
	var by_cell := {}
	for p: Array in list:
		var k := Vector2i(floori(float(p[0]) / TREE_CELL), floori(float(p[1]) / TREE_CELL))
		if not by_cell.has(k):
			by_cell[k] = []
		by_cell[k].append(p)
	var keys := by_cell.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	var out := []
	for k: Vector2i in keys:
		out.append([k, by_cell[k]])
	return out

## Perf (fix/blackpine-prep-stall): each kit mesh's surfaces read back from the renderer once per zone and merged from
## that CPU copy (scripts/world/cpu_mesh.gd says why: a real GPU's readback made Blackpine's dressing steps 15-50 ms).
const CpuMesh := preload("res://scripts/world/cpu_mesh.gd")
var _cpu := {}                        ## kit Mesh -> its CPU copy

func _cpu_mesh(m: Mesh) -> Mesh:
	if not _cpu.has(m):
		_cpu[m] = CpuMesh.of(m)
	return _cpu[m]

## One cell's models merged into one mesh, a surface per material (the prop shader reads only world position and
## normals, so a merged pine looks the same as an instanced one). The mesh sits at the cell's centre.
func _merged_cell(models: Array, list: Array, cell: Vector2i, n: String, y := NAN) -> MeshInstance3D:
	var base_y := y_offset if is_nan(y) else y
	var centre := Vector3((cell.x + 0.5) * TREE_CELL, 0.0, (cell.y + 0.5) * TREE_CELL)
	var tools := {}                   # material -> SurfaceTool
	var order: Array[Material] = []
	for p: Array in list:
		var model: String = models[int(p[2])]
		var sq := float(AI_SQUASH.get(model, 1.0))
		var t := Transform3D(Basis(Vector3.UP, float(p[4])).scaled(Vector3(1.0, sq, 1.0) * float(p[3])),
				Vector3(float(p[0]) - centre.x, base_y, float(p[1]) - centre.z))
		for part: Array in kit(model):
			var mesh: Mesh = part[0]
			var xf := t * (part[1] as Transform3D)
			for si in mesh.get_surface_count():
				var mat := mesh.surface_get_material(si)
				if not tools.has(mat):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					tools[mat] = st
					order.append(mat)
				(tools[mat] as SurfaceTool).append_from(_cpu_mesh(mesh), si, xf)
	var am := ArrayMesh.new()
	for mat in order:
		(tools[mat] as SurfaceTool).commit(am)
		am.surface_set_material(am.get_surface_count() - 1, mat)
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = am
	mi.position = centre
	add_child(mi)
	return mi

var _rock_cells: Array = []
const ROCK_CHUNK := 24                ## rocks (or cliff blocks) merged a dressing step: about 2-3 ms


## Builds cells of rocks until about `chunk` rocks are placed.
func _rock_step(chunk: int) -> void:
	var placed := 0
	while not _rock_cells.is_empty() and placed < chunk:
		var c: Array = _rock_cells.pop_front()
		_merged_cell(ROCK_MODELS, c[1], c[0], "Rocks_%d_%d" % [(c[0] as Vector2i).x, (c[0] as Vector2i).y])
		placed += (c[1] as Array).size()
		rocks_placed += (c[1] as Array).size()

func _multimesh(model: String, list: Array, n: String) -> void:
	for part: Array in kit(model):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = part[0]
		mm.instance_count = list.size()
		for i in list.size():
			var p: Array = list[i]
			var t := Transform3D(Basis(Vector3.UP, float(p[4])).scaled(Vector3.ONE * float(p[3])), Vector3(p[0], y_offset, p[1]))
			mm.set_instance_transform(i, t * (part[1] as Transform3D))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = n
		mmi.multimesh = mm
		add_child(mmi)

## Wrecked sledges (a tipped cart with broken planks), rocks and logs on the road.
## In chunks of OBSTACLE_CHUNK (the road pines made it one long step for the background dressing).
const OBSTACLE_CHUNK := 24

func _obstacles(from := 0) -> void:
	var holder := get_node_or_null("Obstacles") as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = "Obstacles"
		add_child(holder)
	for o: Dictionary in zl.obstacles.slice(from, from + OBSTACLE_CHUNK):
		var at: Vector2 = o.at
		var pos := Vector3(at.x, 0.0, at.y)
		match str(o.model):
			"sledge":
				var s := place("town/cart", pos + Vector3(0, -0.15, 0), float(o.rot), 2.2, holder)
				s.rotation.z = 0.32
				s.name = "Sledge"
				place("town/planks", pos + Vector3(1.2, 0.0, 1.0).rotated(Vector3.UP, float(o.rot)), float(o.rot) + 0.7, 2.0, holder)
			"pillar":
				pass
			_:
				# Perf: merged per cell with the others of its kind at the end (_merged_obstacles).
				_obstacle_list.append([at.x, at.y, str(o.model), float(o.scale), float(o.rot)])

## Perf (perf/world-frames): the road's pines, logs and rocks (a node per kit mesh before) merged per cell.
var _obstacle_list: Array = []

func _merged_obstacles() -> void:
	if _obstacle_list.is_empty():
		return
	var holder := get_node("Obstacles") as Node3D
	var models: Array = []
	var list := []
	for o: Array in _obstacle_list:
		if not models.has(o[2]):
			models.append(o[2])
		list.append([o[0], o[1], models.find(o[2]), o[3], o[4]])
	for c: Array in _cells_of(list):
		var mi := _merged_cell(models, c[1], c[0], "Road_%d_%d" % [(c[0] as Vector2i).x, (c[0] as Vector2i).y], 0.0)
		mi.reparent(holder, false)
		pieces += (c[1] as Array).size()
	_obstacle_list.clear()

## Snow mounds on the road (no collider): squashed spheres in the snow's colour.
func _drifts() -> void:
	if zl.drifts.is_empty():
		return
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 12
	sm.rings = 6
	sm.material = _prop_material(Color(0.78, 0.83, 0.89), 1.0, -1.0, 1.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = sm
	mm.instance_count = zl.drifts.size()
	for i in zl.drifts.size():
		var d: Array = zl.drifts[i]
		var s := 0.9 + 0.9 * float(d[3])
		var b := Basis(Vector3.UP, float(d[2])).scaled(Vector3(s * 1.7, 0.22 + 0.12 * float(d[3]), s))
		mm.set_instance_transform(i, Transform3D(b, Vector3(d[0], y_offset - 0.08, d[1])))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Drifts"
	mmi.multimesh = mm
	add_child(mmi)

## Frozen streams: dark glossy ice strips across the ground (walkable).
func _streams() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = ICE_COLOR
	mat.roughness = 0.12
	mat.metallic_specular = 0.9
	for i in zl.streams.size():
		var s: Dictionary = zl.streams[i]
		var a: Vector2 = s.a
		var b: Vector2 = s.b
		var mi := MeshInstance3D.new()
		mi.name = "Stream%d" % i
		var pm := PlaneMesh.new()
		pm.size = Vector2(float(s.width), a.distance_to(b))
		mi.mesh = pm
		mi.material_override = mat
		var mid := (a + b) * 0.5
		mi.position = Vector3(mid.x, y_offset + 0.015, mid.y)
		mi.rotation.y = -atan2(b.y - a.y, b.x - a.x) + PI * 0.5
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

## Drift Road's sea: grey sea ice far below on its right side, black rock along the drop.
func _sea() -> void:
	var mi := MeshInstance3D.new()
	mi.name = "SeaIce"
	var pm := PlaneMesh.new()
	pm.size = Vector2(500.0, 700.0)
	mi.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.20, 0.24, 0.27)
	mat.roughness = 0.35
	mi.material_override = mat
	mi.position = Vector3(-260.0, -14.0, -260.0)
	if zl.multi_path() and not zl.drops.is_empty():
		# M4e: the ice under the drops, 60 m past them (the coast's drops reach in where the corridor's half did not); a
		# ravine's frozen river lies deeper and darker (Blackpine's Blackwater Ravine, 40 m down).
		var box := Rect2((zl.drops[0].poly as PackedVector2Array)[0], Vector2.ZERO)
		for d: Dictionary in zl.drops:
			for v: Vector2 in (d.poly as PackedVector2Array):
				box = box.expand(v)
		box = box.grow(60.0)
		pm.size = box.size
		var depth: float = DROP_DEPTH.get(str(zl.drops[0].get("kind", "sea")), 14.0)
		mi.position = Vector3(box.get_center().x, -depth, box.get_center().y)
		if str(zl.drops[0].get("kind", "sea")) != "sea":
			mat.albedo_color = Color(0.13, 0.16, 0.21)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Seen far below the road: the moon's shadow reaches it (NightLook). M4e: only the sea ice (14 m down, as M4a's): a
	# ravine's or gorge's dim river far below needs no shadow, and in its group it would hold the whole zone at the full
	# 70 m shadow (perf/world-frames' fit).
	if not zl.multi_path() or str(zl.drops[0].get("kind", "sea")) == "sea":
		mi.add_to_group("shadow_floor")
	add_child(mi)
	# The rock lip along the walk's sea side (the second half of the corridor polygon; M4e: the walk's sides that face a
	# drop).
	var n := zl.walk.size() / 2
	var rng := RandomNumberGenerator.new()
	rng.seed = zl.seed_value + 99
	var list := []
	var drops := zl.drop_polys()
	for i in range(0 if zl.multi_path() else n, zl.walk.size() - (0 if zl.multi_path() else 1)):
		var a: Vector2 = zl.walk[i]
		var b: Vector2 = zl.walk[(i + 1) % zl.walk.size()]
		if zl.multi_path() and not S.in_any((a + b) * 0.5, drops, 6.0):
			continue
		var steps_n := maxi(1, int(a.distance_to(b) / 2.6))
		var dir := (b - a).normalized()
		var outv := Vector2(dir.y, -dir.x)
		for s in steps_n:
			var p := a.lerp(b, (s + rng.randf()) / steps_n) + outv * rng.randf_range(0.6, 1.6)
			list.append([p.x, p.y, 0, rng.randf_range(1.4, 2.4), rng.randf() * TAU])
	for c: Array in _cells_of(list):
		_block_cells.append([c[0], c[1], "SeaLip"])

## M4e: an island (solid ground inside the walk, that a loop goes round): black rock blocks along its edge and a few
## inside, merged per cell like the pines: the owner's TRELLIS cliff block (prop plan batch 1, 2026-12-03).
const WHEEL_SCALE := 1.5              ## Frostgate Mill's water wheel (M4e: 1.5x)
const ISLAND_RIM_INSET := 1.8         ## m: the island's edge rocks stand this far inside its walls
const DROP_DEPTH := {"sea": 14.0, "ravine": 40.0, "gorge": 30.0}   ## m below the road: what lies at the foot of a drop

func _islands() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = zl.seed_value + 77
	var list := []
	for isl: PackedVector2Array in zl.islands:
		# The edge blocks stand just inside the island's walls (none on the walkable ground round it).
		var rim: PackedVector2Array = S._largest(S.offset(S.ccw(isl), -ISLAND_RIM_INSET))
		for i in rim.size():
			var a: Vector2 = rim[i]
			var b: Vector2 = rim[(i + 1) % rim.size()]
			var steps_n := maxi(1, int(a.distance_to(b) / 2.0))
			for k in steps_n:
				var p := a.lerp(b, (k + rng.randf()) / steps_n)
				list.append([p.x, p.y, 0, rng.randf_range(1.4, 2.0), rng.randf() * TAU])
		var box := Rect2(isl[0], Vector2.ZERO)
		for v in isl:
			box = box.expand(v)
		for k in int(absf(S.area(isl)) / 30.0):
			var p := Vector2(rng.randf_range(box.position.x, box.end.x), rng.randf_range(box.position.y, box.end.y))
			if S.in_poly(p, isl) and S.edge_distance(p, isl) > 2.0:
				list.append([p.x, p.y, 0, rng.randf_range(2.2, 3.4), rng.randf() * TAU])
	if zl.mood == "wood":
		# A pine stand (Blackpine): close pines over the island, a few rocks at its edge.
		_pine_materials()
		var pines := []
		for isl: PackedVector2Array in zl.islands:
			var box := Rect2(isl[0], Vector2.ZERO)
			for v in isl:
				box = box.expand(v)
			for k in int(absf(S.area(isl)) / 9.0):
				var p := Vector2(rng.randf_range(box.position.x, box.end.x), rng.randf_range(box.position.y, box.end.y))
				if S.in_poly(p, isl) and S.edge_distance(p, isl) > 1.4:
					pines.append([p.x, p.y, rng.randi_range(0, 5), rng.randf_range(3.6, 6.0), rng.randf() * TAU])
		for c: Array in _cells_of(pines):
			_merged_cell(PINE_MODELS, c[1], c[0], "Island_%d_%d_pines" % [(c[0] as Vector2i).x, (c[0] as Vector2i).y])
		list = list.filter(func(p: Array) -> bool: return rng.randf() < 0.35)
	for c: Array in _cells_of(list):
		_block_cells.append([c[0], c[1], "Island"])

## The sea lip's and the islands' cliff blocks (the owner's TRELLIS cliff block, about a hundred times the Kenney cube's
## triangles), merged per cell over the steps after them: cells until about `chunk` blocks (all that are left when
## `last`).
const BLOCK_STEPS := 12
const BLOCK_CHUNK := 16               ## cliff blocks merged a step (each scaled up 1.4-3.4: about 4 ms)
var _block_cells: Array = []          ## [[cell, [block...], name], ...] still to build

func _block_step(chunk: int, last: bool) -> void:
	var placed := 0
	while not _block_cells.is_empty() and (last or placed < chunk):
		var c: Array = _block_cells.pop_front()
		_merged_cell(["ai/cliff_block"], c[1], c[0], "%s_%d_%d" % [c[2], (c[0] as Vector2i).x, (c[0] as Vector2i).y])
		placed += (c[1] as Array).size()

## M4e wayfinding (rule 9, rule 13): a warm lantern on a post at each junction (an unshadowed light, kept dimmer than a
## fire), and in the Whiteout zone guide-rope posts along the main road. The posts are thin (no collider: you brush past
## them) and merged into one mesh; grey placeholders until the Rimeblood kit (plan K1/K2).
var lantern_lights: Array[OmniLight3D] = []
var guide_post_count := 0

func _wayfinding() -> void:
	# Lighter wood and the props' cold rim: the thin posts drew as black lines at night (owner playtest 2026-12-03).
	var wood := _prop_material(Color(0.34, 0.26, 0.2), 0.6, 0.85, 0.75)
	wood.set_shader_parameter("rim", Tuning.ai_prop_rim * 1.7)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var post := CylinderMesh.new()
	post.top_radius = 0.09
	post.bottom_radius = 0.12
	post.height = 1.5
	var tall := CylinderMesh.new()
	tall.top_radius = 0.1
	tall.bottom_radius = 0.14
	tall.height = 2.4
	var any := false
	for p: Vector2 in zl.guide_posts():
		st.append_from(post, 0, Transform3D(Basis(), Vector3(p.x, y_offset + 0.75, p.y)))
		guide_post_count += 1
		any = true
	for at: Vector2 in zl.lantern_spots():
		st.append_from(tall, 0, Transform3D(Basis(), Vector3(at.x, y_offset + 1.2, at.y)))
		any = true
		var glow := OmniLight3D.new()
		glow.name = "Lantern_%d_%d" % [roundi(at.x), roundi(at.y)]
		glow.light_color = Color(1.0, 0.6, 0.25)
		# In town, kept dimmer than the great fire (plan §3.1).
		glow.light_energy = Tuning.look_lantern_energy * (1.0 if zl.kind == "town" else 1.3)
		glow.omni_range = Tuning.look_lantern_range * (1.0 if zl.kind == "town" else 1.15)
		glow.omni_attenuation = Tuning.look_fire_attenuation
		glow.shadow_enabled = false
		glow.position = Vector3(at.x, 2.3, at.y)
		add_child(glow)
		lantern_lights.append(glow)
		var lamp := MeshInstance3D.new()
		lamp.name = "LanternGlass"
		var bm := BoxMesh.new()
		bm.size = Vector3(0.28, 0.36, 0.28)
		lamp.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.62, 0.28)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.55, 0.2)
		m.emission_energy_multiplier = 1.4
		lamp.material_override = m
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.position = Vector3(at.x, 2.25, at.y)
		add_child(lamp)
	if any:
		var mi := MeshInstance3D.new()
		mi.name = "Posts"
		mi.mesh = st.commit()
		mi.material_override = wood
		add_child(mi)


# --- Town extras, cellars, edges, waypoints, doors, events -------------------------------------------

## M4a: the one AI test prop (assets/AI_ASSETS.md): the ward banner, a pipeline mesh (tools/art/build_banner.py) with the
## owner's AI canvas laid on its cloth, alpha-cut so the torn hem stays torn. No collider: you walk round its pole.
const BANNERS := [Vector3(4.2, 0.0, 3.6), Vector3(25.5, 0.0, -6.0)]
const BANNER_GLB := "res://assets/art/props/ward_banner.glb"
const BANNER_TEX := "res://assets/art/ai/ward_banner.png"
var banners: Array[Node3D] = []

func _banners() -> void:
	if not ResourceLoader.exists(BANNER_GLB) or not ResourceLoader.exists(BANNER_TEX):
		return
	var cloth := StandardMaterial3D.new()
	cloth.albedo_texture = load(BANNER_TEX)
	cloth.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	cloth.alpha_scissor_threshold = 0.5
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.roughness = 0.95
	cloth.albedo_color = Color(0.82, 0.8, 0.78)      # a little under the kit's night tint, so it sits with the houses
	for i in BANNERS.size():
		var b: Node3D = (load(BANNER_GLB) as PackedScene).instantiate()
		b.name = "WardBanner%d" % i
		b.position = BANNERS[i]
		b.rotation.y = PI * 0.25                      # its face towards the fixed camera
		add_child(b)
		for n in b.find_children("*", "MeshInstance3D"):
			var mi := n as MeshInstance3D
			for k in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(k)
				if m and m.resource_name == "banner_cloth":
					mi.set_surface_override_material(k, cloth)
				elif m and m.resource_name == "banner_wood":
					mi.set_surface_override_material(k, _prop_material(Color(0.24, 0.17, 0.12), 0.8, 0.6, 0.7))
		banners.append(b)

## The market: the stash's chest, Tova's and Hessa's signs of trade (a herb rack, an ice block), the forge's glow.
func _town_extras() -> void:
	var holder := Node3D.new()
	holder.name = "Market"
	add_child(holder)
	for p: Dictionary in zl.places:
		var at: Vector2 = p.at
		var pos := Vector3(at.x, 0.0, at.y)
		match str(p.kind):
			"stash":
				# M4e: the Meshy stash chest stands here when the layout sets it down (_ai_props).
				if not zl.ai_props.any(func(a: Dictionary) -> bool: return a.id == "stash_chest" and (a.at as Vector2).distance_to(at) < 1.5):
					_box(holder, "StashChest", pos, Vector3(1.4, 0.9, 0.9), Color(0.3, 0.2, 0.14))
			"hessa":
				var ice := _box(holder, "IceBlock", pos + Vector3(1.4, 0, -0.6), Vector3(1.0, 1.0, 1.0), Color(0.55, 0.7, 0.85))
				(ice.material_override as ShaderMaterial).set_shader_parameter("snow", 0.2)
			"brannoc":
				var glow := OmniLight3D.new()
				glow.name = "ForgeGlow"
				glow.light_color = Color(1.0, 0.45, 0.12)
				glow.light_energy = 1.6
				glow.omni_range = 6.0
				glow.position = pos + Vector3(3.0, 1.2, 0.0)
				holder.add_child(glow)

## M4e S7 (plan §3.1): the whale-rib gate, two great ribs lashed into an arch over the gate lane, their feet just outside
## its walls. A grey-bone placeholder (bent cylinders merged into one mesh) until the Rimeblood kit's landmark (K2).
func _whale_gate(feet: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var apex_y := 7.6
	var mid: Vector2 = ((feet[0] as Vector2) + (feet[1] as Vector2)) * 0.5
	for f: Vector2 in feet:
		var pts: Array[Vector3] = []
		for k in 9:
			var t := k / 8.0
			var xz := f.lerp(mid, sin(t * PI * 0.5) * 0.98)
			pts.append(Vector3(xz.x, apex_y * sin(t * PI * 0.5) + 0.2 * sin(t * PI), xz.y + 0.6 * sin(t * PI)))
		for k in pts.size() - 1:
			var a := pts[k]
			var b := pts[k + 1]
			var cm := CylinderMesh.new()
			cm.top_radius = lerpf(0.34, 0.2, (k + 1) / 8.0)
			cm.bottom_radius = lerpf(0.34, 0.2, k / 8.0)
			cm.height = a.distance_to(b) + 0.15
			cm.radial_segments = 8
			var up := (b - a).normalized()
			var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
			var basis := Basis(side, up, side.cross(up)).orthonormalized()
			st.append_from(cm, 0, Transform3D(basis, (a + b) * 0.5))
	var mi := MeshInstance3D.new()
	mi.name = "WhaleGate"
	mi.mesh = st.commit()
	mi.material_override = _prop_material(Color(0.72, 0.69, 0.62), 0.6, 0.7, 0.6)
	add_child(mi)

func _box(parent: Node3D, n: String, pos: Vector3, size: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _prop_material(c, 0.8, 0.6, 0.6)
	mi.position = pos + Vector3(0, size.y * 0.5, 0)
	parent.add_child(mi)
	return mi

func _cellar() -> void:
	var cl: Variant = zl
	var floor_mi := MeshInstance3D.new()
	floor_mi.name = "Floor"
	var pm := PlaneMesh.new()
	var fb := Rect2(cl.walk[0], Vector2.ZERO)
	for v: Vector2 in cl.walk:
		fb = fb.expand(v)
	fb = fb.grow(3.0)
	pm.size = fb.size
	floor_mi.mesh = pm
	floor_mi.material_override = _prop_material(Color(0.16, 0.16, 0.19), 0.15, 0.9, 0.7)
	floor_mi.position = Vector3(fb.get_center().x, 0.0, fb.get_center().y)
	add_child(floor_mi)
	_cellar_light(cl)
	var wall_mat := _prop_material(Color(0.2, 0.21, 0.25), 0.3, 0.85, 0.7)
	var w: PackedVector2Array = cl.walk
	for i in w.size():
		var a: Vector2 = w[i]
		var b: Vector2 = w[(i + 1) % w.size()]
		if a.distance_to(b) < 0.5:
			continue
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(a.distance_to(b) + 0.8, 3.4, 0.8)
		mi.mesh = bm
		mi.material_override = wall_mat
		var mid := (a + b) * 0.5
		mi.position = Vector3(mid.x, 1.7, mid.y)
		mi.rotation.y = -atan2(b.y - a.y, b.x - a.x)
		add_child(mi)
	for ob: Dictionary in cl.obstacles:
		var at: Vector2 = ob.at
		var pil := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.6
		cm.bottom_radius = 0.75
		cm.height = 3.4
		pil.mesh = cm
		pil.material_override = wall_mat
		pil.position = Vector3(at.x, 1.7, at.y)
		add_child(pil)
	for t: Vector2 in cl.get("torches"):
		var torch := Node3D.new()
		torch.name = "Torch%d" % torches
		torch.position = Vector3(t.x, 1.8, t.y)
		add_child(torch)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.54, 0.16)
		l.light_energy = 2.2
		l.omni_range = 9.0
		l.shadow_enabled = false
		torch.add_child(l)
		torch.add_child(_particles("Flame", 12, 0.6, Vector3.ZERO, 0.08, Vector2(0.5, 1.0), Vector3(0, 0.4, 0), 0.16,
				[Color(1.0, 0.85, 0.45, 0.0), Color(1.0, 0.62, 0.2, 0.9), Color(0.6, 0.08, 0.02, 0.0)], 1.5))
		torches += 1
	var chest_at: Vector2 = cl.get("chest_at")
	_chest(self, "Chest", chest_at, 0.0, 1.0, Vector3(1.3, 0.85, 0.85))
	var ex: Vector2 = cl.get("exit_at")
	var shaft := OmniLight3D.new()
	shaft.name = "StairLight"
	shaft.light_color = Color(0.55, 0.65, 0.9)
	shaft.light_energy = 1.4
	shaft.omni_range = 6.0
	shaft.position = Vector3(ex.x, 3.0, ex.y + 1.0)
	add_child(shaft)

## M4e S8 (plan §3.5): each cellar's own light. The Ice-House: one shaft of cold light from a roof hatch (sheet 04). The
## Charcoal Kiln: the one warm cellar, an ember glow. The Salting Shed: a cold sea draught's grey light; the Root Cellar:
## dim earth. No shadows. (Their props, barrels, ice blocks on straw, shelves and roots, come with the Rimeblood kit.)
func _cellar_light(cl: Variant) -> void:
	var o: Vector2 = cl.get("origin")
	match str(cl.get("look")):
		"ice_house":
			var shaft := SpotLight3D.new()
			shaft.name = "RoofShaft"
			shaft.light_color = Color(0.7, 0.8, 1.0)
			shaft.light_energy = 3.0
			shaft.spot_range = 9.0
			shaft.spot_angle = 18.0
			shaft.shadow_enabled = false
			shaft.position = Vector3(o.x + 3.0, 7.5, o.y - 2.0)
			shaft.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			add_child(shaft)
		"charcoal_kiln":
			var ember := OmniLight3D.new()
			ember.name = "KilnEmbers"
			ember.light_color = Color(1.0, 0.38, 0.1)
			ember.light_energy = 1.8
			ember.omni_range = 8.0
			ember.shadow_enabled = false
			ember.position = Vector3(o.x - 4.0, 0.8, o.y - 4.0)
			add_child(ember)
		"undercliff":
			# C1: the Undercliff, behind Weeping Falls' lowest ice curtain: pale light through the ice at the mouth.
			var curtain := OmniLight3D.new()
			curtain.name = "IceCurtain"
			curtain.light_color = Color(0.72, 0.82, 0.95)
			curtain.light_energy = 1.2
			curtain.omni_range = 12.0
			curtain.shadow_enabled = false
			curtain.position = Vector3(o.x, 2.6, o.y + 6.0)
			add_child(curtain)
		"salting_shed":
			var draught := OmniLight3D.new()
			draught.name = "SeaDraught"
			draught.light_color = Color(0.6, 0.68, 0.78)
			draught.light_energy = 0.8
			draught.omni_range = 10.0
			draught.shadow_enabled = false
			draught.position = Vector3(o.x + 8.0, 2.4, o.y)
			add_child(draught)

# --- M4c: the Thaw Barrows and the Gnawing Hall ------------------------------------------------------------

var fire_bowls: Array[Node3D] = []    ## the Gnawing Hall's four fire bowls (lit)
var stairs: Array[Node3D] = []

## The barrow's floor: packed earth and old stone under the whole walkable shape.
func _barrow_floor() -> void:
	var poly: PackedVector2Array = Geometry2D.offset_polygon(zl.walk, 0.8)[0]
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
			st.set_uv(Vector2(v.x, v.z) * 0.2)
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.name = "Floor"
	mi.mesh = st.commit()
	mi.material_override = _prop_material(Color(0.24, 0.22, 0.23), 0.05, 0.9, 0.7)
	add_child(mi)
	# A cold light from the barrow's smoke holes, so the floor and the dead read between the torches (§9: never a black
	# shape on black).
	var sky := DirectionalLight3D.new()
	sky.name = "BarrowLight"
	sky.light_color = Color(0.55, 0.62, 0.8)
	sky.light_energy = 0.35
	sky.rotation_degrees = Vector3(-70.0, 30.0, 0.0)
	sky.shadow_enabled = false
	add_child(sky)

## Walls of piled stone along the walkable edge, and stone pillars.
## Perf (perf/world-frames, part 2): the wall boxes and pillars are merged into one mesh per TREE_CELL square (they share
## one material), as the outdoor zones' pines and rocks are, so the camera and each of the moon's shadow splits draw
## only the cells they see: a floor's ~150-200 wall and pillar nodes become a few dozen. Same shapes, same places.
var barrow_wall_pieces := 0           ## wall boxes and pillars placed (tests)
func _barrow_walls() -> void:
	var wall_mat := _prop_material(Color(0.19, 0.19, 0.22), 0.25, 0.85, 0.7)
	var cells := {}                   # Vector2i -> SurfaceTool
	var add := func(m: Mesh, xf: Transform3D) -> void:
		var c := Vector2i(floori(xf.origin.x / TREE_CELL), floori(xf.origin.z / TREE_CELL))
		if not cells.has(c):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			cells[c] = st
		var centre := Vector3((c.x + 0.5) * TREE_CELL, 0.0, (c.y + 0.5) * TREE_CELL)
		(cells[c] as SurfaceTool).append_from(m, 0, Transform3D(xf.basis, xf.origin - centre))
		barrow_wall_pieces += 1
	var w: PackedVector2Array = zl.walk
	for i in w.size():
		var a: Vector2 = w[i]
		var b: Vector2 = w[(i + 1) % w.size()]
		if a.distance_to(b) < 0.3:
			continue
		var bm := BoxMesh.new()
		bm.size = Vector3(a.distance_to(b) + 0.8, 3.6, 0.8)
		var mid := (a + b) * 0.5
		add.call(bm, Transform3D(Basis(Vector3.UP, -atan2(b.y - a.y, b.x - a.x)), Vector3(mid.x, 1.8, mid.y)))
	var cm := CylinderMesh.new()
	cm.top_radius = 0.6
	cm.bottom_radius = 0.75
	cm.height = 3.4
	for ob: Dictionary in zl.obstacles:
		if str(ob.model) != "pillar":
			continue
		var at: Vector2 = ob.at
		add.call(cm, Transform3D(Basis.IDENTITY, Vector3(at.x, 1.7, at.y)))
	for c: Vector2i in cells:
		var mi := MeshInstance3D.new()
		mi.name = "Walls_%d_%d" % [c.x, c.y]
		mi.mesh = (cells[c] as SurfaceTool).commit()
		mi.material_override = wall_mat
		mi.position = Vector3((c.x + 0.5) * TREE_CELL, 0.0, (c.y + 0.5) * TREE_CELL)
		add_child(mi)

## Torches, the stairs (a cold light falls down the way up; a warm glow climbs from below), the hall's fire bowls.
func _barrow_props() -> void:
	for t: Vector2 in zl.get("torches"):
		var torch := Node3D.new()
		torch.name = "Torch%d" % torches
		torch.position = Vector3(t.x, 2.0, t.y)
		add_child(torch)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.5, 0.16)
		l.light_energy = 2.6
		l.omni_range = 11.0
		l.shadow_enabled = false
		torch.add_child(l)
		torch.add_child(_particles("Flame", 10, 0.6, Vector3.ZERO, 0.08, Vector2(0.5, 1.0), Vector3(0, 0.4, 0), 0.16,
				[Color(1.0, 0.85, 0.45, 0.0), Color(1.0, 0.62, 0.2, 0.9), Color(0.6, 0.08, 0.02, 0.0)], 1.5))
		torches += 1
	_stairs()
	if zl.kind == "arena":
		_fire_bowls()

## The stairs (a cold light falls down the way up; a warm glow climbs from below).
func _stairs() -> void:
	for p: Dictionary in zl.places:
		var k := str(p.kind)
		if not k in ["stair_up", "stair_down", "hall_door"]:
			continue
		var at: Vector2 = p.at
		var holder := Node3D.new()
		holder.name = String(k).capitalize().replace(" ", "")
		holder.position = Vector3(at.x, 0, at.y)
		add_child(holder)
		stairs.append(holder)
		var steps := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.6, 0.25 if k == "stair_down" else 0.6, 2.6)
		steps.mesh = bm
		var dark := StandardMaterial3D.new()
		dark.albedo_color = Color(0.02, 0.02, 0.025) if k == "stair_down" or k == "hall_door" else Color(0.25, 0.25, 0.28)
		steps.material_override = dark
		steps.position.y = 0.12 if k == "stair_down" else 0.3
		holder.add_child(steps)
		var l := OmniLight3D.new()
		l.light_color = Color(0.55, 0.65, 0.9) if k == "stair_up" else Color(1.0, 0.35, 0.12)
		l.light_energy = 1.6
		l.omni_range = 6.0
		l.position = Vector3(0, 2.5, 0)
		holder.add_child(l)

func _fire_bowls() -> void:
	for b: Vector2 in zl.get("bowls"):
		var bowl := Node3D.new()
		bowl.name = "FireBowl%d" % fire_bowls.size()
		bowl.position = Vector3(b.x, 0, b.y)
		add_child(bowl)
		var cm := CylinderMesh.new()
		cm.top_radius = 0.85
		cm.bottom_radius = 0.45
		cm.height = 1.1
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.material_override = _prop_material(Color(0.18, 0.14, 0.11), 0.0, 0.9, 0.7)
		mi.position.y = 0.55
		bowl.add_child(mi)
		var top := Node3D.new()
		top.name = "Fire"
		top.position.y = 1.0
		top.scale = Vector3.ONE * 0.45
		bowl.add_child(top)
		_fire(top)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.54, 0.16)
		light.light_energy = 4.0
		light.omni_range = 14.0
		light.position = Vector3(0, 2.0, 0)
		bowl.add_child(light)
		fire_bowls.append(bowl)

## Each edge: a palisade gate (Saltwick), a plank bridge over a frozen stream (Drift Road / Blackpine Wood), or a
## pass choked with rocks and fallen pines (towards Frostgate Mill; closed until M4b).
func _edges() -> void:
	for e: Dictionary in zl.edges:
		var at: Vector2 = e.at
		var outv: Vector2 = e.out
		var side := Vector2(-outv.y, outv.x)
		var half := float(e.half)
		var rot := atan2(outv.x, outv.y)
		var holder := Node3D.new()
		holder.name = "Edge_" + str(e.id)
		add_child(holder)
		match str(e.kind):
			"gate":
				if zl.id == "frostgate_mill":
					# C1: the Mill Head gate, a timber palisade behind the fire (the Falls Road's side builds nothing).
					# Every piece stands off the walk (no solid on the navmesh).
					for s: float in [-1.0, 1.0]:
						var gpost := at + side * (half + 1.2) * s
						if not S.in_poly(gpost, zl.walk) and S.edge_distance(gpost, zl.walk) > 0.8:
							place("town/poles", Vector3(gpost.x, 0, gpost.y), rot, 3.6, holder)
						for k in range(1, 7):
							var p := at + side * (half + 1.2 + k * 2.4) * s
							if not S.in_poly(p, zl.walk) and S.edge_distance(p, zl.walk) > 1.6:
								place("town/fence", Vector3(p.x, 0, p.y), rot + PI * 0.5, 2.6, holder)
					continue
				if zl.kind != "town":
					continue      # the town builds its gate; the road outside does not build it twice
				for s: float in [-1.0, 1.0]:
					var post := side * (half + 0.4) * s
					place("town/poles", Vector3(at.x + post.x, 0, at.y + post.y), rot, 3.2, holder)
					for k in range(1, 5):
						var p := at + side * (half + 0.4 + k * 2.4) * s
						place("town/fence", Vector3(p.x, 0, p.y), rot + PI * 0.5, 2.6, holder)
			"bridge":
				if zl.id != "drift_road":
					continue      # one bridge: Drift Road's side builds it
				var ice := MeshInstance3D.new()
				var pm := PlaneMesh.new()
				pm.size = Vector2(60.0, 7.0)
				ice.mesh = pm
				var mat := StandardMaterial3D.new()
				mat.albedo_color = ICE_COLOR
				mat.roughness = 0.12
				ice.material_override = mat
				ice.position = Vector3(at.x, -0.6, at.y)
				ice.rotation.y = rot + PI * 0.5
				holder.add_child(ice)
				# A plank deck across the stream (thin boards, not kit blocks) and a rail each side.
				var deck := MeshInstance3D.new()
				deck.name = "Deck"
				var bm := BoxMesh.new()
				bm.size = Vector3(half * 2.0 + 0.6, 0.12, 8.0)
				deck.mesh = bm
				deck.material_override = _prop_material(Color(0.30, 0.22, 0.16), 1.0, 0.6, 0.65)
				deck.position = Vector3(at.x, 0.03, at.y)
				deck.rotation.y = rot
				holder.add_child(deck)
				for s: float in [-1.0, 1.0]:
					for k in range(-1, 2):
						var p := at + side * (half + 0.3) * s + outv * (k * 2.6)
						place("town/fence", Vector3(p.x, 0, p.y), rot, 2.6, holder)
			"pass":
				var rng := RandomNumberGenerator.new()
				rng.seed = 31
				if str(e.get("closed", "")) != "":
					# Closed (a later stage's): choked with rocks and logs.
					for k in 7:
						var p := at + side * rng.randf_range(-half, half) + outv * rng.randf_range(4.0, 9.0)
						place(ROCK_MODELS[rng.randi() % 4], Vector3(p.x, 0, p.y), rng.randf() * TAU, rng.randf_range(1.8, 2.8), holder)
					for k in 3:
						var p := at + outv * (5.0 + k * 1.5)
						var log_node := place("nature/log", Vector3(p.x, 0.3 + k * 0.4, p.y), rot + PI * 0.5 + rng.randf_range(-0.3, 0.3), 3.6, holder)
						log_node.rotation.z = rng.randf_range(-0.2, 0.2)
				elif zl.id == "blackpine":
					# M4b: open. The rocks stand either side of the gap (one side builds them), the road runs between.
					for k in 8:
						var s := -1.0 if k % 2 == 0 else 1.0
						var p := at + side * s * (half + rng.randf_range(0.8, 2.6)) + outv * rng.randf_range(-6.0, 6.0)
						place(ROCK_MODELS[rng.randi() % 4], Vector3(p.x, 0, p.y), rng.randf() * TAU, rng.randf_range(1.8, 2.8), holder)

## The waypoint: a ward flame, cold blue-white, on a carved stone in a ring of standing stones (dark until found). Its
## own look (M4a owner playtest: the old small orange fire read as the town's fire): no campfire, no orange; the
## town's great fire stays the only warm flame in Saltwick. The carved rings glow faintly when it is lit.
const WARD_LIGHT := Color(0.62, 0.8, 1.0)
const WARD_CARVING := Color(0.45, 0.75, 1.0)

func _waypoint() -> void:
	if zl.waypoint == Vector2.INF:
		return
	var at := zl.waypoint
	waypoint_fire = Node3D.new()
	waypoint_fire.name = "WaypointFire"
	waypoint_fire.position = Vector3(at.x, 0, at.y)
	add_child(waypoint_fire)
	for k in AI_PROPS.WARD_RING.size():
		# The owner's TRELLIS standing stones (prop plan batch 1), varied round the ring; the Kenney stone if one is missing.
		var r: Dictionary = AI_PROPS.ward_ring(k)
		var at2: Vector2 = r.at
		if has_ai(str(r.id)):
			place("ai/" + str(r.id), Vector3(at2.x, 0, at2.y), float(r.rot), 1.0, waypoint_fire).name = "Ring%d_%s" % [k, r.id]
		else:
			var a := TAU * k / AI_PROPS.WARD_RING.size()
			place("nature/stone_tallA", Vector3(cos(a) * 1.9, 0, sin(a) * 1.9), a, 1.1, waypoint_fire)
	# The carved stone: the ward stone (M4e, the owner's Meshy prop: a tall carved stone with a cup on top that holds the
	# flame); its collider is the builder's (tools/build_zones.gd). The old grey plinth stays as the fallback.
	var ward := AI_PROPS.instance("ward_stone", Vector2.ZERO, 0.6)
	var flame_y := 1.15
	if ward:
		ward.name = "WardStone"
		ai_look(ward)
		waypoint_fire.add_child(ward)
		flame_y = float(AI_PROPS.row("ward_stone").size_m[1]) - 0.1
	else:
		_ward_plinth()
	var flames := _particles("Flames", 18, 0.8, Vector3(0, flame_y, 0), 0.12, Vector2(0.6, 1.1), Vector3(0, 0.7, 0), 0.25,
			[Color(0.95, 0.98, 1.0, 0.0), Color(0.85, 0.94, 1.0, 0.95), Color(0.45, 0.7, 1.0, 0.7), Color(0.15, 0.3, 0.7, 0.0)], 1.2)
	waypoint_fire.add_child(flames)
	waypoint_light = OmniLight3D.new()
	waypoint_light.name = "Light"
	waypoint_light.light_color = WARD_LIGHT
	waypoint_light.light_energy = 2.2
	waypoint_light.omni_range = 8.0
	waypoint_light.position = Vector3(0, flame_y + 0.45, 0)
	waypoint_fire.add_child(waypoint_light)

## The waypoint's M4a carved stone (grey primitives with two rune bands), if the ward stone's glb is missing.
func _ward_plinth() -> void:
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.36, 0.4, 0.46)
	stone.roughness = 0.9
	var plinth := MeshInstance3D.new()
	plinth.name = "WardStone"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.55
	cyl.bottom_radius = 0.7
	cyl.height = 1.1
	cyl.radial_segments = 8
	cyl.rings = 1
	plinth.mesh = cyl
	plinth.material_override = stone
	plinth.position = Vector3(0, 0.55, 0)
	waypoint_fire.add_child(plinth)
	var rune := StandardMaterial3D.new()
	rune.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rune.albedo_color = WARD_CARVING * 0.35
	for k in 2:
		var band := MeshInstance3D.new()
		band.name = "Carving%d" % k
		var t := TorusMesh.new()
		t.inner_radius = 0.62 - k * 0.06
		t.outer_radius = 0.67 - k * 0.06
		t.rings = 16
		t.ring_segments = 4
		band.mesh = t
		band.material_override = rune
		band.position = Vector3(0, 0.3 + k * 0.38, 0)
		waypoint_fire.add_child(band)
	waypoint_fire.set_meta("rune_mat", rune)

## Lights the waypoint's ward flame (found) or leaves it dark; the carvings glow when it is lit.
func set_waypoint_lit(lit: bool) -> void:
	if waypoint_fire == null:
		return
	(waypoint_fire.get_node("Flames") as GPUParticles3D).emitting = lit
	(waypoint_fire.get_node("Flames") as GPUParticles3D).visible = lit
	waypoint_light.visible = lit
	if waypoint_fire.has_meta("rune_mat"):
		(waypoint_fire.get_meta("rune_mat") as StandardMaterial3D).albedo_color = WARD_CARVING if lit else WARD_CARVING * 0.35

func _cellar_doors() -> void:
	for c: Dictionary in zl.cellar_doors:
		var at: Vector2 = c.at
		var outv: Vector2 = c.out
		var holder := Node3D.new()
		holder.name = "Door_" + str(c.id)
		holder.position = Vector3(at.x + outv.x * 2.6, 0, at.y + outv.y * 2.6)
		add_child(holder)
		place("ai/rock_large_b", Vector3(outv.x * 1.4, -0.2, outv.y * 1.4), 0.0, 3.2, holder)
		var door := MeshInstance3D.new()
		door.name = "Hatch"
		var bm := BoxMesh.new()
		bm.size = Vector3(1.8, 2.2, 0.3)
		door.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.03, 0.02, 0.02)
		door.material_override = m
		door.position = Vector3(0, 1.1, 0)
		door.rotation.y = atan2(outv.x, outv.y)
		holder.add_child(door)
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.5, 0.15)
		glow.light_energy = 0.8
		glow.omni_range = 3.5
		glow.position = Vector3(-outv.x * 0.8, 1.0, -outv.y * 0.8)
		holder.add_child(glow)

## The event's props, by its template (ZoneEvents): defend, a cairn (a stone stack with a fire bowl); rescue, the
## frozen villagers in ice; break, stand-ins for the targets (hidden while the event's bodies stand there).
func _event_props() -> void:
	if zl.event.is_empty():
		return
	if zl.event.get("start", null) is Vector2:
		_start_stone(zl.event.start)
	var at: Vector2 = zl.event.at
	var c: Dictionary = (GameData.world().events as Dictionary).get(str(zl.event.id), {})
	var spots: Array = (zl.event.get("targets", []) as Array).duplicate()
	var n := int(c.get("targets", 3))
	if spots.is_empty():
		var ring := float(c.get("ring", 6.0))
		for k in n:
			var a := TAU * k / n + 0.3
			spots.append(at + Vector2(cos(a), sin(a)) * ring)
	match str(c.get("template", "")):
		"break":
			var model: PackedScene = load("res://scenes/events/break_target.tscn")
			for k in spots.size():
				var post: Node3D = model.instantiate()
				post.name = "Target%d" % k
				post.position = Vector3((spots[k] as Vector2).x, 0, (spots[k] as Vector2).y)
				add_child(post)
				event_nodes.append(post)
		"defend":
			var cairn := Node3D.new()
			cairn.name = "Cairn"
			cairn.position = Vector3(at.x, 0, at.y)
			add_child(cairn)
			if has_ai("event_cairn"):
				# The owner's TRELLIS cairn (prop plan batch 1); the event's fire light hangs over it (zone_events.gd).
				place("ai/event_cairn", Vector3.ZERO, 0.0, 1.0, cairn)
			else:
				for k in 4:
					place("nature/stone_smallA", Vector3(0, k * 0.45, 0), k * 0.8, 2.4 - k * 0.35, cairn)
			event_nodes.append(cairn)
		"rescue":
			for k in spots.size():
				var v := Node3D.new()
				v.name = "Frozen%d" % k
				v.position = Vector3((spots[k] as Vector2).x, 0, (spots[k] as Vector2).y)
				add_child(v)
				var body: Node3D = (load("res://assets/characters/kenney_mini/character-female-a.glb") as PackedScene).instantiate()
				body.scale = Vector3.ONE * Tuning.npc_model_scale
				v.add_child(body)
				var ice := MeshInstance3D.new()
				ice.name = "Ice"
				var bm := BoxMesh.new()
				bm.size = Vector3(1.4, 2.4, 1.4)
				ice.mesh = bm
				var m := StandardMaterial3D.new()
				m.albedo_color = Color(0.6, 0.8, 1.0, 0.45)
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.emission_enabled = true
				m.emission = Color(0.3, 0.6, 0.9)
				m.emission_energy_multiplier = 0.3
				ice.material_override = m
				ice.position = Vector3(0, 1.2, 0)
				v.add_child(ice)
				event_nodes.append(v)


# --- C1: the Ice Mine (C1_LAYOUTS.md §4: cold, pale and quiet; the cutters' lanterns, the ice white-blue, the one red
# thing the seam at the bottom of floor 2). Placeholder shapes until the art track's kit (A1). -------------------------

var mine_pieces := 0                  ## ice walls, pillars, block stacks and timber props placed (tests)
var mine_lanterns: Array[Node3D] = []
var seam_light: OmniLight3D
var hoist_count := 0

## The mine's floor: trodden ice, pale under the lanterns, with the sledge-runners' ruts down each passage.
func _mine_floor() -> void:
	var poly: PackedVector2Array = Geometry2D.offset_polygon(zl.walk, 0.8)[0]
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
			st.set_uv(Vector2(v.x, v.z) * 0.2)
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.name = "Floor"
	mi.mesh = st.commit()
	var ice := StandardMaterial3D.new()
	ice.albedo_color = Color(0.34, 0.40, 0.47)
	ice.roughness = 0.35
	ice.metallic_specular = 0.6
	mi.material_override = ice
	add_child(mi)
	# The ruts: two dark lines down the middle of each passage (flat; nothing to bump into).
	var ruts := SurfaceTool.new()
	ruts.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g: Dictionary = zl.get("gen")
	for l: Array in g.links:
		var a: Vector2 = g.rooms[l[0]].at
		var b: Vector2 = g.rooms[l[1]].at
		var d := (b - a).normalized()
		var s := Vector2(-d.y, d.x)
		for off: float in [-0.55, 0.55]:
			var p0 := a + s * off
			var p1 := b + s * off
			var w := s * 0.09
			var q := [p0 - w, p1 - w, p1 + w, p0 + w]
			for k: int in [0, 1, 2, 0, 2, 3]:
				var v: Vector2 = q[k]
				ruts.set_normal(Vector3.UP)
				ruts.add_vertex(Vector3(v.x, 0.015, v.y))
	var rm := MeshInstance3D.new()
	rm.name = "Ruts"
	rm.mesh = ruts.commit()
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.14, 0.17)
	dark.roughness = 0.9
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	rm.material_override = dark
	add_child(rm)
	# A cold light down the hoist shafts, so the floor and the dead read between the lanterns (§9).
	var sky := DirectionalLight3D.new()
	sky.name = "MineLight"
	sky.light_color = Color(0.6, 0.74, 0.95)
	sky.light_energy = 0.4
	sky.rotation_degrees = Vector3(-70.0, 30.0, 0.0)
	sky.shadow_enabled = false
	add_child(sky)

## Walls of old ice along the walkable edge, the roof-ice pillars, the cut blocks stacked in the cuttings and the timber
## props round each hoist: merged per TREE_CELL square and per material, as the barrow's walls are (perf).
func _mine_walls() -> void:
	var mats := {
		"ice": _mine_material(Color(0.26, 0.33, 0.42), 0.3, Color(0.2, 0.36, 0.55), 0.03),
		"block": _mine_material(Color(0.55, 0.68, 0.8), 0.2, Color(0.3, 0.5, 0.75), 0.1),
		"timber": _mine_material(Color(0.26, 0.18, 0.12), 0.85, Color.BLACK, 0.0),
	}
	var cells := {}                   # [material, Vector2i] -> SurfaceTool
	var add := func(mat: String, m: Mesh, xf: Transform3D) -> void:
		var c := Vector2i(floori(xf.origin.x / TREE_CELL), floori(xf.origin.z / TREE_CELL))
		var key := [mat, c]
		if not cells.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			cells[key] = st
		var centre := Vector3((c.x + 0.5) * TREE_CELL, 0.0, (c.y + 0.5) * TREE_CELL)
		(cells[key] as SurfaceTool).append_from(m, 0, Transform3D(xf.basis, xf.origin - centre))
		mine_pieces += 1
	var w: PackedVector2Array = zl.walk
	for i in w.size():
		var a: Vector2 = w[i]
		var b: Vector2 = w[(i + 1) % w.size()]
		if a.distance_to(b) < 0.3:
			continue
		var bm := BoxMesh.new()
		bm.size = Vector3(a.distance_to(b) + 0.8, 3.4, 0.9)
		var mid := (a + b) * 0.5
		add.call("ice", bm, Transform3D(Basis(Vector3.UP, -atan2(b.y - a.y, b.x - a.x)), Vector3(mid.x, 1.7, mid.y)))
	var pillar := CylinderMesh.new()
	pillar.top_radius = 1.15
	pillar.bottom_radius = 0.85
	pillar.height = 3.6
	pillar.radial_segments = 7
	var post := BoxMesh.new()
	post.size = Vector3(0.45, 3.4, 0.45)
	var beam := BoxMesh.new()
	beam.size = Vector3(0.35, 0.35, 2.6)
	for ob: Dictionary in zl.obstacles:
		var at: Vector2 = ob.at
		var sz: Vector3 = ob.size
		match str(ob.model):
			"ice_pillar":
				add.call("ice", pillar, Transform3D(Basis(Vector3.UP, at.x * 0.37), Vector3(at.x, 1.8, at.y)))
			"block_stack":
				# Two courses of cut blocks, the top one set back and turned a little.
				var lower := BoxMesh.new()
				lower.size = Vector3(sz.x, sz.y * 0.5, sz.z)
				var upper := BoxMesh.new()
				upper.size = Vector3(sz.x * 0.6, sz.y * 0.5, sz.z * 0.9)
				add.call("block", lower, Transform3D(Basis.IDENTITY, Vector3(at.x, sz.y * 0.25, at.y)))
				add.call("block", upper, Transform3D(Basis(Vector3.UP, 0.12), Vector3(at.x - sz.x * 0.12, sz.y * 0.75, at.y)))
			"timber_prop":
				add.call("timber", post, Transform3D(Basis.IDENTITY, Vector3(at.x, 1.7, at.y)))
				add.call("timber", beam, Transform3D(Basis.IDENTITY, Vector3(at.x, 3.3, at.y)))
	for key: Array in cells:
		var c: Vector2i = key[1]
		var mi := MeshInstance3D.new()
		mi.name = "Walls_%s_%d_%d" % [key[0], c.x, c.y]   # "Walls_": the solids audit checks merged cells from the layout
		mi.mesh = (cells[key] as SurfaceTool).commit()
		mi.material_override = mats[key[0]]
		mi.position = Vector3((c.x + 0.5) * TREE_CELL, 0.0, (c.y + 0.5) * TREE_CELL)
		add_child(mi)

func _mine_material(c: Color, rough: float, glow: Color, glow_energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if glow_energy > 0.0:
		m.emission_enabled = true
		m.emission = glow
		m.emission_energy_multiplier = glow_energy
		m.rim_enabled = true
		m.rim = 0.4
	return m

## The cutters' lanterns (a pale, warm light on each long wall), the hoists' landing boards, the stairs and, on floor 2,
## the Red Seam's glow in the last room's far wall.
func _mine_props() -> void:
	var lantern_mat := StandardMaterial3D.new()
	lantern_mat.albedo_color = Color(1.0, 0.82, 0.55)
	lantern_mat.emission_enabled = true
	lantern_mat.emission = Color(1.0, 0.72, 0.4)
	lantern_mat.emission_energy_multiplier = 2.0
	for t: Vector2 in zl.get("lanterns_at"):
		var holder := Node3D.new()
		holder.name = "Lantern%d" % mine_lanterns.size()
		holder.position = Vector3(t.x, 2.3, t.y)
		add_child(holder)
		var box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.22, 0.3, 0.22)
		box.mesh = bm
		box.material_override = lantern_mat
		holder.add_child(box)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.78, 0.5)
		l.light_energy = 1.8
		l.omni_range = 9.0
		l.shadow_enabled = false
		holder.add_child(l)
		mine_lanterns.append(holder)
	var boards := StandardMaterial3D.new()
	boards.albedo_color = Color(0.22, 0.16, 0.11)
	boards.roughness = 0.9
	for h: Vector2 in zl.get("hoists"):
		var b := MeshInstance3D.new()
		b.name = "HoistBoards%d" % hoist_count
		hoist_count += 1
		var pm := BoxMesh.new()
		pm.size = Vector3(3.2, 0.04, 3.2)
		b.mesh = pm
		b.material_override = boards
		b.position = Vector3(h.x, 0.02, h.y)
		add_child(b)
	_stairs()
	var seam: Vector2 = zl.get("seam_at")
	if seam != Vector2.INF:
		var dir: Vector2 = zl.get("seam_dir")
		var holder := Node3D.new()
		holder.name = "RedSeam"
		holder.position = Vector3(seam.x, 0.0, seam.y)
		holder.rotation.y = atan2(dir.x, dir.y)
		add_child(holder)
		var vein := MeshInstance3D.new()
		var vm := BoxMesh.new()
		vm.size = Vector3(7.0, 3.0, 0.5)
		vein.mesh = vm
		var red := StandardMaterial3D.new()
		red.albedo_color = Color(0.45, 0.04, 0.03)
		red.emission_enabled = true
		red.emission = Color(0.9, 0.08, 0.04)
		red.emission_energy_multiplier = 3.0
		vein.material_override = red
		vein.position = Vector3(0, 1.8, 0.2)
		holder.add_child(vein)
		seam_light = OmniLight3D.new()
		seam_light.light_color = Color(1.0, 0.18, 0.1)
		seam_light.light_energy = 3.5
		seam_light.omni_range = 16.0
		seam_light.position = Vector3(0, 2.2, -1.5)
		holder.add_child(seam_light)

## World events (2026-12-03): the start stone when the layout puts it apart from the event's targets: a cutter's lantern
## left on a small crate (under the walk-through audit's size: no collider, nothing to walk round), warm and lit.
func _start_stone(p: Vector2) -> void:
	var holder := Node3D.new()
	holder.name = "EventStart"
	holder.position = Vector3(p.x, 0, p.y)
	add_child(holder)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.34, 0.24, 0.15)
	var post := MeshInstance3D.new()      # thin and walk-through, like the guide-rope posts: no collider, no cut
	post.name = "Post"
	var bm := BoxMesh.new()
	bm.size = Vector3(0.09, 0.9, 0.09)
	post.mesh = bm
	post.material_override = wood
	post.position = Vector3(0, 0.45, 0)
	holder.add_child(post)
	var glass := MeshInstance3D.new()
	glass.name = "LanternGlass"
	var lm := BoxMesh.new()
	lm.size = Vector3(0.18, 0.26, 0.18)
	glass.mesh = lm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(1.0, 0.7, 0.35)
	gm.emission_enabled = true
	gm.emission = Color(1.0, 0.6, 0.25)
	gm.emission_energy_multiplier = 2.0
	glass.material_override = gm
	glass.position = Vector3(0, 1.03, 0)
	holder.add_child(glass)
	var light := OmniLight3D.new()
	light.name = "Light"
	light.light_color = Color(1.0, 0.62, 0.3)
	light.light_energy = 1.2
	light.omni_range = 5.0
	light.position = Vector3(0, 1.3, 0)
	holder.add_child(light)

# --- M4b: Frostgate Mill -------------------------------------------------------------------------------------

var mill_fire: Node3D                 ## the mill's great fire: cold stones and logs until relit
var mill_light: OmniLight3D
var fire_lit := false

## The mill's great fire (cold until the hero relights it after the hound), its frozen water wheel against the mill
## house, a few sacks and a broken cart in the yard's edges (looks only: nothing in the fight's ground).
func _mill() -> void:
	var consts: Dictionary = (zl.get_script() as Script).get_script_constant_map()
	var at: Vector2 = consts.FIRE
	mill_fire = Node3D.new()
	mill_fire.name = "MillFire"
	mill_fire.position = Vector3(at.x, 0, at.y)
	add_child(mill_fire)
	# M4e: the great hearth (the owner's Meshy landmark): a stone ring under an iron cage, cold logs inside. Its collider is
	# the builder's FireRing, sized from its manifest row.
	var hearth := AI_PROPS.instance("great_hearth", Vector2.ZERO, 0.3)
	if hearth:
		hearth.name = "GreatHearth"
		ai_look(hearth)
		mill_fire.add_child(hearth)
	else:
		place("nature/campfire_stones", Vector3.ZERO, 0.4, 4.4, mill_fire)
		place("nature/campfire_logs", Vector3(0, 0.05, 0), 1.1, 4.0, mill_fire)
	var frost := MeshInstance3D.new()
	frost.name = "Frost"
	var cm := CylinderMesh.new()
	cm.top_radius = 1.3
	cm.bottom_radius = 1.4
	cm.height = 0.12
	frost.mesh = cm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.72, 0.82, 0.92, 0.7)
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.roughness = 0.2
	frost.material_override = fm
	frost.position.y = 0.35
	mill_fire.add_child(frost)
	# The water wheel: a big iron-bound wheel, frozen still, against the mill house.
	var w: Vector2 = consts.WHEEL
	var wheel := Node3D.new()
	wheel.name = "WaterWheel"
	# M4e (plan §3.4): 1.5x its M4b size, the landmark seen from the climb's last bend; it stays where it was.
	wheel.scale = Vector3.ONE * WHEEL_SCALE
	wheel.position = Vector3(w.x, 3.2 * WHEEL_SCALE, w.y)
	add_child(wheel)
	var wood := _prop_material(Color(0.24, 0.18, 0.13), 1.0, 0.6, 0.7)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.7
	tm.outer_radius = 3.2
	tm.rings = 24
	tm.ring_segments = 6
	rim.mesh = tm
	rim.material_override = wood
	rim.rotation.z = PI * 0.5
	wheel.add_child(rim)
	for k in 8:
		var paddle := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.9, 0.2, 6.0)
		paddle.mesh = bm
		paddle.material_override = wood
		paddle.rotation.x = PI * k / 8.0
		wheel.add_child(paddle)
	var ice := MeshInstance3D.new()
	var im := BoxMesh.new()
	im.size = Vector3(1.6, 1.8, 3.6)
	ice.mesh = im
	var icem := StandardMaterial3D.new()
	icem.albedo_color = Color(0.55, 0.72, 0.88, 0.8)
	icem.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	icem.roughness = 0.1
	ice.material_override = icem
	ice.position = Vector3(0, -2.6, 0)
	wheel.add_child(ice)
	for yp: Array in (zl.get_script() as Script).call("yard_props"):
		place(str(yp[0]), Vector3((yp[1] as Vector2).x, 0, (yp[1] as Vector2).y), float(yp[2]), 2.4, self)

## The mill's fire relit (after the hound): warm flames and light, as Saltwick's great fire.
func set_fire_lit(lit: bool) -> void:
	if mill_fire == null or lit == fire_lit:
		return
	fire_lit = lit
	var frost := mill_fire.get_node_or_null("Frost") as Node3D
	if frost:
		frost.visible = not lit
	if lit:
		if mill_fire.has_node("GreatHearth"):
			_fire_flames(mill_fire, 0.25)
		else:
			_fire(mill_fire)
		_light_braziers()
		mill_light = OmniLight3D.new()
		mill_light.name = "FireLight"
		mill_light.light_color = Color(1.0, 0.54, 0.16)
		mill_light.light_energy = Tuning.look_hearth_energy
		mill_light.omni_range = Tuning.look_hearth_range
		mill_light.omni_attenuation = Tuning.look_fire_attenuation
		mill_light.light_size = Tuning.look_fire_size
		mill_light.light_volumetric_fog_energy = Tuning.look_fire_fog
		mill_light.shadow_enabled = true
		# Above the cage (the great hearth stands 2.4 m): from inside it the stone ring shaded the snow round the fire
		# and the bars threw long spokes of shadow (owner playtest 2026-12-03).
		mill_light.position = Vector3(0, Tuning.look_hearth_y if mill_fire.has_node("GreatHearth") else 1.4, 0)
		mill_fire.add_child(mill_light)

## M4e: the mill house's braziers take flame with the great fire (small flames, a dim warm light, no shadow).
func _light_braziers() -> void:
	var consts: Dictionary = (zl.get_script() as Script).get_script_constant_map()
	var y: float = consts.get("BRAZIER_FIRE_Y", 1.35)
	for b: Node3D in braziers:
		if b.has_node("Flames"):
			continue
		var f := _particles("Flames", 14, 0.6, Vector3(0, y / b.scale.y, 0), 0.18, Vector2(0.6, 1.2), Vector3(0, 0.5, 0), 0.24,
				[Color(1.0, 0.85, 0.45, 0.0), Color(1.0, 0.62, 0.2, 0.9), Color(1.0, 0.36, 0.08, 0.7), Color(0.6, 0.08, 0.02, 0.0)], 1.2)
		b.add_child(f)
		var l := OmniLight3D.new()
		l.name = "BrazierLight"
		l.light_color = Color(1.0, 0.55, 0.2)
		l.light_energy = Tuning.look_brazier_energy
		l.omni_range = Tuning.look_brazier_range
		l.omni_attenuation = Tuning.look_fire_attenuation
		l.shadow_enabled = false
		l.position = Vector3(0, y + 0.4, 0)
		b.add_child(l)
