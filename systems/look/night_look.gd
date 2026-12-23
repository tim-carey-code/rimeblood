class_name NightLook
extends Node3D
## M2, the look test (GAME_PLAN.md §9, ART_DIRECTION.md): the night every frame of the square is made of. One node,
## every value from Tuning, applied again whenever the Whiteout toggles.
##   - the three-tone rule: cold blue-teal for most of the frame (ambient, the moon, the fog, the grade), warm only
##     where the fire is, red only for blood and the wound on the horizon
##   - volumetric fog, lit by the moon and glowing round the fire; falling snow in three layers (fine, big, and a
##     few out-of-focus flakes just in front of the lens), each flake its own size, shape and flutter, pushed by
##     gusts and streaked by its motion; blowing snow and a low mist over the ground (three soft sheets round the
##     hero); fog and snow thin within 6 m of the hero (a fog-clearing volume that follows him, and the shaders).
##     None of the weather falls under a roof (the Barrows, the Gnawing Hall, the cellars).
##   - post: tonemap, bloom (only emissive things pass the threshold), contrast and saturation, a colour grade
##     (a 3D lookup table: shadows and mid-tones pushed cold, warm and red hues kept), a vignette, SSAO
##   - readability (§9): a small warm light and a cold rim light on the hero; enemies' cyan eyes and cold rim are
##     their material (Crowd); outlines within 12 m in the Whiteout; item labels on the screen; beams without fog
##   - footprints: the hero's boot prints in the snow, fading (faster in the Whiteout)
##   - the Whiteout toggle (F10, Options): heavier, faster snow, denser and paler fog (sight -40%), a dimmer moon,
##     enemy outlines within 12 m. Visuals and readability only; its rules are M4.
##   - the sky (Tuning.look_sky, owner 2026-12-03, look B): while it snows ("overcast", the default) there is no moon.
##     The Moon node is then the cloud deck's soft top light (nearly overhead, faint shadows, no fog scatter), the
##     ambient is greyer and stronger, and a faint cold light radius round the hero lights the world. "clear" is
##     the moonlit night above, with no snow falling.

const SNOW_SHADER := preload("res://systems/look/snow_flake.gdshader")
const DRIFT_SHADER := preload("res://systems/look/snow_drift.gdshader")
## The blowing snow's sheets: height over the ground (m) per sheet, lowest first.
const DRIFT_HEIGHTS := [0.08, 0.35, 0.8]
const OUTLINE_SHADER := preload("res://systems/look/outline.gdshader")
const VIGNETTE_SHADER := preload("res://systems/look/vignette.gdshader")
const LUT_SIZE := 17
## The hero's two lights reach only the hero (his model and gear are put on this render layer too), so they rim
## and warm him without lighting the snow round him.
const HERO_LAYER := 1 << 10

var world: GameWorld
var env: Environment
var moon: DirectionalLight3D
var fire_light: OmniLight3D
var hero_warm: OmniLight3D
var hero_rim: OmniLight3D
var hero_radius: OmniLight3D         ## the light radius round the hero (lights the world, not only him)
var fog_clear: FogVolume
var fog_clear_material: FogMaterial
var snow_fine: GPUParticles3D
var snow_big: GPUParticles3D
var snow_near: GPUParticles3D        ## big, out-of-focus flakes just in front of the camera
var snow_material: ShaderMaterial
var snow_near_material: ShaderMaterial
var drift_sheets: Array[MeshInstance3D] = []   ## blowing snow and ground mist
var drift_materials: Array[ShaderMaterial] = []
var weather_on := true               ## false under a roof (tests)
var vignette: ColorRect
var labels: LabelOverlay
var lut: ImageTexture3D
var outline_material: ShaderMaterial
var outline_tell_material: ShaderMaterial
var outlined := 0                    ## enemies drawn with an outline now (tests)
var ambience: Node
var footprints: Footprints
var backdrop: Array[ShaderMaterial] = []   ## the glacier and the valley mist: dimmed in the Whiteout
var _backdrop_base := {}                   ## material -> its normal values
var _outline_t := 0.0
var _time := 0.0
var _snow_procs: Array[ParticleProcessMaterial] = []
var _flake_sizes := {}

