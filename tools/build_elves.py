"""Bâtiments des elfes (Droite). Usage : ~/bl/bin/python tools/build_elves.py [nom…]
Rien n'est taillé ni cloué : des troncs pâles guidés pendant des siècles, tressés en murs, coiffés de feuilles géantes ; la lumière vient de fleurs."""
import os, sys
import numpy as np
from fantasykit import *
from build_trees import save
from build_village import OUT, door, forge, panier, pomme, chou

PI = np.pi
JADE = [(.34, .62, .46), (.28, .55, .47), (.44, .68, .42), (.55, .70, .40), (.30, .50, .52)]
COPPER = [(.80, .50, .24), (.72, .40, .22), (.85, .62, .30)]
TIP = np.array([.92, .88, .55])
IVORY = (.94, .96, .93)


def polar(a, r, y):
    a, r, y = np.broadcast_arrays(np.asarray(a, float), np.asarray(r, float), np.asarray(y, float))
    return np.stack([np.cos(a) * r, y, np.sin(a) * r], -1)


def leaf(m, S, side, width, cup=.25, tint=JADE[0], full=.62, base=.0, rows=18, cols=9, tip=.7, mat="feuille"):
    """Feuille géante le long de la nervure S[i] : large à `full`, creusée, nervures marquées, pointe claire."""
    if LITE[0]:
        rows, cols = 7, 5
    S = np.array(S, float)
    t0 = np.linspace(0, 1, len(S)); t = np.linspace(0, 1, rows)
    from scipy.interpolate import CubicSpline
    C = CubicSpline(t0, S)(t)
    d = unit(np.gradient(C, axis=0))
    side = np.broadcast_to(np.asarray(side, float), C.shape)
    side = unit(side - d * (side * d).sum(1)[:, None])
    nrm = np.cross(side, d)
    p = np.log(.5) / np.log(full)
    w = width * np.maximum(np.sin(PI * np.clip(t, 0, 1) ** p), 0) ** .75
    w = np.maximum(w, base * width * (1 - t) ** .5)
    s = np.linspace(-1, 1, cols)
    wave = .05 * width * np.sin(t[:, None] * 17 + np.sign(s)[None] * 1.3) * np.abs(s)[None] ** 2
    P = C[:, None] + side[:, None] * (s[None] * w[:, None])[..., None] + nrm[:, None] * ((-cup * (np.abs(s) ** 1.6)[None] + .10 * np.exp(-(s / .16) ** 2)[None]) * w[:, None] + wave)[..., None]
    vein = .5 + .5 * np.cos((t[:, None] * 9 - np.abs(s)[None] * 1.6) * 2 * PI)
    shade = (.72 + .30 * vein ** .5 + .22 * np.exp(-(s / .12) ** 2)[None]) * m.rng.uniform(.86, 1.12) * (.72 + .30 * t[:, None])
    k = (np.clip(t[:, None] - (1 - tip * .5), 0, 1) * 1.2 + .25 * np.abs(s)[None] ** 4)[..., None]
    col = (np.array(tint) * (1 - k) + TIP * k) * shade[..., None]
    uv = np.stack(np.broadcast_arrays(s[None] * w[:, None], t[:, None] * np.linalg.norm(np.diff(C, axis=0), axis=1).sum()), 2)
    m.grid(mat, P, uv, col)
    if not LITE[0]:
        q = slice(0, rows - 1)
        tube(m, C[q] - nrm[q] * .02, .035 * width * (1.1 - t[q]) + .006, "bois_vif", .8, IVORY, 5, caps=False)


def strand(m, P, r, tone=.95, tint=IVORY, sides=9):
    """Tronc vivant : pied sombre et moussu, renflements, pointe fine."""
    P = np.array(P, float)
    n = len(P); t = np.linspace(0, 1, n)
    r = np.broadcast_to(np.asarray(r, float), (n,)) * (1 + .06 * np.sin(t * 23 + m.rng.uniform(0, 6)))
    dark = np.exp(-np.clip(P[:, 1], 0, 9) / .8)
    # Anneaux sombres de l'écorce, comme sur un bouleau, et mousse au pied.
    ring = np.clip(np.sin(t * n * 1.9 + m.rng.uniform(0, 6)) - .45, 0, 1)
    tube(m, P, r, "bois_vif", tone * (1 - .55 * dark) * (.95 - .38 * ring), tint, sides)


def bloom(m, c, size=.3, down=True, petals=6, tint=(.95, .93, 1.0), glow="lueur"):
    """Fleur-lanterne : clochette de pétales pâles, cœur lumineux."""
    c = np.array(c, float); s = -1 if down else 1
    for i in range(petals):
        a = i * 2 * PI / petals + .2
        q = np.linspace(0, 1, 7)
        S = c + polar(a, size * (.10 + .55 * np.sin(q * PI * .62) ** .8 + .35 * q ** 4), s * size * 1.5 * q)
        leaf(m, S, polar(a + PI / 2, 1, 0), size * .40, .2 * s, tint, .6, rows=7, cols=5, tip=.15, mat="petale")
    m.blob(glow, tuple(c + V3(0, s * size * .72, 0)), size * .30, 1.0, (1, 1, 1), 1.35, .02, 9)
    m.lathe("feuille", [(.01, .10 * size), (.24 * size, .03 * size), (.20 * size, -.10 * size)], tuple(c), 8, .8, tint=JADE[1])


