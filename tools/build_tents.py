"""Tentes de la troupe : tente de soldat, pavillon du capitaine. Usage : ~/bl/bin/python tools/build_tents.py [nom…]"""
import sys
import numpy as np
from villagekit import Model, V3, unit
from build_trees import save
from build_village import OUT


def pane(m, P, u, v, tint, flip=False, seed=0):
    """Pan de toile écrue : coutures verticales, bas sali par l'herbe mouillée, plis légers. Deux faces."""
    seam = .78 + .22 * np.clip(np.abs(u / .74 - np.round(u / .74)) / .05, 0, 1)
    low = np.clip(P[..., 1] / .55, 0, 1)
    tone = seam * (.90 + .10 * np.sin(u * 2.1 + seed) * np.sin(v * 2.7 + seed * 2))
    c = np.array(tint) * tone[..., None] * (np.array([.50, .43, .33]) * (1 - low[..., None]) + low[..., None])
    uv = np.stack([u, v], 2)
    a, b = (P[::-1], P) if flip else (P, P[::-1])
    m.grid("toile", a, uv[::-1] if flip else uv, c[::-1] if flip else c)
    n = unit(np.cross(np.gradient(a, axis=0), np.gradient(a, axis=1)))
    m.grid("toile", (a - n * .008)[::-1], (uv[::-1] if flip else uv)[::-1], (c[::-1] if flip else c)[::-1] * .62)


CANVAS = (1.0, .955, .84)
NAVY = (.16, .24, .50)


def tente(m, W=2.3, L=3.0, H=1.85):
    """Tente de soldat à deux pans, ouverte vers +z : mâts, faîtière, haubans, piquets, paillasse et sac au fond."""
    for z in (-L / 2 + .05, L / 2 - .05):
        m.log((0, -.2, z), (0, H + .14, z), .032, "chene", .62, 8)
    m.log((0, H, -L / 2 - .08), (0, H, L / 2 + .12), .026, "chene", .6, 8)
    for s in (-1, 1):
        u, v = np.meshgrid(np.linspace(0, L, 25), np.linspace(0, 1, 16), indexing="ij")
        half = W / 2
        sag = .10 * np.sin(v * np.pi) * (.6 + .4 * np.sin(u / L * np.pi)) + .012 * np.sin(u * 9) * v
        x = s * (half * v ** .96 - sag * .8)
        y = H * (1 - v) - sag * .55 + .02 - .03 * np.sin(u / L * np.pi) * (1 - v)
        P = np.stack([x, y, u - L / 2], 2)
        pane(m, P, u, v * 2.1, CANVAS, flip=s > 0, seed=s)
        for z in np.linspace(-L / 2 + .12, L / 2 - .12, 4):
            m.log((s * (half + .01), .10, z), (s * (half + .20), -.05, z), .009, "toile", .9, 5, (.9, .75, .5), bend=0)
            m.log((s * (half + .22), -.12, z), (s * (half + .17), .13, z), .016, "chene", .7, 6, bend=0)
        # Rabats de l'entrée, relevés de chaque côté.
        a, b = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, 1, 14), indexing="ij")
        wide = half * b * (1 - .62 * a)
        Q = np.stack([s * (half * b ** .96 - a * half * b * .55), H * (1 - b) + .02, L / 2 + .02 + .22 * np.sin(a * np.pi * .5) * b + .03 * np.sin(a * 11) * b], 2)
        pane(m, Q, a * .6, b * 2, CANVAS, flip=s < 0, seed=3)
    # Fond fermé.
    a, b = np.meshgrid(np.linspace(-1, 1, 13), np.linspace(0, 1, 14), indexing="ij")
    Q = np.stack([a * W / 2 * b ** .96, H * (1 - b) + .02, -L / 2 + .02 - .05 * np.sin(b * np.pi) * np.cos(a * 1.5)], 2)
    pane(m, Q, a + 1, b * 2, CANVAS, flip=True, seed=5)
    for s in (-1, 1):
        m.log((0, H + .08, s * L / 2), (0, -.04, s * (L / 2 + 1.25)), .009, "toile", .9, 5, (.9, .75, .5), bend=0)
        m.log((0, -.12, s * (L / 2 + 1.30)), (0, .15, s * (L / 2 + 1.20)), .018, "chene", .7, 6, bend=0)
    # Paillasse, couverture roulée.
    m.lathe("toile", [(.001, 0), (.32, .0), (.36, .07), (.30, .15), (.001, .17)], (.42, .02, -.2), 20, .8, tint=(1.0, .82, .52), fn=lambda t, h: (.02 * np.sin(t * 7 + h * 9), 1.0))
    m.log((-.75, .14, -.8), (-.15, .14, -.95), .12, "toile", .8, 12, (.42, .50, .78), bend=0)


