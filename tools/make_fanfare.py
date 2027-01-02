"""Fanfares de la joute, synthétisées : trois trompettes droites et un tambour. Rien d'enregistré, rien d'emprunté.
Usage : python3 tools/make_fanfare.py  (demande numpy et ffmpeg)"""
import subprocess, wave
import numpy as np

RATE = 44100
rng = np.random.default_rng(7)


def horn(freq, length, loud=1.0):
    """Cuivre : plus on souffle fort, plus les harmoniques hautes sortent ; attaque un peu basse, vibrato tardif."""
    n = int((length + .12) * RATE)
    t = np.arange(n) / RATE
    env = np.minimum(1, t / .035) * np.clip((length + .10 - t) / .10, 0, 1) * (.80 + .20 * np.exp(-t * 7))
    bend = 1 - .018 * np.exp(-t / .018) + .0035 * np.sin(2 * np.pi * 5.3 * t) * np.clip((t - .25) / .3, 0, 1)
    bend = bend + .0009 * np.cumsum(rng.standard_normal(n)) / np.sqrt(RATE)
    phase = 2 * np.pi * np.cumsum(freq * bend) / RATE
    out = np.zeros(n)
    for k in range(1, 22):
        if freq * k > 11000:
            break
        # Résonance du pavillon vers 1,2 kHz.
        level = np.exp(-((np.log2(freq * k / 1150)) / 1.45) ** 2)
        out += level * (env ** (1 + .17 * k)) * np.sin(k * phase + k * k * .4)
    breath = rng.standard_normal(n) * env * np.exp(-t * 26) * .25
    return (out + breath) * loud


def drum(loud=1.0):
    t = np.arange(int(.55 * RATE)) / RATE
    skin = np.sin(2 * np.pi * (78 * t + 9 * (1 - np.exp(-t * 26)))) * np.exp(-t * 9)
    return (skin + .5 * np.sin(2 * np.pi * 131 * t) * np.exp(-t * 17) + .35 * rng.standard_normal(len(t)) * np.exp(-t * 70)) * loud


def render(name, notes, beats, length):
    mix = np.zeros(int((length + 2.0) * RATE))
    for voice, (pitch, late) in enumerate([(1.0, 0.0), (1.0025, .013), (None, .007)]):
        for at, semi, low, dur in notes:
            f = 293.66 * 2 ** ((semi if pitch else low) / 12) * (pitch or .9985)
            s = horn(f, dur, .9 if voice == 0 else .65)
            i = int((at + late + rng.uniform(0, .006)) * RATE)
            mix[i:i + len(s)] += s
    for at, loud in beats:
        s = drum(7.5 * loud)
        i = int(at * RATE)
        mix[i:i + len(s)] += s
    # Plein air : quelques échos courts de la lisière, et une traîne discrète.
    wet = mix.copy()
    for d, g in [(.071, .16), (.113, .13), (.187, .10), (.29, .07), (.43, .045)]:
        i = int(d * RATE)
        soft = np.convolve(mix[:-i], np.ones(9) / 9, "same")
        wet[i:] += g * soft
    wet *= np.minimum(1, (len(wet) - np.arange(len(wet))) / (.4 * RATE))
    wet = np.tanh(wet / np.abs(wet).max() * 1.3) * .80
    with wave.open("/tmp/%s.wav" % name, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes((wet * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", "/tmp/%s.wav" % name, "-c:a", "libvorbis", "-q:a", "5", "assets/sounds/%s.ogg" % name], check=True)


# (instant, dessus, dessous, durée) en demi-tons depuis le ré.
CALL = [(0, 0, -5, .16), (.20, 0, -5, .09), (.32, 0, -5, .09), (.44, 7, 0, .44), (.96, 4, 0, .16), (1.16, 4, 0, .09), (1.28, 4, 0, .09), (1.40, 12, 7, .62),
        (2.10, 7, 4, .16), (2.30, 9, 5, .16), (2.50, 11, 7, .16), (2.70, 12, 7, 1.10)]
WIN = [(0, 12, 7, .13), (.17, 12, 7, .13), (.34, 12, 7, .13), (.51, 16, 12, .55), (1.14, 14, 7, .20), (1.38, 16, 12, .95)]
render("fanfare_1", CALL, [(0, .8), (.44, 1), (.96, .7), (1.40, 1), (2.10, .5), (2.30, .6), (2.50, .7), (2.70, 1.1)], 3.9)
render("triumph_1", WIN, [(0, .8), (.17, .6), (.34, .7), (.51, 1), (1.14, .7), (1.38, 1.1), (1.9, .5), (2.1, .6), (2.3, 1)], 2.6)
