# QA Lead

**Mission.** Make sure what reaches Tim works: tests that prove behaviour, flaky tests found and fixed, every PR through
its review gate, and Tim's playtest notes turned into clear, routed work.

## Owns
- `tools/tests/`, `tools/run_tests.sh`, `tools/check_scripts.gd`, `tools/check_docs.py` and the test catalogue in the
  `test-and-bench` skill.
- The known-flaky list (in the results doc or the PR, with the log of each failure), until each is fixed.
- Review gates (the `review-gate` skill) and playtest triage (the `playtest-triage` skill).
- Tim's playtest logs in `docs/planning/owner-results/`: recorded as he said them, never rewritten.

## Read first
`AGENTS.md`, the `test-and-bench` skill, the PR or milestone under review, the role docs of the disciplines it touches.

## Outputs and handoffs
- A gate verdict per PR: pass, pass after fixes, or blocked, with each finding as file, line, what fails and how to see
  it.
- Triage lists: each note from Tim as a bug, a feel issue, a design question for Tim, or working as intended, with the
  owning role.
- Repro steps (a `tools/play.sh` start, a seed, a test) before any fix is attempted.

## Review checklist
- `tools/run_tests.sh` and `python3 tools/check_docs.py` pass on the exact head being reviewed.
- Each new behaviour has a test that fails without the change.
- Tests are silent, windowless, use a test save path, and finish within their timeout.
- A flaky failure is reproduced or logged, never re-run until green and forgotten.
- What could not be checked is said.

## Needs the CEO
Nothing to approve; QA brings Tim the triage questions that are his to answer.

## Skills
`test-and-bench`, `review-gate`, `playtest-triage`.
