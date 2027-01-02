"""Écorces entièrement calculées ici (aucune photo) : chêne crevassé, hêtre lisse, épicéa en écailles. Carreaux sans couture.
Usage : ~/bl/bin/python tools/make_bark.py"""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "")
S = 1024
yy, xx = np.mgrid[0:S, 0:S] / S


def waves(seed, lo, hi, tall=1.0, power=1.0):
    """Bruit doux périodique, entre 0 et 1 ; `tall` > 1 : étiré en hauteur."""
    rng = np.random.default_rng(seed)
    f = np.fft.fft2(rng.normal(size=(S, S)))
    ky, kx = np.meshgrid(np.fft.fftfreq(S) * S, np.fft.fftfreq(S) * S, indexing="ij")
    k = np.hypot(kx, ky * tall)
    band = np.where((k >= lo) & (k <= hi), 1 / np.maximum(k, 1) ** power, 0)
    n = np.fft.ifft2(f * band).real
    return np.clip(.5 + n / n.std() * .22, 0, 1)


def plates(seed, across, down, warp=.02):
    """Plaques séparées par des fentes : distance au bord de la cellule la plus proche, et numéro de la plaque."""
    rng = np.random.default_rng(seed)
    gx, gy = np.meshgrid(np.arange(across), np.arange(down))
    p = np.stack([(gx.ravel() + rng.uniform(.1, .9, across * down) + .5 * (gy.ravel() % 2)) / across, (gy.ravel() + rng.uniform(.05, .95, across * down)) / down], 1)
    tone = rng.uniform(0, 1, len(p))
    wx, wy = xx + (waves(seed + 1, 2, 14, 2) - .5) * warp * 2, yy + (waves(seed + 2, 2, 14, 2) - .5) * warp * 2 * across / down
    q = np.concatenate([p + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)]) * [across, down]
    d, n = cKDTree(q).query(np.stack([wx.ravel() * across, wy.ravel() * down], 1), k=2)
    return (d[:, 1] - d[:, 0]).reshape(S, S), tone[n[:, 0] % len(p)].reshape(S, S)


