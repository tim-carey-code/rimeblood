class_name CombatFeel
extends Node3D
## The Leech Bolt feel pass (2026-11-28): what makes a bolt land and the leech visible, without touching any
## rule. Everything is pooled and made in _ready; nothing is allocated per cast or per hit. One switch,
## Tuning.combat_feel (F9, Options), turns all of it off for a side-by-side comparison.
##   - sounds: Leech Bolt cast / impact / kill and one plain sound for each other M1a action (play(); every
##     sound is a SoundBank slot a file can replace)
##   - the projectile: launched from the hand, stretched along its flight, a short fading trail and a small
##     red light (attach_shot, update_shot, detach_shot; Projectiles calls them)
##   - the cast: a red flash at the hand and a small recoil of the hero's model (cast_flash)
##   - the impact: the enemy's model flinches along the bolt, a blood splash on the ground along it, a quick
##     light; on a kill a bigger burst and the body goes down along the bolt (impact)
##   - the leech: a red wisp flies from the enemy back to the hero in about 0.3 s and the Warmth bar pulses
##     when it arrives (visual only: the Warmth is granted at the hit, as before)
## Clot Shards share the trail and the impact flinch (not the light, wisp or splash).
## M2, the night look (the square; `night` true): the same pass restyled to read at night at the game camera's
## distance: a brighter bolt and trail that bloom and cut through the fog, a bigger glowing wisp with a tail and a
## small red light, a red flash at the hero when it lands, and splashes that stay 30 s, fresh-bright and steaming.
## All of it values in Tuning, all of it off with F9 like the rest of the pass.

const TRAIL_POOL := 16
const BOLT_LIGHT_POOL := 8
const FLASH_LIGHT_POOL := 6
const FLASH_POOL := 4
const WISP_POOL := 16
const SPLASH_POOL := 12
const SPLASH_POOL_NIGHT := 32
const WISP_LIGHT_POOL := 6
const FLINCH_SLOTS := 24
const FALL_SLOTS := 12
const SFX_PLAYERS := 8
const SFX_IDS := ["bolt_cast", "bolt_hit", "bolt_kill", "wisp", "basic_swing", "basic_hit", "shards_cast", "shards_hit",
	"raise_thrall", "red_mist", "dodge", "enemy_death", "hero_hit", "footstep", "open_vein",
	"heartburst", "clot_shell", "spine_wall", "red_thaw", "raise_wailer", "red_slush", "gorge",
	"hound_bite", "hound_lash", "hound_drag", "hound_snap", "hound_howl", "hound_pounce", "boss_tell", "fire_relit"]
const SFX_MIN_GAP := 0.04          ## s: the same sound no closer than this (a shard fan through a pack)
const RED := Color(1.0, 0.12, 0.08)

var hero: Player
var feedback: Feedback
var night := false                 ## M2: the night look's restyle (set before the node enters the tree)
var sounds := true                 ## false under the Dummy driver (see GroundItems: logged, not played)
# Counters for tests and the bench.
var wisps_spawned := 0
var wisps_arrived := 0
var warmth_pulses := 0
var flinches := 0
var falls := 0
var splashes := 0
var casts_flashed := 0
var lights_missed := 0             ## a bolt that found every light busy (it flies without one)
var sfx_log: Array[String] = []
var sfx_played := 0
var pulse_t := 0.0                 ## the HUD's Warmth bar glows while this is above 0

