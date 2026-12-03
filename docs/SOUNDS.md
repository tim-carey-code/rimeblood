# Sounds

Every sound in the game is a **slot**. Find the slot by what you were doing when you heard it, then tell us the
slot name. The table that drives this is `SLOTS` in `systems/sound_bank.gd` (files, volume, pitch).

**To swap a sound yourself:** put a file named after the slot in `assets/sounds/` (for example, for the Leech
Bolt cast, a file called bolt_cast.ogg or bolt_cast.wav) and start the game with `tools/play.sh` (it imports new files). That
file then wins over everything listed below; no code change. For a third-party file, add its row to
`assets/CREDITS.md` and its licence file next to it.

How a slot chooses: a file named for the slot in `assets/sounds/`, else its recorded files (one of the takes at
random each time), else its code-made stand-in (`tools/gen_sounds.py`). Each play also varies the pitch a little
(the "pitch" column), so repeats don't sound like a machine.

**Volume** is in dB on top of the file. Recorded files were measured with ffmpeg (`volumedetect`; files are not
re-encoded); volumes were set so the slots sit at a similar loudness and every combat sound peaks at least 3 dB
under the Rare drop (the tests check this). Packs: **Impact** = Kenney Impact Sounds, **RPG** = Kenney RPG Audio
(both CC0, downloaded by the owner 2026-11-28; Interface is the third pack, below; credits in [assets/CREDITS.md](../assets/CREDITS.md)).
**Code** = made by `tools/gen_sounds.py`.

## Combat

