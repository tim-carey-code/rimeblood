class_name PlayLog
extends RefCounted
## The hero's play clock and run log (owner 2026-12-02: "i need an actual timer on this time instead of just guessing"),
## for timed playtests and the XP curve check (docs/planning/XP_CURVE_CHECK.md). It counts real seconds of play: the
## Overworld ticks it while the world runs (hit-stop slows delta, so then it passes wall-clock seconds: real_seconds), and the
## GameMenu ticks it while the Inventory, Character or Skills tab is open (they pause the world), filed apart as menu
## time. Only the Options tab (the pause menu) and a shut game stop it. It is saved with the hero (CharacterState
## "play", an optional key: an older save starts at 0:00:00 and says so).
## It records when each level, each zone's first visit, each boss kill and each death came, the kills, and the play
## time spent in each zone; report() is the text written next to the save for the owner to paste back.
## Pure apart from GameData's names: tests drive it with any step.

const MAX_EVENTS := 2000

var play_s := 0.0             ## seconds of play (menu time included)
var menu_s := 0.0             ## of which, seconds with a menu tab open (not Options)
var kills := 0                ## hostile monsters killed by the hero or his Thralls
var zone_s := {}              ## zone id -> seconds of play spent there
var events: Array = []        ## [{"t", "kind", "id", "level"}], in order; kind: start, level, zone, boss, death
var from_old_save := false    ## the clock began on a save made before it existed

## The real seconds a frame took: `delta` normally; while hit-stop has slowed Engine.time_scale, the wall clock's
## `wall_dt` (as AGENTS.md's gotcha says, deltas under --fixed-fps go wrong while time is slowed). At most 0.25 s, so a
## hitch or a breakpoint never adds minutes.
static func real_seconds(delta: float, time_scale: float, wall_dt: float) -> float:
	return clampf(delta if time_scale >= 0.999 else wall_dt, 0.0, 0.25)

static func fresh(level := 1) -> PlayLog:
	var p := PlayLog.new()
	p.note("start", "", level)
	return p

## Advances `dt` seconds of play, spent in `zone`.
func tick(dt: float, zone := "", in_menu := false) -> void:
	if dt <= 0.0:
		return
	play_s += dt
	if in_menu:
		menu_s += dt
	if zone != "":
		zone_s[zone] = float(zone_s.get(zone, 0.0)) + dt

func note(kind: String, id: String, level: int) -> void:
	if events.size() >= MAX_EVENTS:
		return
	events.append({"t": snappedf(play_s, 0.1), "kind": kind, "id": id, "level": level})

## Whether the hero's first visit to the zone was recorded.
func has_zone_visit(zone: String) -> bool:
	for e: Dictionary in events:
		if e.kind == "zone" and e.id == zone:
			return true
	return false

## The first time a zone is entered (true when it is new to this hero and was logged).
func note_zone(zone: String, level: int) -> bool:
	if has_zone_visit(zone):
		return false
	var n := events.size()
	note("zone", zone, level)
	return events.size() > n

func deaths() -> int:
	return events.filter(func(e: Dictionary) -> bool: return e.kind == "death").size()

## Play seconds when `level` was reached (-1 if not logged).
func level_at(level: int) -> float:
	for e: Dictionary in events:
		if e.kind == "level" and int(e.level) == level:
			return float(e.t)
	return -1.0

func to_dict() -> Dictionary:
	var zs := {}
	for z: String in zone_s:
		zs[z] = snappedf(float(zone_s[z]), 0.1)
	return {"play_s": snappedf(play_s, 0.1), "menu_s": snappedf(menu_s, 0.1), "kills": kills, "zone_s": zs, "events": events.duplicate(true), "from_old_save": from_old_save}

## An older save (no "play" key) starts the clock at 0 and is marked, so its report says the time is partial.
static func from_dict(d: Variant, level := 1) -> PlayLog:
	if not (d is Dictionary) or not (d as Dictionary).has("play_s"):
		var p := fresh(level)
		p.from_old_save = true
		return p
	var dd: Dictionary = d
	var p := PlayLog.new()
	p.play_s = maxf(0.0, float(dd.play_s))
	p.menu_s = clampf(float(dd.get("menu_s", 0.0)), 0.0, p.play_s)
	p.kills = maxi(0, int(dd.get("kills", 0)))
	p.from_old_save = bool(dd.get("from_old_save", false))
	var zs: Variant = dd.get("zone_s", {})
	if zs is Dictionary:
		for z: String in (zs as Dictionary):
			p.zone_s[z] = maxf(0.0, float(zs[z]))
	var ev: Variant = dd.get("events", [])
	if ev is Array:
		for e: Variant in ev:
			if e is Dictionary and (e as Dictionary).has("t") and (e as Dictionary).has("kind") and p.events.size() < MAX_EVENTS:
				p.events.append({"t": float(e.t), "kind": str(e.kind), "id": str(e.get("id", "")), "level": int(e.get("level", 1))})
	return p

## "1:02:03"
static func clock_text(seconds: float) -> String:
	var s := maxi(0, int(floor(seconds)))
	return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]

static func _zone_name(id: String) -> String:
	var n := str(GameData.zone(id).get("name", ""))
	return GameData.text(n) if n != "" else id

## The run as text: totals, every logged moment, the minutes each level took, and play time per zone.
func report(level: int, xp: int, title := "") -> String:
	var out: Array[String] = []
	out.append("Rimeblood play log%s" % ((" (%s)" % title) if title != "" else ""))
	out.append("Play time %s (%s of it in menus) | level %d (%d XP) | %d kills (%.1f a minute) | %d deaths" % [clock_text(play_s), clock_text(menu_s), level, xp, kills,
			kills / maxf(play_s / 60.0, 1.0 / 60.0), deaths()])
	if events.size() >= MAX_EVENTS:
		out.append("The log is full (%d moments): later ones are not listed." % MAX_EVENTS)
	if from_old_save:
		out.append("The clock started on a save made before it existed: times count from when this build first loaded it.")
	out.append("")
	out.append("When")
	for e: Dictionary in events:
		var what := ""
		match str(e.kind):
			"start": what = "the clock starts"
			"level": what = "level %d" % int(e.level)
			"zone": what = "first time in %s" % _zone_name(str(e.id))
			"boss": what = "slew %s" % str(e.id).capitalize()
			"death": what = "died (in %s)" % _zone_name(str(e.id)) if str(e.id) != "" else "died"
			_: what = str(e.kind)
		out.append("  %s  L%-2d  %s" % [clock_text(float(e.t)), int(e.level), what])
	out.append("")
	out.append("Minutes each level took")
	var prev := -1.0
	for e: Dictionary in events:
		if str(e.kind) == "start":
			prev = float(e.t)
		elif str(e.kind) == "level" and prev >= 0.0:
			out.append("  level %d -> %d: %.1f min" % [int(e.level) - 1, int(e.level), (float(e.t) - prev) / 60.0])
			prev = float(e.t)
	out.append("")
	out.append("Play time per zone")
	var ids := zone_s.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return float(zone_s[a]) > float(zone_s[b]))
	for z: String in ids:
		out.append("  %s  %s" % [clock_text(float(zone_s[z])), _zone_name(z)])
	return "\n".join(out) + "\n"
