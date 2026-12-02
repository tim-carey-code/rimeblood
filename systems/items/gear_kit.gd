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

static func apply(st: CharacterState) -> void:
	if st.level < LEVEL:
		st.level = LEVEL
		st.xp = maxi(st.xp, Rules.xp_for_level(LEVEL))
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for slot: String in st.equipment.keys():
		st.equipment.erase(slot)
	st.backpack.clear()
	for slot: String in WORN:
		st.equipment[slot] = st.new_item(_make(WORN[slot][0], WORN[slot][1], rng))
	for e: Array in PACK:
		st.backpack.add(st.new_item(_make(e[0], e[1], rng)))
	st.gear_changed()

static func _make(base: String, q: String, rng: RandomNumberGenerator) -> Item:
	if q == "plain":
		return Item.make_equip(base, "plain", 3)
	var it := Loot.make_item(base, q, 3, rng)
	it.quality = q
	return it
