extends "res://tools/tests/test_base_m4a.gd"
## M4c fight test (GAME_PLAN.md §10 "Fight tests", §7 "Skarrow Hollowbelly"): a bot with §7's level 10 reference build
## (the Drain path: Open Vein 5, Heartburst 3, Red Mist 1, Leech Bolt +1; §4.2's reference gear, +20% Blood: Open Vein
## 49.6 a second) fights the real Skarrow in the Gnawing Hall: it holds Open Vein on him (which also denies a feast by
## damage: 124 in 2.5 s against the 101 that stops it), steps out of every tell, bursts the Hollow Call's Leeched, drinks
## when low, and moves between close and middle range so he uses every move. Checked: every move used and its clip
## played; each blow §7's share of R(11) x0.9 (16.2 / 27 / 16.2 / 9 a tick / 16.2 / 22.5 / 18 / 40.5%; the 2026-12-04 pass) after a long enough tell; no two
## 25%+ blows within 1.0 s; no move over 50% of R(L) in all; no idle gap over 2.5 s; no move three times in a row; phase 2
## at 65% (the call: 6 Leeched that count for no potion refill, every 25 s) and phase 3 below 30% (+20% speed, tells
## unchanged); the belly swells for the roar; the roar and the cracked ice slow; the grab holds the hero (hidden, pinned to
## the hand) and lets him go; he feasts and a feast is denied; the light hit and the stagger; the win: 90 x T(11) = 6,709
## life, 38 x 65 = 2,470 XP, the act boss's treasure class, the kill remembered. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_skarrow_fight.tscn
## timeout: 600

const MOVES := ["swipe", "two_fist_slam", "ice_hurl", "belly_roar", "hollow_call", "feast", "split_hurl", "triple_slam", "ceiling_fall", "grab"]
const CLIPS := {"swipe": "swipe", "two_fist_slam": "slam", "ice_hurl": "throw", "belly_roar": "idle", "hollow_call": "roar",
	"split_hurl": "throw", "triple_slam": "slam", "ceiling_fall": "roar", "grab": "grab", "feast": "walk run feast"}
## Each blow's share of R(11): §7's x0.9 (the 2026-12-04 balance pass, docs/planning/SKARROW_BALANCE_PASS.md).
const BANDS := {"swipe": [0.162], "two_fist_slam": [0.27], "ice_hurl": [0.162], "belly_roar": [0.09, 0.09, 0.09, 0.09],
	"split_hurl": [0.162], "triple_slam": [0.225, 0.225, 0.225], "ceiling_fall": [0.18], "grab": [0.405]}

func _init() -> void:
	watchdog_s = 580.0

## The seed of the fight's dice (the hero's damage rolls, the loot, the shield's block): fixed, so a run can be replayed.
## `-- seed=N` replays seed N; `-- seed=random` rolls one (the sweep in the test-and-bench skill). Skarrow's own dice
## and the Crowd's are seeded by the game.
const SEED := 20261202

## Balance sweeps (tools/balance/skarrow_sweep.sh; none of these is set in the test run): `armour=N` adds N Defence,
## `cold=N` N% cold resistance; `pre60` takes the elements off his moves (every blow physical, as before PR 60);
## `miss=P` makes the bot ignore a move's tell with chance P (a sloppier player); `life=N` sets the hero's extra life;
## `blood=N` makes a Blood Draught heal N; `moves=id:factor,...` scales those moves' blows and `set=id.key:value,...` sets a move's number (a retune to try).
## The run prints one SUMMARY line: the result, the time and the life each source took.
static func knob(name: String, fallback: float) -> float:
	for a in OS.get_cmdline_user_args():
		if a == name:
			return 1.0
		if a.begins_with(name + "="):
			return float(a.substr(name.length() + 1))
	return fallback

static func fight_seed() -> int:
	var s := SEED
	for a in OS.get_cmdline_user_args():
		if a == "seed=random":
			s = randi()
		elif a.begins_with("seed="):
			s = int(a.substr(5))
	print("SEED %d (replay: -- seed=%d)" % [s, s])
	return s