func setup(w: GameWorld) -> void:
	world = w
	env = w.env.environment if w.env else null
	moon = w.sun
	fire_light = w.get_node_or_null("Fire/FireLight") as OmniLight3D
	_make_hero_lights()
	put_hero_on_layer()
	w.player.state.changed.connect(func() -> void: put_hero_on_layer.call_deferred())
	_make_fog_clear()
	_make_snow()
	_make_post()
	_make_outline_materials()
	if w.ground:
		labels = LabelOverlay.new()
		labels.name = "Labels"
		labels.ground = w.ground
		labels.camera = w.rig.camera
		var layer := CanvasLayer.new()
		layer.name = "LabelLayer"
		layer.layer = 4
		add_child(layer)
		layer.add_child(labels)
		w.rig.camera.cull_mask &= ~GroundItems.SCREEN_LABEL_LAYER
	footprints = Footprints.new()
	footprints.name = "Footprints"
	add_child(footprints)
	w.player.foot_planted.connect(func(foot: String, at: Vector3, dir: Vector3) -> void: footprints.plant(w.player, foot, at, dir))
	ambience = Ambience.new()
	ambience.name = "Ambience"
	add_child(ambience)
	ambience.setup(fire_light)
	var dressing := w.get_node_or_null("Dressing")
	if dressing and dressing.has_method("backdrop_materials"):
		for m: ShaderMaterial in dressing.call("backdrop_materials"):
			add_backdrop(m)
	apply()

## A backdrop material (fog-free, so the Whiteout has to dim it by hand); its current values are its night values.
func add_backdrop(m: ShaderMaterial) -> void:
	backdrop.append(m)
	var keep := {}
	for p in ["brightness", "wound_glow", "opacity", "red_glow"]:
		var v: Variant = m.get_shader_parameter(p)
		if v != null:
			keep[p] = v
	_backdrop_base[m] = keep

## The hero's model and gear join HERO_LAYER (they stay on layer 1 for everything else).
func put_hero_on_layer() -> void:
	for n in world.player.find_children("*", "VisualInstance3D", true, false):
		(n as VisualInstance3D).layers |= HERO_LAYER

# --- Building ---------------------------------------------------------------------------------------

func _make_hero_lights() -> void:
	hero_warm = OmniLight3D.new()
	hero_warm.name = "HeroWarm"
	hero_warm.light_color = Color(1.0, 0.62, 0.32)
	hero_warm.light_cull_mask = HERO_LAYER
	hero_warm.shadow_enabled = false
	hero_warm.light_volumetric_fog_energy = 0.0
	hero_warm.top_level = true
	add_child(hero_warm)
	hero_rim = OmniLight3D.new()
	hero_rim.name = "HeroRim"
	hero_rim.light_cull_mask = HERO_LAYER
	hero_rim.shadow_enabled = false
	hero_rim.light_volumetric_fog_energy = 0.0
	hero_rim.light_specular = 1.0
	hero_rim.top_level = true
	add_child(hero_rim)
	hero_radius = OmniLight3D.new()
	hero_radius.name = "HeroRadius"
	hero_radius.shadow_enabled = false
	hero_radius.light_volumetric_fog_energy = 0.0
	hero_radius.light_specular = 0.0
	hero_radius.omni_attenuation = 1.4    # bright under him, gone by the edge: a pool, not a lamp
	hero_radius.top_level = true
	add_child(hero_radius)

func _make_fog_clear() -> void:
	fog_clear = FogVolume.new()
	fog_clear.name = "FogClear"
	fog_clear.shape = RenderingServer.FOG_VOLUME_SHAPE_CYLINDER
	fog_clear_material = FogMaterial.new()
	fog_clear_material.edge_fade = 0.35
	fog_clear.material = fog_clear_material
	fog_clear.top_level = true
	add_child(fog_clear)

func _make_snow() -> void:
	snow_material = ShaderMaterial.new()
	snow_material.shader = SNOW_SHADER
	snow_fine = _snow_layer("SnowFine", 7000, 0.055, 7.0)
	snow_big = _snow_layer("SnowBig", 1600, 0.085, 7.0)
	snow_material.set_shader_parameter("lifetime", 7.0)
	snow_material.set_shader_parameter("near", 0.0)
	# The near layer: a few big flakes drifting just in front of the lens, out of focus (depth: the eye reads the
	# fine snow as far away against them).
	snow_near_material = ShaderMaterial.new()
	snow_near_material.shader = SNOW_SHADER
	snow_near_material.set_shader_parameter("near", 1.0)
	snow_near_material.set_shader_parameter("size_spread", 0.6)
	snow_near_material.set_shader_parameter("lifetime", 3.0)
	snow_near = _snow_layer("SnowNear", 90, 0.13, 3.0, snow_near_material)
	var pm: ParticleProcessMaterial = snow_near.process_material
	pm.emission_box_extents = Vector3(6.0, 3.5, 2.0)
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.2
	world.rig.remove_child(snow_near)
	world.rig.camera.add_child(snow_near)
	snow_near.position = Vector3(0, 1.5, -6.5)
	snow_near.visibility_aabb = AABB(Vector3(-8, -8, -6), Vector3(16, 14, 12))
	_make_drift()

