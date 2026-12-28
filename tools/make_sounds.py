#!/usr/bin/env python3
"""Generate the game's original sound effects into assets/sounds/. Run after editing."""
import math, random, struct, wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "sounds"


def tone(length, start, end=None, volume=0.5, noise=0.0, decay=5.0, attack=0.005):
    """A fading note that can slide in pitch and be mixed with soft noise."""
    end = end or start
    samples, phase, rough, rng = [], 0.0, 0.0, random.Random(1)
    for i in range(int(RATE * length)):
        t = i / (RATE * length)
        phase += 2 * math.pi * (start + (end - start) * t) / RATE
        rough += 0.35 * (rng.uniform(-1, 1) - rough)
        body = math.sin(phase) + 0.3 * math.sin(2 * phase)
        fade = min(1.0, i / (RATE * attack)) * math.exp(-decay * t) * min(1.0, (1 - t) * 20)
        samples.append(volume * fade * ((1 - noise) * body / 1.3 + noise * 2.0 * rough))
    return samples


def mix(*layers):
    """Each layer is (start time, samples)."""
    total = [0.0] * max(int(at * RATE) + len(s) for at, s in layers)
    for at, s in layers:
        for i, value in enumerate(s):
            total[int(at * RATE) + i] += value
    return total


SOUNDS = {
    "move": tone(0.09, 330, 260, 0.30),
    "hit": mix((0, tone(0.20, 170, 70, 0.6)), (0, tone(0.12, 200, volume=0.5, noise=1.0, decay=7))),
    "crit": mix((0, tone(0.32, 200, 50, 0.65)), (0, tone(0.20, 200, volume=0.6, noise=1.0)),
                (0.02, tone(0.30, 880, 1320, 0.25))),
    "miss": tone(0.22, 500, 900, 0.40, noise=0.92, decay=3, attack=0.06),
    "fall": tone(0.50, 320, 80, 0.45, decay=3),
    "win": mix(*[(0.13 * i, tone(0.5, f, volume=0.35, decay=4)) for i, f in enumerate((523, 659, 784, 1047))]),
    "lose": mix(*[(0.22 * i, tone(0.6, f, volume=0.35, decay=4)) for i, f in enumerate((392, 330, 262))]),
}

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name, samples in SOUNDS.items():
        with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
            f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
            f.writeframes(b"".join(struct.pack("<h", int(32767 * max(-1, min(1, s)))) for s in samples))
        print(f"{name}: {len(samples) / RATE:.2f}s, peak {max(map(abs, samples)):.2f}")
