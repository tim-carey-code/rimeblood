class_name Feedback
extends Node3D
## Hit feedback (plan §9): floating damage numbers (a toggle), blood decals that fade after 30 s, hit-stop
## (40–60 ms, at most 4 a second, once per cast, only on hits of 25%+ of the target's life or elite
## kills), ground rings for tells, and pooled blood bursts. Everything is pooled; nothing allocates per hit.

const NUMBER_POOL := 40
const DECAL_POOL := 28
const RING_POOL := 8
const BURST_POOL := 8
const NUMBER_TIME := 0.7
const STEAM_POOL := 10
const BLOOD := Color(0.557, 0.059, 0.078)        ## #8e0f14 (plan §9)
const BLOOD_FRESH := Color(0.86, 0.06, 0.07)     ## a fresh hit, brighter (the night look)

var night := false                  ## M2 night look: fresh blood is brighter, glows faintly and steams
var numbers_shown := 0
var decals_placed := 0
var hit_stops := 0
var steams := 0
var _numbers: Array[Label3D] = []
var _number_t: Array[float] = []
var _number_v: Array[Vector3] = []
var _next_number := 0
var _decals: Array[Decal] = []
var _decal_t: Array[float] = []
var _next_decal := 0
var _rings: Array[MeshInstance3D] = []
var _ring_t: Array[float] = []
var _ring_life: Array[float] = []
var _ring_follow: Array = []
var _next_ring := 0
var _bursts: Array[GPUParticles3D] = []
var _next_burst := 0
var _stop_times: Array[float] = []
var _stop_casts := {}
var _stopped := false
var _steam: Array[GPUParticles3D] = []
var _steam_t: Array[float] = []
var _next_steam := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in NUMBER_POOL:
		var l := Label3D.new()
		l.layers = GameWorld.SIGN_LAYER   # hidden while the menu is open
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.fixed_size = true
		l.pixel_size = 0.0011
		l.font_size = 30
		l.outline_size = 8
		l.outline_modulate = Color(0, 0, 0, 0.9)
		l.top_level = true
		l.visible = false
		l.render_priority = 10
		add_child(l)
		_numbers.append(l)
		_number_t.append(0.0)
		_number_v.append(Vector3.ZERO)
	var tex := _blob_texture()
	for i in DECAL_POOL:
		var d := Decal.new()
		d.size = Vector3(1.6, 1.0, 1.6)
		d.texture_albedo = tex
		d.modulate = Color(0.56, 0.06, 0.08)          # blood #8e0f14 (plan §9 palette)
		d.top_level = true
		d.visible = false
		d.cull_mask = 1
		add_child(d)
		_decals.append(d)
		_decal_t.append(0.0)
	for i in RING_POOL:
		var r := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.9
		tm.outer_radius = 1.0
		tm.rings = 32
		tm.ring_segments = 4
		r.mesh = tm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.95, 0.7)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		r.material_override = m
		r.top_level = true
		r.visible = false
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(r)
		_rings.append(r)
		_ring_t.append(0.0)
		_ring_life.append(1.0)
		_ring_follow.append(null)
	var burst_scene: PackedScene = preload("res://scenes/fx/burst.tscn")
	for i in BURST_POOL:
		var p: GPUParticles3D = burst_scene.instantiate()
		p.top_level = true
		p.emitting = false
		add_child(p)
		_bursts.append(p)
	if night:
		for i in STEAM_POOL:
			var s := make_steam()
			add_child(s)
			_steam.append(s)
			_steam_t.append(0.0)
		var glow := _blob_emission_texture()
		for d in _decals:
			d.texture_emission = glow

## The blood blob as an emission mask (black outside the blob: a decal's glow is not cut by the albedo's alpha).
static func _blob_emission_texture() -> ImageTexture:
	var img := _blob_texture().get_image()
	for y in img.get_height():
		for x in img.get_width():
			var a := img.get_pixel(x, y).a
			img.set_pixel(x, y, Color(a, a, a, 1.0))
	return ImageTexture.create_from_image(img)