## Blowing snow and a low mist: three flat sheets over the ground round the hero (systems/look/snow_drift.gdshader),
## sharing one small tiling noise.
func _make_drift() -> void:
	var tex := make_drift_noise(128)
	var plane := PlaneMesh.new()
	plane.size = Vector2(72, 72)
	for i in DRIFT_HEIGHTS.size():
		var m := ShaderMaterial.new()
		m.shader = DRIFT_SHADER
		m.set_shader_parameter("noise", tex)
		m.set_shader_parameter("layer", float(i) / float(DRIFT_HEIGHTS.size() - 1))
		var mi := MeshInstance3D.new()
		mi.name = "Drift%d" % i
		mi.mesh = plane
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.top_level = true
		mi.custom_aabb = AABB(Vector3(-36, -1, -36), Vector3(72, 2, 72))
		add_child(mi)
		drift_sheets.append(mi)
		drift_materials.append(m)

## A small tiling noise (value noise in three octaves, each lattice a whole fraction of the image so it wraps with no
## seam; a NoiseTexture2D's blended seam showed as a hard line in the blowing snow). Grey in R, with mipmaps.
static func make_drift_noise(size: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261203
	var octaves := [[8, 0.55], [16, 0.3], [32, 0.15]]       # [lattice cells across, weight]
	var lattices: Array[PackedFloat32Array] = []
	for o: Array in octaves:
		var n: int = o[0]
		var lat := PackedFloat32Array()
		lat.resize(n * n)
		for i in n * n:
			lat[i] = rng.randf()
		lattices.append(lat)
	var img := Image.create(size, size, false, Image.FORMAT_L8)
	for y in size:
		for x in size:
			var v := 0.0
			for k in octaves.size():
				var n: int = octaves[k][0]
				var lat := lattices[k]
				var fx := float(x) / size * n
				var fy := float(y) / size * n
				var ix := int(fx)
				var iy := int(fy)
				var tx := fx - ix
				var ty := fy - iy
				tx = tx * tx * (3.0 - 2.0 * tx)
				ty = ty * ty * (3.0 - 2.0 * ty)
				var x1 := (ix + 1) % n
				var y1 := (iy + 1) % n
				var a := lerpf(lat[iy * n + ix], lat[iy * n + x1], tx)
				var b := lerpf(lat[y1 * n + ix], lat[y1 * n + x1], tx)
				v += lerpf(a, b, ty) * float(octaves[k][1])
			img.set_pixel(x, y, Color(v, v, v))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _snow_layer(name: String, amount: int, size: float, life: float, material: ShaderMaterial = null) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = name
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.fixed_fps = 0
	p.local_coords = false
	p.position = Vector3(0, 13, 0)
	p.visibility_aabb = AABB(Vector3(-32, -20, -32), Vector3(64, 26, 64))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(30, 0.5, 30)
	pm.direction = Vector3(0.25, -1, 0.1)
	pm.spread = 10.0
	pm.initial_velocity_min = 1.4
	pm.initial_velocity_max = 2.4
	pm.gravity = Vector3(0, -0.6, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.5
	pm.turbulence_noise_scale = 6.0
	# A light touch: at Godot's default influence the turbulence herds flakes into lines of dots along its flow. The
	# shader's gusts and flutter give the motion instead.
	pm.turbulence_influence_min = 0.01
	pm.turbulence_influence_max = 0.03
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	p.process_material = pm
	_snow_procs.append(pm)
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = material if material else snow_material
	p.draw_pass_1 = q
	_flake_sizes[q] = size
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.rig.add_child(p)
	return p

func _make_post() -> void:
	lut = make_lut(Tuning.look_grade)
	var layer := CanvasLayer.new()
	layer.name = "VignetteLayer"
	layer.layer = 3
	add_child(layer)
	vignette = ColorRect.new()
	vignette.name = "Vignette"
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = VIGNETTE_SHADER
	vignette.material = m
	layer.add_child(vignette)

func _make_outline_materials() -> void:
	outline_material = ShaderMaterial.new()
	outline_material.shader = OUTLINE_SHADER
	outline_tell_material = ShaderMaterial.new()
	outline_tell_material.shader = OUTLINE_SHADER

## The colour grade as a 3D lookup table (17^3): shadows lifted towards teal, cold and neutral hues pulled towards
## the night's blue-teal, warm hues (fire) and reds (blood, the wound) left alone. `amount` 0 = identity.
static func make_lut(amount: float) -> ImageTexture3D:
	var n := LUT_SIZE
	var slices: Array[Image] = []
	for bi in n:
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for gi in n:
			for ri in n:
				var c := Color(ri / float(n - 1), gi / float(n - 1), bi / float(n - 1))
				img.set_pixel(ri, gi, grade(c, amount))
		slices.append(img)
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGBA8, n, n, n, false, slices)
	return t

## One colour through the grade (also what the tests check: red and orange stay, grey goes cold).
static func grade(c: Color, amount: float) -> Color:
	var luma := 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
	var warm := clampf((c.r - maxf(c.g * 0.55, c.b)) * 3.0, 0.0, 1.0)       # orange, red, yellow-orange
	var cold := Color(luma * 0.78, luma * 0.95, luma * 1.18)
	var k := amount * (1.0 - warm) * (0.42 - 0.22 * luma)
	var out := Color(lerpf(c.r, cold.r, k), lerpf(c.g, cold.g, k), lerpf(c.b, cold.b, k))
	var lift := amount * pow(1.0 - luma, 3.0) * 0.025
	out.g += lift * 0.6
	out.b += lift
	return Color(clampf(out.r, 0, 1), clampf(out.g, 0, 1), clampf(out.b, 0, 1))

# --- Applying Tuning (and the Whiteout) ----------------------------------------------------------

func fog_density() -> float:
	return Tuning.look_fog_density / (Tuning.whiteout_sight if Tuning.whiteout else 1.0)

## How far you can see: the distance at which the fog takes 95% of what is behind it (3 / density).
func sight_distance() -> float:
	return 3.0 / fog_density()

func set_whiteout(on: bool) -> void:
	Tuning.whiteout = on
	apply()
	if world.menu:
		world.menu.sync_switches()
	if not on:
		clear_outlines()
	else:
		_outline_t = 0.0

func whiteout() -> bool:
	return Tuning.whiteout

## Whether it is an overcast, snowing night (no moon) or PR 41's clear moonlit one (Tuning.look_sky).
func overcast() -> bool:
	return Tuning.look_sky != "clear"

func apply() -> void:
	var wo := Tuning.whiteout
	var cloud := overcast()
	if env:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.043, 0.059, 0.09)                 # night #0b0f17
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Tuning.overcast_ambient if cloud else Tuning.look_ambient
		env.ambient_light_energy = (Tuning.overcast_ambient_energy if cloud else Tuning.look_ambient_energy) * (1.25 if wo else 1.0)
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.tonemap_exposure = Tuning.look_exposure
		env.glow_enabled = true
		env.glow_intensity = Tuning.look_glow
		env.glow_strength = 1.0
		env.glow_bloom = 0.02
		env.glow_hdr_threshold = Tuning.look_glow_threshold
		env.glow_hdr_scale = 2.0
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
		for i in 7:
			env.set_glow_level(i, [0.0, 0.6, 1.0, 0.8, 0.5, 0.25, 0.0][i])
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = fog_density()
		env.volumetric_fog_albedo = Tuning.whiteout_fog_albedo if wo else (Tuning.overcast_fog_albedo if cloud else Tuning.look_fog_albedo)
		env.volumetric_fog_emission = Tuning.whiteout_fog_emission if wo else Tuning.look_fog_emission
		env.volumetric_fog_emission_energy = 1.0
		env.volumetric_fog_length = 64.0
		env.volumetric_fog_anisotropy = 0.35
		env.volumetric_fog_ambient_inject = 0.6 if wo else (Tuning.overcast_fog_inject if cloud else 0.25)
		env.volumetric_fog_sky_affect = 0.0
		env.volumetric_fog_temporal_reprojection_enabled = true
		env.adjustment_enabled = true
		env.adjustment_brightness = 1.0
		env.adjustment_contrast = Tuning.look_contrast
		env.adjustment_saturation = Tuning.look_saturation
		env.adjustment_color_correction = lut
		env.ssao_enabled = true
		env.ssao_radius = 1.4
		env.ssao_intensity = 1.6
		env.ssao_power = 1.4
		env.fog_enabled = false
	if moon:
		if not moon.has_meta("clear_rotation"):
			moon.set_meta("clear_rotation", moon.rotation_degrees)
		if cloud:
			# No moon behind the snow cloud: a soft top light from the cloud deck, its shadows faint and under things.
			var r: Vector3 = moon.get_meta("clear_rotation")
			moon.rotation_degrees = Vector3(Tuning.overcast_light_pitch, r.y, 0.0)
			moon.light_color = Tuning.overcast_light_color
			moon.light_energy = Tuning.overcast_whiteout_light if wo else Tuning.overcast_light_energy
			moon.light_volumetric_fog_energy = 0.0
			moon.shadow_opacity = Tuning.overcast_shadow_opacity
		else:
			moon.rotation_degrees = moon.get_meta("clear_rotation")
			moon.light_color = Tuning.look_moon_color
			moon.light_energy = Tuning.whiteout_moon if wo else Tuning.look_moon_energy
			moon.light_volumetric_fog_energy = Tuning.look_moon_fog
			moon.shadow_opacity = 1.0
		moon.shadow_enabled = true
		moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		moon.directional_shadow_max_distance = 70.0
		fit_moon_shadow.call_deferred()        # perf: fitted to the view again (keeps the 7/14/35 m splits)
		moon.shadow_blur = Tuning.overcast_shadow_blur if cloud else 1.5
	if fire_light:
		fire_light.light_color = Color(1.0, 0.54, 0.16)                   # fire #ff8a2a
		fire_light.omni_range = Tuning.look_fire_range
		fire_light.light_volumetric_fog_energy = Tuning.look_fire_fog
		fire_light.shadow_enabled = true
		fire_light.omni_attenuation = Tuning.look_fire_attenuation
		fire_light.light_size = Tuning.look_fire_size
	hero_warm.light_energy = Tuning.hero_warm_energy
	hero_warm.omni_range = Tuning.hero_warm_range
	hero_rim.light_color = Tuning.hero_rim_color
	hero_rim.light_energy = Tuning.hero_rim_energy
	hero_rim.omni_range = Tuning.hero_rim_range
	hero_radius.light_color = Tuning.hero_radius_color
	hero_radius.light_energy = Tuning.hero_radius_energy
	hero_radius.omni_range = Tuning.hero_radius_range
	hero_radius.visible = Tuning.hero_radius_energy > 0.0
	var r := Tuning.look_clear_radius
	fog_clear.size = Vector3(r * 2.0, 40.0, r * 2.0)
	var share := Tuning.whiteout_clear_share if wo else Tuning.look_clear_share
	fog_clear_material.density = -fog_density() * share
	snow_material.set_shader_parameter("clear_radius", r)
	snow_material.set_shader_parameter("clear_share", share)
	snow_material.set_shader_parameter("color", Color(0.9, 0.94, 1.0, 0.95 if wo else 0.8))
	snow_near_material.set_shader_parameter("color", Color(0.86, 0.91, 1.0, 0.9 if wo else 0.75))
	var ratio := Tuning.whiteout_snow_ratio if wo else (Tuning.look_snow_ratio if cloud else 0.0)   # a clear night: no snow
	var speed := Tuning.whiteout_snow_speed if wo else 1.0
	for p in [snow_fine, snow_big, snow_near]:
		(p as GPUParticles3D).amount_ratio = ratio
		(p as GPUParticles3D).speed_scale = speed
	var dir := Vector3(1.2, -1, 0.5) if wo else Vector3(0.25, -1, 0.1)
	for pm in _snow_procs:
		pm.direction = dir
		pm.turbulence_noise_strength = 1.4 if wo else 0.5
	# The flakes' streaks follow their mean motion; the gusts blow harder in the storm.
	var mean := dir.normalized() * 2.4 * speed
	var gust := Tuning.whiteout_snow_gust if wo else Tuning.look_snow_gust
	for m: ShaderMaterial in [snow_material, snow_near_material]:
		m.set_shader_parameter("wind", mean)
		m.set_shader_parameter("gust", gust)
	var wind2 := Vector2(dir.x, dir.z).normalized()
	for i in drift_materials.size():
		var m := drift_materials[i]
		m.set_shader_parameter("wind_dir", wind2)
		m.set_shader_parameter("wind_speed", (Tuning.whiteout_drift_speed if wo else Tuning.look_drift_speed))
		m.set_shader_parameter("streaks", Tuning.whiteout_drift_streaks if wo else Tuning.look_drift_streaks)
		m.set_shader_parameter("mist", Tuning.whiteout_drift_mist if wo else Tuning.look_drift_mist)
		m.set_shader_parameter("color", Tuning.whiteout_fog_albedo.lerp(Color(0.86, 0.9, 0.97), 0.5) if wo else Color(0.74, 0.8, 0.9))
	for q: QuadMesh in _flake_sizes:
		var s: float = _flake_sizes[q] * (Tuning.whiteout_flake_size if wo else 1.0)
		q.size = Vector2(s, s)
	for m in backdrop:
		var base: Dictionary = _backdrop_base[m]
		for p: String in base:
			var v: float = base[p]
			if p == "opacity":
				m.set_shader_parameter(p, minf(1.0, v + (0.5 if wo else 0.0)))
			else:
				m.set_shader_parameter(p, v * (Tuning.whiteout_backdrop if wo else (Tuning.overcast_backdrop if cloud else 1.0)))
	(vignette.material as ShaderMaterial).set_shader_parameter("strength", Tuning.look_vignette)
	var oc := Tuning.outline_color
	outline_material.set_shader_parameter("color", oc)
	outline_material.set_shader_parameter("width", Tuning.outline_width)
	outline_tell_material.set_shader_parameter("color", Tuning.outline_tell_color)
	outline_tell_material.set_shader_parameter("width", Tuning.outline_width * 1.6)
	if ambience:
		ambience.set_whiteout(wo)

