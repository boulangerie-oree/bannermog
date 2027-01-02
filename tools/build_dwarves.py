"""Bâtiments des nains (Droite). Usage : ~/bl/bin/python tools/build_dwarves.py [nom…]
Des orgues de basalte pour murs, des cloches de bronze pour toits, du métal fondu pour lumière."""
import sys
import numpy as np
from fantasykit import *
from build_trees import save
from build_village import OUT, forge, miche, panier, navet

PI = np.pi
BRONZE = (1.0, 1.0, 1.0)
S3 = np.sqrt(3)


def polar(a, r, y):
    a, r, y = np.broadcast_arrays(np.asarray(a, float), np.asarray(r, float), np.asarray(y, float))
    return np.stack([np.cos(a) * r, y, np.sin(a) * r], -1)


def hexcol(m, x, z, h, r=.30, y0=-.3, tone=1.0, cap=None, turn=0.0):
    """Colonne de basalte à six pans, en tronçons un peu décalés ; tête aux arêtes cassées, ou chapeau de bronze."""
    rng = m.rng
    a = np.arange(7) * PI / 3 + PI / 6 + turn
    n = 1 if LITE[0] else max(1, int((h - y0) / rng.uniform(.7, 1.1)))
    cut = np.linspace(y0, h, n + 1)
    cut[1:-1] += rng.uniform(-.15, .15, n - 1)
    base = tone * rng.uniform(.72, 1.15)
    k = .035 if LITE[0] else .03
    for i in range(n):
        ya, yb = cut[i], cut[i + 1]
        rr = r * .975 * (1 + rng.uniform(-.025, .02))
        o = rng.uniform(-.012, .012, 2)
        ys = np.array([ya, ya + k, yb - k, yb])
        rs = np.array([rr - k * .7, rr, rr, rr - (k * .7 if i < n - 1 else k * 1.5)])
        sh = base * rng.uniform(.88, 1.10)
        for j in range(6):
            aa = a[[j, j + 1]]
            P = np.stack([x + o[0] + np.cos(aa)[None] * rs[:, None], np.repeat(ys[:, None], 2, 1), z + o[1] + np.sin(aa)[None] * rs[:, None]], 2)
            mid = (aa[0] + aa[1]) / 2
            N = np.broadcast_to(V3(np.cos(mid), 0, np.sin(mid)), P.shape).copy()
            N[3, :, 1] = .9 if i == n - 1 else .5; N[0, :, 1] = -.5
            foot = .40 + .60 * np.clip((ys + .1) / 1.1, 0, 1)
            c = sh * rng.uniform(.88, 1.10) * foot * np.array([.55, 1.0, 1.0, 1.55 if i == n - 1 else .6])
            uv = np.stack([np.repeat([[0, r]], 4, 0) + j * r + base * 9, np.repeat(ys[:, None], 2, 1)], 2)
            moss = (np.clip(1 - (ys + .1) / .8, 0, 1) * .5)[:, None, None]
            col = np.repeat(c[:, None, None], 2, 1) * (1 - moss * (1 - np.array([.85, 1.25, .55])))
            m.grid("basalte", P, uv, col, N=N)
    top = polar(a, r * .975 - k * 1.4, h) + V3(x + o[0], 0, z + o[1])
    tri = np.array([[top[:6].mean(0), top[j + 1], top[j]] for j in range(6)]).reshape(-1, 3)
    m.tris("basalte", tri, np.repeat(V3(0, 1, 0)[None], 18, 0), tri[:, [0, 2]], np.full(18, base * 1.30))
    if cap:
        m.lathe("bronze", [(r * 1.16, h - .16), (r * 1.18, h - .02), (r * 1.06, h + .05), (r * .55, h + .09), (.001, h + .10)], (x, 0, z), 6 if LITE[0] else 12, .8)


def orgue(m, fn, x0, x1, z0, z1, r=.30, tone=1.0, cap=0.0):
    """Champ de colonnes en nid d'abeille : fn(x, z) -> hauteur, ou None là où il n'y en a pas."""
    i = 0
    for z in np.arange(z0, z1 + 1e-6, r * 1.5):
        for x in np.arange(x0 + (i % 2) * r * S3 / 2, x1 + 1e-6, r * S3):
            h = fn(x, z)
            if h is not None:
                hexcol(m, x, z, h, r, tone=tone, cap=m.rng.random() < cap)
        i += 1


def anneau(m, r, y, th=.10, mat="bronze", tone=.9, c=(0, 0, 0), sides=40, flat=1.0):
    a = np.linspace(0, 2 * PI, 9)
    m.lathe(mat, [(r + np.cos(t) * th, y + np.sin(t) * th * flat) for t in a], c, 16 if LITE[0] else sides, tone)


