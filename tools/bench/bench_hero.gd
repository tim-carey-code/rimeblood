extends RefCounted
## The M4a bench's realistic hero (bench v3, docs/PERF_RESULTS.md "Bench v3"): a hero who plays the road as a player
## would. He can die. He walks the road at the hero's own speed; when a foe reaches him (3 m), has hurt him (under
## 75% life) or has been awake in his sight for 2 s, he stands and fights with his real skills until nothing awake is
## left in sight (14 m), then walks on. So he pulls the packs he walks into and kills them; he does not run past what
## is after him and drag a train behind. Nothing here changes a rule:
## every blow, death, potion and level goes through the game's own code.
##
## Kit (a level-appropriate hero for each zone's band, GAME_PLAN §2, §4.1, §7):
##   Drift Road (monsters 1-3)   §4.1's new hero: level 1, the free Leech Bolt rank, the starting Plain Gutting Lancet,
##                               the starting belt. He earns his levels from his own kills.
##   Blackpine Wood (4-7)        at least level 5: §7's XP sum leaves Drift Road at about 5 and reaches "level 6 early in
##                               Blackpine Wood" (test_road_bot checks the same). On the bench's road he arrives at 5
##                               by his own kills. Should he arrive lower, he is given the XP for level 5 as he enters
##                               the leg, and the summary says so.
##   Points, each level: 3 Vitality and 2 Spirit (§4.1's reference character); skill points down PLAN, which gives §7's
##   level 6 row (Heartburst 1 on 3 placed Leech Bolt points, the Plain lancet's +5%) and then leads to the fight
##   tests' level 8 Drain build (test_hound_fight: Open Vein 3, Heartburst 1).
##
## Death: the game's own rule (§4.1): 10% of gold, 2 s, awake at the last waypoint touched (he touches Drift Road's on
## his way, as a player does), every hostile calmed. Then he walks the road again from where he woke to where he died
## ("returning" in the trace), fighting whatever wakes, and carries on. The dead stay dead (no rest at the fire).

const PLAN := ["leech_bolt", "leech_bolt", "leech_bolt", "clot_shards", "heartburst", "open_vein", "open_vein", "open_vein", "heartburst"]
const LEG_LEVEL := {"saltwick": 1, "drift_road": 1, "blackpine": 5}
const SIGHT_M := 14.0                 ## once fighting, he fights what is awake within this (the screen's near ground)
const CONTACT_M := 3.0                ## a foe this near has reached him: he stands and fights
const PUSH_S := 2.0                   ## so has one awake in sight for this long: he does not run past what is after him
const STAND_LIFE := 0.75              ## so has a hurt: under this share of life he stands and fights whatever is in sight
const CORNERED_S := 3.0               ## a step back that moved him under 1 m: no more stepping back for this long
const DRINK_AT := 0.45                ## a Blood Draught under this share of life
const DRINK_GAP := 2.0                ## s between draughts (one works for 2 s)

var world: Overworld
var hero: Player
var raised := {}                      ## leg -> [level he arrived at, level given] when the plan's floor was applied
var returning := false                ## walking back to where he died
var resume: Array[Vector3] = []       ## the road points to walk back through
var _placed := {}                     ## PLAN index -> true
var _kite_t := 0.0
var _kite_from := Vector3.ZERO
var _cornered_t := 0.0
var _stall_t := 0.0
var _stall_hp := -1.0
var _stall_e: Enemy
var _close_t := 0.0
var _drink_t := 0.0
var _was_alive := true
var _standing := false                ## in a fight (until nothing awake is in sight)
var _seen_t := 0.0                    ## s something awake has been in sight while he walked on

func setup(w: Overworld) -> void:
	world = w
	hero = w.player
	hero.god = false
	hero.leveled.connect(func(_l: int) -> void: place_points())
	place_points()

## The plan's floor for a leg: a hero below it gets the XP for it (and its points, placed like the rest).
func enter_leg(leg: String) -> void:
	var want := int(LEG_LEVEL.get(leg, 1))
	var st := hero.state
	if st.level < want:
		raised[leg] = [st.level, want]
		st.add_xp(Rules.xp_for_level(want) - st.xp)
		place_points()

func place_points() -> void:
	var st := hero.state
	var progress := true
	while st.skill_points > 0 and progress:
		progress = false
		for i in PLAN.size():
			if not _placed.has(i) and st.place_skill(PLAN[i]):
				_placed[i] = true
				progress = true
				break
	var n := 0
	while st.stat_points > 0:
		st.place_stat("vitality" if n % 5 < 3 else "spirit")
		n += 1
	# Every skill he has learnt on a button (the six slots hold them all at these levels).
	var slot := 1
	for id: String in ["leech_bolt", "clot_shards", "heartburst", "open_vein"]:
		if st.rank(id) > 0 and slot < CharacterState.SLOT_ACTIONS.size():
			st.assign_slot(slot, id)
			slot += 1

func state_code() -> int:
	return 1 if not hero.alive else (2 if returning else 0)

## Call every frame. True on the frame he is up again after a death (the bench then plans the walk back).
func woke() -> bool:
	if not hero.alive:
		_was_alive = false
		return false
	if not _was_alive and not world._busy:
		_was_alive = true
		return true
	return false