# --- Per frame ----------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	var hero := world.player
	if hero == null:
		return
	var at := hero.global_position
	var fwd := world.rig.ground_forward()
	hero_warm.global_position = at - fwd * 1.3 + Vector3(0, 2.1, 0)
	hero_rim.global_position = at + fwd * 1.5 + Vector3(0, 2.3, 0)
	hero_radius.global_position = at + Vector3(0, 3.2, 0)
	fog_clear.global_position = Vector3(at.x, at.y + 4.0, at.z)
	snow_material.set_shader_parameter("hero_pos", at)
	snow_near_material.set_shader_parameter("hero_pos", at)
	_update_weather(at)
	footprints.update(hero, delta)
	if fire_light:
		var f := 0.86 + 0.08 * sin(_time * 9.1) + 0.05 * sin(_time * 23.7 + 1.3) + 0.04 * sin(_time * 4.3)
		fire_light.light_energy = Tuning.look_fire_energy * f
	_outline_t -= delta
	if _outline_t <= 0.0:
		_outline_t = 0.1
		update_outlines()
	fit_moon_shadow()

## The weather (falling snow, blowing snow, the low mist) follows the hero outdoors and stops under a roof.
func _update_weather(at: Vector3) -> void:
	var zone: Variant = world.get("current")
	var outdoors: bool = zone == null or not (zone.is_below() or zone.is_cellar())
	if outdoors != weather_on:
		weather_on = outdoors
		for p in [snow_fine, snow_big, snow_near]:
			(p as GPUParticles3D).visible = outdoors
			(p as GPUParticles3D).emitting = outdoors
		for mi in drift_sheets:
			mi.visible = outdoors
	for i in drift_sheets.size():
		var mi := drift_sheets[i]
		if outdoors:
			# Snapped to whole metres so the sheet's own grid never swims; the pattern is in world space anyway.
			mi.global_position = Vector3(roundf(at.x), at.y + DRIFT_HEIGHTS[i], roundf(at.z))
			drift_materials[i].set_shader_parameter("hero_pos", at)