def cloche(m, R, H, y, c=(0, 0, 0), sides=48, ribs=12, rust=.55, crown=True, mouth=False):
    """Cloche de bronze d'une pièce : lèvre évasée, cordons, frise de losanges, coulures de vert-de-gris. `y` : bas de la lèvre."""
    if LITE[0]:
        sides = 20
    q = np.array([0, .03, .07, .13, .22, .34, .48, .62, .74, .83, .90, .95, .985, 1.0])
    w = np.array([1.0, 1.015, .975, .90, .815, .745, .695, .655, .615, .56, .46, .33, .17, .001])
    from scipy.interpolate import PchipInterpolator
    f = PchipInterpolator(q, w)
    qs = q if LITE[0] else np.unique(np.concatenate([q, np.linspace(0, 1, 30)]))
    ph = m.rng.random(4) * 9
    # Le vert-de-gris coule des cordons vers la lèvre : peint dans la couleur des sommets, fondu dans le bronze.
    big = 20 if LITE[0] else 120 if R > 2 else 72 if R > 1 else sides
    T, Q = np.meshgrid(np.linspace(0, 2 * PI, big + 1), qs, indexing="xy")
    rr = f(Q) * R + .012 * R * np.maximum(0, np.cos(T * ribs)) ** 12 * (Q > .14) * (Q < .9)
    g = np.zeros(Q.shape)
    for i in range(int(60 * rust)):
        a0, top, L, w0 = m.rng.uniform(0, 2 * PI), m.rng.choice([.96, .79, .62, .30]), m.rng.uniform(.15, .75), m.rng.uniform(.02, .11)
        along = np.clip((top - Q) / L, 0, 1.2)
        d = np.abs((T - a0 - .03 * np.sin(Q * 22 + i) + PI) % (2 * PI) - PI)
        g += np.exp(-(d / (w0 * (1.15 - .7 * along))) ** 2) * (Q < top) * np.clip(1.15 - along, 0, 1) * m.rng.uniform(.5, 1.0)
    g += rust * .35 * (.5 + .5 * np.sin(T * 5 + ph[0]) * np.sin(T * 13 + Q * 9 + ph[1])) * np.exp(-Q / .10)
    g = np.clip(g, 0, 1)[..., None]
    tone = (.80 + .24 * Q) * (1 - .12 * np.sin(T * 7 + Q * 6 + ph[2]) * np.sin(T * 17 + ph[3]))
    col = tone[..., None] * ((1 - g) + g * np.array([.55, 1.18, 1.48]))
    P = polar(T, rr, y + Q * H) + np.array(c)
    dq = np.gradient(f(qs) * R, qs * H)[:, None]
    m.grid("bronze", P, np.stack([T * R, Q * H], 2), col, N=unit(np.stack([np.cos(T), np.broadcast_to(-dq, T.shape), np.sin(T)], 2)))
    for s, th in ((.005, .030), (.125, .016), (.165, .016), (.60, .014), (.755, .020), (.79, .014)):
        anneau(m, f(s) * R + .01, y + s * H, th * R * .55 + .012, tone=1.05, c=c, sides=sides)
    if not LITE[0]:
        n = max(10, int(R * 9))
        for i in range(n):    # frise
            a = i * 2 * PI / n; s = .285; rr = f(s) * R + .012
            d = polar(a, 1, 0); t = V3(-d[2], 0, d[0]); o = np.array(c) + d * rr + V3(0, y + s * H, 0)
            b = .085 * R ** .5
            pts = [o + V3(0, b * 1.5, 0) - d * .02, o + t * b, o - V3(0, b * 1.5, 0), o - t * b]; tip = o + d * .05
            for j in range(4):
                T = [tip, pts[j], pts[(j + 1) % 4]]; nn = np.cross(T[1] - T[0], T[2] - T[0])
                if nn @ d < 0:
                    T = [T[0], T[2], T[1]]; nn = -nn
                m.tris("or", T, [unit(nn)] * 3, [(0, 0), (.1, 0), (0, .1)], np.full(3, .95))
    if mouth:    # dedans de la cloche, noir de suie
        m.lathe("bronze", [(f(s) * R * .93, y + s * H * .96 + .01) for s in np.linspace(0, .95, 10)][::-1], c, sides, .28)
        anneau(m, R * .965, y + .01, .05 * R, tone=.8, c=c, sides=sides)
    if crown:    # couronne : les anses par où l'on a tiré la cloche du moule
        for i in range(3):
            th = np.linspace(-.15 * PI, 1.15 * PI, 14); e = polar(i * PI / 3, 1, 0)
            k = .17 * R ** .7
            tube(m, np.array(c) + e * (np.cos(th) * k)[:, None] + V3(0, 1, 0) * (y + H - .03 + (np.sin(th) + .3) * k * 1.25)[:, None], .045 * R ** .7, "bronze", .9, sides=7)
        m.lathe("or", [(.06, 0), (.10, .07), (.05, .16), (.001, .22)], (c[0], y + H + .19 * R ** .7, c[2]), 10, 1.0)


