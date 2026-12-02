---
name: results-doc
description: Write or update a Rimeblood milestone results doc (docs/M*_RESULTS.md) and its PLAYTEST steps at the end of a milestone or slice. Load when a milestone or slice is finished or its results doc needs updating.
---

# Writing a results doc

A results doc is the milestone's record for Tim: what was built, how it was checked, what he must play, run or decide.
The latest ones are the model: `docs/M4E_RESULTS.md`, `docs/M4D_RESULTS.md`, `docs/M4C_RESULTS.md`.

## Steps
1. **Gather.** The brief or roadmap the milestone came from (`docs/planning/briefs/`, `docs/planning/roadmap/`), the
   merged and open PRs (`gh api 'repos/tim-carey-code/rimeblood/pulls?state=all&per_page=100'`), `git log` for the
   commits, the review gate verdicts, and any owner bench or playtest in `docs/planning/owner-results/`.
2. **Write** `docs/M<n>_RESULTS.md` with these sections, in order:
   - Title `# M<n> results: <what it is>`, then a short status paragraph: passed or not, on whose check, when.
   - `## What was built`: one `###` per slice with its PR and commits, each with what a player sees and the rule
     behind it.
   - `## Tests` or `## Checks run`: each test or check and its result on the final head; known-flaky tests with their
     logs.
   - `## The owner's bench` when there is one: his numbers against the baseline.
   - `## Not done`: what was cut or deferred, and why.
   - `## Deviations and open decisions`: departures from the plan and every question for Tim, each with a
     recommendation.
3. **PLAYTEST.** Add a section at the top of `docs/PLAYTEST.md` (newest first): the build, how long it takes, the
   `tools/play.sh` start, and what to look for. Ask questions Tim can answer from play.
4. **AGENTS.md.** Add the milestone to the "Milestones so far" line only, and move any new rule that breaks silently
   into AGENTS.md's rules (anything else goes in a skill).
5. **Check.** `python3 tools/check_docs.py` passes (every backticked path outside `docs/planning/` must exist).

## Style
Plain words, full sentences, numbers with units. Say what was not checked. Never write that Tim approved or played
something unless it is recorded (OWNER_BRIEF, owner-results, his comment).
