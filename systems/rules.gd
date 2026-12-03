class_name Rules
extends RefCounted
## The plan's formulas (GAME_PLAN.md §4 and §7), in one place, pure and testable. Every number is a test
## value. Nothing here reads Tuning, so headless tools can use it.

const STAT_POINTS_PER_LEVEL := 5
const SKILL_POINTS_PER_LEVEL := 1
const LEVEL_CAP := 70
const RESIST_CAP := 0.75
const DEFENCE_CAP := 0.75
const TOTAL_REDUCTION_CAP := 0.85

## Leechwright at level 1 (§4.1).
const BASE_STATS := {"strength": 12, "agility": 15, "vitality": 18, "spirit": 25}

## Variant multipliers (§7): life, damage, XP.
const VARIANTS := {
	"normal": {"life": 1.0, "damage": 1.0, "xp": 1.0},
	"champion": {"life": 3.0, "damage": 1.7, "xp": 3.0},
	"unique": {"life": 6.0, "damage": 2.0, "xp": 6.0},
	"minion": {"life": 1.0, "damage": 1.0, "xp": 1.0},   ## a unique's pack: normal numbers plus its shared affix
	"boss": {"life": 35.0, "damage": 1.0, "xp": 25.0},     ## M4b: §7's mini-boss (the Sledge-Hound): 35 x T(L), its own hit table, XP x25
}

# --- Hero ---

static func max_life(level: int, vitality: int) -> float:
	return 20.0 + 2.0 * level + 3.0 * vitality

static func max_warmth(level: int, spirit: int) -> float:
	return floorf(10.0 + 1.5 * level + 2.0 * spirit)

## Defence from Agility (+2 per point); armour comes with items in M1b.
static func defence(agility: int) -> float:
	return 2.0 * agility

## XP needed to go from `level` to `level + 1`.
static func xp_to_next(level: int) -> int:
	var xp := 60.0 * level * level
	if level >= 40:
		xp *= 1.0 + 0.2 * (level - 40)
	return int(xp)

## Total XP at the start of `level` (level 1 = 0).
static func xp_for_level(level: int) -> int:
	var total := 0
	for l in range(1, level):
		total += xp_to_next(l)
	return total

## XP for killing a monster: (5 + 3 × monster level) × family × variant, with the level-gap rule.
static func monster_xp(monster_level: int, family_mult: float, variant_mult: float, hero_level: int) -> float:
	var base := (5.0 + 3.0 * monster_level) * family_mult * variant_mult
	var below := hero_level - monster_level
	var factor := 1.0
	if below > 5:
		factor = maxf(0.05, 1.0 - 0.15 * (below - 5))
	return base * factor

## Max rank allowed by level and gate (§5 tree rules).
static func max_rank(level: int, gate: int) -> int:
	return clampi(level - gate + 1, 0, 20)

# --- Monsters ---

## Trash life T(L).
static func trash_life(level: int) -> float:
	return 24.0 * pow(1.12, level - 1)

## Reference life R(L): monster hits are a share of it.
static func ref_life(level: int) -> float:
	return 60.0 + 12.0 * level

## The Whiteout's monster level (§8, M4d): the hero's level + 2, never below the area's own level, never above the
## chapter cap + 2 (42 / 54 / 64).
static func whiteout_level(hero_level: int, area_level: int, chapter_cap: int, over_hero := 2, cap_over := 2) -> int:
	return clampi(hero_level + over_hero, area_level, maxi(area_level, chapter_cap + cap_over))

# --- Damage (§4.2, the only definition) ---

## Rank bracket: 1 + per-rank % × (rank − 1).
static func rank_mult(per_rank: float, rank: int) -> float:
	return 1.0 + per_rank * maxi(0, rank - 1)

## A spell hit: base × rank × synergy × gear × target × (1 − resistance).
static func spell_hit(base: float, per_rank: float, rank: int, synergy := 0.0, gear := 0.0, taken := 0.0, resist := 0.0) -> float:
	return base * rank_mult(per_rank, rank) * (1.0 + synergy) * (1.0 + gear) * (1.0 + taken) * (1.0 - minf(resist, RESIST_CAP))

## An attack hit: (weapon × (1 + enhanced) + flat) × skill × (gear and stats: Strength % + matching %) × target × (1 − resistance).
static func attack_hit(weapon: float, strength: int, enhanced := 0.0, flat := 0.0, skill := 0.0, gear := 0.0, taken := 0.0, resist := 0.0) -> float:
	return (weapon * (1.0 + enhanced) + flat) * (1.0 + skill) * (1.0 + 0.01 * strength + gear) * (1.0 + taken) * (1.0 - minf(resist, RESIST_CAP))

## Physical damage stopped by Defence (owner decision 2026-11-28, replacing the plan's D / (D + 40 x level)):
##   reduction = D / (D + DEFENCE_BASE + DEFENCE_PER_LEVEL x attacker level), capped at 75%.
## Read it as: Defence equal to 250 + 10 x the attacker's level stops half of a hit; the 75% cap needs three
## times that. An un-geared hero (Agility 15 = 30 Defence) stops about 10% at level 1 and a few % later, so
## §7's ladder (15-29 trash blows) holds with Defence applied; armour is what moves the number.
const DEFENCE_BASE := 250.0
const DEFENCE_PER_LEVEL := 10.0

static func defence_reduction(defence_value: float, attacker_level: int) -> float:
	if defence_value <= 0.0:
		return 0.0
	return minf(DEFENCE_CAP, defence_value / (defence_value + DEFENCE_BASE + DEFENCE_PER_LEVEL * maxi(attacker_level, 1)))

static func damage_taken(amount: float, physical: bool, defence_value: float, attacker_level: int, resist := 0.0, other_reduction := 0.0) -> float:
	var r := defence_reduction(defence_value, attacker_level) if physical else minf(resist, RESIST_CAP)
	var total := 1.0 - (1.0 - r) * (1.0 - other_reduction)
	return amount * (1.0 - minf(total, TOTAL_REDUCTION_CAP))

## Raise Thrall: how many Thralls a rank allows (count_by_rank = [[rank, count], ...]).
static func thrall_count(rank: int, count_by_rank: Array) -> int:
	var n := 0
	for pair: Array in count_by_rank:
		if rank >= int(pair[0]):
			n = int(pair[1])
	return n

## Red Mist's cost and range by rank.
static func scaled(base: float, per_rank: float, rank: int, lo := -INF, hi := INF) -> float:
	return clampf(base + per_rank * maxi(0, rank - 1), lo, hi)