| Slot | When it plays | File(s) | Pack | Length | Volume | Pitch | Status |
|---|---|---|---|---|---|---|---|
| `bolt_cast` | Leech Bolt leaves your hand (each press, or twice a second held) | `sfx_bolt_cast.wav` | Code | 0.20 s | -4 dB | ±8% | **Still needed**: wet, short, a hiss of steam, not a whoosh |
| `bolt_hit` | A Leech Bolt hits and does not kill | `kenney_impact/impactSoft_medium_000`-`004.ogg` (5 takes) | Impact | 0.12-0.18 s | -10 dB | ±6% | Chosen by name: soft, wet slap |
| `bolt_kill` | A Leech Bolt kills | `kenney_impact/impactSoft_heavy_000`-`004.ogg` (5 takes) | Impact | 0.50-0.57 s | -5.5 dB | ±5% | Chosen by name: heavier |
| `wisp` | The red wisp lands on you after a Leech Bolt hit (Warmth bar glows) | `sfx_wisp.wav` | Code | 0.24 s | -8 dB | ±10% | **Still needed**: very soft, airy, rising; it plays on every hit |
| `basic_swing` | The basic attack swings (hit or miss) | `kenney_rpg/drawKnife1`-`3.ogg` (3 takes) | RPG | 0.40-0.48 s | +5 dB (quiet files) | ±6% | Chosen by name |
| `basic_hit` | The basic attack lands | `kenney_rpg/knifeSlice.ogg`, `knifeSlice2.ogg` | RPG | 0.57-0.60 s | -7 dB | ±6% | Chosen by name |
| `shards_cast` | Clot Shards thrown | `sfx_shards_cast.wav` | Code | 0.18 s | -5 dB | ±8% | **Still needed**: ice cracking and flung, bright, short |
| `shards_hit` | A shard hits (at most one sound per 0.04 s) | `kenney_impact/impactGlass_light_000`-`004.ogg` (5 takes) | Impact | 0.21 s | -7 dB | ±10% | Chosen by name: brittle (impactPlate_light is the other candidate, 0.5-0.66 s, longer) |
| `raise_thrall` | Raise Thrall wakes a corpse | `sfx_raise_thrall.wav` | Code | 0.60 s | -4 dB | ±5% | **Still needed**: a low groan, frozen joints cracking |
| `red_mist` | Red Mist (the dash) | `sfx_red_mist.wav` | Code | 0.32 s | -4 dB | ±6% | **Still needed**: a swelling rush of steam |
| `dodge` | The dodge roll | `kenney_rpg/cloth1`-`4.ogg` (4 takes) | RPG | 0.38-0.66 s | -3 dB | ±6% | Chosen by name; takes differ in loudness (cloth4 is quiet) |
| `enemy_death` | Any enemy dies (with `bolt_kill` on top when a bolt killed it) | `kenney_rpg/dropLeather.ogg` | RPG | 0.42 s (0.49 s pitched down) | -8 dB | x0.85, ±6% | Chosen by name: a body dropping |
| `hero_hit` | An enemy's blow lands on you (not dodged, not blocked) | `kenney_impact/impactPunch_heavy_000`-`004.ogg` (5 takes) | Impact | 0.46-0.65 s | -6 dB | ±5% | Chosen by name |
| `footstep` | Each foot plant of the run clip (M3) | `kenney_impact/footstep_snow_000`-`004.ogg` (5 takes) | Impact | 0.37 s | -11 dB | ±8% | Chosen by name |
| `open_vein` | Open Vein's beam holds (a pulse about twice a second; M2) | `sfx_open_vein.wav` | Code | 0.34 s | -5 dB | ±7% | **Still needed**: a wet, throbbing pull, not a zap |
| `heartburst` | Heartburst (the 6 m blast round you; M4b) | `kenney_impact/impactSoft_heavy_000`, `002.ogg` | Impact | 0.50-0.57 s | -6 dB | x0.7, ±5% | **Still needed**: a deep wet thump with a hiss of steam |
| `clot_shell` | Clot Shell forms round you (M4b) | `sfx_shards_cast.wav` (shared stand-in) | Code | 0.18 s | -4 dB | x0.75, ±5% | **Still needed**: ice setting, a low creak |
| `spine_wall` | Spine Wall rises (M4b) | `kenney_impact/impactGlass_light_001`, `003.ogg` | Impact | 0.21 s | -6 dB | x0.6, ±6% | **Still needed**: spikes of red ice cracking up out of the ground |
| `red_thaw` | Red Thaw bursts a corpse (M4b) | `kenney_impact/impactSoft_heavy_001`, `003.ogg` | Impact | 0.50-0.57 s | -6 dB | x0.85, ±6% | **Still needed**: a wet burst |
| `raise_wailer` | Raise Wailer wakes a corpse (M4b) | `sfx_raise_thrall.wav` (shared stand-in) | Code | 0.60 s | -4 dB | x1.25, ±5% | **Still needed**: a thin keening wail |
| `red_slush` | Red Slush pools on the ground | `kenney_impact/impactSoft_heavy_000`, `002.ogg` | Impact | 0.50-0.57 s | -7 dB | x0.55, ±6% | **Still needed**: a thick wet splash that sets into slush |
| `gorge` | Gorge sends the Thralls to eat | `kenney_impact/impactSoft_heavy_001`, `003.ogg` | Impact | 0.50-0.57 s | -8 dB | x1.2, ±8% | **Still needed**: wet tearing and chewing |
| `hound_bite` | The Sledge-Hound's bite lands (M4b) | `kenney_impact/impactPunch_heavy_000`, `002.ogg` | Impact | 0.46-0.65 s | -6 dB | x0.7, ±5% | **Still needed**: jaws snapping, heavy |
| `hound_lash` | The Chain Lash sweeps (M4b) | `kenney_rpg/metalLatch.ogg` | RPG | 0.3 s | -7 dB | x0.6, ±5% | **Still needed**: a chain whipping through air |
| `hound_drag` | The Sledge Drag charge (M4b) | `kenney_rpg/dropLeather.ogg` | RPG | 0.42 s | -8 dB | x0.55, ±5% | **Still needed**: iron runners grinding on ice |
| `hound_snap` | The harness snaps at half life (M4b) | `kenney_rpg/metalPot1`, `2.ogg` | RPG | 0.3-0.5 s | -8 dB | x0.7 | **Still needed**: iron and leather tearing |
| `hound_howl` | Howl of the Pack, the tell before 4 hounds come (M4b) | `sfx_amb_wind.wav` (shared stand-in) | Code | loop file, played once | 0 dB | x1.6 | **Still needed**: a long cold howl |
| `hound_pounce` | The Pounce lands (M4b) | `kenney_impact/impactPunch_heavy_001`, `003.ogg` | Impact | 0.46-0.65 s | -6 dB | x0.6, ±5% | **Still needed**: a heavy landing on snow |
| `skarrow_swipe` | Skarrow's Swipe lands (M4c) | `kenney_impact/impactPunch_heavy_000`, `002.ogg` | Impact | 0.46-0.65 s | -6 dB | x0.55, ±5% | **Still needed**: a huge clawed arm through air |
| `skarrow_slam` | Skarrow's slams land: the Two-Fist Slam, each of the Triple Slam, the Grab's throw (M4c) | `kenney_impact/impactPunch_heavy_001`, `003.ogg` | Impact | 0.46-0.65 s | -6 dB | x0.45, ±5% | **Still needed**: fists cracking a frozen floor |
| `skarrow_ice` | The Ice Hurl, the Split Hurl and the Ceiling Fall shatter (M4c) | `kenney_rpg/metalPot1`, `2.ogg` | RPG | 0.3-0.5 s | -8 dB | x1.3, ±8% | **Still needed**: ice shattering |
| `skarrow_roar` | The Belly Roar and the Hollow Call (M4c) | `sfx_amb_wind.wav` (shared stand-in) | Code | loop file, played once | 0 dB | x0.9 | **Still needed**: a starved giant's bellow |
| `skarrow_feast` | Skarrow feasts on a corpse (M4c) | `kenney_rpg/dropLeather.ogg` | RPG | 0.42 s | -8 dB | x0.7, ±10% | **Still needed**: wet chewing |
| `skarrow_grab` | The Grab's hands close on the hero (M4c) | `kenney_rpg/clothBelt.ogg` | RPG | 0.3 s | -6 dB | x0.6, ±4% | **Still needed**: a grip, a crunch |
| `corpse_burn` | A corpse by a fire bowl catches fire (M4c) | `sfx_amb_wind.wav` (shared stand-in) | Code | loop file, played once | 0 dB | x2.2 | **Still needed**: a fire flaring up |
| `boss_tell` | A boss move's tell begins (the decal appears; §7 rule 2: every tell has a sound) | `kenney_rpg/clothBelt.ogg` | RPG | 0.4 s | -6 dB | x0.5, ±4% | **Still needed**: a short low growl |
| `fire_relit` | The Frostgate Mill's great fire is relit (M4b) | `sfx_amb_fire.wav` (shared stand-in) | Code | loop file, played once | 0 dB | x1.2 | **Still needed**: a roar of catching flame |

