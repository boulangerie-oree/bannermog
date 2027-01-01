"""Textures calculées (pas de photo) : mailles rivetées, peau, emblèmes des armées. Usage : python tools/make_textures.py"""
import math, os
import numpy as np
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "")


def noise(n, beta, seed, lo=0.0):
    """Bruit en 1/f^beta, raccordable, entre 0 et 1."""
    r = np.random.default_rng(seed)
    f = np.hypot(*np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n))
    f[0, 0] = 1
    a = np.fft.ifft2(np.fft.fft2(r.normal(size=(n, n))) * np.where(f > lo, f ** (-beta), 0)).real
    return np.clip((a - a.mean()) / a.std() / 5 + .5, 0, 1)


def save(name, kind, a):
    Image.fromarray(np.clip(a * 255, 0, 255).astype(np.uint8)).save(OUT + f"{name}_{kind}.jpg", quality=92)


def normal(h, k):
    dx, dy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k, (np.roll(h, 1, 0) - np.roll(h, -1, 0)) * k
    n = np.stack([-dx, -dy, np.ones_like(h)], 2)
    return n / np.linalg.norm(n, axis=2, keepdims=True) * .5 + .5


def mail(n=1024, cols=12):
    p = n / cols
    rows = cols * 2
    q = n / rows
    y, x = np.mgrid[0:n, 0:n].astype(np.float64)
    H = np.full((n, n), -1.0)
    r, w = p * .47, p * .105
    for s in range(rows):
        cy = (s + .5) * q
        off = .5 * p * (s % 2)
        dy = (y - cy + n / 2) % n - n / 2
        for o in (0.0,):
            dx = (x - off + p / 2) % p - p / 2
            # Anneau penché, une rangée sur deux dans l'autre sens.
            d = np.abs(np.hypot(dx, dy * 1.02) - r)
            z = np.sqrt(np.clip(1 - (d / w) ** 2, 0, 1)) * w + dy * .34 * (1 if s % 2 else -1) * .0 + dx * .30 * (1 if s % 2 else -1)
            H = np.where(d < w, np.maximum(H, z), H)
    gap = H <= -1.0 + 1e-6
    H = np.where(gap, -p * .22, H)
    t = np.clip((H + p * .22) / (p * .46), 0, 1)
    wear = noise(n, 1.3, 3)
    save("mailles", "couleur", np.stack([(.20 + .62 * t ** 1.3) * (.8 + .4 * wear) * c for c in (.98, 1.0, 1.04)], 2))
    save("mailles", "relief", normal(H, .55))
    save("mailles", "orm", np.stack([.25 + .75 * t, .35 + .25 * wear, np.where(gap, .1, .85)], 2))


def skin(n=1024):
    big, mid, pore = noise(n, 1.8, 7), noise(n, 1.1, 8, 6), noise(n, .35, 9, 60)
    red = noise(n, 1.6, 10, 2)
    v = .80 + .22 * (big - .5) + .22 * (mid - .5) + .12 * (pore - .5)
    save("peau", "couleur", np.stack([v * (1 + .10 * (red - .5)), v * (1 - .22 * (red - .5)), v * (1 - .22 * (red - .5))], 2))
    save("peau", "relief", normal(pore * .5 + mid * 1.6, 2.2))
    save("peau", "orm", np.stack([np.ones((n, n)), .48 + .3 * (pore - .5) + .3 * (mid - .5), np.zeros((n, n))], 2))


def split_crown(x, y):
    """La Couronne Fendue : une couronne à trois pointes, brisée en deux moitiés décalées."""
    crack = .07 * np.where((y * 3.1) % 1 < .5, (y * 3.1) % 1, 1 - (y * 3.1) % 1) * 4 - .07
    y2 = y - np.where(x > crack, .09, -.07)
    ax = np.abs(x)
    base = (y2 > -.66) & (y2 < -.44) & (ax < .78)
    edge = .80 + .10 * np.clip(y2 + .36, 0, 1)
    top = np.maximum(.72 - 2.1 * np.abs(ax - .82 + .04), .86 - 2.3 * ax)
    body = (y2 > -.36) & (ax < edge) & (y2 < np.maximum(top, -.12))
    beads = (np.hypot(ax - .78, y2 - .80) < .10) | (np.hypot(ax, y2 - .93) < .10)
    return (base | body | beads) & (np.abs(x - crack) > .045)


def oath_ring(x, y):
    """Le Fer-Serment : un anneau de chaîne fermé par deux chevrons."""
    r = np.hypot(x, y)
    chev = [(np.abs(y - c + np.abs(x) * .8) < .12) & (np.abs(x) < .46) for c in (.55, .18, -.19)]
    return ((r > .74) & (r < .95)) | chev[0] | chev[1] | chev[2]


def purse(x, y):
    """Les bandits du Percepteur : une pièce percée, entaillée."""
    r = np.hypot(x, y)
    return (r < .85) & ~((np.abs(x) < .2) & (np.abs(y) < .2)) & ~((r > .60) & (r < .68)) & ~((np.abs(x - y * .5) < .05) & (y > .2))


if __name__ == "__main__":
    mail()
    skin()
    n = 1024
    y, x = np.mgrid[0:n, 0:n]
    wear = noise(n, .9, 21, 8)
    for name, f in {"couronne": split_crown, "anneau": oath_ring, "piece": purse}.items():
        a = f((x + .5) / n * 2 - 1, 1 - (y + .5) / n * 2).astype(float) * (wear > .22)
        im = Image.fromarray((a * 255).astype(np.uint8)).resize((256, 256), Image.LANCZOS)
        Image.merge("LA", (Image.new("L", im.size, 255), im)).convert("RGBA").save(OUT + f"embleme_{name}.png")
