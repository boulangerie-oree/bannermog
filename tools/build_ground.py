"""Sol des villages (place, gue, hauts) : boue, ornières, flaques. Sortie : assets/textures/village_sol[_plan].png (RV : pente, B : hauteur, A : boue)."""
import os
import sys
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
    (x, z), _ = splev(np.linspace(0, 1, 5000), splprep(p.T, s=0, k=min(3, len(p) - 1))[0]), 0
    dx, dz = np.gradient(x), np.gradient(z)
    l = np.hypot(dx, dz)
    side = side + wob * np.sin(np.cumsum(l) * 1.3 + side)
    x, z = x - dz / l * side, z + dx / l * side
    m = np.ones((N, N), bool)
    i, j = ((z + SIZE / 2) / PX).astype(int), ((x + SIZE / 2) / PX).astype(int)
    ok = (i >= 0) & (i < N) & (j >= 0) & (j < N)
    m[i[ok], j[ok]] = False
    return distance_transform_edt(m) * PX


PLANS = {
    "place": dict(tracks=[[(-3, -23.5), (-.8, -14), (-.9, -6), (-3.0, 0), (-3.0, 6), (-2, 13), (-5, 23.5)],
                          [(3, -23.5), (1.2, -13), (-.6, -7), (-2.9, -3.4), (-9, -4.6), (-23.5, -6)],
                          [(-.5, -12), (1.2, -5.5), (3.6, 0), (4.4, 6), (10, 9.3), (23.5, 9)],
                          [(-.2, -9), (2.2, -4.5), (5.0, -3.8), (12, -6), (23.5, -7)]],
                  yard=[(0, 1, 9.5, 12.5)], pools=[(1.7, -7.6, 1.5, .8, .3), (-2.6, -6.2, 1.5, .6, -.5), (-.1, -3.6, 1.0, .45, .8), (-3.9, -1.2, 1.2, .55, .2), (-4.9, 1.9, .9, .5, .9), (2.9, 2.0, .8, .4, 1.2), (-2.0, 9.5, 1.4, .6, .1), (4.8, -5.3, .8, .5, 0), (.4, -11.5, 1.7, .7, .2), (-5.6, -4.3, 1.2, .5, -.2)]),
    "gue": dict(tracks=[[(-2, -23.5), (-.4, -14), (-.3, -6), (-1.0, 1), (-1.1, 6), (-.9, 11), (-1.4, 16), (-3, 23.5)],
                        [(-.4, -9), (2.3, -5.0), (5.2, -2.6), (6.0, 0), (6.0, 4)], [(6.0, 9), (6.0, 13), (3, 15.2), (-.8, 14.2)],
                        [(-.5, -12), (3.5, -10.6), (12, -9.9), (23.5, -11)], [(6, 13), (10, 12.8), (23.5, 11)]],
                yard=[(.5, -5, 5.5, 7.5), (-.5, 11, 4.5, 3.0), (-6.2, 2, 2.4, 2.2)],
                pools=[(1.7, -8.6, 1.3, .7, .3), (-2.3, -6.8, 1.3, .5, -.5), (.1, -2.6, 1.0, .45, .8), (-.5, 10.2, 1.2, .5, .2), (-.6, -13, 1.4, .6, .1)],
                stream=[(-24, 8.6), (-14, 6.9), (-6, 6.2), (0, 6.0), (6, 6.0), (13, 5.2), (24, 1.5)]),
    "camp": dict(tracks=[[(1, -23.5), (.2, -14), (0, -7), (.2, -3), (2.4, 1), (3.0, 5), (1.2, 8.6), (.6, 12)],
                         [(.1, -4), (-1.6, -1), (-2.6, 2), (-3.4, 5.5), (-1.2, 8.4), (.5, 9.5)], [(.3, -12), (6, -13), (14, -12), (23.5, -14)]],
                 yard=[(0, 4, 8.5, 8), (-7, 1.6, 2.6, 2.4), (0, -7, 3, 3)],
                 pools=[(1.6, -2.2, 1.1, .5, .3), (-3.2, -1.4, .9, .45, -.5), (4.2, 5.6, .9, .4, .8), (-.8, -9.6, 1.5, .6, .1)]),
    # Chez les elfes : des sentiers doux, ni roues ni bourbier.
    "elfe": dict(ruts=.12, wide=1.35, feet=900,
                 tracks=[[(0, -23.5), (-.4, -14), (0, -6), (-1.7, -.5), (-2.9, 4), (-1.8, 9), (0, 13), (0, 18)], [(0, -5), (2.3, -.5), (3.0, 4), (1.9, 9), (.2, 12.5)],
                         [(-2.6, 2), (-5, 1.4), (-7, 1.2)], [(-2.0, 8.6), (-4.6, 9.4), (-7.5, 10.4)], [(2.6, 6.5), (5, 7.4), (7.5, 8.2)]],
                 yard=[(0, 4.2, 3.2, 3.2), (-6.6, 1.4, 1.8, 1.8), (5.2, 2, 1.6, 1.6)], pools=[]),
    # Chez les nains : un parvis de dalles usées, droit vers le bourdon, des chariots lourds.
    "nain": dict(ruts=.55, wide=1.6, feet=1500,
                 tracks=[[(0, -23.5), (0, -14), (0, -6), (-1.9, -.5), (-2.8, 4), (-1.9, 9), (0, 13), (0, 17)], [(0, -5), (2.2, -.5), (2.8, 4), (1.9, 9), (.2, 12.5)],
                         [(-2.6, 2), (-5, 1.4), (-7, 1.2)], [(-2.2, 8.4), (-4.8, 9.8), (-7.0, 10.6)], [(2.6, 6.5), (5, 7.6), (7.2, 8.4)]],
                 yard=[(0, 4.2, 3.6, 3.6), (-6.6, 1.4, 2.0, 2.0), (5.2, 2, 1.8, 1.8), (0, 14.5, 4.0, 2.6)], pools=[]),
    # Chez les gnomes : un seul chemin qui s'enroule autour de la fontaine, des sentiers de petits pieds.
    "gnome": dict(ruts=.16, wide=1.45, feet=1900,
                  tracks=[[(0, -23.5), (.3, -14), (0, -6), (-2.2, -.6), (-3.3, 3.6), (-1.9, 7.6), (1.6, 8.2), (3.3, 5.0), (2.3, 1.7), (-.4, 1.4)], [(.1, -5), (2.6, -1.4), (4.6, 2.4), (4.3, 7.0), (1.4, 11.0), (0, 14), (.3, 17)],
                          [(-3.2, 2), (-5, 1.4), (-7, 1.2)], [(-2.6, 6.8), (-5.0, 8.8), (-7.4, 10.0)], [(4.3, 6.5), (6.4, 8.0), (8.0, 8.6)]],
                  yard=[(0, 4.4, 3.8, 3.8), (-6.6, 1.4, 1.9, 1.9), (5.2, 2, 1.7, 1.7), (.6, 15.0, 5.0, 2.2)], pools=[]),
    # Chez les morts-vivants : une allée droite vers la Mère-Veille, usée par des pas traînants.
    "mort": dict(ruts=.20, wide=1.55, feet=2100,
                 tracks=[[(0, -23.5), (0, -14), (0, -6), (-2.1, -.8), (-2.9, 4.2), (-1.9, 9), (0, 12.5), (0, 17)], [(0, -5), (2.3, -.8), (2.9, 4.2), (1.9, 9), (.2, 12)],
                         [(-2.6, 2), (-5, 1.4), (-7, 1.2)], [(-2.4, 8.0), (-5.2, 9.4), (-7.6, 10.4)], [(2.6, 6.5), (5.2, 7.8), (7.8, 8.6)]],
                 yard=[(0, 4.4, 3.5, 3.5), (-6.6, 1.4, 1.9, 1.9), (5.2, 2, 1.7, 1.7), (0, 14.5, 4.4, 2.4)], pools=[]),
    # Chez les hommes-taureaux : un large anneau de terre battue par les sabots, une rampe vers la gueule du Grand Four.
    "taureau": dict(ruts=.38, wide=1.9, feet=3600,
                    tracks=[[(0, -23.5), (.2, -14), (0, -6), (-2.3, -.8), (-3.2, 4.2), (-2.1, 9), (0, 12), (0, 15)], [(0, -5), (2.5, -.8), (3.2, 4.2), (2.1, 9), (.2, 11.5)],
                            [(-2.6, 2), (-5, 1.4), (-7, 1.2)], [(-2.4, 8.0), (-5.2, 9.0), (-8.2, 9.6)], [(2.6, 6.5), (5.2, 7.8), (8.2, 9.0)]],
                    yard=[(0, 4.4, 4.2, 4.2), (-6.6, 1.4, 2.1, 2.1), (5.2, 2, 1.9, 1.9), (0, 13.0, 5.0, 2.6), (6.0, -4.5, 2.0, 1.6)], pools=[]),
    # Chez les trolls : la rivière sort de la bouche du pont et tourne vers l'est ; autour, des pas de géants.
    "troll": dict(ruts=.30, wide=1.9, feet=3600,
                  tracks=[[(0, -23.5), (.2, -14), (0, -6), (-2.3, -.8), (-3.2, 4.2), (-3.0, 9), (-3.6, 12.5)], [(0, -5), (2.5, -.8), (3.2, 4.2), (2.1, 8), (-1.6, 9.8)],
                          [(-2.6, 2), (-5, 1.4), (-7, 1.2)], [(-2.9, 8.0), (-5.2, 8.6), (-7.6, 9.2)], [(2.6, 5.5), (5.2, 5.6), (8.6, 4.4)]],
                  yard=[(0, 4.4, 4.2, 4.2), (-6.6, 1.4, 2.1, 2.1), (5.2, 2, 1.9, 1.9), (-2.4, 10.0, 3.4, 2.4), (6.0, -4.5, 2.0, 1.6)], pools=[(1.9, -8.8, 1.2, .6, .3), (-2.2, -2.4, .9, .45, .8)],
                  stream=[(-.2, 24), (.1, 20), (.3, 16.6), (3.2, 13.6), (9, 12.6), (16, 13.6), (24, 16.5)]),
    "hauts": dict(tracks=[[(1, -23.5), (.2, -14), (-.6, -7), (-2.2, 0), (-2.0, 6), (.6, 11), (1.6, 15.5), (2.5, 23.5)],
                          [(-.3, -9), (3, -9.0), (10, -10.2), (23.5, -12)], [(-.9, -5), (2.0, -2.2), (3.6, 2), (3.4, 5.5), (.9, 8.2), (-1.4, 7.4)]],
                  yard=[(.5, 1, 4.5, 8), (-6.8, .6, 2.5, 2.2), (-5, -9.4, 2.4, 2)],
                  pools=[(-1.6, -3.6, 1.3, .6, .3), (1.3, -5.8, 1.2, .5, -.5), (-2.6, 4.0, 1.0, .5, .8), (2.4, -.3, .8, .4, 1.1), (-.1, -12, 1.5, .6, .2), (-6.3, .2, .9, .5, 0)]),
}
NAME = sys.argv[1] if len(sys.argv) > 1 else "place"
PLAN = PLANS[NAME]
TRACKS = PLAN["tracks"]
h = noise(3.0, 1) * .010 + noise(.9, 2) * .006 + noise(.3, 4) * .0035
mud = np.max([np.exp(-(np.hypot((X - x) / a, (Z - z) / b) ** 4)) for x, z, a, b in PLAN["yard"]], 0)
along = noise(1.6, 9)
for k, t in enumerate(TRACKS):
    depth = [.075, .065, .050, .04, .04][k] * PLAN.get("ruts", 1)
    for s in (-.62, .62):
        for q in range(2):       # deux passages presque au même endroit
            d = dist(t, s + (q - .5) * .17 * (k + 1) ** .5, .05)
            deep = depth * (.75 + .3 * along) * (1 if q else .6)
            h -= np.clip(deep, .01 * PLAN.get("ruts", 1), .12) * np.exp(-(d / .085) ** 4)
            h += .030 * PLAN.get("ruts", 1) * np.exp(-((d - .17) / .065) ** 2)
            # Empreinte des clous de la roue.
    mid = dist(t)
    mud = np.maximum(mud, np.exp(-(mid / PLAN.get("wide", 1.9)) ** 4))
