extends "res://tools/tests/test_base.gd"
## The Leech Bolt feel pass: a wisp per hit and the Warmth pulse (with Warmth still granted at the hit), the
## bolt leaving the hand with its trail and light, the cast flash and recoil, the flinch and the kill fall, the
## pools holding under a long hold with The Last Wick's 3-way split, the F9 switch turning every new effect off
## (and the bolt back to M1a's speed), each action's sound slot under the Dummy driver, the sound slots
## preferring a file over the code-made stand-in, and balance unmoved. Writes only user://test_* files. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_feel.tscn

const SFX_DIR := "user://test_sfx"

var strip: Strip
var hero: Player
var feel: CombatFeel
var hollowed: EnemyDef = preload("res://data/enemies/hollowed.tres")

func _init() -> void:
	watchdog_s = 200.0

func spawn(at: Vector3, level := 1, aggro := false) -> Enemy:
	var map := strip.get_world_3d().navigation_map
	var p := strip.crowd.ground(NavigationServer3D.map_get_closest_point(map, at))
	return strip.crowd.spawn_enemy(hollowed, p, {"level": level, "aggro": aggro})

func place_hero(at: Vector3, face: Vector3) -> void:
	var map := strip.get_world_3d().navigation_map
	hero.global_position = strip.crowd.ground(NavigationServer3D.map_get_closest_point(map, at))
	hero.reset_physics_interpolation()
	hero.face_toward(face)
	hero.path = PackedVector3Array()
	strip.rig.snap()

func key(action: String) -> void:
	for pressed in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = pressed
		Input.parse_input_event(e)
		await frames(2)

func run() -> void:
	strip = await make_strip("", false)
	hero = strip.player
	feel = strip.feel
	hero.god = true
	check(Tuning.combat_feel and feel != null and strip.projectiles.feel == feel, "the feel pass is on by default and wired to the projectiles")
	check(not feel.sounds, "under the Dummy audio driver sounds are logged, never played")
	await _bolt_and_wisp()
	await _kill_fall()
	await _sounds()
	await _pools_with_split()
	await _switch()
	_slots()
	check(feel.sfx_played == 0, "no sound was played through the audio server in the whole test (%d)" % feel.sfx_played)

