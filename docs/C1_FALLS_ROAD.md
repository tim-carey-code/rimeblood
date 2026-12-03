# C1 S1: the Falls Road (slice notes)

Built 2026-12-03 by the World & Level Designer and Gameplay Engineer from [planning/C1_LAYOUTS.md](planning/C1_LAYOUTS.md)
§3 and [planning/briefs/C1_BRIEF.md](planning/briefs/C1_BRIEF.md) (Tim approved C1-1 to C1-6, 2026-12-03). Grey box:
real numbers and placeholder text (PIPELINE §1). The results doc for all of C1 comes at S6; this note says what S1
built, what it decided, and what is still to come.

## What is built

| Part | Where | Notes |
|---|---|---|
| The zone `falls_road` (outdoor, levels 11-12) | `scripts/world/zones/falls_road_layout.gd`, `data/world/zones.json`, `scenes/zones/falls_road.tscn` | Main road 565 m (the plan's ~520 m; the Descent's bends add the rest), side paths 309 m, one loop (the Cutters' Track round a bluff), five spurs (Drovers' Post, the mine adit, the Haul Camp, Windlass Head, the Undercliff). Built map: [m4e/falls_road.svg](m4e/falls_road.svg) |
| The Lowering (the break event) | `zones.json` "the_lowering", the layout's `event` (three anchor spots, each with a collider) | Break three rope anchors on the falls' lip in 60 s against waves of the Leeched; PLACEHOLDER numbers; 850 XP (a level-12 event's ~1000 less quest 8's 150, brief §4.2) |
| Packs | the layout's `elites` and paths | 200 trash: main 150, Cutters' Track 30, Haul Camp 15, Drovers' Post 5. 4 champion packs (the gate road's bend, the Cutters' Track, the Narrows, before the Undercliff). Old Windlass (working name) at the Haul Camp, `unique_falls_road_0`, Kin-Called and Iceskin (§3.4). Families: the Leeched, Frostjaw Hounds, Rime-Callers (no new family) |
| The Mill Head gate | `frostgate_mill_layout.gd` (a no-trash spur behind the fire), both layouts' `edges` | 45 m from the yard's middle, 20 m from the fire and the Barrow Door. Shut until quest 8 (`the_drag_marks`) is active or done (C1-3): the Falls Road does not load, a bar across the line holds the hero, and a DRAFT line says why (`msg_mill_head_shut`). The map draws it closed until then |
| The Mirewold edge | the layout's `edges` | Closed (`"closed": "c2"`), quest 8's last step (`near mirewold_edge`) |
| The Cutters' Yard waypoint | the layout, `waypoint_menu.gd` | Last in the menu's order, after the Barrows' third floor |
| The Undercliff (`cellar_falls_1`, level 12) | `cellar_layout.gd` | The cross prefab with a pale "ice curtain" light until a cave shape comes with A1; Frostjaw Hounds and the Leeched |
| Quest 8's places | the layout's `places` | `windlass` (Windlass Head) and the edge marker `mirewold_edge` (PR #53 reads both) |
| The Ice Mine's door | the layout's `places` (`mine_door`, to `ice_mine_1`) | The Ice Mine thread wires the door, the floors and the stair back up |
| Placeholder props | the layout's `obstacles` and `huts` | Kenney stand-ins: the drovers' tally post, two cutters' sheds, ice blocks and sledges in the yard, the windlass, a ring of sledges at the Haul Camp |
| Practice start | `tools/play.sh falls_road` | A level 11 hero after Skarrow by the mill's fire, the gate open, never saved |
| Test | `tools/tests/test_falls_road.tscn` | The layout as data, the gate shut then open, everything reachable, levels 11-12, the waypoint |
| Captures | `tools/capture/capture_falls_road.tscn` | The gate, each part of the road, the full map |

## Decisions in this slice

- **C1-4, height on the Descent: flat ground with drops (the approved fallback), not a slope.** A real slope touches
  the snow ground shader and its baked ground map, which two other threads ("Make snow ground and snowfall look real"
  and "Match night lighting to snowfall") are rewriting now. Trying it under them would collide. The Descent is two
  switchbacks on flat ground with Weeping Falls as the drop beside it. **The spike is still worth doing** once the new
  snow look has landed: it is a follow-up, not dropped.
- **The Undercliff's ~10 trash stand on the main road's last bend.** The spur is about 30 m and its champion pack
  fills it (no pack station stands within 12 m of an elite), so it carries the champions and the cellar.
- **The gorge runs along the road's left edge** (a 3 m rock lip) on the Gorge Rim, at the yard and at Windlass Head, so
  the view down is open (rule 2); the Narrows keep their rock between road and drop.

## Still to come (and who)

| Item | Waits on |
|---|---|
| The Drovers' Post and the yard's lore finds, the adit's cold lantern, a visible gate leaf while the gate is shut | the lore system's words (Tim) and A1's props |
| Old Windlass's signature drop (Weeping Hood) and its rate | S5 and Tim's rates |
| Quest 8 (opens the gate in a real save) | PR #53 (merge after this) |
| The Ice Mine | the Ice Mine thread |
| The Falls Road in the Whiteout's rotation | S4 |
| The road bot's route on through the gate | S6 |
| Real props, the falls' ice curtains, peat at the foot | A1 (art track) |
| The words: the gate's message, the zone and place names, Old Windlass, the Undercliff | Tim (all DRAFT / working names) |