def mix(a, b, t):
    return np.asarray(a, float) * (1 - t[..., None]) + np.asarray(b, float) * t[..., None]


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def write(name, color, high, rough, deep, tall=2.0):
    """`high` : relief de 0 à 1 ; `deep` : force de la pente ; le carreau couvre `tall` fois plus haut que large."""
    wrap = lambda a, s: gaussian_filter(a, s, mode="wrap")
    gx = (np.roll(high, -1, 1) - np.roll(high, 1, 1)) * deep
    gy = (np.roll(high, -1, 0) - np.roll(high, 1, 0)) * deep / tall
    n = np.dstack([-gx, gy, np.ones_like(high)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    ao = np.clip(1 - 2.2 * np.maximum(wrap(high, 9) - high, 0), .25, 1)
    save = lambda a, k: Image.fromarray(np.uint8(np.clip(a, 0, 255))).save(OUT + f"ecorce_{name}_{k}.jpg", quality=90)
    save(color * (.55 + .45 * ao)[..., None], "couleur")
    save((n * .5 + .5) * 255, "relief")
    save(np.dstack([ao, rough, np.zeros_like(ao)]) * 255, "orm")
    print("écorce", name, "moyenne", color.mean((0, 1)).round())


def oak(name, seed, ridge, pit, moss):
    """Longues crêtes verticales qui se rejoignent et se séparent, crevasses profondes, coupées en travers."""
    f1, f2 = np.abs(waves(seed, 5, 15, 4.5, .3) - .5) * 2, np.abs(waves(seed + 1, 9, 26, 3.5, .3) - .5) * 2
    cut, tone = plates(seed + 2, 11, 9, .03)
    fine, grain = waves(seed + 8, 20, 220, 4.0, .6), waves(seed + 9, 60, 400, 1, .2)
    a = smooth(.02, .42, f1) * (.62 + .38 * smooth(.0, .30, f2))
    high = a * (.84 + .16 * smooth(0, .18, cut)) * .8 + fine * .16 * a + grain * .04
    c = mix(pit, ridge, np.clip(a * (.80 + .20 * smooth(0, .15, cut)) + .40 * (fine - .5) + .18 * (tone - .5) - .05, 0, 1))
    c *= (.84 + .32 * grain)[..., None]
    green = smooth(.56, .80, waves(seed + 11, 1, 9) * .7 + waves(seed + 12, 20, 90) * .3) * smooth(.3, .8, a)
    c = c * (1 - green[..., None] * .45) + np.array(moss) * (green * .45 * (.7 + .6 * grain))[..., None]
    write(name, c, high, np.clip(.94 - .10 * high, 0, 1), 9.0)


def beech(name, seed):
    """Peau grise et lisse, rides en travers, taches de lichen."""
    rides = waves(seed, 4, 70, 5.0 ** -1, .7)
    soft, grain = waves(seed + 1, 1, 8), waves(seed + 2, 60, 420, 1, .2)
    c = mix([104, 97, 84], [150, 144, 130], np.clip(.6 * soft + .5 * rides - .05, 0, 1))
    spots = smooth(.62, .82, waves(seed + 3, 5, 60, 1, .9))
    c = mix(c, [168, 172, 152], spots * .22)
    c = mix(c, [86, 98, 58], smooth(.55, .85, waves(seed + 4, 1, 6)) * .45)
    eyes = np.zeros((S, S))
    rng = np.random.default_rng(seed)
    for _ in range(9):
        cx, cy, r = rng.random(), rng.random(), rng.uniform(.018, .04)
        dx, dy = (xx - cx + .5) % 1 - .5, ((yy - cy + .5) % 1 - .5) * 2
        d = np.hypot(dx / 1.5, dy) / r
        eyes = np.maximum(eyes, np.exp(-(d - 1) ** 2 * 9) + .7 * np.exp(-d * d * 3))
    c = mix(c, [52, 45, 38], np.clip(eyes, 0, 1) * .75)
    c *= (.90 + .20 * grain)[..., None]
    write(name, c, .5 + .18 * (rides - .5) + .10 * (soft - .5) + .22 * eyes + .05 * grain, .80 + .12 * grain, 5.0)


def spruce(name, seed, warm):
    """Écailles minces empilées, plus hautes que larges : chacune à son niveau, l'ombre ne marque que les bords qui se soulèvent."""
    a, ta = plates(seed, 17, 15, .05)
    b, tb = plates(seed + 3, 31, 30, .03)
    e, te = plates(seed + 13, 60, 64, .015)
    grain, big = waves(seed + 5, 50, 400, 1, .2), waves(seed + 6, 1, 7)
    fibre = waves(seed + 10, 20, 260, 5.0, .5)
    rag = .10 + .25 * waves(seed + 9, 4, 30)
    high = .46 * ta * smooth(0, rag, a) + .30 * tb * smooth(0, .16, b) + .12 * te * smooth(0, .2, e) + .10 * fibre + .04 * grain
    high = np.clip(high / .8, 0, 1)
    fresh = smooth(.40, .12, high) * (.55 + .6 * waves(seed + 12, 3, 20))
    c = mix([96, 82, 70], [134, 120, 106], np.clip(.55 * tb + .35 * ta + .5 * (fibre - .5), 0, 1))
    c = mix(c, warm, np.clip(fresh, 0, 1) * .85)
    lichen = smooth(.58, .80, big * .6 + waves(seed + 7, 12, 70) * .4)
    c = mix(c, [120, 128, 100], lichen * .45 * smooth(.3, .6, high))
    c *= (.84 + .32 * grain)[..., None]
    write(name, c, high, .92 - .06 * high, 6.0)


if __name__ == "__main__":
    import sys
    only = sys.argv[1:]
    if "sapin" in only:
        spruce("sapin_a2", 11, [98, 62, 44])
        spruce("sapin_b2", 15, [92, 60, 44])
        sys.exit()
    oak("chene_a2", 3, [134, 118, 98], [44, 34, 27], [88, 98, 48])
    oak("chene_a", 4, [134, 118, 98], [44, 34, 27], [88, 98, 48])
    beech("chene_b", 7)
    spruce("sapin_a2", 11, [98, 62, 44])
    spruce("sapin_b2", 15, [92, 60, 44])
