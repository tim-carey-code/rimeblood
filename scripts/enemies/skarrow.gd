class_name Skarrow
extends RefCounted
## Skarrow Hollowbelly's fight (GAME_PLAN.md §7; numbers in data/bosses/skarrow.json). His body is a crowd Enemy
## (variant "boss" with the act boss's own life, XP and treasure class: 90 x T(11) = 6,709 life, XP x65, act_boss), so
## every skill, minion and the lock treat him like any hostile; the Crowd ticks him with the rest (Enemy.ai_tick calls
## tick()). He is the UBC humanoid at 2.5x with the owner's Mixamo clips; assets/art/skarrow/skarrow.glb carries none:
## MixamoClips adds them from the builder's own download, or CC0 stand-ins of the same lengths (his timings never change).
## Phase 1 (100-65%): Swipe (0.6 s, 16.2%), Two-Fist Slam (1.2 s, 27% in a 5 m circle, leaves slowing cracked ice), Ice Hurl
## (a marker 1.0 s, 16.2%), Belly Roar (the belly swells 1.0 s, a freezing cone: 4 ticks of 9% over 2 s, 50% slow).
## Phase 2 (65-30%): Hollow Call (a roar 1.5 s, 6 Leeched every 25 s that count for no potion refill), Feast (walks to a
## corpse and channels 2.5 s to heal 4%), Split Hurl (3 shards 3 m apart, 1.0 s, 16.2%: only one can hit you).
## Phase 3 (below 30%, +20% move speed, tells unchanged): Triple Slam stepping towards you (0.9 s each, 22.5% each), Ceiling
## Fall (markers, 1.2 s, 18%), Grab (hands open 1.0 s, a lunge at the front; 40.5%: held in his fist, then thrown down).
## The corpse rule (§7): deny a feast by using the corpse up (Raise Thrall, Red Thaw), by letting it burn (a corpse
## within 2 m of one of the hall's four fire bowls burns after 3 s, and burning ends a feast), or by dealing 1.5% of his
## life (101) during the channel (he staggers). Telegraph rules as the Sledge-Hound's: a wind-up, a decal and a sound for
## every tell; no idle gap over 2.5 s; no move three times in a row; one move takes at most 50% of R(L) in all.
## Animation: the clips are idle, walk, run (the frenzy), swipe, slam, throw, roar, feast (the crouch-eat loop), hit
## (whole: the stagger; its first part: the light hit), death, grab (§7's fallbacks: the grabbed hero is hidden and pinned
## to the hand bone; the belly swell is the scaled `belly` bone). He resets when the hero dies or leaves the hall.

const DATA := "res://data/bosses/skarrow.json"
const DEEP_RED := Color(0.55, 0.03, 0.04, 0.62)
const DARK_EDGE := Color(0.04, 0.0, 0.0, 0.75)
const DODGE_NOW := Color(1.0, 0.95, 0.7, 0.85)
const COLD := Color(0.62, 0.85, 1.0, 0.6)
## Where in each clip the blow falls (share of its length): the clip is sped so that moment meets the end of the tell.
const IMPACT := {"swipe": 0.42, "slam": 0.55, "throw": 0.55, "roar": 0.3, "grab": 0.35}

signal move_started(id: String)
signal move_hit(id: String, share: float, landed: bool)
signal phase_changed(phase: int)
signal feast_ended(result: String)
signal reset_done

var data: Dictionary
var body: Enemy
var world: Node
var crowd: Crowd
var home := Vector3.ZERO
var phase := 1
var awake := false
var leash := BossLeash.new()          ## owner 2026-11-30: when he gives up (keeps his health; walks home)
var move := ""
var move_t := 0.0
var idle_t := 0.0
var history: Array[String] = []
var uses := {}
var log: Array[Dictionary] = []       ## {move, start, tell, hits: [{share, dealt, at, landed, in_reach}], phase}
var feasts: Array[Dictionary] = []    ## {result: healed / used / burned / damage / abandoned, stage: walk / channel, at, healed}
var max_idle := 0.0
var resets := 0
var summoned: Array = []
var bowls: Array = []                 ## Vector3: the hall's fire bowls
var meals: Array = []                 ## Vector3: where his old meals lie (corpses put back at every reset)
var ice: Array[Dictionary] = []       ## cracked ice: {pos, radius, t}
var burned := 0                       ## corpses the bowls burned (tests)
var call_t := 0.0                     ## time to the next Hollow Call (phase 2+)
var clock := 0.0
var rng := RandomNumberGenerator.new()
var skeleton: Skeleton3D
var belly_bone := -1
var hand_bone := -1
var mouth_bone := -1
var belly := 0.0                      ## the swell, 0-1 (the Belly Roar's tell)
var light_hits := 0                   ## light hit flinches played (tests)
var staggers := 0
var holding := false                  ## the hero is in his fist
var _base_speed := 3.6
var _decals: Array[MeshInstance3D] = []
var _hit_done := []
var _landed := 0.0                    ## share of R(L) this move has taken (the 50% cap)
var _targets: Array = []              ## Vector3: a move's marked spots
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _land := Vector3.ZERO
var _corpse_id := -1
var _stage := ""
var _stage_t := 0.0
var _feast_hp := 0.0
var _near := {}                       ## corpse id -> seconds within a bowl's reach
var _burning := {}                    ## corpse id -> {t, node}
var _flinch_t := 0.0
var _light_cd := 0.0
var _swell_target := 0.0

