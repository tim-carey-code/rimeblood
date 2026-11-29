#!/usr/bin/env python3
"""Writes the placeholder drop sounds (assets/sounds/drop_*.wav) and combat sounds (assets/sounds/sfx_*.wav),
synthesised in code: no recordings, no
downloads. Deterministic (fixed seeds), so re-running it gives byte-identical files.
    python3 tools/gen_sounds.py
The owner's check (GAME_PLAN.md M1b check 1) is "you can tell a Rare by sound alone", so each rarity has its
own shape: a dull thud (plain), thud and ticks (socketed and Fine whites), a two-note chime (magic), a bright
rising four-note bell (rare), a low gong with shimmer (unique), crackling embers (Cinders), a glass ping
(gems), coin clinks (gold), a liquid blip (potions), ice cracks (Frozen).
Never play these through the owner's speakers in an automated run (tests use --audio-driver Dummy)."""
import math
import os
import random
import struct
import sys
import wave

RATE = 22050


def env(t, attack, decay):
    if t < attack:
        return t / attack
    return math.exp(-(t - attack) / decay)


def tone(freq, t, partials=((1.0, 1.0),)):
    return sum(a * math.sin(2 * math.pi * freq * r * t) for r, a in partials)


def render(length, fn):
    n = int(RATE * length)
    return [fn(i / RATE) for i in range(n)]


def mix(*tracks):
    n = max(len(t) for t in tracks)
    return [sum(t[i] for t in tracks if i < len(t)) for i in range(n)]


def at(offset, track):
    return [0.0] * int(offset * RATE) + track


def normalise(s, peak):
    m = max(1e-9, max(abs(x) for x in s))
    return [x / m * peak for x in s]


def noise_burst(length, decay, seed, lowpass=0.2):
    rng = random.Random(seed)
    out, y = [], 0.0
    for i in range(int(RATE * length)):
        t = i / RATE
        y += lowpass * (rng.uniform(-1, 1) - y)
        out.append(y * env(t, 0.002, decay))
    return out


def thud(seed=1):
    body = render(0.22, lambda t: math.sin(2 * math.pi * (140 - 200 * t) * t) * env(t, 0.003, 0.05))
    return mix(body, [x * 0.6 for x in noise_burst(0.12, 0.03, seed, 0.08)])


def plain():
    return normalise(thud(1), 0.35)


def socketed():
    ticks = [x * 0.9 for x in noise_burst(0.05, 0.008, 7, 0.6)]
    return normalise(mix(thud(2), at(0.12, ticks), at(0.2, ticks)), 0.45)


def magic():
    def note(f):
        return render(0.4, lambda t: tone(f, t, ((1, 1), (2, 0.25))) * env(t, 0.01, 0.12))
    return normalise(mix(note(660.0), at(0.16, note(990.0))), 0.5)


def rare():
    bell = ((1.0, 1.0), (2.76, 0.45), (5.40, 0.22), (8.93, 0.08))
    def note(f, d):
        return render(0.9, lambda t: tone(f, t, bell) * env(t, 0.004, d))
    whump = render(0.3, lambda t: math.sin(2 * math.pi * 90 * t) * env(t, 0.005, 0.08))
    notes = [at(0.0, note(1046.5, 0.25)), at(0.09, note(1318.5, 0.25)), at(0.18, note(1568.0, 0.3)), at(0.27, note(2093.0, 0.45))]
    return normalise(mix(whump, *notes), 0.7)


def unique():
    gong = ((1.0, 1.0), (2.41, 0.6), (3.93, 0.35), (5.12, 0.2))
    low = render(2.0, lambda t: tone(98.0, t, gong) * env(t, 0.02, 0.7))
    shimmer = render(1.6, lambda t: math.sin(2 * math.pi * 2960 * t) * (0.5 + 0.5 * math.sin(2 * math.pi * 9 * t)) * env(t, 0.25, 0.4) * 0.25)
    return normalise(mix(low, at(0.1, shimmer)), 0.75)


def cinder():
    rng = random.Random(11)
    hum = render(0.8, lambda t: math.sin(2 * math.pi * 180 * t) * 0.35 * env(t, 0.15, 0.3))
    tracks = [hum]
    for _ in range(14):
        tracks.append(at(rng.uniform(0.0, 0.65), [x * rng.uniform(0.5, 1.0) for x in noise_burst(0.02, 0.004, rng.randint(0, 9999), 0.7)]))
    return normalise(mix(*tracks), 0.55)


def gem():
    return normalise(render(0.4, lambda t: tone(2637.0, t, ((1, 1), (1.5, 0.4))) * env(t, 0.002, 0.07)), 0.45)


def gold():
    rng = random.Random(5)
    tracks = []
    for k in range(4):
        f = rng.uniform(3000, 4800)
        tracks.append(at(0.07 * k + rng.uniform(0, 0.02), render(0.12, lambda t, f=f: tone(f, t, ((1, 1), (1.37, 0.5))) * env(t, 0.001, 0.025))))
    return normalise(mix(*tracks), 0.4)


