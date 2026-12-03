class_name LeechwrightSkills
extends Node
## The Leechwright's M1a skills (GAME_PLAN.md §4-§5): the basic attack, Leech Bolt, Clot Shards, Raise
## Thrall and Red Mist. Holding a skill's button repeats it at its rate; a press while the hero is busy is
## buffered briefly. Aimed skills go to the locked target, else soft-aim at the nearest enemy within 30°
## and 15 m of the aim (right stick, cursor or facing). Red Mist follows the left stick (the cursor on
## keyboard and mouse), never the lock.

## The six skill slots (plan §3, owner 2026-11-28): basic (A / left mouse), core (X / right mouse) and 1-4
## (Y, RB, LT, RT / 1-4). Which skill each holds is the hero's (CharacterState.slots, set on the skill screen).
const ATTACK_ACTION := "basic_attack"

var hero: Player
var rng := RandomNumberGenerator.new()
var used := {}                        ## skill id -> times cast (tests)
var last_fail := ""
var _town_msg_ms := -100000         ## the "not in town" refusal is said at most every 2.5 s
var _ready_at := {}                   ## skill id -> time it can be cast again
var _buffer_id := ""
var _buffer_t := 0.0
var _buffer_target: Enemy
var _approach: Enemy                  ## basic attack on a clicked enemy out of reach: walk to it first
var _time := 0.0
var _held_block_t := 0.0              ## after a menu closes, held buttons wait until released
var _cast_id := 0
var _aim_target: Enemy                ## a clicked enemy the cast goes to (the basic slot on the mouse)
var _thrall_def: EnemyDef = preload("res://data/enemies/thrall.tres")
var _wailer_def: EnemyDef = preload("res://data/enemies/wailer.tres")   ## M4b: Raise Wailer (the Rime-Caller's rig, tinted red)
# M4b: Spine Wall's walls standing ({body, left, tick_acc, a, b, half_t, cast, rank}); tests read them.
var walls: Array[Dictionary] = []
# Red Slush's pools standing ({node, mat, at, left, time}); tests read them. All pools burn on one 0.5 s clock.
var pools: Array[Dictionary] = []
var slush_ticks := 0                  ## enemy ticks Red Slush dealt (tests)
var _slush_acc := 0.0
# Gorge's feasts under way ({thrall, corpse (id), pos, t, eating}); tests read them.
var feasts: Array[Dictionary] = []
var feasts_eaten := 0                 ## corpses eaten (tests)
var last_hits := 0                    ## enemies the last area skill hit (Heartburst, Red Thaw; tests)
var wall_hits := 0                    ## Spine Wall ticks that landed (tests)
# Open Vein (M2): a channel. It runs while its button is held (or hold_channel, for tests and captures).
var channel := ""                     ## the skill being channelled ("" = none)
var channel_target: Enemy
var channel_time := 0.0               ## s this channel has run
var channel_ticks := 0
var channel_damage := 0.0             ## dealt, healed and spent this channel (tests read them)
var channel_healed := 0.0
var channel_warmth := 0.0
var channel_end_reason := ""
var hold_channel := false             ## tests, captures and the bench hold the channel without a button
var _channel_acc := 0.0
var _channel_cast := -1

func _ready() -> void:
	rng.randomize()

func rank(id: String) -> int:
	return hero.state.rank(id)

func can_use(id: String) -> bool:
	if id == "basic_attack":
		return true
	return id != "" and rank(id) > 0

func cost(id: String) -> float:
	var s := GameData.skill(id)
	if s.is_empty():
		return 0.0
	if id == "red_mist":
		var cut := 1.0 - clampf(hero.state.mod("mist_cost_cut") / 100.0, 0.0, 1.0) if hero and hero.state else 1.0   # C1: Sunless Path
		return Rules.scaled(float(s.cost), float(s.get("cost_per_rank", 0.0)), rank(id), float(s.get("cost_min", 0.0))) * cut
	return float(s.get("cost", 0.0))

func cooldown_left(id: String) -> float:
	return maxf(0.0, float(_ready_at.get(id, 0.0)) - _time)

func request(id: String, target: Enemy = null) -> void:
	if id == "":
		return
	_buffer_id = id
	_buffer_t = Tuning.input_buffer
	_buffer_target = target
	if id == "basic_attack" and target:
		_approach = target

## Held buttons are ignored until `time` passes and they are released (the A or B that closed a menu must
## not attack or raise a Thrall).
func block_held(time := 0.25) -> void:
	_held_block_t = time
	_buffer_id = ""

func _any_held() -> bool:
	for action: String in CharacterState.SLOT_ACTIONS:
		if Input.is_action_pressed(action):
			return true
	return false

## The skill on the slot an action presses.
func slot_skill(action: String) -> String:
	return hero.state.slot_skill(action)

## Called by the hero every physics tick.
func tick(delta: float) -> void:
	_time += delta
	_tick_walls(delta)
	_tick_mist_trails(delta)
	_tick_pools(delta)
	_tick_feasts(delta)
	if channel != "":
		_tick_channel(delta)
		return
	if _held_block_t > 0.0:
		_held_block_t -= delta
		if _held_block_t <= 0.0 and _any_held():
			_held_block_t = 0.05   # still held: wait for the release
		return
	if hero.is_busy():
		_buffer_t -= delta
		if _buffer_t <= 0.0:
			_buffer_id = ""
		return
	# Held buttons repeat at the skill's rate (not while a menu has the buttons).
	if not hero.input_locked:
		if Input.is_action_pressed(ATTACK_ACTION) and _buffer_id == "" and not hero.near_interactable():
			request(slot_skill(ATTACK_ACTION))
		for action: String in CharacterState.SLOT_ACTIONS:
			if action != ATTACK_ACTION and slot_skill(action) != "" and Input.is_action_pressed(action) and _buffer_id == "":
				request(slot_skill(action))
	if _buffer_id == "":
		return
	if cooldown_left(_buffer_id) > 0.0:
		_buffer_t -= delta
		if _buffer_t <= 0.0:
			_buffer_id = ""
		return
	var id := _buffer_id
	# The buffered target may have died and been freed while the skill waited (a cooldown or the walk to it).
	var target: Enemy = _buffer_target if is_instance_valid(_buffer_target) else null
	if id == "basic_attack" and _approach and is_instance_valid(_approach) and _approach.alive:
		if _reach_to(_approach) > Tuning.basic_attack_range:
			return   # still walking to it (approach_move)
	_buffer_id = ""
	cast(id, target)

## While walking to a clicked enemy for a basic attack, the hero heads for it.
func approach_move(move: Vector3) -> Vector3:
	if _approach == null:
		return move
	if move != Vector3.ZERO:
		# The stick (or a click on the ground) takes over: forget the clicked enemy.
		_approach = null
		if _buffer_id == "basic_attack":
			_buffer_id = ""
		return move
	if not is_instance_valid(_approach) or not _approach.alive:
		_approach = null
		return move
	if _reach_to(_approach) <= Tuning.basic_attack_range:
		return Vector3.ZERO
	var to := _approach.global_position - hero.global_position
	to.y = 0.0
	return to.normalized()