func _init(e: Enemy, w: Node, at: Vector3, lay: ZoneLayout = null) -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	body = e
	world = w
	crowd = e.crowd as Crowd
	home = at
	rng.seed = 1101
	_base_speed = float(data.speed)
	body.move_speed = _base_speed
	body.brain = self
	var sk := body.model.find_children("*", "Skeleton3D")
	if not sk.is_empty():
		skeleton = sk[0]
		belly_bone = skeleton.find_bone("belly")
		hand_bone = skeleton.find_bone("socket_hand_r")
		mouth_bone = skeleton.find_bone("socket_mouth")
	_strip_belly_keys()
	for a: StringName in [&"idle", &"walk", &"run", &"feast"]:
		if body.anim_player.has_animation(a):
			body.anim_player.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	if lay:
		for b: Vector2 in lay.get("bowls"):
			bowls.append(Vector3(b.x, at.y, b.y))
		for m: Vector2 in lay.get("meals"):
			meals.append(Vector3(m.x, at.y, m.y))
	crowd.enemy_damaged.connect(_on_damaged)
	_place_meals()

## The export samples every bone in every clip, the belly too; its keys are dropped so the game's swell holds.
func _strip_belly_keys() -> void:
	for n: StringName in body.anim_player.get_animation_list():
		var a := body.anim_player.get_animation(n)
		for i in range(a.get_track_count() - 1, -1, -1):
			if String(a.track_get_path(i)).ends_with(":belly"):
				a.remove_track(i)

func level() -> int:
	return body.level

func ref_life() -> float:
	return Rules.ref_life(maxi(1, body.level))

func hero() -> Player:
	return crowd.player as Player

func life_share() -> float:
	return body.health / maxf(1.0, body.max_health)

# --- The tick -------------------------------------------------------------------------------------------------

func tick(dt: float, map: RID) -> int:
	clock += dt
	_light_cd = maxf(0.0, _light_cd - dt)
	_tick_belly(dt)
	_tick_bowls(dt)
	_tick_ice(dt)
	_tick_flinch(dt)
	if not body.alive:
		_release_hero()
		return 0
	var h := hero()
	if h == null or not h.alive:
		if awake or body.health < body.max_health:
			reset()                      # the hero died: a boss resets (GAME_PLAN §4.1)
		_rest()
		return 0
	# Owner 2026-11-30 (BossLeash): no leash while the fight is on; a leash keeps his health and he walks home.
	leash.note(clock, body, h)
	if awake and leash.due(clock, body, h):
		_leash_home()
	if leash.leashed:
		var near := _flat(h.global_position - body.global_position).length() < float(data.wake_radius)
		if near or leash.last_exchange > clock - 0.5:
			leash.end()
			wake()
		else:
			if leash.walk_home(body, home, dt, map):
				_rest()
			if leash.regen_due():
				reset()
			return 0
	if not awake:
		if _flat(h.global_position - body.global_position).length() < float(data.wake_radius) or body.health < body.max_health:
			wake()
		else:
			_rest()
			return 0
	_update_phase()
	if phase >= 2:
		call_t -= dt
	if move == "":
		idle_t += dt
		max_idle = maxf(max_idle, idle_t)
		_try_flinch()
		if _flinch_t > 0.0:
			body.desired_velocity = Vector3.ZERO     # the light hit: a short flinch between moves
			body._push_velocity()
			return 0
		var pick := choose()
		if pick != "":
			_begin(pick)
		else:
			return _approach(dt, map)
	return _run_move(dt, map)

## A leash (BossLeash): the move in hand ends and he walks home, keeping his health, phase and what the fight left.
func _leash_home() -> void:
	awake = false
	move = ""
	move_t = 0.0
	_clear_decals()
	_release_hero()
	body.aggro = false
	body.foe = null
	body.drive = false
	leash.begin()

func wake() -> void:
	awake = true
	leash.last_exchange = clock          # the fight starts now (BossLeash's 8 s count from here)
	body.aggro = true
	body.returning = false
	idle_t = 0.0

func _rest() -> void:
	body.drive = false
	body.desired_velocity = Vector3.ZERO
	body.safe_velocity = Vector3.ZERO
	if body.state != Enemy.State.IDLE:
		body._set_state(Enemy.State.IDLE)
		_anim(&"idle")

## §7's phases: at 65% the Hollow Call, the Feast and the Split Hurl join (the first call comes at once); below 30% the
## frenzy: +20% move speed (tells unchanged), the Triple Slam, the Ceiling Fall and the Grab.
func _update_phase() -> void:
	var s := life_share()
	if phase == 1 and s <= float(data.phase2_at):
		phase = 2
		call_t = 0.0
		phase_changed.emit(2)
	if phase == 2 and s <= float(data.phase3_at):
		phase = 3
		body.move_speed = _base_speed * float(data.frenzy_speed_mult)
		_message("msg_skarrow_frenzy")
		phase_changed.emit(3)

