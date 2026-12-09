#!/usr/bin/env python3
"""Docs check for Rimeblood: the docs still point at things that exist.

    python3 tools/check_docs.py      # exit 1 if anything is wrong

Failures:
  1. A relative markdown link in a tracked .md file points at a missing file.
  2. A repo path in backticks (e.g. `tools/run_tests.sh`, `res://scenes/main/arena.tscn`) in a doc outside
     docs/planning/ does not exist. Globs (`data/enemies/*.tres`) must match at least one file.
  3. The test-and-bench skill (.claude/skills/test-and-bench/SKILL.md) does not list a test scene in tools/tests/.
  4. A folder under assets/characters/ has no row in assets/CREDITS.md or no licence file.
docs/planning/ holds dated research notes: only their links are checked, not paths they mention.
"""
from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ROOT_DIRS = (".claude/", "assets/", "data/", "docs/", "scenes/", "scripts/", "systems/", "tools/")
LINK = re.compile(r"\[[^\]]*\]\(([^)\s]+)\)")
CODE = re.compile(r"`([^`\s]+)`")


def tracked_md() -> list[Path]:
    out = subprocess.run(["git", "ls-files", "--cached", "--others", "--exclude-standard", "*.md"],
                         cwd=ROOT, capture_output=True, text=True, check=True).stdout.split()
    return [ROOT / p for p in out]


def exists(rel: str) -> bool:
    rel = rel.rstrip("/").split("#")[0]
    if any(c in rel for c in "*?["):
        return any(ROOT.glob(rel))
    return (ROOT / rel).exists()


def main() -> int:
    problems: list[str] = []
    for md in tracked_md():
        text = md.read_text(encoding="utf-8")
        rel_md = md.relative_to(ROOT).as_posix()
        for target in LINK.findall(text):
            if re.match(r"^[a-z]+:", target) or target.startswith("#"):
                continue
            path = (md.parent / target.split("#")[0]).resolve()
            if not path.exists():
                problems.append(f"{rel_md}: broken link {target}")
        if rel_md.startswith("docs/planning/"):
            continue
        for code in CODE.findall(text):
            p = code[len("res://"):] if code.startswith("res://") else code
            p = p.rstrip(".,;:)")
            if not p.startswith(ROOT_DIRS) and p not in ("AGENTS.md", "project.godot", "README.md", "CLAUDE.md"):
                continue
            if "<" in p or "$" in p or p.startswith("assets/local/"):   # assets/local/: git-ignored, per machine
                continue
            if not exists(p):
                problems.append(f"{rel_md}: `{code}` does not exist")
    catalogue = ".claude/skills/test-and-bench/SKILL.md"
    listed = (ROOT / catalogue).read_text(encoding="utf-8")
    for scene in sorted((ROOT / "tools/tests").glob("test_*.tscn")):
        rel = scene.relative_to(ROOT).as_posix()
        if rel not in listed:
            problems.append(f"{catalogue} does not list {rel}")
    credits = (ROOT / "assets/CREDITS.md").read_text(encoding="utf-8")
    for d in sorted(p for p in (ROOT / "assets/characters").iterdir() if p.is_dir()):
        rel = d.relative_to(ROOT / "assets").as_posix()
        if rel + "/" not in credits:
            problems.append(f"assets/CREDITS.md has no row for assets/{rel}/")
        if not any(f.name.lower().startswith("licen") for f in d.iterdir()):
            problems.append(f"assets/{rel}/ has no licence file")
    for p in problems:
        print("FAIL " + p)
    print(f"check_docs: {len(problems)} problem(s)")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
