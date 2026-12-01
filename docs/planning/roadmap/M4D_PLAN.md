# M4d — Whiteout, Frozen loot, and first-playable sign-off

Status: proposed implementation brief. No merge or implementation approved here.
Sources: GAME_PLAN.md §§6, 8–11; M1B, M4A and M4C results; M4c checkout at 330d15f.

## 1. Wire Frozen loot and Tinder
Reuse Loot.make_frozen, Loot.thaw, the existing Tinder stock/material storage and the ground filter hooks. The live Frozen chance is currently zero. Use the proposed 4% normal / 8% Whiteout / 10% boss rates per eligible equipment roll, excluding vendors, gambling, Hearth-Pot output and the guaranteed boss Rare. Thaw in the Hearth-Pot with controller and mouse: consume exactly one Tinder and one block only on success. Preserve the stored type, item level bonus (+3), magic find and source modifier across saves; the roll uses that snapshot, not the hero's current gear. Validate that Frozen gear cannot be equipped/socketed, can be stashed, and has a distinguishable beam and cue. Test seed determinism, eligibility, full output space, insufficient Tinder, and save/reload. Verify an existing Forging end to end with a thawed socketable base; do not rewrite Forgings.

## 2. Make Blackpine's Whiteout playable
Blackpine only, 20 minutes on / 10 off in play time, not wall time. Show state and time remaining on the map; document the first-cycle behavior and persist phase without advancing offline or while paused. Use the proposed level scaling (hero +2 with area floor and tier cap +2), +30% density, +25% XP, ×1.5 Cinders, 8% Frozen and an elite every two minutes. Hook into existing fog/readability work: 40% less sight, enemy outlines within 12 m, readable tells and loot. Avoid respawning baseline packs or deleting engaged enemies on phase change; verify no elite/reward duplication after zone transitions or reload. Provide a test-only clock or preset so QA need not wait a full cycle. Full rotation and Ice Cores stay in M5.

## 3. Validate the whole run
New hero, Saltwick to Skarrow in 60–75 minutes, reach Skarrow around level 10. On pad: use full map and stash, farm Blackpine in both phases, thaw with Tinder, finish a Forging, see both bosses' moves, exercise the three corpse denials, and confirm Skarrow falls cleanly. Log time, level, gear, retries and Skarrow kill time. Leave global damage alone unless the full run shows a pacing problem. Reuse the shipped filter presets; custom editor is first to cut. No new class, region, or art pass.

## Dependencies and verification
- Base implementation on the approved M4c result; the Skarrow fix at 330d15f is local and unmerged. Don't base off the older local main by accident.
- Keep perf separate for its 1080p RTX 2070 A/B; rerun the bridge and Blackpine on the combined candidate, including active Whiteout. M4 sign-off requires p95 below 16.6 ms and no frame above 33 ms, not just a headless pass.
- Run the full Godot suite with Dummy audio; exercise both boss fight/faint tests, the zone edge, save migrations and the level 1–12 bench. Use test saves only. Work in short checkpoints and keep each commit local until separately approved.