func _reach_to(e: Enemy) -> float:
	return hero.global_position.distance_to(e.global_position) - e.radius()

## Casts a skill now. Returns true if it went off.
func cast(id: String, target: Enemy = null) -> bool:
	last_fail = ""
	if not hero.alive or not can_use(id):
		last_fail = "unusable"
		return false
	if hero.mode == Player.Mode.DODGING or hero.mode == Player.Mode.MISTING or hero.held:
		last_fail = "busy"
		return false
	if cooldown_left(id) > 0.0:
		last_fail = "cooldown"
		return false
	if hero.in_town:
		# Owner 2026-11-30 (Diablo II's towns): no attacks or skills; moving, dodging, potions, people and menus still work.
		last_fail = "town"
		var now := Time.get_ticks_msec()
		if now - _town_msg_ms > 2500:
			_town_msg_ms = now
			hero.message.emit(GameData.text("msg_not_in_town"))
		return false
	var ok := false
	_aim_target = target if target and is_instance_valid(target) and target.alive else null
	match id:
		"basic_attack": ok = _basic_attack(target)
		"leech_bolt": ok = _leech_bolt()
		"clot_shards": ok = _clot_shards()
		"raise_thrall": ok = _raise_thrall()
		"red_mist": ok = _red_mist()
		"open_vein": ok = _open_vein()
		"heartburst": ok = _heartburst()
		"clot_shell": ok = _clot_shell()
		"spine_wall": ok = _spine_wall()
		"red_thaw": ok = _red_thaw()
		"raise_wailer": ok = _raise_minion("raise_wailer", _wailer_def)
		"red_slush": ok = _red_slush()
		"gorge": ok = _gorge()
	if ok:
		var rate := float(GameData.basic_attack().rate) if id == "basic_attack" else float(GameData.skill(id).get("rate", 2.0)) * (1.0 + hero.state.cast_speed())
		_ready_at[id] = _time + 1.0 / rate
		used[id] = int(used.get(id, 0)) + 1
		_cast_id += 1
	return ok

# --- Aim ------------------------------------------------------------------------------------------

## [direction, target or null]: the lock, else soft-aim near the aim direction, else the aim direction.
func aim(range_m: float) -> Array:
	if _aim_target and is_instance_valid(_aim_target) and _aim_target.alive:
		return [_flat(_aim_target.global_position - hero.global_position), _aim_target]
	var lock := hero.lock_target
	if lock and is_instance_valid(lock) and lock.alive:
		return [_flat(lock.global_position - hero.global_position), lock]
	var base := hero.facing
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down", 0.3)
	var cursor := Vector3.INF
	if stick != Vector2.ZERO and hero.rig:
		base = hero.rig.stick_to_ground(stick)
	elif hero.uses_cursor():
		cursor = hero.cursor_point()
		if cursor != Vector3.INF and _flat(cursor - hero.global_position).length() > 0.01:
			base = _flat(cursor - hero.global_position)
	var best: Enemy = null
	var best_d := INF
	var cone := cos(deg_to_rad(Tuning.soft_aim_angle_deg))
	var r := minf(Tuning.soft_aim_range, range_m)
	if hero.crowd:
		for e in hero.crowd.enemies:
			var to := e.global_position - hero.global_position
			to.y = 0.0
			var d := to.length()
			if d > r or d < 0.01 or to.normalized().dot(base) < cone:
				continue
			if d < best_d:
				best_d = d
				best = e
	if best:
		return [_flat(best.global_position - hero.global_position), best]
	return [base, null]

