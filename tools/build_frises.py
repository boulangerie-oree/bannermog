"""Frises peintes des hommes-taureaux. Usage : ~/bl/bin/python tools/build_frises.py
Une seule image, huit bandes l'une sous l'autre, chacune se répète à l'infini en largeur. tools/build_jarres.py pose ces bandes sur les pots.
0 terre nue, 1 taureaux qui courent, 2 dédale, 3 vagues d'émail, 4 soleils cornus, 5 écailles d'émail, 6 chevrons, 7 émail noir à filets."""
import os
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")
W, H, S = 2048, 256, 2
CLAY, BLACK, CREAM, BLUE, RED, OCHRE = [np.array(c, float) for c in ((184, 97, 56), (34, 26, 28), (236, 214, 172), (30, 142, 146), (150, 42, 28), (216, 150, 60))]
DEEP = np.array((14, 84, 104), float)
rng = np.random.default_rng(5)
X, Y = np.meshgrid((np.arange(W * S) + .5) / S, (np.arange(H * S) + .5) / S)     # pixels, y vers le bas


def noise(s, sy=None):
    n = gaussian_filter(rng.normal(size=X.shape), (s if sy is None else sy, s), mode="wrap")
    return n / n.std()


def cap(px, py, a, b, r0, r1=None):
    r1 = r0 if r1 is None else r1
    dx, dy = b[0] - a[0], b[1] - a[1]
    t = np.clip(((px - a[0]) * dx + (py - a[1]) * dy) / (dx * dx + dy * dy), 0, 1)
    return np.hypot(px - a[0] - t * dx, py - a[1] - t * dy) - (r0 + (r1 - r0) * t)


def bull(px, py):
    """Taureau au galop, tourné vers la droite. Repère : 0 à 512 en x, 0 à 256 en y."""
    line = lambda P, r: np.min([cap(px, py, P[i], P[i + 1], r[i], r[i + 1]) for i in range(len(P) - 1)], 0)
    d = line([(118, 112), (200, 108), (268, 98), (322, 104)], [33, 31, 42, 36])        # corps, garrot haut
    d = np.minimum(d, line([(322, 100), (368, 120), (392, 150)], [34, 25, 12]))         # cou, tête baissée
    for P in ([(120, 124), (84, 158), (98, 190), (58, 214)], [(138, 130), (128, 168), (150, 194), (120, 222)], [(300, 130), (344, 166), (330, 196), (372, 214)], [(282, 134), (300, 174), (284, 200), (318, 226)]):
        d = np.minimum(d, line(P, [22, 11, 7, 7]))
    tail = [(92 - 74 * t, 100 - 62 * np.sin(t * 2.6)) for t in np.linspace(0, 1, 9)]
    d = np.minimum(d, line(tail, [7, 5, 4, 4, 4, 4, 6, 9, 4]))
    horn = [(372 + 70 * np.sin(t * 2.2), 108 - 84 * t ** .9) for t in np.linspace(0, 1, 9)]
    d = np.minimum(d, line(horn, list(np.linspace(10, 2, 9))))
    horn2 = [(352 + 52 * np.sin(t * 2.4), 88 - 62 * t) for t in np.linspace(0, 1, 9)]
    d = np.minimum(d, line(horn2, list(np.linspace(9, 2, 9))))
    eye = np.hypot(px - 374, py - 126) - 4.5
    marks = np.minimum(np.abs(np.hypot(px - 262, py - 100) - 21) - 3.2, np.hypot(px - 262, py - 100) - 8)     # soleil peint sur l'épaule
    marks = np.minimum(marks, np.abs(np.hypot(px - 138, py - 112) - 15) - 3)
    return d, np.minimum(eye, marks)


def put(img, d, col, soft=.7, wob=None):
    a = np.clip(.5 - (d + (0 if wob is None else wob)) / soft / 2, 0, 1)[..., None]
    img[:] = img * (1 - a) + col * a
    return a[..., 0]


