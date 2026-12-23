"""Summarises a Skarrow sweep's logs (tools/balance/skarrow_sweep.sh): win rate, fight time, potions, and the life each
source took (Skarrow's moves, the Hollow Call's Leeched)."""
import pathlib
import re
import statistics
import sys

d = pathlib.Path(sys.argv[1])
label = sys.argv[2] if len(sys.argv) > 2 else d.name
rows = []
for f in sorted(d.glob("*.log"), key=lambda p: int(p.stem)):
    m = re.search(r"^SUMMARY (.*)$", f.read_text(errors="replace"), re.M)
    if not m:
        rows.append({"seed": f.stem, "broken": 1})
        continue
    r = {"seed": f.stem}
    for kv in m.group(1).split():
        k, v = kv.split("=")
        r[k] = float(v)
    rows.append(r)
ok = [r for r in rows if "broken" not in r]
if not ok:
    print(label, "no runs")
    sys.exit(1)
won = [r for r in ok if r["won"]]
srcs = sorted({k for r in ok for k in r} - {"seed", "won", "dead", "t", "potions", "hp_pct", "boss_pct", "phase"})
mean = lambda xs: statistics.mean(xs) if xs else 0.0
print(f"== {label or 'base'}: {len(ok)} runs ({len(rows) - len(ok)} broken)")
print(f"   won {len(won)}/{len(ok)} ({100 * len(won) / len(ok):.0f}%), died {sum(r['dead'] for r in ok):.0f}")
if won:
    ts = sorted(r["t"] for r in won)
    print(f"   win time mean {mean(ts):.0f} s (min {ts[0]:.0f}, median {ts[len(ts) // 2]:.0f}, max {ts[-1]:.0f})")
    print(f"   potions on a win {mean([r['potions'] for r in won]):.1f}, life left {mean([r['hp_pct'] for r in won]):.0f}%")
lost = [r for r in ok if not r["won"]]
if lost:
    print(f"   losses: boss at {mean([r['boss_pct'] for r in lost]):.0f}% life, phase {mean([r['phase'] for r in lost]):.1f}")
tot = mean([sum(r.get(s, 0.0) for s in srcs) for r in ok])
print(f"   life taken a fight {tot:.0f}:")
for s in sorted(srcs, key=lambda s: -mean([r.get(s, 0.0) for r in ok])):
    v = mean([r.get(s, 0.0) for r in ok])
    print(f"     {s:15s} {v:6.0f}  {100 * v / max(tot, 1):4.0f}%")
