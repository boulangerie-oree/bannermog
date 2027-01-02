"""Bilan d'un enregistrement de tests/sound_battle.gd : niveau, écrasement par le limiteur, trous. Usage : python sound_report.py a.wav b.wav"""
import sys, subprocess
import numpy as np
for f in sys.argv[1:]:
    a = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-f", "f32le", "-"], capture_output=True).stdout, np.float32).reshape(-1, 2)
    m = a.mean(1); w = 441
    pk = np.abs(a[:len(a) // w * w]).reshape(-1, w * 2).max(1)
    rms = np.sqrt((m[:len(m) // 4410 * 4410].reshape(-1, 4410) ** 2).mean(1) + 1e-12)
    jump = np.abs(np.diff(m)); env = np.convolve(np.abs(m), np.ones(64) / 64, "same")[1:]
    side = np.sqrt(((a[:, 0] - a[:, 1]) ** 2).mean() / (m ** 2).mean()) / 2
    print(f, "durée %.0f s | fort %.1f dB | moyen %.1f dB | au plafond %.1f %% du temps | sauts %d | largeur stéréo %.2f" % (
        len(m) / 44100, 20 * np.log10(np.quantile(rms, .95)), 20 * np.log10(np.median(rms)), 100 * (pk > .87).mean(), (jump > .35).sum(), side))
