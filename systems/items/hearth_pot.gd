class_name HearthPot
extends RefCounted
## The Hearth-Pot (GAME_PLAN.md §6): an iron pot of banked coals carried on your back. Put the ingredients in
## its 3 x 4 grid and Stoke. Three of its five recipes:
##   Kindle Up  3 of a common Cinder (ladder ranks 1-12) -> the next Cinder
##              (uncommon and rare bands need 2 plus a Cut or Bright gem: none exist before M4)
##   Brighten   3 gems of one type and grade -> the next grade
##   Thaw       1 Frozen block + Tinder (a stack of any size; one is burned) -> the thawed item (M4d), rolled by
##              Loot.thaw from the block's stored type, ilvl, magic find and source, never from the hero's gear
## Pierce and Recast are later. The contents must be exactly one recipe's ingredients. Thaw needs a random number
## generator (the world's loot_rng); without one it does not match.

const COMMON_MAX_RANK := 12

## The recipes in the game (Pierce and Recast come later). Owner 2026-12-01: the hero learns each one by stoking it,
## or from a quest (CharacterState.learn_recipe, the hook a future main-quest step introducing the pot will call).
const RECIPES: Array[String] = ["kindle_up", "brighten", "thaw"]

static func db() -> Dictionary:
	return GameData.items()

## The Thaw recipe's two ingredients ({"frozen": Item, "tinder": Item}) if the contents are exactly one Frozen
## block and one Tinder stack, else {}.
static func thaw_ingredients(contents: Array) -> Dictionary:
	if contents.size() != 2:
		return {}
	var fz: Item = null
	var tinder: Item = null
	for it: Item in contents:
		if it.kind == "frozen":
			fz = it
		elif it.kind == "tinder" and it.count >= 1:
			tinder = it
	if fz == null or tinder == null:
		return {}
	return {"frozen": fz, "tinder": tinder}

## Why the contents cannot thaw ("" if they can or hold no Frozen block): "need_tinder" for a block with no Tinder,
## "one_block" for more than one block (the pot thaws one at a time).
static func thaw_problem(contents: Array) -> String:
	var blocks := contents.filter(func(it: Item) -> bool: return it.kind == "frozen").size()
	if blocks == 0:
		return ""
	if blocks > 1:
		return "one_block"
	if not contents.any(func(it: Item) -> bool: return it.kind == "tinder" and it.count >= 1):
		return "need_tinder"
	return ""

## Which recipe the contents make ("" if none) and what comes out. Thaw has no "out" here: it is rolled on Stoke.
static func match_recipe(contents: Array) -> Dictionary:
	var th := thaw_ingredients(contents)
	if not th.is_empty():
		return {"recipe": "thaw", "frozen": th.frozen, "tinder": th.tinder}
	if contents.size() != 3:
		return {}
	var first: Item = contents[0]
	for it: Item in contents:
		if it.kind != first.kind or it.id != first.id:
			return {}
	if first.kind == "cinder":
		var order: Array = db().cinder_order
		var i := order.find(first.id)
		if i < 0 or i + 1 >= order.size() or int(db().cinders[first.id].rank) > COMMON_MAX_RANK:
			return {}
		return {"recipe": "kindle_up", "out": Item.make("cinder", order[i + 1])}
	if first.kind == "gem":
		var g := first.gem_grade()
		var grades: Array = db().gems.grades
		if g < 0 or g + 1 >= grades.size():
			return {}
		return {"recipe": "brighten", "out": Item.make("gem", "%s_%s" % [first.gem_type(), grades[g + 1]])}
	return {}

## Stoke the grid: on a match the ingredients go and the result lands in the pot. Returns the recipe id or "".
## Thaw burns exactly one Tinder (the rest of the stack stays in the pot) and the block, and only when the thawed
## item is made and placed; on any failure the pot is left as it was.
static func stoke(pot: InventoryGrid, next_uid: Callable, rng: RandomNumberGenerator = null) -> String:
	var contents := pot.items()
	var m := match_recipe(contents)
	if m.is_empty():
		return ""
	if m.recipe == "thaw":
		return _thaw(pot, m.frozen, m.tinder, next_uid, rng)
	for it: Item in contents:
		pot.remove(it)
	var out: Item = m.out
	out.uid = int(next_uid.call())
	pot.add(out)
	return str(m.recipe)

static func _thaw(pot: InventoryGrid, fz: Item, tinder: Item, next_uid: Callable, rng: RandomNumberGenerator) -> String:
	if rng == null:
		return ""
	var out := Loot.thaw(fz, rng)
	if out == null:
		return ""
	var fz_at := pot.pos_of(fz)
	pot.remove(fz)
	var spent_stack := tinder.count <= 1
	var tinder_at := pot.pos_of(tinder)
	if spent_stack:
		pot.remove(tinder)
	else:
		tinder.count -= 1
	if not pot.place(out, fz_at) and not pot.add(out):
		# No room for what came out: undo, nothing is burned.
		if spent_stack:
			pot.place(tinder, tinder_at)
		else:
			tinder.count += 1
		pot.place(fz, fz_at)
		return ""
	out.uid = int(next_uid.call())
	return "thaw"
