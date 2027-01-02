"""Bâtiments des trolls (Gauche). Usage : ~/bl/bin/python tools/build_goulu.py [nom…]
Pont-Goulu, ville de péagers sous un pont : tout ce qui a voulu passer sans payer est resté. Les maisons sont des bateaux retournés ou plantés debout,
les murs des galets de rivière, les portes des gouvernails ; chaînes, ancres, mousse et champignons partout. Le pont lui-même est une tête de troll dont l'arche est la bouche."""
import sys
import numpy as np
from fantasykit import *
from build_trees import save
from build_village import OUT, forge

PI = np.pi
ROUGE, OCRE, VERT, BLEU = (.52, .15, .09), (.62, .42, .12), (.20, .36, .22), (.13, .33, .40)
BOIS = (.54, .51, .47)       # des années dans l'eau : gris brun, jamais blond
GRIS, PALE = (.62, .58, .50), (.86, .80, .68)
AMANITE, ORANGE, VIOLET = (.62, .09, .05), (.74, .34, .08), (.38, .20, .46)


_tube = tube


def tube(m, P, r, mat="or", tone=1.0, tint=(1, 1, 1), sides=10, caps=True):
    """Leur bronze est terni."""
    if mat == "bronze":
        tone *= .62
    _tube(m, P, r, mat, tone, tint, sides, caps)


def polar(a, r, y):
    a, r, y = np.broadcast_arrays(np.asarray(a, float), np.asarray(r, float), np.asarray(y, float))
    return np.stack([np.cos(a) * r, y, np.sin(a) * r], -1)


def disque(m, c, r, mat, z=0.0, tone=1.0, tint=(1, 1, 1), n=24):
    """Disque face à +Z."""
    a = LOOP(n); P = np.stack([c[0] + np.cos(a) * r, c[1] + np.sin(a) * r, a * 0 + c[2] + z], 1)
    tri = np.stack([np.repeat([[c[0], c[1], c[2] + z]], n, 0), P[:-1], P[1:]], 1).reshape(-1, 3)
    m.tris(mat, tri, np.repeat([[0, 0, 1.0]], len(tri), 0), tri[:, :2], np.repeat((tone * np.array(tint))[None], len(tri), 0))


def hublot(m, c, r=.34, lit=True):
    """Hublot : gros cercle de bronze riveté, verre éclairé, croisillon."""
    a = LOOP(22)
    tube(m, np.stack([c[0] + np.cos(a) * r, c[1] + np.sin(a) * r, a * 0 + c[2]], 1), r * .26, "bronze", 1, sides=9, caps=False)
    disque(m, c, r, "vitre" if lit else "noir", .02)
    for i in range(6):
        m.blob("or", (c[0] + np.cos(i * PI / 3) * r, c[1] + np.sin(i * PI / 3) * r, c[2] + r * .24), r * .12, 1, lump=0, sides=7)
    for d in ((r, 0), (0, r)):
        tube(m, [(c[0] - d[0], c[1] - d[1], c[2] + .05), (c[0] + d[0], c[1] + d[1], c[2] + .05)], r * .07, "bronze", .8, sides=6)


def porte(m, z=0.0, w=1.25, h=2.35, tint=ROUGE, y=0.0):
    """Porte ronde en planches, cadre en gros cordage, pentures, anneau ; elle est taillée pour un troll."""
    a = np.linspace(0, PI, 15); W = w / 2; top = h - W
    edge = [(-W, y, z)] + [(-np.cos(t) * W, y + top + np.sin(t) * W, z) for t in a] + [(W, y, z)]
    n = 6
    for i in range(n):
        x0, x1 = -W + w * i / n + .008, -W + w * (i + 1) / n - .008; xm = (x0 + x1) / 2
        hh = top + np.sqrt(max(.01, W * W - xm * xm))
        m.beam((xm, y, z + .03), (xm, y + hh - .03, z + .03), x1 - x0, .07, "planche", up=(0, 0, 1), tone=m.rng.uniform(.8, 1.05), tint=tint)
    tube(m, np.array(edge) + [0, 0, .07], .115, "chene", .75, sides=9)
    for yy in (.45, top - .05):
        m.beam((-W + .05, y + yy, z + .10), (W - .15, y + yy, z + .10), .12, .035, "fer", up=(0, 0, 1), tone=.5)
        for x in np.linspace(-W + .14, W - .25, 4):
            m.blob("fer", (x, y + yy, z + .125), .042, .8, lump=0, sides=7)
    r = LOOP(14); tube(m, np.stack([W * .5 + .10 * np.cos(r), y + 1.05 + .10 * np.sin(r), r * 0 + z + .13], 1), .022, "or", 1, sides=6, caps=False)
    m.boulder((0, y - .02, z + .55), (w * .62, .16, .48), .85, 2)


