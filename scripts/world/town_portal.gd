class_name TownPortal
extends Node
## The town portal (owner decision 2026-11-30, Diablo IV's way): free, unlimited, no scroll. Hold the `town_portal` button
## (d-pad up on a gamepad, T on the keyboard) for CHANNEL_S: a ring fills over the hero; moving, dodging, casting,
## taking a hit, letting go or opening a menu cancels it. Then a portal opens where he stands and he is taken at once to
## the last town he visited (Saltwick Hold, or Frostgate Mill once relit). A second portal stands in that town. Using
## either (A next to it, or a click) goes through: the field one to the town, the town one back to the exact spot,
## which closes both. Opening a new portal replaces the old one.
##
## Refused, with a short message: in a town, inside a boss's room while the boss lives (within its room radius of the
## zone's Boss place: the hound's yard, the Gnawing Hall), and in the boss practice starts
## (`hound_fight`, `skarrow_fight`). Allowed everywhere else, cellars included (owner 2026-11-30): the way back puts you
## in the cellar again, at the exact spot. Sounds: the slots portal_open, portal_travel, portal_close.
##
## The open portal is saved with the hero (CharacterState.portal: zone, spot, town), so it survives zone loading and a
## quit and reload: each zone shows its portal whenever it is in the tree.

const CHANNEL_S := 2.0
const MOVE_CANCEL_M := 0.3
const TOWN_OFFSET := Vector3(2.5, 0.0, 2.5)    ## the town portal stands this far from the town's start point
const RING_COLOR := Color(0.5, 0.82, 0.95)

var world: Overworld
var channel_t := -1.0                ## seconds channelled; < 0 when not channelling
var cancels := 0                     ## channels cancelled (tests)
var last_refusal := ""               ## the message id of the last refusal (tests)
var _start_pos := Vector3.ZERO
var _start_hits := 0
var _ring: Control

func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_ring = Control.new()
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	layer.add_child(_ring)

func state() -> CharacterState:
	return world.player.state

func is_open() -> bool:
	return not state().portal.is_empty()

func channelling() -> bool:
	return channel_t >= 0.0

# --- Rules -----------------------------------------------------------------------------------------

## A town for the portal: a town zone, or a stronghold whose fire is relit (Frostgate Mill).
func is_town_zone(z: Zone) -> bool:
	return z != null and (z.is_town() or (z.is_stronghold() and world.mill_relit()))

## Why a portal cannot open here (a message id), or "".
func refusal() -> String:
	var z := world.current
	if world.hound_fight or world.skarrow_fight:
		return "msg_portal_practice"
	if z == null:
		return "msg_portal_here"
	if world.in_town_at(z, world.player.global_position):
		return "msg_portal_in_town"
	if in_boss_room(z, world.player.global_position):
		return "msg_portal_boss"
	return ""

static var _leash := {}

## Inside `z`'s boss room while its boss lives: within the boss's room radius (data/bosses/<id>.json "room"; not his
## leash, which is BossLeash's) of the zone's Boss place.
## A boss zone without a Boss place counts as all room.
func in_boss_room(z: Zone, at: Vector3) -> bool:
	var bid := str(z.data.get("boss", ""))
	if bid == "" or world.boss_slain(bid):
		return false
	var m := z.place("Boss")
	if m == null or str(z.data.get("kind", "")) == "arena":
		return true                      # an arena zone (the Gnawing Hall) is all boss room
	return Overworld._xz(at).distance_to(Overworld._xz(m.global_position)) <= room(bid)

static func room(bid: String) -> float:
	if not _leash.has(bid):
		var path := "res://data/bosses/%s.json" % bid
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		_leash[bid] = float((d as Dictionary).get("room", 40.0)) if d is Dictionary else 40.0
	return _leash[bid]

# --- Channel -----------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	if _pending_snap:
		_pending_snap = false
		sync_all()                    # a zone that was not on the navigation map yet: snap its portal now
	var hero := world.player
	var free := hero.alive and not hero.input_locked and not world._busy and not (world.world_map and world.world_map.full) \
		and not (world.waypoint_menu and world.waypoint_menu.is_open)
	if not channelling():
		if free and Input.is_action_just_pressed("town_portal"):
			begin()
		return
	if not Input.is_action_pressed("town_portal"):
		cancel()
		return
	if not free or hero.mode != Player.Mode.NORMAL or hero.hits_taken != _start_hits \
			or Overworld._xz(hero.global_position).distance_to(Overworld._xz(_start_pos)) > MOVE_CANCEL_M:
		cancel()
		return
	channel_t += delta
	_ring.queue_redraw()
	if channel_t >= CHANNEL_S:
		channel_t = -1.0
		_ring.queue_redraw()
		open_here()