def almond(m, w, h):
    """Fenêtre en amande, verre vert d'or, cadre de bois vif. Plan z = 0."""
    t = np.linspace(-1, 1, 15)
    e = (w / 2) * np.cos(t * PI / 2) ** .8
    g = np.stack([np.outer(np.linspace(-1, 1, 5), e), np.broadcast_to(t * h / 2, (5, 15)), np.full((5, 15), .02)], 2)
    m.grid("vitrail", g, g[..., :2], np.broadcast_to(np.array([.75, 1.0, .45]), (5, 15, 3)), N=np.broadcast_to(V3(0, 0, 1), g.shape))
    for s in (-1, 1):
        tube(m, np.stack([s * e, t * h / 2 * 1.06, t * 0 + .05], 1), .055, "bois_vif", .95, IVORY, 7)
        tube(m, np.stack([s * e * .25, t * h / 2, t * 0 + .04], 1), .018, "bois_vif", .8, IVORY, 5)


def roots(m, n, r, out, rad, seed=0.0, high=1.0, door=0.0):
    for i in range(n):
        a = (i + .5) * 2 * PI / n + seed + m.rng.uniform(-.15, .15)
        if abs((a - PI / 2 + PI) % (2 * PI) - PI) < door:
            continue
        q = np.linspace(0, 1, 9)
        L = out * m.rng.uniform(.7, 1.2)
        strand(m, polar(a + .5 * q * m.rng.uniform(-1, 1), r + L * q, high * (1 - q) ** 2.2 - .22 * q), rad * (1 - .8 * q) + .02)


def maison_bourgeon(m, R=2.7, H=3.1):
    """Maison ronde née d'un bouquet de troncs tressés, fermée comme un bourgeon. Porte côté +z."""
    belly = lambda y: R * (.93 + .16 * np.sin(np.clip(y / H, 0, 1.2) * PI * .8))
    ys = np.linspace(-.3, H + .5, 12)
    m.lathe("torchis", [(belly(y) - .10, y) for y in ys], sides=36, tone=.72, tint=(.90, 1.02, .90), fn=lambda t, y: (.04 * np.sin(t * 5 + y * 2), .72 + .30 * np.clip(y / 1.2, 0, 1) + .05 * np.sin(t * 9 + y * 3)))
    top = 8.4
    gap = .42    # demi-angle libre pour la porte
    for w in (-1, 1):
        for i in range(8):
            a0 = PI / 2 + gap + (2 * PI - 2 * gap) * (i + .25 + .5 * (w > 0)) / 8
            q = np.linspace(0, 1, 26)
            y = -.25 + (H + .9) * q
            a = a0 + w * .55 * q
            # Près de la porte, le tronc s'écarte et passe au-dessus.
            d = (a - PI / 2 + PI) % (2 * PI) - PI
            low = np.clip((2.75 - y) / .5, 0, 1)
            a = np.where(np.abs(d) < gap, PI / 2 + np.where(d < 0, -1, 1) * (gap * low + np.abs(d) * (1 - low)), a)
            r = belly(y) + .06 + .05 * w + .75 * np.exp(-np.clip(y + .25, 0, 9) / .35)
            strand(m, polar(a, r, y), .145 - .05 * q)
    roots(m, 13, R * .95, 1.0, .15, .3, .7, door=.45)
    with m.at((0, 0, R * 1.07)):
        door(m, 0, -.02, 1.15, 2.05, .62)
        q = np.linspace(0, 1, 18)
        for s in (-1, 1):
            strand(m, np.stack([s * (.92 * np.cos(q * PI / 2) ** .7 + .06), -.2 + 3.1 * q, .16 + .28 * np.sin(q * PI)], 1), .17 - .08 * q)
        m.block((0, .04, .55), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 1.7, .14, .9, "dalles", .9)
    for a in (-.35, .35 + PI, 1.5 * PI - .1):
        y = 1.9
        with m.at((np.cos(a) * (belly(y) - .04), y, np.sin(a) * (belly(y) - .04)), yaw=PI / 2 - a):
            almond(m, .78, 1.35)
    # Toit : trois rangs de feuilles qui s'ouvrent vers le bas.
    for rank, (n, y0, y1, r1, w, flare) in enumerate([(11, 5.4, 2.55, R + 1.15, 1.16, .55), (9, 6.9, 3.9, R + .35, 1.15, .42), (7, 8.2, 5.5, R * .70, .95, .30)]):
        for i in range(n):
            a = (i + .5 * (rank % 2)) * 2 * PI / n + m.rng.uniform(-.05, .05) + PI / 2 + PI / n * (rank == 0)
            q = np.linspace(0, 1, 9)
            r = .12 + (r1 - .12) * (q ** .78)
            y = y0 + (y1 - y0) * q ** 1.35 + flare * np.clip(q - .8, 0, 1) ** 2 * 18
            S = polar(a + .18 * q, r * m.rng.uniform(.97, 1.04), y + m.rng.uniform(-.08, .08))
            tint = JADE[m.rng.integers(5)] if m.rng.random() > .10 else COPPER[m.rng.integers(3)]
            leaf(m, S, polar(a + .18 + PI / 2, 1, 0), w, .22, tint, .66, .35)
    # Cheminée vivante et volute du sommet.
    q = np.linspace(0, 1, 26)
    for k in range(3):
        a = k * 2 * PI / 3 + q * 4.5
        strand(m, polar(a, .20 * (1 - .8 * q), 7.3 + 2.3 * q) + np.outer(q ** 2, V3(.5, 0, 0)), .11 * (1 - .8 * q) + .01)
    spiral(m, (.5, 9.5, 0), (1, .2, 0), .045, .30, 1.3, "bois_vif", .95, stem=.1)
    for s in (-1, 1):
        q = np.linspace(0, 1, 8)
        strand(m, np.stack([s * (1.15 + .35 * q), 2.5 + .25 * np.sin(q * PI), R + .35 + .55 * q], 1), .05 - .02 * q, sides=6)
        bloom(m, (s * 1.5, 2.48, R + .9), .26)


