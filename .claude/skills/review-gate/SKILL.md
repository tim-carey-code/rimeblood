---
name: review-gate
description: Run Rimeblood's review gate on a PR or a milestone before it goes to the owner - pick the disciplines, run the checks and each role's checklist, and write the verdict. Load before reviewing any PR or signing off a milestone.
---

# Running a review gate

The gates and which disciplines a PR or milestone needs are in `docs/studio/STUDIO.md` ("Review gates"). Each
discipline's checklist is in its role doc in `docs/studio/roles/`.

## Rules
- The reviewer did not write the work: a fresh role agent or session, given the branch and the diff, not the author's
  summary or conclusions.
- Review the exact head: note the commit you reviewed. A push after the review voids the verdict for what changed.
- Read-only: a reviewer reports, it does not fix (unless asked to apply the fixes afterwards, as a separate step).
  "Reports" means the verdict is posted to the PR: returning it only to chat is a review half-done.

## Steps
1. **Scope.** `git fetch origin <branch>`, then `git diff --stat main...FETCH_HEAD` and the PR body. List the
   disciplines it touches (code paths in each role doc's "Owns") and so the gates it needs.
2. **Blocking checks (QA).** In a worktree under `~/Projects/rimeblood-wt/` at that head:
   `godot --headless --audio-driver Dummy --path . --import`, then `tools/run_tests.sh` and
   `python3 tools/check_docs.py`. A failure on a test named as flaky in the PR still counts until its log is attached.
   Add the gate's own checks (bench `--quick`, art build) where STUDIO.md asks.
3. **Checklists.** For each discipline, read its role doc and walk its review checklist against the diff. Read the
   changed code, not only the PR text. For design and number changes, check `docs/GAME_PLAN.md` and
   `docs/planning/OWNER_BRIEF.md`.
4. **Owner items.** List everything in the diff that needs Tim under "Approval rules" in STUDIO.md and whether he
   has given it (quote where: OWNER_BRIEF, a PR comment, the thread).
5. **Verdict.** One of: pass; pass after fixes; blocked. Post it to the PR as a comment — that comment **is** the
   review's deliverable, done automatically, never left for Tim to ask for (a milestone's verdict goes in a review doc
   in `docs/planning/reviews/`, like `docs/planning/reviews/REVIEW_M0.md`). A delegated reviewer hands the verdict back;
   the coordinator posts it to the PR verbatim as the reviewer's comment, in this shape:

```
## Review gate: <PR or milestone> at <short sha>
Verdict: <pass | pass after fixes | blocked>
Gates: QA <pass/fail>, Design <...>, ...
### Blockers / Major / Minor
- <file:line>: what is wrong, how to see it, the fix if obvious
### Needs Tim
- <decision or sign-off>, with a recommendation
### Not checked
- <what and why>
```

Keep findings to what is wrong or risky; "checked and fine" is one line per area at most.
