#!/usr/bin/env python3
"""Turns run_m1a_bench.sh JSON lines into one markdown table: rows by scenario, enemy count, preset and
options, each the mean of its runs (and the spread of the frame p95 between runs).

    python3 tools/bench/summarize_m1a.py results.jsonl
"""
import json
import sys
from collections import OrderedDict


def key(r: dict) -> tuple:
    opts = []
    if not r.get("collide", True):
        opts.append("no enemy collision")
    if r.get("hp", 160) != 160:
        opts.append(f"life {r['hp']:.0f}")
    if r.get("enemy") != "hollowed":
        opts.append(r.get("enemy", "?"))
    return (r.get("scenario", "ring"), r["count"], r["preset"], ", ".join(opts))


def main(path: str) -> int:
    rows = [json.loads(l) for l in open(path, encoding="utf-8") if l.strip()]
    if not rows:
        print("no results")
        return 1
    groups: "OrderedDict[tuple, list]" = OrderedDict()
    for r in rows:
        groups.setdefault(key(r), []).append(r)
    r0 = rows[0]
    print(f"CPU bench (M1a code), Godot {r0['godot']}, {r0['physics_engine']} physics, headless, {r0['frames']} "
          f"frames per run after warm-up; each row is the mean of its runs. ms of main-thread CPU per frame.\n")
    print("| scenario | enemies | preset | options | frame avg | frame p95 (runs) | physics avg | process avg | "
          "navigation avg | alive / near / attacking | Thralls / corpses | kills per s |")
    print("|---|---:|---|---|---:|---|---:|---:|---:|---|---|---:|")
    for (scen, count, preset, opts), rs in groups.items():
        m = lambda f: sum(f(r) for r in rs) / len(rs)
        p95s = " / ".join(f"{r['ms']['frame']['p95']:.2f}" for r in rs)
        print(f"| {scen} | {count} | {preset} | {opts or '-'} | {m(lambda r: r['ms']['frame']['avg']):.2f} | "
              f"{m(lambda r: r['ms']['frame']['p95']):.2f} ({p95s}) | {m(lambda r: r['ms']['physics']['avg']):.2f} | "
              f"{m(lambda r: r['ms']['process']['avg']):.2f} | {m(lambda r: r['ms']['navigation']['avg']):.2f} | "
              f"{m(lambda r: r['alive_avg']):.0f} / {m(lambda r: r['near_avg']):.0f} / {m(lambda r: r['attacking_avg']):.0f} | "
              f"{m(lambda r: r['allies_avg']):.0f} / {m(lambda r: r['corpses_avg']):.0f} | "
              f"{m(lambda r: r['kills'] / (r['frames'] / 60.0)):.0f} |")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