## Inventory and menus

Not behind F9 (they are not part of the feel pass). **Interface** = Kenney Interface Sounds (CC0, downloaded by
the owner 2026-11-28).

| Slot | When it plays | File(s) | Pack | Length | Volume |
|---|---|---|---|---|---|
| `ui_gold` | Gold picked up (walked over), selling or buying at Brannoc | `kenney_rpg/handleCoins.ogg`, `handleCoins2.ogg` | RPG | 0.34-0.85 s | -7 dB, ±5% |
| `ui_pickup` | An item picked up from the ground (A or a click) or in the grid; a potion walked over | `kenney_rpg/handleSmallLeather.ogg`, `handleSmallLeather2.ogg` | RPG | 0.31-0.34 s | +4 dB (quiet files), ±6% |
| `ui_place` | An item put down in the grid (or swapped, stashed, moved to the pot, dropped) | `kenney_rpg/dropLeather.ogg` | RPG | 0.42 s | -10 dB, ±6% |
| `ui_equip` | Wearing or taking off an item | `kenney_rpg/clothBelt.ogg`, `clothBelt2.ogg` | RPG | 0.72-0.75 s | -2 dB, ±5% |
| `ui_socket` | A Cinder or gem goes into a socket (and when a Forging forms) | `kenney_rpg/metalLatch.ogg` | RPG | 0.26 s | -8 dB, ±5% |
| `ui_stoke` | The Hearth-Pot makes something | `kenney_rpg/metalPot1`-`3.ogg` (3 takes) | RPG | 0.91-1.46 s | -14 dB, ±4% |
| `ui_chest_open` | The start chest or the stash opens | `kenney_rpg/doorOpen_1.ogg`, `doorOpen_2.ogg` | RPG | 0.92-1.41 s | -8 dB, ±4% |
| `ui_chest_close` | The menu closes while the stash was open | `kenney_rpg/doorClose_1`-`4.ogg` (4 takes) | RPG | 0.60-0.71 s | -12 dB, ±4% |
| `ui_open` | The menu opens (Start, Esc, I, C, K, Brannoc, the stash) | `kenney_interface/open_001`-`004.ogg` | Interface | 0.15-0.32 s | -12 dB |
| `ui_close` | The menu closes | `kenney_interface/close_001`-`004.ogg` | Interface | 0.15-0.32 s | -12 dB |
| `ui_tab` | LB / RB to another tab, LT / RT to another side panel | `kenney_interface/switch_002.ogg`, `switch_004.ogg`, `switch_005.ogg` | Interface | 0.50-0.61 s | -6 dB |
| `ui_select` | A stat or skill point placed; a skill-slot button pressed; a skill put on a slot | `kenney_interface/select_001.ogg`, `select_002.ogg`, `select_007.ogg`, `select_008.ogg` | Interface | 0.04-0.05 s | -12 dB |
| `portal_open` | A town portal opens (the 2 s hold finished) | `sfx_amb_wind.wav` pitched up | Code | (stand-in) | -6 dB, pitch 1.8 · **Still needed** (owner 2026-11-30) |
| `portal_travel` | Going through a town portal, either way | `sfx_amb_wind.wav` pitched up | Code | (stand-in) | -6 dB, pitch 1.4 · **Still needed** |
| `portal_close` | Back through the town's portal: both portals close | `sfx_amb_wind.wav` | Code | (stand-in) | -8 dB, pitch 1.1 · **Still needed** |
| `ui_error` | Refused: no room, not enough gold, level too low, wrong slot, no socket, nothing to stoke, a skill swap in combat | `kenney_interface/error_004.ogg`, `error_008.ogg` | Interface | 0.10-0.14 s | -9 dB |