## A puff of steam rising off fresh blood in the cold (pooled; the night look).
static func make_steam() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Steam"
	p.top_level = true
	p.emitting = false
	p.amount = 12
	p.lifetime = 1.6
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.35
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.7
	pm.gravity = Vector3(0.15, 0.25, 0.0)
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.4))
	curve.add_point(Vector2(1.0, 1.6))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	var g := Gradient.new()
	g.set_color(0, Color(0.85, 0.88, 0.95, 0.0))
	g.set_color(1, Color(0.85, 0.88, 0.95, 0.0))
	g.add_point(0.2, Color(0.85, 0.88, 0.95, 0.22))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _soft_texture()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	p.draw_pass_1 = q
	return p

## A soft round sprite (made in code).
static func _soft_texture() -> ImageTexture:
	var n := 32
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x - n * 0.5 + 0.5, y - n * 0.5 + 0.5).length() / (n * 0.5)
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) ** 1.5))
	return ImageTexture.create_from_image(img)

## Steam off fresh blood at `at` for Tuning.blood_steam_time (night look only).
func steam(at: Vector3) -> void:
	if _steam.is_empty():
		return
	var i := _next_steam
	_next_steam = (_next_steam + 1) % _steam.size()
	var s := _steam[i]
	s.global_position = at + Vector3(0, 0.1, 0)
	s.restart()
	s.emitting = true
	_steam_t[i] = Tuning.blood_steam_time
	steams += 1

func steaming() -> int:
	var n := 0
	for t in _steam_t:
		if t > 0.0:
			n += 1
	return n

## A blood decal's colour by age at night: bright and faintly glowing when fresh, the palette's blood after.
static func fresh_blood(d: Decal, age: float) -> void:
	var k := clampf(age / maxf(Tuning.blood_fresh_time, 0.01), 0.0, 1.0)
	d.modulate = BLOOD_FRESH.lerp(BLOOD, k)
	d.emission_energy = Tuning.blood_fresh_glow * (1.0 - k)

## A soft round blob for the blood decals (made in code; no texture file needed).
static func _blob_texture() -> ImageTexture:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var lobes: Array[Vector3] = []
	for i in 7:
		lobes.append(Vector3(rng.randf_range(0.3, 0.7) * n, rng.randf_range(0.3, 0.7) * n, rng.randf_range(0.12, 0.26) * n))
	for y in n:
		for x in n:
			var a := 0.0
			for l in lobes:
				var d := Vector2(x - l.x, y - l.y).length() / l.z
				a = maxf(a, clampf(1.3 - d, 0.0, 1.0))
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)

func number(at: Vector3, amount: float, color := Color(1, 1, 1), text := "") -> void:
	if not Tuning.damage_numbers:
		return
	var l := _numbers[_next_number]
	_next_number = (_next_number + 1) % _numbers.size()
	l.text = text if text != "" else str(int(ceil(amount)))
	l.modulate = color
	l.global_position = at + Vector3(randf_range(-0.3, 0.3), 2.0, randf_range(-0.3, 0.3))
	l.visible = true
	var i := _numbers.find(l)
	_number_t[i] = NUMBER_TIME
	_number_v[i] = Vector3(0, 1.6, 0)
	numbers_shown += 1

func blood(at: Vector3, size := 1.6) -> void:
	var d := _decals[_next_decal]
	var i := _next_decal
	_next_decal = (_next_decal + 1) % _decals.size()
	d.global_position = Vector3(at.x, at.y + 0.3, at.z)
	d.rotation.y = randf() * TAU
	d.size = Vector3(size, 1.0, size)
	d.albedo_mix = 1.0
	d.visible = true
	_decal_t[i] = Tuning.blood_decal_life
	decals_placed += 1
	if night:
		fresh_blood(d, 0.0)
		steam(Vector3(at.x, at.y, at.z))

