"""Voix et fracas lointains, tirés des sons CC0 déjà dans le jeu : cris variés, foule de la joute, rumeur de mêlée.
Usage : python3 tools/make_crowd.py  (demande numpy et ffmpeg)"""
import os, subprocess
import numpy as np

RATE, DIR = 44100, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sounds", "")
rng = np.random.default_rng(12)


def load(name):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", DIR + name + ".ogg", "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).astype(float)


def save(name, a, peak=.8):
    a = (a / np.abs(a).max() * peak).astype(np.float32)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", DIR + name + ".ogg"], input=a.tobytes(), check=True)


def speed(a, k):
    """Plus grave et plus lent (k < 1), ou l'inverse : une autre carrure."""
    return np.interp(np.arange(0, len(a) - 1, k), np.arange(len(a)), a)


def band(a, low, high):
    f = np.fft.rfftfreq(len(a), 1 / RATE)
    return np.fft.irfft(np.fft.rfft(a) / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4), len(a))


def scatter(sources, seconds, count, rates, high, soft=.5):
    """Des dizaines de voix semées sur une boucle : ce qui dépasse la fin revient au début, sans couture."""
    n = int(seconds * RATE)
    out = np.zeros(n)
    for i in range(count):
        a = speed(sources[rng.integers(len(sources))], rng.uniform(*rates))
        a = a[:n] * (soft + (1 - soft) * rng.random())
        edge = min(len(a) // 4, 1500)
        a[:edge] *= np.linspace(0, 1, edge); a[-edge:] *= np.linspace(1, 0, edge)
        at = int((i + rng.random()) / count * n)
        out[(at + np.arange(len(a))) % n] += a
    return band(out, 90, high)


cries, orcs, cheer = [load(f"cry_{i}") for i in (1, 2, 3)], [load(f"orc_{i}") for i in (1, 2, 3)], load("cheer_1")
for i, (k, rate) in enumerate([(0, .84), (1, .88), (2, .80), (0, 1.13), (1, 1.10)]):
    save(f"cry_{i + 4}", band(speed(cries[k], rate), 80, 6500 if rate < 1 else 9000))
for i, (k, rate) in enumerate([(0, .86), (1, .90), (2, 1.10)]):
    save(f"orc_{i + 4}", band(speed(orcs[k], rate), 60, 6000))
for i, rate in enumerate((.90, 1.08)):
    a = speed(cheer, rate)
    b = np.roll(np.pad(speed(cheer, rate * .94), (0, len(a)))[:len(a)], int(.09 * RATE))
    save(f"cheer_{i + 2}", a + .6 * b)
save("crowd_1", scatter([cheer], 11, 46, (.72, 1.18), 2600), .6)
steel = [load(f"{n}_{i}") for n, k in (("clang", 3), ("shield", 4), ("wood", 3), ("thud", 2)) for i in range(1, k + 1)]
save("fray_1", scatter(steel, 13, 120, (.8, 1.15), 2400, .25) + .8 * scatter(cries + orcs, 13, 42, (.78, 1.12), 1900, .3), .6)