def porte_ronde(m, z, R=.95, lit=True):
    """Porte ronde en bronze, à moitié enterrée par son seuil ; cadre en tore clouté, heurtoir, ferrures en rayons. Face à +z."""
    cy = R * .84
    th = np.linspace(-.20 * PI, 1.20 * PI, 9 if LITE[0] else 30)
    ring = lambda r, zz: np.stack([np.cos(th) * r, cy + np.sin(th) * r, np.full(len(th), zz)], 1)
    tube(m, ring(R + .13, z + .16), .155, "bronze", .85, sides=10)
    tube(m, ring(R + .33, z + .06), .09, "fer_noir", .9, sides=8)
    n = 22
    a = np.linspace(0, 2 * PI, n + 1)
    disc = np.array([[V3(0, cy, z + .12), V3(np.cos(a[i]) * R, max(.02, cy + np.sin(a[i]) * R), z + .06), V3(np.cos(a[i + 1]) * R, max(.02, cy + np.sin(a[i + 1]) * R), z + .06)] for i in range(n)]).reshape(-1, 3)
    m.tris("bronze", disc, np.repeat(V3(0, 0, 1)[None], 3 * n, 0), disc[:, :2], np.full(3 * n, .62))
    if LITE[0]:
        return
    for i in range(8):
        d = V3(np.cos(i * PI / 4), np.sin(i * PI / 4), 0)
        e = V3(0, cy, 0) + d * (R - .06)
        if e[1] > .05:
            m.beam(V3(0, cy, z + .13) + d * .20, V3(0, e[1], z + .11) * V3(0, 1, 1) + V3(e[0], 0, 0), .11, .035, "fer_noir", up=(0, 0, 1), tone=.9, segs=1, bend=0)
    for i in range(11):
        t = -.12 * PI + i * 1.24 * PI / 10
        m.blob("or", (np.cos(t) * (R + .13), cy + np.sin(t) * (R + .13), z + .31), .05, 1.0, sides=8, lump=0)
    m.lathe("or", [(.24, -.03), (.25, .02), (.17, .05), (.001, .06)], (0, 0, 0), 2, 0) if False else None
    with m.at((0, cy, z + .12), pitch=PI / 2):
        m.lathe("or", [(.25, .0), (.25, .03), (.18, .055), (.08, .06), (.001, .085)], sides=18, tone=.95)
    q = np.linspace(0, 2 * PI, 17)
    tube(m, np.stack([np.cos(q) * .13, cy - .13 + np.sin(q) * .13, np.full(17, z + .24)], 1), .022, "fer_noir", 1.1, sides=6)
    for k in range(2):
        m.block((0, .05 - .10 * k, z + .45 + .38 * k), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 2.1 + .4 * k, .16, .55, "basalte", 1.25)


def oculus(m, r=.34):
    """Fenêtre à six pans, verre de feu, cadre de bronze et croisillon. Plan z = 0."""
    a = np.arange(7) * PI / 3 + PI / 6
    P = np.stack([np.cos(a) * r, np.sin(a) * r, a * 0 + .03], 1)
    tri = np.array([[V3(0, 0, .03), P[i], P[i + 1]] for i in range(6)]).reshape(-1, 3)
    m.tris("vitrail", tri, np.repeat(V3(0, 0, 1)[None], 18, 0), tri[:, :2], np.repeat([[1.0, .72, .35]], 18, 0))
    for i in range(6):
        m.beam(P[i] * V3(1.1, 1.1, 1), P[i + 1] * V3(1.1, 1.1, 1), .09, .14, "bronze", up=(0, 0, 1), tone=.85, segs=1, bend=0)
        if i < 3 and not LITE[0]:
            m.beam(P[i] + V3(0, 0, .02), P[i + 3] + V3(0, 0, .02), .03, .03, "fer_noir", up=(0, 0, 1), tone=.8, segs=1, bend=0)


def coulee(m, P, w, tone=1.0, bank=True):
    """Rigole de métal fondu, le long de P, large de 2w : blanche au milieu, rouge au bord."""
    P = np.array(P, float); d = unit(np.gradient(P, axis=0))
    s = unit(np.cross(d, V3(0, 1, 0) if abs(d[:, 1]).mean() < .7 else V3(0, 0, 1)))
    v = np.linspace(-1, 1, 7)
    n = np.cross(s, d); n = n * np.sign((n * V3(0, 1, .6)).sum(1))[:, None]
    G = P[:, None] + s[:, None] * v[None, :, None] * w + n[:, None] * (.25 * w * (1 - v ** 2))[None, :, None]
    c = np.repeat((.25 + 1.15 * (1 - np.abs(v)) ** .8)[None], len(P), 0) * tone * m.rng.uniform(.8, 1.15, (len(P), 1))
    N = np.broadcast_to(n[:, None], G.shape)
    col = np.stack([c, c * np.clip(c, .5, 1.2), c * np.clip(c - .4, .2, .9)], 2)
    m.grid("fonte", G, np.stack(np.broadcast_arrays(v[None], np.arange(len(P))[:, None]), 2), col, N=N)
    if bank:
        for e in (-1, 1):
            tube(m, P + s * e * (w + .05) + V3(0, .03, 0), .07, "bronze", .55, sides=6)