def tri(x, p):
    return np.abs((x / p) % 1 * 2 - 1)


def frames(img, gl, col=BLACK, w=7, inset=10, wob=None):
    for y in (inset, H - inset):
        gl[:] = np.maximum(gl, put(img, np.abs(Y - y) - w / 2, col, wob=wob))


rows, glaze = [], []
for k in range(8):
    wob = noise(5) * .8 + noise(18) * 1.1
    img = np.broadcast_to(CLAY, X.shape + (3,)).copy(); g = np.zeros(X.shape)
    if k == 0:
        for y, w in ((24, 4), (36, 2), (H - 30, 3)):
            put(img, np.abs(Y - y) - w / 2, CLAY * .62, wob=wob)
    elif k == 1:
        put(img, np.abs(Y - 128) - 112, CREAM * [1, .97, .9], wob=wob)
        for i in range(4):
            px = (X - i * 512 + 1024) % W - 1024 + 512 * 0
            d, e = bull(np.where(px < -100, px + W, px) - 10, Y + (4 if i % 2 else 0))
            c = [BLACK, RED, BLACK, RED][i]
            g = np.maximum(g, put(img, d, c, wob=wob * .6)); put(img, e, CREAM)
            sx, sy = i * 512 + 484, 74
            dx = (X - sx + W / 2) % W - W / 2; r = np.hypot(dx, Y - sy); a = np.arctan2(Y - sy, dx)
            g = np.maximum(g, put(img, r - 15, OCHRE)); put(img, np.maximum(np.abs(r - 26) - 6, np.abs((a / (np.pi / 6) % 1) - .5) * 14 - 2.6), OCHRE)
        for i in range(0, 128):    # touffes d'herbe au pied
            x = i * 16; dx = (X - x + W / 2) % W - W / 2
            put(img, np.maximum(np.abs(dx - (236 - Y) * .25 * np.sin(i * 2.3)) - np.clip((Y - 214) * .10, 0, 3), 214 + 8 * np.sin(i * 1.7) - Y), BLUE * .9)
        frames(img, g, wob=wob)
    elif k == 2:
        put(img, np.abs(Y - 128) - 106, BLACK, wob=wob); g += (np.abs(Y - 128) < 106)
        u = (X % 256) / 256 * 8; v = (Y - 32) / 192 * 6          # dédale : une clé carrée par 256 px
        L = [(0, 5.5), (0, .5), (6.5, .5), (6.5, 4.2), (2.2, 4.2), (2.2, 2.3), (4.6, 2.3)]
        d = np.min([cap(u, v, L[i], L[i + 1], .36) for i in range(6)] + [cap(u, v, (0, 5.5), (8, 5.5), .36), cap(u, v, (8, 5.5), (8, .5), .36)], 0)
        put(img, d * 30, CREAM, wob=wob)
        frames(img, g, RED, 9, 12, wob)
    elif k == 3:
        put(img, np.abs(Y - 128) - 114, CREAM, wob=wob)
        for j, c in enumerate((BLUE, DEEP)):
            y0 = 120 + 62 * j; x = X + 64 * j
            crest = y0 + 34 * np.cos(x / 128 * 2 * np.pi)
            a = put(img, np.where(Y > crest, -9., crest - Y), c, 1.2, wob); g = np.maximum(g, a)
            cx = (x % 128) - 64; cy = Y - (y0 - 30)                # la crête s'enroule
            r = np.hypot(cx, cy); th = np.arctan2(cy, cx)
            g = np.maximum(g, put(img, r - 30, c, wob=wob)); put(img, np.maximum(np.abs(((r - th * 2.4 + 20) % 15) - 7.5) - 2.3, r - 25), CREAM)
        frames(img, g, BLACK, 6, 9, wob)
    elif k == 4:
        put(img, np.abs(Y - 128) - 114, RED, wob=wob)
        px = X % 256 - 128; r = np.hypot(px, Y - 104); a = np.arctan2(Y - 104, px)
        put(img, np.maximum(np.abs(r - 66) - 15, np.abs((a / (np.pi / 10) % 1) - .5) * 30 - 8 + (r - 66) * .25), OCHRE, wob=wob)
        put(img, r - 44, CREAM, wob=wob); put(img, np.abs(r - 34) - 3, RED); g = np.maximum(g, put(img, r - 20, BLUE, wob=wob))
        q = np.abs(px)                                              # deux cornes qui portent le soleil
        for s in range(9):
            t0, t1 = s / 9, (s + 1) / 9; f = lambda t: (10 + 100 * np.sin(t * 1.75), 204 - 128 * t ** 1.7)
            g = np.maximum(g, put(img, cap(q, Y, f(t0), f(t1), 15 - 13 * t0, 15 - 13 * t1), BLACK, wob=wob * .5))
        frames(img, g, CREAM, 6, 10, wob)
    elif k == 5:
        put(img, Y * 0 - 9, DEEP); g += 1
        for j in range(-1, 6):
            y0 = j * 51.2; cx = ((X + (j % 2) * 32) % 64) - 32
            d = np.maximum(np.hypot(cx, (Y - y0 - 20) * .92) - 34, y0 - Y)
            shade = BLUE * (1.12 - .5 * np.clip((Y - y0) / 60, 0, 1))[..., None] * (1 + .10 * np.sin(np.floor((X + (j % 2) * 32) / 64) * 7.1 + j * 3)[..., None])
            a = np.clip(.5 - (d + wob * .4) / 1.4, 0, 1)[..., None]; img[:] = img * (1 - a) + CREAM * .9 * a
            a = np.clip(.5 - (d + 5 + wob * .4) / 1.4, 0, 1)[..., None]; img[:] = img * (1 - a) + shade * a
    elif k == 6:
        put(img, np.abs(Y - 128) - 112, CREAM, wob=wob)
        for o, c, w in ((-44, BLACK, 15), (0, RED, 17), (44, BLUE, 15)):
            g = np.maximum(g, put(img, np.abs(Y - 128 - o - 46 * (tri(X, 128) - .5)) - w, c, wob=wob))
        frames(img, g, BLACK, 7, 12, wob)
    else:
        put(img, np.abs(Y - 128) - 120, BLACK, wob=wob); g += 1
        for y, w in ((40, 5), (54, 2), (202, 2), (216, 5)):
            put(img, np.abs(Y - y) - w / 2, CREAM, wob=wob)
    # Filets du tour, terre, usure : l'émail s'écaille par plaques et laisse voir la terre.
    turn = .05 * np.sin(Y * .55 + noise(60) * .8) + .035 * noise(3)[..., ] + .05 * noise(40)
    chip = np.clip((noise(7) + .8 * noise(26) - 2.35) * 3, 0, 1)
    img = img * (1 - chip[..., None]) + CLAY * .92 * chip[..., None]; g = np.clip(g, 0, 1) * (1 - chip)
    img = img * (1 + turn[..., None] * (1 - .55 * g[..., None]))
    craze = np.abs(noise(9)) < .035                                  # craquelures de l'émail
    img = img * (1 - .22 * (g * craze)[..., None])
    down = lambda a: a.reshape(H, S, W, S, -1).mean((1, 3))
    rows.append(down(img)); glaze.append(down(g)[..., 0])
img = np.clip(np.concatenate(rows), 0, 255).astype(np.uint8)
g = np.concatenate(glaze)
Image.fromarray(img).save(os.path.join(OUT, "frises_couleur.png"))
orm = np.stack([np.ones_like(g), .88 - .66 * g, np.zeros_like(g)], 2)
Image.fromarray((orm * 255).astype(np.uint8)).save(os.path.join(OUT, "frises_orm.png"))
if len(sys.argv) > 1:
    Image.fromarray(img[:, :1024]).save(sys.argv[1], quality=85)