# --- Perf: the moon's shadow fitted to the view (perf/world-frames, docs/PERF_RESULTS.md) -----------------------

## M4a's moon: four splits over 70 m at Godot's default fractions (0.1, 0.2, 0.5), so splits end at 7, 14 and 35 m.
## The fixed camera sees the ground only to about 23 m (31 m zoomed out), so the last split drew pines and sleeping
## packs nobody could see. Fitted, the shadow reaches a little past the farthest visible floor and the first three
## splits keep their 7, 14 and 35 m, so every shadow on screen is drawn from the same maps as before. A zone that can
## be seen far below (Saltwick's valley, Drift Road's sea ice) puts that surface in the "shadow_floor" group; past
## the horizon, or with Tuning.moon_shadow_fit off, the moon keeps its full 70 m.
const MOON_SHADOW_MAX := 70.0
const MOON_SPLITS := [7.0, 14.0, 35.0]
const MOON_FADE_START := 0.8           ## Godot's default (the fade from 56 to 70 m, all of it off screen)
var moon_shadow_depth := 0.0           ## the farthest visible floor (m along the view; tests)

func fit_moon_shadow() -> void:
	if moon == null or world.rig == null or world.rig.camera == null:
		return
	var reach := MOON_SHADOW_MAX
	var fade := MOON_FADE_START
	if Tuning.moon_shadow_fit:
		var depth := visible_depth()
		moon_shadow_depth = depth
		if depth < MOON_SHADOW_MAX - 6.0:
			reach = clampf(ceilf((depth + 4.0) / 2.0) * 2.0, MOON_SPLITS[2] + 1.0, MOON_SHADOW_MAX)
			fade = clampf((depth + 1.0) / reach, MOON_FADE_START, 0.99)
	if not is_equal_approx(moon.directional_shadow_max_distance, reach) or not is_equal_approx(moon.directional_shadow_split_3, MOON_SPLITS[2] / reach):
		moon.directional_shadow_max_distance = reach
		moon.directional_shadow_split_1 = MOON_SPLITS[0] / reach
		moon.directional_shadow_split_2 = MOON_SPLITS[1] / reach
		moon.directional_shadow_split_3 = MOON_SPLITS[2] / reach
	if absf(moon.directional_shadow_fade_start - fade) > 0.005:
		moon.directional_shadow_fade_start = fade

