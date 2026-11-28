class_name HeroGear
extends Node
## Shows the hero's equipped weapon and off-hand on the model (GAME_PLAN.md §6 "On the body: attachment";
## M1b: main-hand attachment, off-hand too since it was cheap). Grey-box shapes per base mesh_id, warm iron and
## wood colours. The Kenney rig has no hand bones (root, legs, torso, two arms, head), so the items attach to
## the arm bones at the hand end. A body armour tints the coat.

const MAIN_BONE := "arm-right"
const OFF_BONE := "arm-left"
## Where the hand sits on the arm bone (model units; the model is scaled 2.3).
const HAND_OFFSET := Vector3(0.0, -0.15, 0.03)

var hero: Player
var main_node: Node3D        ## the attachment's mesh root for the main hand (null when empty)
var off_node: Node3D
var main_attachment: BoneAttachment3D
var off_attachment: BoneAttachment3D
var _skeleton: Skeleton3D
var _shown := {"main_hand": -1, "off_hand": -1, "body": -1}

func _ready() -> void:
	refresh.call_deferred()

func skeleton() -> Skeleton3D:
	if _skeleton == null and hero:
		var found := hero.find_children("*", "Skeleton3D", true, false)
		if found.size() > 0:
			_skeleton = found[0]
	return _skeleton

func _attachment(bone: String) -> BoneAttachment3D:
	var sk := skeleton()
	if sk == null or sk.find_bone(bone) < 0:
		return null
	var att := BoneAttachment3D.new()
	att.name = "Hand_" + bone
	att.bone_name = bone
	sk.add_child(att)
	return att

func refresh() -> void:
	if hero == null or not is_inside_tree():
		return
	var eq: Dictionary = hero.state.equipment
	var mh: Item = eq.get("main_hand", null)
	var oh: Item = eq.get("off_hand", null)
	var body: Item = eq.get("body", null)
	if (mh.uid if mh else 0) != _shown.main_hand:
		_shown.main_hand = mh.uid if mh else 0
		if main_attachment == null:
			main_attachment = _attachment(MAIN_BONE)
		main_node = _replace(main_attachment, main_node, mh)
	if (oh.uid if oh else 0) != _shown.off_hand:
		_shown.off_hand = oh.uid if oh else 0
		if off_attachment == null:
			off_attachment = _attachment(OFF_BONE)
		off_node = _replace(off_attachment, off_node, oh)
	if (body.uid if body else 0) != _shown.body:
		_shown.body = body.uid if body else 0
		_tint_coat(body)

func _replace(att: BoneAttachment3D, old: Node3D, it: Item) -> Node3D:
	if old and is_instance_valid(old):
		old.queue_free()
	if att == null or it == null:
		return null
	var n := build_mesh(str(it.base().get("mesh_id", "")))
	n.name = "Item_" + it.id
	n.position = HAND_OFFSET
	att.add_child(n)
	return n

## The hero's coat: dark red; a worn body armour shifts it towards the armour's leather brown.
func _tint_coat(body: Item) -> void:
	if hero == null:
		return
	var col := Color(0.32, 0.1, 0.12)
	if body:
		col = col.lerp(Color(0.36, 0.26, 0.18), 0.55)
	for n in hero.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.name == "Mask" or _is_gear(mi):
			continue
		var m := mi.material_override as StandardMaterial3D
		if m:
			m.albedo_color = col

func _is_gear(n: Node) -> bool:
	var p := n.get_parent()
	while p:
		if p is BoneAttachment3D and str(p.name).begins_with("Hand_"):
			return true
		p = p.get_parent()
	return false

static func _mat(c: Color, rough := 0.7, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

static func _cyl(parent: Node3D, r: float, h: float, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 8
	c.rings = 1
	mi.mesh = c
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

## A grey-box shape for a base's mesh_id, in model units, held pointing forward (+Z) from the hand.
static func build_mesh(mesh_id: String) -> Node3D:
	var root := Node3D.new()
	var iron := _mat(Color(0.55, 0.52, 0.5), 0.45, 0.6)
	var wood := _mat(Color(0.36, 0.24, 0.15))
	var bone := _mat(Color(0.86, 0.82, 0.72), 0.5)
	var rust := _mat(Color(0.55, 0.25, 0.14))
	var down := Vector3(PI / 2.0, 0.0, 0.0)   # cylinders stand along Y; lay them along Z
	match mesh_id:
		"lancet":
			_cyl(root, 0.012, 0.07, Vector3(0, 0, 0.0), bone, down)
			_box(root, Vector3(0.012, 0.025, 0.2), Vector3(0, 0, 0.13), iron)
		"dagger":
			_cyl(root, 0.013, 0.06, Vector3(0, 0, 0.0), wood, down)
			_box(root, Vector3(0.01, 0.04, 0.14), Vector3(0, 0, 0.1), iron)
		"axe":
			_cyl(root, 0.013, 0.24, Vector3(0, 0, 0.08), wood, down)
			_box(root, Vector3(0.015, 0.09, 0.06), Vector3(0, 0.04, 0.18), iron)
		"staff":
			_cyl(root, 0.015, 0.5, Vector3(0, 0.12, 0.0), wood)
			_box(root, Vector3(0.05, 0.05, 0.05), Vector3(0, 0.38, 0.0), bone)
		"vessel":
			var cup := _cyl(root, 0.05, 0.07, Vector3(0, 0.03, 0.03), rust)
			cup.name = "Vessel"
		"shield":
			_cyl(root, 0.11, 0.02, Vector3(-0.03, 0.0, 0.03), wood, Vector3(0, 0, PI / 2.0))
		_:
			_box(root, Vector3(0.04, 0.04, 0.04), Vector3.ZERO, iron)
	return root
