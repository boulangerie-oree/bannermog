"""Peinture des visages dans l'atlas du corps : barbe, sourcils, racine des cheveux (visage_poil), lèvres et rougeurs (visage_teint).
Chaque pixel connaît sa place sur la tête neutre : les traits suivent donc toutes les formes de visage. Usage : ~/bl/bin/python tools/make_face.py"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import charkit
from make_textures import noise, save
from PIL import Image
N = 2048
try:
    charkit.Body(None, {}, 1.7)
except AttributeError:
    pass      # seul le maillage neutre nous intéresse
V, vt, faces = charkit.Body.src
eye = V[[c[0] for f in faces["helper-l-eye"] for c in f]].mean(0)
P = np.full((N, N, 3), np.nan)
for f in faces["body"]:
    q = V[[c[0] for c in f]]
    if q[:, 1].mean() < eye[1] - 2.2:
        continue
    t = vt[[c[1] for c in f]] * N - .5
    for tri in ((0, 1, 2), (0, 2, 3))[:len(f) - 2]:
        a, b, c = t[list(tri)]
        x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int) - 1
        x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 2
        x, y = np.meshgrid(np.arange(max(x0, 0), min(x1, N)), np.arange(max(y0, 0), min(y1, N)))
        det = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(det) < 1e-9 or not x.size:
            continue
        u = ((x - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (y - a[1])) / det
        v = ((b[0] - a[0]) * (y - a[1]) - (x - a[0]) * (b[1] - a[1])) / det
        pad = 1.5 / max(1, abs(det) ** .5)
        ok = (u > -pad) & (v > -pad) & (u + v < 1 + pad)
        P[y[ok], x[ok]] = ((1 - u - v)[..., None] * q[tri[0]] + u[..., None] * q[tri[1]] + v[..., None] * q[tri[2]])[ok]
p = P - eye * [0, 1, 1]
x, y, z = np.abs(p[..., 0]), p[..., 1], p[..., 2]
skull = V[[c[0] for f in faces["body"] for c in f]]
skull = skull[skull[:, 1] > eye[1] + .3]
mid = (skull[:, 2].min() + skull[:, 2].max()) / 2 - eye[2]
step = lambda a, b, t: (lambda s: s * s * (3 - 2 * s))(np.clip((t - a) / (b - a), 0, 1))
curve = lambda at, xs, ys: np.interp(at, xs, ys)
big = noise(N, 1.4, 21, 3)
pick = lambda a, b, n: n[(np.nan_to_num(b) * 1.0).astype(int) % N, (np.nan_to_num(a) * 1.0).astype(int) % N]
# Poils : bruit très étiré, lu en coordonnées de la tête (angle autour du crâne, hauteur).
turn = np.arctan2(p[..., 0], z - mid)
g = np.random.default_rng(5).normal(size=(N, N))
fy, fx = np.meshgrid(np.fft.fftfreq(N), np.fft.fftfreq(N), indexing="ij")
g = np.fft.ifft2(np.fft.fft2(g) * np.exp(-(fy * 95) ** 2 - (fx * 5) ** 2)).real
g = np.clip(g / g.std() / 4 + .5, 0, 1)
down = pick(turn * 1250 + y * 90, y * 560, g)
wave = (pick(turn * 90, y * 90, big) - .5) * 2

# Barbe : favoris, joues, moustache, menton, haut du cou.
top = curve(x, [0, .07, .22, .30, .40, .52, .62, .68, .9], [-.47, -.49, -.50, -.60, -.60, -.50, -.34, -.12, -.05])
side = step(.72, .46, z - mid)
top = np.maximum(top, -.06) * side + top * (1 - side)
beard = step(-.02, .13, top - y + .05 * wave) * step(mid - .05, mid + .16, z + .04 * wave) * step(-1.62, -1.22, y + .1 * wave)
beard *= 1 - .55 * np.exp(-(x / .10) ** 2 - ((y + .50) / .05) ** 2)                      # gouttière sous le nez
beard *= 1 - .7 * np.exp(-((x - .20) / .06) ** 2 - ((y + .83) / .05) ** 2)               # creux sous la lèvre
up_lip = curve(x, [0, .04, .08, .15, .20, .245, .26], [-.607, -.600, -.592, -.612, -.637, -.668, -.68])
low_lip = curve(x, [0, .05, .13, .19, .245, .26], [-.795, -.790, -.768, -.738, -.69, -.68])
lips = step(-.012, .014, np.minimum(up_lip - y, y - low_lip)) * step(.262, .235, x) * (z > -.25)
beard *= 1 - step(-.030, .004, np.minimum(up_lip - y, y - low_lip)) * (x < .27)
# Sourcils.
arc = .158 + .045 * np.sin(np.pi * np.clip((x - .11) / .38, 0, 1) ** 1.25) - .035 * np.clip((x - .11) / .38, 0, 1)
t = np.clip((x - .11) / .38, 0, 1)
brow = step(.050 * (1 - .55 * t), .008, np.abs(y - arc)) * step(.10, .16, x) * step(.53, .44, x) * (z > -.5)
# Racine des cheveux : même plan de coupe que hair(), tempes et nuque fondues.
edge = .62 * (y - .36) - .78 * (z - mid - .60)
scalp = step(-.30, -.03, edge + .09 * wave) * step(-.85, -.45, y + .06 * wave)
ear = (np.abs(p[..., 0]) > .76) & (y < .12) & (y > -.65)
scalp, beard = np.where(ear, 0, scalp), np.where(ear, 0, beard)
hairs = .42 + .58 * down
blank = lambda a: np.nan_to_num(np.where(np.isfinite(p[..., 0]), a, 0))
save("visage", "poil", blank(np.stack([beard * hairs, brow * (.5 + .5 * down), scalp * hairs], 2).transpose(2, 0, 1)).transpose(1, 2, 0))
# Rougeurs : pommettes, nez, oreilles, menton ; creux plus froids autour des yeux.
blob = lambda cx, cy, rx, ry: np.exp(-((x - cx) / rx) ** 2 - ((y - cy) / ry) ** 2) * (z > -.75)
flush = np.clip(.75 * blob(.42, -.28, .20, .17) + .8 * blob(0, -.36, .14, .13) + .35 * blob(0, -.98, .16, .10) + .6 * ear, 0, 1) * (.75 + .5 * (big - .5))
shade = np.clip(.8 * blob(.28, -.13, .15, .06) + .5 * blob(.17, .03, .06, .08), 0, 1)
save("visage", "teint", blank(np.stack([lips, flush, shade], 2).transpose(2, 0, 1)).transpose(1, 2, 0))