def potion():
    def blip():
        return render(0.12, lambda t: math.sin(2 * math.pi * (400 + 4000 * t) * t) * env(t, 0.005, 0.05))
    return normalise(mix(blip(), at(0.1, blip())), 0.4)


def frozen():
    rng = random.Random(23)
    tracks = [render(0.6, lambda t: math.sin(2 * math.pi * 1800 * t) * 0.2 * env(t, 0.05, 0.2))]
    for k in range(5):
        tracks.append(at(0.08 * k + rng.uniform(0, 0.03), noise_burst(0.04, 0.006, rng.randint(0, 9999), 0.95)))
    return normalise(mix(*tracks), 0.55)


# --- Combat sounds (the Leech Bolt feel pass): short, and every peak below the Rare drop's 0.7, so the Rare
# still stands out in a fight. The game varies the pitch a little per play.


def bandnoise(length, decay, seed, lowpass, highpass=0.0, attack=0.002):
    """Noise through a one-pole low-pass and (optionally) a one-pole high-pass, with an envelope."""
    rng = random.Random(seed)
    out, lp, hp_prev, hp = [], 0.0, 0.0, 0.0
    for i in range(int(RATE * length)):
        t = i / RATE
        lp += lowpass * (rng.uniform(-1, 1) - lp)
        if highpass > 0.0:
            hp = highpass * (hp + lp - hp_prev)
            hp_prev = lp
            x = hp
        else:
            x = lp
        out.append(x * env(t, attack, decay))
    return out


def sweep(length, f0, f1, decay, attack=0.003, partials=((1.0, 1.0),)):
    out, ph = [], 0.0
    for i in range(int(RATE * length)):
        t = i / RATE
        f = f0 + (f1 - f0) * (t / length)
        ph += 2 * math.pi * f / RATE
        out.append(sum(a * math.sin(ph * r) for r, a in partials) * env(t, attack, decay))
    return out


def bolt_cast():
    # A wet hiss of steam leaving the hand, with a small low push under it.
    hiss = bandnoise(0.2, 0.06, 31, 0.5, 0.92, attack=0.006)
    push = sweep(0.14, 260, 150, 0.04)
    return normalise(mix([x * 0.9 for x in hiss], [x * 0.6 for x in push]), 0.32)


def bolt_hit():
    # A wet slap: a falling low thump, a short squelch of mid noise.
    thump = sweep(0.2, 190, 70, 0.05, attack=0.001)
    squelch = bandnoise(0.12, 0.03, 37, 0.25, attack=0.001)
    return normalise(mix(thump, [x * 0.8 for x in squelch]), 0.42)


def bolt_kill():
    # Heavier: a deeper thump, a longer burst and a crack of bone.
    thump = sweep(0.38, 140, 45, 0.11, attack=0.001)
    burst = bandnoise(0.3, 0.08, 41, 0.18, attack=0.001)
    crack = bandnoise(0.05, 0.01, 43, 0.9, 0.7)
    return normalise(mix(thump, [x * 0.9 for x in burst], at(0.01, [x * 0.7 for x in crack])), 0.52)


def basic_hit():
    thwack = sweep(0.12, 320, 120, 0.03, attack=0.001)
    return normalise(mix(thwack, [x * 0.7 for x in bandnoise(0.08, 0.02, 47, 0.35, attack=0.001)]), 0.36)


def shards_cast():
    # Ice forming and thrown: bright high noise and a quick glassy ring.
    ice = bandnoise(0.16, 0.05, 53, 0.95, 0.85, attack=0.004)
    ring = render(0.18, lambda t: tone(3100.0, t, ((1, 1), (1.31, 0.5))) * env(t, 0.002, 0.04))
    return normalise(mix(ice, [x * 0.45 for x in ring]), 0.3)


def shards_hit():
    return normalise(mix(bandnoise(0.07, 0.012, 59, 0.9, 0.6, attack=0.0005), [x * 0.4 for x in sweep(0.06, 900, 500, 0.015)]), 0.3)


def raise_thrall():
    # A low groan rising, and a crackle of frozen joints.
    groan = sweep(0.6, 70, 130, 0.25, attack=0.12, partials=((1, 1), (2, 0.4), (3, 0.2)))
    crackle = mix(*[at(0.15 + 0.07 * k, bandnoise(0.03, 0.006, 61 + k, 0.8)) for k in range(5)])
    return normalise(mix(groan, [x * 0.6 for x in crackle]), 0.36)


def red_mist():
    swell = bandnoise(0.32, 0.12, 67, 0.3, attack=0.08)
    return normalise(mix(swell, [x * 0.3 for x in sweep(0.3, 220, 110, 0.1, attack=0.05)]), 0.34)


def dodge():
    return normalise(bandnoise(0.2, 0.05, 71, 0.45, 0.8, attack=0.03), 0.28)


