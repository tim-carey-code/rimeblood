# World events plan: the framework and The Sealed Cutters

Owner-approved 2026-12-03 ("Approve as recommended"). Written after Tim's playtest of The Sealed Cutters (PR 58): "clicking
the ice was buggy, that needs a lot of work and planning ... Once they are unfrozen they should fight with you, for an
example see diablo 4's events". The full plan with its sources: https://claude.ai/artifact/ATcKaD341WBqEVPgd3BzYL.
Every number below is a placeholder until Tim plays it; all shown text is DRAFT.

## Tim's calls (2026-12-03)
- A sealed cutter is freed by a **channel on the ice** (not by breaking it with attacks).
- Freed cutters **walk off up the tunnel** after the event (they do not follow the hero for the rest of the floor).
- The bonus adds **+2 picks** to the chest (placeholder; the bonus size is Tim's call).

## What was wrong
No tracker (progress was a 1.5 s message); the ice could not be clicked (a click hit the ground behind the ice, or an
enemy near that point, and the middle cutter stood 1.5 m from the start marker, so a click on it started the event);
thawing was invisible and reset on any step; re-sealing had no warning you could act on; freed cutters did nothing;
prompts named fixed buttons ("A, F or click it"); a fail did not say why.

## The framework (every event)
Code: `scripts/world/zone_events.gd` (rules), `scripts/ui/event_tracker.gd` (HUD), `scripts/world/event_markers.gd`
(world markers), `systems/prompt.gd` (button prompts), event allies in `scripts/enemies/enemy.gd` and
`systems/crowd/crowd.gd`, the click in `Overworld.pick_on_screen`. A template only says what its objectives are now
(`ZoneEvents.objectives()`); the HUD and the tests read those lines.

1. **Finding and starting.** The map shows an ember ring (dim when done, pulsing while it runs). Within 22 m of the start
   the tracker shows a card: the name, one line of what it is, how to begin. A row's `start` is `"use"` (the start stone,
   a lantern on a crate, 4.5 m or more from every target: rescue and break) or `"enter"` (walk into the circle: defend,
   hunt; after a fail only once the hero has been out of the circle).
2. **The tracker**, in the quest tracker's place (top right; the quest tracker steps aside while it shows): the name, the
   main objective with its count, one bar, a timer where the event has one, the bonus (ticked or crossed out once
   decided), a red warning when something needs the hero now; it pulses when a line changes. For 6 s after the end it
   shows complete, complete with the bonus, or failed with the reason.
3. **Banners** (top centre, 3.5 s): the name and goal at the start; complete, complete: bonus, or failed and why.
4. **Prompts follow the device.** Shown text carries `{action}` tokens; `{use}` is the world's use button (A on a pad,
   "LMB / F" on keyboard and mouse), filled from the live InputMap, so rebinds and the PlayStation glyphs show at once.
   Every world hint now uses it.
5. **Markers in the world**: an ember ring on the ground for the area; over each target a diamond, a word and a bar.
   Pale blue waiting, ember in progress, green done or an ally, flashing red under threat, grey-red an ally down.
6. **Using things.** Event objects are things to use like doors and chests. A click picks them where they show on screen
   (within 56 px at 1080p, scaled with the window), before items, enemies and the ground. Using a target starts a
   **channel**: moving more than 0.45 m, dodging or casting stops it; the progress then drains 20% a second instead of
   resetting. Hits do not stop it.
7. **Event allies.** A freed person can fight (`freed: "fight"`), walk off (`"flee"`) or stay (`"stay"`). Fighters are
   crowd bodies on the hero's team with their own count (`Crowd.thrall_count()` leaves them out), leashed to the event's
   circle; at 0 life they are downed (they sit) and the hero helps them up with a 2 s channel (half their life). At the
   end they cheer and walk off.
8. **Failing**, with the reason: the hero dies; leaves the circle for 6 s (the tracker counts down); a timer runs out; or
   every ally is down at once. A failed event can start again; a rescue's figures go back into the ice and its leader
   goes.
9. **Rewards.** A row with `reward_chest` leaves a chest at the start stone (a lid, iron bands; gold bands and a glow with
   the bonus). The bonus (`no_undo`, `kills:N`, `time:S`) adds `bonus_picks`. XP at once, as before.

## The Sealed Cutters (Ice Mine floor 1, rescue)
Use the start stone. Three Rime-Callers and six Leeched wake. Thaw each cutter with a 3 s channel: it stands with a
pick and fights beside you. Every 10 s a Rime-Caller casts a re-seal at a freed cutter (or at ice being thawed): a blue
beam for 2.5 s, the cutter's marker flashes red, the tracker warns; hit the caster to break it. If it lands the cutter
is sealed again and the bonus ("let no cutter be re-sealed") is lost. At the second cutter four more Leeched come. When
all three are free the Rime-Warden (a champion Rime-Caller, working name) steps out; the event ends when it dies, with
a chest of 3 cellar picks (+2 with the bonus) and 300 XP. It fails if the hero dies, leaves the room for 6 s, or all
three cutters are down at once. Row: `the_sealed_cutters` in `data/world/zones.json`; the start stone's spot is the
layout's `event.start` (`scripts/world/zones/ice_mine_layout.gd`).

Cutter model for now: the Kenney townsfolk (`data/enemies/cutter.tres`), tinted, with a grey-box pick on its right arm.
A Meshy cutter needs Tim's go-ahead.

## The other events
| Event | Starts | Bonus (placeholder) | Notes |
|---|---|---|---|
| Keep the Cairn Lit (defend, Drift Road) | walk into the circle | kill 20 Leeched before it ends | bar = time held |
| Free the Frozen (rescue, Blackpine Wood) | the start stone | let no villager be re-sealed | villagers flee once free (they are not fighters), so a re-seal goes at ice being thawed |
| The Lowering (break, Falls Road, PR 59) | the start stone | let no rope be re-staked (`no_undo`, text `event_bonus_no_restake`) | its row gains the bonus, intro and objective texts and `reward_chest` on its branch |
| Hunt (template, test only) | walk into its first spot's circle | none yet | bar = how far it has walked |

## Tests
`test_world_events` (The Sealed Cutters end to end, the prompts, the click), `test_town_events` (the cairn and Free the
Frozen on the framework), `test_event_templates`, `test_ice_mine` (the start stone's placement).