## The level 10 reference hero (§4.1: 3 Vitality and 2 Spirit a level; §5's Drain path; §4.2's reference gear bracket).
static func reference_hero(st: CharacterState) -> void:
	st.add_xp(Rules.xp_for_level(10) - st.xp)
	st.stats["vitality"] = int(Rules.BASE_STATS.vitality) + 3 * 9
	st.stats["spirit"] = int(Rules.BASE_STATS.spirit) + 2 * 9
	st.stat_points = 0
	st.ranks = {"open_vein": 5, "heartburst": 3, "red_mist": 1, "leech_bolt": 1, "raise_thrall": 1, "red_thaw": 1}
	st.skill_points = 0
	st.slots = ["basic_attack", "leech_bolt", "open_vein", "heartburst", "red_mist", "raise_thrall"]
	st.quests["sledge_hound_slain"] = true
	st.quests["frostgate_relit"] = true
	st.equipment.clear()
	st.equipment["belt"] = Item.make_equip("rope_belt")      # §7's reference: a 2-row belt with 2 Blood columns (4 Blood, 4 Warmth)
	st.gear_changed()
	st.belt = ["blood", "blood", "warmth", "warmth", "blood", "blood", "warmth", "warmth"]
	st._mods_cache = {"blood_damage": 20.0, "physical_damage": 15.0}
	st._mods_dirty = false

## Puts the world in the Gnawing Hall with the hero at its door and Skarrow spawned, asleep. He wakes at the third
## floor's waypoint after a death.
static func to_hall(t: Node, w: Overworld) -> void:
	w.player.state.find_waypoint("barrows_3")
	if w.current == null or w.current.zone_id != "gnawing_hall":
		w.player.state.location = "barrows_3"
		await w.take_stair("gnawing_hall")      # (owner 2026-12-01: coming in touches the hall's waypoint)
	for i in 10:
		await t.get_tree().physics_frame
	if w.boss == null:
		w.spawn_boss(w.current)
	for i in 3:
		await t.get_tree().physics_frame