## The next move: the Hollow Call when its timer is up; else the eligible moves for this phase and range (the Feast only
## with a corpse to eat), never a third in a row, the least used first, ties by the seeded generator.
func choose() -> String:
	var pick := _choose(false)
	# §7 rule 5 (no idle gap over 2.5 s): if nothing is in range for a while (the hero far off after two hurls), any move
	# of the phase goes (the slam's leap, a hurl) rather than none.
	if pick == "" and idle_t >= float(data.idle_max) * 0.5:
		pick = _choose(true)
	return pick

func _choose(any_range: bool) -> String:
	var h := hero()
	var dist := _flat(h.global_position - body.global_position).length() - body.radius()
	if phase >= 2 and call_t <= 0.0 and not _twice("hollow_call"):
		return "hollow_call"
	var best: Array[String] = []
	var best_n := 1 << 30
	for id: String in data.moves:
		if id == "hollow_call":
			continue
		var m: Dictionary = data.moves[id]
		if not _in_phase(m):
			continue
		if id == "feast":
			if _feast_corpse() < 0:
				continue
		elif not any_range:
			var r: Array = m.range
			if dist < float(r[0]) or dist > float(r[1]):
				continue
		if _twice(id):
			continue
		var n := int(uses.get(id, 0))
		if n < best_n:
			best_n = n
			best = [id]
		elif n == best_n:
			best.append(id)
	if best.is_empty():
		return ""
	return best[rng.randi() % best.size()]

func _in_phase(m: Dictionary) -> bool:
	for p: Variant in m.phase:
		if int(p) == phase:
			return true
	return false

func _twice(id: String) -> bool:
	return history.size() >= 2 and history[-1] == id and history[-2] == id

func _approach(dt: float, map: RID) -> int:
	body.drive = false
	if body.state != Enemy.State.CHASE:
		body._set_state(Enemy.State.CHASE)
	if _flinch_t <= 0.0:
		_anim(&"run" if phase == 3 else &"walk")
	return body._walk_to(hero().global_position, 2.5, dt, map, false)

func _begin(id: String) -> void:
	move = id
	move_t = 0.0
	idle_t = 0.0
	_hit_done = []
	_landed = 0.0
	_targets = []
	_stage = ""
	_stage_t = 0.0
	var m: Dictionary = data.moves[id]
	history.append(id)
	uses[id] = int(uses.get(id, 0)) + 1
	log.append({"move": id, "start": clock, "tell": float(m.tell), "hits": [], "phase": phase})
	body.drive = false
	body.desired_velocity = Vector3.ZERO
	body._set_state(Enemy.State.WINDUP)
	var h := hero()
	var to := _flat(h.global_position - body.global_position)
	if to.length() > 0.01:
		body.facing = to.normalized()
		body.model.rotation.y = atan2(body.facing.x, body.facing.z)
	if float(m.tell) > 0.0:
		_sfx("boss_tell")
	move_started.emit(id)
	var tell := float(m.tell)
	match id:
		"swipe":
			_timed(&"swipe", tell)
			body.set_glow(1)
			_cone(body.global_position, body.facing, body.radius() + float(m.reach), float(m.arc_deg), DEEP_RED)
		"two_fist_slam":
			# Close, he slams where he stands; further off he leaps at you (the jump attack clip) onto the marked circle.
			var reach := _flat(h.global_position - body.global_position).length()
			var go := clampf(reach - float(m.ahead), 0.0, float(m.leap))
			_from = body.global_position
			_land = _ground(_from + body.facing * go)
			_to = _land + body.facing * float(m.ahead)
			_timed(&"slam", tell)
			body.set_glow(1)
			_ring(_to, float(m.radius), DEEP_RED)
		"ice_hurl":
			_targets = [_ground(h.global_position)]
			_timed(&"throw", tell)
			_ring(_targets[0], float(m.radius), COLD)
		"split_hurl":
			var side := Vector3(-body.facing.z, 0, body.facing.x)
			var c := _ground(h.global_position)
			var k := float(m.count)
			for i in int(k):
				_targets.append(_ground(c + side * float(m.spacing) * (i - (k - 1) * 0.5)))
			_timed(&"throw", tell)
			for t: Vector3 in _targets:
				_ring(t, float(m.radius), COLD)
		"belly_roar":
			_swell_target = 1.0
			_anim(&"idle")
			_cone(body.global_position, body.facing, body.radius() + float(m.reach), float(m.arc_deg), COLD)
		"hollow_call":
			call_t = float(data.call.every)
			_timed(&"roar", tell)
			_ring(body.global_position, 7.0, COLD)
			_message("msg_skarrow_call")
		"feast":
			_corpse_id = int(crowd.corpses.records[_feast_corpse()].id)
			_stage = "walk"
			body._set_state(Enemy.State.CHASE)
			_anim(&"run" if phase == 3 else &"walk", true)
			_message("msg_skarrow_feast")
		"triple_slam":
			_slam_step(0)
		"ceiling_fall":
			_targets = [_ground(h.global_position)]
			var tries := 0
			while _targets.size() < int(m.count) and tries < 40:
				tries += 1
				var a := rng.randf() * TAU
				var r := rng.randf_range(3.0, float(m.spread))
				var p := _ground(h.global_position + Vector3(cos(a), 0, sin(a)) * r)
				var ok := true
				for q: Vector3 in _targets:
					if _flat(q - p).length() < float(m.radius) * 2.0:
						ok = false
				if ok:
					_targets.append(p)
			_timed(&"roar", tell)
			for t: Vector3 in _targets:
				_ring(t, float(m.radius), COLD)
		"grab":
			_from = body.global_position
			_timed(&"grab", tell)
			_cone(body.global_position, body.facing, body.radius() + float(m.reach) + float(m.lunge), float(m.arc_deg), DODGE_NOW)