## Age in seconds of the blood decal `i` (tests).
func decal_age(i: int) -> float:
	return Tuning.blood_decal_life - _decal_t[i]

func decals() -> Array[Decal]:
	return _decals

## A ground ring: a tell ("dodge now" yellow-white, or cold pale blue) or the lock marker.
func ring(at: Vector3, radius: float, life: float, color: Color, follow: Node3D = null) -> void:
	var i := _next_ring
	_next_ring = (_next_ring + 1) % _rings.size()
	var r := _rings[i]
	r.global_position = at + Vector3(0, 0.05, 0)
	r.scale = Vector3(radius, 1.0, radius)
	(r.material_override as StandardMaterial3D).albedo_color = color
	r.visible = true
	_ring_t[i] = life
	_ring_life[i] = life
	_ring_follow[i] = follow

func burst(at: Vector3) -> void:
	var p := _bursts[_next_burst]
	_next_burst = (_next_burst + 1) % _bursts.size()
	p.global_position = at + Vector3(0, 0.6, 0)
	p.restart()
	p.emitting = true

## Hit-stop for a hit that deserves it. `cast_id` keeps it to once per cast.
func hit_stop(cast_id: int) -> bool:
	if not Tuning.hit_stop or _stopped:
		return false
	if cast_id >= 0 and _stop_casts.has(cast_id):
		return false
	var now := Time.get_ticks_msec() / 1000.0   # wall clock: hit-stop itself bends game time
	while not _stop_times.is_empty() and now - _stop_times[0] > 1.0:
		_stop_times.pop_front()
	if _stop_times.size() >= Tuning.hit_stop_max_per_s:
		return false
	_stop_times.append(now)
	if cast_id >= 0:
		_stop_casts[cast_id] = true
		if _stop_casts.size() > 64:
			_stop_casts.clear()
	hit_stops += 1
	_stopped = true
	Engine.time_scale = 0.05
	get_tree().create_timer(Tuning.hit_stop_ms / 1000.0, true, false, true).timeout.connect(_end_stop)
	return true

func _end_stop() -> void:
	_stopped = false
	Engine.time_scale = 1.0

func _exit_tree() -> void:
	if _stopped:
		Engine.time_scale = 1.0

func _process(delta: float) -> void:
	var real := minf(delta / maxf(Engine.time_scale, 0.001), 0.1) if _stopped else delta
	for i in _numbers.size():
		if _number_t[i] <= 0.0:
			continue
		_number_t[i] -= real
		var l := _numbers[i]
		l.global_position += _number_v[i] * real
		l.modulate.a = clampf(_number_t[i] / 0.3, 0.0, 1.0)
		if _number_t[i] <= 0.0:
			l.visible = false
	for i in _decals.size():
		if _decal_t[i] <= 0.0:
			continue
		_decal_t[i] -= delta
		_decals[i].albedo_mix = clampf(_decal_t[i] / 5.0, 0.0, 1.0)
		if night:
			fresh_blood(_decals[i], Tuning.blood_decal_life - _decal_t[i])
		if _decal_t[i] <= 0.0:
			_decals[i].visible = false
	for i in _steam.size():
		if _steam_t[i] <= 0.0:
			continue
		_steam_t[i] -= delta
		if _steam_t[i] <= 0.0:
			_steam[i].emitting = false
	for i in _rings.size():
		if _ring_t[i] <= 0.0:
			continue
		_ring_t[i] -= delta
		var f: Variant = _ring_follow[i]
		if f is Node3D and is_instance_valid(f):
			_rings[i].global_position = (f as Node3D).global_position + Vector3(0, 0.05, 0)
		var m := _rings[i].material_override as StandardMaterial3D
		m.albedo_color.a = 0.35 + 0.6 * clampf(1.0 - _ring_t[i] / _ring_life[i], 0.0, 1.0)
		if _ring_t[i] <= 0.0:
			_rings[i].visible = false
