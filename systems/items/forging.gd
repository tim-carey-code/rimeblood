class_name Forging
extends RefCounted
## Sockets and Forgings (GAME_PLAN.md §6, "Forgings: the exact rule"). A Forging forms when all five hold:
## (1) the base is Plain or Fine (never Worn, Magic, Rare, Set, Unique, Smithed or Frozen); (2) the type
## matches; (3) the socket count matches exactly; (4) the sockets started empty; (5) the Cinders went in, in
## order. Its bonus ranges roll once when it forms. A wrong order or base gives only the Cinders' own bonuses.
## Cinders do not come out by themselves: Brannoc pulls them for a fee (systems/items/smith.gd, owner 2026-12-03).

static func db() -> Dictionary:
	return GameData.items()

## Why `what` cannot go into `host` ("" if it can).
static func can_insert(host: Item, what: Item) -> String:
	if host == null or what == null or not host.is_equipment():
		return "not_host"
	if not what.is_socketable():
		return "not_socketable"
	if host.empty_sockets() <= 0:
		return "no_socket"
	return ""

## Puts a Cinder or gem in the next empty socket, then checks the Forging rule. Returns the Forging id that
## formed, "" if none, or "!reason" when nothing went in.
static func insert(host: Item, what: Item, rng: RandomNumberGenerator) -> String:
	var why := can_insert(host, what)
	if why != "":
		return "!" + why
	host.socketed.append(what)
	if host.empty_sockets() == 0:
		var fid := match_forging(host)
		if fid != "":
			form(host, fid, rng)
			return fid
	return ""

## The Forging this filled item satisfies, or "".
static func match_forging(host: Item) -> String:
	if host.forging != "":
		return ""
	if not (host.quality == "plain" or host.quality == "fine"):
		return ""                                         # rule 1
	var order: Array[String] = []
	for s in host.socketed:
		if s.kind != "cinder":
			return ""                                     # a gem in a socket: not a Forging
		order.append(s.id)
	for fid: String in db().forgings:
		var f: Dictionary = db().forgings[fid]
		if not (f.types as Array).has(host.type()):
			continue                                      # rule 2
		if host.sockets != int(f.sockets) or order.size() != int(f.sockets):
			continue                                      # rule 3 (rule 4: socketed holds everything that went in, in order)
		var want: Array = f.order
		var same := true
		for i in want.size():
			if order[i] != str(want[i]):
				same = false
				break
		if same:
			return fid                                    # rule 5
	return ""

static func form(host: Item, fid: String, rng: RandomNumberGenerator) -> void:
	var f: Dictionary = db().forgings[fid]
	host.forging = fid
	host.forging_roll = {}
	var rolled: Dictionary = f.get("rolled", {})
	for k: String in rolled:
		var r: Array = rolled[k]
		host.forging_roll[k] = rng.randi_range(int(r[0]), int(r[1]))