func _run_move(dt: float, map: RID) -> int:
	move_t += dt
	var m: Dictionary = data.moves[move]
	var tell := float(m.tell)
	var h := hero()
	match move:
		"swipe":
			if move_t < tell - 0.3:
				_face(h.global_position, dt, 5.0)
			if move_t >= tell and _hit_done.is_empty():
				_hit_done.append(0)
				body.set_glow(0)
				_sfx("skarrow_swipe")
				_strike(float(m.damage[0]), _in_cone(h.global_position, body.radius() + float(m.reach) + 0.4, float(m.arc_deg)))
			if move_t >= tell + float(m.recover):
				_end()
		"two_fist_slam":
			var lt := float(m.leap_time)
			if move_t >= tell - lt and move_t < tell:
				var f := clampf((move_t - (tell - lt)) / lt, 0.0, 1.0)
				var p := _from.lerp(_land, f)
				body.global_position = Vector3(p.x, _from.y + sin(f * PI) * 1.5, p.z)
			if move_t >= tell and _hit_done.is_empty():
				body.global_position = Vector3(_land.x, _from.y, _land.z)
				_hit_done.append(0)
				body.set_glow(0)
				_sfx("skarrow_slam")
				_burst(_to)
				ice.append({"pos": _to, "radius": float(m.radius), "t": float(m.ice_time), "node": _ice_patch(_to, float(m.radius))})
				_strike(float(m.damage[0]), _flat(h.global_position - _to).length() <= float(m.radius))
			if move_t >= tell + float(m.recover):
				_end()
		"ice_hurl", "split_hurl":
			if move_t >= tell and _hit_done.is_empty():
				_hit_done.append(0)
				_sfx("skarrow_ice")
				var hit := false
				for t: Vector3 in _targets:
					_burst(t)
					if _flat(h.global_position - t).length() <= float(m.radius):
						hit = true
				_strike(float(m.damage[0]), hit)
			if move_t >= tell + float(m.recover):
				_end()
		"belly_roar":
			if move_t >= tell and not _hit_done.has("roar"):
				_hit_done.append("roar")
				_timed(&"roar", 0.05)
				_sfx("skarrow_roar")
			var shares: Array = m.damage
			for i in shares.size():
				var at := tell + float(m.tick) * i
				if move_t >= at and not _hit_done.has(i):
					_hit_done.append(i)
					var in_reach := _in_cone(h.global_position, body.radius() + float(m.reach), float(m.arc_deg))
					if _strike(float(shares[i]), in_reach):
						h.apply_slow(float(m.slow), float(m.slow_time), false)   # Belly Roar: not a chill
			if move_t >= tell + float(m.tick) * (shares.size() - 1):
				_swell_target = 0.0
			if move_t >= tell + float(m.tick) * (shares.size() - 1) + float(m.recover):
				_end()
		"hollow_call":
			if move_t >= tell and _hit_done.is_empty():
				_hit_done.append(0)
				_sfx("skarrow_roar")
				_summon(int(data.call.count))
				(log[-1].hits as Array).append({"share": 0.0, "dealt": 0.0, "at": clock, "landed": false, "in_reach": false})
			if move_t >= tell + float(m.recover):
				_end()
		"feast":
			return _run_feast(dt, map)
		"triple_slam":
			var gap := float(m.gap)
			var n := (m.damage as Array).size()
			for k in n:
				var start := gap * k
				if k > 0 and move_t >= start and not _hit_done.has("step%d" % k):
					_slam_step(k)
				# the step towards the hero over 0.4 s after each slam's tell begins
				if move_t >= start and move_t < start + 0.4 and _hit_done.has("step%d" % k):
					var f := clampf((move_t - start) / 0.4, 0.0, 1.0)
					var p := _from.lerp(_to, f)
					body.global_position = Vector3(p.x, body.global_position.y, p.z)
				if move_t >= start + tell and not _hit_done.has(k):
					_hit_done.append(k)
					_sfx("skarrow_slam")
					var c: Vector3 = _targets[k]
					_burst(c)
					_strike(float(m.damage[k]), _flat(h.global_position - c).length() <= float(m.radius))
			if move_t >= gap * (n - 1) + tell + float(m.recover):
				_end()
		"ceiling_fall":
			if move_t >= tell and _hit_done.is_empty():
				_hit_done.append(0)
				_sfx("skarrow_ice")
				var hit := false
				for t: Vector3 in _targets:
					_burst(t)
					if _flat(h.global_position - t).length() <= float(m.radius):
						hit = true
				_strike(float(m.damage[0]), hit)
			if move_t >= tell + float(m.recover):
				_end()
		"grab":
			if move_t >= tell - 0.3 and move_t < tell:
				# the lunge: a step forward with the hands open
				var f := clampf((move_t - (tell - 0.3)) / 0.3, 0.0, 1.0)
				var p := _from + body.facing * float(m.lunge) * f
				body.global_position = Vector3(p.x, body.global_position.y, p.z)
			if move_t >= tell and not _hit_done.has("catch"):
				_hit_done.append("catch")
				var reach := body.radius() + float(m.reach) + 0.4
				if h.alive and not h.is_invulnerable() and _in_cone(h.global_position, reach, float(m.arc_deg)):
					holding = true
					_sfx("skarrow_grab")
					h.grab_hold(_hand())
				else:
					_strike(float(m.damage[0]), false)       # the hands close on nothing: logged as a miss
					_hit_done.append("miss")
					_hit_done.append("done")
			if holding:
				h.held_at = _hand()
				h.global_position = h.held_at          # pinned to the hand bone this frame (the hero's own step keeps it there)
			if holding and move_t >= tell + float(m.hold) and not _hit_done.has("done"):
				_hit_done.append("done")
				_sfx("skarrow_slam")
				var down := _ground(body.global_position + body.facing * (body.radius() + float(m.throw_back)))
				_release_hero(down)
				_burst(down)
				_strike(float(m.damage[0]), true)
			var end_at := tell + float(m.recover) + (0.0 if _hit_done.has("miss") else float(m.hold))
			if _hit_done.has("done") and move_t >= end_at:
				_end()
	body._push_velocity()
	return 0