def maison_cloche(m, R=2.55, H=1.95):
    """Maison ronde : couronne d'orgues, cloche pour toit, porte ronde vers +z."""
    m.lathe("basalte", [(R - .05, -.3), (R - .05, H + .4)], sides=24, tone=.55)
    r = .33
    for ring, (rad, n) in enumerate(((R + .05, 27), (R + .58, 30))):
        for i in range(n):
            a = (i + .5 * ring) * 2 * PI / n; d = abs((a - PI / 2 + PI) % (2 * PI) - PI)
            if d * rad < (1.20 if ring == 0 else 1.45):
                continue
            wave = .5 + .5 * np.sin(a * 2 + 1.0)
            h = H + .25 + m.rng.uniform(-.12, .12) if ring == 0 else .35 + 1.2 * wave * m.rng.uniform(.5, 1.05) + .55 * np.exp(-(d * rad - 1.5) ** 2 * 3)
            win = min(abs((a - w + PI) % (2 * PI) - PI) for w in (.05, PI - .05, 1.5 * PI))
            if ring == 1 and win * rad < .45:
                h = .55
            hexcol(m, np.cos(a) * rad, np.sin(a) * rad, h, r, turn=-a, cap=ring == 1 and m.rng.random() < .10)
    m.lathe("basalte", [(R + .2, -.1), (R + .2, H + .1)], sides=24, tone=.4)
    for w in (.05, PI - .05, 1.5 * PI):
        with m.at((np.cos(w) * (R + .36), 1.30, np.sin(w) * (R + .36)), yaw=PI / 2 - w):
            oculus(m)
    porte_ronde(m, R + .30)
    cloche(m, R + .95, 3.9, H + .05, ribs=14)
    for s in (-1, 1):    # deux consoles sous la lèvre, près de la porte
        tube(m, [(s * 1.45, 1.25, R + .30), (s * 1.50, 1.75, R + .62), (s * 1.50, H + .12, R + .60)], .07, "bronze", .7, sides=7)
    # Conduit : trois colonnes serrées derrière la cloche, la plus haute fume.
    for x, z, h in ((.0, -R - .95, 4.9), (.50, -R - .75, 3.9), (-.50, -R - .78, 3.3), (.27, -R - 1.3, 2.4), (-.3, -R - 1.3, 1.7)):
        hexcol(m, x, z, h, .33, cap=h > 4)
    with m.at((1.72, 1.55, R + .55)):
        creuset(m, .15, 0)


def creuset(m, r=.25, y=0.0):
    """Creuset de bronze plein de métal fondu, pendu par trois chaînes."""
    m.lathe("bronze", [(.02, y - r * 1.25), (r * .55, y - r * 1.05), (r * .95, y - r * .45), (r * 1.05, y), (r * 1.16, y + r * .06), (r * .98, y + r * .08), (r * .92, y - r * .1)], sides=10 if LITE[0] else 18, tone=.75)
    m.lathe("fonte", [(r * 1.0, y + r * .02), (r * .85, y + r * .24), (r * .45, y + r * .36), (.001, y + r * .40)], sides=12, tone=1.1, tint=(1, .9, .6))
    for i in range(3):
        a = i * 2 * PI / 3 + .5
        tube(m, [polar(a, r, y + r * .05), (0, y + r * 2.1, 0)], .010 + .02 * r, "fer_noir", 1.0, sides=5)


