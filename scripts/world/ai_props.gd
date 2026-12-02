extends RefCounted
## M4e town dressing: the owner's Meshy props (assets/art/props/ai/, made by tools/art/build_ai_props.py, logged in
## assets/AI_ASSETS.md), set down in the world. One home for both sides: the zone builder (tools/build_zones.gd) makes each
## solid one's collider from its manifest row (box or upright cylinder, scaled with it), and the dressing
## (scripts/world/zone_dressing.gd) draws its glb in its own textured look (the owner's pick, 2026-12-01). Preloaded by
## path (no class_name), so `-s` tools can use it before an import.

const DIR := "res://assets/art/props/ai/"
const MANIFEST := DIR + "manifest.json"

static var _rows: Dictionary = {}
static var _scenes: Dictionary = {}

## The manifest row for one prop (size_m, collider, tris, ...), or {} if it is not there.
static func row(id: String) -> Dictionary:
	if _rows.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
		if parsed is Dictionary:
			_rows = parsed
	return _rows.get(id, {})

## The prop's glb, set up as it stands in the world: its base centre at `at` (y 0), turned `rot` radians about y.
## Its meshes cast shadows like the kit's props. Null if the glb is missing.
static func instance(id: String, at: Vector2, rot: float, scale_f := 1.0) -> Node3D:
	var path := DIR + id + ".glb"
	if not _scenes.has(id):
		if not ResourceLoader.exists(path):
			return null
		_scenes[id] = load(path)
	var n: Node3D = (_scenes[id] as PackedScene).instantiate()
	n.position = Vector3(at.x, 0.0, at.y)
	n.rotation.y = rot
	n.scale = Vector3.ONE * scale_f
	return n

## The collider as the builder makes it: {shape: "box", centre: Vector3 (world), size: Vector3, rot} or
## {shape: "cylinder", centre, radius, height}. {} when the prop has no manifest row.
static func collider(p: Dictionary) -> Dictionary:
	var r := row(str(p.id))
	if r.is_empty():
		return {}
	var c: Dictionary = r.collider
	var s := float(p.get("scale", 1.0))
	var at: Vector2 = p.at
	var rot := float(p.get("rot", 0.0))
	var local := Vector3(c.centre[0], c.centre[1], c.centre[2]) * s
	var world := Vector3(at.x, 0.0, at.y) + Basis(Vector3.UP, rot) * local
	if str(c.shape) == "box":
		return {"shape": "box", "centre": world, "size": Vector3(c.size[0], c.size[1], c.size[2]) * s, "rot": rot}
	return {"shape": "cylinder", "centre": world, "radius": float(c.radius) * s, "height": float(c.height) * s}

## The footprint's half-extent in metres (for the solid audit's ring of samples).
static func footprint_r(p: Dictionary) -> float:
	var c := collider(p)
	if c.is_empty():
		return 0.0
	if c.shape == "box":
		return minf((c.size as Vector3).x, (c.size as Vector3).z) * 0.5
	return float(c.radius)