def champignon(m, p, R=.4, H=.6, tint=AMANITE, spots=True, lean=(0, 0), glow=False):
    """Champignon dodu : pied renflé, chapeau épais à bord roulé, pois en relief."""
    p = np.array(p, float); L = np.array([lean[0], 0, lean[1]]) * H; t = np.linspace(0, 1, 9); s = 10 if R < .25 else 18
    tube(m, p + np.array([[0, H, 0]]) * t[:, None] + L * (t ** 2)[:, None], R * (.34 - .12 * np.sin(t * 2.2) + .10 * (1 - t) ** 3), "os", .95, PALE, sides=s // 2 + 3)
    with m.at(p + L + [0, H, 0], roll=-lean[0] * .5, pitch=lean[1] * .5):
        cap = [(R * .20, -.02 * R), (R * .80, -.10 * R), (R * .98, -.06 * R), (R * 1.02, .06 * R), (R * .96, .22 * R), (R * .78, .44 * R), (R * .50, .60 * R), (R * .22, .68 * R), (.001, .70 * R)]
        m.lathe("lueur" if glow else "chapeau", cap[2:], sides=s, tone=1, tint=tint, fn=lambda th, h: (.03 * R * np.sin(th * 3 + R * 9), .80 + .25 * np.clip(h / (.7 * R), 0, 1)))
        m.lathe("os", cap[:3], sides=s, tone=.62, tint=PALE)
        if spots:
            for i in range(9 if R > .25 else 4):
                a = i * 2.4; q = .25 + .62 * (i / 9 if R > .25 else i / 4); rr = R * np.sin(q * 1.45); yy = R * (.70 - .56 * q ** 2.2)
                m.blob("os", (np.cos(a) * rr, yy, np.sin(a) * rr), R * m.rng.uniform(.085, .15), 1.5, (1, .96, .84), squash=.55, lump=0, sides=8)


def touffe(m, pts, seed=0):
    for i, p in enumerate(pts):
        champignon(m, p, m.rng.uniform(.10, .22), m.rng.uniform(.14, .34), [AMANITE, ORANGE, ORANGE, VIOLET][(i + seed) % 4], i % 2 == 0, (m.rng.uniform(-.3, .3), m.rng.uniform(-.1, .4)))


def galets(m, a0, a1, rx, rz, h, size=.42, rows=None, gap=()):
    """Mur de gros galets de rivière en arc d'ellipse, sans mortier."""
    rows = rows or max(1, int(round(h / (size * .78)))); per = (rx + rz) / 2 * abs(a1 - a0); n = max(3, int(per / (size * .98)))
    for j in range(rows):
        for i in range(n):
            a = a0 + (a1 - a0) * (i + .5 * (j % 2) + .25) / n
            x, z = np.cos(a) * rx, np.sin(a) * rz; y = (j + .45) * h / rows
            if any(abs(x - g[0]) < g[1] and z * g[3] > 0 and y < g[2] for g in gap):
                continue
            with m.at((x, y, z), yaw=-a + PI / 2):
                s = size * m.rng.uniform(.52, .64)
                m.boulder((0, 0, 0), (s, h / rows * .62, size * .48), m.rng.uniform(.75, 1.05), 2 if not LITE[0] else 1, 9, .55)


def coque(m, L, W, H, rows=9, paint=ROUGE, sheer=.35, full=1.9, cut=None, seed=0, keel=True, pic=.9):
    """Bateau retourné : quille en haut, le long de X (demi-longueur L), demi-largeur W, hauteur H. Bordage à clins, un rang sur trois peint."""
    nu = 11 if LITE[0] else 41
    u = np.linspace(-1, 1, nu); b = W * np.clip(1 - np.abs(u) ** full, 0, 1) ** .80; ht = H * (1 - .30 * np.abs(u) ** 3)
    sag = sheer * np.abs(u) ** 2.2
    def at(ph, lift=0.0):
        c, s = np.cos(ph), np.sin(ph)
        return np.stack([u * L * (1 + .05 * c), -sag * (1 - c) + (ht + lift) * np.sign(c) * np.abs(c) ** .80, (b + lift) * np.sign(s) * np.abs(s) ** .86], 1)
    for side in (1, -1):
        for k in range(rows):
            p0, p1 = PI / 2 * k / rows, PI / 2 * (k + 1.10) / rows
            p1 = min(p1, PI / 2)
            P = np.stack([at(side * p0, .0), at(side * (p0 + p1) / 2, .030), at(side * p1, .055), at(side * p1, -.02)], 1)
            tint = np.array(paint if k % 3 == 1 else GRIS) * m.rng.uniform(.85, 1.12)
            wear = np.clip(.75 + .35 * np.sin(u * 9 + k * 2.1 + seed) * np.sin(u * 23 + k), .5, 1.1)
            C = (wear[:, None] * np.array([.72, .95, 1.10, .45]))[..., None] * tint
            if k % 3 == 1:      # peinture écaillée : le bois gris revient
                mix = np.clip(np.sin(u * 31 + k * 5 + seed) * np.sin(u * 13 + 1) * 1.8 - .55, 0, 1)[:, None, None]; C = C * (1 - mix) + np.array(GRIS) * .9 * mix
            run = np.linspace(0, PI / 2 * (W + H) / 2 / rows, 4); uv = np.stack(np.broadcast_arrays(run[None], (u * L)[:, None]), 2) + m.rng.random(2)
            N = None; g = np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1)); out = (g[nu // 2, 1] * np.array([0, P[nu // 2, 1, 1] + .3, P[nu // 2, 1, 2]])).sum() > 0
            m.grid("planche", P, uv, C, flip=not out)
    if keel:
        top = at(0.0, .10); e = at(PI / 2, .05); q = np.linspace(0, 1, 6)[1:, None]; bow = lambda i, s: top[i] * (1 - q) + np.array([e[i][0], e[i][1] - .25, 0]) * q + np.array([s * .22 * pic, 0, 0]) * np.sin(q * PI)
        ends = [*bow(0, -1)[::-1], *top, *bow(-1, 1)]
        tube(m, ends, .15, "chene", .62, sides=8)
        for i in range(2, nu - 2, 2 if LITE[0] else 5):
            m.blob("fer", top[i] + [0, .15, 0], .065, .7, lump=0, sides=7)
    for side in (1, -1):        # plat-bord épais
        e = at(side * PI / 2, .05); tube(m, e, .12, "chene", .70, sides=8)
    return at


def mousse(m, at, n=14, seed=0, u=(-.8, .8), ph=.9):
    """Coussins de mousse sur une coque."""
    for i in range(n if not LITE[0] else n // 3):
        q = at(m.rng.uniform(-ph, ph), .03); p = q[int(m.rng.uniform((u[0] + 1) / 2, (u[1] + 1) / 2) * (len(q) - 1))]
        m.blob("mousse", p, m.rng.uniform(.16, .42), m.rng.uniform(.8, 1.1), squash=.38, lump=.16, sides=10)


def cheminee(m, p, h=1.5, r=.26):
    for i in range(int(h / .30)):
        with m.at((p[0], p[1] + i * .30, p[2])):
            for k in range(5):
                a = k * 2 * PI / 5 + i * .6; m.boulder((np.cos(a) * r, .12, np.sin(a) * r), (.20, .19, .18), m.rng.uniform(.6, .9), 1, 8, .3)
    tube(m, [(p[0], p[1] + h - .1, p[2]), (p[0] + .05, p[1] + h + .55, p[2])], [.15, .17], "fer", .5, sides=10)
    m.lathe("fer", [(.30, 0), (.20, .14), (.001, .26)], (p[0] + .05, p[1] + h + .66, p[2]), 12, .5)


def ancre(m, p, s=1.0, yaw=0.0, roll=0.0, pitch=0.0):
    """Ancre à jas de bois, de hauteur 2 s, pied en p."""
    with m.at(p, yaw=yaw, roll=roll, pitch=pitch):
        tube(m, [(0, .05 * s, 0), (0, 1.75 * s, 0)], .085 * s, "fer", .55, sides=8)
        a = np.linspace(-1.15, 1.15, 15); tube(m, np.stack([.78 * s * np.sin(a), .78 * s * (1 - np.cos(a)) + .02, a * 0], 1), .10 * s * (1.1 - .5 * np.abs(a / 1.15)), "fer", .55, sides=8)
        for g in (1, -1):
            spike(m, (g * .66 * s, .36 * s, 0), (g * .90 * s, .82 * s, 0), .15 * s, tone=.6, sides=4)
        m.beam((-.58 * s, 1.50 * s, 0), (.58 * s, 1.50 * s, 0), .15 * s, .15 * s, "chene", tone=.7)
        for x in (-.30, .30):
            tube(m, [((x - .05) * s, 1.50 * s, 0), ((x + .05) * s, 1.50 * s, 0)], .115 * s, "fer", .6, sides=8)
        r = LOOP(14); tube(m, np.stack([.16 * s * np.cos(r), 1.90 * s + .16 * s * np.sin(r), r * 0], 1), .038 * s, "fer", .6, sides=6, caps=False)


def lanterne(m, p, s=1.0, tint=(1, 1, 1), mat="lueur"):
    """Gros fanal de bateau, verre bombé, cage de fer."""
    with m.at(p):
        m.lathe(mat, [(.10 * s, -.18 * s), (.17 * s, -.06 * s), (.17 * s, .06 * s), (.10 * s, .18 * s)], sides=12, tint=tint)
        for y in (-.20, .20):
            m.lathe("bronze", [(.001, y * s - .03 * s), (.17 * s, y * s - .03 * s), (.19 * s, y * s), (.15 * s, y * s + .03 * s), (.001, y * s + .05 * s)], sides=12)
        for i in range(4):
            a = i * PI / 2; tube(m, [polar(a, .13 * s, -.19 * s), polar(a, .205 * s, 0), polar(a, .13 * s, .19 * s)], .016 * s, "bronze", .8, sides=5)
        r = LOOP(10); tube(m, np.stack([.06 * s * np.cos(r), .30 * s + .06 * s * np.sin(r), r * 0], 1), .014 * s, "fer", .6, sides=5, caps=False)


def maison_coque(m):
    """La maison du peuple : une barque ventrue retournée sur un mur de galets, porte ronde dans le flanc."""
    galets(m, 0, 2 * PI, 3.3, 2.15, 1.15, .62, gap=[(0, .78, 9, 1)])
    with m.at((0, 1.05, 0)):
        at = coque(m, 4.3, 2.65, 2.9, 9, ROUGE); mousse(m, at, 16)
    with m.at((0, 0, 2.62)):        # porche : une étrave tronçonnée
        porte(m, .0, 1.35, 2.45, OCRE)
        a = np.linspace(-.1, PI + .1, 17)
        for z, r in ((.20, .0), (.62, .02)):
            tube(m, np.stack([np.cos(a) * (.98 + r), 1.62 + np.sin(a) * (1.02 + r), a * 0 + z], 1), .11, "chene", .7, sides=8)
        for i in range(11):
            t = PI * i / 10; c = np.array([np.cos(t) * 1.10, 1.62 + np.sin(t) * 1.14]); m.beam((c[0], c[1], -.75), (c[0], c[1], .85), .34, .07, "planche", up=(np.cos(t), np.sin(t), 0), tone=m.rng.uniform(.8, 1.05), tint=GRIS if i % 3 else ROUGE)
        for g in (1, -1):
            m.beam((g * .98, 0, .55), (g * .98, 1.66, .55), .2, .2, "chene", tone=.7); m.boulder((g * 1.0, .05, .6), (.34, .26, .32), .9, 2)
        lanterne(m, (0, 2.36, .74), .85)
    for g in (1, -1):
        with m.at((g * 2.15, 1.95, 1.98), yaw=g * .30, pitch=-.28):
            hublot(m, (0, 0, .28), .40)
    cheminee(m, (1.9, 3.3, -.5), 1.3)
    ancre(m, (-3.0, .0, 2.2), .85, .4, .12, -.25)
    touffe(m, [(2.7, 0, 2.35), (2.95, 0, 2.1), (2.45, 0, 2.6), (-3.9, 0, 1.0), (-4.1, 0, .6), (1.15, 4.0, .9), (.85, 4.05, .75)])
    champignon(m, (3.75, 0, 1.25), .52, .85, AMANITE, True, (.15, .1))


def maison_debout(m):
    """Un bateau planté debout, l'étrave au ciel : maison haute et étroite, balcon de cordages à mi-hauteur."""
    galets(m, 0, 2 * PI, 2.35, 2.0, .75, .6, gap=[(0, .78, 9, 1)])
    nu, nv = (9, 13) if LITE[0] else (34, 41); H = 7.6; t = np.linspace(0, 1, nu); w = 2.15 * np.clip(1 - t ** 2.3, 0, 1) ** .62 * (1 + .10 * np.sin(t * 2.4)); yy = t * H + .25
    for k in range(nv // 3 if LITE[0] else 18):      # bordage vertical, tout autour
        n = nv // 3 if LITE[0] else 18; a0, a1 = 2 * PI * k / n, 2 * PI * (k + 1.06) / n; A = np.linspace(a0, a1, 3)
        R = w[:, None] + np.array([.0, .035, .055]); P = np.stack([np.cos(A)[None] * R, np.repeat(yy[:, None], 3, 1), np.sin(A)[None] * R * .90 + .35 * (t[:, None] ** 2.5)], 2)
        tint = np.array(BLEU if k % 3 == 0 else GRIS) * m.rng.uniform(.85, 1.1); C = (np.clip(.8 + .3 * np.sin(t * 17 + k * 2.3), .5, 1.1)[:, None] * np.array([.8, 1, 1.05]))[..., None] * tint
        m.grid("planche", P, np.stack(np.broadcast_arrays(np.linspace(0, .7, 3)[None], yy[:, None]), 2) + m.rng.random(2), C, flip=False if np.cross(P[1, 0] - P[0, 0], P[0, 1] - P[0, 0]) @ [np.cos(a0), 0, np.sin(a0)] > 0 else True)
    tube(m, [(0, .2, -1.98), (0, 2.5, -2.05), (0, 5.2, -1.45), (0, 7.2, -.25), (0, 8.3, .55), (0, 8.9, 1.35), (0, 8.7, 1.95)], [.17, .17, .16, .15, .15, .13, .08], "chene", .6, sides=9)
    for y, r in ((1.9, 2.22), (4.4, 2.0), (6.3, 1.45)):      # ceintures
        a = LOOP(36); tube(m, np.stack([np.cos(a) * r, a * 0 + y, np.sin(a) * r * .90 + .35 * ((y - .25) / H) ** 2.5], 1), .10, "chene", .7, sides=8, caps=False)
    with m.at((0, 0, 1.95)):
        porte(m, .05, 1.3, 2.4, ROUGE)
        for g in (1, -1):
            m.boulder((g * .95, .3, .1), (.38, .55, .38), .9, 2)
    a = np.linspace(.35, PI - .35, 11)           # balcon
    for i in range(10):
        b = (a[i] + a[i + 1]) / 2; m.beam(polar(b, 1.7, 3.55), polar(b, 2.95, 3.55), .46, .09, "planche", tone=m.rng.uniform(.8, 1.0), tint=GRIS)
    for i in (0, 3, 7, 10):
        m.beam(polar(a[i], 2.85, 3.5), polar(a[i], 2.85, 4.55), .13, .13, "chene", tone=.7); m.beam(polar(a[i], 1.95, 2.45), polar(a[i], 2.8, 3.5), .13, .13, "chene", tone=.6)
    for y in (4.05, 4.5):
        q = polar(np.linspace(a[0], a[-1], 31), 2.85, y); q[:, 1] -= .07 * np.abs(np.sin(np.linspace(0, 3, 31) * PI)); tube(m, q, .035, "roseau", .9, sides=6)
    hublot(m, (0, 4.75, 1.95), .46); hublot(m, (0, 6.1, 1.62), .30)
    for g in (1, -1):
        with m.at((g * 1.75, 2.9, .85), yaw=g * 1.0):
            hublot(m, (0, 0, .28), .33)
    lanterne(m, (0, 8.05, 2.0), 1.1); tube(m, [(0, 8.65, 1.95), (0, 8.36, 2.0)], .014, "fer", .5, sides=5)
    cheminee(m, (-1.35, 4.6, -1.0), 1.5, .22)
    touffe(m, [(1.9, 0, 1.75), (2.15, 0, 1.45), (-2.0, 0, 1.6), (-2.3, 0, 1.2), (-1.7, 0, 1.95)], 1)
    chain(m, (1.9, 2.0, 1.2), (3.2, .1, 1.9), .20, .032, .15); ancre(m, (3.3, .0, 2.0), .7, 1.0, .5, 0)


def maison_double(m):
    """Deux barques empilées, la petite en travers de la grande : maison de famille."""
    galets(m, 0, 2 * PI, 2.7, 2.5, 1.25, .62, gap=[(0, .78, 9, 1)])
    with m.at((0, 1.15, 0)):
        at = coque(m, 4.3, 2.85, 2.35, 8, VERT, pic=.6); mousse(m, at, 10, ph=1.1)
    for x in (-1.15, 1.15):
        for z in (-1.0, 1.0):
            m.beam((x, 2.4, z), (x * 1.15, 3.95, z), .24, .24, "chene", tone=.65)
    m.lathe("planche", [(1.75, 3.1), (1.75, 4.0)], sides=14, tone=.7, tint=GRIS)
    with m.at((0, 3.85, .1), yaw=PI / 2):
        at = coque(m, 3.4, 2.15, 1.9, 7, OCRE); mousse(m, at, 8)
    with m.at((0, 0, 2.75)):
        porte(m, .05, 1.3, 2.35, BLEU)
        for g in (1, -1):
            m.beam((g * .95, 0, .1), (g * .85, 2.3, -.1), .26, .26, "chene", tone=.7)
        m.beam((-1.3, 2.45, .05), (1.3, 2.45, .05), .32, .28, "chene", tone=.75)
        for g in (1, -1):
            lanterne(m, (g * 1.18, 2.02, .12), .7)
    for g in (1, -1):
        with m.at((g * 2.2, 2.0, 2.05), yaw=g * .30, pitch=-.25):
            hublot(m, (0, 0, .22), .38)
        
        with m.at((g * 1.05, 4.75, 2.05), yaw=g * .85, pitch=-.2):
            hublot(m, (0, 0, .12), .34)
    cheminee(m, (0.9, 4.9, -.4), 1.3)
    m.beam((-2.7, 0, 1.6), (-1.75, 3.5, 1.15), .11, .11, "chene", tone=.8); m.beam((-3.2, 0, 1.3), (-2.15, 3.5, .8), .11, .11, "chene", tone=.8)
    for i in range(9):
        t = (i + .7) / 9.5; m.log(np.array([-2.7, 0, 1.6]) * (1 - t) + np.array([-1.75, 3.5, 1.15]) * t, np.array([-3.2, 0, 1.3]) * (1 - t) + np.array([-2.15, 3.5, .8]) * t, .045, tone=.8)
    touffe(m, [(2.6, 0, 1.9), (2.85, 0, 1.6), (2.3, 0, 2.25), (1.0, 3.4, 1.3)], 2); champignon(m, (-3.0, 0, -1.2), .6, 1.0, ORANGE, False, (-.15, .1))


def maison_champi(m):
    """Un champignon géant creusé, pour les anciens : pied-maison, chapeau qui fait parapluie."""
    R = lambda y: 1.95 - .55 * np.sin(y / 3.6 * 2.3) + .35 * np.exp(-y * 2)
    y = np.linspace(-.1, 3.7, 12); m.lathe("os", np.stack([R(y), y], 1), sides=14 if LITE[0] else 38, tone=.92, tint=PALE, fn=lambda th, h: (.05 * np.sin(th * 9 + h * .6) + .04 * np.sin(th * 4), .82 + .20 * np.sin(th * 9 + h * .6 + .6)))
    cap = [(1.1, 3.35), (3.1, 2.95), (3.75, 2.95), (3.95, 3.25), (3.75, 3.95), (3.05, 4.85), (2.0, 5.5), (.9, 5.8), (.001, 5.88)]
    m.lathe("os", cap[:3], sides=40, tone=.55, tint=PALE, fn=lambda th, h: (0 * th, .75 + .35 * np.abs(np.sin(th * 30))))
    from scipy.interpolate import PchipInterpolator
    s = np.linspace(0, 1, 7); q = np.linspace(0, 1, 8 if LITE[0] else 22); C = np.stack([PchipInterpolator(s, np.array(cap[2:])[:, i])(q) for i in (0, 1)], 1)
    m.lathe("chapeau", C, sides=16 if LITE[0] else 48, tone=1, tint=AMANITE, fn=lambda th, h: (.07 * np.sin(th * 3 + 1) + .04 * np.sin(th * 7), .72 + .14 * np.clip(h - 2.9, 0, 3)))
    for i in range(16):
        a = i * 2.4; f = np.sqrt((i + .6) / 16); r = 3.75 * f; yy = np.interp(r, C[::-1, 0], C[::-1, 1]); m.blob("os", (np.cos(a) * r, yy, np.sin(a) * r), m.rng.uniform(.20, .40), 1.5, (1, .96, .84), squash=.42, lump=.05, sides=12)
    with m.at((0, 0, 1.72)):
        porte(m, .18, 1.25, 2.3, VERT)
    for g in (1, -1):
        with m.at((g * 1.28, 2.05, .95), yaw=g * .95):
            hublot(m, (0, 0, .10), .30)
    cheminee(m, (-1.4, 5.0, -.5), 1.0, .20)
    for a in (.35, PI - .35):
        p = polar(a, 3.3, 2.93); tube(m, [p, p - [0, .45, 0]], .012, "fer", .5, sides=5); lanterne(m, p - [0, .72, 0], .8, (.55, .95, 1.1))
    champignon(m, (2.6, 0, 1.5), .7, 1.15, AMANITE, True, (.12, .05)); champignon(m, (-2.7, 0, 1.2), .5, .8, AMANITE, True, (-.2, .1)); touffe(m, [(2.0, 0, 2.2), (1.75, 0, 2.4), (-2.1, 0, 1.95)])


def grand_pont(m):
    """Pont-Goulu : un pont de pierre de vingt mètres, tête de troll dont l'arche est la gueule. La herse, ce sont ses dents."""
    def rbox(P, c, h, r):
        q = np.abs(P - np.array(c)) - (np.array(h) - r); return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
    def f(P):
        hump = P.copy(); hump[..., 1] = P[..., 1] + .050 * P[..., 0] ** 2
        d = rbox(hump, (0, 4.0, 0), (13.0, 4.9, 2.3), .7)
        d = join(d, capsule(P, (4.9, .2, .8), (4.6, 5.5, .8), 2.1, 1.7), .8)                      # bajoues, piles du pont
        d = join(d, capsule(P, (0, 8.0, 1.5), (3.6, 7.5, 1.3), 1.25, 1.0), .5)                     # front, arcade
        d = join(d, capsule(P, (.9, 8.1, 2.8), (3.9, 7.9, 2.3), .62, .42), .25)                    # sourcil
        d = join(d, capsule(P, (0, 7.6, 2.2), (0, 5.2, 4.3), .78, 1.18), .4)                       # nez tombant
        d = join(d, ball(P, (.85, 5.25, 3.7), (.72, .62, .72)), .25)                               # narine
        d = join(d, capsule(P, (5.2, 7.0, .8), (9.6, 9.7, .6), 1.15, .22), .5)                   # oreille
        d = carve(d, capsule(P, (6.0, 7.5, 1.7), (8.9, 9.25, 1.0), .48, .12), .2)
        ell = (np.hypot(P[..., 0] / 3.75, (P[..., 1] - .6) / 3.95) - 1) * 3.7
        lip = np.hypot(ell - .25, P[..., 2] - 2.35) - .58; d = join(d, np.where(P[..., 1] > -.2, lip, 9), .35)
        d = carve(d, ell, .18)                                                                     # la gueule, de part en part
        d = carve(d, ball(P, (2.15, 6.75, 3.0), (.92, .66, .95)), .2)                              # orbite
        d = carve(d, ball(P, (.72, 4.72, 4.5), (.34, .30, .6)), .12)
        y = P[..., 1]; x = P[..., 0]; row = np.floor(y / .95)                                      # lits de pierre
        g1 = np.abs(((y / .95) % 1) - .5) * .95; g2 = np.abs((((x + row * .8) / 1.7) % 1) - .5) * 1.7
        face = smooth(-P[..., 2] * 1.0 + np.abs(x) * .35, 1.0, 2.0)
        return d + .07 * np.maximum(np.exp(-((.475 - g1) / .06) ** 2), np.exp(-((.85 - g2) / .06) ** 2) * 1.0) * np.clip(face + .0, 0, 1)
    sculpt(m, f, (-13.5, -.3, -3.0), (13.5, 10.6, 6.0), .14, "granit", 1.35, (1.0, 1.02, .92), dirt=.55)
    for s in (-1, 1):
        m.blob("lueur", (s * 2.12, 6.72, 2.42), .62, 1, (1.0, .78, .30), lump=0, sides=18); disque(m, (s * 2.05, 6.66, 3.04), .17, "noir", 0, .2)
        spike(m, (s * 2.75, .1, 2.6), (s * 2.25, 2.7, 3.2), .46, "os", 1.05, 10)                   # défenses
        for i in range(4):                                                                         # dents du haut
            x = .42 + .74 * i; y = .6 + 3.95 * np.sqrt(max(0, 1 - (x / 3.75) ** 2)); m.block((s * x, y - .40, 2.35), V3(1, -.1 * i * s, 0), V3(.1 * i * s, 1, 0), V3(0, 0, 1), .56, .85 - .08 * i, .46, "os", 1.05)
        a = np.linspace(0, 1, 9)                                                                   # anneaux d'oreilles
        r = LOOP(22); tube(m, np.stack([s * 8.9 + .55 * np.cos(r), 8.55 + .55 * np.sin(r), r * 0 + .7], 1), .12, "or", 1, sides=9, caps=False)
        for i in range(9):                                                                         # mousse en sourcils et en barbe
            x = .7 + .42 * i; m.blob("mousse", (s * x, 8.72 - .05 * i, 2.9 - .09 * i), .42, 1, squash=.6, lump=.2, sides=12)
        for i in range(8):
            a_ = .25 + .17 * i; p = np.array([np.cos(a_) * 4.35, .6 + np.sin(a_) * 4.5, 2.6]); m.blob("mousse", (s * p[0], p[1], p[2]), m.rng.uniform(.2, .36), .9, squash=.6, lump=.2, sides=10)
        chain(m, (s * 5.6, 5.4, 2.7), (s * 9.4, 1.0, 3.7), .42, .07, .10); ancre(m, (s * 9.6, .0, 3.9), 1.3, s * -.4, s * .25, 0)
    for s in (-1, 1):                                                                              # assises de pierre en saillie
        for z in (-1, 1):
            for j in range(9):
                y = .38 + .80 * j; x = 5.9 + (.55 if j % 2 else 0) + (.0 if z > 0 else -6.2)
                while x < 12.9:
                    w = m.rng.uniform(.95, 1.55); xm = x + w / 2; x += w + .05
                    if y + .36 > 8.75 - .05 * (abs(xm) + w / 2) ** 2 or (z < 0 and ((xm - w / 2 if xm > w / 2 else 0) / 4.1) ** 2 + ((y - 1.0) / 4.2) ** 2 < 1) or (z < 0 and xm - w / 2 < -.1):
                        continue
                    if not LITE[0] or j % 2:
                        m.block((s * xm, y, z * 2.30), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), w, .74, .34 + m.rng.uniform(-.06, .12), "granit", m.rng.uniform(1.0, 1.5))
    for i in range(17):                                                                            # parapet et chaussée
        x = -12.0 + 1.5 * i; y = 8.75 - .050 * x * x
        for z in (-1.95, 1.95):
            m.boulder((x + m.rng.uniform(-.1, .1), y + .28, z), (.80, .62, .44), m.rng.uniform(.8, 1.05), 2, 11, .7)
    for s in (-1, 1):
        with m.at((s * 9.3, 4.45, -.3), yaw=PI / 2 * (1 if s > 0 else -1)):
            with m.at((0, .75, 0)):
                at = coque(m, 2.0 if s > 0 else 1.7, 1.7, 2.1 if s > 0 else 1.7, 7, ROUGE if s > 0 else OCRE); mousse(m, at, 6)
            m.lathe("planche", [(1.45, -.9), (1.45, .9)], sides=12, tone=.7, tint=GRIS)
        hublot(m, (s * 9.3, 5.25, 1.72), .36); cheminee(m, (s * 9.6, 6.6, -.5), 1.1, .2)
    tube(m, [(0, 8.5, .2), (0, 14.2, .2)], [.20, .13], "chene", .65, sides=9); m.beam((-2.2, 12.9, .2), (2.2, 12.9, .2), .17, .17, "chene", tone=.7)
    a, q = np.meshgrid(np.linspace(-1, 1, 21), np.linspace(0, 1, 13), indexing="ij"); P = np.stack([a * 1.95 * (1 - .10 * q), 12.8 - 2.7 * q + .35 * q * np.abs(a) ** 2, .35 + .55 * np.sin(q * PI * .8) * (1 - .4 * a * a)], 2)
    N = unit(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1))); N *= np.sign(N[..., 2:]); c = np.where((np.floor((a + 1) * 2.5) % 2 == 0)[..., None], np.array([.42, .07, .05]), np.array([.72, .64, .46]))
    m.grid("toile", P, np.stack([a * 2, q * 2.7], 2), c, N=N); m.grid("toile", P - [0, 0, .02], np.stack([a * 2, q * 2.7], 2), c * .7, N=-N, flip=True)
    for g in (-1, 1):
        tube(m, [(0, 13.9, .2), (g * 3.4, 8.9, 1.6)], .035, "roseau", .8, sides=5); lanterne(m, (g * 2.1, 12.45, .2), 1.3)
    lanterne(m, (0, 4.05, 1.2), 2.2)
    for s in (-1, 1):
        champignon(m, (s * 5.7, 0, 3.9), .95, 1.5, AMANITE, True, (s * .1, .08)); champignon(m, (s * 7.0, 0, 3.5), .6, .95, ORANGE, False, (s * .2, .1)); touffe(m, [(s * 6.3, 0, 4.3), (s * 6.6, 0, 4.1), (s * 4.9, 0, 4.2)])


def porte_goulue(m):
    """L'entrée : deux mains de pierre qui sortent de terre et tiennent la barrière du péage."""
    def f(P):       # une main gauche à x = 3.2 ; symétrie pour l'autre
        X_ = P - np.array([3.35, 0, 0]); d = capsule(X_, (0, -.5, 0), (-.05, 1.7, 0), .80, .74); d = join(d, ball(X_, (-.05, 2.35, .0), (.95, .95, .62)), .35)
        for i, (x, r) in enumerate(((-.70, .27), (-.24, .30), (.24, .29), (.70, .25))):
            d = join(d, capsule(X_, (x, 3.0, -.05), (x * 1.06, 3.75, .12), r, r), .12); d = join(d, capsule(X_, (x * 1.06, 3.75, .12), (x, 3.72, .82), r, r * .95), .10); d = join(d, capsule(X_, (x, 3.72, .82), (x, 3.15, .98), r * .95, r * .85), .08)
        d = join(d, capsule(X_, (-.85, 2.3, .2), (-.95, 2.95, 1.0), .36, .30), .15)
        return d
    sculpt(m, f, (1.9, -.3, -1.1), (4.9, 4.4, 1.6), .075, "granit", 1.35, (1, 1.02, .92), mirror=False)
    g = lambda P: f(P * np.array([-1, 1, 1])); sculpt(m, g, (-4.9, -.3, -1.1), (-1.9, 4.4, 1.6), .075, "granit", 1.35, (1, 1.02, .92), mirror=False)
    with m.at((0, 3.38, .44)):
        tube(m, [(-5.4, 0, 0), (5.4, 0, 0)], .24, "chene", .8, sides=12)
        for i in range(9):
            x = -2.1 + .525 * i; tube(m, [(x - .15, 0, 0), (x + .15, 0, 0)], .265, "email", 1, ROUGE if i % 2 else PALE, sides=14)
    with m.at((0, 4.35, .44)):        # enseigne : la bouche qui avale une pièce
        a = LOOP(26); disque(m, (0, 0, 0), .62, "planche", .05, 1, OCRE); disque(m, (0, 0, 0), .62, "planche", -.05, .6, GRIS); tube(m, np.stack([.62 * np.cos(a), .62 * np.sin(a), a * 0], 1), .09, "fer", .6, sides=8, caps=False)
        disque(m, (0, -.05, 0), .30, "or", .09); disque(m, (0, -.05, 0), .12, "noir", .10, .2)
    for s in (-1, 1):
        for i in range(5):
            a = i * 1.3; m.blob("mousse", (s * 3.35 + .8 * np.cos(a), .25 + .2 * i, .62 * np.sin(a)), .30, 1, squash=.6, lump=.2)
        r = LOOP(20); tube(m, np.stack([s * 3.4 + .82 * np.cos(r), r * 0 + 1.35, .80 * np.sin(r)], 1), .11, "fer", .55, sides=8, caps=False); chain(m, (s * 4.15, 1.35, 0), (s * 5.3, .05, .5), .28, .045, .1)
        lanterne(m, (s * 5.1, 2.92, .44), 1.1); touffe(m, [(s * 4.4, 0, .9), (s * 2.5, 0, .8), (s * 4.7, 0, .6)])


def tour_vigie(m):
    """La vigie : un grand mât planté dans un tas de galets, nid-de-pie, haubans, lambeau de voile."""
    galets(m, 0, 2 * PI, 1.9, 1.9, 1.5, .7); galets(m, 0, 2 * PI, 1.2, 1.2, 2.2, .7); m.boulder((0, 1.6, 0), (1.3, .9, 1.3), .9, 3)
    tube(m, [(0, 1, 0), (.05, 6, 0), (.12, 12.4, 0)], [.34, .27, .16], "chene", .68, sides=12)
    for y in (3.2, 6.4, 9.0):
        tube(m, [(.03, y - .14, 0), (.03, y + .14, 0)], .34 - y * .008, "fer", .55, sides=12)
    with m.at((.09, 9.3, 0)):
        m.lathe("planche", [(.3, -.55), (.75, -.15), (1.15, .0), (1.28, .55), (1.34, 1.05)], sides=18, tone=.95, tint=ROUGE); m.lathe("planche", [(1.27, 1.05), (1.08, .02), (.05, .0)], sides=18, tone=.6, tint=GRIS)
        r = LOOP(26)
        for y, q in ((1.05, 1.32), (.05, 1.18)):
            tube(m, np.stack([q * np.cos(r), r * 0 + y, q * np.sin(r)], 1), .085, "chene", .7, sides=8, caps=False)
        for i in range(8):
            a = i * PI / 4; m.beam(polar(a, 1.20, 0), polar(a, 1.38, 1.1), .12, .08, "chene", tone=.7)
        with m.at((0, 2.35, 0)):
            at = coque(m, 1.75, 1.45, .95, 5, OCRE, sheer=.1)
        for i in range(4):
            a = i * PI / 2 + PI / 4; m.beam(polar(a, 1.28, 1.0), polar(a, 1.05, 2.4), .10, .10, "chene", tone=.7)
        lanterne(m, (0, 1.75, 0), 1.3)
    for i in range(5):
        a = i * 2 * PI / 5 + .3; p = polar(a, 3.1, .1); tube(m, [p, (.1, 9.0, 0)], .035, "roseau", .85, sides=5); m.log(p - [0, .3, 0], p + [0, .5, 0], .10)
    for i in range(22):      # échelle
        m.log((-.33, 2.3 + .31 * i, .30), (.37, 2.3 + .31 * i, .30), .035, tone=.8)
    for x in (-.30, .34):
        tube(m, [(x, 2.0, .30), (x, 9.3, .26)], .03, "roseau", .9, sides=6)
    m.beam((-2.0, 7.6, -.3), (2.1, 7.8, -.3), .16, .16, "chene", tone=.7)
    a, q = np.meshgrid(np.linspace(-1, 1, 19), np.linspace(0, 1, 11), indexing="ij"); P = np.stack([a * 1.8, 7.55 - 3.3 * q * (1 - .22 * np.abs(np.sin(a * 5))), -.42 - .45 * np.sin(q * 2.5)], 2)
    N = unit(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1))); N *= np.sign(N[..., 2:]); c = np.where((np.floor((a + 1) * 2.5) % 2 == 0)[..., None], np.array([.42, .07, .05]), np.array([.66, .58, .42]))
    for k in (1, -1):
        m.grid("toile", P + [0, 0, .01 * k], np.stack([a * 2, q * 3], 2), c, N=N * k, flip=k < 0)
    touffe(m, [(2.1, 0, .9), (2.3, 0, .5), (-2.2, 0, .8)])


