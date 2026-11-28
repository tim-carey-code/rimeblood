#!/usr/bin/env python3
"""Turns run_cpu_bench.sh JSON lines into one markdown table (ms of main-thread CPU per frame).

    python3 tools/bench/summarize_cpu.py results.jsonl
"""
import json
import sys

PRESET_ORDER = ["a", "a_tree", "b", "c", "c_only", "off"]


def main(path: str) -> int:
    rows = [json.loads(l) for l in open(path, encoding="utf-8") if l.strip()]
    if not rows:
        print("no results")
        return 1
    rows.sort(key=lambda r: (r["count"], PRESET_ORDER.index(r["preset"]) if r["preset"] in PRESET_ORDER else 99))
    r0 = rows[0]
    print(f"CPU bench, {r0['enemy']}, Godot {r0['godot']}, {r0['physics_engine']} physics, headless, "
          f"{r0['frames']} frames per run. Cells: avg / p95 / max ms per frame.\n")
    print("| enemies | preset | frame | process | physics | navigation | animation | skinned / VAT |")
    print("|---:|---|---|---|---|---|---|---|")
    for r in rows:
        ms = r["ms"]
        cell = lambda c: f"{ms[c]['avg']:.2f} / {ms[c]['p95']:.2f} / {ms[c]['max']:.2f}"
        print(f"| {r['count']} | {r['preset']} | {cell('frame')} | {cell('process')} | {cell('physics')} | "
              f"{cell('navigation')} | {cell('animation')} | {r['skinned_avg']:.0f} / {r['vat_avg']:.0f} |")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