## Starts the channel (or says why not). Returns true if it started.
func begin() -> bool:
	var why := refusal()
	if why != "":
		last_refusal = why
		if world.hud:
			world.hud.show_message(GameData.text(why), 2.5)
		world.ui_sound("ui_error")
		return false
	last_refusal = ""
	channel_t = 0.0
	_start_pos = world.player.global_position
	_start_hits = world.player.hits_taken
	world.player.path = PackedVector3Array()
	_ring.queue_redraw()
	return true

func cancel() -> void:
	if channelling():
		channel_t = -1.0
		cancels += 1
		_ring.queue_redraw()

# --- Opening and going through -------------------------------------------------------------------------

## Opens a portal at the hero's feet (replacing any other) and takes him to the town at once.
func open_here() -> void:
	var st := state()
	var p := world.player.global_position
	st.portal = {"zone": world.current.zone_id, "pos": [p.x, p.y, p.z], "town": st.last_town}
	if not st.tips_seen.has("town_portal"):
		st.tips_seen.append("town_portal")    # learned: the tip on leaving town stops
	if world.in_cellar():
		var door: Vector3 = world._cellar_return.get("pos", p)
		st.portal["parent"] = str(world._cellar_return.get("zone", ""))
		st.portal["door"] = [door.x, door.y, door.z]
	world.ui_sound("portal_open")
	sync_all()
	await go_to_town()

## Through a portal to its town (the field one stays open).
func go_to_town() -> bool:
	if not is_open() or world._busy:
		return false
	var town := str(state().portal.town)
	world._busy = true
	world.ui_sound("portal_travel")
	await world._fade_to(1.0)
	var z := world._switch_to(town)
	state().find_waypoint(town)
	state().location = town              # arriving in town is like touching its waypoint: a quit and reload wakes here
	world.put_hero(z.start_point())
	await world.navigation_ready()       # the town's navmesh first: the portal's spot is snapped to it
	world.put_hero(town_spot(z) + Vector3(0, 0, -1.6))
	world._open_neighbours_now()
	sync_all()
	world.quest_event("portal", ["town"])
	world.quest_event("home", ["town"])
	world.save_game()
	await world._fade_to(0.0)
	world._busy = false
	return true

## Through the town portal: back to the exact spot, and both portals close.
func go_back() -> bool:
	if not is_open() or world._busy:
		return false
	var pt: Dictionary = state().portal
	var to := str(pt.zone)
	var pos := Vector3(float(pt.pos[0]), float(pt.pos[1]), float(pt.pos[2]))
	world._busy = true
	world.ui_sound("portal_travel")
	await world._fade_to(1.0)
	if pt.has("parent"):
		# A cellar: its road first, then the cellar over it as its door would load it, the hero at the spot. M4e: the door
		# is where the road's layout has it now (a door can move between versions), not where the save had it.
		world._switch_to(str(pt.parent))
		await world.navigation_ready()
		var door := Vector3(float(pt.door[0]), float(pt.door[1]), float(pt.door[2]))
		var dm := world.current.place("Door_" + to) if world.current else null
		if dm:
			door = dm.global_position
		await world.load_cellar(to, door, pos)
	else:
		world._switch_to(to)
		world.put_hero(pos)
	# M4e (§5.4): the saved spot onto the zone's navmesh as it is now (the ground may have changed since the save).
	await world.navigation_ready()
	var snapped: Array = snap_spot(world.current, pos)
	if snapped[1] and Overworld._xz(snapped[0]).distance_to(Overworld._xz(pos)) > 0.05:
		world.put_hero(snapped[0])
	state().portal = {}
	world.ui_sound("portal_close")
	await world.navigation_ready()
	world._open_neighbours_now()
	sync_all()
	world.save_game()
	await world._fade_to(0.0)
	world._busy = false
	return true

## M4e (save v6, roadmap M4E plan §5.4): a saved portal spot moved onto the zone's navmesh as it is now (its ground may
## have changed since the save: a spot that is now inside a rock bluff or off the road). The nearest point of that zone's
## own navmesh: [spot, true]; or [the spot unchanged, false] while the zone is not on the navigation map yet.
func snap_spot(z: Zone, at: Vector3) -> Array:
	if z == null or not is_instance_valid(z) or z.region == null or not z.region.is_inside_tree():
		return [at, false]
	var rid := z.region.get_rid()
	var map := NavigationServer3D.region_get_map(rid)
	if not map.is_valid() or NavigationServer3D.map_get_iteration_id(map) == 0:
		return [at, false]
	if NavigationServer3D.region_get_iteration_id(rid) == 0:
		return [at, false]
	var q := NavigationServer3D.region_get_closest_point(rid, at)
	if q == Vector3.ZERO and Overworld._xz(at).length() > 1.0:
		return [at, false]
	return [Vector3(q.x, at.y, q.z), true]