## Each slam of the Triple Slam: a step towards the hero (stopping short of him), its circle in front, its own 0.9 s tell.
func _slam_step(k: int) -> void:
	var m: Dictionary = data.moves.triple_slam
	_hit_done.append("step%d" % k)
	var h := hero()
	var to := _flat(h.global_position - body.global_position)
	var dir := to.normalized() if to.length() > 0.1 else body.facing
	body.facing = dir
	body.model.rotation.y = atan2(dir.x, dir.z)
	_from = body.global_position
	var step := clampf(to.length() - body.radius() - 1.0, 0.0, float(m.step))
	_to = _ground(_from + dir * step)
	var c := _ground(_to + dir * (body.radius() + float(m.radius) * 0.6))
	_targets.append(c)
	_ring(c, float(m.radius), DEEP_RED)
	_timed(&"slam", float(m.tell), true)
	if k > 0:
		_sfx("boss_tell")
	(log[-1] as Dictionary)["tell_starts"] = (log[-1] as Dictionary).get("tell_starts", []) + [clock]

# --- The Feast and its denial --------------------------------------------------------------------------------

## The corpse he would eat: the nearest within reach of his search that is not burning (records index, or -1).
func _feast_corpse() -> int:
	var best := -1
	var best_d := float(data.feast.search)
	var recs: Array = crowd.corpses.records
	for i in recs.size():
		var r: Dictionary = recs[i]
		if _burning.has(int(r.get("id", -1))):
			continue
		var d := _flat((r.pos as Vector3) - body.global_position).length()
		if d < best_d:
			best_d = d
			best = i
	return best

func _run_feast(dt: float, map: RID) -> int:
	var f: Dictionary = data.feast
	_stage_t += dt
	var idx := crowd.corpses.index_of(_corpse_id)
	match _stage:
		"walk":
			if idx < 0:
				return _feast_over("used")
			if _burning.has(_corpse_id):
				return _feast_over("burned")
			var at: Vector3 = crowd.corpses.records[idx].pos
			var d := _flat(at - body.global_position).length() - body.radius()
			if d <= float(f.reach):
				_stage = "channel"
				_stage_t = 0.0
				_feast_hp = body.health
				body.desired_velocity = Vector3.ZERO
				body._set_state(Enemy.State.WINDUP)
				_face(at, 1.0, 100.0)
				_anim(&"feast", true)
				_sfx("skarrow_feast")
				(log[-1] as Dictionary)["channel_start"] = clock
				body._push_velocity()
				return 0
			if _stage_t > float(f.walk_limit):
				return _feast_over("abandoned")
			var q := body._walk_to(at, float(f.reach) * 0.5 + body.radius(), dt, map, false)
			if body.state != Enemy.State.CHASE:
				body._set_state(Enemy.State.CHASE)
			return q
		"channel":
			if idx < 0:
				return _feast_over("used")
			if _burning.has(_corpse_id):
				return _feast_over("burned")
			if _feast_hp - body.health >= float(f.deny_share) * body.max_health:
				return _feast_over("damage")
			if _stage_t >= float(f.channel):
				var heal := float(f.heal) * body.max_health
				body.health = minf(body.max_health, body.health + heal)
				crowd.corpses.take(idx)
				if world.get("feedback") and world.feedback:
					world.feedback.number(body.global_position + Vector3.UP * 3.0, heal, Color(0.4, 1.0, 0.45), "+%d" % int(heal))
				return _feast_over("healed", heal)
			body.desired_velocity = Vector3.ZERO
			body._push_velocity()
			return 0
		"after":
			body.desired_velocity = Vector3.ZERO
			body._push_velocity()
			if _stage_t >= float(data.moves.feast.recover):
				_end()
			return 0
	return 0