func run() -> void:
	var w := await make_world()
	w.loot_enabled = true
	var hero := w.player
	var fseed := fight_seed()
	seed(fseed)
	hero.skills.rng.seed = fseed
	w.loot_rng.seed = fseed
	reference_hero(hero.state)
	var armour := knob("armour", 0.0)
	var cold := knob("cold", 0.0)
	if armour > 0.0:
		hero.state._mods_cache["defence"] = armour
	if cold > 0.0:
		hero.state._mods_cache["cold_resist"] = cold
	if knob("life", 0.0) > 0.0:
		hero.state._mods_cache["life"] = knob("life", 0.0)
	miss = knob("miss", 0.0)
	if knob("blood", 0.0) > 0.0:
		Tuning.small_blood = knob("blood", 0.0)   # sweeps only: what a Blood Draught heals
	_mrng.seed = fseed + 7
	hero.refill()
	await to_hall(self, w)
	var boss := w.boss
	var brain := w.skarrow_brain
	if knob("pre60", 0.0) > 0.0:
		for m: Dictionary in brain.data.moves.values():
			m.erase("element")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("moves="):            # `moves=belly_roar:0.75,ice_hurl:0.85`: scale those moves' blows
			for part: String in a.substr(6).split(","):
				var kv := part.split(":")
				var dm: Array = brain.data.moves[kv[0]].damage
				for i in dm.size():
					dm[i] = float(dm[i]) * float(kv[1])
		elif a.begins_with("set="):            # `set=belly_roar.slow:0.3`: set one number of a move
			for part: String in a.substr(4).split(","):
				var kv := part.split(":")
				var path := kv[0].split(".")
				brain.data.moves[path[0]][path[1]] = float(kv[1])
	var took := {}
	hero.blow_taken.connect(func(src: Enemy, amount: float, _el: String) -> void:
		var k := "other"
		if src == boss:
			k = brain.move if brain.move != "" else "skarrow"
		elif src != null and brain.summoned.has(src):
			k = "leeched"
		took[k] = float(took.get(k, 0.0)) + amount)
	check(boss != null and brain != null and boss.variant == "boss" and boss.level == 11 and near(boss.max_health, 90.0 * Rules.trash_life(11), 0.5) and near(boss.max_health, 6709.0, 2.0),
		"Skarrow waits in the hall: level 11, 90 x T(11) = %.0f life (§7: 6,709)" % (boss.max_health if boss else 0.0))
	check(near(boss.model.scale.x, 2.5) and boss.anim_player.has_animation(&"feast") and brain.belly_bone >= 0 and brain.hand_bone >= 0,
		"the humanoid at 2.5x with his clips, his belly bone and his hand socket")
	check(w.crowd.corpses.count() == 4 and not brain.awake, "his old meals lie by the walls (4 corpses); he sleeps until you come near")
	var sk := hero.skills
	check(near(sk.open_vein_dps(), 49.6, 0.3), "Open Vein at the Drain path with the reference gear: %.1f a second (§5: 49.6)" % sk.open_vein_dps())
	var clips := {}
	var belly_max := 0.0
	var slowed := false
	var held_seen := false
	var hidden_ok := true
	var call_kills0 := hero.state.kills
	brain.move_started.connect(func(id: String) -> void:
		await get_tree().process_frame
		if is_instance_valid(boss):
			clips[id] = String(boss.anim_player.current_animation))
	hero.lock_target = null
	hero.move_to(boss.global_position)
	var t := 0.0
	while not brain.awake and t < 12.0:
		await frames(1)
		t += 1.0 / 60.0
	check(brain.awake, "he wakes as the hero walks in (%.1f s)" % t)
	await frames(3)
	check(w.hud != null and w.hud.target_box.visible and w.hud.target_name.text.begins_with(boss.display_name), "the HUD shows his name and bar (%s)" % (w.hud.target_name.text if w.hud else ""))
	hero.path = PackedVector3Array()
	var fight_t := 0.0
	var potions := 0
	var escaping := false
	var escape_to := Vector3.INF
	var want := 4.0
	var want_t := 0.0
	var walk_s := 0.0
	var p3_speed := 0.0
	var chan_s := 0.0
	var raised := 0
	var rolls := 0
	var drink_cd := 0.0
	var held_frames := 0
	while fight_t < 420.0 and boss.alive and hero.alive:
		fight_t += 1.0 / 60.0
		want_t += 1.0 / 60.0
		if want_t > 9.0:
			want_t = 0.0
			want = 9.0 if want < 6.0 else 3.5           # close, then middle range: he uses every move
		# Kill the Hollow Call's Leeched first (the nearest within 9 m), but always turn on Skarrow when he feasts.
		var foe: Enemy = boss
		if not (brain.move == "feast" and brain._stage == "channel"):
			var best_d := 9.0
			for e in brain.summoned:
				if is_instance_valid(e) and (e as Enemy).alive:
					var dd := _flat((e as Enemy).global_position - hero.global_position).length()
					if dd < best_d:
						best_d = dd
						foe = e
		if hero.lock_target != foe and sk.channel != "":
			sk.end_channel("bot")
		hero.lock_target = foe
		if brain.move == "belly_roar":
			belly_max = maxf(belly_max, brain.belly_scale())
		if hero.slow_t > 0.0:
			slowed = true
		if hero.held:
			held_frames += 1
			held_seen = true
			if hero._model and hero._model.visible:
				hidden_ok = false
			if held_frames > 2 and (hero.global_position.distance_to(hero.held_at) > 0.5 or hero.held_at.distance_to(brain._hand()) > 1.5):
				hidden_ok = false
		else:
			held_frames = 0
		if brain.phase == 3 and p3_speed == 0.0:
			p3_speed = boss.move_speed
		var threat := _threat(w, brain, hero)
		if hero.held:
			pass
		elif brain.move == "grab" and taken.get(brain.log.size(), false) is String:
			# Taking the grab on purpose: stand still in front of him until his hands close (a step aside, after an
			# add or out of the cone, and the grab misses: the hold is then never seen).
			hero.path = PackedVector3Array()
		elif threat != Vector3.INF:
			if sk.channel != "":
				sk.end_channel("bot")
			sk.hold_channel = false
			# Too late to walk out: roll through the blow (the dodge's first 0.2 s take no damage).
			var left := _next_hit(brain)
			if left <= 0.15 and _danger(brain, hero.global_position, 0.3) and hero.dodge_charges > 0 and hero.mode != Player.Mode.DODGING:
				var away := _flat(threat - hero.global_position)
				if away.length() > 0.1:
					hero.facing = away.normalized()
				if hero.dodge():
					rolls += 1
			if not escaping or escape_to.distance_to(threat) > 1.0:
				escaping = true
				escape_to = threat
				hero.move_to(threat)
			walk_s += 1.0 / 60.0
		else:
			if escaping:
				escaping = false
				hero.path = PackedVector3Array()
			var d := _flat(foe.global_position - hero.global_position).length() - foe.radius()
			var adds := brain.summoned.filter(func(e) -> bool: return is_instance_valid(e) and (e as Enemy).alive and (e as Enemy).global_position.distance_to(hero.global_position) < 5.5)
			var near_corpse := w.crowd.corpses.nearest(hero.global_position, 9.0) >= 0
			if adds.size() >= 2 and hero.warmth >= 18.0 and sk.cooldown_left("heartburst") <= 0.0 and (not hero.is_busy() or sk.channel != ""):
				# The channel counts as busy: break it to burst (until 2026-12-02 the burst waited for the channel to run
				# dry, and with no Warmth left the Leeched chopped at him; 6 runs in 40 failed, 5 of them dead).
				sk.end_channel("bot")
				sk.cast("heartburst")
			elif adds.size() >= 2 and hero.warmth < 18.0 and brain.move != "feast":
				# Too little Warmth to burst the pack: Leech Bolts (each hit gives Warmth) until there is, rather than an
				# Open Vein that runs dry on one of them while the rest chop at him.
				if sk.channel != "":
					sk.end_channel("bot")
				sk.hold_channel = false
				if not hero.is_busy():
					sk.cast("leech_bolt")
			elif near_corpse and brain.phase >= 2 and sk.minion_count("raise_thrall") < sk.minion_limit("raise_thrall") and hero.warmth >= 14.0 \
					and sk.cooldown_left("raise_thrall") <= 0.0 and not hero.is_busy() and brain.move != "feast":
				sk.end_channel("bot")
				if sk.cast("raise_thrall"):
					raised += 1
			elif d > 10.5 or (foe == boss and want < 6.0 and d > want + 1.5):
				if sk.channel != "":
					sk.end_channel("bot")
				sk.hold_channel = false
				if hero.path.is_empty():
					hero.move_to(_toward(w, foe.global_position, hero.global_position, (want if foe == boss else 2.0) + foe.radius()))
			elif foe == boss and brain.phase >= 2 and brain.call_t < 6.0 and hero.warmth < 40.0 and brain.move != "feast":
				# The next Hollow Call is near: bank Warmth for two Heartbursts with Leech Bolts (each hit gives Warmth)
				# rather than spend it on the channel.
				if sk.channel != "":
					sk.end_channel("bot")
				sk.hold_channel = false
				if not hero.is_busy():
					sk.cast("leech_bolt")
			elif sk.channel == "" and hero.warmth >= 8.0 and not hero.is_busy():
				hero.path = PackedVector3Array()
				sk.hold_channel = true
				sk.cast("open_vein")
			elif sk.channel == "" and hero.warmth < 8.0 and not hero.is_busy():
				sk.cast("leech_bolt")
		if sk.channel != "":
			chan_s += 1.0 / 60.0
		if hero.life < hero.max_life() * 0.5 and hero.state.belt.has("blood") and drink_cd <= 0.0 and hero.drink(hero.state.belt.find("blood")):
			potions += 1
			drink_cd = 2.0
		if hero.warmth < 10.0 and hero.state.belt.has("warmth") and drink_cd <= 0.0 and hero.drink(hero.state.belt.find("warmth")):
			potions += 1
			drink_cd = 2.0
		drink_cd -= 1.0 / 60.0
		await frames(1)
	sk.hold_channel = false
	sk.end_channel("done")
	var won := not boss.alive
	var tk := took.keys()
	tk.sort()
	print("SUMMARY won=%d dead=%d t=%.1f potions=%d hp_pct=%.0f boss_pct=%.0f phase=%d %s" % [int(won), int(not hero.alive), fight_t, potions,
		100.0 * hero.life / hero.max_life(), 100.0 * boss.health / boss.max_health, brain.phase,
		" ".join(tk.map(func(k: String) -> String: return "%s=%.0f" % [k, float(took[k])]))])
	for e: Dictionary in brain.log:
		print("LOG %s p%d t=%.2f %s" % [e.move, int(e.phase), float(e.start), str((e.hits as Array).map(func(h: Dictionary) -> String: return "%.2f:%s@%.2f" % [float(h.share), h.landed, float(h.at)]))])
	print("FEASTS ", brain.feasts)
	check(won and brain.resets == 0, "the level 10 reference build beats Skarrow (%.1f s, Open Vein %.0f s, %d potions, %d rolls, %d Thralls raised, %.0f s stepping out, %d resets; hero %.0f life left)" % [fight_t, chan_s, potions, rolls, raised, walk_s, brain.resets, hero.life])
	check(fight_t >= 120.0 and fight_t <= 330.0, "in about the plan's time (§7: 193 s, band 2.5-4 min; the bot stepped out %.0f%% of the fight): %.1f s" % [100.0 * walk_s / maxf(1.0, fight_t), fight_t])
	# --- Every move, its clip, its band, its tell ---
	var seen := {}
	for e: Dictionary in brain.log:
		seen[e.move] = int(seen.get(e.move, 0)) + 1
	for id: String in MOVES:
		check(seen.has(id), "move used: %s (%d times)" % [id, int(seen.get(id, 0))])
	var clip_ok := true
	var clip_bad := ""
	for id: String in clips:
		if not str(CLIPS.get(id, "")).split(" ").has(clips[id]):
			clip_ok = false
			clip_bad += " %s:%s" % [id, clips[id]]
	check(clip_ok and clips.size() >= MOVES.size(), "each move starts its own clip (%s)" % (clip_bad if clip_bad != "" else "all %d" % clips.size()))
	var band_ok := true
	var tell_ok := true
	var worst := ""
	var big: Array[float] = []
	var cap_ok := true
	for e: Dictionary in brain.log:
		var hits: Array = e.hits
		var total := 0.0
		var starts: Array = e.get("tell_starts", [])
		for i in hits.size():
			var h: Dictionary = hits[i]
			var share := float(h.share)
			total += float(h.dealt)
			if BANDS.has(e.move) and i < (BANDS[e.move] as Array).size() and not near(share, float(BANDS[e.move][i])):
				band_ok = false
			var start := float(starts[i]) if i < starts.size() else float(e.start)
			var lead := float(h.at) - start
			var need := 0.9 if share >= 0.25 else (0.6 if share >= 0.15 else 0.0)
			if lead + 0.02 < need:
				tell_ok = false
				worst = "%s %.2f s < %.2f" % [e.move, lead, need]
			if share >= 0.25 and bool(h.landed):
				big.append(float(h.at))
		if total > 0.5 + 0.001:
			cap_ok = false
	check(band_ok, "each blow is its share of R(11) (§7 x0.9): swipe and hurls 16.2%, slam 27%, roar 9% a tick, triple slam 22.5%, ceiling 18%, grab 40.5%")
	check(tell_ok, "every 15%%+ blow comes at least 0.6 s after its tell begins, every 25%%+ at least 0.9 s (%s)" % (worst if worst != "" else "all"))
	check(cap_ok, "no move takes over 50% of R(L) in all (the roar's 4 ticks: 40%; the triple slam stops at 50%)")
	big.sort()
	var close := false
	for i in range(1, big.size()):
		if big[i] - big[i - 1] < 1.0:
			close = true
	check(not close, "no two 25%%+ blows within 1.0 s (%d of them landed)" % big.size())
	check(brain.max_idle <= 2.5, "no idle gap over 2.5 s while fighting (longest %.2f s)" % brain.max_idle)
	var three := false
	for i in range(2, brain.history.size()):
		if brain.history[i] == brain.history[i - 1] and brain.history[i] == brain.history[i - 2]:
			three = true
	check(not three and brain.history.size() >= 30, "no move three times in a row (%d moves)" % brain.history.size())
	# --- Phases ---
	var tells_same := true
	for e: Dictionary in brain.log:
		if not near(float(e.tell), float(brain.data.moves[e.move].tell)):
			tells_same = false
	check(brain.phase == 3 and near(p3_speed, 3.6 * 1.2, 0.01), "the frenzy below 30%%: +20%% move speed (%.2f m/s)" % p3_speed)
	check(tells_same, "speed and phases never shorten a tell (§7 rule 4)")
	var calls := brain.log.filter(func(e: Dictionary) -> bool: return e.move == "hollow_call" and not (e.hits as Array).is_empty()).size()
	var adds := brain.summoned.filter(func(e) -> bool: return not is_instance_valid(e) or (e as Enemy).summoned)
	check(brain.summoned.size() == 6 * calls and adds.size() == brain.summoned.size(), "each Hollow Call brings 6 Leeched (%d calls, %d Leeched)" % [calls, brain.summoned.size()])
	check(hero.state.kills == call_kills0 + 1, "the Leeched count for no potion refill: only Skarrow's kill counted")
	var call_gaps_ok := true
	var last_call := -1.0
	for e: Dictionary in brain.log:
		if e.move == "hollow_call":
			if last_call >= 0.0 and float(e.start) - last_call < 25.0 - 0.05:
				call_gaps_ok = false
			last_call = float(e.start)
	check(call_gaps_ok, "the calls come 25 s apart or more")
	# --- The body: belly, slows, the grab, feasts, light hits and the stagger ---
	check(belly_max >= 1.5, "the belly swells for the Belly Roar (the belly bone at %.2fx)" % belly_max)
	check(slowed, "the hero was slowed (the roar's frost or the cracked ice)")
	# Why a grab did or did not hold (the check itself is unchanged): each grab he began, the hero's life share then, and
	# whether the bot took it on purpose (it takes the first one he can survive with a tenth of his life to spare). Each
	# entry: when, his life then - the blow's share of his life, taken or dodged.
	var grabs: Array[String] = []
	for i in brain.log.size():
		if brain.log[i].move == "grab":
			grabs.append("%.0fs:%s:%s" % [float(brain.log[i].start), str(grab_life.get(i + 1, "?")), "taken" if taken.get(i + 1, false) is String else "dodged"])
	check(brain.leash.leashes == 0, "he never leashes during the fight (BossLeash: the hall is 39 x 52 m; leashes %d)" % brain.leash.leashes)
	check(held_seen and hidden_ok and hero.times_held >= 1 and not hero.held, "the grab held the hero %d times, hidden and pinned to the hand, and let him go (grabs: %s)" % [hero.times_held, ", ".join(grabs)])
	var results := {}
	for f: Dictionary in brain.feasts:
		results[f.result] = int(results.get(f.result, 0)) + 1
	check(not brain.feasts.is_empty() and (results.has("damage") or results.has("used") or results.has("burned")), "he feasted and was denied (%s)" % str(results))
	check(brain.light_hits >= 1, "light hits play the first part of the hit clip (%d)" % brain.light_hits)
	check(not results.has("damage") or brain.staggers == int(results.damage), "a feast denied by damage staggers him (%d)" % brain.staggers)
	# --- The win ---
	var boss_xp := boss.xp_value
	var boss_tc := boss.def.boss_tc
	await frames(120)
	check(hero.state.quests.get("skarrow_slain", false), "the kill is remembered (quests: skarrow_slain)")
	var xp := Rules.monster_xp(11, 1.0, 65.0, 10)
	check(near(xp, 2470.0, 0.01) and near(boss_xp, 2470.0, 0.01), "he is worth §7's 38 x 65 = 2,470 XP (%.0f)" % xp)
	check(w.loot_rolls > 0 and boss_tc == "act_boss", "he drops from the act boss's treasure class")
	check(not hero.held and brain.decal_count() == 0, "nothing left of the fight: no decal, the hero free")
	w.queue_free()
	await frames(2)