def halle_orgue(m, L=9.0, D=6.0, H=2.4):
    """La halle : façade en grandes orgues, trois cloches l'une derrière l'autre de plus en plus petites."""
    def front(x, z):
        ax = abs(x)
        if z > D / 2 - .3:
            if ax < 1.45 and z > -9:
                return None
            return 1.2 + 3.9 * np.exp(-((ax - 1.9) / 1.6) ** 2) + .55 * np.cos(ax * 4.2) * (ax > 2) + m.rng.uniform(-.15, .15)
        if ax > L / 2 - .35 or z < -D / 2 + .3:
            return H + .35 * np.sin(x * 1.7 + z * 2.3) + m.rng.uniform(-.2, .2)
        return None
    orgue(m, front, -L / 2, L / 2, -D / 2, D / 2 + .5, .32, cap=.06)
    for z, s in ((-D / 2 + .1, 1), (D / 2 - .25, 1)):
        m.wall("basalte", (L / 2 * -s, 0, z), (L * s, 0, 0), (0, H, 0), tone=.45)
        m.wall("basalte", (L / 2 * s, 0, z), (-L * s, 0, 0), (0, H, 0), tone=.45)
    with Scale(m, 1.22):
        porte_ronde(m, (D / 2 + .28) / 1.22, 1.02)
    # Linteau : colonnes courtes posées sur le cadre de la porte.
    for i, x in enumerate(np.linspace(-1.11, 1.11, 5)):
        h0 = 2.72 - .18 * abs(x) ** 2
        hexcol(m, x, D / 2 + .15, 5.2 - .65 * abs(x) + .1 * (i % 2), .32, y0=h0)
    for x, R, h in ((0, 3.35, 4.9), (-3.15, 1.95, 2.9), (3.15, 1.95, 2.9)):
        cloche(m, R, h, H + .05, (x, 0, -.25), ribs=12 if x else 16)
    for s in (-1, 1):
        for z in (-1.2, 1.3):
            with m.at((s * (L / 2 + .33), 1.35, z), yaw=s * PI / 2):
                oculus(m, .38)
        with m.at((s * 2.9, 1.85, D / 2 + .85)):
            creuset(m, .22)
        tube(m, [(s * 2.9, 3.0, D / 2 + .3), (s * 2.9, 2.95, D / 2 + .8), (s * 2.9, 2.35, D / 2 + .85)], .045, "fer_noir", .9, sides=6)


def grand_bourdon(m):
    """Le Grand Bourdon : une cloche de sept mètres entre deux falaises d'orgues, pendue au-dessus d'un bassin de fonte ; une coulée tombe derrière elle."""
    def cliff(x, z):
        ax = abs(x)
        edge = 3.5 + .25 * np.sin(z * 2)
        if z < -3.0 and ax < 4.2:    # fond : orgues basses, la coulée passe par l'échancrure
            return None if ax < .55 and z > -3.6 else 6.2 + 2.6 * (ax / 4) ** 2 - .9 * (-3.0 - z) * 0 + m.rng.uniform(-.35, .35) + (-.9 if ax < .9 else 0)
        if ax < edge or z > 3.1:
            return None
        t = (ax - edge) / 3.6
        h = 12.6 * (1 - t ** 1.25) * (1 - .055 * (z + .3) ** 2) + .6 * np.sin(x * 2.1 + z * 1.3) + m.rng.uniform(-.35, .35)
        return max(.5, h) if h > .1 else None
    orgue(m, cliff, -7.2, 7.2, -4.4, 3.2, .46, cap=.05)
    # Joug : une poutre de bronze d'une falaise à l'autre.
    for dz in (-.42, .42):
        m.beam((-4.7, 11.25, dz), (4.7, 11.25, dz), .55, .75, "bronze", tone=.70, segs=4, bend=0)
    for x in np.linspace(-3.2, 3.2, 9):
        m.beam((x, 11.25, -.75), (x, 11.25, .75), .28, .95, "fer_noir", tone=.9, segs=1, bend=0)
    for s in (-1, 1):
        for dz in (-.5, .5):
            chain(m, (s * .55, 10.9, dz), (s * .45, 9.5, dz * .7), .42, .06, 0, .9)
    cloche(m, 3.0, 6.0, 3.35, ribs=16, rust=.75, mouth=True)
    tube(m, [(0, 8.5, 0), (0, 4.0, 0)], .12, "fer_noir", .8)
    m.blob("fer_noir", (0, 3.35, 0), .52, .9, lump=0, sides=16)
    # Bassin : margelle d'orgues basses, métal en fusion.
    a = LOOP(40)[:-1]
    for i, t in enumerate(a):
        hexcol(m, np.cos(t) * 3.05, np.sin(t) * 3.05, .48 + .10 * (i % 2) + m.rng.uniform(-.04, .04), .30, turn=-t, cap=i % 5 == 0)
    rr = np.linspace(0, 2.85, 8); th = LOOP(28)
    A, B = np.meshgrid(th, rr, indexing="ij")
    v = np.sin(A * 3 + B * 2.1) * np.sin(B * 4.3 - A * 2) + .6 * np.sin(A * 5 + B * 7)
    k = np.clip(.62 + .50 * v, .06, 1.25)
    G = polar(A, B, .36 + .02 * v)
    m.grid("fonte", G, G[..., [0, 2]], np.stack([k, k * np.clip(k, .4, 1.1), k * np.clip(k - .45, .1, .8)], 2), N=np.broadcast_to(V3(0, 1, 0), G.shape))
    q = np.linspace(0, 1, 24)
    coulee(m, np.stack([.05 * np.sin(q * 9), 5.5 - 5.2 * q ** 1.6, -3.5 + .9 * np.clip(q * 3, 0, 1) ** .7 + .0 * q], 1), .38, bank=False)
    m.block((0, 5.35, -3.7), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 1.3, .35, 1.4, "bronze", .7)
    for s in (-1, 1):    # creusets de veille
        with m.at((s * 3.55, 2.9, 3.0)):
            creuset(m, .34)
        tube(m, [(s * 3.9, 4.3, 2.3), (s * 3.55, 4.35, 2.9), (s * 3.55, 3.6, 3.0)], .07, "fer_noir", .9)
        for i in range(3):    # marches
            m.block((0, .05 + .12 * i, 3.95 - .3 * i), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 2.6 - .3 * i, .2, .4, "basalte", 1.2) if s > 0 else None