static func _flat(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.0001 else Vector3.FORWARD

# --- Skills ---------------------------------------------------------------------------------------

## Basic attack: the main-hand weapon's damage (a Gutting Lancet: 2-5) x (1 + enhanced %) + "adds fire", then
## Strength % and matching "+% damage" (§4.2's attack hit), 1.5 a second, +1 Warmth a hit.
func _basic_attack(target: Enemy) -> bool:
	var ba := GameData.basic_attack()
	var victim: Enemy = null
	if target and is_instance_valid(target) and target.alive and _reach_to(target) <= Tuning.basic_attack_range + 0.3:
		victim = target
	var a := aim(Tuning.basic_attack_range + 1.0)
	var dir: Vector3 = a[0]
	if victim == null and a[1] and _reach_to(a[1]) <= Tuning.basic_attack_range:
		victim = a[1]
	if victim == null and hero.crowd:
		var arc := cos(deg_to_rad(Tuning.basic_attack_arc_deg * 0.5))
		for e in hero.crowd.hostiles_near(hero.global_position, Tuning.basic_attack_range + 0.6):
			if _reach_to(e) <= Tuning.basic_attack_range and _flat(e.global_position - hero.global_position).dot(dir) >= arc:
				victim = e
				break
	if victim:
		dir = _flat(victim.global_position - hero.global_position)
	_approach = null
	hero.face_toward(dir)
	hero.begin_cast(Tuning.attack_root_time)
	hero.play_action(&"attack", 1.4)
	_sfx("basic_swing")
	if victim:
		_sfx("basic_hit")
		var st := hero.state
		var w := st.weapon_damage()
		var enh := (st.weapon().enhanced_damage() / 100.0) if st.weapon() else 0.0
		var flat := rng.randf_range(st.mod("adds_fire_min"), st.mod("adds_fire_max")) + rng.randf_range(st.mod("adds_physical_min"), st.mod("adds_physical_max"))
		var dmg := Rules.attack_hit(rng.randf_range(w.x, w.y), st.stat("strength"), enh, flat, 0.0, st.attack_gear())
		_deal(victim, dmg, -1, "physical")
		hero.gain_warmth(float(ba.get("warmth_on_hit", 1)))
	return true

## Leech Bolt: a red-steam bolt, 22 m, 6–10 Blood (+18% a rank), +2 Warmth on hit, free.
func _leech_bolt() -> bool:
	var s := GameData.skill("leech_bolt")
	var a := aim(float(s.range))
	_shoot_pose(a[0])
	var r := rank("leech_bolt")
	var dmg: Array = s.damage
	var cid := _cast_id
	var gear := hero.state.spell_gear(str(s.get("type", "blood")))
	var syn := hero.state.synergy("leech_bolt")              # +6% a placed Open Vein point (§5)
	# The Last Wick (unique vessel): Leech Bolt splits into 3 bolts at 60% each.
	var split := hero.state.mod("leech_bolt_split") > 0.0
	var share := float(GameData.items().uniques.the_last_wick.split_share) if split else 1.0
	var on_hit := func(shot: Projectiles.Shot, e: Enemy) -> void:
		var d := Rules.spell_hit(rng.randf_range(float(dmg[0]), float(dmg[1])), float(s.per_rank), r, syn, gear) * share
		var killed := _deal(e, d, cid, "blood")
		hero.gain_warmth(float(s.get("warmth_on_hit", 2)))       # Warmth at the hit; the wisp only shows it
		if hero.feel():
			hero.feel().impact(e, shot.dir, killed, true)
	var n := int(GameData.items().uniques.the_last_wick.split_count) if split else 1
	var f := hero.feel()
	var speed := Tuning.bolt_speed_feel if Tuning.combat_feel else Tuning.projectile_speed
	if f:
		f.play("bolt_cast", 0.08)
		f.cast_flash(a[0])
	for i in n:
		var ang := 0.0 if n == 1 else lerpf(-0.26, 0.26, float(i) / (n - 1))
		var pierce := hero.state.mod("leech_bolt_pierce") > 0.0     # C1: Varn's Letting Kit, full: pierces once
		var shot := hero.projectiles.fire("leech_bolt", hero.global_position, (a[0] as Vector3).rotated(Vector3.UP, ang), speed, float(s.range), 0.3, pierce, {}, on_hit)
		if pierce:
			shot.max_hits = 2
	return true

## The sheet's Leech Bolt numbers: [min, max, gear multiplier] (§4.2; the multiplier is "1.05" with a Plain
## Gutting Lancet, "1.20" with an average Banked Fire).
func leech_bolt_sheet() -> Array:
	var s := GameData.skill("leech_bolt")
	var gear := hero.state.spell_gear(str(s.get("type", "blood")))
	var r := rank("leech_bolt")
	var syn := hero.state.synergy("leech_bolt")
	return [Rules.spell_hit(float(s.damage[0]), float(s.per_rank), r, syn, gear), Rules.spell_hit(float(s.damage[1]), float(s.per_rank), r, syn, gear), 1.0 + gear]

# --- Open Vein (M2) -------------------------------------------------------------------------------

## Open Vein's Blood damage a second at the hero's rank (§5: 24 a second, +16% a rank, +5% a placed Leech Bolt
## point, then §4.2's gear bracket).
func open_vein_dps() -> float:
	var s := GameData.skill("open_vein")
	return Rules.spell_hit(float(s.dps), float(s.per_rank), rank("open_vein"), hero.state.synergy("open_vein"),
			hero.state.spell_gear(str(s.get("type", "blood"))))

## Open Vein: a beam on one target within 12 m that drains it while the button is held. Each tick (0.25 s) deals
## a tick's share of the damage, heals the hero 10% of it and spends a tick's share of 4 Warmth a second.
func _open_vein() -> bool:
	var s := GameData.skill("open_vein")
	var tick := float(s.get("tick", 0.25))
	if hero.warmth + 0.001 < float(s.cost_per_s) * tick and not hero.debug_god:
		last_fail = "warmth"
		hero.message.emit(GameData.text("msg_no_warmth"))
		return false
	var t := _vein_target(null)
	if t == null:
		last_fail = "target"
		return false
	channel = "open_vein"
	channel_target = t
	channel_time = 0.0
	channel_ticks = 0
	channel_damage = 0.0
	channel_healed = 0.0
	channel_warmth = 0.0
	channel_end_reason = ""
	_channel_acc = tick           # the first tick lands at once
	_channel_cast = _cast_id
	hero.face_toward(_flat(t.global_position - hero.global_position))
	hero.hold_root(0.2)
	hero.play_action(&"channel", 1.0)
	if hero.beam():
		hero.beam().start(t)
	if hero.feel():
		hero.feel().play("open_vein")
	_channel_step(0.0)
	return channel != ""

## The target the beam takes: the lock or soft-aim within 12 m, else the nearest hostile in front within 12 m.
func _vein_target(exclude: Enemy) -> Enemy:
	var range_m := float(GameData.skill("open_vein").range)
	var a := aim(range_m)
	var t: Enemy = a[1]
	if t and t != exclude and t.alive and _flat_dist(t.global_position, hero.global_position) <= range_m:
		return t
	var best: Enemy = null
	var best_d := INF
	var dir: Vector3 = a[0]
	if hero.crowd:
		for e in hero.crowd.hostiles_near(hero.global_position, range_m):
			if e == exclude or not e.alive:
				continue
			var d := _flat_dist(e.global_position, hero.global_position)
			if d > 0.5 and _flat(e.global_position - hero.global_position).dot(dir) < 0.5:
				continue
			if d < best_d:
				best_d = d
				best = e
	return best

## True while the channel's button (any slot holding the skill) is down, or a test holds it.
func channel_held() -> bool:
	if hold_channel:
		return true
	if hero.input_locked:
		return false
	for action: String in CharacterState.SLOT_ACTIONS:
		if slot_skill(action) == channel and Input.is_action_pressed(action):
			return true
	if slot_skill(ATTACK_ACTION) == channel and Input.is_action_pressed("move_click"):
		return true
	return false

func _tick_channel(delta: float) -> void:
	if not hero.alive or hero.mode == Player.Mode.DODGING or hero.mode == Player.Mode.MISTING:
		end_channel("interrupted")
		return
	if not channel_held():
		end_channel("released")
		return
	channel_time += delta
	hero.hold_root(0.2)
	_channel_step(delta)

func _channel_step(delta: float) -> void:
	var s := GameData.skill(channel)
	var tick := float(s.get("tick", 0.25))
	var range_m := float(s.range)
	_channel_acc += delta
	var t := channel_target
	if t == null or not is_instance_valid(t) or not t.alive or _flat_dist(t.global_position, hero.global_position) > range_m:
		t = _vein_target(t if t and is_instance_valid(t) else null)
		if t == null:
			end_channel("no target")
			return
		channel_target = t
		if hero.beam():
			hero.beam().start(t)
	hero.face_toward(_flat(t.global_position - hero.global_position))
	while _channel_acc >= tick - 0.0001 and channel != "":
		_channel_acc -= tick
		var cost_tick := float(s.cost_per_s) * tick
		if hero.warmth + 0.001 < cost_tick and not hero.debug_god:
			hero.message.emit(GameData.text("msg_no_warmth"))
			end_channel("warmth")
			return
		if not hero.debug_god:
			hero.warmth -= cost_tick
		channel_warmth += cost_tick
		var dmg := open_vein_dps() * tick
		hero.in_combat()
		var killed := hero.crowd.damage_enemy(t, dmg, hero)      # a beam tick is not a hit: no hit-stop
		channel_ticks += 1
		channel_damage += dmg
		var heal := 0.0 if t.affixes.has("heatless") else dmg * float(s.heal_share) * (1.0 + hero.state.mod("open_vein_heal") / 100.0)   # M4a: Heatless cannot be drained; C1: Varn's Kit heals 5% more
		hero.life = minf(hero.max_life(), hero.life + heal)
		channel_healed += heal
		if hero.beam():
			hero.beam().on_tick(t, killed)
		if killed:
			if hero.feel():
				hero.feel().impact(t, _flat(t.global_position - hero.global_position), true, false)
			t = _vein_target(t)
			if t == null:
				end_channel("no target")
				return
			channel_target = t
			if hero.beam():
				hero.beam().start(t)

func end_channel(reason := "") -> void:
	if channel == "":
		return
	channel = ""
	channel_target = null
	channel_end_reason = reason
	if hero.beam():
		hero.beam().stop()
	hero.release_root(0.05)

## The sheet's Open Vein line: [damage a second, heal a second, Warmth a second, gear multiplier].
func open_vein_sheet() -> Array:
	var s := GameData.skill("open_vein")
	var dps := open_vein_dps()
	return [dps, dps * float(s.heal_share), float(s.cost_per_s), 1.0 + hero.state.spell_gear("blood")]

## Clot Shards: 3 piercing shards in a 30° fan, 8–12 physical each (+16% a rank); a target is hit at most
## once per cast.
func _clot_shards() -> bool:
	var s := GameData.skill("clot_shards")
	if not hero.spend_warmth(cost("clot_shards")):
		last_fail = "warmth"
		return false
	var a := aim(Tuning.shard_range)
	_shoot_pose(a[0])
	var r := rank("clot_shards")
	var dmg: Array = s.damage
	var hits := {}
	var n := int(s.get("count", 3))
	var fan := deg_to_rad(float(s.get("fan_deg", 30.0)))
	var cid := _cast_id
	var gear := hero.state.spell_gear(str(s.get("type", "physical")))
	var syn := hero.state.synergy("clot_shards")            # M4b: +5% a placed Spine Wall point (§5)
	var on_hit := func(shot: Projectiles.Shot, e: Enemy) -> void:
		var killed := _deal(e, Rules.spell_hit(rng.randf_range(float(dmg[0]), float(dmg[1])), float(s.per_rank), r, syn, gear), cid, str(s.get("type", "physical")))
		if hero.feel():
			hero.feel().play("shards_hit", 0.1)
			hero.feel().impact(e, shot.dir, killed, false)
	_sfx("shards_cast", 0.08)
	for i in n:
		var ang := 0.0 if n == 1 else lerpf(-fan * 0.5, fan * 0.5, float(i) / (n - 1))
		var dir: Vector3 = (a[0] as Vector3).rotated(Vector3.UP, ang)
		hero.projectiles.fire("clot_shard", hero.global_position, dir, Tuning.shard_speed, Tuning.shard_range, 0.25, true, hits, on_hit)
	return true

## Raise Thrall: wakes a corpse within 10 m (the nearest to where you aim) as a Thrall. Count by rank
## (2 at rank 1); the debug minion spike raises every corpse in reach up to the hard cap of 16.
func _raise_thrall() -> bool:
	return _raise_minion("raise_thrall", _thrall_def)

## How many minions of a skill the hero may have at its rank (§5's count tables), and how many he has.
func minion_limit(skill_id: String) -> int:
	var s := GameData.skill(skill_id)
	var limit := Rules.thrall_count(rank(skill_id), s.get("count_by_rank", []))
	if skill_id == "raise_thrall":
		limit += int(hero.state.mod("thrall_max"))   # C1: Throat-Torc
	if Tuning.thrall_debug_full and skill_id == "raise_thrall":
		limit = Tuning.thrall_cap
	return mini(limit, Tuning.thrall_cap)

func minion_count(skill_id: String) -> int:
	var want := _thrall_def.id if skill_id == "raise_thrall" else _wailer_def.id
	var n := 0
	if hero.crowd:
		for a in hero.crowd.allies:
			if a.def.id == want:
				n += 1
	return n

## Raise Thrall and Raise Wailer (§5): a corpse within 10 m of the hero (the nearest to where you aim) rises as the
## skill's minion. Each skill keeps its own count by rank; all minions together never pass the hard cap of 16.
func _raise_minion(skill_id: String, d: EnemyDef) -> bool:
	var crowd := hero.crowd
	if crowd == null or crowd.corpses == null:
		return false
	var r := rank(skill_id)
	var limit := minion_limit(skill_id)
	if minion_count(skill_id) >= limit or crowd.thrall_count() >= Tuning.thrall_cap:
		last_fail = "max"
		hero.message.emit(GameData.text("msg_minions") % [GameData.text(d.name_id), minion_count(skill_id), limit])
		return false
	var a := aim(Tuning.raise_radius)
	var aim_point: Vector3 = hero.global_position + (a[0] as Vector3) * 4.0
	var idx := _corpse_near(aim_point)
	if idx < 0:
		last_fail = "corpse"
		hero.message.emit(GameData.text("msg_no_corpse"))
		return false
	if not hero.spend_warmth(cost(skill_id)):
		last_fail = "warmth"
		return false
	hero.face_toward(a[0])
	hero.begin_cast(Tuning.cast_root_time * 1.5)
	_pose(skill_id, 0.8)
	var raised := 0
	_sfx("raise_thrall" if skill_id == "raise_thrall" else "raise_wailer", 0.05)
	while idx >= 0 and minion_count(skill_id) < limit and crowd.thrall_count() < Tuning.thrall_cap:
		var c := crowd.corpses.take(idx)
		var t := crowd.spawn_minion(d, c.pos, hero.state.level, r, skill_id)
		var md := hero.state.mod("minion_damage") / 100.0      # "+% minion damage" (§4.2: your "+% damage" does not reach them)
		if md != 0.0:
			t.hit_roll *= 1.0 + md
			t.hit_damage *= 1.0 + md
		if hero.feedback:
			hero.feedback.burst(c.pos)
		raised += 1
		if not Tuning.thrall_debug_full:
			break
		idx = _corpse_near(aim_point)
	return raised > 0

## The corpse within 10 m of the hero nearest to the aim point.
func _corpse_near(aim_point: Vector3) -> int:
	var corpses := hero.crowd.corpses
	var best := -1
	var best_d := INF
	for i in corpses.records.size():
		if corpses.records[i].get("claimed", false):
			continue                  # a Thrall is walking to it to eat it (Gorge)
		var p: Vector3 = corpses.records[i].pos
		if _flat_dist(p, hero.global_position) > Tuning.raise_radius:
			continue
		var d := _flat_dist(p, aim_point)
		if d < best_d:
			best_d = d
			best = i
	return best

static func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

## Red Mist: become blood steam, 9 m (+0.2 a rank, up to 13 m) in 0.25 s through enemies along the left
## stick or towards the cursor (or facing; never the lock); 3–5 Blood and a 20% slow to those passed. Walls stop it.
func _red_mist() -> bool:
	var s := GameData.skill("red_mist")
	var r := rank("red_mist")
	var dir := hero.movement_direction()
	if not hero.spend_warmth(cost("red_mist")):
		last_fail = "warmth"
		return false
	var dist := Rules.scaled(float(s.range), float(s.get("range_per_rank", 0.0)), r, 0.0, float(s.get("range_max", 13.0)))
	var from := hero.global_position + Vector3.UP
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * dist, Player.WORLD_MASK)
	var hit := hero.get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		dist = maxf(0.0, from.distance_to(hit.position) - 0.6)
	var map := hero.get_world_3d().navigation_map
	var end := hero.global_position + dir * dist
	var on_mesh := NavigationServer3D.map_get_closest_point(map, end)
	if Vector2(on_mesh.x - end.x, on_mesh.z - end.z).length() < 1.5:
		end = Vector3(on_mesh.x, hero.global_position.y, on_mesh.z)
	hero.start_mist(end, float(s.get("time", 0.25)))
	_sfx("red_mist", 0.06)
	return true

