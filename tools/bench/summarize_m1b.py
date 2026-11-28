#!/usr/bin/env python3
"""Turns run_m1b_bench.sh JSON lines into one markdown table: each scenario with and without drops, the mean
of its runs (and the frame p95 of each run), plus how many drops and labels were on the ground.

    python3 tools/bench/summarize_m1b.py results.jsonl
"""
import json
import sys
from collections import OrderedDict


def key(r: dict) -> tuple:
    opts = []
    if r.get("hp", 160) != 160:
        opts.append(f"life {r['hp']:.0f}")
    return (r.get("scenario", "ring"), r["count"], r["preset"], ", ".join(opts), bool(r.get("drops", False)))


def main(path: str) -> int:
    rows = [json.loads(l) for l in open(path, encoding="utf-8") if l.strip()]
    if not rows:
        print("no results")
        return 1
    groups: "OrderedDict[tuple, list]" = OrderedDict()
    for r in rows:
        groups.setdefault(key(r), []).append(r)
    r0 = rows[0]
    print(f"CPU bench (M1b code), Godot {r0['godot']}, {r0['physics_engine']} physics, headless, {r0['frames']} "
          f"frames per run after warm-up; each row is the mean of its runs. ms of main-thread CPU per frame.\n")
    print("| scenario | enemies | preset | options | drops | frame avg | frame p95 (runs) | process avg | physics avg | "
          "kills per s | drops per s | on the ground / labels shown (end) |")
    print("|---|---:|---|---|---|---:|---|---:|---:|---:|---:|---|")
    for (scen, count, preset, opts, drops), rs in groups.items():
        m = lambda f: sum(f(r) for r in rs) / len(rs)
        p95s = " / ".join(f"{r['ms']['frame']['p95']:.2f}" for r in rs)
        secs = lambda r: r['frames'] / 60.0
        ground = f"{m(lambda r: r.get('ground_items', 0)):.0f} / {m(lambda r: r.get('labels_shown', 0)):.0f}" if drops else "-"
        dps = f"{m(lambda r: r.get('drops_made', 0) / (secs(r) + r.get('warmup', 480) / 60.0)):.1f}" if drops else "-"
        print(f"| {scen} | {count} | {preset} | {opts or '-'} | {'yes' if drops else 'no'} | "
              f"{m(lambda r: r['ms']['frame']['avg']):.2f} | {m(lambda r: r['ms']['frame']['p95']):.2f} ({p95s}) | "
              f"{m(lambda r: r['ms']['process']['avg']):.2f} | {m(lambda r: r['ms']['physics']['avg']):.2f} | "
              f"{m(lambda r: r['kills'] / secs(r)):.0f} | {dps} | {ground} |")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
