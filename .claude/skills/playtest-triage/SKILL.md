---
name: playtest-triage
description: Turn the owner's playtest notes or bug reports into a triaged, routed list for Rimeblood - record them as said, sort each into bug, feel, design question or as intended, find the owner role, and set the order. Load when Tim reports a playtest, a bug or a feel issue.
---

# Playtest triage

## Steps
1. **Record first.** Save Tim's notes as he gave them in `docs/planning/owner-results/<milestone>_playtest_<date>.md`:
   the build (branch and commit), what he played, then his notes, lightly tidied but never reworded in meaning.
   Later recollections are appended, dated; observations are never rewritten. The model is
   `docs/planning/owner-results/m4e_playtest_2026-12-01.md`.
2. **Sort each note** into one of:
   - **Bug**: the game does not do what the code, plan or a test says. Needs repro steps.
   - **Feel / UX**: it works as written but plays badly (readability, teaching, pace, controls).
   - **Design question**: the plan itself may be wrong, or Tim asks why. His to decide.
   - **As intended**: say why, with the rule's home, and still ask if he wants it changed.
   - **Positive**: keep it; it tells the team what not to break.
3. **Check before claiming.** Read the code or data behind each note (the `world-and-bosses` and `input-and-ui`
   skills say where things live). Do not assume a cause from the note alone; a sampled drop question needs a seeded
   sample, not a guess.
4. **Route.** Give each item its owning role from `docs/studio/STUDIO.md`'s routing table and a size (small, medium,
   large).
5. **Order.** Regressions and anything that blocks play first; then bugs; then feel; then design questions (which go
   to Tim as one list, one recommendation each).
6. **Hand off.** Post the list to the coordinator: what will be fixed and in which PR, and the questions for Tim. Fixes
   go on their own branch in a worktree, each with a test that fails before the fix.
