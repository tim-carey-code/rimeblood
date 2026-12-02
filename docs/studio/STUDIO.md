# The Rimeblood studio

Rimeblood is made by one person with AI help. This doc sets that up like a small studio: who decides, who does the
work, and who checks it before the owner sees it. Roles are hats, not headcount: an agent wears one for a task and
takes it off. A small task needs no role at all.

The source of truth is plain markdown in this folder, so it works in any harness: `AGENTS.md` for the rules, this file
for the org, `docs/studio/roles/` for each role. Claude Code's wrappers in `.claude/agents/` only point here.

## Org chart

```
Tim (CEO, owner): final say on design, story, art, numbers, plans and every merge
 └─ Coordinator: routes work, starts threads and role agents, reports back to Tim
     ├─ Design:      Game Director · Narrative Lead · World & Level Designer · Systems & Balance Designer
     ├─ Art:         Art Director · Technical Artist
     ├─ Engineering: Gameplay Engineer · Engine & Performance Engineer
     └─ Production:  QA Lead · Producer
```

| Role | Doc | In one line |
|---|---|---|
| Game Director / Lead Designer | [game-director.md](roles/game-director.md) | Keeps the game one game: the plan, the pillars, the feel. |
| Narrative Lead | [narrative-lead.md](roles/narrative-lead.md) | Story, lore, quests and names; drafts that Tim finishes. |
| World & Level Designer | [world-designer.md](roles/world-designer.md) | Zones, layouts, encounters, towns and boss arenas. |
| Systems & Balance Designer | [systems-designer.md](roles/systems-designer.md) | Loot, items, skills, enemy numbers and the formulas. |
| Art Director | [art-director.md](roles/art-director.md) | The look and sound: style, concept sheets, AI art policy. |
| Technical Artist | [technical-artist.md](roles/technical-artist.md) | The Blender, Meshy, VAT and sound pipelines. |
| Gameplay Engineer | [gameplay-engineer.md](roles/gameplay-engineer.md) | The hero, combat, enemies, bosses, input and screens in code. |
| Engine & Performance Engineer | [engine-engineer.md](roles/engine-engineer.md) | Crowds, navmesh, bakes, saves and the bench gates. |
| QA Lead | [qa-lead.md](roles/qa-lead.md) | Tests, flaky tests, review gates and playtest triage. |
| Producer | [producer.md](roles/producer.md) | Milestones, roadmap, briefs, results docs and the owner's decision log. |

Ten roles is the size Tim chose (owner, 2026-12-02: "not too much, not too little").

Merged on purpose: sound direction sits with the Art Director and the sound pipeline with the Technical Artist (no
audio role yet); UI and input code sit with the Gameplay Engineer, with UX judged by the Game Director; saves sit with
the Engine & Performance Engineer. Split a role out only when its work keeps colliding with the rest of the hat.

## The coordinator

The coordinator is the session Tim talks to: the project chat in Claude's projects, or the main session in any other
harness. It:
- turns Tim's ask into tasks, picks the lead role and the reviewers from the routing table below, and starts them;
- keeps each task to one role where it can (one role agent is cheaper than three);
- brings back what needs Tim: decisions, art, lore words, merges. It never answers those for him.

### Routing

| The ask | Lead | Reviews | Skills to load |
|---|---|---|---|
| New feature or mechanic | Game Director (spec) then Gameplay Engineer | Systems, QA | `world-and-bosses`, `input-and-ui` |
| Numbers, loot, drop rates, skills | Systems & Balance Designer | Game Director, QA | `world-and-bosses` |
| A zone, a cellar, an encounter | World & Level Designer | Engine (bench), QA | `world-and-bosses`, `test-and-bench` |
| A boss | Game Director (moves) then World (arena) and Gameplay (code) | Systems, Art, QA | `world-and-bosses` |
| Lore, quests, names, item text | Narrative Lead | Game Director; Tim writes the final words | none |
| Concept, look, an AI art batch | Art Director | Tim | `art-and-audio` |
| A model, rig, bake or sound into the game | Technical Artist | Art Director, Engine | `art-and-audio` |
| A screen or a control | Gameplay Engineer | Game Director (UX), QA | `input-and-ui` |
| Performance, crowds, saves, build tools | Engine & Performance Engineer | QA | `test-and-bench` |
| A bug report or Tim's playtest notes | QA Lead (triage), then the owning role | QA | `playtest-triage` |
| A milestone plan, a roadmap, a results doc | Producer | Game Director, QA | `results-doc` |
| Before any PR goes to Tim | the PR's lead | QA plus the disciplines below | `review-gate` |