var _trails: Array[MeshInstance3D] = []
var _trail_free: Array[int] = []
var _trail_fade: Array[float] = []          ## per trail: fade time left after its bolt ended (0 = none)
var _trail_len: Array[float] = []
var _bolt_lights: Array[OmniLight3D] = []
var _light_free: Array[int] = []
var _flash_lights: Array[OmniLight3D] = []
var _flash_light_t: Array[float] = []
var _next_flash_light := 0
var _flashes: Array[MeshInstance3D] = []
var _flash_t: Array[float] = []
var _next_flash := 0
var _wisps: Array[MeshInstance3D] = []
var _wisp_t: Array[float] = []
var _wisp_from: Array[Vector3] = []
var _wisp_side: Array[float] = []
var _next_wisp := 0
var _wisp_tails: Array[MeshInstance3D] = []  ## night: a glowing tail behind each wisp
var _wisp_lights: Array[OmniLight3D] = []    ## night: a few small red lights, given to the newest wisps
var _wisp_light_of: Array[int] = []          ## per light: the wisp it follows (-1 = free)
var _next_wisp_light := 0
var _wisp_prev: Array[Vector3] = []
var _splashes: Array[Decal] = []
var _splash_t: Array[float] = []
var _splash_life := 8.0
var _next_splash := 0
var _flinch_e: Array = []                    ## Enemy or null
var _flinch_dir: Array[Vector3] = []
var _flinch_t: Array[float] = []
var _fall_e: Array = []
var _fall_dir: Array[Vector3] = []
var _fall_left: Array[float] = []
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
var _last_sfx := {}
var _time := 0.0
var _recoil_t := 0.0
var _recoil_dir := Vector3.ZERO
var _bolt_mesh: Mesh

func _ready() -> void:
	if AudioServer.get_driver_name() == "Dummy":
		sounds = false
	for i in SFX_PLAYERS:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"                                  # Options: the Effects volume (systems/settings.gd)
		p.process_mode = Node.PROCESS_MODE_ALWAYS     # menu sounds play while the menu pauses the game (owner 2026-11-30)
		add_child(p)
		_players.append(p)
	# Trails: a cone (wide at the bolt, a point at the tail), additive red, stretched by scale.
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.13
	cone.height = 1.0
	cone.radial_segments = 6
	cone.rings = 1
	cone.material = _additive(Color(0.9, 0.08, 0.06, 0.55))
	if night:
		var tm := cone.material as StandardMaterial3D
		tm.albedo_color = Color(1.0, 0.12, 0.07, 0.85)
		tm.disable_fog = true
	for i in TRAIL_POOL:
		var t := _mi(cone)
		_trails.append(t)
		_trail_free.append(i)
		_trail_fade.append(0.0)
		_trail_len.append(0.0)
	for i in BOLT_LIGHT_POOL:
		var l := _light(RED, 4.5 if night else 3.5)
		_bolt_lights.append(l)
		_light_free.append(i)
	for i in FLASH_LIGHT_POOL:
		# Night: the flash is the blood's red, not orange (the fire is the only warm light; §9's three tones).
		_flash_lights.append(_light(Color(1.0, 0.14, 0.09) if night else Color(1.0, 0.3, 0.2), 4.5))
		_flash_light_t.append(0.0)
	var ball := SphereMesh.new()
	ball.radius = 0.18
	ball.height = 0.36
	ball.radial_segments = 8
	ball.rings = 4
	ball.material = _additive(Color(1.0, 0.25, 0.15, 0.9))
	for i in FLASH_POOL:
		_flashes.append(_mi(ball))
		_flash_t.append(0.0)
	var wisp := SphereMesh.new()
	wisp.radius = 0.17
	wisp.height = 0.34
	wisp.radial_segments = 6
	wisp.rings = 3
	var wm := _additive(Color(1.0, 0.22, 0.12, 1.0))
	wm.blend_mode = BaseMaterial3D.BLEND_MODE_MIX       # a solid ember: additive red vanished on the snow
	wm.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	if night:
		# At night it glows (above the bloom threshold) and ignores the fog, so the leech reads from the camera.
		wm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		wm.albedo_color = Color(0.35, 0.02, 0.02)
		wm.emission_enabled = true
		wm.emission = Color(1.0, 0.16, 0.08)
		wm.emission_energy_multiplier = Tuning.wisp_glow_night
		wm.disable_fog = true
	wisp.material = wm
	for i in WISP_POOL:
		_wisps.append(_mi(wisp))
		_wisp_t.append(-1.0)
		_wisp_from.append(Vector3.ZERO)
		_wisp_side.append(0.0)
		_wisp_prev.append(Vector3.ZERO)
	if night:
		var tail := CylinderMesh.new()
		tail.top_radius = 0.0
		tail.bottom_radius = 0.16
		tail.height = 1.0
		tail.radial_segments = 6
		tail.rings = 1
		var tmat := _additive(Color(1.0, 0.14, 0.08, 0.8))
		tmat.disable_fog = true
		tail.material = tmat
		for i in WISP_POOL:
			_wisp_tails.append(_mi(tail))
		for i in WISP_LIGHT_POOL:
			_wisp_lights.append(_light(RED, 3.0))
			_wisp_light_of.append(-1)
	var tex := Feedback._blob_texture()
	var glow_tex := Feedback._blob_emission_texture() if night else null
	_splash_life = Tuning.blood_decal_life if night else 8.0
	for i in (SPLASH_POOL_NIGHT if night else SPLASH_POOL):
		var d := Decal.new()
		d.texture_albedo = tex
		if night:
			d.texture_emission = glow_tex
		d.modulate = Color(0.5, 0.05, 0.07)
		d.top_level = true
		d.visible = false
		d.cull_mask = 1
		add_child(d)
		_splashes.append(d)
		_splash_t.append(0.0)
	for i in FLINCH_SLOTS:
		_flinch_e.append(null)
		_flinch_dir.append(Vector3.ZERO)
		_flinch_t.append(0.0)
	for i in FALL_SLOTS:
		_fall_e.append(null)
		_fall_dir.append(Vector3.ZERO)
		_fall_left.append(0.0)
	# The stretched bolt: an elongated glowing capsule replaces the sphere while the feel is on.
	var cap := CapsuleMesh.new()
	cap.radius = 0.16
	cap.height = 0.16 * 2.0 * Tuning.bolt_stretch
	cap.radial_segments = 8
	cap.rings = 2
	cap.material = Projectiles._glow(Color(0.8, 0.06, 0.07), Color(1.0, 0.18, 0.1), Tuning.bolt_glow_night if night else 3.0)
	if night:
		(cap.material as StandardMaterial3D).disable_fog = true
	_bolt_mesh = cap

