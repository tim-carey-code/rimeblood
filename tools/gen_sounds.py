#!/usr/bin/env python3
"""Writes the placeholder drop sounds (assets/sounds/drop_*.wav), synthesised in code: no recordings, no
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
    return 0


if __name__ == "__main__":
    sys.exit(main())