def lampe_champi(m):
    """Réverbère : un champignon bleu qui luit, poussé sur un bout de mât enchaîné."""
    tube(m, [(0, -.1, 0), (.05, 1.3, 0), (-.03, 2.2, 0)], [.17, .13, .15], "chene", .62, sides=9); tube(m, [(-.03, 2.05, 0), (-.03, 2.25, 0)], .18, "fer", .6, sides=10)
    champignon(m, (-.03, 2.2, 0), .46, .42, (.30, .85, 1.0), False, (.05, .05), True); champignon(m, (.14, 1.75, .06), .20, .16, (.30, .85, 1.0), False, (.9, .2), True); champignon(m, (-.15, 1.35, .08), .15, .12, (.30, .85, 1.0), False, (-.9, .3), True)
    chain(m, (.16, 1.5, 0), (-.12, .3, .15), .15, .022, .1); m.boulder((.12, 0, .08), (.34, .22, .30), .9, 2); m.boulder((-.2, 0, -.06), (.28, .18, .26), .9, 2)


def muret_galets(m):
    """Muret de galets, chaîne par-dessus : clôture de trois mètres, le long de X."""
    for j in range(2):
        for i in range(6 - j):
            m.boulder((-1.3 + .52 * i + .26 * j, .18 + .34 * j, m.rng.uniform(-.05, .05)), (.32, .24, .30), m.rng.uniform(.8, 1.05), 2 if not LITE[0] else 1, 9, .7)
    for x in (-1.45, 1.45):
        m.log((x, -.2, 0), (x + .04, 1.25, 0), .13); m.blob("mousse", (x + .04, 1.25, 0), .16, 1, squash=.5)
    chain(m, (-1.42, 1.05, 0), (1.45, 1.05, 0), .20, .032, .07); touffe(m, [(.6, 0, .36), (.8, 0, .32)] if not LITE[0] else [])