var _pending_snap := false

## Where a town's portal stands: near its start point, on its navmesh.
func town_spot(z: Zone) -> Vector3:
	var p := z.start_point() + TOWN_OFFSET
	var map := world.get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) > 0:
		var q := NavigationServer3D.map_get_closest_point(map, p)
		# Only a near snap: while a zone is still joining the map the closest point can lie in another zone.
		if q != Vector3.ZERO and Overworld._xz(q).distance_to(Overworld._xz(p)) < 1.5:
			p = Vector3(q.x, z.start_point().y, q.z)
	return p

# --- What each zone shows ------------------------------------------------------------------------------

## Puts the portal's marker and look in every zone in the tree that should have one, and takes them from the rest.
func sync_all() -> void:
	for z: Zone in world.zones.values():
		sync_zone(z)

func sync_zone(z: Zone) -> void:
	if z == null or not is_instance_valid(z):
		return
	var want := ""
	var at := Vector3.ZERO
	if is_open():
		var pt: Dictionary = state().portal
		if str(pt.zone) == z.zone_id:
			want = "portal"
			at = Vector3(float(pt.pos[0]), float(pt.pos[1]), float(pt.pos[2]))
			var snapped: Array = snap_spot(z, at)
			if not snapped[1]:
				_pending_snap = true
			elif Overworld._xz(snapped[0]).distance_to(Overworld._xz(at)) > 0.05:
				at = snapped[0]
				pt["pos"] = [at.x, at.y, at.z]          # kept: the next save writes the spot on the ground
		elif str(pt.town) == z.zone_id:
			want = "portal_town"
			at = town_spot(z)
	var places := z.get_node_or_null("Places")
	var m := places.get_node_or_null("Portal") as Marker3D if places else null
	var look := z.get_node_or_null("PortalLook") as Node3D
	if want == "":
		if m:
			m.free()
		if look:
			look.free()
		return
	if places == null:
		return
	if m == null:
		m = Marker3D.new()
		m.name = "Portal"
		places.add_child(m)
	m.set_meta("kind", want)
	m.global_position = at
	if look == null:
		look = _make_look()
		look.name = "PortalLook"
		z.add_child(look)
	look.global_position = at

## A placeholder look: a standing ring of cold light with a glow (no art yet).
func _make_look() -> Node3D:
	var n := Node3D.new()
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.75
	torus.outer_radius = 0.9
	ring.mesh = torus
	ring.rotation_degrees = Vector3(90, 0, 0)
	ring.position = Vector3(0, 1.1, 0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = RING_COLOR
	mat.emission_enabled = true
	mat.emission = RING_COLOR
	mat.emission_energy_multiplier = 2.0
	ring.material_override = mat
	n.add_child(ring)
	var core := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.75
	disc.bottom_radius = 0.75
	disc.height = 0.02
	core.mesh = disc
	core.rotation_degrees = Vector3(90, 0, 0)
	core.position = Vector3(0, 1.1, 0)
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cm.albedo_color = Color(RING_COLOR, 0.35)
	core.material_override = cm
	n.add_child(core)
	var light := OmniLight3D.new()
	light.light_color = RING_COLOR
	light.light_energy = 1.5
	light.omni_range = 5.0
	light.position = Vector3(0, 1.2, 0)
	n.add_child(light)
	return n

# --- The channel ring -------------------------------------------------------------------------------------

func _draw_ring() -> void:
	if not channelling() or world.rig == null or world.rig.camera == null:
		return
	var cam: Camera3D = world.rig.camera
	var p := world.player.global_position + Vector3(0, 2.4, 0)
	if cam.is_position_behind(p):
		return
	var c := cam.unproject_position(p)
	var k := clampf(channel_t / CHANNEL_S, 0.0, 1.0)
	_ring.draw_circle(c, 24.0, Color(0.02, 0.03, 0.04, 0.6))
	_ring.draw_arc(c, 20.0, 0.0, TAU, 40, Color(UiSkin.IRON, 0.9), 4.0, true)
	_ring.draw_arc(c, 20.0, -PI * 0.5, -PI * 0.5 + TAU * k, 40, RING_COLOR, 4.0, true)
	var t := GameData.text("portal_channel")
	_ring.draw_string(UiSkin.font(), c + Vector2(-UiSkin.text_width(t, 16) * 0.5, 44), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UiSkin.HEAD)
