#!/usr/bin/env python3
"""XP curve model for docs/planning/XP_CURVE_CHECK.md (Systems & Balance Designer, 2026-12-02).

Plays no game: it models play time per level from Rules.xp_to_next and Rules.monster_xp (systems/rules.gd) and an
effective kill rate calibrated on recorded Act 1 runs (see the doc, section 2). Prints the per-act table for today's
curve and for each option. Run: python3 tools/balance/xp_curve_model.py
"""

FIRST_TIMER = 11.5   # own-level kill-equivalents per minute of play: the plan's 60-75 min run to about level 10.5
OWNER_PACE = 17.3    # the same from the owner's 45 min run to level 10-11 (2026-12-01)
ENDGAME_GROWTH = 1.08   # Option A after the dawn: each level takes this much longer than the last (cap 99; X2)
ACT_CLEAR = 1150     # one act cleared once: about 1,000 trash plus elites, in own-level kill-equivalents
ACTS = [(1, 1, 12), (2, 12, 22), (3, 22, 32), (4, 32, 40), (5, 40, 44), (6, 44, 48), (7, 48, 52),
        (8, 52, 56), (9, 56, 59), (10, 59, 62), ("E", 62, 70), ("E+", 70, 99)]


def kill_xp(level):
    """Rules.monster_xp for a normal monster of the hero's own level, family x1."""
    return 5 + 3 * level


def today(level):
    """Rules.xp_to_next as shipped."""
    xp = 60.0 * level * level
    if level >= 40:
        xp *= 1.0 + 0.2 * (level - 40)
    return xp


def option_b(level):
    """Soften the climb from 40: x(1 + 0.05 (L - 40))."""
    xp = 60.0 * level * level
    if level >= 40:
        xp *= 1.0 + 0.05 * (level - 40)
    return xp


def option_c(level):
    """No climb in the story: 60 L^2 to 61, x(1 + 0.2 (L - 62)) from 62."""
    xp = 60.0 * level * level
    if level >= 62:
        xp *= 1.0 + 0.2 * (level - 62)
    return xp


def kills_a_level(level):
    """Option A: own-level kills a level takes, per band (None = today's 60 L^2)."""
    if level < 12:
        return None
    if level < 40:
        return 210 + 4 * (level - 12)
    if level < 52:
        return 360 + 10 * (level - 40)
    if level < 62:
        return 480 + 12 * (level - 52)
    return 700 * ENDGAME_GROWTH ** (level - 62)


def option_a(level):
    k = kills_a_level(level)
    return 60.0 * level * level if k is None else k * kill_xp(level)


def minutes(level, curve, rate):
    return curve(level) / (rate * kill_xp(level))


def report(name, curve):
    print(f"\n== {name}")
    print("act  band    XP needed  first-timer  owner pace  last level (first-timer)  one clear covers")
    story = [0.0, 0.0]
    for act, lo, hi in ACTS:
        need = sum(curve(lv) for lv in range(lo, hi))
        t1 = sum(minutes(lv, curve, FIRST_TIMER) for lv in range(lo, hi)) / 60
        t2 = sum(minutes(lv, curve, OWNER_PACE) for lv in range(lo, hi)) / 60
        cover = ACT_CLEAR * kill_xp((lo + hi) / 2) / need
        if not str(act).startswith("E"):
            story[0] += t1
            story[1] += t2
        print(f"{act!s:>3}  {lo:>2}-{hi:<2} {need / 1000:9.0f}k  {t1:9.1f} h  {t2:8.1f} h  {minutes(hi - 1, curve, FIRST_TIMER):12.0f} min  {cover * 100:14.0f}%")
    print(f"story 1-62: first-timer {story[0]:.0f} h, owner pace {story[1]:.0f} h")


def level_gap(hero, monster):
    """Rules.monster_xp's level-gap factor: full XP up to 5 levels below, then -15% a level, at least 5%."""
    below = hero - monster
    return 1.0 if below <= 5 else max(0.05, 1.0 - 0.15 * (below - 5))


def endgame_hours(growth, rate, monster_cap=None):
    """Plain killing 62 -> 99 at `rate`; above `monster_cap` the hero kills monsters of that level (less XP, level gap)."""
    hours, per = 0.0, {}
    for lv in range(62, 99):
        need = 700 * growth ** (lv - 62) * kill_xp(lv)
        m = lv if monster_cap is None else min(lv, monster_cap)
        h = need / (rate * kill_xp(m) * level_gap(lv, m)) / 60
        hours += h
        per[lv] = h
    return hours, per


def endgame_variants():
    print("\nOption A after the dawn, 62 -> 99, plain killing: hours first-timer / owner pace; a level at 70, 80, 90, 96, 98 (owner pace)")
    for g in (1.05, 1.065, 1.08):
        for cap in (None, 90):
            t1, _ = endgame_hours(g, FIRST_TIMER, cap)
            t2, per = endgame_hours(g, OWNER_PACE, cap)
            at = ", ".join(f"{per[lv]:.1f} h" for lv in (70, 80, 90, 96, 98))
            print(f"  x{g}, monsters {'to 99' if cap is None else 'stop at %d' % cap}: {t1:5.0f} h / {t2:4.0f} h; {at}")


if __name__ == "__main__":
    report("Today: 60 L^2, x(1 + 0.2 (L - 40)) from 40", today)
    report("Option A: kills a level per band (recommended)", option_a)
    report("Option B: soften from 40 to x(1 + 0.05 (L - 40))", option_b)
    report("Option C: no climb until 62", option_c)
    endgame_variants()
    print("\nOption A, per level: XP to next (today), minutes first-timer / owner pace")
    for lv in [11, 12, 20, 30, 39, 40, 45, 51, 52, 56, 61, 62, 65, 69, 80, 90, 98]:
        print(f"{lv:>3}  {option_a(lv):9.0f} ({today(lv):9.0f})  {minutes(lv, option_a, FIRST_TIMER):4.0f} / {minutes(lv, option_a, OWNER_PACE):3.0f}")