## A point `dist` from `target`, on the hero's side.
func _toward(w: Overworld, target: Vector3, from: Vector3, dist: float) -> Vector3:
	var d := _flat(from - target)
	d = d.normalized() if d.length() > 0.1 else Vector3(0, 0, 1)
	return NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, target + d * dist)

var miss := 0.0                       ## sweeps: the chance the bot ignores a move's tell
var _mrng := RandomNumberGenerator.new()
var _missed := {}                     ## log index -> ignored
var taken := {}                       ## log index -> the move the bot takes on purpose (one grab, one roar), or false
var grab_life := {}                   ## log index of each grab -> the hero's life share when it began (the report)

## Where the bot should go to be out of the move under way (INF: nothing to step out of).
func _threat(w: Overworld, brain: Skarrow, hero: Player) -> Vector3:
	if brain.move == "" or brain.move == "hollow_call" or brain.move == "feast":
		return Vector3.INF
	# The first grab and the first roar are taken on purpose (to see the hold and the frost's slow).
	var key := brain.log.size()
	if brain.move == "grab" and not taken.has(key):
		var blow := Rules.damage_taken(Rules.ref_life(brain.body.level) * float(brain.data.moves.grab.damage[0]), true, hero.state.defence(), brain.body.level)
		grab_life[key] = "%d%%-%d%%" % [int(round(100.0 * hero.life / hero.max_life())), int(round(100.0 * blow / hero.max_life()))]
		# He takes the first grab he can survive with a tenth of his life to spare (the blow as the game deals it: §7's
		# share of R(L), less his Defence; he drinks after). Until 2026-11-30 the rule was "only at 85% life or more", and
		# the fight's short branch (about 167 s, whose only grabs come at 65% and 55% life) never saw one: 3 runs in 36 failed
		# here at main a54f946 already.
		taken[key] = not taken.values().has(brain.move) and hero.life - blow >= hero.max_life() * 0.1
		if taken[key]:
			taken[key] = brain.move
	if taken.get(key, false) is String:
		return Vector3.INF
	if miss > 0.0:
		if not _missed.has(key):
			_missed[key] = _mrng.randf() < miss
		if _missed[key]:
			return Vector3.INF
	var m: Dictionary = brain.data.moves[brain.move]
	var tell := float(m.tell)
	var last := tell
	match brain.move:
		"belly_roar":
			last = tell + float(m.tick) * 3.0
		"triple_slam":
			last = float(m.gap) * 2.0 + tell
		"grab":
			last = tell
	if brain.move_t > last + 0.05:
		return Vector3.INF
	var p := hero.global_position
	if not _danger(brain, p, 0.6):
		return Vector3.INF
	# The nearest safe spot round the hero on the navmesh.
	var map := w.get_world_3d().navigation_map
	var best := Vector3.INF
	var best_d := INF
	for r: float in [3.0, 5.0, 7.5, 10.0]:
		for k in 16:
			var a := TAU * k / 16.0
			var q := NavigationServer3D.map_get_closest_point(map, p + Vector3(cos(a), 0, sin(a)) * r)
			if _flat(q - p).length() < r * 0.7 or _danger(brain, q, 1.4) or _flat(q - brain.home).length() > 17.0:
				continue
			var d := _flat(q - p).length()
			if d < best_d:
				best_d = d
				best = q
		if best != Vector3.INF:
			return best
	return best