## C1: Weeping Hood. Red Mist's path stays as a trail of half-frozen blood for `Tuning.mist_trail_s` s; enemies in it
## (within 1.2 m of the path) are slowed by `Tuning.mist_trail_slow`.
var mist_trails: Array = []           ## [a: Vector3, b: Vector3, time left]
var mist_trail_slows := 0             ## tests

func _tick_mist_trails(delta: float) -> void:
	for i in range(mist_trails.size() - 1, -1, -1):
		var tr: Array = mist_trails[i]
		tr[2] = float(tr[2]) - delta
		if float(tr[2]) <= 0.0:
			mist_trails.remove_at(i)
			continue
		if hero.crowd == null:
			continue
		var a: Vector3 = tr[0]
		var b: Vector3 = tr[1]
		for e: Enemy in hero.crowd.hostiles_near((a + b) * 0.5, a.distance_to(b) * 0.5 + 2.0):
			if Geometry3D.get_closest_point_to_segment(Vector3(e.global_position.x, a.y, e.global_position.z), a, b).distance_to(Vector3(e.global_position.x, a.y, e.global_position.z)) <= 1.2 + e.radius():
				e.apply_slow(Tuning.mist_trail_slow, 0.3)
				mist_trail_slows += 1

## C1: the Weeping Hood. Called once as a mist ends: it leaves one slowing trail along the whole path.
func mist_trail() -> void:
	var seg: Array = hero.mist_segment()
	var a: Vector3 = seg[0]
	var b: Vector3 = seg[1]
	if hero.state.mod("mist_trail") <= 0.0 or a.distance_to(b) <= 0.1:
		return
	mist_trails.append([a, b, Tuning.mist_trail_s])
	if hero.feedback:
		hero.feedback.ring(b, 1.2, Tuning.mist_trail_s, Color(0.55, 0.05, 0.08, 0.7))