## One bolt: from the hand, stretched, with a trail and light; the hit flinches the model, splashes, flashes,
## sends a wisp that lands about 0.3 s later and pulses the Warmth bar; Warmth comes at the hit.
func _bolt_and_wisp() -> void:
	var c := strip.fire.global_position + Vector3(0, 0, -10)
	place_hero(c, Vector3(0, 0, -1))
	var e := spawn(c + Vector3(0, 0, -6))
	e.max_health = 1000.0
	e.health = 1000.0
	await frames(3)
	hero.warmth = 20.0
	var body0 := hero.global_position
	var hits := [0]
	var amounts: Array[float] = []
	var on_dmg := func(en: Enemy, amount: float, source: Node) -> void:
		if source == hero and en == e:
			hits[0] += 1
			amounts.append(amount)
	strip.crowd.enemy_damaged.connect(on_dmg)
	var w0 := feel.wisps_spawned
	var p0 := feel.warmth_pulses
	check(hero.skills.cast("leech_bolt", e), "Leech Bolt casts")
	var s: Projectiles.Shot = strip.projectiles.shots.back()
	var hand := feel.hand_point()
	check(is_equal_approx(s.speed, Tuning.bolt_speed_feel) and absf(Tuning.bolt_speed_feel - 33.0) < 1.01, "the bolt flies at %.0f m/s (Tuning.bolt_speed_feel)" % s.speed)
	check(s.mesh.global_position.distance_to(hand) < 0.05 and absf(s.pos.y - (body0.y + Projectiles.HEIGHT)) < 0.01,
		"it is drawn leaving the hand (%.2f m up) while the logical shot starts where it always did" % (hand.y - body0.y))
	check(s.trail >= 0 and s.light >= 0 and s.mesh.mesh is CapsuleMesh, "it has a trail, a red light and a stretched body")
	await frames(1)
	check(feel.casts_flashed == 1 and hero._model.position.length() > 0.01 and hero.global_position.distance_to(body0) < 0.01,
		"the cast flashes at the hand and the hero's model recoils (the body does not move)")
	var warmth_at_hit := -1.0
	var hit_frame := -1
	var flinch_seen := 0.0
	for i in 40:
		await frames(1)
		if hits[0] > 0 and hit_frame < 0:
			hit_frame = i
			warmth_at_hit = hero.warmth
		if hit_frame >= 0:
			flinch_seen = maxf(flinch_seen, e.model.position.dot(Vector3(0, 0, -1)))
	check(hits[0] == 1 and feel.wisps_spawned == w0 + 1, "one hit, one wisp (%d hits, %d wisps)" % [hits[0], feel.wisps_spawned - w0])
	check(warmth_at_hit >= 21.9, "Warmth is granted at the hit, not when the wisp lands (%.1f, was 20)" % warmth_at_hit)
	check(feel.warmth_pulses == p0 + 1, "the wisp reached the hero and pulsed the Warmth bar")
	check(flinch_seen > 0.05 and e.model.position.length() < 0.001, "the enemy's model flinched along the bolt (%.2f m) and settled" % flinch_seen)
	check(feel.splashes >= 1, "a blood splash went down along the bolt")
	check(hero._model.position.length() < 0.001, "the recoil settled")
	check(amounts.size() == 1 and amounts[0] >= 6.0 * 1.05 - 0.01 and amounts[0] <= 10.0 * 1.05 + 0.01,
		"balance unmoved: the hit is 6-10 x the plain lancet's 1.05 (%.2f)" % (amounts[0] if amounts.size() else -1.0))
	check(is_equal_approx(GameData.skill("leech_bolt").rate, 2.0) and is_equal_approx(GameData.skill("leech_bolt").range, 22.0) and GameData.skill("leech_bolt").cost == 0,
		"Leech Bolt's data is unchanged: 2 casts a second, 22 m, free")
	# The wisp time: between the hit and the pulse.
	var e2 := spawn(c + Vector3(1.5, 0, -4))
	e2.max_health = 1000.0
	e2.health = 1000.0
	await frames(40)
	var p1 := feel.warmth_pulses
	hero.skills.cast("leech_bolt", e2)
	var t_hit := -1
	var t_pulse := -1
	for i in 60:
		await frames(1)
		if feel.wisps_spawned > w0 + 1 and t_hit < 0:
			t_hit = i
		if feel.warmth_pulses > p1 and t_pulse < 0:
			t_pulse = i
	check(t_hit >= 0 and t_pulse - t_hit >= 15 and t_pulse - t_hit <= 22, "the wisp takes about %.2f s to come back (Tuning.wisp_time %.2f)" % [(t_pulse - t_hit) / 60.0, Tuning.wisp_time])
	strip.crowd.enemy_damaged.disconnect(on_dmg)
	e.health = 0.0
	strip.crowd.clear_hostiles()

## A kill: the body turns to fall back along the bolt and slides a little that way; a bigger burst.
func _kill_fall() -> void:
	var c := strip.fire.global_position + Vector3(0, 0, -12)
	place_hero(c, Vector3(0, 0, -1))
	var e := spawn(c + Vector3(0, 0, -5))
	e.health = 1.0
	await frames(3)
	var at := [e.global_position]
	var f0 := feel.falls
	var on_died := func(en: Enemy, _k: Node) -> void:
		if en == e:
			at[0] = en.global_position     # where it died (it may have walked since spawning)
	strip.crowd.enemy_died.connect(on_died)
	hero.skills.cast("leech_bolt", e)
	var dir := Vector3(0, 0, -1)
	var slid := 0.0
	var facing_ok := false
	var died := false
	for i in 70:
		await frames(1)
		if not is_instance_valid(e):
			break
		if not e.alive:
			died = true
			slid = (e.global_position - (at[0] as Vector3)).dot(dir)
			facing_ok = absf(angle_difference(e.model.rotation.y, atan2(-dir.x, -dir.z))) < 0.05
	check(died and feel.falls == f0 + 1, "a killing bolt makes the body fall")
	check(slid > 0.3 and slid <= Tuning.kill_slide + 0.01, "the body slides along the bolt while it falls (%.2f m, at most %.1f)" % [slid, Tuning.kill_slide])
	check(facing_ok, "and faces back where the bolt came from, so the death clip falls along it")
	strip.crowd.enemy_died.disconnect(on_died)
	strip.crowd.clear_hostiles()