## Seconds to the move's next blow (INF: none left).
func _next_hit(brain: Skarrow) -> float:
	var m: Dictionary = brain.data.moves[brain.move]
	var tell := float(m.tell)
	var at := INF
	match brain.move:
		"belly_roar":
			for i in 4:
				var x := tell + float(m.tick) * i
				if x >= brain.move_t:
					at = minf(at, x)
		"triple_slam":
			for i in 3:
				var x := float(m.gap) * i + tell
				if x >= brain.move_t:
					at = minf(at, x)
		_:
			if tell >= brain.move_t:
				at = tell
	return at - brain.move_t

func _danger(brain: Skarrow, p: Vector3, margin: float) -> bool:
	var m: Dictionary = brain.data.moves[brain.move]
	var b := brain.body
	match brain.move:
		"swipe":
			return brain._in_cone(p, b.radius() + float(m.reach) + 0.4 + margin, float(m.arc_deg) + 20.0)
		"two_fist_slam":
			return _flat(p - brain._to).length() <= float(m.radius) + margin
		"ice_hurl", "split_hurl", "ceiling_fall":
			for t: Vector3 in brain._targets:
				if _flat(p - t).length() <= float(m.radius) + margin:
					return true
			return false
		"belly_roar":
			return brain._in_cone(p, b.radius() + float(m.reach) + margin, float(m.arc_deg) + 10.0)
		"triple_slam":
			if _flat(p - b.global_position).length() < b.radius() + float(m.step) + float(m.radius) * 2.0 + margin:
				return true
			for t: Vector3 in brain._targets:
				if _flat(p - t).length() <= float(m.radius) + margin:
					return true
			return false
		"grab":
			return brain._in_cone(p, b.radius() + float(m.reach) + float(m.lunge) + 0.4 + margin, float(m.arc_deg) + 30.0)
	return false

static func _flat(v: Vector3) -> Vector3:
	v.y = 0.0
	return v