def etal_barque(m):
    """Étal : une barque à l'endroit sert de comptoir, sa voile rapiécée fait le toit."""
    with m.at((0, 1.05, 0), roll=PI):
        coque(m, 2.0, .72, .72, 5, BLEU, sheer=.25)
    m.beam((-1.75, .98, 0), (1.75, .98, 0), 1.25, .05, "planche", tone=.8, tint=GRIS)
    for x in (-1.15, 1.15):
        m.beam((x, 0, -.5), (x, .55, .2), .16, .16, "chene"); m.beam((x, 0, .5), (x, .55, -.2), .16, .16, "chene")
    for x in (-1.7, 1.7):
        m.log((x, -.1, -.85), (x * .98, 3.0, -.75), .09); m.log((x, -.1, .75), (x, 2.45, .85), .09)
    a, q = np.meshgrid(np.linspace(-1, 1, 25), np.linspace(0, 1, 9), indexing="ij"); P = np.stack([a * 1.95, 3.0 - .55 * q - .22 * np.sin(q * PI) + .05 * np.cos(a * 8), -.9 + 2.1 * q], 2); N = unit(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1))); N *= np.sign(N[..., 1:2])
    c = np.where((np.floor((a + 1) * 3.5) % 2 == 0)[..., None], np.array([.42, .07, .05]), np.array([.72, .64, .46]))
    for k in (1, -1):
        m.grid("toile", P + [0, .012 * k, 0], np.stack([a * 2, q * 2], 2), c, N=N * k, flip=k < 0)
    for i in range(7):
        x = -1.35 + .45 * i
        if i % 3 == 0:
            for j in range(4):
                m.blob("or", (x + m.rng.uniform(-.12, .12), 1.05 + .05 * j, m.rng.uniform(-.15, .2)), .07, 1, squash=.35, lump=0, sides=9)
        elif i % 3 == 1:
            champignon(m, (x, 1.02, .05), .17, .14, AMANITE); champignon(m, (x + .18, 1.02, -.12), .12, .12, ORANGE, False)
        else:
            tube(m, [(x - .22, 1.10, .1), (x, 1.13, .08), (x + .15, 1.10, .05), (x + .28, 1.12, .02)], [.03, .085, .06, .015], "nacre", .75, sides=8)
    lanterne(m, (0, 2.38, .9), .8)