## Each action picks its sound slot.
func _sounds() -> void:
	var c := strip.fire.global_position + Vector3(0, 0, -14)
	place_hero(c, Vector3(0, 0, -1))
	hero.state.ranks["clot_shards"] = 1
	hero.state.ranks["raise_thrall"] = 1
	hero.state.ranks["red_mist"] = 1
	hero.warmth = hero.max_warmth()
	var last := func() -> String: return feel.sfx_log.back() if feel.sfx_log.size() > 0 else ""
	var e := spawn(c + Vector3(0, 0, -1.6))
	e.max_health = 1000.0
	e.health = 1000.0
	await frames(3)
	hero.skills.cast("basic_attack", e)
	check(feel.sfx_log.has("basic_swing") and feel.sfx_log.has("basic_hit"), "a basic attack plays basic_swing, and basic_hit when it lands")
	await frames(30)
	feel.sfx_log.clear()
	hero.skills.cast("leech_bolt", e)
	check(last.call() == "bolt_cast", "Leech Bolt plays bolt_cast on the press")
	await frames(20)
	check(feel.sfx_log.has("bolt_hit") and not feel.sfx_log.has("bolt_kill"), "its hit plays bolt_hit")
	feel.sfx_log.clear()
	hero.skills.cast("clot_shards", e)
	check(feel.sfx_log.has("shards_cast"), "Clot Shards plays shards_cast")
	await frames(20)
	check(feel.sfx_log.has("shards_hit"), "its hit plays shards_hit")
	await frames(30)
	feel.sfx_log.clear()
	e.health = 1.0
	hero.skills.cast("leech_bolt", e)
	await frames(20)
	check(feel.sfx_log.has("bolt_kill") and feel.sfx_log.has("enemy_death") and not feel.sfx_log.has("bolt_hit"), "a killing bolt plays bolt_kill (and the death plays enemy_death) %s" % str(feel.sfx_log))
	check(feel.sfx_log.has("wisp"), "the wisp landing plays wisp")
	for i in 240:                     # the death clip, then the corpse (the Meshy Leeched fall for 2 s)
		await frames(1)
		if strip.crowd.dying.is_empty() and i >= 10:
			break
	feel.sfx_log.clear()
	hero.skills.cast("raise_thrall")
	check(feel.sfx_log.has("raise_thrall") and strip.crowd.allies.size() >= 1, "Raise Thrall plays raise_thrall")
	await frames(30)
	feel.sfx_log.clear()
	hero.skills.cast("red_mist")
	check(feel.sfx_log.has("red_mist"), "Red Mist plays red_mist")
	await frames(30)
	feel.sfx_log.clear()
	hero.dodge()
	check(feel.sfx_log.has("dodge"), "the dodge plays dodge")
	await frames(40)
	feel.sfx_log.clear()
	var foe := spawn(hero.global_position + Vector3(1.0, 0, 0), 1, true)
	hero.take_enemy_hit(foe)
	check(feel.sfx_log.has("hero_hit"), "a blow on the hero plays hero_hit")
	feel.sfx_log.clear()
	var plants0 := hero.steps
	hero.scripted_stick = Vector2(0.0, 1.0)
	await frames(60)
	hero.scripted_stick = Vector2.ZERO
	var steps := feel.sfx_log.count("footstep")
	check(steps >= 2 and steps <= 4 and steps == hero.steps - plants0, "walking 6.5 m plays a footstep at each foot plant of the run clip (%d steps, %d plants)" % [steps, hero.steps - plants0])
	strip.crowd.clear_hostiles()
	for a in strip.crowd.allies.duplicate():
		strip.crowd.damage_enemy(a, 1.0e6)
	await frames(5)