# Cuvettes où l'eau reste.
for x, z, a, b, r in PLAN["pools"]:
    u, v = (X - x) * np.cos(r) + (Z - z) * np.sin(r), -(X - x) * np.sin(r) + (Z - z) * np.cos(r)
    h -= .060 * np.exp(-((u / a) ** 2 + (v / b) ** 2) ** 1.5)
# Pas et sabots.
for i in range(PLAN.get("feet", 2600)):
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
if "stream" in PLAN:       # lit du ruisseau, berges en pente, galets qui affleurent
    d = dist(PLAN["stream"]) + noise(1.8, 21) * .22 + noise(.5, 22) * .05
    bed = np.exp(-(d / 1.75) ** 6)
    h = h * (1 - bed) - bed * (.13 - .035 * np.clip(noise(.35, 23) - 1.2, 0, 2)) + .05 * np.exp(-((d - 2.35) / .45) ** 2)
    mud = np.maximum(mud, np.exp(-(d / 2.45) ** 8))
h = gaussian_filter(h, .7)
mud = np.clip(mud + noise(1.4, 7) * .13, 0, 1)
gz, gx = np.gradient(h, PX)
out = np.stack([.5 - gx * .5, .5 - gz * .5, h / .30 + .6, mud], 2)
print("hauteur", h.min().round(3), h.max().round(3), "eau", round(float((h < -.056).mean() * SIZE * SIZE), 1), "m²")
Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets/textures", "village_sol" + ("" if NAME == "place" else "_" + NAME) + ".png"))