def vivier_troll(m):
    """Bassin : une vieille coque à l'endroit, pleine d'eau ; un dauphin de pierre ? non, une tête de troll qui crache."""
    galets(m, 0, 2 * PI, 2.1, 1.75, .75, .62)
    a = LOOP(40); R = np.stack([np.cos(a) * 1.9, a * 0 + .55, np.sin(a) * 1.55], 1); q = np.linspace(.02, 1, 5); P = np.array([0, .55, 0]) + (R - [0, .55, 0])[:, None] * q[None, :, None]
    m.grid("eau_claire", P, P[..., [0, 2]], np.ones(P.shape[:2]), N=np.broadcast_to([0, 1.0, 0], P.shape), flip=np.cross(P[1, 2] - P[0, 2], P[0, 3] - P[0, 2])[1] < 0)
    def f(P):
        d = ball(P, (0, 1.55, 0), (.55, .68, .52)); d = join(d, capsule(P, (0, 1.75, .35), (0, 1.35, .88), .15, .24), .12); d = join(d, capsule(P, (0, .2, 0), (0, 1.2, 0), .55, .42), .2); d = join(d, capsule(P, (.12, 1.95, .42), (.42, 1.90, .30), .12, .09), .06)
        d = join(d, capsule(P, (.45, 1.65, 0), (1.05, 1.95, -.15), .18, .04), .1); d = carve(d, ball(P, (.24, 1.74, .50), (.14, .09, .2)), .04); return carve(d, ball(P, (0, 1.13, .5), (.24, .10, .35)), .05)
    sculpt(m, f, (-1.2, .1, -.8), (1.2, 2.5, 1.3), .05, "granit", 1.35, (1, 1.02, .92))
    for s in (-1, 1):
        m.blob("lueur", (s * .23, 1.74, .42), .085, 1, (1, .78, .3), lump=0, sides=10)
    t = np.linspace(0, 1, 9); tube(m, np.stack([t * 0, 1.10 - .55 * t ** 2, .62 + .55 * t], 1), .06, "eau_claire", 1.2, sides=7)
    for i in range(7):
        m.blob("mousse", (m.rng.uniform(-.35, .35), 2.15 + m.rng.uniform(-.1, .1), m.rng.uniform(-.3, .1)), .20, 1, squash=.6, lump=.2)
    touffe(m, [(2.2, 0, .7), (2.35, 0, .4), (-2.2, 0, .8), (-1.9, .75, .8)])


