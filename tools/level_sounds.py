"""Mesure la force de chaque son bref (son dixième de seconde le plus fort) et écrit la correction en dB dans data/sounds.json.
Usage : ~/bl/bin/python tools/level_sounds.py"""
import glob, json, os, subprocess
import numpy as np
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "")
# Force voulue par famille ; le reste garde son niveau.
GOAL = {"clang": -15, "parry": -14, "shield": -14, "wood": -16, "thud": -14, "whoosh": -18, "step": -17, "cry": -15, "orc": -14, "bow": -19, "cheer": -15, "hoof": -16, "neigh": -15, "horn": -14}
out = {}
for f in sorted(glob.glob(ROOT + "assets/sounds/*.ogg")):
    name = os.path.basename(f)[:-4]
    if name.rsplit("_", 1)[0] not in GOAL:
        continue
    a = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-f", "f32le", "-ac", "1", "-ar", "44100", "-"], capture_output=True).stdout, np.float32)
    w = 4410
    e = np.convolve(a.astype(float) ** 2, np.ones(w) / w)
    out[name] = round(float(np.clip(GOAL[name.rsplit("_", 1)[0]] - 10 * np.log10(e.max()), -12, 8)), 1)
json.dump(out, open(ROOT + "data/sounds.json", "w"), indent=1)
print(out)