## A long hold with The Last Wick (3 bolts a cast): every pool stays within its size; nothing new is made.
func _pools_with_split() -> void:
	var c := strip.fire.global_position + Vector3(0, 0, -20)
	place_hero(c, Vector3(0, 0, -1))
	var st := hero.state
	st.level = 6
	st.equip(Loot.make_unique("the_last_wick"), "off_hand")
	check(st.mod("leech_bolt_split") > 0.0, "The Last Wick is worn: Leech Bolt splits in 3")
	var targets: Array[Enemy] = []
	for i in 9:
		var e := spawn(c + Vector3(-4 + i, 0, -7 - (i % 3)))
		e.max_health = 1.0e6
		e.health = 1.0e6
		targets.append(e)
	await frames(3)
	var nodes0 := feel.pooled_count()
	var proj_children := []
	var max_trails := 0
	var max_lights := 0
	var max_wisps := 0
	var hits0 := feel.wisps_spawned
	var fired0 := strip.projectiles.fired
	Input.action_press("skill_1")
	for i in 600:
		await frames(1)
		max_trails = maxi(max_trails, feel.active_trails())
		max_lights = maxi(max_lights, feel.active_bolt_lights())
		max_wisps = maxi(max_wisps, feel.active_wisps())
		if i == 120:
			proj_children.append(strip.projectiles.get_child_count())
	proj_children.append(strip.projectiles.get_child_count())
	Input.action_release("skill_1")
	var fired := strip.projectiles.fired - fired0
	check(fired >= 55, "10 s of holding Leech Bolt with the split fired %d bolts (3 a cast, 2 casts a second)" % fired)
	check(feel.pooled_count() == nodes0, "the feel's pooled nodes did not grow (%d -> %d)" % [nodes0, feel.pooled_count()])
	check(proj_children[0] == proj_children[1], "the projectile meshes did not grow after the first 2 s (%s)" % str(proj_children))
	check(max_trails <= CombatFeel.TRAIL_POOL and max_lights <= CombatFeel.BOLT_LIGHT_POOL and max_wisps <= CombatFeel.WISP_POOL,
		"trails, lights and wisps stay within their pools (at most %d / %d, %d / %d, %d / %d)" % [max_trails, CombatFeel.TRAIL_POOL, max_lights, CombatFeel.BOLT_LIGHT_POOL, max_wisps, CombatFeel.WISP_POOL])
	check(feel.lights_missed == 0, "every bolt got its light (%d went without)" % feel.lights_missed)
	check(feel.wisps_spawned - hits0 >= fired * 0.8, "a wisp for every hit (%d wisps, %d bolts)" % [feel.wisps_spawned - hits0, fired])
	await frames(60)
	check(feel.active_trails() == 0 and feel.active_bolt_lights() == 0 and feel.active_wisps() == 0, "after the hold everything returned to its pool")
	st.unequip("off_hand")
	strip.crowd.clear_hostiles()