## The feast is over: healed, or denied (used / burned / damage) or abandoned. Damage staggers him (the whole hit clip).
func _feast_over(result: String, healed := 0.0) -> int:
	var stage := _stage
	feasts.append({"result": result, "stage": stage, "at": clock, "healed": healed})
	feast_ended.emit(result)
	if result in ["used", "burned", "damage"]:
		_message("msg_feast_denied")
	_stage = "after"
	_stage_t = 0.0
	body.desired_velocity = Vector3.ZERO
	body._set_state(Enemy.State.WINDUP)
	if result == "damage":
		staggers += 1
		_anim(&"hit", true)
		_stage_t = -minf(_clip_len(&"hit"), 1.6)       # the stagger plays the whole clip before the recovery
	else:
		_anim(&"idle")
	body._push_velocity()
	return 0

## A corpse within 2 m of a fire bowl for 3 s catches fire (§7); it burns away and can no longer be eaten.
func _tick_bowls(dt: float) -> void:
	if bowls.is_empty() or crowd.corpses == null:
		return
	var b: Dictionary = data.bowl
	var seen := {}
	for r: Dictionary in crowd.corpses.records.duplicate():
		var id := int(r.get("id", -1))
		if _burning.has(id):
			seen[id] = true
			continue
		var near := false
		for bw: Vector3 in bowls:
			if _flat((r.pos as Vector3) - bw).length() <= float(b.radius) + 0.8:      # 2 m from the bowl's rim
				near = true
		if not near:
			continue
		seen[id] = true
		_near[id] = float(_near.get(id, 0.0)) + dt
		if float(_near[id]) >= float(b.burn_after):
			_burning[id] = {"t": 0.0, "node": _flames(r.pos)}
			burned += 1
			_sfx("corpse_burn")
	for id: int in _near.keys():
		if not seen.has(id):
			_near.erase(id)
	for id: int in _burning.keys():
		var e: Dictionary = _burning[id]
		e.t = float(e.t) + dt
		if float(e.t) >= float(b.burn_time):
			var i := crowd.corpses.index_of(id)
			if i >= 0:
				crowd.corpses.take(i)
			if is_instance_valid(e.node):
				(e.node as Node).queue_free()
			_burning.erase(id)
			_near.erase(id)

func is_burning(id: int) -> bool:
	return _burning.has(id)

## The fire-bowl reach of a point (tests): within 2 m of a bowl's rim.
func by_a_bowl(p: Vector3) -> bool:
	for bw: Vector3 in bowls:
		if _flat(p - bw).length() <= float(data.bowl.radius) + 0.8:
			return true
	return false

func _place_meals() -> void:
	if crowd.corpses == null:
		return
	var map := body.get_world_3d().navigation_map
	var def := GameData.enemy_def("hollowed")
	for p: Vector3 in meals:
		var at := crowd.ground(NavigationServer3D.map_get_closest_point(map, p))
		crowd.corpses.add(def, "normal", body.level, at, rng.randf() * TAU, 1.0)

# --- Light hits, the belly, the ice ---------------------------------------------------------------------------

## A light hit: once he has taken `share` of his life since the last one, the first part of the hit clip plays as he next
## walks between moves (at most every `cooldown` s). Within a move nothing interrupts him (only a denied feast staggers
## him: the whole clip).
var _taken := 0.0
func _on_damaged(e: Enemy, amount: float, _source: Node) -> void:
	if e != body or not body.alive or not awake:
		return
	_taken += amount

func _try_flinch() -> void:
	var lh: Dictionary = data.light_hit
	if _taken >= float(lh.share) * body.max_health and _light_cd <= 0.0 and _flinch_t <= 0.0:
		_taken = 0.0
		_light_cd = float(lh.cooldown)
		light_hits += 1
		_anim(&"hit", true, 1.4)
		_flinch_t = _clip_len(&"hit") * float(lh.part) / 1.4

func _tick_flinch(dt: float) -> void:
	if _flinch_t <= 0.0:
		return
	_flinch_t -= dt
	if _flinch_t <= 0.0 and move == "" and body.alive:
		_anim(&"run" if phase == 3 else &"walk", true)

func _tick_belly(dt: float) -> void:
	var tell := float(data.moves.belly_roar.tell)
	belly = move_toward(belly, _swell_target, dt / maxf(tell, 0.05))
	if skeleton and belly_bone >= 0:
		skeleton.set_bone_pose_scale(belly_bone, Vector3.ONE * (1.0 + 0.6 * belly))

func belly_scale() -> float:
	return skeleton.get_bone_pose_scale(belly_bone).x if skeleton and belly_bone >= 0 else 1.0

func _tick_ice(dt: float) -> void:
	var h := hero()
	for p: Dictionary in ice.duplicate():
		p.t = float(p.t) - dt
		if h and h.alive and _flat(h.global_position - (p.pos as Vector3)).length() <= float(p.radius):
			h.apply_slow(float(data.moves.two_fist_slam.ice_slow), 0.25)
		if float(p.t) <= 0.0:
			if is_instance_valid(p.node):
				(p.node as Node).queue_free()
			ice.erase(p)