## Called while misting: enemies the mist passes through (within 1.2 m of its path) are hit once.
func mist_sweep(hits: Dictionary) -> void:
	var s := GameData.skill("red_mist")
	var seg: Array = hero.mist_segment()
	var a: Vector3 = seg[0]
	var b: Vector3 = seg[1]
	var ab := b - a
	ab.y = 0.0
	var len2 := ab.length_squared()
	var dmg: Array = s.damage
	for e: Enemy in hero.crowd.enemies.duplicate():
		if hits.has(e):
			continue
		var ap := e.global_position - a
		ap.y = 0.0
		var t := clampf(ap.dot(ab) / len2, 0.0, 1.0) if len2 > 0.0001 else 0.0
		var closest := a + ab * t
		if Vector2(closest.x - e.global_position.x, closest.z - e.global_position.z).length() <= 1.2 + e.radius():
			hits[e] = true
			e.apply_slow(float(s.get("slow", 0.2)), Tuning.red_mist_slow_time)
			_deal(e, Rules.spell_hit(rng.randf_range(float(dmg[0]), float(dmg[1])), float(s.get("per_rank", 0.0)), rank("red_mist"), 0.0, hero.state.spell_gear("blood")))

# --- M4b: the rest of the first-playable ten ------------------------------------------------------------

## Plays the hero clip a skill names (§5's C1-C7, data "anim": burst, ground, raise, buff), else the cast clip.
func _pose(skill_id: String, speed := 1.0) -> void:
	var clip := StringName(str(GameData.skill(skill_id).get("anim", "cast")))
	if not hero.play_clip_in(clip, Player.ONE_SHOT / maxf(0.25, speed)):
		hero.play_action(&"cast", speed)

## Heartburst (§5): a 6 m blast round the hero, 12-18 Blood each (+15% a rank, +6% a placed Leech Bolt point), +2 Warmth
## for each enemy hit (up to 20).
func heartburst_hit(roll: float) -> float:
	var s := GameData.skill("heartburst")
	return Rules.spell_hit(roll, float(s.per_rank), rank("heartburst"), hero.state.synergy("heartburst"), hero.state.spell_gear("blood"))

func _heartburst() -> bool:
	var s := GameData.skill("heartburst")
	if not hero.spend_warmth(cost("heartburst")):
		last_fail = "warmth"
		return false
	hero.begin_cast(Tuning.cast_root_time * 1.3)
	_pose("heartburst", 1.0)
	_sfx("heartburst", 0.06)
	var radius := float(s.radius)
	if hero.feedback:
		hero.feedback.ring(hero.global_position, radius, 0.35, Color(0.85, 0.08, 0.1, 0.7))
		hero.feedback.burst(hero.global_position)
	var dmg: Array = s.damage
	var cid := _cast_id
	var n := 0
	for e: Enemy in hero.crowd.hostiles_near(hero.global_position, radius + 0.5):
		if _flat_dist(e.global_position, hero.global_position) - e.radius() > radius:
			continue
		n += 1
		var killed := _deal(e, heartburst_hit(rng.randf_range(float(dmg[0]), float(dmg[1]))), cid, "blood")
		if hero.feel():
			hero.feel().impact(e, _flat(e.global_position - hero.global_position), killed, false)
	last_hits = n
	hero.gain_warmth(minf(float(s.warmth_max), float(s.warmth_per_hit) * n))
	return true

## Clot Shell (§5): absorbs 20 damage (+12 a rank) for 20 s; no slows while it holds. A new cast replaces the shell.
func clot_shell_absorb() -> float:
	var s := GameData.skill("clot_shell")
	return (float(s.absorb) + float(s.absorb_per_rank) * maxi(0, rank("clot_shell") - 1)) * (1.0 + hero.state.synergy("clot_shell"))

func _clot_shell() -> bool:
	var s := GameData.skill("clot_shell")
	if not hero.spend_warmth(cost("clot_shell")):
		last_fail = "warmth"
		return false
	hero.begin_cast(Tuning.cast_root_time)
	_pose("clot_shell", 1.2)
	_sfx("clot_shell", 0.05)
	hero.set_shell(clot_shell_absorb(), float(s.time))
	return true

## Spine Wall (§5): a 6 m wall of red spikes (+0.25 m a rank) for 5 s, across the aim 5 m ahead (or at the locked
## target's feet, a ground skill, within 12 m). It blocks hostiles (their own collision layer, so the hero and his
## minions pass; an avoidance obstacle so they steer round it) and deals 14-20 physical (+14% a rank, +5% a placed
## Clot Shards point) every 0.5 s to each one touching it. The zone navmesh is not re-baked (a big zone's bake costs
## too much mid-fight): paths still cross the wall's line, the body stops them and they slide round its ends.
const LAYER_WALL := 16

func spine_wall_hit(roll: float) -> float:
	var s := GameData.skill("spine_wall")
	return Rules.spell_hit(roll, float(s.per_rank), rank("spine_wall"), hero.state.synergy("spine_wall"), hero.state.spell_gear("physical"))

func spine_wall_length() -> float:
	var s := GameData.skill("spine_wall")
	return float(s.length) + float(s.length_per_rank) * maxi(0, rank("spine_wall") - 1)