def lampe_creuset(m):
    """Lampadaire : colonne de basalte, crosse de bronze, creuset (lueur à 2,35 m, 0,62 m vers +z)."""
    hexcol(m, 0, 0, 1.55, .17, cap=True)
    for x, z, h in ((.28, -.08, .55), (-.20, -.22, .38), (-.16, .24, .22)):
        hexcol(m, x, z, h, .16)
    q = np.linspace(0, 1, 18)
    tube(m, np.stack([q * 0, 1.55 + 1.55 * np.sin(q * PI * .62) ** .9 * 1.0, .62 * smooth(q, .15, 1)], 1), .050 - .018 * q, "bronze", .85, sides=8)
    with m.at((0, 2.32, .62)):
        creuset(m, .24)


def porte_torque(m, R=2.75):
    """La porte du bourg : un torque de bronze grand ouvert, planté entre deux bouquets d'orgues, une cloche à chaque bout."""
    def side(x, z):
        ax = abs(x)
        d = np.hypot((ax - 4.5) / 1.35, (z + .15) / 1.15)
        return None if d > 1 or ax < 3.5 else 4.3 * (1 - d ** 1.5) + .6 + m.rng.uniform(-.2, .2)
    orgue(m, side, -5.9, 5.9, -1.3, 1.1, .36, cap=.1)
    th = np.linspace(-.30 * PI, 1.30 * PI, 60)
    cy = 2.35
    r = .34 - .05 * np.cos(np.linspace(-PI, PI, 60))
    P = np.stack([np.cos(th) * (R + .35), cy + np.sin(th) * (R + .2), th * 0], 1)
    P = P[P[:, 1] > -.4]; r = .36
    tube(m, P, r * .62, "bronze", .8, sides=14)
    for k in range(2):    # deux brins tordus autour du jonc
        f = np.linspace(0, 1, 30 if LITE[0] else 150); a = f * 46 + k * PI
        i = f * (len(P) - 1); j = np.minimum(i.astype(int), len(P) - 2); w = (i - j)[:, None]
        C = P[j] * (1 - w) + P[j + 1] * w; rad = unit(C - V3(0, cy, 0))
        tube(m, C + rad * (np.cos(a) * r * .66)[:, None] + V3(0, 0, 1) * (np.sin(a) * r * .66)[:, None], .085, "or" if k else "bronze", .9, sides=6)
    top = cy + R + .2
    m.lathe("bronze", [(.34, -.30), (.42, -.1), (.42, .1), (.34, .30)], (0, top, 0), 16, .8)
    for x in (-.95, 0, .95):
        y = cy + np.sqrt((R + .2) ** 2 - x * x) - .35
        tube(m, [(x, y + .1, 0), (x, y - .45, 0)], .018, "fer_noir", 1)
        cloche(m, .30 if x else .42, .46 if x else .64, y - (.95 if x else 1.15), (x, 0, 0), sides=18, ribs=6, rust=0, mouth=True)
    for s in (-1, 1):
        with m.at((s * 3.35, 1.9, 1.25)):
            creuset(m, .20)
        tube(m, [(s * 3.8, 2.75, .8), (s * 3.35, 2.8, 1.15), (s * 3.35, 2.3, 1.25)], .04, "fer_noir", .9, sides=6)


def muret_orgue(m, L=2.6):
    """Clôture : orgues basses, une chaîne de bronze d'un chapeau à l'autre (section de 2,6 m)."""
    n = 6; r = L / n / S3
    for row in (0, 1):
        for i in range(n - row):
            x = -L / 2 + L * (i + .5 + .5 * row) / n
            hexcol(m, x, -r * 1.5 * row, (.62 + .28 * np.sin(i * 1.9 + row) + m.rng.uniform(-.06, .06)) * (1 if row == 0 else .7), r, turn=0)
    for s in (-1, 1):
        x = s * (L / 2 - L / n * .5)
        hexcol(m, x, 0, 1.12, r * .95, cap=True)
    chain(m, (-L / 2 + .25, 1.1, .0), (L / 2 - .25, 1.1, .0), .15, .020, .07, 1.2)


