class_name GearKit
extends RefCounted
## M3's owner check (tools/play.sh gear): a fresh hero, never saved, wearing a plain Quilted Coat and the Gutting
## Lancet, with the other M3 gear in the backpack: the Skinning Knife, the Hatchet, the Wool Hood (helm), the coat in
## two more tints (Magic and Rare), and Rare Mittens, Fur Boots and Rope Belt. Equip and remove them in the inventory
## and watch the hero change. He is level 5, so every item's requirement is met. The backpack keeps room for whatever an equip hands back. Magic and Rare items roll
## their affixes from a fixed seed.

const SEED := 20261129
const WORN := {"main_hand": ["gutting_lancet", "plain"], "body": ["quilted_coat", "plain"]}
const PACK := [["quilted_coat", "magic"], ["quilted_coat", "rare"], ["hatchet", "plain"], ["skinning_knife", "plain"],
	["wool_hood", "plain"], ["mittens", "rare"], ["fur_boots", "rare"], ["rope_belt", "rare"]]

const LEVEL := 5      ## every M3 item's level requirement met (the Rope Belt needs 3)

## The glow check (tools/play.sh glows, 2026-12-02): the Meshy hero's tints over his texture in every look the armour
## can take. He wears a Set coat, mittens, boots and belt (the green trim); the backpack holds a Unique of each (the gold
## trim) and the coat as Magic (blue dye) and Rare (red dye). No Set or armour Unique exists in the loot yet, so these
## are test pieces (their quality set by hand; the Uniques are named "Glow Test"); never saved.
const GLOWS_WORN := {"main_hand": ["gutting_lancet", "plain"], "body": ["quilted_coat", "set"], "gloves": ["mittens", "set"],
	"boots": ["fur_boots", "set"], "belt": ["rope_belt", "set"]}
const GLOWS_PACK := [["quilted_coat", "unique"], ["quilted_coat", "magic"], ["quilted_coat", "rare"], ["mittens", "unique"],
	["fur_boots", "unique"], ["rope_belt", "unique"]]

static func apply(st: CharacterState, kit := "gear") -> void:
	if st.level < LEVEL:
		st.level = LEVEL
		st.xp = maxi(st.xp, Rules.xp_for_level(LEVEL))
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for slot: String in st.equipment.keys():
		st.equipment.erase(slot)
	st.backpack.clear()
	var worn: Dictionary = GLOWS_WORN if kit == "glows" else WORN
	var pack: Array = GLOWS_PACK if kit == "glows" else PACK
	for slot: String in worn:
		st.equipment[slot] = st.new_item(_make(worn[slot][0], worn[slot][1], rng))
	for e: Array in pack:
		st.backpack.add(st.new_item(_make(e[0], e[1], rng)))
	st.gear_changed()

static func _make(base: String, q: String, rng: RandomNumberGenerator) -> Item:
	if q == "plain":
		return Item.make_equip(base, "plain", 3)
	var it := Loot.make_item(base, "rare" if q in ["set", "unique"] else q, 3, rng)
	it.quality = q
	if q == "unique":
		it.unique_id = "glow_test"
	return it