## Loot drops (M1b; unchanged, you can tell a Rare by ear)

| Slot | When it plays | File | Pack | Length | Volume |
|---|---|---|---|---|---|
| `drop_plain` | A Plain item drops | `drop_plain.wav` | Code | 0.22 s | 0 dB |
| `drop_socketed` | A socketed or Fine white drops | `drop_socketed.wav` | Code | 0.25 s | 0 dB |
| `drop_magic` | A Magic item drops | `drop_magic.wav` | Code | 0.56 s | 0 dB |
| `drop_rare` | A Rare drops | `drop_rare.wav` | Code | 1.17 s | 0 dB |
| `drop_unique` | A Unique (or Set) drops | `drop_unique.wav` | Code | 2.00 s | 0 dB |
| `drop_cinder` | A Cinder drops | `drop_cinder.wav` | Code | 0.80 s | 0 dB |
| `drop_gem` | A gem or Tinder drops | `drop_gem.wav` | Code | 0.40 s | 0 dB |
| `drop_gold` | Gold drops | `drop_gold.wav` | Code | 0.34 s | 0 dB |
| `drop_potion` | A potion drops | `drop_potion.wav` | Code | 0.22 s | 0 dB |
| `drop_frozen` | A Frozen item drops (none drop in M1b) | `drop_frozen.wav` | Code | 0.60 s | 0 dB |

The F9 key (or Options) turns every combat sound off together with the rest of the feel pass; drop sounds stay.

## Ambience (M2, the look-test square only)

Two loops start when the square loads; the Whiteout (F10) raises the wind by 5 dB.

| Slot | When it plays | File(s) | Pack | Length | Volume | Status |
|---|---|---|---|---|---|---|
| `amb_fire` | Always in the square, from the fire (loops; louder near it) | `sfx_amb_fire.wav` | Code | 4.0 s loop | -2 dB | **Still needed**: a real crackling fire loop (CC0) |
| `amb_wind` | Always in the square (loops; +5 dB in the Whiteout) | `sfx_amb_wind.wav` | Code | 6.0 s loop | -4 dB | **Still needed**: a cold wind loop with gusts; a Whiteout roar later |

## Voices (M4f, the talk panel)

People speak (story bible §11): every line of dialogue can have a recorded voice, played by the talk panel
(`scripts/ui/talk_panel.gd`) when its page shows. Files go in `assets/voice/`, one per line, named by the line's id:
`<line id>.ogg` (`brannoc_qp_1.ogg`; a class line `<id>@<class>.ogg`). A line with no file is silent, so lines ship before
voices. The ids and words are `strings/talk_en.json`; the conversations `data/quests/talk.json`. Nothing is recorded yet;
who voices whom is Tim's call (he may record some himself). Short Ogg Vorbis, mono, normalised like the slots above.