## How far along the view the farthest visible floor is: the screen's corner rays down to the lowest surface that
## can be on screen (1 m under the hero, or a "shadow_floor" node). A ray that never comes down: the full 70 m.
func visible_depth() -> float:
	var cam: Camera3D = world.rig.camera
	var floor_y := world.player.global_position.y - 1.0
	for n in get_tree().get_nodes_in_group("shadow_floor"):
		if n is Node3D and (n as Node3D).is_visible_in_tree():
			floor_y = minf(floor_y, (n as Node3D).global_position.y - 0.5)
	var size := cam.get_viewport().get_visible_rect().size
	var fwd := -cam.global_transform.basis.z
	var depth := 0.0
	for c: Vector2 in [Vector2.ZERO, Vector2(size.x, 0.0), Vector2(0.0, size.y), size]:
		var o := cam.project_ray_origin(c)
		var d := cam.project_ray_normal(c)
		if d.y > -0.02:
			return MOON_SHADOW_MAX
		var hit := o + d * ((floor_y - o.y) / d.y)
		depth = maxf(depth, (hit - cam.global_position).dot(fwd))
	return depth

## The Whiteout's outlines (§8, §9): every hostile within 12 m of the hero gets one (cyan while it winds up a blow),
## everything beyond, and everything when the Whiteout is off, has none.
func update_outlines() -> void:
	var crowd := world.crowd
	if crowd == null:
		return
	if not Tuning.whiteout:
		if outlined > 0:
			clear_outlines()
		return
	var at := world.player.global_position
	var r2 := Tuning.whiteout_outline_range * Tuning.whiteout_outline_range
	var n := 0
	for e in crowd.enemies:
		if not is_instance_valid(e) or e.mesh == null:
			continue
		var d := e.global_position - at
		d.y = 0.0
		if e.alive and d.length_squared() <= r2:
			e.mesh.material_overlay = outline_tell_material if e.state == Enemy.State.WINDUP else outline_material
			n += 1
		elif e.mesh.material_overlay != null:
			e.mesh.material_overlay = null
	outlined = n

func clear_outlines() -> void:
	var crowd := world.crowd
	if crowd:
		for list: Array in [crowd.enemies, crowd.dying]:
			for e: Enemy in list:
				if e.mesh:
					e.mesh.material_overlay = null
	outlined = 0

## Whether an enemy has its Whiteout outline now (tests).
static func has_outline(e: Enemy) -> bool:
	return e.mesh != null and e.mesh.material_overlay != null