def pavillon(m, R=2.35, H=2.0, T=3.7):
    """Tente ronde du capitaine : muraille à pans blancs et bleus, toit conique, lambrequin, pommeau doré. Entrée vers +z."""
    n = 96
    a0 = .30
    th = np.linspace(np.pi / 2 + a0, np.pi / 2 + 2 * np.pi - a0, n)
    stripe = lambda t: (np.floor((t - np.pi / 2) / (2 * np.pi) * 12 + .5).astype(int) % 2)[..., None]
    def tinted(t):
        k = stripe(t)
        return np.array(CANVAS) * (1 - k) + np.array(NAVY) * k
    def put(P, t, v, low=True):
        fold = .88 + .12 * np.sin(t * 36)
        c = tinted(t) * fold[..., None]
        if low:
            d = np.clip(P[..., 1] / .5, 0, 1)[..., None]
            c = c * (np.array([.55, .48, .38]) * (1 - d) + d)
        uv = np.stack([t * R, v], 2)
        m.grid("toile", P[::-1], uv[::-1], c[::-1])
        nn = unit(np.cross(np.gradient(P[::-1], axis=0), np.gradient(P[::-1], axis=1)))
        m.grid("toile", (P[::-1] - nn * .010)[::-1], uv, c * .6)
    t, v = np.meshgrid(th, np.linspace(0, 1, 9), indexing="ij")
    r = R + .10 * (1 - v) + .022 * np.sin(t * 36) * (1 - .5 * v)
    put(np.stack([np.cos(t) * r, v * H, np.sin(t) * r], 2), t, v * H)
    # Toit : un peu creux entre les pans.
    t, v = np.meshgrid(np.linspace(np.pi / 2, np.pi / 2 + 2 * np.pi, n + 24), np.linspace(0, 1, 14), indexing="ij")
    r = (R + .16) * (1 - v) ** 1.12 + .05 - .05 * np.sin(v * np.pi) * (.5 - .5 * np.cos(t * 12))
    put(np.stack([np.cos(t) * r, H - .06 + (T - H) * v, np.sin(t) * r], 2), t, v * 3, False)
    # Lambrequin dentelé au bord du toit.
    t, v = np.meshgrid(np.linspace(np.pi / 2, np.pi / 2 + 2 * np.pi, 24 * 8 + 1), np.linspace(0, 1, 4), indexing="ij")
    drop = .16 + .14 * np.abs(np.sin(t * 12))
    r = R + .215 + .012 * np.sin(t * 24)
    P = np.stack([np.cos(t) * r, H - .05 - drop * (1 - v), np.sin(t) * r], 2)
    k = 1 - stripe(t)
    c = (np.array(CANVAS) * (1 - k) + np.array(NAVY) * k) * (.75 + .25 * v[..., None])
    c = np.where(v[..., None] < .2, np.array([.95, .66, .22]), c)
    m.grid("toile", P[::-1], np.stack([t * R, v * .3], 2)[::-1], c[::-1])
    m.grid("toile", P * np.array([.995, 1, .995]), np.stack([t * R, v * .3], 2), c * .6)
    # Rabats ouverts.
    for s in (-1, 1):
        a, b = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, 1, 10), indexing="ij")
        ang = np.pi / 2 - s * a0
        base = np.stack([np.cos(ang) * np.full_like(b, R + .06), b * (H - .05), np.sin(ang) * np.full_like(b, R + .06)], 2)
        out = V3(s * .55, 0, .62)
        Q = base + out * (a * (1 - .75 * b) * .75)[..., None] + V3(0, 0, .03) * np.sin(a * 12)[..., None]
        uv = np.stack([a * .6, b * 2], 2)
        cc = np.broadcast_to(np.array(CANVAS) * .95, Q.shape) * (.9 + .1 * np.sin(a * 12))[..., None]
        m.grid("toile", Q, uv, cc)
        nn = unit(np.cross(np.gradient(Q, axis=0), np.gradient(Q, axis=1)))
        m.grid("toile", (Q - nn * .008)[::-1], uv[::-1], cc[::-1] * .7)
    m.log((0, -.2, 0), (0, T + .25, 0), .05, "chene", .6, 10)
    m.blob("toile", (0, T + .30, 0), .10, 1.0, (.95, .66, .22))
    for i in range(12):
        t = np.pi / 2 + np.pi * (i + .5) / 6
        d = V3(np.cos(t), 0, np.sin(t))
        m.log(d * (R + .2) + V3(0, H - .05, 0), d * (R + 1.35) + V3(0, .02, 0), .009, "toile", .9, 5, (.9, .75, .5), bend=0)
        m.log(d * (R + 1.42) + V3(0, -.12, 0), d * (R + 1.30) + V3(0, .16, 0), .02, "chene", .7, 6, bend=0)
    # Dedans : coffre, table à cartes.
    m.planks((-.55, .72, -.75), (1.1, 0, 0), (0, 0, .62), 4, thick=.04, tone=.62)
    for x in (-.45, .45):
        for z in (-.68, -.2):
            m.beam((x, 0, z), (x, .72, z), .06, tone=.5)
    m.block((.0, .755, -.44), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), .62, .012, .42, "toile", 1.1)
    m.block((1.05, .24, -.6), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), .8, .46, .5, "planche", .5)


if __name__ == "__main__":
    for i, f in enumerate([tente, pavillon]):
        if len(sys.argv) > 1 and f.__name__ not in sys.argv[1:]:
            continue
        m = Model(31 + i)
        f(m)
        save(OUT + f.__name__ + ".glb", m.surfaces())