func _spine_wall() -> bool:
	var s := GameData.skill("spine_wall")
	var a := aim(float(s.range))
	var dir: Vector3 = a[0]
	var at: Vector3 = hero.global_position + dir * float(s.place)
	if a[1] and is_instance_valid(a[1]) and _flat_dist((a[1] as Enemy).global_position, hero.global_position) <= float(s.range):
		at = (a[1] as Enemy).global_position
	elif hero.uses_cursor() and hero.cursor_point() != Vector3.INF and a[1] == null:
		var c := hero.cursor_point()
		if _flat_dist(c, hero.global_position) <= float(s.range):
			at = c
	var map := hero.get_world_3d().navigation_map
	var on := NavigationServer3D.map_get_closest_point(map, at)
	if Vector2(on.x - at.x, on.z - at.z).length() > 2.0:
		last_fail = "ground"
		return false
	if not hero.spend_warmth(cost("spine_wall")):
		last_fail = "warmth"
		return false
	at = Vector3(on.x, hero.global_position.y, on.z)
	hero.face_toward(dir)
	hero.begin_cast(Tuning.cast_root_time * 1.3)
	_pose("spine_wall", 1.0)
	_sfx("spine_wall", 0.05)
	var across := Vector3(-dir.z, 0.0, dir.x)
	var half := spine_wall_length() * 0.5
	var thick := float(s.thickness)
	var body := StaticBody3D.new()
	body.name = "SpineWall%d" % _cast_id
	body.collision_layer = LAYER_WALL
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(half * 2.0, 2.0, thick)
	shape.shape = box
	shape.position.y = 1.0
	body.add_child(shape)
	var obstacle := NavigationObstacle3D.new()
	obstacle.name = "Obstacle"
	obstacle.height = 2.0
	obstacle.vertices = PackedVector3Array([Vector3(-half, 0, -thick * 0.5), Vector3(half, 0, -thick * 0.5), Vector3(half, 0, thick * 0.5), Vector3(-half, 0, thick * 0.5)])
	obstacle.avoidance_enabled = true
	body.add_child(obstacle)
	body.add_child(_wall_spikes(half * 2.0, thick))
	hero.get_parent().add_child(body)
	body.global_position = at
	body.rotation.y = atan2(across.x, across.z) - PI * 0.5
	walls.append({"body": body, "left": float(s.time), "acc": 0.0, "a": at - across * half, "b": at + across * half,
			"half_t": thick * 0.5, "cast": _cast_id, "ticks": 0})
	if hero.feedback:
		hero.feedback.burst(at)
	return true

static var _spike_mesh: PrismMesh

## The wall's look: instanced red-ice spikes along it (one MultiMesh), leaning a little either way.
func _wall_spikes(length: float, thick: float) -> MultiMeshInstance3D:
	if _spike_mesh == null:
		_spike_mesh = PrismMesh.new()
		_spike_mesh.size = Vector3(0.35, 1.6, 0.35)
		_spike_mesh.material = Projectiles._glow(Color(0.42, 0.03, 0.05), Color(0.75, 0.06, 0.08), 0.9)
	var n := int(length / 0.35)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _spike_mesh
	mm.instance_count = n * 2
	var r := RandomNumberGenerator.new()
	r.seed = n
	for i in n * 2:
		var x := -length * 0.5 + (float(i / 2) + 0.5) * length / n
		var z := (r.randf() - 0.5) * thick
		var h := r.randf_range(0.7, 1.3)
		var b := Basis(Vector3.RIGHT, r.randf_range(-0.35, 0.35)).rotated(Vector3.FORWARD, r.randf_range(-0.25, 0.25)).scaled(Vector3(1, h, 1))
		mm.set_instance_transform(i, Transform3D(b, Vector3(x, 0.8 * h, z)))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Spikes"
	mmi.multimesh = mm
	return mmi

## Each wall: every 0.5 s, each hostile touching it takes a tick; any hostile inside it (the far LOD moves without
## collision) is put back on the near side. Gone after 5 s.
func _tick_walls(delta: float) -> void:
	if walls.is_empty():
		return
	var s := GameData.skill("spine_wall")
	var dmg: Array = s.damage
	for i in range(walls.size() - 1, -1, -1):
		var w: Dictionary = walls[i]
		w.left = float(w.left) - delta
		w.acc = float(w.acc) + delta
		var body: StaticBody3D = w.body
		if float(w.left) <= 0.0 or not is_instance_valid(body):
			if is_instance_valid(body):
				body.queue_free()
			walls.remove_at(i)
			continue
		var a: Vector3 = w.a
		var b: Vector3 = w.b
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var nrm := Vector2(-ab.y, ab.x).normalized()
		var tick: bool = float(w.acc) >= float(s.tick)
		if tick:
			w.acc = float(w.acc) - float(s.tick)
		if hero.crowd == null:
			continue
		for e: Enemy in hero.crowd.hostiles_near((a + b) * 0.5, ab.length() * 0.5 + 3.0):
			var p := Vector2(e.global_position.x, e.global_position.z)
			var c := Geometry2D.get_closest_point_to_segment(p, Vector2(a.x, a.z), Vector2(b.x, b.z))
			var d := p.distance_to(c)
			var side := signf((p - Vector2(a.x, a.z)).dot(nrm))
			if d < float(w.half_t) + e.radius() * 0.6:
				var out := c + nrm * (side if side != 0.0 else 1.0) * (float(w.half_t) + e.radius() + 0.05)
				e.global_position = Vector3(out.x, e.global_position.y, out.y)
			if tick and d <= float(w.half_t) + e.radius() + 0.35:
				wall_hits += 1
				_deal(e, spine_wall_hit(rng.randf_range(float(dmg[0]), float(dmg[1]))), -1, "physical")

func clear_walls() -> void:
	for w: Dictionary in walls:
		if is_instance_valid(w.body):
			(w.body as Node).queue_free()
	walls.clear()

## Red Thaw (§5): the corpse nearest where you aim (within 10 m of the hero) bursts in 4 m for 30% of its max life (+2% a
## rank) as Blood damage, and is used up.
func red_thaw_share() -> float:
	var s := GameData.skill("red_thaw")
	return (float(s.life_share) + float(s.share_per_rank) * maxi(0, rank("red_thaw") - 1)) * (1.0 + hero.state.synergy("red_thaw"))

func _red_thaw() -> bool:
	var s := GameData.skill("red_thaw")
	var crowd := hero.crowd
	if crowd == null or crowd.corpses == null:
		return false
	var a := aim(Tuning.raise_radius)
	var aim_point: Vector3 = hero.global_position + (a[0] as Vector3) * 4.0
	if a[1] and is_instance_valid(a[1]):
		aim_point = (a[1] as Enemy).global_position
	var idx := _corpse_near(aim_point)
	if idx < 0:
		last_fail = "corpse"
		hero.message.emit(GameData.text("msg_no_target_corpse"))
		return false
	if not hero.spend_warmth(cost("red_thaw")):
		last_fail = "warmth"
		return false
	var c := crowd.corpses.take(idx)
	var d: EnemyDef = c.def
	var dmg := d.life_at(maxi(1, int(c.level)), str(c.variant)) * red_thaw_share()
	hero.face_toward(_flat(c.pos - hero.global_position))
	hero.begin_cast(Tuning.cast_root_time)
	_pose("red_thaw", 1.6)
	_sfx("red_thaw", 0.06)
	if hero.feedback:
		hero.feedback.ring(c.pos, float(s.radius), 0.3, Color(0.8, 0.05, 0.08, 0.7))
		hero.feedback.burst(c.pos)
		hero.feedback.blood(c.pos, 2.4)
	var n := 0
	var cid := _cast_id
	for e: Enemy in crowd.hostiles_near(c.pos, float(s.radius) + 0.5):
		if _flat_dist(e.global_position, c.pos) - e.radius() > float(s.radius):
			continue
		n += 1
		_deal(e, Rules.spell_hit(dmg, 0.0, 1, 0.0, hero.state.spell_gear("blood")), cid, "blood")
	last_hits = n
	last_thaw_damage = dmg
	return true

