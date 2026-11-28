class_name HearthPot
extends RefCounted
## The Hearth-Pot (GAME_PLAN.md §6): an iron pot of banked coals carried on your back. Put the ingredients in
## its 3 x 4 grid and Stoke. M1b has two of its five recipes:
##   Kindle Up  3 of a common Cinder (ladder ranks 1-12) -> the next Cinder
##              (uncommon and rare bands need 2 plus a Cut or Bright gem: none exist before M4)
##   Brighten   3 gems of one type and grade -> the next grade
## Thaw, Pierce and Recast are M4 and later. The contents must be exactly one recipe's ingredients.

const COMMON_MAX_RANK := 12

static func db() -> Dictionary:
	return GameData.items()

## Which recipe the contents make ("" if none) and what comes out.
static func match_recipe(contents: Array) -> Dictionary:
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
static func stoke(pot: InventoryGrid, next_uid: Callable) -> String:
	var contents := pot.items()
	var m := match_recipe(contents)
	if m.is_empty():
		return ""
	for it: Item in contents:
		pot.remove(it)
	var out: Item = m.out
	out.uid = int(next_uid.call())
	pot.add(out)
	return str(m.recipe)