# --- Ending a move, blows, summons ----------------------------------------------------------------------------

func _end() -> void:
	move = ""
	move_t = 0.0
	idle_t = 0.0
	_stage = ""
	body.drive = false
	body.set_glow(0)
	body.desired_velocity = Vector3.ZERO
	body._set_state(Enemy.State.CHASE)
	_anim(&"run" if phase == 3 else &"walk")
	_swell_target = 0.0
	_clear_decals()

## A blow of `share` x R(L) that lands if `in_reach` (and the hero is not dodging), capped so one move never takes more
## than 50% of R(L) in all (§7 rule 3). Logged for the fight tests.
func _strike(share: float, in_reach: bool) -> bool:
	var h := hero()
	var landed := false
	var lost := -1.0
	var dealt := minf(share, float(data.move_cap) - _landed)
	if in_reach and h.alive and dealt > 0.0:
		var element := str(data.moves.get(move, {}).get("element", "physical"))
		lost = h.take_blow(body, dealt * ref_life(), true, element)
		landed = lost >= 0.0
		if landed:
			_landed += dealt
	if not log.is_empty():
		(log[-1].hits as Array).append({"share": share, "dealt": dealt if landed else 0.0, "at": clock, "landed": landed, "in_reach": in_reach, "lost": lost})
	move_hit.emit(move, share, landed)
	return landed

func _summon(n: int) -> void:
	var def: EnemyDef = GameData.enemy_def(str(data.call.family))
	var map := body.get_world_3d().navigation_map
	for i in n:
		var a := TAU * i / n + rng.randf_range(-0.3, 0.3)
		var p := body.global_position + Vector3(cos(a), 0, sin(a)) * 6.0
		p = crowd.ground(NavigationServer3D.map_get_closest_point(map, p))
		var e := crowd.spawn_enemy(def, p, {"level": body.level, "summoned": true, "aggro": true, "pack": -1})
		if body.has_meta("zone"):
			e.set_meta("zone", body.get_meta("zone"))
		e.set_meta("boss_summon", true)
		summoned.append(e)

func _release_hero(at := Vector3.INF) -> void:
	if not holding:
		return
	holding = false
	var h := hero()
	if h and h.held:
		var p := at if at != Vector3.INF else _ground(body.global_position + body.facing * (body.radius() + 2.0))
		h.grab_release(p)

# --- Reset (the hero died or left the hall) ---------------------------------------------------------------------

func reset() -> void:
	leash.end()
	resets += 1
	_release_hero()
	awake = false
	move = ""
	move_t = 0.0
	idle_t = 0.0
	_stage = ""
	phase = 1
	call_t = 0.0
	history.clear()
	uses.clear()
	_swell_target = 0.0
	belly = 0.0
	_flinch_t = 0.0
	_taken = 0.0
	_clear_decals()
	for p: Dictionary in ice:
		if is_instance_valid(p.node):
			(p.node as Node).queue_free()
	ice.clear()
	for e in summoned:
		if is_instance_valid(e):
			crowd.enemies.erase(e)
			crowd.dying.erase(e)
			e.queue_free()
	summoned.clear()
	for id: int in _burning:
		if is_instance_valid(_burning[id].node):
			(_burning[id].node as Node).queue_free()
	_burning.clear()
	_near.clear()
	# The hall as it was: his old meals, nothing else.
	crowd.corpses.clear()
	_place_meals()
	body.health = body.max_health
	body.shield = 0.0
	body.move_speed = _base_speed
	body.drive = false
	body.aggro = false
	body.returning = false
	body.foe = null
	body.global_position = home
	body.reset_physics_interpolation()
	body.desired_velocity = Vector3.ZERO
	body.safe_velocity = Vector3.ZERO
	body.set_glow(0)
	body._set_state(Enemy.State.IDLE)
	_anim(&"idle")
	if skeleton and belly_bone >= 0:
		skeleton.set_bone_pose_scale(belly_bone, Vector3.ONE)
	_message("msg_skarrow_reset")
	reset_done.emit()

## Nothing of the fight left hanging (the faint tests): no move, decal, ice, add or grab; full life; home; phase 1.
func is_clean() -> bool:
	var adds := summoned.filter(func(e) -> bool: return is_instance_valid(e) and (e as Enemy).alive)
	var h := hero()
	return move == "" and not awake and phase == 1 and adds.is_empty() and _decals.is_empty() and ice.is_empty() \
		and not holding and (h == null or not h.held) and body.health == body.max_health and not body.drive \
		and _flat(body.global_position - home).length() < 0.5 and belly == 0.0

func cleanup() -> void:
	_release_hero()
	_clear_decals()
	for p: Dictionary in ice:
		if is_instance_valid(p.node):
			(p.node as Node).queue_free()
	ice.clear()
	for id: int in _burning:
		if is_instance_valid(_burning[id].node):
			(_burning[id].node as Node).queue_free()
	_burning.clear()
	for e in summoned:
		if is_instance_valid(e):
			crowd.enemies.erase(e)
			e.queue_free()
	summoned.clear()
	if crowd.enemy_damaged.is_connected(_on_damaged):
		crowd.enemy_damaged.disconnect(_on_damaged)

# --- Animation helpers ------------------------------------------------------------------------------------------