var last_thaw_damage := 0.0           ## the last Red Thaw's damage before gear (tests)

## Where a ground skill lands (Spine Wall's rule): the target's feet within range, else the cursor within range, else
## `place` m ahead along the aim. Snapped to the navmesh; Vector3.INF when that is more than 2 m off it.
func _ground_point(range_m: float, place: float) -> Array:
	var a := aim(range_m)
	var dir: Vector3 = a[0]
	var at: Vector3 = hero.global_position + dir * place
	if a[1] and is_instance_valid(a[1]) and _flat_dist((a[1] as Enemy).global_position, hero.global_position) <= range_m:
		at = (a[1] as Enemy).global_position
	elif hero.uses_cursor() and hero.cursor_point() != Vector3.INF and a[1] == null:
		var c := hero.cursor_point()
		if _flat_dist(c, hero.global_position) <= range_m:
			at = c
	var on := NavigationServer3D.map_get_closest_point(hero.get_world_3d().navigation_map, at)
	if Vector2(on.x - at.x, on.z - at.z).length() > 2.0:
		return [Vector3.INF, dir]
	return [Vector3(on.x, hero.global_position.y, on.z), dir]

# --- Red Slush (gate 6, Clot) ---------------------------------------------------------------------------

## Red Slush (§5): a 4 m pool for 6 s (+0.2 s a placed Spine Wall point) where the aim lands (a ground skill, like Spine
## Wall). Hostiles in it are slowed 35% (+1% a rank, up to 55%) and take 4 Blood a second (+15% a rank, then gear),
## dealt every 0.5 s. Pools do not stack: a body in two takes one pool's burn and slow. The hero's own hits, so his
## minions join the fight on whatever stands in it.
static func slush_slow_at(r: int) -> float:
	var s := GameData.skill("red_slush")
	return minf(float(s.slow) + float(s.slow_per_rank) * maxi(0, r - 1), float(s.slow_max))

func red_slush_slow() -> float:
	return slush_slow_at(rank("red_slush"))

func red_slush_dps() -> float:
	var s := GameData.skill("red_slush")
	return Rules.spell_hit(float(s.dps), float(s.per_rank), rank("red_slush"), hero.state.synergy("red_slush"), hero.state.spell_gear("blood"))

func red_slush_time() -> float:
	var s := GameData.skill("red_slush")
	var t := float(s.time)
	var syn: Dictionary = s.get("time_synergy", {})
	for src: String in syn:
		t += float(syn[src]) * int(hero.state.ranks.get(src, 0))
	return t

func _red_slush() -> bool:
	var s := GameData.skill("red_slush")
	var g := _ground_point(float(s.range), float(s.place))
	var at: Vector3 = g[0]
	if at == Vector3.INF:
		last_fail = "ground"
		return false
	if not hero.spend_warmth(cost("red_slush")):
		last_fail = "warmth"
		return false
	hero.face_toward(g[1])
	hero.begin_cast(Tuning.cast_root_time * 1.2)
	_pose("red_slush", 1.2)
	_sfx("red_slush", 0.06)
	var radius := float(s.radius)
	var t := red_slush_time()
	var node := _slush_mesh(radius)
	hero.get_parent().add_child(node)
	node.global_position = hero.crowd.ground(at) + Vector3.UP * 0.04 if hero.crowd else at + Vector3.UP * 0.04
	if hero.feedback:
		hero.feedback.ring(at, radius, 0.3, Color(0.7, 0.04, 0.06, 0.6))
		hero.feedback.blood(at, 1.6)
	if pools.is_empty():
		_slush_acc = float(s.tick)       # the first burn lands at once: 12 burns in 6 s, 4 a second
	pools.append({"node": node, "mat": node.material_override, "at": at, "left": t, "time": t})
	return true

const SLUSH_SHADER := preload("res://systems/look/slush.gdshader")
const SLUSH_FADE := 0.35                ## s: the pool's look fades in and out (its rules hold the whole time)