def halle_feuille(m, L=9.5, D=6.2, H=5.6):
    """Halle commune : un berceau de troncs courbés sous de longues feuilles couchées, comme une barque retournée. Entrée côté +x."""
    ridge = lambda x: H + .9 * (np.abs(x) / (L / 2)) ** 2.4
    half = lambda x: D / 2 * (1 - .10 * (np.abs(x) / (L / 2)) ** 2)
    prof = lambda q: (np.cos(q * PI / 2) ** .72, np.sin(q * PI / 2) ** .92)      # q : 0 au sol, 1 au faîte
    X, Q = np.meshgrid(np.linspace(-L / 2 + .2, L / 2 - .2, 20), np.linspace(0, 1, 14), indexing="ij")
    for s in (-1, 1):
        c, h = prof(Q)
        P = np.stack([X, h * ridge(X) - .15, s * (c * half(X) - .12)], 2); uv = np.stack([X, Q * 7], 2)
        m.grid("torchis", P if s < 0 else P[::-1], uv, np.full(X.shape, .55))
        for i in range(11):
            x0 = -L / 2 + L * i / 10
            q = np.linspace(0, 1, 20)
            c1, h1 = prof(q)
            x = x0 + .35 * np.sin(q * PI) * (1 if i % 2 else -1)
            strand(m, np.stack([x, h1 * ridge(x0) - .2, s * (c1 * half(x0) + .06 + .5 * np.exp(-q * 12))], 1), .17 - .07 * q)
        # Feuilles couchées, du faîte vers le sol, sur deux rangs.
        for rank, (n, q0, q1, w) in enumerate([(10, .55, .02, .74), (9, .84, .24, .80), (8, 1.0, .56, .84)]):
            for i in range(n):
                x0 = -L / 2 + L * (i + .5) / n
                q = np.linspace(q0, q1, 8)
                c1, h1 = prof(np.clip(q, 0, 1))
                u = np.linspace(0, 1, 8)
                lift = .16 + .10 * rank + .55 * np.clip(u - .75, 0, 1) ** 2 * 6
                S = np.stack([x0 + .25 * u * np.sign(x0), h1 * ridge(x0) + .10 + lift * .5, s * (c1 * half(x0) + lift)], 1)
                leaf(m, S, V3(s * -1.0, 0, 0), w, .2, JADE[m.rng.integers(5)] if m.rng.random() > .12 else COPPER[m.rng.integers(3)], .6, .45)
    # Faîte tressé qui se relève aux deux bouts.
    x = np.linspace(-L / 2 - 1.5, L / 2 + 1.5, 44)
    for k in range(3):
        a = k * 2 * PI / 3 + x * 2.2
        y = H + .9 * (np.abs(x) / (L / 2)) ** 2.4 + .30
        strand(m, np.stack([x, y + .13 * np.sin(a), .13 * np.cos(a)], 1), .11)
    for s in (-1, 1):
        e = s * (L / 2 + 1.5)
        spiral(m, (e, H + .9 * 1.316 ** 2.4 + .3, 0), (s, .5, 0), .075, .42, 1.3, "bois_vif", .95, stem=.1)
    # Pignons : rosace de branches, verre, et la grande porte.
    for s in (-1, 1):
        e = s * (L / 2 - .12)
        g = np.stack(np.meshgrid(np.linspace(-1, 1, 13), np.linspace(0, 1, 11), indexing="ij"), -1)
        c, h = prof(g[..., 1])
        P = np.stack([np.full(c.shape, e), h * ridge(e) - .2, g[..., 0] * c * half(e) * (s * -1)], 2)
        m.grid("torchis", P, np.stack([g[..., 0] * 3, h * 6], 2), np.broadcast_to(np.array([.90, 1.02, .90]) * .66, c.shape + (3,)))
        with m.at((e, 0, 0), yaw=s * PI / 2):
            for w in (-1, 1):    # treillage du pignon
                for k in range(7):
                    x0 = -D / 2 + D * (k + .5) / 7
                    q = np.linspace(0, 1, 14)
                    xx, yy = x0 + w * 1.9 * q, 5.3 * q
                    ok = np.abs(xx) < np.cos(np.clip(yy / H, 0, 1) * PI / 2) ** .72 * half(e) * .97
                    free = (np.abs(xx) > 1.2) | (yy > 2.85)      # rien devant la porte
                    if s > 0 and not free[ok].all():
                        ok &= np.arange(14) > np.max(np.nonzero(ok & ~free)[0])
                    if ok.sum() > 3:
                        i0 = np.argmax(ok); i1 = len(ok) - np.argmax(ok[::-1])
                        strand(m, np.stack([xx, yy, .05 + .05 * np.sin(q * 20 + w)], 1)[i0:i1], .07, sides=6)
            rosace(m, (0, 4.15, .12), .72, 7)
            q = np.linspace(0, 1, 22)
            for z in (-1, 1):
                for k in range(3):
                    strand(m, np.stack([z * ((1.25 + .55 * k) * np.cos(q * PI / 2) ** .75), -.2 + (3.05 + .75 * k) * np.sin(q * PI / 2), .12 + .22 * np.sin(q * PI) + .03 * k], 1), .15 - .05 * q - .02 * k)
            if s > 0:
                door(m, 0, 0, 1.7, 2.35, .62, double=True)
                m.block((0, .05, .6), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 2.6, .16, 1.0, "dalles", .9)
                for z in (-1, 1):
                    bloom(m, (z * 1.75, 2.55, .75), .30)
                    strand(m, [(z * 1.5, 2.3, .1), (z * 1.65, 2.75, .45), (z * 1.75, 2.58, .75)], [.06, .045, .03], sides=6)