def forge_epave(m):
    """La forge, sous la moitié avant d'un navire ; on y refond les ancres."""
    forge(m, shelter=False)
    for s in (-1, 1):
        for z in (-1.5, 1.5):
            for i in range(3):
                m.boulder((s * 2.15, .3 + .72 * i, z), (.46 - .05 * i, .44, .44 - .05 * i), m.rng.uniform(.75, 1), 2, 10, .5)
    with m.at((0, 2.45, 0)):
        at = coque(m, 3.3, 2.35, 1.75, 7, OCRE, sheer=.2); mousse(m, at, 8)
    ancre(m, (2.9, 0, 1.9), 1.1, -.5, -.15, -.15); ancre(m, (3.1, 0, .6), .7, .8, .35, 0); lanterne(m, (0, 2.25, 1.9), .9)


def borne_ancre(m):
    """Borne de péage : une ancre fichée dans un tas de galets, une plaque de bronze : « on paie »."""
    for i in range(7):
        a = i * 2.4; m.boulder((np.cos(a) * .34, .12 + .05 * (i % 3), np.sin(a) * .34), (.30, .26, .28), m.rng.uniform(.8, 1.05), 2 if not LITE[0] else 1, 9, .7)
    with m.at((0, 2.35, 0), roll=PI):
        ancre(m, (0, 0, 0), 1.1)
    disque(m, (0, 1.42, .11), .30, "or", .02); disque(m, (0, 1.42, .11), .30, "bronze", -.02, .6); r = LOOP(20); tube(m, np.stack([.30 * np.cos(r), 1.42 + .30 * np.sin(r), r * 0 + .11], 1), .05, "bronze", .9, sides=7, caps=False); disque(m, (0, 1.42, .11), .12, "noir", .04, .2)
    touffe(m, [(.55, 0, .3), (.4, 0, .5)] if not LITE[0] else [])


