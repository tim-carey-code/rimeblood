class_name WhiteoutClock
extends RefCounted
## The Whiteout's clock (C1_BRIEF.md §4.6): `on_s` (20 minutes) of storm, then `off_s` (10)
## clear, counted in play time. It moves only when tick() is called, and the Overworld calls it from _process, so it
## stops while the game is paused (the Options tab, the pause menu) and never moves while the game is shut: the save
## keeps the phase and the seconds left, and a load carries on from there.
##
## The first cycle: a new hero, and a save from before M4d (migrated), starts in the clear phase with the full
## `off_s` to go. After 10 minutes of play, the first storm starts as soon as the hero has reached an eligible zone.
## The elite timer (one Whiteout elite every `elite_every_s`) counts only while the storm is on and the hero
## stands in the active zone (tick_elite); it is saved too, so neither a reload nor a zone change gives an early elite.
## Pure apart from GameData's table: tests drive it with any step.

const M4D_ZONE := "blackpine"   ## The original fixed storm and the practice start.

var zone_id := ""            ## The current or last target, also saved during the clear phase.
var phase := "off"           ## "on" (the storm is over the zone) or "off"
var left := 600.0            ## seconds of play left in this phase
var elite_left := 120.0      ## seconds in the active storm left before the next elite
var cycles := 0              ## storms begun (tests, the map)
var elites := 0              ## Whiteout elites spawned (tests: no duplicates)

static func data() -> Dictionary:
	return GameData.world().get("whiteout", {})

static func rotation() -> Array:
	return data().get("rotation", [])

## Walk the fixed order from the last storm, skipping zones the hero has yet to reach.
func next_zone(eligible: Array[String]) -> String:
	if eligible.is_empty():
		return ""
	var order := rotation()
	var previous := order.find(zone_id)
	for step in range(1, order.size() + 1):
		var candidate := str(order[(previous + step) % order.size()])
		if eligible.has(candidate):
			return candidate
	return ""

static func phase_length(p: String) -> float:
	return float(data().get("on_s" if p == "on" else "off_s", 1200.0 if p == "on" else 600.0))

## The state a new hero starts with.
static func fresh() -> WhiteoutClock:
	var c := WhiteoutClock.new()
	c.phase = str(data().get("first_phase", "off"))
	c.left = phase_length(c.phase)
	c.elite_left = float(data().get("elite_every_s", 120.0))
	return c

func is_on() -> bool:
	return phase == "on"

## Advances `dt` seconds of play. Returns the phases begun on the way, in order ("on", "off"); a long step can pass
## more than one.
func tick(dt: float, eligible: Array[String] = []) -> Array[String]:
	var out: Array[String] = []
	if dt <= 0.0:
		return out
	left -= dt
	while left <= 0.0:
		if is_on():
			phase = "off"
		else:
			var target := next_zone(eligible)
			if target.is_empty():
				left = 0.0
				break
			phase = "on"
			cycles += 1
			zone_id = target
			elite_left = float(data().get("elite_every_s", 120.0))
		left += phase_length(phase)
		out.append(phase)
	return out

## Counts the elite timer down by `dt` spent in the active storm; true when an elite is due (the timer starts over).
func tick_elite(dt: float) -> bool:
	if not is_on() or dt <= 0.0:
		return false
	elite_left -= dt
	if elite_left <= 0.0:
		elite_left += float(data().get("elite_every_s", 120.0))
		elites += 1
		return true
	return false

## Sets the phase and the seconds left (tests, `-- whiteout=on`, the practice start).
func set_phase(p: String, seconds := -1.0) -> void:
	phase = "on" if p == "on" else "off"
	left = seconds if seconds > 0.0 else phase_length(phase)
	if phase == "on":
		elite_left = float(data().get("elite_every_s", 120.0))

func to_dict() -> Dictionary:
	return {"phase": phase, "zone": zone_id, "left": snappedf(left, 0.01), "elite_left": snappedf(elite_left, 0.01), "cycles": cycles, "elites": elites}

static func from_dict(d: Variant) -> WhiteoutClock:
	var c := fresh()
	if not (d is Dictionary):
		return c
	var dd: Dictionary = d
	c.phase = "on" if str(dd.get("phase", c.phase)) == "on" else "off"
	c.left = clampf(float(dd.get("left", c.left)), 0.01 if c.is_on() else 0.0, phase_length(c.phase))
	c.elite_left = clampf(float(dd.get("elite_left", c.elite_left)), 0.01, float(data().get("elite_every_s", 120.0)))
	c.cycles = maxi(0, int(dd.get("cycles", 0)))
	var saved_zone := str(dd.get("zone", M4D_ZONE if c.is_on() or c.cycles > 0 else ""))
	if rotation().has(saved_zone):
		c.zone_id = saved_zone
	c.elites = maxi(0, int(dd.get("elites", 0)))
	return c

## "12:34"
static func clock_text(seconds: float) -> String:
	var s := maxi(0, int(ceil(seconds)))
	return "%d:%02d" % [s / 60, s % 60]
