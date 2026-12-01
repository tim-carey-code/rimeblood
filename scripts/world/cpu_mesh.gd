extends Mesh
## A mesh's surfaces kept on the CPU, for SurfaceTool.append_from (fix/blackpine-prep-stall).
## With a real renderer an ArrayMesh's surface_get_arrays() reads its vertex buffers back from the GPU every call (the
## dummy renderer headless keeps them on the CPU, so it never showed there). The zone dressing merges hundreds of kit
## pines and rocks per zone, so on the owner's RTX 2070 each pine cost about 0.2 ms of readback instead of about 0.02 ms
## of merging: a dressing step that was 1.5 ms headless took 15-30 ms, and Blackpine's one-step island stands 40-50 ms
## (the M4a bench's frame over 33 ms on Drift Road, about 10 s before the bridge). Reading each kit surface once and
## merging from this copy gives the same arrays to SurfaceTool, so the merged meshes are unchanged.

var _arrays: Array = []               ## per surface: the Mesh.ARRAY_* arrays
var _formats := PackedInt64Array()
var _prims := PackedInt32Array()
var _mats: Array = []
var _aabb := AABB()

## A CPU copy of `m` (reads each surface back once).
static func of(m: Mesh) -> Mesh:
	var c: Mesh = load("res://scripts/world/cpu_mesh.gd").new()
	c.call("_copy", m)
	return c

func _copy(m: Mesh) -> void:
	for s in m.get_surface_count():
		_arrays.append(m.surface_get_arrays(s))
		_formats.append(m.surface_get_format(s))
		_prims.append(m.surface_get_primitive_type(s))
		_mats.append(m.surface_get_material(s))
	_aabb = m.get_aabb()

func _get_surface_count() -> int:
	return _arrays.size()

func _surface_get_array_len(i: int) -> int:
	return (_arrays[i][Mesh.ARRAY_VERTEX] as PackedVector3Array).size()

func _surface_get_array_index_len(i: int) -> int:
	var idx: Variant = _arrays[i][Mesh.ARRAY_INDEX]
	return 0 if idx == null else (idx as PackedInt32Array).size()

func _surface_get_arrays(i: int) -> Array:
	return _arrays[i]

func _surface_get_blend_shape_arrays(_i: int) -> Array[Array]:
	return []

func _surface_get_lods(_i: int) -> Dictionary:
	return {}

func _surface_get_format(i: int) -> int:
	return _formats[i]

func _surface_get_primitive_type(i: int) -> int:
	return _prims[i]

func _surface_set_material(i: int, m: Material) -> void:
	_mats[i] = m

func _surface_get_material(i: int) -> Material:
	return _mats[i]

func _get_blend_shape_count() -> int:
	return 0

func _get_blend_shape_name(_i: int) -> StringName:
	return &""

func _set_blend_shape_name(_i: int, _n: StringName) -> void:
	pass

func _get_aabb() -> AABB:
	return _aabb
