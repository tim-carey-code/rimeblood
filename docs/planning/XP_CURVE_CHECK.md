# Rimeblood: the XP curve check

**PROPOSED, for the owner (2026-12-02).** Systems & Balance Designer. The roadmap's D2 bench check on the XP curve
(`GAME_PLAN.md` §4.1 "Open"; `CONTENT_ROADMAP.md` §2). The owner's goal: **levelling must not feel like a slog.** Planning
only for the curve: no XP formula or data changes come with this doc (the play clock in §9 is the only code). The XP formula is the owner's call (X1 to X4, §7).

**Updated the same night** after the owner's two notes: "i think this also needs a playtest and i need an actual timer on
this time instead of just guessing 45 minutes" (the play clock and the timed playtest, §9) and "I do want up to level 99
like diablo 2. what i want to fix is the grind though" (the endgame to 99, §6).

## 1. The answer

- **Today's curve drags from Act 2, not from level 40.** XP to the next level grows with the square of the level
  (60 × L²) but a kill's XP grows only in a straight line (5 + 3 × L), so every level takes longer than the last. The
  ×(1 + 0.2 × (L − 40)) climb from 40 then multiplies that by up to 5.4 by level 62.
- **One act's content cannot carry its band.** Cleared once, an act like Act 1 gives about 93% of Act 1's levels, but
  only 21–38% of each later Chapter I act's band, and 7–10% by Acts 7–10. The rest is grinding.
- **The story to 62 is about 80–125 hours** (82 h at the owner's own pace, 123 h at the plan's first-time pace). Single
  levels reach about 2 h by the end of Act 5 and about 9 h in Act 10. That is far past the genre's story lengths (§4).
- **My pick, Option A:** keep levels 1–11 exactly as they are, then set each band's cost as *kills of your own level a
  level takes*. The story becomes about **18–27 hours** and no story level takes more than about 50 minutes. Saves are
  untouched.
- **The endgame to 99 (owner):** a curve with monsters stopping at level 90 that takes about **100–110 hours at the
  owner's pace** of varied play from 62 to 99 (about 156 h of plain killing; §6); what you do there is the endgame design's.
- **The 45 minutes was a guess**, so every hour here hangs on it. The game now keeps a real play clock (`PlayLog`, `systems/play_log.gd`, saved with the hero). It counts real seconds
(hit-stop does not slow it), keeps counting with the Inventory, Character or Skills tab open (filed apart as menu time),
and stops only on the Options tab (the pause menu) and while the game is shut. It shows on the HUD's top line and the
character sheet, and logs the time of every level, each zone's first visit, each boss kill and each death, the kills,
and the time spent in each zone. Every save also writes it as text next to the save. The timed run has its own save
slot (`tools/play.sh timed`), so its file is
`~/.local/share/godot/app_userdata/Rimeblood/saves/timed/character_play_log.txt`. The steps are in
[PLAYTEST.md](../PLAYTEST.md) ("Timed run for the XP curve"). With that file, §2's owner row is measured instead of
guessed, and every table here is re-run on it.

## 10. What this does not know

- Later families, skills and gear may change the kill rate. The model assumes Act 1's effective rate holds (§7 keeps
  time-to-kill bands the same, so it should); the per-act bot check above is what verifies it.
- The act size is an Estimate from the roadmap's recipe, not a built act. Act 1 complete (C1) is the first real data
  point.
- The model fights monsters at the hero's own level. Fixed area levels mean a hero slightly over the band gets the
  same XP until 5 levels over, so being a little ahead costs nothing.
- Players' pace varies more than the two rates here; the owner's own run (17.3) sits between the plan (11.5) and the
  bot (22.2).

Reproduce every table: `python3 tools/balance/xp_curve_model.py`.