def crown(m, c, R, count, squash=.55, size=1.0, tint=(1, 1, 1)):
    """Touffe de rameaux en dôme (matière « rameau_elfe », cartes qui bougent au vent)."""
    rng = m.rng; c = np.array(c, float)
    if LITE[0]:
        count, size = count // 3, size * 1.6
    for i in range(count):
        d = unit(rng.normal(size=3) * [1, .7, 1] + [0, .35, 0])
        p0 = c + d * R * rng.uniform(.5, 1) * [1, squash, 1]
        up = unit(d * [1, .5, 1] + [0, .25, 0]); flat = unit(np.cross(up, unit(rng.normal(size=3))))
        k = rng.integers(4); h = size * rng.uniform(.75, 1.2)
        for side in (flat, np.cross(flat, up)):
            xy = np.array([(0, 0), (1, 0), (1, 1), (0, 0), (1, 1), (0, 1)], float)
            p = p0 + ((2 * xy[:, :1] - 1) * side + (2 * xy[:, 1:] - 1) * up) * h
            uv = np.stack([(k % 2 + xy[:, 0]) * .5, (k // 2 + 1 - xy[:, 1]) * .5], 1)
            lum = np.clip(.55 + .45 * (p[:, 1] - c[1] + R * squash) / (2 * R * squash), .4, 1)
            m.tris("rameau_elfe", p, unit(p - c + [0, .3 * R, 0]), uv, lum[:, None] * np.array(tint) * np.ones((6, 3)))


def arbre_coeur(m):
    """L'arbre-cœur : neuf troncs tressés en un, creux et éclairé au pied, une galerie à six mètres, une couronne d'argent."""
    n = 9
    rad = lambda y: 1.55 + 1.75 * np.exp(-np.clip(y, 0, 99) / 1.5) + .25 * np.sin(np.clip(y / 11, 0, 1) * PI)
    tips = []
    for i in range(n):
        a0 = PI / 2 + (i + .5) * 2 * PI / n
        q = np.linspace(0, 1, 40)
        y = -.4 + 11.4 * q
        a = a0 + 1.5 * np.clip(y - 2.6, 0, 99) / 8.8
        # De part et d'autre de la porte, les troncs s'écartent puis se rejoignent.
        d = (a - PI / 2 + PI) % (2 * PI) - PI
        low = np.clip((4.6 - y) / 1.6, 0, 1) * np.clip(1 - np.abs(d) / 1.3, 0, 1)
        trunk = polar(a + np.sign(d) * .42 * low, rad(y), y)
        u = np.linspace(0, 1, 16)[1:]
        end = a[-1]
        reach = m.rng.uniform(3.6, 6.2); rise = m.rng.uniform(3.0, 6.0)
        branch = trunk[-1] + polar(end + .5 * u * m.rng.uniform(-1, 1), reach * u ** 1.2, rise * np.sin(u * PI / 2))
        P = np.concatenate([trunk, branch])
        r = np.concatenate([.62 - .16 * q + .45 * np.exp(-np.clip(y, 0, 99) / .8), .46 * (1 - u) ** .8 + .05])
        strand(m, P, r, sides=12)
        tips.append(P[-1]); tips.append(P[-6])
        for s in (-1, 1):    # branches secondaires
            b = P[40 + m.rng.integers(3, 8)]
            v = np.linspace(0, 1, 8)
            T = b + polar(end + s * 1.1, 2.6 * v, 1.8 * v ** .8)
            strand(m, T, .17 * (1 - v) + .03, sides=6)
            tips.append(T[-1])
    roots(m, 14, 2.9, 3.0, .38, .1, 1.1, door=.5)
    # Cœur creux : porte en amande et lumière dedans.
    g = np.stack(np.meshgrid(np.linspace(-1, 1, 7), np.linspace(0, 1, 9), indexing="ij"), -1)
    P = np.stack([g[..., 0] * 1.0 * np.sin(PI * (.25 + .75 * g[..., 1])) ** .7, 3.5 * g[..., 1], np.full((7, 9), 2.9) - .9 * g[..., 1]], 2)
    m.grid("creux", P, np.stack([g[..., 0] * .5 + .5, 1 - g[..., 1]], 2), np.full((7, 9), .55), N=np.broadcast_to(V3(0, 0, 1), P.shape))
    q = np.linspace(0, 1, 20)
    for s in (-1, 1):
        for k in range(2):
            strand(m, np.stack([s * ((1.15 + .35 * k) * np.sin(PI * (.25 + .75 * q)) ** .6), -.2 + (3.9 + .6 * k) * q, 3.35 - 1.1 * q + .1 * k], 1), .24 - .10 * q)
    # Marches de racine autour du tronc jusqu'à la galerie.
    for i in range(25):
        y = .35 + 5.6 * i / 24
        a = PI / 2 - .55 - i * .165
        d = polar(a, 1, 0); r = rad(y) + .55
        m.block(d * (r + .35) + V3(0, y, 0), V3(-d[2], 0, d[0]), V3(0, 1, 0), d, .46, .10, 1.25, "bois_vif", m.rng.uniform(.75, .95))
        if i % 3 == 0:
            strand(m, [d * (r + .9) + V3(0, y, 0), d * (r + .95) + V3(0, y + .5, 0), d * (r + .9) + V3(0, y + .95, 0)], .03, sides=5)
    a = PI / 2 - .55 - np.linspace(0, 24, 40) * .165
    y = .35 + 5.6 * np.linspace(0, 1, 40)
    strand(m, polar(a, rad(y) + 1.45, y + .95), .045, sides=6)
    yg = 6.1
    R0, R1 = rad(yg) + .3, rad(yg) + 2.0
    for i in range(44):
        a = i * 2 * PI / 44; d = polar(a, 1, 0)
        m.block(d * (R0 + R1) / 2 + V3(0, yg, 0), V3(-d[2], 0, d[0]), V3(0, 1, 0), d, .50, .09, R1 - R0, "bois_vif", m.rng.uniform(.75, .98))
    th = LOOP(40)
    for r, h in ((R1 - .05, 1.0), (R1, 0), (R1 - .05, .55)):
        strand(m, polar(th, r, yg + h), .05 if h else .12, sides=6)
    for i in range(20):
        a = i * 2 * PI / 20; s = 1 if i % 2 else -1
        q = np.linspace(0, 1, 7)
        strand(m, polar(a + s * .15 * np.sin(q * PI), R1 - .05, yg + q), .028, sides=5)
    for i in range(7):
        a = i * 2 * PI / 7 + .2
        q = np.linspace(0, 1, 8)
        strand(m, polar(a, rad(3.4) + .3 + (R1 - .5 - rad(3.4)) * q ** .7, 3.4 + (yg - 3.5) * q ** 1.4), .13 - .05 * q)
        bloom(m, polar(a + .22, R1 - .15, yg - .30), .34)
    for p in tips:
        crown(m, p + V3(0, .5, 0), m.rng.uniform(1.7, 2.5), 34, .62, 1.0)
        if m.rng.random() < .45:
            q = np.linspace(0, 1, 6)
            L = m.rng.uniform(1.6, 3.2)
            tube(m, p - np.outer(q * L, V3(0, 1, 0)), .012, "bois_vif", .8, JADE[2], 4, caps=False)
            bloom(m, p - V3(0, L, 0), .30)


def arbre_argent(m, tall=7.5):
    """Jeune arbre d'argent, deux troncs enlacés."""
    q = np.linspace(0, 1, 24)
    tips = []
    for s in (0, PI):
        a = s + q * 5.0
        P = polar(a, .30 - .12 * q + .25 * np.exp(-q * 14), -.3 + tall * .62 * q)
        u = np.linspace(0, 1, 9)[1:]
        B = P[-1] + polar(a[-1] + .3 * u, 1.9 * u, 1.7 * u ** .8)
        strand(m, np.concatenate([P, B]), np.concatenate([.20 - .08 * q + .12 * np.exp(-q * 14), .12 * (1 - u) + .02]), sides=8)
        tips += [B[-1], B[3], P[-1] + V3(0, 1.3, 0)]
    for i in range(3):
        a = i * 2.1 + .5; u = np.linspace(0, 1, 7)
        B = V3(0, tall * .5, 0) + polar(a, 2.0 * u, 1.2 * u)
        strand(m, B, .08 * (1 - u) + .015, sides=6); tips.append(B[-1])
    for p in tips:
        crown(m, p, m.rng.uniform(1.0, 1.45), 22, .7, .72)


def lampe_fleur(m):
    """Grande fleur-lanterne au bord du chemin (lueur à 2,35 m, 0,62 m vers +z)."""
    q = np.linspace(0, 1, 28)
    P = np.stack([.10 * np.sin(q * 5), -.1 + 3.15 * np.sin(np.clip(q * 1.12, 0, 1) * PI / 2) - .40 * np.clip(q - .80, 0, 1) * 5 * .6, .62 * np.clip(q - .45, 0, 1) ** 1.5 * 2.45], 1)
    strand(m, P, .075 - .045 * q, sides=8)
    strand(m, polar(q * 9, .10 * (1 - .4 * q), 2.1 * q - .1), .03 * (1 - .5 * q), sides=6)
    for i in range(6):
        a = i * 2 * PI / 6 + .3; u = np.linspace(0, 1, 7)
        leaf(m, polar(a, .08 + .62 * u, .05 + .50 * np.sin(u * 2.3)), polar(a + PI / 2, 1, 0), .15, .25, JADE[i % 5], .55, rows=9, cols=5)
    with m.at((0, 0, 0)):
        bloom(m, P[-1] + V3(0, .02, 0), .42, petals=7)
    for y, s in ((1.3, 1), (1.9, -1)):
        u = np.linspace(0, 1, 7)
        leaf(m, np.stack([s * (.05 + .50 * u), y + .28 * np.sin(u * 2.4), .06 * u], 1), (0, 0, 1), .13, .25, JADE[2], .55, rows=9, cols=5)


def portail_tresse(m, W=5.6, H=5.6):
    """Porte du val : deux arbres penchés l'un vers l'autre, tressés au-dessus du chemin, lanternes pendues."""
    q = np.linspace(0, 1, 46)
    for s in (-1, 1):
        for k in range(4):
            a = k * PI / 2 + q * 7.5 * s
            x = s * (W / 2 * np.cos(np.clip(q * 1.16, 0, 1.25) * PI / 2)) ** 1
            y = -.3 + H * np.sin(np.clip(q * 1.16, 0, 1.25) * PI / 2) ** .8
            r = .34 - .20 * q + .45 * np.exp(-q * 20)
            d = np.stack([x + np.cos(a) * r, y + .0 * q, np.sin(a) * r], 1)
            strand(m, d, .20 - .14 * q, sides=9)
        for i in range(8):
            a = i * 2 * PI / 8; u = np.linspace(0, 1, 8)
            strand(m, V3(s * W / 2, 0, 0) + polar(a, .5 + .9 * u, .55 * (1 - u) ** 2 - .2 * u), .13 * (1 - u) + .02, sides=6)
        for x, L in ((.9, .9), (1.75, 1.5)):
            yy = -.3 + H * np.sqrt(max(0, 1 - (x / (W / 2)) ** 2)) ** .8
            tube(m, [(s * x, yy, 0), (s * x, yy - L * .5, .02), (s * x, yy - L, 0)], .013, "bois_vif", .8, JADE[2], 4, caps=False)
            bloom(m, (s * x, yy - L, 0), .30)
    for i in range(19):
        x = -2.7 + 5.4 * i / 18 + m.rng.uniform(-.1, .1)
        yy = -.3 + H * np.sqrt(max(.05, 1 - (x / (W / 2 + .15)) ** 2)) ** .8
        u = np.linspace(0, 1, 7); z = m.rng.uniform(-1, 1)
        leaf(m, np.stack([x + np.sign(x) * .7 * u, yy + .2 + .7 * np.sin(u * 2.3), z * .8 * u], 1), V3(-.3, 0, 1), .30, .25, JADE[m.rng.integers(5)], .55, rows=9, cols=5)
    for x in (-2.0, -.7, .7, 2.0):
        crown(m, (x, H + .2 - .25 * x * x / 2, 0), 1.25, 26, .6, .7)


def haie_tressee(m, L=2.6):
    """Clôture de rejets tressés, feuillue (section de 2,6 m)."""
    for i in range(9):
        x = -L / 2 + L * (i + .5) / 9
        for s in (-1, 1):
            q = np.linspace(0, 1, 9)
            strand(m, np.stack([x + s * .55 * (q - .3), -.2 + 1.25 * q, .05 * s * np.cos(q * 9)], 1), .034 - .012 * q, sides=5)
    x = np.linspace(-L / 2 - .05, L / 2 + .05, 20)
    strand(m, np.stack([x, 1.0 + .03 * np.sin(x * 4), .05 * np.sin(x * 7)], 1), .045, sides=6)
    for i in range(15):
        x = m.rng.uniform(-L / 2, L / 2); u = np.linspace(0, 1, 6); z = m.rng.choice([-1, 1])
        leaf(m, np.stack([x + .12 * u, 1.0 + .22 * np.sin(u * 2.2), z * .30 * u], 1), (1, 0, 0), .09, .2, JADE[m.rng.integers(5)], .55, rows=6, cols=5)


def etal_elfe(m):
    """Étal : une souche en croissant sous une feuille qui s'est penchée d'elle-même."""
    th = np.linspace(-1.05, 1.05, 15)
    for k in range(14):
        a = (th[k] + th[k + 1]) / 2
        c = V3(np.sin(a) * 1.5, .78, np.cos(a) * 1.5 - 1.3)
        m.block(c, V3(np.cos(a), 0, -np.sin(a)), V3(0, 1, 0), V3(np.sin(a), 0, np.cos(a)), .235, .09, .78, "bois_vif", m.rng.uniform(.78, .98))
    for a in (-.9, -.3, .3, .9):
        for s in (-1, 1):
            q = np.linspace(0, 1, 9)
            strand(m, np.stack([np.sin(a) * 1.5 + s * .16 * np.cos(q * PI), -.15 + .90 * q, np.cos(a) * 1.5 - 1.3 + .05 * s * np.ones(9)], 1), .055, sides=6)
    q = np.linspace(0, 1, 16)
    for s in (-1, 1):
        strand(m, np.stack([s * (1.35 - .9 * q ** 2), -.2 + 2.9 * q ** .9, -.85 + .12 * np.sin(q * 5)], 1), .085 - .03 * q)
    for x, k in ((0, 0), (-.75, 1), (.75, 3)):
        u = np.linspace(0, 1, 9)
        leaf(m, np.stack([x * (1 + .5 * u), 2.75 - .05 * abs(x) + .35 * np.sin(u * PI * .8) - .25 * u, -1.15 + 2.5 * u], 1), (1, 0, 0), .78, .16, JADE[k], .5, .5)
    with m.at((-.8, .83, -.15)):
        panier(m, .22, .18, fill=(pomme, 22))
    with m.at((-.1, .83, .15)):
        panier(m, .24, .16, fill=(chou, 4))
    for i in range(5):
        with m.at((.45 + .17 * i, .83, .1 - .06 * i * i * .4)):
            m.lathe("verre_elfe", [(.05, 0), (.065, .05), (.05, .14), (.022, .19), (.03, .24), (.001, .24)], sides=10, tone=[.8, 1.1, .6, 1.0, .9][i], tint=[(.5, 1.0, .7), (1.0, .8, .4), (.6, .7, 1.1), (1.0, .5, .6), (.7, 1.0, .9)][i])
    for s in (-1, 1):
        bloom(m, (s * 1.0, 2.3, .85), .20, petals=5)


def source_elfe(m):
    """Fontaine : une vasque portée par trois racines, l'eau y luit."""
    m.lathe("dalles", [(.01, .06), (1.15, .06), (1.25, .12), (1.25, .02), (1.3, -.2)][::-1], sides=28, tone=.9)
    m.lathe("bois_vif", [(.30, .1), (.24, .35), (.34, .55), (.80, .72), (1.08, .92), (1.12, 1.0), (1.02, 1.0), (.75, .84), (.01, .78)], sides=30, tone=.9, tint=IVORY)
    m.lathe("eau_elfe", [(1.0, .94), (.01, .945)][::-1], sides=26, tone=1)
    for i in range(6):
        a = i * PI / 3; q = np.linspace(0, 1, 14)
        strand(m, polar(a + 1.3 * q, 1.15 - .65 * np.sin(q * PI) + .05, -.15 + 1.15 * q), .085 - .02 * q, sides=7)
    q = np.linspace(0, 1, 24)
    for k in range(3):
        strand(m, polar(k * 2 * PI / 3 + q * 5, .16 * (1 - .6 * q), .8 + 1.5 * q), .06 * (1 - .6 * q), sides=6)
    bloom(m, (0, 2.2, 0), .34, down=False, petals=7)
    for i in range(5):
        a = i * 2 * PI / 5 + .4; u = np.linspace(0, 1, 6)
        leaf(m, polar(a, .35 + .35 * u, .955 + .02 * u), polar(a + PI / 2, 1, 0), .16, .02, JADE[i], .5, rows=6, cols=5)


def forge_elfe(m):
    """La forge, abritée par trois feuilles ; même foyer et même enclume qu'ailleurs."""
    W, D = 3.8, 3.0
    forge(m, shelter=False)
    q = np.linspace(0, 1, 18)
    for sx in (-1, 1):
        for sz, h in ((-1, 2.5), (1, 2.9)):
            for k in (0, PI):
                strand(m, np.stack([sx * (W / 2 - .25 * q ** 3) + .09 * np.cos(k + q * 7), -.2 + (h + .2) * q, sz * D / 2 + .09 * np.sin(k + q * 7)], 1), .075 - .02 * q, sides=7)
    for i, x in enumerate((-1.75, -1.15, 1.15, 1.75, -.78, .78)):
        u = np.linspace(0, 1, 9)
        leaf(m, np.stack([np.full(9, x), 2.62 + .05 * (i % 2) + .55 * np.sin(u * 2.6) - .05 * u, -D / 2 - .5 + 4.0 * u], 1), (1, 0, 0), .55, .15, JADE[i % 5], .5, .6)


def borne_elfe(m):
    """Borne : jeune tronc noué autour d'une pierre claire, une fleur au sommet (à 2,2 m)."""
    m.boulder(V3(0, .55, 0), V3(.38, .75, .34), 1.1, 3, 9, .5)
    q = np.linspace(0, 1, 26)
    for k in range(3):
        strand(m, polar(k * 2 * PI / 3 + q * 6, .52 * (1 - q) ** .7 + .05, -.2 + 2.3 * q), .085 * (1 - .7 * q), sides=7)
    bloom(m, (0, 2.0, 0), .36, down=False, petals=7)
    for i in range(5):
        a = i * 2 * PI / 5; u = np.linspace(0, 1, 6)
        leaf(m, polar(a, .12 + .45 * u, 1.9 + .1 * np.sin(u * 2.6) - .3 * u ** 2), polar(a + PI / 2, 1, 0), .13, .2, JADE[i], .55, rows=7, cols=5)


def banc_elfe(m):
    """Banc : une branche couchée qui a pris la forme des dormeurs."""
    x = np.linspace(-.85, .85, 16)
    for z in (-.16, 0, .16):
        strand(m, np.stack([x, .45 - .04 * np.cos(x * 1.8), np.full(16, z) + .02 * np.sin(x * 5)], 1), .085, sides=7)
    for s in (-1, 1):
        q = np.linspace(0, 1, 9)
        for z in (-.17, .17):
            strand(m, np.stack([s * (.62 + .2 * (1 - q)), -.12 + .55 * q, z * (1.5 - .5 * q)], 1), .06, sides=6)
        spiral(m, (s * .85, .46, 0), (s, .4, 0), .05, .16, 1.1, "bois_vif", .95, stem=.05)


def recolour():
    """Rameaux d'argent : le rameau de chêne, du vert profond au jade puis à l'ivoire."""
    from PIL import Image
    T = os.path.join(OUT, "..", "textures", "")
    a = np.asarray(Image.open(T + "rameau_chene_b.png").convert("RGBA"), float)
    k = a[..., :3] @ [.3, .55, .15]
    solid = a[..., 3] > 128
    lo, hi = np.percentile(k[solid], [4, 97])
    k = np.clip((k - lo) / (hi - lo), 0, 1)[..., None]
    c0, c1, c2 = np.array([52, 100, 96]), np.array([150, 200, 165]), np.array([250, 250, 222])
    c = np.where(k < .5, c0 + (c1 - c0) * k * 2, c1 + (c2 - c1) * (k * 2 - 1))
    Image.fromarray(np.dstack([c, a[..., 3]]).astype(np.uint8)).save(T + "rameau_elfe.png")
    Image.open(T + "rameau_chene_b_relief.jpg").save(T + "rameau_elfe_relief.jpg", quality=92)


FAR = ["maison_bourgeon", "halle_feuille", "arbre_coeur", "arbre_argent", "portail_tresse", "haie_tressee", "borne_elfe", "lampe_fleur"]
NAMES = [maison_bourgeon, halle_feuille, arbre_coeur, arbre_argent, lampe_fleur, portail_tresse, haie_tressee, etal_elfe, source_elfe, forge_elfe, borne_elfe, banc_elfe]
if __name__ == "__main__":
    if len(sys.argv) == 1 or "rameau" in sys.argv:
        recolour()
    for i, f in enumerate(NAMES):
        if len(sys.argv) > 1 and f.__name__ not in sys.argv[1:]:
            continue
        for lite in ([False, True] if f.__name__ in FAR else [False]):
            LITE[0] = lite
            m = Model(311 + i)
            f(m)
            save(OUT + f.__name__ + ("_loin" if lite else "") + ".glb", m.surfaces())
        LITE[0] = False
