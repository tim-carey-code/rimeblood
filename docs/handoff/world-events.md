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
1. **Full suite**: 69 of 69 passed on commit "keep the start point only once the zone's own navmesh answers". The last
   commit after that (a freed foe in `Enemy._foe_ok`, and `is_instance_valid` before `is Enemy` in zone_events/crowd,
   found by the capture) has passed the compile check only: run `tools/run_tests.sh` once more.
2. **Screenshots**: taken (event_card, thaw, fight, warden, chest) in `/mnt/project-files/world-events/`, but on the
   OpenGL fallback (lavapipe Vulkan failed with VK_KHR_surface missing on this box), so the look is not the real one;
   nobody has looked at them yet. Check the box top right, the markers and the beam, retake on Vulkan if needed.
3. Mark PR 66 ready, and tell Tim how to play it (PLAYTEST.md's Ice Mine step 1).
4. After PR 58 merges, merge main in again.

## Gotchas
- All shown text is DRAFT and every number is a placeholder; the bonus size (+2 picks) is Tim's call.
- `build_zones.gd` rewrites `scenes/zones/gnawing_hall.tscn` on this machine for an unrelated reason: revert it.
- Tests that thaw must use again if the channel stops (a shove from the fight cancels it): see `_thaw` in
  `test_world_events.gd`.
- Never run two Godot test processes at once on the 4-core cloud box: timeouts.
