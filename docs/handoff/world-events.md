# Handoff: world events framework and The Sealed Cutters (2026-12-03)

Branch `claude/project-thread-suufgj` (draft PR). Plan, owner-approved: [WORLD_EVENTS_PLAN.md](../planning/WORLD_EVENTS_PLAN.md).
Built on PR 58 (the Ice Mine) with main (the Falls Road, PR 59) merged in, so the PR shows PR 58's commits until 58 merges.

## Done
- The framework in `scripts/world/zone_events.gd`: `objectives()` (the HUD box and the tests read it), `usables()`
  (start stone, sealed targets, downed allies), channels, the re-seal beam, event allies (`Enemy.guest`, off the Thrall
  cap via `Crowd.thrall_count()`), the leader, the bonus (`no_undo`, `kills:N`, `time:S`), fail reasons, the tiered chest
  (kept in the zone's memory until opened), a done event shown as left when its zone loads again (`on_zone_dressed`).
- HUD box `scripts/ui/event_tracker.gd`, world markers `scripts/world/event_markers.gd`, `{use}` prompts
  `systems/prompt.gd`, screen-space click picking `Overworld.pick_on_screen`, map icon, cutter family
  `data/enemies/cutter.tres`, numbers in `Tuning` (`event_*`) and the event rows in `data/world/zones.json`.
- The Sealed Cutters redesigned (Ice Mine floor 1); Keep the Cairn Lit (starts on entry), Free the Frozen (villagers walk
  off) and the Lowering (bonus, lines, chest) on the framework.
- Tests: new `test_world_events` (53 checks, passes), `test_town_events` and `test_ice_mine` updated, `test_event_templates`
  passes. An independent Opus review found one must-fix (a broken `tools/play.sh` merge) and nine smaller points: all fixed.

## Left
1. **Full suite**: the last full run before the review fixes failed only `test_town_events` (a flaky thaw loop, since made
   robust). Run `tools/run_tests.sh` again and fix anything that fails.
2. **Screenshots** on a virtual display: `tools/capture/capture_ice_mine.tscn -- shots=event` (its `_event` was rewritten
   for the card, a thaw, the fight with a re-seal beam, the Rime-Warden, the chest). Command in the
   `test-and-bench` skill's Captures section. Put them in `/mnt/project-files/world-events/` for Tim.
3. Mark the PR ready, assign tim-carey-code, and tell Tim how to play it (PLAYTEST.md's Ice Mine step 1).
4. After PR 58 merges, merge main in again.

## Gotchas
- All shown text is DRAFT and every number is a placeholder; the bonus size (+2 picks) is Tim's call.
- `build_zones.gd` rewrites `scenes/zones/gnawing_hall.tscn` on this machine for an unrelated reason: revert it.
- Tests that thaw must use again if the channel stops (a shove from the fight cancels it): see `_thaw` in
  `test_world_events.gd`.
- Never run two Godot test processes at once on the 4-core cloud box: timeouts.