## F9: every new effect off at once (in flight too), the bolt back to M1a's 26 m/s, no sounds; F9 again: on.
func _switch() -> void:
	var c := strip.fire.global_position + Vector3(0, 0, -16)
	place_hero(c, Vector3(0, 0, -1))
	var e := spawn(c + Vector3(0, 0, -12))
	e.max_health = 1000.0
	e.health = 1000.0
	await frames(3)
	hero.skills.cast("leech_bolt", e)
	await frames(3)
	check(feel.visible_effects() > 0, "with the feel on, a bolt in flight shows effects (%d)" % feel.visible_effects())
	await key("toggle_feel")
	check(not Tuning.combat_feel, "F9 turns the feel off")
	var s: Projectiles.Shot = strip.projectiles.shots.back() if strip.projectiles.shots.size() > 0 else null
	check(feel.visible_effects() == 0 and (s == null or (s.trail < 0 and s.light < 0 and s.mesh.mesh is SphereMesh)),
		"every effect disappears at once, even on the bolt already in flight (%d visible)" % feel.visible_effects())
	await frames(60)
	var w0 := feel.wisps_spawned
	var log0 := feel.sfx_log.size()
	var flashes0 := feel.casts_flashed
	var fl0 := feel.flinches
	feel.sfx_log.clear()
	hero.skills.cast("leech_bolt", e)
	var s2: Projectiles.Shot = strip.projectiles.shots.back()
	check(is_equal_approx(s2.speed, Tuning.projectile_speed) and is_equal_approx(Tuning.projectile_speed, 26.0), "off: the bolt flies at M1a's 26 m/s")
	check(s2.trail < 0 and s2.light < 0 and s2.mesh.mesh is SphereMesh and s2.vis_offset == Vector3.ZERO, "off: no trail, no light, the round M1a bolt from the body")
	for i in 40:
		await frames(1)
	check(feel.wisps_spawned == w0 and feel.casts_flashed == flashes0 and feel.flinches == fl0 and feel.sfx_log.is_empty() and feel.visible_effects() == 0,
		"off: no wisp, flash, flinch, splash or sound (%d log entries before)" % log0)
	check(hero._model.position.length() < 0.001 and e.model.position.length() < 0.001, "off: no recoil, no flinch offset")
	check(not strip.menu.options.rows_for("gameplay").filter(func(r: Dictionary) -> bool: return r.id == "gameplay/combat_feel").is_empty(), "the switch is listed in Options")
	await key("toggle_feel")
	check(Tuning.combat_feel, "F9 again turns it back on")
	strip.menu.open(GameMenu.TAB_OPTIONS)
	strip.menu.options.set_page("gameplay")
	strip.menu.options.set_value(strip.menu.options.row("gameplay/combat_feel"), false)
	check(not Tuning.combat_feel, "the Options switch turns it off too")
	strip.menu.options.set_value(strip.menu.options.row("gameplay/combat_feel"), true)
	strip.menu.close()
	check(Tuning.combat_feel, "and on")
	strip.crowd.clear_hostiles()