def banniere_troll(m):
    """Bannière : un aviron planté, une voile rouge, la bouche du pont en or."""
    tube(m, [(0, -.1, 0), (0, 3.3, 0)], [.055, .045], "chene", .6, sides=8); m.beam((0, 3.2, 0), (0, 4.25, 0), .34, .05, "planche", up=(0, 0, 1), tone=1, tint=OCRE); m.beam((-.72, 3.05, 0), (.72, 3.05, 0), .09, .09, "chene", tone=.7)
    a, q = np.meshgrid(np.linspace(-1, 1, 25), np.linspace(0, 1, 15), indexing="ij"); L = 1.85 - .22 * np.abs(np.sin(a * 4.7)); P = np.stack([a * .60, 3.0 - L * q, .06 + .06 * np.sin(a * 5 + q * 3) * q], 2); N = unit(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1))); N *= np.sign(N[..., 2:])
    c = np.where((q[..., None] < .06) | (np.abs(a)[..., None] > .88), np.array([.55, .46, .20]), np.array([.36, .055, .04]))
    for k in (1, -1):
        m.grid("toile", P + [0, 0, .008 * k], np.stack([a * .6, q * 1.8], 2), c, N=N * k, flip=k < 0)
    t = np.linspace(.0, PI, 15); tube(m, np.stack([.34 * np.cos(t), 2.02 + .42 * np.sin(t), t * 0 + .14], 1), .045, "or", 1, sides=7)
    for x, h in ((-.17, .20), (0, .24), (.17, .20)):
        spike(m, (x, 2.40 - abs(x) * .5, .14), (x, 2.40 - h - abs(x) * .5, .14), .055, "or", 1, 4)
    for s in (-1, 1):
        m.blob("or", (s * .17, 2.62, .13), .065, 1, lump=0, sides=9); lanterne(m, (s * .68, 2.72, 0), .6)


