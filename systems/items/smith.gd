class_name Smith
extends RefCounted
## Brannoc's bench (owner 2026-12-03): for a small fee he pulls every Cinder and gem out of an item's sockets and hands
## them back whole, so coals set in the wrong order (Soot before Tallow) are not wasted. The item keeps its sockets, now
## empty, so the right order can still form a Forging (rule 4: the sockets started empty). A Forging that had formed
## breaks with its coals (its roll goes too; set again, it rolls afresh). Pure: no nodes. The fee is a placeholder in
## Tuning (unsocket_fee_base + unsocket_fee_per_ilvl x item level).

## What Brannoc charges to empty `it`'s sockets.
static func fee(it: Item) -> int:
	return int(Tuning.unsocket_fee_base) + int(Tuning.unsocket_fee_per_ilvl) * maxi(it.ilvl, 1)

## The hero's items with something in a socket: worn gear (paper doll order), then the backpack (reading order).
static func items_with_coals(st: CharacterState) -> Array[Item]:
	var out: Array[Item] = []
	for slot: String in CharacterState.EQUIP_SLOTS:
		var it: Item = st.equipment.get(slot, null)
		if it and not it.socketed.is_empty():
			out.append(it)
	var pack: Array = st.backpack.items()
	pack.sort_custom(func(a: Item, b: Item) -> bool:
		var pa := st.backpack.pos_of(a)
		var pb := st.backpack.pos_of(b)
		return pa.y < pb.y or (pa.y == pb.y and pa.x < pb.x))
	for it: Item in pack:
		if it.is_equipment() and not it.socketed.is_empty():
			out.append(it)
	return out

## Why Brannoc cannot empty `it` now ("" if he can): "empty", "no_gold" or "no_room" (the backpack cannot take them all).
static func pull_problem(st: CharacterState, it: Item) -> String:
	if it == null or not it.is_equipment() or it.socketed.is_empty():
		return "empty"
	if st.gold < fee(it):
		return "no_gold"
	var added: Array[Item] = []
	var fits := true
	for s: Item in it.socketed:
		if st.backpack.add(s):
			added.append(s)
		else:
			fits = false
			break
	for s: Item in added:
		st.backpack.remove(s)
	return "" if fits else "no_room"

## Empties `it`'s sockets into the backpack and takes the fee. Returns "" or why not (pull_problem); nothing changes on a
## refusal.
static func pull(st: CharacterState, it: Item) -> String:
	var why := pull_problem(st, it)
	if why != "":
		return why
	st.gold -= fee(it)
	for s: Item in it.socketed:
		st.new_item(s)
		st.backpack.add(s)
	it.socketed.clear()
	it.forging = ""
	it.forging_roll = {}
	st.gear_changed()
	return ""

## True when the hero carries an item that could have formed Forging `fid` but no longer can: the right type and socket
## count, no Forging, and something in its sockets out of the Forging's order (a gem, or the wrong Cinder). The quest
## tracker then points the hero to Brannoc.
static func forging_blocked(st: CharacterState, fid: String) -> bool:
	var f: Dictionary = GameData.items().forgings.get(fid, {})
	if f.is_empty():
		return false
	var carried: Array = st.backpack.items()
	carried.append_array(st.equipment.values())
	for it: Item in carried:
		if it == null or not it.is_equipment() or it.forging != "" or it.socketed.is_empty():
			continue
		if not (it.quality == "plain" or it.quality == "fine"):
			continue                                      # Forging rule 1: this one could never have formed it
		if not (f.types as Array).has(it.type()) or it.sockets != int(f.sockets):
			continue
		var want: Array = f.order
		for i in it.socketed.size():
			var s: Item = it.socketed[i]
			if s.kind != "cinder" or i >= want.size() or s.id != str(want[i]):
				return true
	return false