def enemy_death():
    # Bones and frost giving way: a dull drop and a few clatters.
    drop = sweep(0.25, 120, 60, 0.07, attack=0.002)
    rng = random.Random(73)
    clatter = mix(*[at(0.05 + 0.05 * k + rng.uniform(0, 0.02), bandnoise(0.03, 0.007, 74 + k, 0.7, 0.5)) for k in range(4)])
    return normalise(mix(drop, [x * 0.8 for x in clatter]), 0.38)


def hero_hit():
    return normalise(mix(sweep(0.16, 150, 80, 0.05, attack=0.001), [x * 0.6 for x in bandnoise(0.1, 0.025, 79, 0.3, attack=0.001)]), 0.42)


def wisp():
    # The leech coming home: a soft airy rise, very quiet (it plays on every hit).
    air = bandnoise(0.24, 0.08, 83, 0.6, 0.9, attack=0.06)
    rise = sweep(0.24, 500, 900, 0.08, attack=0.05)
    return normalise(mix([x * 0.5 for x in air], [x * 0.5 for x in rise]), 0.2)


def open_vein():
    # M2, Open Vein's pulse (it repeats about twice a second while the beam holds): a wet low throb and a short
    # suck of breathy noise, like blood drawn through a straw.
    throb = sweep(0.34, 95, 60, 0.12, attack=0.03, partials=((1, 1), (2, 0.35)))
    suck = bandnoise(0.3, 0.09, 89, 0.35, 0.85, attack=0.07)
    return normalise(mix(throb, [x * 0.55 for x in suck]), 0.3)


def loop_crossfade(s, fade):
    """Makes a sound loop seamlessly: its tail is faded into its head and cut off."""
    n = int(fade * RATE)
    body = s[:len(s) - n]
    for i in range(n):
        k = i / n
        body[i] = body[i] * k + s[len(s) - n + i] * (1.0 - k)
    return body


def amb_fire():
    # M2 ambience: the square's fire, a 4 s loop. A low breathing roar and scattered crackles and pops.
    rng = random.Random(97)
    length = 4.6
    roar = bandnoise(length, 99.0, 98, 0.05, attack=0.001)
    breath = render(length, lambda t: 0.75 + 0.25 * math.sin(2 * math.pi * 0.7 * t) * math.sin(2 * math.pi * 0.23 * t + 1.0))
    tracks = [[r * b * 0.5 for r, b in zip(roar, breath)]]
    for _ in range(46):
        tracks.append(at(rng.uniform(0.0, length - 0.1), [x * rng.uniform(0.25, 1.0) for x in
                      noise_burst(0.03, rng.uniform(0.002, 0.008), rng.randint(0, 9999), rng.uniform(0.5, 0.95))]))
    return normalise(loop_crossfade(mix(*tracks)[:int(length * RATE)], 0.6), 0.25)


def amb_wind():
    # M2 ambience: the night wind, a 6 s loop. Low noise with a slow gusting swell and a faint high whistle.
    length = 6.8
    low = bandnoise(length, 99.0, 101, 0.03, attack=0.001)
    hiss = bandnoise(length, 99.0, 103, 0.4, 0.95, attack=0.001)
    gust = render(length, lambda t: 0.55 + 0.45 * math.sin(2 * math.pi * t / length) ** 2)
    s = [(a * 0.9 + b * 0.12) * g for a, b, g in zip(low, hiss, gust)]
    return normalise(loop_crossfade(s, 0.8), 0.22)


# Only the slots with no recorded file yet (systems/sound_bank.gd, docs/SOUNDS.md). The other functions are
# the stand-ins that recorded files replaced; put a name back here to bring one back.
SFX = {"wisp": wisp, "bolt_cast": bolt_cast, "shards_cast": shards_cast, "raise_thrall": raise_thrall, "red_mist": red_mist,
       "open_vein": open_vein, "amb_fire": amb_fire, "amb_wind": amb_wind}
UNUSED = {"bolt_hit": bolt_hit, "bolt_kill": bolt_kill, "basic_hit": basic_hit, "shards_hit": shards_hit,
          "dodge": dodge, "enemy_death": enemy_death, "hero_hit": hero_hit}


SOUNDS = {"plain": plain, "socketed": socketed, "magic": magic, "rare": rare, "unique": unique, "cinder": cinder,
          "gem": gem, "gold": gold, "potion": potion, "frozen": frozen}


def write(path, samples):
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, x)) * 32767)) for x in samples))


def main():
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sounds")
    os.makedirs(root, exist_ok=True)
    for name, fn in SOUNDS.items():
        s = fn()
        write(os.path.join(root, "drop_%s.wav" % name), s)
        print("drop_%s.wav %.2f s" % (name, len(s) / RATE))
    for name, fn in SFX.items():
        s = fn()
        write(os.path.join(root, "sfx_%s.wav" % name), s)
        print("sfx_%s.wav %.2f s, peak %.2f" % (name, len(s) / RATE, max(abs(x) for x in s)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
