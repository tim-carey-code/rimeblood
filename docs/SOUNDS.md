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
(both CC0, downloaded by the owner 2026-11-28; credits in [assets/CREDITS.md](../assets/CREDITS.md)).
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
| `footstep` | Every 1.6 m you walk | `kenney_impact/footstep_snow_000`-`004.ogg` (5 takes) | Impact | 0.37 s | -11 dB | ±8% | Chosen by name |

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
