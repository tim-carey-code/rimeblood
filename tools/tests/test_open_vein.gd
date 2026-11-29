extends "res://tools/tests/test_base_m2.gd"
## Open Vein (M2; GAME_PLAN.md §5): a beam on one target within 12 m, 24 Blood damage a second, heals 10% of the
## damage, 4 Warmth a second, +16% a rank, +5% a placed Leech Bolt point (and Leech Bolt's +6% a placed Open Vein
## point). Gate 6, needs Leech Bolt. A channel: it runs while its button is held. Checked on the M1 strip (the skill is
## the same everywhere; the square only lends it). Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_open_vein.tscn

const HOL := preload("res://data/enemies/hollowed.tres")

func dummy(strip: Strip, at: Vector3, life := 1000.0) -> Enemy:
	var map := strip.get_world_3d().navigation_map
	var e := strip.crowd.spawn_enemy(HOL, strip.crowd.ground(NavigationServer3D.map_get_closest_point(map, at)), {"level": 1, "aggro": false})
	e.max_health = life
	e.health = life
	e.move_speed = 0.0          # a target that stays where the test puts it (it still swings at the hero)
	e.lunge_cd = 1e9
	return e

func run() -> void:
	var s := GameData.skill("open_vein")
	check(float(s.dps) == 24.0 and near(float(s.per_rank), 0.16) and float(s.cost_per_s) == 4.0 and float(s.range) == 12.0
		and near(float(s.heal_share), 0.1) and near(float(s.synergy.leech_bolt), 0.05) and int(s.gate) == 6 and s.needs == ["leech_bolt"],
		"the data holds §5's numbers (24 a second, +16%/rank, 4 Warmth a second, 12 m, heals 10%, +5%/pt Leech Bolt, gate 6, needs Leech Bolt)")
	check(near(float(GameData.skill("leech_bolt").synergy.open_vein), 0.06), "Leech Bolt's synergy: +6% a placed Open Vein point (§5)")

	var strip := await make_strip("", false)
	var hero := strip.player
	var st := hero.state
	var sk := hero.skills
	hero.god = true
	# --- The gate and the tree ---
	check(not st.can_place_skill("open_vein") and st.rank("open_vein") == 0, "a level 1 hero cannot learn it (gate 6)")
	st.add_xp(Rules.xp_for_level(6) - st.xp)
	check(st.level == 6 and st.can_place_skill("open_vein"), "at level 6 it can take a point (Leech Bolt's free rank meets its 'needs')")
	st.equipment.erase("main_hand")
	st.gear_changed()
	check(near(st.spell_gear("blood"), 0.0), "no gear: the gear bracket is x1.00 (for exact numbers)")
	check(st.place_skill("open_vein") and st.rank("open_vein") == 1 and st.learned_actives().has("open_vein"), "a point gives rank 1 and it can go on a slot")
	# --- The numbers (§4.2's spell hit, a second) ---
	check(near(sk.open_vein_dps(), 24.0), "rank 1: 24 Blood damage a second (%.2f)" % sk.open_vein_dps())
	st.ranks["open_vein"] = 2
	var r2 := sk.open_vein_dps()
	st.ranks["open_vein"] = 5
	var r5 := sk.open_vein_dps()
	check(near(r2, 24.0 * 1.16) and near(r5, 24.0 * 1.64), "+16%% a rank: rank 2 %.2f (27.84), rank 5 %.2f (39.36, the Drain path's x1.64)" % [r2, r5])
	var lb_syn := (sk.leech_bolt_sheet() as Array)[0] as float
	check(near(lb_syn, 6.0 * 1.30), "5 placed Open Vein points give Leech Bolt +30%% (min %.2f = 6 x 1.30)" % lb_syn)
	st.ranks["open_vein"] = 1
	st.ranks["leech_bolt"] = 1
	var s1 := sk.open_vein_dps()
	st.ranks["leech_bolt"] = 3
	var s3 := sk.open_vein_dps()
	check(near(s1, 24.0 * 1.05) and near(s3, 24.0 * 1.15), "+5%% a placed Leech Bolt point (1: %.2f, 3: %.2f)" % [s1, s3])
	st.ranks.erase("leech_bolt")
	st.granted["leech_bolt"] = 2
	check(near(sk.open_vein_dps(), 24.0) and st.rank("leech_bolt") == 3, "the free rank and lent ranks raise Leech Bolt's rank but give no synergy (§4.2: placed points only)")
	st.granted.erase("leech_bolt")
	st.equipment["main_hand"] = st.new_item(Item.make_equip("gutting_lancet", "plain", 1, 0))
	st.gear_changed()
	check(near(sk.open_vein_dps(), 24.0 * 1.05), "the gear bracket applies (a Plain Gutting Lancet: x1.05, %.2f)" % sk.open_vein_dps())
	st.equipment.erase("main_hand")
	st.gear_changed()

	# --- The channel: damage a second, the heal, the Warmth ---
	var start := Vector3(0, 0, 30)
	place_hero(strip, start, Vector3(0, 0, -1))
	var e := dummy(strip, hero.global_position + Vector3(0, 0, -6))
	await frames(2)
	hero.refill()
	hero.life = 10.0
	var life0 := hero.life
	sk.hold_channel = true
	var cast_ok := sk.cast("open_vein")
	check(cast_ok and sk.channel == "open_vein" and sk.channel_target == e, "it casts on the enemy ahead (%s, %s)" % [cast_ok, sk.last_fail])
	check(strip.beam.active and strip.beam.ribbon.visible and strip.beam.target == e, "the beam ribbon shows, on that enemy")
	await frames(120)
	var tick := float(s.tick)
	var per_tick := sk.channel_damage / maxf(1.0, sk.channel_ticks)
	check(sk.channel_ticks >= 8 and sk.channel_ticks <= 10, "it ticks 4 times a second (%d ticks in 2 s, the first at once)" % sk.channel_ticks)
	check(near(per_tick, 24.0 * tick, 0.0001), "each tick is a quarter of 24: %.3f" % per_tick)
	check(near(1000.0 - e.health, sk.channel_damage, 0.01), "the enemy lost exactly what was dealt (%.2f)" % (1000.0 - e.health))
	check(near(sk.channel_healed, 0.1 * sk.channel_damage, 0.0001) and near(hero.life - life0, sk.channel_healed, 0.01),
		"it heals 10%% of the damage (%.2f healed of %.2f dealt; life %.2f -> %.2f)" % [sk.channel_healed, sk.channel_damage, life0, hero.life])
	check(near(sk.channel_warmth, 4.0 * tick * sk.channel_ticks, 0.0001), "it costs 4 Warmth a second (%.2f for %d ticks)" % [sk.channel_warmth, sk.channel_ticks])
	check(hero.mode == Player.Mode.CASTING and sk.channel_time > 1.9, "the hero stands rooted while channelling")
	# The 12 m reach.
	e.global_position = hero.global_position + Vector3(0, 0, -11.5)
	var t0 := sk.channel_ticks
	await frames(30)
	check(sk.channel == "open_vein" and sk.channel_ticks > t0, "at 11.5 m the beam holds")
	e.global_position = hero.global_position + Vector3(0, 0, -12.6)
	await frames(2)
	check(sk.channel == "" and sk.channel_end_reason == "no target" and not strip.beam.active, "past 12 m it lets go (%s)" % sk.channel_end_reason)
	sk.hold_channel = false
	await frames(20)
	check(not sk.cast("open_vein") and sk.last_fail == "target", "an enemy 12.6 m away cannot be taken")
	e.global_position = hero.global_position + Vector3(0, 0, -11.5)
	sk.hold_channel = true
	check(sk.cast("open_vein") and sk.channel_target == e, "one 11.5 m away can")
	sk.hold_channel = false
	await frames(2)
	check(sk.channel == "" and sk.channel_end_reason == "released", "letting go ends it")
	# A beam tick is not a hit: no hit-stop, even on a big share of the target's life.
	Tuning.hit_stop = true
	var weak := dummy(strip, hero.global_position + Vector3(1.5, 0, -4), 8.0)
	var stops := strip.feedback.hit_stops
	hero.lock_target = weak
	await frames(40)
	sk.hold_channel = true
	check(sk.cast("open_vein") and sk.channel_target == weak, "the lock picks the beam's target")
	await frames(10)
	check(strip.feedback.hit_stops == stops, "beam ticks never hit-stop (a tick took %d%% of its life)" % int(100.0 * 6.0 / 8.0))
	# A kill moves the beam to the next enemy in reach.
	await frames(30)
	check(not weak.alive and sk.channel == "open_vein" and sk.channel_target == e, "its target dead, the beam moves to the next enemy in reach (%s, %s, %s)" % [weak.alive, sk.channel, sk.channel_end_reason])
	hero.lock_target = null
	# A dodge breaks it.
	hero.dodge()
	await frames(3)
	check(sk.channel == "" and sk.channel_end_reason == "interrupted", "a dodge breaks the channel (%s)" % sk.channel_end_reason)
	sk.hold_channel = false
	Tuning.hit_stop = false
	await frames(30)
	# Out of Warmth.
	place_hero(strip, start, Vector3(0, 0, -1))
	e.global_position = hero.global_position + Vector3(0, 0, -5)
	await frames(30)
	hero.warmth = 1.2
	sk.hold_channel = true
	sk.cast("open_vein")
	await frames(30)
	check(sk.channel == "" and sk.channel_end_reason == "warmth", "it stops when Warmth runs out (%s)" % sk.channel_end_reason)
	sk.hold_channel = false
	hero.warmth = 0.5
	await frames(40)
	hero.warmth = 0.5
	var again := sk.cast("open_vein")
	check(not again and sk.last_fail == "warmth", "and will not start without a tick's Warmth (%s, %s, warmth %.2f)" % [again, sk.last_fail, hero.warmth])
	await frames(30)

	# --- The real button: on slot 4 (RT / 4), held ---
	hero.refill()
	st.assign_slot(5, "open_vein")
	check(st.slot_skill("skill_5") == "open_vein", "it goes on slot 4 (skill_5: RT / key 4)")
	Input.action_press("skill_5")
	await frames(40)
	check(sk.channel == "open_vein" and sk.channel_ticks >= 2, "holding the slot's button channels it")
	check(strip.feel.sfx_log.has("open_vein"), "its sound slot plays (open_vein; logged, not played, under the Dummy driver)")
	Input.action_release("skill_5")
	await frames(3)
	check(sk.channel == "" and sk.channel_end_reason == "released" and not strip.beam.ribbon.visible, "releasing the button ends it and the beam goes")
	check(SoundBank.SLOTS.has("open_vein") and SoundBank.takes("open_vein").size() > 0 and CombatFeel.SFX_IDS.has("open_vein"),
		"Open Vein has a sound slot with a code-made stand-in (%s)" % SoundBank.source("open_vein"))
	# The feel switch silences its sound but the skill and its beam stay (the beam is the skill's own look).
	strip.set_combat_feel(false)
	var n0 := strip.feel.sfx_log.size()
	Input.action_press("skill_5")
	await frames(40)
	check(sk.channel == "open_vein" and strip.beam.ribbon.visible and strip.feel.sfx_log.size() == n0, "with F9 off it still works and shows, silently")
	Input.action_release("skill_5")
	await frames(3)
	strip.set_combat_feel(true)
	# The character sheet's line.
	var ov := sk.open_vein_sheet()
	check(near(float(ov[0]), 24.0) and near(float(ov[1]), 2.4) and near(float(ov[2]), 4.0), "the sheet's numbers: %.1f a second, heals %.1f, %d Warmth" % [ov[0], ov[1], int(ov[2])])
	strip.queue_free()
	await frames(2)
