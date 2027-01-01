"""Sol de la place du village : boue, ornières, flaques. Sortie : assets/textures/village_sol.png (RV : pente, B : hauteur, A : boue)."""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, distance_transform_edt, zoom
from scipy.interpolate import splprep, splev

N, SIZE = 2048, 48.0
PX = SIZE / N
rng = np.random.default_rng(3)
ax = (np.arange(N) + .5) * PX - SIZE / 2
X, Z = np.meshgrid(ax, ax)          # image[z, x]


def noise(metres, seed):
    n = max(2, int(SIZE / metres)) + 3
    a = np.random.default_rng(seed).normal(size=(n, n))
    return zoom(a, N / (n - 3), order=3)[:N, :N]


def dist(points, side=0.0, wob=0.0):
    """Distance au tracé (décalé de `side` mètres)."""
    p = np.array(points, float)
    (x, z), _ = splev(np.linspace(0, 1, 5000), splprep(p.T, s=0)[0]), 0
    dx, dz = np.gradient(x), np.gradient(z)
    l = np.hypot(dx, dz)
    side = side + wob * np.sin(np.cumsum(l) * 1.3 + side)
    x, z = x - dz / l * side, z + dx / l * side
    m = np.ones((N, N), bool)
    i, j = ((z + SIZE / 2) / PX).astype(int), ((x + SIZE / 2) / PX).astype(int)
    ok = (i >= 0) & (i < N) & (j >= 0) & (j < N)
    m[i[ok], j[ok]] = False
    return distance_transform_edt(m) * PX


TRACKS = [[(-3, -23.5), (-.8, -14), (-.9, -6), (-3.0, 0), (-3.0, 6), (-2, 13), (-5, 23.5)],
          [(3, -23.5), (1.2, -13), (-.6, -7), (-2.9, -3.4), (-9, -4.6), (-23.5, -6)],
          [(-.5, -12), (1.2, -5.5), (3.6, 0), (4.4, 6), (10, 9.3), (23.5, 9)],
          [(-.2, -9), (2.2, -4.5), (5.0, -3.8), (12, -6), (23.5, -7)]]
h = noise(3.0, 1) * .010 + noise(.9, 2) * .006 + noise(.3, 4) * .0035
mud = np.exp(-(np.hypot(X / 9.5, (Z - 1) / 12.5) ** 4))
along = noise(1.6, 9)
for k, t in enumerate(TRACKS):
    depth = [.075, .065, .050, .04][k]
    for s in (-.62, .62):
        for q in range(2):       # deux passages presque au même endroit
            d = dist(t, s + (q - .5) * .17 * (k + 1) ** .5, .05)
            deep = depth * (.75 + .3 * along) * (1 if q else .6)
            h -= np.clip(deep, .01, .12) * np.exp(-(d / .085) ** 4)
            h += .030 * np.exp(-((d - .17) / .065) ** 2)
            # Empreinte des clous de la roue.
    mid = dist(t)
    mud = np.maximum(mud, np.exp(-(mid / 1.9) ** 4))
# Cuvettes où l'eau reste.
for x, z, a, b, r in [(1.7, -7.6, 1.5, .8, .3), (-2.6, -6.2, 1.5, .6, -.5), (-.1, -3.6, 1.0, .45, .8), (-3.9, -1.2, 1.2, .55, .2), (-4.9, 1.9, .9, .5, .9), (2.9, 2.0, .8, .4, 1.2), (-2.0, 9.5, 1.4, .6, .1), (4.8, -5.3, .8, .5, 0), (.4, -11.5, 1.7, .7, .2), (-5.6, -4.3, 1.2, .5, -.2)]:
    u, v = (X - x) * np.cos(r) + (Z - z) * np.sin(r), -(X - x) * np.sin(r) + (Z - z) * np.cos(r)
    h -= .060 * np.exp(-((u / a) ** 2 + (v / b) ** 2) ** 1.5)
# Pas et sabots.
for i in range(2600):
    x, z = rng.normal(0, 5.5), rng.normal(-1, 7)
    i0, j0 = int((z + SIZE / 2) / PX), int((x + SIZE / 2) / PX)
    if not (20 < i0 < N - 20 and 20 < j0 < N - 20):
        continue
    w = np.s_[i0 - 10:i0 + 10, j0 - 10:j0 + 10]
    a = rng.uniform(0, 6.28)
    u, v = (X[w] - x) * np.cos(a) + (Z[w] - z) * np.sin(a), -(X[w] - x) * np.sin(a) + (Z[w] - z) * np.cos(a)
    q = (u / .13) ** 2 + (v / .055) ** 2
    h[w] += -.022 * np.exp(-q ** 2) + .010 * np.exp(-((q - 1.9) / .8) ** 2)
h *= np.clip(mud * 1.3, .15, 1)
h = gaussian_filter(h, .7)
mud = np.clip(mud + noise(1.4, 7) * .13, 0, 1)
gz, gx = np.gradient(h, PX)
out = np.stack([.5 - gx * .5, .5 - gz * .5, h / .30 + .6, mud], 2)
print("hauteur", h.min().round(3), h.max().round(3), "eau", round(float((h < -.056).mean() * SIZE * SIZE), 1), "m²")
Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets/textures/village_sol.png"))