## Sound slots: every file in the table exists, is credited and stays under the Rare; several takes are picked
## at random; a file named for the slot wins over the table; the slot's volume and pitch apply to it.
func _slots() -> void:
	SoundBank.clear_cache()
	var credits := FileAccess.get_file_as_string("res://assets/CREDITS.md")
	var missing := []
	var uncredited := []
	var licences := []
	for slot: String in SoundBank.SLOTS:
		for path in SoundBank.table_paths(slot):
			if not ResourceLoader.exists(path):
				missing.append(path)
			var info: Dictionary = SoundBank.info(slot)
			if info.has("files"):
				if not credits.contains("`" + path.trim_prefix("res://") + "`"):
					uncredited.append(path)
				if not FileAccess.file_exists(path.get_base_dir().path_join("License.txt")):
					licences.append(path)
	check(missing.is_empty(), "every file named in the sound table exists %s" % str(missing))
	check(uncredited.is_empty(), "every recorded file has its row in assets/CREDITS.md %s" % str(uncredited))
	check(licences.is_empty(), "and its pack's licence file beside it %s" % str(licences))
	for slot: String in CombatFeel.SFX_IDS:
		if not SoundBank.SLOTS.has(slot) or SoundBank.takes(slot).is_empty():
			missing.append(slot)
	check(missing.is_empty(), "every combat sound the game plays is a slot with a sound")
	check(SoundBank.takes("bolt_hit").size() == 5 and SoundBank.source("bolt_hit").ends_with("impactSoft_medium_000.ogg"), "Leech Bolt's impact has its 5 recorded takes")
	var seen := {}
	for i in 60:
		seen[SoundBank.stream("bolt_hit")] = true
	check(seen.size() >= 4, "a take is picked at random per play (%d of 5 in 60 plays)" % seen.size())
	check(SoundBank.source("bolt_cast") == "res://assets/sounds/sfx_bolt_cast.wav", "a slot with no recording plays its code-made stand-in")
	DirAccess.make_dir_recursive_absolute(SFX_DIR)
	var path := SFX_DIR.path_join("bolt_hit.wav")
	_write_wav(path, 0.05)
	SoundBank.override_dir = SFX_DIR
	SoundBank.clear_cache()
	var s := SoundBank.stream("bolt_hit")
	check(SoundBank.source("bolt_hit") == path and s is AudioStreamWAV and absf(s.get_length() - 0.05) < 0.01 and SoundBank.takes("bolt_hit").size() == 1,
		"a file named for the slot is chosen over the table's files (%s, %.2f s)" % [SoundBank.source("bolt_hit"), s.get_length() if s else -1.0])
	check(SoundBank.source("bolt_kill").ends_with(".ogg") and SoundBank.source("bolt_cast").ends_with("sfx_bolt_cast.wav"), "other slots keep theirs")
	var p := AudioStreamPlayer.new()
	add_child(p)
	check(SoundBank.prepare(p, "bolt_hit") and p.stream == s and is_equal_approx(p.volume_db, SoundBank.volume_db("bolt_hit"))
		and absf(p.pitch_scale - 1.0) <= SoundBank.pitch_var("bolt_hit") + 0.0001, "the slot's volume and pitch variation apply to the file")
	SoundBank.prepare(p, "enemy_death")
	check(p.pitch_scale < 0.92, "a slot's base pitch applies too (enemy_death pitched down: %.2f)" % p.pitch_scale)
	p.queue_free()
	SoundBank.override_dir = SoundBank.SOUND_DIR
	SoundBank.clear_cache()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(SFX_DIR)
	var drops := 0
	for id: String in GroundItems.SOUND_IDS:
		var d := SoundBank.info("drop_" + id)
		if not d.is_empty() and is_equal_approx(float(d.get("volume_db", 0.0)), 0.0) and float(d.get("pitch_var", 0.0)) == 0.0 and not d.has("files"):
			drops += 1
	check(drops == GroundItems.SOUND_IDS.size(), "the drop sounds are slots, unchanged (their M1b files, full volume, no pitch change)")
	# The Rare must still stand out: every other slot's loudest peak, after its volume, is 3 dB under it.
	var stand_in_ok := []
	for slot: String in SoundBank.SLOTS:
		var d := SoundBank.info(slot)
		if not d.has("files"):
			var measured := 20.0 * log(maxf(_peak(SoundBank.table_paths(slot)[0]), 1e-6)) / log(10.0)
			if absf(measured - float(d.peak_db)) > 0.3:
				stand_in_ok.append("%s %.1f vs %.1f" % [slot, measured, float(d.peak_db)])
	check(stand_in_ok.is_empty(), "the table's peaks match the stand-ins' files %s" % str(stand_in_ok))
	var louder := []
	for slot: String in SoundBank.SLOTS:
		if slot.begins_with("drop_"):
			continue
		if float(SoundBank.info(slot).peak_db) + SoundBank.volume_db(slot) > SoundBank.RARE_PEAK_DB - 3.0:
			louder.append(slot)
	check(louder.is_empty(), "every combat, inventory and menu sound peaks at least 3 dB under the Rare drop %s" % str(louder))

func _write_wav(path: String, seconds: float) -> void:
	var rate := 22050
	var n := int(rate * seconds)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	for i in n:
		pcm.encode_s16(i * 2, int(sin(TAU * 440.0 * i / rate) * 8000.0))
	var head := PackedByteArray()
	head.resize(44)
	head.encode_u32(0, 0x46464952)       # "RIFF"
	head.encode_u32(4, 36 + pcm.size())
	head.encode_u32(8, 0x45564157)       # "WAVE"
	head.encode_u32(12, 0x20746d66)      # "fmt "
	head.encode_u32(16, 16)
	head.encode_u16(20, 1)
	head.encode_u16(22, 1)
	head.encode_u32(24, rate)
	head.encode_u32(28, rate * 2)
	head.encode_u16(32, 2)
	head.encode_u16(34, 16)
	head.encode_u32(36, 0x61746164)      # "data"
	head.encode_u32(40, pcm.size())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(head + pcm)
	f.close()

func _peak(res_path: String) -> float:
	var raw := FileAccess.get_file_as_bytes(res_path)
	var at := 12
	while at + 8 <= raw.size():
		var tag := raw.slice(at, at + 4).get_string_from_ascii()
		var size := raw.decode_u32(at + 4)
		if tag == "data":
			var peak := 0
			for i in range(at + 8, at + 8 + size - 1, 2):
				peak = maxi(peak, absi(raw.decode_s16(i)))
			return peak / 32767.0
		at += 8 + size
	return 0.0