def gemme(m, p, r, tint):
    crystal(m, p, r * 2.4, r, "verre_elfe", (m.rng.uniform(-.9, .9), m.rng.uniform(-.9, .9)))
    lst = m.parts["verre_elfe"]; a = lst[-1]; lst[-1] = (a[0], a[1], a[2], a[3] * np.array(tint))


def etal_nain(m):
    """Étal : comptoir d'orgues sous une demi-cloche, gemmes, lingots et pains noirs."""
    for i in range(7):
        x = -1.35 + .45 * i
        hexcol(m, x, 0, .66 + .03 * (i % 2), .26); hexcol(m, x + .22, -.39, .62, .26)
    m.block((0, .78, -.15), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 3.2, .10, 1.0, "bronze", .75)
    for s in (-1, 1):
        for z, h in ((-.75, 2.25), (.45, 2.05)):
            tube(m, [(s * 1.5, -.1, z), (s * 1.5, 1.2, z), (s * 1.38, h, z)], .055, "fer_noir", 1.0, sides=7)
    # Auvent : tranche de cloche couchée, lèvre vers le client.
    t = np.linspace(-PI / 2, PI / 2, 25); q = np.linspace(0, 1, 9)
    A, Q = np.meshgrid(t, q, indexing="ij")
    rr = 1.0 + .22 * Q ** 4
    P = np.stack([np.sin(A) * 1.62 * rr, 1.95 + np.cos(A) * .78 * rr, -.95 + 1.75 * Q], 2)
    N = unit(np.stack([np.sin(A), np.cos(A) * 1.6, A * 0], 2))
    m.grid("bronze", P, np.stack([A * 1.4, Q * 1.75], 2), .85 + .1 * np.sin(A * 14), N=N)
    m.grid("bronze", P - N * .03, np.stack([A * 1.4, Q * 1.75], 2), np.full(A.shape, .35), N=-N)
    tube(m, P[:, -1], .045, "or", .9, sides=8); tube(m, P[:, 0], .035, "bronze", .8, sides=6)
    for i in range(3):
        for j in range(3 - i):
            m.beam((-1.15 + .17 * j + .085 * i, .875 + .085 * i, -.05), (-1.15 + .17 * j + .085 * i, .875 + .085 * i, .24), .14, .08, "or" if (i + j) % 2 else "bronze", tone=1.0, segs=1, bend=0)
    with m.at((-.35, .84, .0)):
        m.lathe("fer_noir", [(.02, .0), (.20, .01), (.26, .09), (.24, .09), (.02, .05)], sides=14, tone=1)
        for i in range(12):
            gemme(m, polar(m.rng.uniform(0, 6.3), .15 * np.sqrt(m.rng.random()), .11 + .02 * (i % 3)), .045, [(1.3, .35, .2), (.3, .9, .5), (1.2, .8, .25), (.5, .5, 1.3)][i % 4])
    for i, (x, z) in enumerate(((.25, .05), (.55, .12), (.40, -.22), (.72, -.18))):
        miche(m, (x, .86, z), .13)
    with m.at((1.15, .83, -.02)):
        panier(m, .22, .16, fill=(navet, 14))


def source_nain(m):
    """Fontaine : trois vasques à six pans en escalier, l'eau chaude sort d'une petite cloche retournée."""
    def rim(x, z, r, h, water):
        for i in range(6):
            a = i * PI / 3; b = a + PI / 3
            p, q = polar(a, r, h / 2)[()] + V3(x, 0, z), polar(b, r, h / 2) + V3(x, 0, z)
            m.block((p + q) / 2, unit(q - p), V3(0, 1, 0), unit(np.cross(q - p, V3(0, 1, 0))), np.linalg.norm(q - p) + .08, h, .18, "basalte", m.rng.uniform(.95, 1.25))
            hexcol(m, p[0], p[2], h + .10, .15, cap=i % 2 == 0)
        a = np.arange(7) * PI / 3
        W = polar(a, r - .03, water) + V3(x, 0, z)
        t = np.array([[V3(x, water, z), W[i + 1], W[i]] for i in range(6)]).reshape(-1, 3)
        m.tris("eau_elfe", t, np.repeat(V3(0, 1, 0)[None], 18, 0), t[:, [0, 2]], np.full(18, 1.0))
    rim(0, 0, 1.02, .62, .52)
    hexcol(m, 0, 0, 1.25, .30); 
    for i in range(6):
        hexcol(m, *(np.cos(i * PI / 3 + .5) * .5, np.sin(i * PI / 3 + .5) * .5), .70 + .28 * (i % 3), .24)
    m.lathe("bronze", [(.05, 1.20), (.20, 1.28), (.30, 1.48), (.36, 1.70), (.50, 1.86), (.53, 1.88), (.47, 1.89), (.32, 1.74), (.02, 1.70)], sides=24, tone=.9)
    m.lathe("eau_elfe", [(.43, 1.84), (.001, 1.86)], sides=20, tone=1.1)
    for i in range(6):
        a = i * PI / 3 + .25; q = np.linspace(0, 1, 9)
        tube(m, polar(a, .50 + .28 * q ** .6, 1.87 - 1.34 * q ** 2), .020 + .012 * q, "eau_elfe", 1.5, sides=6)