func _slush_mesh(radius: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "RedSlush%d" % _cast_id
	var q := PlaneMesh.new()
	q.size = Vector2(radius, radius) * 2.15
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = SLUSH_SHADER
	m.set_shader_parameter("seed", float(_cast_id % 97) * 1.37)
	m.set_shader_parameter("life", 0.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _tick_pools(delta: float) -> void:
	if pools.is_empty():
		_slush_acc = 0.0
		return
	var s := GameData.skill("red_slush")
	var radius := float(s.radius)
	var tick := float(s.tick)
	for i in range(pools.size() - 1, -1, -1):
		var p: Dictionary = pools[i]
		p.left = float(p.left) - delta
		var node: MeshInstance3D = p.node
		if float(p.left) <= 0.0 or not is_instance_valid(node):
			if is_instance_valid(node):
				node.queue_free()
			pools.remove_at(i)
			continue
		var life := minf(1.0, minf((float(p.time) - float(p.left)) / SLUSH_FADE, float(p.left) / SLUSH_FADE))
		(p.mat as ShaderMaterial).set_shader_parameter("life", life)
	if pools.is_empty() or hero.crowd == null:
		return
	_slush_acc += delta
	var burn := _slush_acc >= tick
	if burn:
		_slush_acc -= tick
	var slow := red_slush_slow()
	var linger := float(s.get("slow_linger", 0.6))
	var dmg := red_slush_dps() * tick
	var inside: Array[Enemy] = []
	for e: Enemy in hero.crowd.enemies:
		var ep := e.global_position
		for p: Dictionary in pools:
			var c: Vector3 = p.at
			if Vector2(ep.x - c.x, ep.z - c.z).length() - e.radius() * 0.5 <= radius:
				inside.append(e)
				break
	for e: Enemy in inside:
		e.apply_slow(slow, linger)        # every frame in it: the slow holds while it stands there, and lingers briefly
		if burn and e.alive:
			slush_ticks += 1
			_deal(e, dmg, -1, "blood")

func clear_pools() -> void:
	for p: Dictionary in pools:
		if is_instance_valid(p.node):
			(p.node as Node).queue_free()
	pools.clear()
	_slush_acc = 0.0

# --- Gorge (gate 6, Thrall Choir) -----------------------------------------------------------------------

## Gorge (§5): each Thrall eats a corpse: heals 50% of its life and gains +20% damage (+2% a rank) for 8 s; the corpse is
## used up. Each Thrall (not the Wailers) takes the nearest free corpse within 10 m of the hero, walks to it (its fight
## waits), crouches over it for 1.2 s and is fed. A Thrall that cannot reach its corpse in 4 s, or whose corpse is gone
## (burnt, raised, eaten by Skarrow), gives up and the corpse is left. Costs 6 Warmth only when at least one Thrall eats.
static func gorge_bonus_at(r: int) -> float:
	var s := GameData.skill("gorge")
	return float(s.damage_bonus) + float(s.bonus_per_rank) * maxi(0, r - 1)

func gorge_bonus() -> float:
	return gorge_bonus_at(rank("gorge"))

func _gorge() -> bool:
	var s := GameData.skill("gorge")
	var crowd := hero.crowd
	if crowd == null or crowd.corpses == null:
		return false
	var eaters: Array[Enemy] = []
	for a: Enemy in crowd.allies:
		if a.def.id == _thrall_def.id and a.alive and a.state != Enemy.State.RISING and a.feed_at == Vector3.INF:
			eaters.append(a)
	if eaters.is_empty():
		last_fail = "thralls"
		hero.message.emit(GameData.text("msg_no_thralls"))
		return false
	# Each Thrall, nearest pair first, takes the nearest free corpse within reach of the hero.
	var reach := float(s.reach)
	var free: Array[int] = []
	var recs := crowd.corpses.records
	for i in recs.size():
		if not recs[i].get("claimed", false) and _flat_dist(recs[i].pos, hero.global_position) <= reach:
			free.append(i)
	var pairs: Array = []
	while not eaters.is_empty() and not free.is_empty():
		var best_d := INF
		var bi := -1
		var bj := -1
		for i in eaters.size():
			for j in free.size():
				var d := _flat_dist(eaters[i].global_position, recs[free[j]].pos)
				if d < best_d:
					best_d = d
					bi = i
					bj = j
		pairs.append([eaters[bi], free[bj]])
		eaters.remove_at(bi)
		free.remove_at(bj)
	if pairs.is_empty():
		last_fail = "corpse"
		hero.message.emit(GameData.text("msg_no_feast"))
		return false
	if not hero.spend_warmth(cost("gorge")):
		last_fail = "warmth"
		return false
	hero.begin_cast(Tuning.cast_root_time)
	_pose("gorge", 1.6)
	_sfx("gorge", 0.06)
	for pr: Array in pairs:
		var t: Enemy = pr[0]
		var rec: Dictionary = recs[int(pr[1])]
		rec["claimed"] = true
		t.feed_at = rec.pos
		t.foe = null
		if hero.feedback:
			hero.feedback.ring(rec.pos, 0.8, 0.25, Color(0.75, 0.05, 0.07, 0.6))
		feasts.append({"thrall": t, "corpse": int(rec.id), "pos": rec.pos, "t": 0.0, "eating": false})
	last_hits = pairs.size()
	return true

func _tick_feasts(delta: float) -> void:
	if feasts.is_empty():
		return
	var s := GameData.skill("gorge")
	var corpses := hero.crowd.corpses if hero.crowd else null
	for i in range(feasts.size() - 1, -1, -1):
		var f: Dictionary = feasts[i]
		var t: Enemy = f.thrall if is_instance_valid(f.thrall) else null
		var idx := corpses.index_of(int(f.corpse)) if corpses else -1
		if t == null or not t.alive or idx < 0:
			_end_feast(f, t, idx)
			feasts.remove_at(i)
			continue
		f.t = float(f.t) + delta
		if not f.eating:
			if t.at_feed():
				f.eating = true
				f.t = 0.0
				t.start_eating()
			elif float(f.t) > float(s.walk_limit):
				_end_feast(f, t, idx)        # could not reach it: leave the corpse
				feasts.remove_at(i)
			continue
		if float(f.t) >= float(s.eat_time):
			corpses.take(idx)
			feasts_eaten += 1
			t.health = minf(t.max_health, t.health + t.max_health * float(s.heal_share))
			t.set_fed(gorge_bonus(), float(s.time))
			t.stop_feeding()
			if hero.feedback:
				hero.feedback.blood(f.pos, 1.4)
				hero.feedback.burst(t.global_position)
			feasts.remove_at(i)

## A feast that ends uneaten: the Thrall goes back to the fight and the corpse (if it is still there) is free again.
func _end_feast(f: Dictionary, t: Enemy, idx: int) -> void:
	if t != null:
		t.stop_feeding()
	if idx >= 0:
		hero.crowd.corpses.records[idx].erase("claimed")

func clear_feasts() -> void:
	for f: Dictionary in feasts:
		var t: Enemy = f.thrall if is_instance_valid(f.thrall) else null
		var idx := hero.crowd.corpses.index_of(int(f.corpse)) if hero.crowd and hero.crowd.corpses else -1
		_end_feast(f, t, idx)
	feasts.clear()

func _shoot_pose(dir: Vector3) -> void:
	hero.face_toward(dir)
	hero.begin_cast(Tuning.cast_root_time)
	hero.play_action(&"cast", 1.0)

func _sfx(id: String, pitch_var := 0.0) -> void:
	if hero.feel():
		hero.feel().play(id, pitch_var)

## How far the hero's light reaches for gear that reads it (C1: Tuning.hero_light_m plus "+N light radius").
func hero_light_reach() -> float:
	return Tuning.hero_light_m + hero.state.mod("light_radius")

## C1: Throat-Torc. A Thrall that dies bursts like Red Thaw (its own corpse, at Red Thaw's share and radius).
func thrall_burst(at: Vector3, level: int) -> int:
	var s := GameData.skill("red_thaw")
	var dmg := GameData.enemy_def("thrall").life_at(maxi(1, level), "normal") * red_thaw_share()
	if hero.feedback:
		hero.feedback.ring(at, float(s.radius), 0.3, Color(0.8, 0.05, 0.08, 0.7))
		hero.feedback.burst(at)
	var n := 0
	for e: Enemy in hero.crowd.hostiles_near(at, float(s.radius) + 0.5):
		if _flat_dist(e.global_position, at) - e.radius() > float(s.radius):
			continue
		n += 1
		_deal(e, Rules.spell_hit(dmg, 0.0, 1, 0.0, hero.state.spell_gear("blood")), -1, "blood")
	return n

## Damage from the hero: numbers and hit-stop come from here and the world's listeners. True if it killed.
func _deal(e: Enemy, amount: float, cast_id := -1, kind := "") -> bool:
	if not is_instance_valid(e) or not e.alive:
		return false
	if hero.state.mod("light_vuln") > 0.0 and _flat_dist(e.global_position, hero.global_position) <= hero_light_reach():
		amount *= 1.0 + hero.state.mod("light_vuln") / 100.0   # C1: the Saltwick Watch, full: enemies in your light
	var share := amount / maxf(e.max_health, 1.0)
	var elite := e.is_elite()
	hero.in_combat()
	var killed := hero.crowd.damage_enemy(e, amount, hero, kind)
	var loh := hero.state.mod("life_on_hit")
	if loh > 0.0:
		hero.life = minf(hero.max_life(), hero.life + amount * loh / 100.0)
	if hero.feedback and (share >= Tuning.hit_stop_life_share or (killed and elite)):
		hero.feedback.hit_stop(cast_id if cast_id >= 0 else _cast_id)
	return killed
