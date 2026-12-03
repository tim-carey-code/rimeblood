class_name HeroGear
extends Node
## Gear on the hero (GAME_PLAN §6 "On the body", §9 "B + C first"; M3). Weapons and off-hands hang on the model's
## hand sockets, helms on its head socket; body, gloves, boots and belt tint the model's coat, gloves, boots and
## belt material slots by tier and quality (HeroTints). The sockets are bones the Blender pipeline adds
## (tools/art/build_hero.py): a gear model is authored in its socket's frame (grip at the origin, blade +Y, the
## back of the hand +Z; the helm: crown at the origin, up +Y, the face +Z), so it attaches with no offset.
## Gear models are assets/art/gear/<base id>.glb; a base without one gets M1b's grey-box shape.
## A worn helm replaces the hero's own hood (the mask stays visible; ART_DIRECTION, "Leechwright, masked").

const MAIN_BONE := "socket_hand_r"
const OFF_BONE := "socket_hand_l"
const HEAD_BONE := "socket_head"
const GEAR_DIR := "res://assets/art/gear/"
const TINT_SLOTS := ["body", "gloves", "boots", "belt"]
## M1b's grey-box shapes were made for the 2.3x Kenney rig, pointing along +Z; on a socket they point along +Y.
const GREYBOX_SCALE := 2.3

var hero: Player
var main_node: Node3D        ## the attachment's mesh root for the main hand (null when empty)
var off_node: Node3D
var head_node: Node3D
var main_attachment: BoneAttachment3D
var off_attachment: BoneAttachment3D
var head_attachment: BoneAttachment3D
var _skeleton: Skeleton3D
var _shown := {"main_hand": -1, "off_hand": -1, "helm": -1, "body": -1, "gloves": -1, "boots": -1, "belt": -1}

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
	att.name = "Socket_" + bone
	att.bone_name = bone
	sk.add_child(att)
	return att

func refresh() -> void:
	if hero == null or not is_inside_tree():
		return
	var eq: Dictionary = hero.state.equipment
	var mh: Item = eq.get("main_hand", null)
	var oh: Item = eq.get("off_hand", null)
	var hm: Item = eq.get("helm", null)
	if _uid(mh) != _shown.main_hand:
		_shown.main_hand = _uid(mh)
		if main_attachment == null:
			main_attachment = _attachment(MAIN_BONE)
		main_node = _replace(main_attachment, main_node, mh)
	if _uid(oh) != _shown.off_hand:
		_shown.off_hand = _uid(oh)
		if off_attachment == null:
			off_attachment = _attachment(OFF_BONE)
		off_node = _replace(off_attachment, off_node, oh)
	if _uid(hm) != _shown.helm:
		_shown.helm = _uid(hm)
		if head_attachment == null:
			head_attachment = _attachment(HEAD_BONE)
		head_node = _replace(head_attachment, head_node, hm if wears_helm_model() else null, false)
		_show_own_hood(head_node == null)
	for slot: String in TINT_SLOTS:
		var it: Item = eq.get(slot, null)
		var key := _uid(it) * 16 + (_quality_index(it) if it else 0)
		if key != _shown[slot]:
			_shown[slot] = key
			tint(slot, it)

static func _uid(it: Item) -> int:
	return it.uid if it else 0

static func _quality_index(it: Item) -> int:
	return ["worn", "plain", "fine", "magic", "rare", "set", "unique"].find(it.quality) + 1

func _replace(att: BoneAttachment3D, old: Node3D, it: Item, greybox := true) -> Node3D:
	if old and is_instance_valid(old):
		old.get_parent().remove_child(old)
		old.queue_free()
	if att == null or it == null:
		return null
	var n := gear_model(it.id)
	if n == null and greybox:
		n = Node3D.new()
		var shape := build_mesh(str(it.base().get("mesh_id", "")))
		shape.scale = Vector3.ONE * GREYBOX_SCALE
		shape.rotation = Vector3(-PI / 2.0, 0.0, 0.0)
		n.add_child(shape)
	if n == null:
		return null
	n.name = "Item_" + it.id
	att.add_child(n)
	return n

## The pipeline's model for a base (null if it has none).
static func gear_model(base_id: String) -> Node3D:
	var path := GEAR_DIR + base_id + ".glb"
	if not ResourceLoader.exists(path):
		return null
	return (load(path) as PackedScene).instantiate()

## Whether a worn helm is drawn: only on a model whose hood is a separate mesh it can hide (M3's dressed body). The
## owner's Meshy hero (2026-12-02) wears its hood as part of the body, so a helm would sit on top of it: not drawn
## there (the helm still counts in play).
func wears_helm_model() -> bool:
	return hero != null and not hero.find_children("Hood*", "MeshInstance3D", true, false).is_empty()

func _show_own_hood(on: bool) -> void:
	for n in hero.find_children("Hood*", "MeshInstance3D", true, false):
		if not _is_gear(n):
			(n as MeshInstance3D).visible = on

## The surfaces of the hero's own meshes whose material is `mat_name`: [[MeshInstance3D, surface], ...].
func surfaces(mat_name: String) -> Array:
	var out := []
	if hero == null:
		return out
	for n in hero.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if _is_gear(mi) or mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m and m.resource_name == mat_name:
				out.append([mi, i])
	return out

## Tints one equipment slot's material slot for `it` (null: the model's own colour back).
func tint(equip_slot: String, it: Item) -> void:
	var mat_name := HeroTints.material_slot(equip_slot)
	for s: Array in surfaces(mat_name):
		var mi := s[0] as MeshInstance3D
		var m: Material = null
		var own := mi.mesh.surface_get_material(int(s[1])) as StandardMaterial3D
		# a textured body (the owner's Meshy hero) always wears its own look: armour quality shows on the item's name,
		# label and frame, never painted on him (owner, 2026-12-02; armour bases may get their own Meshy pieces later)
		if it and not (own and own.albedo_texture):
			m = HeroTints.material(equip_slot, int(it.base().get("tier", 0)), it.quality)
		mi.set_surface_override_material(int(s[1]), m)

func _is_gear(n: Node) -> bool:
	var p := n.get_parent()
	while p:
		if p is BoneAttachment3D and str(p.name).begins_with("Socket_"):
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

## M1b's grey-box shape for a base's mesh_id (bases without a pipeline model: the staff, vessel and shield), in the
## Kenney rig's units, held pointing forward (+Z) from the hand.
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