func _foe(r: float) -> Enemy:
	var best: Enemy = null
	var bd := INF
	for e in world.crowd.enemies:
		if not e.alive:
			continue
		var d := e.global_position.distance_squared_to(hero.global_position)
		if not (e.aggro or d < 81.0) or d > r * r:
			continue
		var score := d + (400.0 if e.is_elite() else 0.0)
		if score < bd:
			bd = score
			best = e
	return best

## Crowded (2 or more within 2.5 m): half a second's step away from them, along the walkable ground. If the step
## took him nowhere (cornered against a wall), he fights where he stands for a while instead of trying again.
func _kite(dt: float) -> bool:
	if _kite_t > 0.0:
		_kite_t -= dt
		if _kite_t <= 0.0 and hero.global_position.distance_to(_kite_from) < 1.0:
			_cornered_t = CORNERED_S
		return true
	if _cornered_t > 0.0:
		_cornered_t -= dt
		return false
	var near := world.crowd.hostiles_near(hero.global_position, 2.5)
	if near.size() < 2:
		return false
	_kite_from = hero.global_position
	var c := Vector3.ZERO
	for e in near:
		c += e.global_position
	c /= near.size()
	var away := hero.global_position - c
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else -hero.facing
	hero.move_to(NavigationServer3D.map_get_closest_point(world.get_world_3d().navigation_map, hero.global_position + away * 6.0))
	_kite_t = 0.5
	return true

func _drink(dt: float) -> void:
	_drink_t -= dt
	if _drink_t > 0.0:
		return
	var st := hero.state
	var want := ""
	if hero.life < hero.max_life() * DRINK_AT:
		want = "blood"
	elif hero.warmth < hero.max_warmth() * 0.15:
		want = "warmth"
	if want == "":
		return
	for i in st.belt.size():
		if st.belt[i] == want and hero.drink(i):
			_drink_t = DRINK_GAP
			return

## One frame of fighting if anything is near. True if he fought (the bench then does not walk him on).
func fight(dt: float) -> bool:
	if not hero.alive:
		return true
	_drink(dt)
	var e := _foe(SIGHT_M)
	if e == null:
		_standing = false
		_seen_t = 0.0
		return false
	# He walks on until something reaches him, has hurt him, or has been after him in sight for PUSH_S; then he stands
	# and fights until nothing awake is in sight.
	if not _standing:
		_seen_t += dt
		var reached := hero.life < hero.max_life() * STAND_LIFE or _seen_t >= PUSH_S
		if not reached:
			for o in world.crowd.enemies:
				if o.alive and o.aggro and o.global_position.distance_squared_to(hero.global_position) < CONTACT_M * CONTACT_M:
					reached = true
					break
		if not reached:
			return false
		_standing = true
	var sk := hero.skills
	var st := hero.state
	# A pack on top of him: Heartburst (6 m round the hero) before stepping away.
	if st.rank("heartburst") > 0 and hero.warmth >= sk.cost("heartburst") and sk.cooldown_left("heartburst") <= 0.0 \
			and world.crowd.hostiles_near(hero.global_position, 5.5).size() >= 3:
		hero.path = PackedVector3Array()
		if sk.cast("heartburst"):
			return true
	if _kite(dt):
		return true
	# Blows not landing for 3 s (a tree or a hut in the way, an ice shield): close in for a second.
	if e != _stall_e:
		_stall_e = e
		_stall_hp = e.health + e.shield
		_stall_t = 0.0
	_stall_t += dt
	if e.health + e.shield < _stall_hp - 0.01:
		_stall_hp = e.health + e.shield
		_stall_t = 0.0
	if _stall_t > 3.0:
		_stall_t = 0.0
		_close_t = 1.2
	if _close_t > 0.0:
		_close_t -= dt
		hero.move_to(NavigationServer3D.map_get_closest_point(world.get_world_3d().navigation_map, e.global_position))
		if Overworld._flat_dist(hero.global_position, e.global_position) < 2.0:
			sk.cast("basic_attack")
		return true
	hero.path = PackedVector3Array()
	hero.lock_target = e
	var near := world.crowd.hostiles_near(e.global_position, 4.0).size()
	var dist := Overworld._flat_dist(hero.global_position, e.global_position)
	if st.rank("open_vein") > 0 and e.is_elite() and hero.warmth > 20.0 and dist < 11.0:
		sk.hold_channel = true
		if sk.channel == "":
			sk.cast("open_vein")
		return true
	if sk.channel != "":
		sk.hold_channel = false
		sk.end_channel()
	if st.rank("clot_shards") > 0 and near >= 2 and hero.warmth > 6.0 and dist < 9.0:
		sk.cast("clot_shards")
	elif dist < 1.8 and hero.warmth < 3.0:
		sk.cast("basic_attack")
	else:
		sk.cast("leech_bolt")
	return true

## Not fighting this frame: let go of a held channel.
func at_ease() -> void:
	if hero.skills.channel != "" or hero.skills.hold_channel:
		hero.skills.hold_channel = false
		hero.skills.end_channel()