def forge_nain(m):
    """La forge, sous une cloche percée portée par quatre orgues ; même foyer et même enclume qu'ailleurs."""
    forge(m, shelter=False)
    for sx in (-1, 1):
        for sz in (-1, 1):
            hexcol(m, sx * 1.95, sz * 1.55, 2.45, .27, cap=True)
            hexcol(m, sx * 2.25, sz * 1.95, .9 + .3 * sx * sz, .27); hexcol(m, sx * 2.40, sz * 1.45, .5, .27)
    with m.at((0, 0, 0)):
        R0 = 2.75
        cloche(m, R0, 1.9, 2.45, ribs=12, crown=False, mouth=True)
    m.lathe("bronze", [(.95, 4.22), (.66, 4.36), (.56, 4.62), (.58, 4.90), (.72, 5.02)], sides=18, tone=.6)
    m.block((-1.15, .30, 1.15), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), .5, .5, .4, "basalte", 1.1) if False else None
    coulee(m, [(.78, .55, -.35), (1.2, .48, -.35), (1.7, .42, -.35)], .06)
    for i in range(3):
        m.beam((1.45 + .17 * i, .36, -.55), (1.45 + .17 * i, .36, -.15), .13, .10, "fonte" if i == 0 else "bronze", tone=.9, segs=1, bend=0)
    for x in (1.45, 1.79):
        m.block((x, .15, -.35), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), .30, .32, .55, "basalte", 1.1)


def borne_nain(m):
    """Borne : colonne cerclée, une clochette sous une potence de bronze (sommet à 2,2 m)."""
    hexcol(m, 0, 0, 1.45, .27)
    for x, z, h in ((.42, .12, .7), (-.36, .25, .5), (.05, -.46, .95), (-.42, -.2, .3)):
        hexcol(m, x, z, h, .25)
    for y in (.95, 1.25):
        m.lathe("bronze", [(.27, y - .06), (.31, y - .03), (.31, y + .03), (.27, y + .06)], sides=6, tone=.9)
    q = np.linspace(0, PI, 15)
    tube(m, np.stack([np.cos(q) * .24, 1.42 + np.sin(q) * .80, q * 0], 1), .045, "bronze", .85, sides=8)
    cloche(m, .21, .36, 1.62, sides=18, ribs=6, rust=0, mouth=True)
    m.blob("or", (0, 2.24, 0), .07, 1.0, lump=0)


def banc_nain(m):
    for s in (-1, 1):
        hexcol(m, s * .55, 0, .36, .24); hexcol(m, s * .97, -.05, .62, .20, cap=True)
    m.block((0, .41, 0), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 1.6, .10, .46, "bronze", .8)


def rigole(m, L=3.0):
    """Une rigole de fonte à ras du sol, entre deux rangs de pavés (section de 3 m, le long de z)."""
    z = np.linspace(-L / 2, L / 2, 14)
    coulee(m, np.stack([.03 * np.sin(z * 4), z * 0 + .03, z], 1), .13)
    for s in (-1, 1):
        for i in range(8):
            m.block((s * .33, .0, -L / 2 + L * (i + .5) / 8), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), .26, .12, L / 8 - .02, "basalte", m.rng.uniform(.9, 1.3))


def orgues(m):
    """Bouquet d'orgues naturelles, pour les abords du bourg et les champs de bataille."""
    f = lambda x, z: (lambda d: None if d > 1 else (4.6 * (1 - d ** 1.3) + .3) * (1 + .15 * np.sin(x * 3 + z * 2)) + m.rng.uniform(-.25, .25))(np.hypot((x - .4) / 2.3, z / 1.8))
    orgue(m, f, -2.4, 2.9, -1.9, 1.9, .40)


FAR = ["maison_cloche", "halle_orgue", "grand_bourdon", "porte_torque", "muret_orgue", "borne_nain", "lampe_creuset", "orgues"]
NAMES = [maison_cloche, halle_orgue, grand_bourdon, lampe_creuset, porte_torque, muret_orgue, etal_nain, source_nain, forge_nain, borne_nain, banc_nain, rigole, orgues]
if __name__ == "__main__":
    for i, f in enumerate(NAMES):
        if len(sys.argv) > 1 and f.__name__ not in sys.argv[1:]:
            continue
        for lite in ([False, True] if f.__name__ in FAR else [False]):
            LITE[0] = lite
            m = Model(511 + i)
            f(m)
            m.parts = {k: [Model.face_out(p) for p in v] for k, v in m.parts.items()}
            save(OUT + f.__name__ + ("_loin" if lite else "") + ".glb", m.surfaces())
        LITE[0] = False
