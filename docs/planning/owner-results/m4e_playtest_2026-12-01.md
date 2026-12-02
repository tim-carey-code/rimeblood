> Archived 2026-12-01 from OpenClaw's folders, unchanged below this note. Paths under `~/.local/share/openclaw/` and `~/.cache/openclaw/` are historical: evidence is now in `~/.local/share/rimeblood-agents/evidence/`, concept sheets in `~/.local/share/rimeblood-agents/concepts/`, plans in `docs/planning/`, and agent scratch in `~/.cache/rimeblood-agents/scratch/`.

# M4e owner full-run playtest — 2026-12-01

Build: `/home/tim/.local/share/openclaw/rimeblood/wt-m4e`, branch `m4e/s9-whole-run`, observed HEAD `2127e28`. This is owner feedback, not a fix or verified reproduction. The owner completed Saltwick → Skarrow, visited all four cellars and caches, and observed no frame drops. No timed GPU benchmark was reported.

## Run details (owner, added 2026-12-01)
- The full run (Saltwick to Skarrow) took about 45 minutes.
- The hero was level 10 to 11 at Skarrow.
- The owner did not farm the Whiteout.

## Bugs / usability
- Overlapping ground loot needs a controller-friendly way to cycle/select items.
- At Frostgate, after leaving the relit town, enemies respawned but neither attacked/acknowledged the hero nor could the hero attack them. High-priority combat-state/travel regression; reproduce and isolate before changing code.
- Fresh level-1 skill slots showed skills not yet unlocked. Owner wants only starting skills slotted; all other slots empty.
- Skill-tree lock text should say `Unlocks at level <n>`; omit `you are level <n>`.
- Town portal D-pad-up hold is not taught clearly. Current hint appears on world map only; add discoverable teaching.
- Raised thralls lag behind and behave poorly; inspect follow/navigation/targeting.
- Dying to Skarrow returns to floor-3 waypoint, requiring a run back to boss room. Owner questions this checkpoint distance.
- Frostgate lacked an obvious stash/other town services to owner; only Edda/potion vendor was noticed. Check whether the fire was relit, services spawned, and visual discoverability.

## Loot / balance and design
- Cellars and caches felt unrewarding, often apparently one junk item. Code currently gives chest 2 picks and cache 1 pick, with gold/potion/equipment possibilities; evaluate reward quality and quantity separately. Owner does not want amazing loot every time.
- Many knives/Gutting Lancets seemed to drop relative to other bases; verify level eligibility, weighting and sample distribution.
- Hearth-Pot recipes occupy too much UI; consider collapsible section or dedicated lore-fitting journal/codex.
- Owner asks whether Skarrow is beatable without Red Thaw. Existing rules also allow Raise Thrall, burning corpses by bowls, and ~101 damage during Feast channel, plus possibly winning without every Feast denial. Validate build balance rather than assume.
- Owner initially thought Leech Bolt points might raise Heartburst Warmth cost, but clarified they are unsure whether the screen actually showed a rising cost or the wording/UI was confusing. Current data says Heartburst cost is fixed 18, while Leech Bolt synergy adds +6% Heartburst damage per placed point. Review wording/layout first; investigate a calculation bug only if a changing cost is reproduced.
- Class elemental identity is unclear: is Leechwright Blood, Rot or Fire? Current skills data mostly Blood plus physical Clot/Thrall; added fire on gear applies to attacks, not Blood spells, per game plan. Decide how to communicate this and assess item relevance; do not silently rename original types or items.

## Positive / acceptance observations
- UI substantially improved; owner especially likes the skill tree.
- Drift Road and Blackpine felt larger and less linear.
- Could not attack in town (desired).
- No visible frame drops during play, though benchmark remains separate.

## Next handling
Triage observed regressions first (Frostgate combat state, inaccessible loot selection, fresh-slot state), then UX and balance. Keep code fixes on separate worktree/branch, test exact heads, retain independent Opus review and owner merge approval. Record any later owner recollections in this same acceptance log without rewriting observations.
