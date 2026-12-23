class_name Projectiles
extends Node3D
## Every hero projectile (Leech Bolt, Clot Shards) in one loop: straight flight, stopped by level geometry,
## hitting living hostiles whose capsule the flight segment passes. A piercing shot keeps flying; `hits`
## is shared by every shot of one cast, so each target is hit at most once per cast (Clot Shards' rule).
## Meshes are pooled.

const WORLD_MASK := 1
const HEIGHT := 1.0                   ## m above the floor the shots fly at

class Shot:
	var kind := ""
	var pos := Vector3.ZERO
	var dir := Vector3.FORWARD
	var speed := 20.0
	var left := 20.0                  ## m of range left
	var radius := 0.25
	var pierce := false
	var max_hits := 0                 ## C1: a piercing shot stops after this many hits (0 = no limit)
	var hits := {}                    ## Enemy -> true, shared per cast
	var on_hit: Callable              ## func(shot, enemy) -> void
	var mesh: MeshInstance3D
	var done := false
	var hit_count := 0
	# The feel pass (visual only): where the mesh is drawn relative to the logical shot, pooled trail and
	# light indices (-1 = none) and the distance flown.
	var vis_offset := Vector3.ZERO
	var trail := -1
	var light := -1
	var travelled := 0.0

var crowd: Crowd
var feel: CombatFeel                  ## optional: the Leech Bolt feel pass (trail, light, stretch, hand start)
var shots: Array[Shot] = []
var fired := 0
var _pool := {}                       ## kind -> Array[MeshInstance3D]
var _meshes := {}                     ## kind -> Mesh

func _ready() -> void:
	process_physics_priority = 5
	var bolt := SphereMesh.new()
	bolt.radius = 0.22
	bolt.height = 0.44
	bolt.radial_segments = 10
	bolt.rings = 5
	bolt.material = _glow(Color(0.75, 0.05, 0.06), Color(1.0, 0.15, 0.1), 2.5)
	_meshes["leech_bolt"] = bolt
	var shard := PrismMesh.new()
	shard.size = Vector3(0.16, 0.7, 0.16)
	shard.material = _glow(Color(0.45, 0.03, 0.05), Color(0.8, 0.08, 0.1), 1.2)
	_meshes["clot_shard"] = shard

static func _glow(albedo: Color, emission: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = emission
	m.emission_energy_multiplier = energy
	m.roughness = 0.3
	return m

func fire(kind: String, from: Vector3, dir: Vector3, speed: float, range_m: float, radius: float, pierce: bool,
		hits: Dictionary, on_hit: Callable) -> Shot:
	var s := Shot.new()
	s.kind = kind
	s.pos = Vector3(from.x, from.y + HEIGHT, from.z)
	dir.y = 0.0
	s.dir = dir.normalized() if dir.length() > 0.001 else Vector3.FORWARD
	s.speed = speed
	s.left = range_m
	s.radius = radius
	s.pierce = pierce
	s.hits = hits
	s.on_hit = on_hit
	s.mesh = _take_mesh(kind)
	s.mesh.global_position = s.pos
	_orient(s)
	if feel:
		feel.attach_shot(s)
	s.mesh.reset_physics_interpolation()
	shots.append(s)
	fired += 1
	return s

## The feel switch turned off: shots in flight drop their trail and light and look as they used to.
func strip_feel() -> void:
	for s in shots:
		if feel:
			feel.detach_shot(s)
		s.vis_offset = Vector3.ZERO
		if s.mesh:
			s.mesh.mesh = _meshes.get(s.kind, _meshes["leech_bolt"])
			s.mesh.global_basis = Basis.IDENTITY
			_orient(s)
			s.mesh.global_position = s.pos

func clear() -> void:
	for s in shots:
		_release(s)
	shots.clear()

func _take_mesh(kind: String) -> MeshInstance3D:
	var pool: Array = _pool.get(kind, [])
	var mi: MeshInstance3D
	if pool.is_empty():
		mi = MeshInstance3D.new()
		mi.mesh = _meshes.get(kind, _meshes["leech_bolt"])
		mi.top_level = true
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	else:
		mi = pool.pop_back()
	mi.mesh = _meshes.get(kind, _meshes["leech_bolt"])   # the feel pass may have swapped it
	mi.global_basis = Basis.IDENTITY
	mi.visible = true
	return mi

func _release(s: Shot) -> void:
	if feel:
		feel.detach_shot(s)
	if s.mesh:
		s.mesh.visible = false
		if not _pool.has(s.kind):
			_pool[s.kind] = []
		_pool[s.kind].append(s.mesh)
		s.mesh = null

func _orient(s: Shot) -> void:
	if s.kind == "clot_shard":
		# The prism's tip (+Y) points along the flight.
		var fwd := s.dir
		var right := fwd.cross(Vector3.UP).normalized()
		s.mesh.global_basis = Basis(right, fwd, right.cross(fwd))

func _physics_process(delta: float) -> void:
	if shots.is_empty():
		return
	var space := get_world_3d().direct_space_state
	for s in shots:
		var step := minf(s.speed * delta, s.left)
		var to := s.pos + s.dir * step
		# Level geometry stops the shot.
		var q := PhysicsRayQueryParameters3D.create(s.pos, to, WORLD_MASK)
		var wall := space.intersect_ray(q)
		var end := to
		if wall:
			end = wall.position
		# Hostiles along the segment, nearest first.
		if crowd:
			var found: Array = []
			for e in crowd.enemies:
				if not is_instance_valid(e) or s.hits.has(e):
					continue
				var c := e.global_position + Vector3(0, HEIGHT, 0)
				var t := clampf((c - s.pos).dot(s.dir), 0.0, (end - s.pos).length())
				var closest := s.pos + s.dir * t
				var d := Vector2(closest.x - c.x, closest.z - c.z).length()
				if d <= s.radius + e.radius():
					found.append([t, e])
			if found.size() > 1:
				found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			for f: Array in found:
				var e: Enemy = f[1]
				s.hits[e] = true
				s.hit_count += 1
				if s.on_hit.is_valid():
					crowd.shot_dir = s.dir           # M4c: the Barrow-Kin's shields block by the shot's direction
					s.on_hit.call(s, e)
					crowd.shot_dir = Vector3.ZERO
				if not s.pierce or (s.max_hits > 0 and s.hit_count >= s.max_hits):
					end = s.pos + s.dir * float(f[0])
					s.done = true
					break
		var flown := s.pos.distance_to(end)
		s.left -= flown
		s.travelled += flown
		s.pos = end
		if wall or s.left <= 0.01:
			s.done = true
		if s.mesh:
			if feel and (s.trail >= 0 or s.light >= 0 or s.vis_offset != Vector3.ZERO):
				feel.update_shot(s, s.travelled)
			else:
				s.mesh.global_position = s.pos
	for i in range(shots.size() - 1, -1, -1):
		if shots[i].done:
			_release(shots[i])
			shots.remove_at(i)