static func _additive(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = c
	m.no_depth_test = false
	return m

func _mi(mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.top_level = true
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _light(c: Color, range_m: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = range_m
	l.light_energy = 0.0
	l.shadow_enabled = false
	l.top_level = true
	l.visible = false
	add_child(l)
	return l

func _exit_tree() -> void:
	for p in _players:
		p.stop()
		p.stream = null

func on() -> bool:
	return Tuning.combat_feel

## Every pooled node this feel owns (the pool test checks the count never grows).
func pooled_count() -> int:
	return get_child_count()

func active_trails() -> int:
	return TRAIL_POOL - _trail_free.size()

func active_bolt_lights() -> int:
	return BOLT_LIGHT_POOL - _light_free.size()

func active_wisps() -> int:
	var n := 0
	for t in _wisp_t:
		if t >= 0.0:
			n += 1
	return n

## Everything visible this pass owns, for the switch test.
func visible_effects() -> int:
	var n := 0
	for c in get_children():
		if c is VisualInstance3D and (c as VisualInstance3D).visible:
			n += 1
	return n

# --- Sound --------------------------------------------------------------------------------------

## An inventory or menu sound slot: the same players and log, but not behind the feel switch.
func play_ui(id: String) -> void:
	_play_slot(id)

## Plays a combat sound slot (SoundBank: the owner's file if there is one, else the stand-in; volume and pitch
## variation from SoundBank.SLOTS). Logged in sfx_log either way; not played under the Dummy driver.
func play(id: String, _pitch_var := 0.0) -> void:
	if not on():
		return
	_play_slot(id)

func _play_slot(id: String) -> void:
	if _time - float(_last_sfx.get(id, -1.0)) < SFX_MIN_GAP:
		return
	_last_sfx[id] = _time
	sfx_log.append(id)
	if sfx_log.size() > 64:
		sfx_log.remove_at(0)
	if not sounds:
		return
	var p := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	if SoundBank.prepare(p, id):
		p.play()
		sfx_played += 1

# --- The projectile -----------------------------------------------------------------------------

## Where the bolt visibly leaves: the hand (the gear view's attachment on the right arm), else beside the hero.
func hand_point() -> Vector3:
	if hero == null:
		return Vector3.ZERO
	var gv := hero.gear_view
	if gv and gv.main_attachment and gv.main_attachment.is_inside_tree():
		var p := gv.main_attachment.global_position
		return Vector3(p.x, maxf(p.y, hero.global_position.y + 0.8), p.z) + hero.facing * 0.25
	var right := hero.facing.cross(Vector3.UP).normalized()
	return hero.global_position + Vector3(0, 0.9, 0) + hero.facing * 0.4 - right * 0.2

## A new shot: the bolt's mesh stretched, a trail, a light; the visible start is the hand (the logical shot
## still starts where it always did, so hits and walls are unchanged).
func attach_shot(s: Projectiles.Shot) -> void:
	if not on() or s.mesh == null:
		return
	s.vis_offset = hand_point() - s.pos if s.kind == "leech_bolt" else Vector3.ZERO
	if s.kind == "leech_bolt":
		s.mesh.mesh = _bolt_mesh
		if not _light_free.is_empty():
			s.light = _light_free.pop_back()
			var l := _bolt_lights[s.light]
			l.light_energy = Tuning.bolt_light_night if night else Tuning.bolt_light_energy
			l.visible = true
		else:
			lights_missed += 1
	if not _trail_free.is_empty():
		s.trail = _trail_free.pop_back()
		_trail_fade[s.trail] = 0.0
		_trails[s.trail].visible = true
	update_shot(s, 0.0)

## Each physics tick after the shot moved: the visible bolt eases from the hand onto the flight line over the
## first 0.12 s; the trail reaches back along the flight.
func update_shot(s: Projectiles.Shot, travelled: float) -> void:
	if s.mesh == null:
		return
	var k := clampf(1.0 - travelled / maxf(0.12 * s.speed, 0.5), 0.0, 1.0)
	var vis := s.pos + s.vis_offset * k
	s.mesh.global_position = vis
	if s.kind == "leech_bolt" and s.trail != -2 and on():
		# Capsules stand along Y: lay this one along the flight.
		var fwd := s.dir
		var right := fwd.cross(Vector3.UP).normalized()
		s.mesh.global_basis = Basis(right, fwd, right.cross(fwd))
	if s.light >= 0:
		_bolt_lights[s.light].global_position = vis
	if s.trail >= 0:
		var trail_len := Tuning.bolt_trail_night if night else Tuning.bolt_trail_length
		var len := minf(travelled + 0.3, trail_len * (1.0 if s.kind == "leech_bolt" else 0.6))
		_trail_len[s.trail] = len
		_place_trail(s.trail, vis, s.dir, len)

func _place_trail(i: int, head: Vector3, dir: Vector3, len: float) -> void:
	var t := _trails[i]
	var right := dir.cross(Vector3.UP).normalized()
	# The cone's wide end (-Y) at the bolt, its point (+Y) towards the tail.
	var up := -dir
	t.global_basis = Basis(right, up, right.cross(up)).scaled(Vector3(1.0, maxf(len, 0.01), 1.0))
	t.global_position = head - dir * len * 0.5

## Night: a wisp's glowing tail, its wide end at the wisp, pointing back along its flight.
func _place_tail(i: int, head: Vector3, dir: Vector3, len: float) -> void:
	var t := _wisp_tails[i]
	var right := dir.cross(Vector3.UP)
	if right.length() < 0.01:
		right = dir.cross(Vector3.RIGHT)
	right = right.normalized()
	var up := -dir
	t.global_basis = Basis(right, up, right.cross(up)).scaled(Vector3(1.0, maxf(len, 0.01), 1.0))
	t.global_position = head - dir * len * 0.5
	t.visible = true

## The shot ended (a hit, a wall or its range): its light goes back, its trail shrinks away.
func detach_shot(s: Projectiles.Shot) -> void:
	if s.light >= 0:
		_bolt_lights[s.light].visible = false
		_light_free.append(s.light)
		s.light = -1
	if s.trail >= 0:
		_trail_fade[s.trail] = 0.12
		s.trail = -1

# --- The cast -----------------------------------------------------------------------------------

## A red flash at the hand and a small recoil of the hero's model (never the physics body).
func cast_flash(dir: Vector3) -> void:
	if not on():
		return
	casts_flashed += 1
	var p := hand_point()
	var i := _next_flash
	_next_flash = (_next_flash + 1) % _flashes.size()
	_flashes[i].global_position = p
	_flashes[i].scale = Vector3.ONE
	_flashes[i].visible = true
	_flash_t[i] = 0.09
	_light_flash(p, 1.8, 0.07)
	_recoil_dir = dir
	_recoil_t = Tuning.recoil_time

func _light_flash(p: Vector3, energy: float, time: float) -> void:
	var i := _next_flash_light
	_next_flash_light = (_next_flash_light + 1) % _flash_lights.size()
	var l := _flash_lights[i]
	l.global_position = p
	l.light_energy = energy
	l.visible = true
	_flash_light_t[i] = time

# --- The impact ---------------------------------------------------------------------------------

## A hit along `dir`. Leech Bolt (`leech` true) adds the splash, the light and the wisp; a kill adds a bigger
## burst and the body goes down along `dir`.
func impact(e: Enemy, dir: Vector3, killed: bool, leech: bool) -> void:
	if not on() or not is_instance_valid(e):
		return
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.001 else Vector3.FORWARD
	var at := e.global_position
	if killed:
		_fall(e, dir)
	else:
		_flinch(e, dir)
	if not leech:
		return
	play("bolt_kill" if killed else "bolt_hit", 0.06)
	_splash(at + dir * (0.7 if killed else 0.5), dir, 1.8 if killed else 1.0)
	_light_flash(at + Vector3(0, 1.0, 0) - dir * 0.3, 2.6 if killed else 1.6, 0.12 if killed else 0.08)
	if killed and feedback:
		feedback.burst(at + dir * 0.3)
		feedback.burst(at)
	spawn_wisp(at + Vector3(0, 1.1, 0))

func _flinch(e: Enemy, dir: Vector3) -> void:
	var slot := _flinch_e.find(e)
	if slot < 0:
		slot = _flinch_e.find(null)
	if slot < 0:
		var oldest := 0
		for i in FLINCH_SLOTS:
			if _flinch_t[i] < _flinch_t[oldest]:
				oldest = i
		_end_flinch(oldest)
		slot = oldest
	_flinch_e[slot] = e
	_flinch_dir[slot] = dir
	_flinch_t[slot] = Tuning.flinch_time
	flinches += 1

func _end_flinch(i: int) -> void:
	var e: Variant = _flinch_e[i]
	if e is Enemy and is_instance_valid(e) and (e as Enemy).model:
		(e as Enemy).model.position = Vector3.ZERO
	_flinch_e[i] = null
	_flinch_t[i] = 0.0

## The body falls along the bolt: it turns to face where the bolt came from (the death clip falls backwards)
## and slides a little that way while the clip plays (stopped by walls). Dying bodies are out of the AI and
## collision, so nothing else moves.
func _fall(e: Enemy, dir: Vector3) -> void:
	var fi := _flinch_e.find(e)
	if fi >= 0:
		_end_flinch(fi)
	if e.model:
		e.model.position = Vector3.ZERO
		e.facing = -dir
		e.model.rotation.y = atan2(-dir.x, -dir.z)
	var slot := _fall_e.find(null)
	if slot < 0:
		return
	var dist := Tuning.kill_slide
	var from := e.global_position + Vector3(0, 0.5, 0)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * (dist + 0.4), 1))
	if hit:
		dist = maxf(0.0, from.distance_to(hit.position) - 0.4)
	_fall_e[slot] = e
	_fall_dir[slot] = dir
	_fall_left[slot] = dist
	falls += 1

func _splash(at: Vector3, dir: Vector3, size: float) -> void:
	var i := _next_splash
	_next_splash = (_next_splash + 1) % _splashes.size()
	var d := _splashes[i]
	d.global_position = Vector3(at.x, at.y + 0.3, at.z)
	d.rotation = Vector3(0.0, atan2(dir.x, dir.z), 0.0)
	d.size = Vector3(0.55 * size, 1.0, 1.3 * size)     # long along the bolt
	d.albedo_mix = 1.0
	d.visible = true
	_splash_t[i] = _splash_life
	splashes += 1
	if night:
		Feedback.fresh_blood(d, 0.0)
		if feedback:
			feedback.steam(at)

# --- The leech ----------------------------------------------------------------------------------

func spawn_wisp(from: Vector3) -> void:
	var i := _next_wisp
	_next_wisp = (_next_wisp + 1) % _wisps.size()
	if _wisp_t[i] >= 0.0:
		_arrive(i)            # the pool wrapped: the oldest lands now
	_wisp_t[i] = 0.0
	_wisp_from[i] = from
	_wisp_side[i] = randf_range(-1.0, 1.0)
	_wisps[i].global_position = from
	_wisp_prev[i] = from
	_wisps[i].visible = true
	wisps_spawned += 1
	if night:
		# The newest wisps get the small red lights (the oldest light moves on).
		var li := _next_wisp_light
		_next_wisp_light = (_next_wisp_light + 1) % _wisp_lights.size()
		_wisp_light_of[li] = i
		_wisp_lights[li].light_energy = Tuning.wisp_light_night
		_wisp_lights[li].global_position = from
		_wisp_lights[li].visible = true

func _arrive(i: int) -> void:
	_wisp_t[i] = -1.0
	_wisps[i].visible = false
	wisps_arrived += 1
	warmth_pulses += 1
	pulse_t = 0.18
	play("wisp")
	if night:
		_wisp_tails[i].visible = false
		for li in _wisp_lights.size():
			if _wisp_light_of[li] == i:
				_wisp_light_of[li] = -1
				_wisp_lights[li].visible = false
		if hero and on():
			# The leech lands: a red flash at the hero's chest.
			var chest := hero.global_position + Vector3(0, 1.0, 0)
			_light_flash(chest, Tuning.wisp_arrive_flash, 0.12)
			var f := _next_flash
			_next_flash = (_next_flash + 1) % _flashes.size()
			_flashes[f].global_position = chest
			_flashes[f].scale = Vector3.ONE * 1.4
			_flashes[f].visible = true
			_flash_t[f] = 0.09

# --- Per frame ----------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	pulse_t = maxf(0.0, pulse_t - delta)
	if not on():
		return
	var wt := maxf(Tuning.wisp_time, 0.05)
	var dest := (hero.global_position + Vector3(0, 1.0, 0)) if hero else Vector3.ZERO
	var arc := Tuning.wisp_arc_night if night else 0.9
	var size := Tuning.wisp_scale_night if night else 1.0
	for i in WISP_POOL:
		if _wisp_t[i] < 0.0:
			continue
		_wisp_t[i] += delta
		var k := clampf(_wisp_t[i] / wt, 0.0, 1.0)
		var from := _wisp_from[i]
		var side := (dest - from).cross(Vector3.UP).normalized() * _wisp_side[i] * 0.8
		var e := k * k * (3.0 - 2.0 * k)
		var pos := from.lerp(dest, e) + side * sin(k * PI) + Vector3(0, arc * sin(k * PI), 0)
		_wisps[i].global_position = pos
		_wisps[i].scale = Vector3.ONE * (1.0 - 0.4 * k) * size
		if night:
			var v := pos - _wisp_prev[i]
			if v.length() > 0.001:
				_place_tail(i, pos, v.normalized(), Tuning.wisp_tail_night * (1.0 - 0.5 * k))
			_wisp_prev[i] = pos
			for li in _wisp_lights.size():
				if _wisp_light_of[li] == i:
					_wisp_lights[li].global_position = pos
		if k >= 1.0:
			_arrive(i)
	for i in FLASH_POOL:
		if _flash_t[i] <= 0.0:
			continue
		_flash_t[i] -= delta
		_flashes[i].scale = Vector3.ONE * (1.0 + 2.0 * (0.09 - _flash_t[i]) / 0.09)
		if _flash_t[i] <= 0.0:
			_flashes[i].visible = false
	for i in FLASH_LIGHT_POOL:
		if _flash_light_t[i] <= 0.0:
			continue
		_flash_light_t[i] -= delta
		if _flash_light_t[i] <= 0.0:
			_flash_lights[i].visible = false
	for i in TRAIL_POOL:
		if _trail_fade[i] <= 0.0:
			continue
		_trail_fade[i] -= delta
		var t := _trails[i]
		var s := clampf(_trail_fade[i] / 0.12, 0.0, 1.0)
		var head := t.global_position - t.global_basis.y.normalized() * _trail_len[i] * 0.5
		var dir := -t.global_basis.y.normalized()
		_trail_len[i] *= s
		_place_trail(i, head, dir, _trail_len[i])
		if _trail_fade[i] <= 0.0:
			t.visible = false
			_trail_free.append(i)
	for i in _splashes.size():
		if _splash_t[i] <= 0.0:
			continue
		_splash_t[i] -= delta
		_splashes[i].albedo_mix = clampf(_splash_t[i] / 3.0, 0.0, 1.0)
		if night:
			Feedback.fresh_blood(_splashes[i], _splash_life - _splash_t[i])
		if _splash_t[i] <= 0.0:
			_splashes[i].visible = false
	for i in FLINCH_SLOTS:
		var e: Variant = _flinch_e[i]
		if e == null:
			continue
		if not is_instance_valid(e) or not (e as Enemy).alive:
			_end_flinch(i)
			continue
		_flinch_t[i] -= delta
		var k := clampf(_flinch_t[i] / Tuning.flinch_time, 0.0, 1.0)
		# Out fast, back slower: a kick along the bolt, then settle.
		var amt := Tuning.flinch_distance * sin(k * PI * 0.5) if k > 0.6 else Tuning.flinch_distance * k / 0.6
		(e as Enemy).model.position = _flinch_dir[i] * amt
		if _flinch_t[i] <= 0.0:
			_end_flinch(i)
	for i in FALL_SLOTS:
		var e: Variant = _fall_e[i]
		if e == null:
			continue
		if not is_instance_valid(e) or (e as Enemy).state != Enemy.State.DYING:
			_fall_e[i] = null
			continue
		var step := minf(_fall_left[i], delta * 3.0)
		(e as Enemy).global_position += _fall_dir[i] * step
		_fall_left[i] -= step
		if _fall_left[i] <= 0.001:
			_fall_e[i] = null
	if hero and hero._model:
		if _recoil_t > 0.0:
			_recoil_t -= delta
			var k := clampf(_recoil_t / Tuning.recoil_time, 0.0, 1.0)
			hero._model.position = -_recoil_dir * Tuning.recoil_distance * k
			if _recoil_t <= 0.0:
				hero._model.position = Vector3.ZERO

## The switch: turning the feel off clears everything it shows now (old and new can be compared at once).
func set_enabled(enabled: bool) -> void:
	Tuning.combat_feel = enabled
	if enabled:
		return
	for i in WISP_POOL:
		if _wisp_t[i] >= 0.0:
			_wisp_t[i] = -1.0
			_wisps[i].visible = false
	for t in _wisp_tails:
		t.visible = false
	for li in _wisp_lights.size():
		_wisp_light_of[li] = -1
		_wisp_lights[li].visible = false
	for i in FLASH_POOL:
		_flash_t[i] = 0.0
		_flashes[i].visible = false
	for i in FLASH_LIGHT_POOL:
		_flash_light_t[i] = 0.0
		_flash_lights[i].visible = false
	for i in _splashes.size():
		_splash_t[i] = 0.0
		_splashes[i].visible = false
	for i in FLINCH_SLOTS:
		if _flinch_e[i] != null:
			_end_flinch(i)
	for i in FALL_SLOTS:
		_fall_e[i] = null
	for i in TRAIL_POOL:
		if _trail_fade[i] > 0.0:
			_trail_fade[i] = 0.0
			_trails[i].visible = false
			_trail_free.append(i)
	_recoil_t = 0.0
	if hero and hero._model:
		hero._model.position = Vector3.ZERO
	pulse_t = 0.0