func _clip_len(a: StringName) -> float:
	return body.anim_player.get_animation(a).length if body.anim_player.has_animation(a) else 1.0

func _anim(a: StringName, restart := false, speed := 1.0) -> void:
	var ap := body.anim_player
	if not ap.has_animation(a):
		return
	if restart or ap.current_animation != a:
		ap.play(a, 0.12, speed)
		if restart:
			ap.seek(0.0, false)

## Plays a move's clip so its blow (IMPACT share of the clip) meets the end of the tell; never slower than 0.4x.
func _timed(a: StringName, tell: float, restart := true) -> void:
	var len := _clip_len(a)
	var at := len * float(IMPACT.get(String(a), 0.5))
	_anim(a, restart, clampf(at / maxf(tell, 0.05), 0.4, 4.0))

func _hand() -> Vector3:
	if skeleton and hand_bone >= 0:
		return (skeleton.global_transform * skeleton.get_bone_global_pose(hand_bone)).origin
	return body.global_position + body.facing * 2.0 + Vector3.UP * 3.0

func mouth() -> Vector3:
	if skeleton and mouth_bone >= 0:
		return (skeleton.global_transform * skeleton.get_bone_global_pose(mouth_bone)).origin
	return body.global_position + Vector3.UP * 4.0

# --- Decals (§7 rule 2) and effects -------------------------------------------------------------------------------

static var _mats := {}
static func _decal_mat(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats[key] = m
	return _mats[key]

func _decal(mesh: Mesh, at: Vector3, yaw: float, c: Color, lift := 0.06) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _decal_mat(c)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.get_parent().add_child(mi)
	mi.global_position = Vector3(at.x, home.y + lift, at.z)
	mi.rotation.y = yaw
	_decals.append(mi)
	return mi

func _ring(at: Vector3, radius: float, c: Color) -> void:
	var edge := CylinderMesh.new()
	edge.top_radius = radius + 0.25
	edge.bottom_radius = radius + 0.25
	edge.height = 0.01
	_decal(edge, at, 0.0, DARK_EDGE, 0.05)
	var fill := CylinderMesh.new()
	fill.top_radius = radius
	fill.bottom_radius = radius
	fill.height = 0.01
	_decal(fill, at, 0.0, c, 0.07)

func _cone(at: Vector3, dir: Vector3, reach: float, arc: float, c: Color) -> void:
	for layer in 2:
		var r := reach + (0.3 if layer == 0 else 0.0)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 16
		var half := deg_to_rad(arc * 0.5) + (0.04 if layer == 0 else 0.0)
		for i in n:
			var a0 := -half + 2.0 * half * i / n
			var a1 := -half + 2.0 * half * (i + 1) / n
			st.add_vertex(Vector3.ZERO)
			st.add_vertex(Vector3(sin(a0), 0, cos(a0)) * r)
			st.add_vertex(Vector3(sin(a1), 0, cos(a1)) * r)
		_decal(st.commit(), at, atan2(dir.x, dir.z), DARK_EDGE if layer == 0 else c, 0.05 if layer == 0 else 0.07)

func _clear_decals() -> void:
	for d in _decals:
		if is_instance_valid(d):
			d.queue_free()
	_decals.clear()

func decal_count() -> int:
	return _decals.size()

## The slam's cracked ice: a pale disc that slows whoever stands on it (not a tell: no dark edge).
func _ice_patch(at: Vector3, radius: float) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.02
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = _decal_mat(Color(0.7, 0.85, 0.95, 0.35))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.get_parent().add_child(mi)
	mi.global_position = Vector3(at.x, home.y + 0.03, at.z)
	return mi

func _flames(at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = "CorpseFire"
	body.get_parent().add_child(n)
	n.global_position = at
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.15)
	l.light_energy = 2.0
	l.omni_range = 4.0
	l.position.y = 0.8
	n.add_child(l)
	var fb = world.get("feedback")
	if fb:
		fb.burst(at)
	return n

func _message(id: String) -> void:
	if world.get("hud") and world.hud:
		world.hud.show_message(GameData.text(id), 2.0)

func _face(p: Vector3, dt: float, rate: float) -> void:
	var to := _flat(p - body.global_position)
	if to.length() < 0.05:
		return
	body.facing = body.facing.lerp(to.normalized(), clampf(rate * dt, 0.0, 1.0)).normalized()
	body.model.rotation.y = atan2(body.facing.x, body.facing.z)

func _in_cone(p: Vector3, reach: float, arc: float) -> bool:
	var d := _flat(p - body.global_position)
	if d.length() > reach:
		return false
	if d.length() < body.radius():
		return true
	return rad_to_deg(body.facing.angle_to(d.normalized())) <= arc * 0.5

func _ground(p: Vector3) -> Vector3:
	var map := body.get_world_3d().navigation_map
	return crowd.ground(NavigationServer3D.map_get_closest_point(map, p))

func _burst(at: Vector3) -> void:
	var fb = world.get("feedback")
	if fb:
		fb.burst(at)

func _sfx(id: String) -> void:
	var f = world.get("feel")
	if f:
		f.play(id)

static func _flat(v: Vector3) -> Vector3:
	v.y = 0.0
	return v