## Role agents or skills

- A **role** is a point of view with a scope: what it owns, what it reads first, what it checks, and what it must take
  to Tim. Use a role agent when the task needs that judgment, or a second opinion that is not anchored on the author's
  (every review gate wants that).
- A **skill** is a procedure or a body of reference that any role can follow: the test catalogue, the art pipeline,
  how to run a review gate, how to write a results doc. Load a skill when the task needs those steps, whoever does it.
- A role doc names the skills it loads; a skill never assumes a role. Repeatable steps go in a skill, not in a role doc.

Procedures: [review-gate](../../.claude/skills/review-gate/SKILL.md),
[results-doc](../../.claude/skills/results-doc/SKILL.md),
[playtest-triage](../../.claude/skills/playtest-triage/SKILL.md). Reference: `test-and-bench`, `art-and-audio`,
`world-and-bosses`, `input-and-ui` (all in `.claude/skills/`).

## Approval rules (Tim)

These are the rules already in use, written in one place.
- **Owner decisions go in `docs/planning/OWNER_BRIEF.md`**, dated, in Tim's words where he gave them. They override
  every other doc. The Producer writes them down; nobody else edits a recorded decision.
- **Tim approves:** design and plan changes (`docs/GAME_PLAN.md`, the roadmaps, a milestone's scope); story, lore and
  every shown name (agents draft, Tim writes the final lore words); art (concept sheets, every model or icon set before
  it ships, every animation clip by eye); number changes to the plan's formulas, drop rates and boss numbers; any
  spending, paid tool or new asset source or licence.
- **Agents decide alone** (owner, 2026-12-02: "it will keep small tweaks fast and anything that shapes the game stays
  with me"): placeholder numbers in `Tuning` marked as placeholders, code structure, tests, tools, and
  fixes that restore what a doc already says. Say so in the PR.
- **Nothing merges without Tim.** Agents open draft PRs; Tim merges to `main`. Each PR gets an independent review
  (a role agent or a fresh session that did not write it) before Tim sees it.
- **Asking.** One question at a time, with a recommendation; keep working on the recommended option while waiting,
  unless the step cannot be undone. Open questions live in the plan's owner questions or the results doc, not in chat.

## Review gates

Every PR passes the `review-gate` skill before it goes to Tim. A milestone passes all the gates of its disciplines
before its results doc is final. A gate is a role's review checklist (in its role doc) run by an agent that did not
write the work, plus the checks below.

| Discipline | Gate | Blocking checks |
|---|---|---|
| All | QA Lead | `tools/run_tests.sh` passes (or each failure named as known-flaky with its log), `python3 tools/check_docs.py` passes, AGENTS.md rules hold |
| Design | Game Director | The work matches `docs/GAME_PLAN.md` and OWNER_BRIEF; any departure is listed for Tim |
| Numbers | Systems & Balance Designer | Numbers live in their one home; `Rules` changes have unit tests; the drop statistics test passes |
| World | World & Level Designer | `test_solids`, `test_corners`, the navmesh tests and the road bot pass; layouts stay pure |
| Narrative | Narrative Lead | Every shown name is in `strings/`, original, and matches the names in AGENTS.md; lore waits for Tim's words |
| Art | Art Director | CREDITS and AI_ASSETS rows, licence files, Tim's art sign-off for anything he has not seen |
| Pipeline | Technical Artist | The art build is reproducible; nothing in the game or tests needs Blender |
| Performance | Engine & Performance Engineer | The agent bench checks (`--quick`) pass; Tim's bench is asked for when a milestone or roadmap requires it |
| Milestone | Producer | Results doc written (`results-doc` skill), PLAYTEST steps added, open decisions listed |

Per milestone, the gates that must pass:
- **A content milestone** (zones, bosses, items, quests): Design, World, Numbers, Narrative, Art, Performance, QA,
  Milestone.
- **A systems milestone** (loot, skills, saves): Design, Numbers, QA, Milestone; Performance when the crowd, a save or
  the frame changes.
- **An art milestone** (look tests, kits, rebuilds): Art, Pipeline, Performance, QA, Milestone.
- **A tech or tools PR**: QA, plus Performance when it touches the frame.

## Planned studio docs

The content roadmap (CONTENT_ROADMAP.md, being drafted in `docs/planning/`) proposes the design docs a studio keeps:
the design pillars, a story bible, a content pipeline, and how each new tier comes with new content. They are written
there, not here. When they land, the roles that own them (Game Director: pillars; Narrative Lead: story bible;
Producer: content pipeline) add them to their "read first" lists.