def banc_epave(m):
    """Banc : une bitte d'amarrage, une planche de pont, une autre."""
    for x in (-.75, .75):
        m.boulder((x, .15, 0), (.30, .32, .30), .9, 2)
    m.beam((-1.05, .50, 0), (1.05, .50, 0), .50, .11, "planche", tone=.9, tint=GRIS); m.beam((-1.0, .95, -.26), (1.0, .98, -.26), .09, .34, "planche", tone=.9, tint=ROUGE)
    for x in (-.8, .8):
        m.beam((x, .45, -.22), (x, 1.12, -.30), .10, .08, "chene", tone=.7)


def sechoir_poisson(m):
    """Séchoir : des avirons croisés, des poissons pendus par la queue."""
    for x in (-1.4, 1.4):
        for s in (-1, 1):
            m.log((x, -.1, s * .65), (x, 2.35, -s * .12), .065)
    for y, z in ((2.15, 0), (1.45, .22), (1.45, -.22)):
        m.log((-1.6, y, z), (1.6, y, z), .045)
        for i in range(7):
            x = -1.2 + .4 * i + m.rng.uniform(-.06, .06); L = m.rng.uniform(.38, .55); t = np.linspace(0, 1, 7)
            tube(m, np.stack([t * 0 + x, y - .06 - L * t, z + .03 * np.sin(t * 4)], 1), [.045, .018, .040, .070, .066, .040, .012], "nacre", m.rng.uniform(.5, .85), (1.0, .9, .72), sides=7)
    touffe(m, [(1.6, 0, .5), (-1.7, 0, -.4)])


def butin_peage(m):
    """Le péage en nature : coffres, tonneaux, pièces, une roue, un casque, une enclume."""
    for c, s, y in (((-.5, .0, 0), .62, .2), ((.55, 0, .25), .50, -.5)):
        with m.at(c, yaw=y):
            m.beam((-s, s * .42, 0), (s, s * .42, 0), s * 1.1, s * .84, "planche", tone=.95, tint=ROUGE if s > .55 else VERT)
            a = np.linspace(0, PI, 9)
            for i in range(8):
                t = (a[i] + a[i + 1]) / 2; m.beam((-s, s * .84 + np.sin(t) * s * .42, np.cos(t) * s * .50), (s, s * .84 + np.sin(t) * s * .42, np.cos(t) * s * .50), .24 * s, .05, "planche", up=(0, np.sin(t), np.cos(t)), tone=.9, tint=ROUGE if s > .55 else VERT)
            for x in (-s * .72, s * .72):
                tube(m, [(x, .02, s * .57)] + [(x, s * .84 + np.sin(t) * s * .46, np.cos(t) * s * .57) for t in a] + [(x, .02, -s * .57)], .045, "or", .9, sides=6)
            m.blob("or", (0, s * .8, s * .60), .09, 1, lump=0, sides=10)
    for i in range(46):
        a = i * 2.4; r = .22 * np.sqrt(i) * .62; m.blob("or", (np.cos(a) * r - .05, .03 + .26 * np.exp(-r * 2.2), np.sin(a) * r + .85), .075, 1, squash=.30, lump=0, sides=8)
    with m.at((1.25, .52, -.45), yaw=.6, pitch=-.3):
        r = LOOP(24); tube(m, np.stack([.52 * np.cos(r), .52 * np.sin(r), r * 0], 1), .06, "chene", .8, sides=7, caps=False)
        for i in range(4):
            a = i * PI / 4; m.log((np.cos(a) * .5, np.sin(a) * .5, 0), (-np.cos(a) * .5, -np.sin(a) * .5, 0), .035)
        m.blob("chene", (0, 0, 0), .11, .9, lump=0, sides=8)
    m.lathe("chene", [(.30, 0), (.38, .35), (.38, .55), (.30, .9), (.001, .9)], (-1.25, 0, -.35), 16, .85)
    for y in (.16, .74):
        r = LOOP(20); tube(m, np.stack([-1.25 + .36 * np.cos(r), r * 0 + y, -.35 + .36 * np.sin(r)], 1), .03, "fer", .6, sides=6, caps=False)


def bosquet_champi(m):
    """Bosquet : des champignons plus hauts que les maisons d'en face, mousse et galets au pied."""
    champignon(m, (0, 0, 0), 1.75, 4.1, AMANITE, True, (.10, .04)); champignon(m, (1.9, 0, .7), 1.05, 2.3, ORANGE, False, (.22, .05)); champignon(m, (-1.6, 0, .9), .85, 1.7, AMANITE, True, (-.2, .12)); champignon(m, (.7, 0, 1.6), .50, .85, VIOLET, True, (.1, .25)); champignon(m, (-.5, 0, -1.3), .7, 1.3, ORANGE, False, (-.05, -.3))
    for i in range(7):
        a = i * 2.4; m.boulder((np.cos(a) * 1.2, .05, np.sin(a) * 1.1), (.38, .24, .34), m.rng.uniform(.8, 1.05), 2 if not LITE[0] else 1, 9, .8)
    for i in range(8):
        a = i * 2.1; m.blob("mousse", (np.cos(a) * 1.5, .03, np.sin(a) * 1.3), .45, 1, squash=.3, lump=.2)


FAR = ["maison_coque", "maison_debout", "maison_double", "maison_champi", "grand_pont", "porte_goulue", "tour_vigie", "lampe_champi", "muret_galets", "borne_ancre", "bosquet_champi", "butin_peage"]
NAMES = [maison_coque, maison_debout, maison_double, maison_champi, grand_pont, porte_goulue, tour_vigie, lampe_champi, muret_galets, etal_barque, vivier_troll, forge_epave, borne_ancre, banniere_troll, banc_epave, sechoir_poisson, butin_peage, bosquet_champi]
if __name__ == "__main__":
    for i, f in enumerate(NAMES):
        if len(sys.argv) > 1 and f.__name__ not in sys.argv[1:]:
            continue
        for lite in ([False, True] if f.__name__ in FAR else [False]):
            LITE[0] = lite
            m = Model(1211 + i)
            f(m)
            m.parts = {k: [Model.face_out(p) for p in v] for k, v in m.parts.items()}
            if "chene" in m.parts:
                m.parts["chene"] = [(p[0], p[1], p[2], p[3] * np.array(BOIS)) for p in m.parts["chene"]]
            save(OUT + f.__name__ + ("_loin" if lite else "") + ".glb", m.surfaces())
        LITE[0] = False
