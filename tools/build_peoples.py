"""Bâtiments propres à chaque peuple. Usage : ~/bl/bin/python tools/build_peoples.py [nom…]
Humains (Droite) : toits d'ardoise bleue en chapeau, or, rosaces, clocher fendu qui retient un éclat de lune.
Orcs (Gauche) : os de géants, fer noir et chaînes, fourneau à griffes qui tient un éclat rouge."""
import sys
import numpy as np
from fantasykit import *
from build_trees import save
from build_village import OUT, LIME, house, door, window

BLUES = [(1, 1, 1), (.92, .98, 1.10), (1.06, 1.0, .96), (.84, .94, 1.12), (.98, 1.0, 1.22)]


def grow(m, swell=.018, lean=(0, 0), tall=8.0):
    """Maison de conte : un peu plus large en haut qu'en bas, et qui penche."""
    def fn(p):
        y = np.clip(p[:, 1:2], 0, None)
        q = p * np.array([1, 1, 1.0])
        q[:, [0, 2]] *= 1 + swell * np.minimum(y, 5.0)
        q[:, [0, 2]] += np.array(lean)[None] * (y / tall) ** 1.6
        return q
    warp(m, fn)


def stack(m, x, z, top, lean=.25, r=.46):
    """Cheminée tordue qui s'affine, chapeau de pierre et pot de terre."""
    y, k = 0.0, 0
    while y < top:
        q = .20 + m.rng.uniform(-.02, .03)
        t = y / top
        w = r * 2 * (1.15 - .42 * t)
        cx, cz = x + lean * np.sin(t * 5.0) * t, z + lean * .7 * np.sin(t * 4.0 + 1) * t
        for sx in (-1, 1):
            for sz in (-1, 1):
                a = .12 if (k + (sx > 0) + (sz > 0)) % 2 else -.12
                m.block((cx + sx * w * .25 + a * .3, y + q / 2, cz + sz * w * .25), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), w * .52, q - .01, w * .52, "moellon", m.rng.uniform(.65, 1.05) * (1 - .3 * t ** 3))
        y += q; k += 1
    m.block((cx, y + .06, cz), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), w * 1.45, .13, w * 1.45, "dalles", .85)
    m.lathe("torchis", [(w * .36, y + .12), (w * .30, y + .5), (w * .38, y + .56), (w * .28, y + .56), (w * .2, y + .2)], (cx, 0, cz), 14, .85, tint=(.72, .42, .30))
    return cx, y + .8, cz


def dormer(m, roof, x, q, w=1.5, h=1.0, side=1, tint=LIME):
    """Lucarne à petit chapeau pointu."""
    p = roof.at(np.array(.5), np.array(q), side) * [0, 1, 1]
    with m.at((x, p[1] - .15, 0), yaw=0 if side > 0 else np.pi):
        z = abs(p[2]) + .30
        r = Roof(1.9, w, h, steep=2.0, over=.26, prow=.35, lift=.35, sag=.05)
        with m.at((0, 0, z - .90), yaw=-np.pi / 2):
            r.cover(m, tints=BLUES, wide=.24, row=.24, gold=False)
            r.gable(m, .79, 1, tint, eye=.27)
            spiral(m, r.at(np.array(1.0), np.array(0.0), 1) - V3(.1, .05, 0), (1, 0, 0), .04, .17, 1.2, stem=.22)
            for s in (1, -1):
                with m.at((0, 0, 0), yaw=0 if s > 0 else np.pi):
                    m.wall("torchis", (-.85, -.4, w / 2), (1.7, 0, 0), (0, h + .4, 0), tint=tint, dirt=0)
        m.wall("torchis", (-w / 2, -.5, z - .11), (w, 0, 0), (0, h + .6, 0), tint=tint, dirt=0)
        with m.at((0, h * .48, z - .09)):
            window(m, 0, 0, .62, .66, .38)
        for s in (-1, 1):
            m.beam((s * w / 2, -.5, z - .08), (s * w / 2, h + .1, z - .08), .13, tone=.38, up=(0, 0, 1))


def fine(m, L, D, h, steep=1.7, upper=0.0, jetty=0.0, dormers=(), chimney=None, tint=LIME, lean=(.25, 0), **k):
    """Maison d'Orée : pan de bois en bas, grand chapeau d'ardoise bleue."""
    house(m, L, D, h, chimney=None, tint=tint, upper=upper, jetty=jetty, roof=False, **k)
    l, d, y = L + 2 * jetty * (upper > 0), D + 2 * jetty * (upper > 0), .45 + h + upper
    r = Roof(l, d, y, steep)
    r.cover(m, tints=BLUES)
    for s in (-1, 1):
        r.gable(m, s * l / 2, s, tint, y0=y - .05)
    for x, side in dormers:
        dormer(m, r, x, .58, side=side, tint=tint)
    if chimney:
        cx, cy, cz = stack(m, chimney[0], chimney[1], r.top + .3)
        q = (cy / r.top) ** 1.6; k = 1 + .018 * 5
        print('  fumée', round(cx * k + lean[0] * q, 2), round(cy, 2), round(cz * k + lean[1] * q, 2))
    grow(m, lean=lean, tall=r.top)
    print("  faîte à", round(r.top, 1), "m")


def maison_a(m):
    """Grande maison basse, deux lucarnes."""
    fine(m, 9.0, 6.2, 2.5, 1.55, front={0: "fenetre", 1: "porte", 3: "fenetre"}, back={1: "fenetre"}, right={0: "fenetre", 1: "porte"}, left={1: "fenetre"}, chimney=(-2.4, -1.5), dormers=[(1.7, 1), (-1.4, 1), (0, -1)], lean=(.3, .1))


def maison_d(m):
    """Maison haute et étroite, étage en encorbellement."""
    fine(m, 6.2, 5.2, 2.35, 1.95, upper=2.15, jetty=.42, bays=4, side_bays=3, front={0: "porte", 2: "fenetre", 3: "fenetre"}, upper_front={0: "fenetre", 2: "fenetre"}, back={1: "fenetre"}, left={1: "fenetre"}, right={0: "fenetre", 2: "porte"}, chimney=(-1.5, -1.7), dormers=[(.2, 1)], tint=(1.12, 1.06, .95), tone=.34, lean=(-.45, .2))


def maison_e(m):
    """Maison d'angle, enduit ocre, grand pignon."""
    fine(m, 7.6, 6.2, 2.3, 1.75, upper=1.5, jetty=.30, bays=5, side_bays=4, front={0: "fenetre", 2: "porte", 4: "fenetre"}, upper_front={1: "fenetre", 3: "fenetre"}, back={1: "fenetre"}, left={1: "fenetre", 2: "fenetre"}, right={1: "porte", 3: "fenetre"}, chimney=(1.9, -1.7), dormers=[(-1.3, 1), (.9, -1)], tint=(1.08, .93, .70), tone=.36, lean=(.4, -.15))


def arch(m, c, w, h, depth=.3, mat="dalles", n=11, tone=.95):
    """Arc brisé de claveaux, pied à pied."""
    c = np.array(c, float)
    for s in (-1, 1):
        t = np.linspace(0, 1, n // 2 + 2)
        P = np.stack([s * (w / 2) * np.cos(t * np.pi / 2) ** .85, h * np.sin(t * np.pi / 2) ** 1.05, t * 0], 1) + c
        for a, b in zip(P[:-1], P[1:]):
            d = unit(b - a)
            m.block((a + b) / 2, d, unit(np.cross(V3(0, 0, 1), d)), V3(0, 0, 1), np.linalg.norm(b - a) * .97, .30, depth, mat, tone * m.rng.uniform(.85, 1.1))


def clocher(m):
    """Le clocher fendu : sa flèche s'est ouverte pour retenir un éclat de lune (modèle « eclat », à 20,4 m)."""
    H, sides = 12.0, 40
    rad = lambda y: 2.15 + 1.15 * np.exp(-np.maximum(y, 0) / 2.0) - .030 * y
    ys = np.concatenate([[-1.2], np.linspace(0, H, 26)])
    m.lathe("moellon", [(rad(y), y) for y in ys], sides=sides, tone=.95, fn=lambda t, y: (.04 * np.sin(t * 7 + y * 1.3), .62 + .34 * np.clip((y + .5) / 3, 0, 1) + .07 * np.sin(t * 5 + y * .9)))
    for y, w in [(3.3, .16), (7.6, .14), (H - .1, .34)]:
        r = rad(y)
        m.lathe("dalles", [(r - .05, y - .22), (r + w, y - .08), (r + w, y + .10), (r - .05, y + .20)], sides=sides, tone=.92)
        m.lathe("or", [(r + w - .02, y - .035), (r + w + .035, y), (r + w - .02, y + .035)], sides=sides, tone=1)
    # Contreforts galbés.
    for i in range(6):
        a = np.pi / 2 + np.pi / 6 + i * np.pi / 3
        d = V3(np.cos(a), 0, np.sin(a)); s = V3(-d[2], 0, d[0])
        for k in range(15):
            y = k * .5
            out = 1.25 * (1 - k / 15) ** 1.8 + .12
            m.block(d * (rad(y) + out / 2 - .15) + V3(0, y + .25, 0), s, V3(0, 1, 0), d, .62 - .012 * k, .49, out + .3, "dalles", m.rng.uniform(.72, 1.0) * (.75 + .25 * min(1, y / 2)))
        crystal(m, d * (rad(7.5) + .18) + V3(0, 7.95, 0), .75, .12, "mog")
    # Porte ogivale et perron.
    with m.at((0, 0, 3.05)):
        door(m, 0, .15, 1.45, 2.3, .42, double=True)
        arch(m, (0, 1.9, .16), 2.1, 1.7, .5)
        m.block((0, .08, .75), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 2.8, .18, 1.1, "dalles", .85)
    with m.at((0, 5.55, rad(5.5) - .02)):
        rosace(m, (0, 0, .12), .95, 8)
    for a, y in [(1.1, 4.6), (2.2, 6.4), (3.3, 8.4), (-1.1, 9.4), (-2.3, 5.2), (0, 9.7)]:
        with m.at((np.sin(a) * (rad(y) - .03), y, np.cos(a) * (rad(y) - .03)), yaw=a):
            m.wall("vitrail", (-.19, -.62, .06), (.38, 0, 0), (0, 1.25, 0), bulge=0, frame=.2, dirt=0, tint=(1.0, .66, .30))
            arch(m, (0, .45, .06), .62, .55, .2)
            for s in (-1, 1):
                m.block((s * .30, -.1, .06), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), .17, 1.15, .2, "dalles", .9)
    # Chambre des cloches : huit arcades.
    R, y0 = 2.35, H + .15
    m.lathe("dalles", [(.01, y0), (R + .1, y0), (R + .1, y0 - .2)], sides=32, tone=.7)
    for i in range(8):
        a = (i + .5) * np.pi / 4
        d = V3(np.cos(a), 0, np.sin(a))
        p = d * (R - .2)
        m.lathe("dalles", [(.24, y0), (.26, y0 + .15), (.17, y0 + .25), (.15, y0 + 1.9), (.25, y0 + 2.05), (.28, y0 + 2.2)], tuple(p), 14, .98)
        b = i * np.pi / 4
        with m.at((np.sin(b) * (R - .30), y0 + 2.1, np.cos(b) * (R - .30)), yaw=b):
            arch(m, (0, 0, 0), 1.55, .95, .38)
        q = d * (R + .05)
        crystal(m, q + V3(0, y0 + 3.55, 0), .9, .10, "or")
    m.lathe("dalles", [(R - .5, y0 + 2.75), (R + .12, y0 + 2.75), (R + .30, y0 + 3.0), (R + .30, y0 + 3.2), (R - .4, y0 + 3.25)], sides=32, tone=.95)
    bell = [(.02, 1.50), (.30, 1.48), (.42, 1.30), (.48, .8), (.62, .35), (.86, .08), (.88, 0), (.80, .02), (.55, .36), (.3, 1.2)]
    m.lathe("or", [(r, y + y0 + 1.0) for r, y in bell][::-1], sides=28, tone=.85)
    m.beam((-1.9, y0 + 2.6, 0), (1.9, y0 + 2.6, 0), .24, tone=.4)
    # Flèche : chapeau évasé, puis quatre griffes courbes autour de l'éclat.
    yr, Rr, T = y0 + 2.95, R + .85, 4.6
    def S(u, q):
        th, k = u * 2 * np.pi, np.clip(1 - q, 0, 1)
        r = Rr * (.27 + .73 * np.clip(q, 0, 1.05) ** 1.75)
        return np.stack([np.cos(th) * r, yr + T * k ** 1.05, np.sin(th) * r], -1)
    tiles(m, S, lambda q: 2 * np.pi * Rr * (.27 + .73 * q ** 1.75), 17, tints=BLUES, wide=.36, close=True)
    g = np.meshgrid(np.linspace(0, 1, 33), np.linspace(0, 1, 9), indexing="ij")
    P = S(*g)
    m.grid("chene", P * [.96, 1, .96] - [0, .1, 0], np.stack(g, 2) * 6, np.full(g[0].shape, .3), N=np.broadcast_to(V3(0, -1, 0), P.shape))
    m.lathe("or", [(Rr * .27 + .02, yr + T - .2), (Rr * .27 + .14, yr + T - .05), (Rr * .27 + .14, yr + T + .1), (.01, yr + T + .15)], sides=24)
    yt = yr + T
    for i in range(4):
        a = i * np.pi / 2 + np.pi / 4
        d = V3(np.cos(a), 0, np.sin(a)); s = V3(-d[2], 0, d[0])
        t = np.linspace(0, 1, 16)
        out = .55 + 1.15 * np.sin(t * np.pi * .92) ** .9 - .25 * t
        C = d * out[:, None] + s * (.55 * np.sin(t * np.pi))[:, None] + V3(0, 1, 0) * (yt - .2 + 5.2 * t)[:, None]
        tube(m, C, .25 * (1 - t) ** .7 + .02, "ardoise", 1.0, sides=8)
        tube(m, C + d * (.24 * (1 - t) ** .7 + .01)[:, None], .05 * (1 - .6 * t), "or", 1.0, sides=6)
    grow(m, 0, (.9, 0), 24.0)


def reverbere(m):
    """Mât de fer ouvragé dont la crosse retient un petit éclat (modèle « eclat_petit », à 2,62 m, 0,55 m vers +z)."""
    m.lathe("dalles", [(.30, -.2), (.30, .18), (.24, .24), (.20, .42), (.13, .48), (.01, .48)], sides=8, tone=.9)
    t = np.linspace(0, 1, 30)
    P = np.stack([t * 0, .4 + 2.9 * t ** .9 - .35 * smooth(t, .72, 1), .62 * smooth(t, .55, 1) ** 1.3], 1)
    tube(m, P, .050 - .018 * t, "fer", .5)
    for y in (.62, 1.5):
        m.lathe("or", [(.05, y - .05), (.078, y), (.05, y + .05)], sides=12)
    spiral(m, (0, 2.1, 0), (0, 0, -1), .026, .17, 1.3, "fer", .5, stem=.1)
    for s in (-1, 1):
        spiral(m, (0, 1.65, 0), (s, 0, .3), .020, .12, 1.3, "or", 1, stem=.08)
    for i in range(3):
        a = i * 2 * np.pi / 3
        d = V3(np.cos(a), 0, np.sin(a))
        q = np.linspace(0, 1, 9)
        tube(m, P[-1] + d * (.20 * np.sin(q * np.pi * .9))[:, None] - V3(0, 1, 0) * (.50 * q)[:, None], .014 * (1 - .6 * q) + .003, "or", sides=6)


def eclat(m, mat="mog"):
    """Grand éclat de lune, et sa ronde de débris. L'origine est son centre : il flotte (scripts/view/shard.gd)."""
    crystal(m, (0, 0, 0), 2.9, .62, mat, facets=7)
    crystal(m, (.38, -.35, .15), 1.5, .30, mat, (.1, -.35))
    crystal(m, (-.34, -.25, -.2), 1.3, .27, mat, (-.15, .4))
    for i in range(9):
        a = i * 2 * np.pi / 9 + m.rng.uniform(-.2, .2)
        crystal(m, (np.cos(a) * 1.05, m.rng.uniform(-.6, .6), np.sin(a) * 1.05), m.rng.uniform(.18, .42), m.rng.uniform(.05, .09), mat, (m.rng.uniform(-.6, .6), m.rng.uniform(-.6, .6)), 5)


def eclat_rouge(m):
    eclat(m, "mog_rouge")


def eclat_petit(m, mat="mog"):
    crystal(m, (0, 0, 0), .36, .085, mat)
    for i in range(3):
        a = i * 2.1
        crystal(m, (np.cos(a) * .15, m.rng.uniform(-.08, .08), np.sin(a) * .15), .09, .02, mat, (.3, .2), 4)


def eclat_petit_rouge(m):
    eclat_petit(m, "mog_rouge")


# --- orcs ----------------------------------------------------------------------
IRON = dict(mat="fer_noir")
RED = (.46, .11, .07)


def plates(m, rad, y0, y1, n, rows, tone=.8, center=(0, 0)):
    """Plaques de fer noir rivetées, qui se chevauchent comme une armure."""
    for k in range(rows):
        a0, a1 = y0 + (y1 - y0) * k / rows, y0 + (y1 - y0) * (k + 1.16) / rows
        for i in range(n):
            th = np.linspace(-.53, .53, 5) * 2 * np.pi / n + (i + .5 * (k % 2)) * 2 * np.pi / n
            yy = np.linspace(a0, a1, 4)
            t = tone * m.rng.uniform(.7, 1.15)
            out = .05 + .10 * (1 - np.linspace(0, 1, 4)) + m.rng.uniform(0, .03)
            r = np.array([rad(y) for y in yy]) + out
            P = np.stack([np.cos(th)[None] * r[:, None] + center[0], np.repeat(yy[:, None], 5, 1), np.sin(th)[None] * r[:, None] + center[1]], 2)
            N = np.stack([np.repeat(np.cos(th)[None], 4, 0), np.full((4, 5), .1), np.repeat(np.sin(th)[None], 4, 0)], 2)
            c = t * np.array([1.25, 1, 1, 1, 1.25])[None] * np.array([1.3, .95, .9, .75])[:, None]
            m.grid("fer_noir", P, np.stack([np.repeat(th[None] * 2, 4, 0), np.repeat(yy[:, None], 5, 1)], 2), c, N=unit(N))
            for j in (() if LITE[0] else (0, 4)):
                for q in (0, 2):
                    m.blob("fer", tuple(P[q, j] * [.995, 1, .995] + V3(0, .06, 0)), .035, .8, sides=6)
            edge = P[0]
            m.grid("fer_noir", np.stack([edge, edge * [.96, 1, .96]], 1), np.zeros((5, 2, 2)), np.full((5, 2), .4), N=np.broadcast_to(V3(0, -1, 0), (5, 2, 3)))


def porte_gueule(m, W=5.0):
    """Entrée orque : un crâne de géant posé sur deux jambages de fer, ses défenses barrent le ciel."""
    for s in (-1, 1):
        with m.at((s * (W / 2 + .35), 0, 0)):
            plates(m, lambda y: .52 - .035 * y, -.3, 4.5, 6, 5)
            m.lathe("fer_noir", [(.45, -.3), (.40, 4.5), (.55, 4.6), (.55, 4.8), (.01, 4.8)], sides=12, tone=.6)
            for k in range(3):
                spike(m, (s * .45, 1.0 + 1.3 * k, 0), (s * 1.15, 1.45 + 1.3 * k, .05), .10)
            for k in range(4):
                a = .6 + k * 1.6
                spike(m, (np.cos(a) * .5, .1, np.sin(a) * .5), (np.cos(a) * 1.1, .75, np.sin(a) * 1.1), .11, tone=.45)
        # Côtes dressées qui prolongent la mâchoire.
        for k in range(2):
            t = np.linspace(0, 1, 16)
            x = s * (W / 2 + 1.25 + .95 * k + 1.0 * np.sin(t * np.pi * .75) - .9 * t ** 2 * (1 + k * .3))
            C = np.stack([x, -.5 + (6.6 - 1.3 * k) * t, .25 + .2 * k - .8 * t ** 2], 1)
            tube(m, C, .27 * (1 - .92 * t ** 1.8), "os", .8 + .35 * t, BONE, 11)
            m.lathe("fer_noir", [(.30, .55), (.36, .6), (.36, .95), (.30, 1.0)], (s * (W / 2 + 1.55 + .95 * k), 0, .25 + .2 * k), 12, .8)
        chain(m, (s * (W / 2 + .1), 4.3, .5), (s * 1.0, 4.75, 1.5), .17, .026, .12)
        u, v = np.meshgrid(np.linspace(0, 1, 7), np.linspace(0, 1, 14), indexing="ij")
        rag = .25 * np.abs(np.sin(u * 9)) * smooth(v, .75, 1)
        F = np.stack([s * (W / 2 + .35) - .42 + u * .84, 3.9 - v * 2.3 + rag, .68 + .07 * np.sin(v * 5 + u * 2 + s) * v], 2)
        m.grid("toile", F, np.stack([u, v * 2.3], 2), np.array(RED) * (1 + .25 * np.sin(v * 5 + u * 2 + s))[..., None])
        m.log((s * (W / 2 + .35) - .6, 3.95, .68), (s * (W / 2 + .35) + .6, 3.95, .68), .05, tone=.4, sides=7)
    m.beam((-W / 2 - 1.1, 4.75, 0), (W / 2 + 1.1, 4.75, 0), .55, .42, "fer_noir", tone=.8, bend=0)
    with m.at((0, 4.35, -.2)):
        skull(m, 1.45)
    with m.at((0, 6.45, .95)):
        for s in (-1, 1):
            crystal(m, (s * 1.05, -.15, .0), .55, .15, "mog_rouge")


def tour_fourneau(m):
    """Le fourneau du Serment : tour de fer noir, gueule de feu, quatre griffes qui tiennent un éclat rouge (« eclat_rouge », à 15,2 m) enchaîné."""
    H = 9.0
    rad = lambda y: 2.5 - .13 * y + .9 * np.exp(-max(y, 0) / 1.4)
    m.lathe("moellon", [(rad(-1) + .1, -1.0), (rad(0) + .1, 0), (rad(1.3) + .05, 1.3), (rad(2.2), 2.2)], sides=28, tone=.42)
    m.lathe("fer_noir", [(rad(y) - .05, y) for y in np.linspace(1.5, H, 9)], sides=24, tone=.5)
    plates(m, rad, 2.0, H - .4, 9, 6, .85)
    # Fentes ardentes entre les plaques.
    for k in range(14):
        a = k * 2.4; y = 2.6 + (k * .47) % 5.6
        d = V3(np.cos(a), 0, np.sin(a)); s = V3(-d[2], 0, d[0])
        m.block(d * (rad(y) + .13) + V3(0, y, 0), s, V3(0, 1, 0), d, .10, .75, .12, "braise", 1)
        for q in (-1, 1):
            m.beam(d * (rad(y) + .15) + s * q * .11 + V3(0, y - .5, 0), d * (rad(y) + .15) + s * q * .11 + V3(0, y + .5, 0), .09, .09, "fer", tone=.55, up=d, segs=1, bend=0)
    # Gueule : arche de défenses, braises au fond.
    z = rad(.8)
    with m.at((0, 0, z - .2)):
        m.wall("braise", (-.85, .1, .25), (1.7, 0, 0), (0, 1.9, 0), bulge=.06, frame=0, dirt=0)
        for s in (-1, 1):
            t = np.linspace(0, 1, 12)
            tube(m, np.stack([s * (1.15 * np.cos(t * np.pi / 2) ** .7), -.2 + 2.75 * np.sin(t * np.pi / 2), .45 + .25 * np.sin(t * np.pi)], 1), .25 * (1 - .8 * t ** 2), "os", .75 + .3 * t, BONE)
            for k in range(3):
                spike(m, (s * (.25 + .24 * k), 2.05 - .18 * k, .45), (s * (.25 + .22 * k), 1.35 - .1 * k, .55), .08, tone=.6)
        for i in range(40):
            m.blob("braise" if i % 3 else "noir", (m.rng.uniform(-.8, .8), .08 + .10 * m.rng.random(), m.rng.uniform(.3, 1.2)), m.rng.uniform(.07, .13), 1, (1, 1, 1), .8, .3, 6)
    # Couronne et griffes.
    m.lathe("fer_noir", [(rad(H) - .1, H - .5), (rad(H) + .45, H - .1), (rad(H) + .5, H + .35), (rad(H) + .1, H + .4), (rad(H) - .2, H - .1), (.01, H - .1)], sides=24, tone=.8)
    m.lathe("braise", [(.01, H + .02), (rad(H) - .15, H + .02)], sides=20)
    for i in range(12):
        a = (i + .5) * np.pi / 6
        d = V3(np.cos(a), 0, np.sin(a))
        spike(m, d * (rad(H) + .3) + V3(0, H + .2, 0), d * (rad(H) + .75) + V3(0, H + 1.35, 0), .13)
    for i in range(4):
        a = np.pi / 4 + i * np.pi / 2
        d = V3(np.cos(a), 0, np.sin(a))
        t = np.linspace(0, 1, 30)
        out = rad(0) + .7 + 1.0 * np.sin(t * np.pi * .8) - 3.1 * t ** 2.2
        C = d * out[:, None] + V3(0, 1, 0) * (-.5 + 18.3 * t)[:, None]
        tube(m, C, .44 * (1 - .95 * t ** 2.2), "os", .72 + .40 * t, BONE, 12)
        for k in (4, 9, 14):
            tube(m, C[k] + (C[k + 1] - C[k]) * np.linspace(-.35, .35, 4)[:, None], .51 * (1 - .95 * t[k] ** 2.2), "fer_noir", .85, sides=12)
            m.beam(C[k], d * (rad(C[k][1]) - .1) + V3(0, C[k][1], 0), .16, .22, "fer_noir", tone=.7, bend=0)
        top = V3(0, 15.2, 0)
        chain(m, C[22], top + d * .45 - V3(0, .3, 0), .20, .032, .07, .55)
        chain(m, d * (rad(H) + .2) + V3(0, H + .3, 0), top + d * .35 - V3(0, .8, 0), .20, .032, .02, .55)
    grow(m, 0, (-.5, 0), 18.0)


def salle_echine(m, L=11.0, D=6.4, H=5.0):
    """Salle du clan sous l'échine d'un géant : vertèbres au faîte, côtes sur les peaux, crâne au pignon. Entrée côté +x."""
    from build_camp import hide, rock
    n, k = 61, 21
    x = np.linspace(-L / 2, L / 2, n)
    ridge = lambda xx: H + .5 * np.sin((xx / L + .5) * np.pi) - .25
    for side in (-1, 1):
        X, Q = np.meshgrid(x, np.linspace(0, 1, k), indexing="ij")
        belly = .85 * np.sin(Q * np.pi) ** .9
        dip = -.10 * (.5 - .5 * np.cos((X / L + .5) * 2 * np.pi * 7))
        Y = Q * ridge(X) + belly * .55 - .15 * (1 - Q)
        Z = side * ((1 - Q) * D / 2 + belly + dip + .04)
        P = np.stack([X, Y, Z], 2); uv = np.stack([X, Q * 6.0 + side * 3], 2)
        if side < 0:
            P, uv = P[::-1], uv[::-1]
        hide(m, P, uv, 3 + side)
        for i in range(8):
            xx = -L / 2 + L * i / 7
            t = np.linspace(0, 1, 24)
            q = t * 1.0
            b = .85 * np.sin(np.clip(q, 0, 1) * np.pi) ** .9
            C = np.stack([np.full(24, xx) + .25 * np.sin(t * 3) * (1 if i % 2 else -1) * .5, q * ridge(xx) + b * .55 - .35 * (1 - q) + .10, side * ((1 - q) * D / 2 + b + .16)], 1)
            tube(m, C, .11 + .10 * smooth(t), "os", .74 + .25 * np.sin(t * 9) * .2 + .2 * t, BONE, 9)
            m.lathe("fer_noir", [(.17, .05), (.22, .10), (.22, .42), (.17, .46)], (xx, 0, side * (D / 2 + .25)), 10, .8)
    # Échine.
    for i in range(20):
        xx = -L / 2 - .3 + (L + .6) * i / 19
        y = ridge(np.clip(xx, -L / 2, L / 2)) + .12
        with m.at((xx, y, 0), roll=np.pi / 2):
            m.lathe("os", [(.01, -.24), (.27, -.24), (.30, -.18), (.20, 0), (.30, .18), (.27, .24), (.01, .24)], sides=12, tone=.9, tint=BONE)
        h = .95 + .35 * np.sin(i * np.pi / 19)
        tube(m, [(xx, y + .1, 0), (xx - .12, y + .5 * h, 0), (xx - .42, y + h, 0)], [.17, .12, .02], "os", [.85, 1.0, 1.15], BONE, 7)
        for s in (-1, 1):
            tube(m, [(xx, y, s * .15), (xx, y + .12, s * .62)], [.12, .05], "os", .95, BONE, 7)
    # Pignons de rondins et de fer.
    for sx in (-1, 1):
        w = .30
        for i in range(int(D / w)):
            z = -D / 2 + w * (i + .5)
            q = 1 - abs(z) / (D / 2)
            top = q * ridge(L / 2) + .5 * np.sin(q * np.pi) - .1
            low = 2.7 if (sx > 0 and abs(z) < 1.05) else -.2
            if top - low > .15:
                m.log((sx * (L / 2 - .2), low, z), (sx * (L / 2 - .2), top, z), w * .53, tone=m.rng.uniform(.30, .46), sides=8, taper=1, bend=.005)
        for y in (1.1, 2.9):
            hw = (1 - y / H) * D / 2 + .3
            for s in (-1, 1):
                a = 1.2 if sx > 0 and y < 2.7 else 0
                m.beam((sx * (L / 2 - .02), y, s * a), (sx * (L / 2 - .02), y, s * hw), .09, .26, "fer_noir", tone=.85, up=(0, 1, 0), bend=0)
    e = L / 2
    with m.at((e + .15, 2.95, 0), yaw=np.pi / 2):
        skull(m, .80)
        for s in (-1, 1):
            crystal(m, (s * .58, 1.10, .62), .30, .08, "mog_rouge")
    for s in (-1, 1):
        t = np.linspace(0, 1, 14)
        tube(m, np.stack([e + .15 + .5 * np.sin(t * np.pi), -.3 + 3.5 * t, s * (1.25 + .35 * np.sin(t * np.pi) - .35 * t)], 1), .22 * (1 - .75 * t ** 2), "os", .8 + .3 * t, BONE)
        with m.at((e + .05, 1.5, s * 2.1), roll=-np.pi / 2):
            m.lathe("fer", [(.001, .18), (.10, .14), (.14, .04), (.50, .02), (.54, .05), (.55, .0)][::-1], sides=22, tone=.5, tint=(1.0, .5, .38))
    g = np.stack(np.meshgrid(np.linspace(-1.1, 1.1, 4), np.linspace(-.05, 2.7, 4), indexing="ij"), -1)
    m.grid("noir", np.stack([np.full((4, 4), e - .45), g[..., 1], -g[..., 0]], 2), g, np.full((4, 4), .1))
    for i in range(30):
        rock(m, (-L / 2 + L * (i % 15) / 14, .05, (D / 2 + .45) * (1 if i < 15 else -1)), m.rng.uniform(.16, .28), m.rng.uniform(.6, .9), 2, 9, .3)


def hutte_cornue(m, R=2.5, H=2.9):
    """Hutte de peaux coiffée de fer noir : arceaux d'os, couronne de cornes, évent rougeoyant."""
    from build_camp import hide, rock, RED as R2
    a0, n, k = .38, 72, 22
    def pt(t, q, out=0.0):
        r = R * np.cos(np.clip(q, 0, 1) * np.pi / 2) ** .55
        r = r - .10 * np.sin(np.clip(q, 0, 1) * np.pi) ** .6 * (.5 - .5 * np.cos(t * 9)) + out
        return np.stack([np.cos(t) * r, H * np.sin(np.clip(q, 0, 1) * np.pi / 2) ** .9, np.sin(t) * r], -1)
    for lo, hi, a, b in [(0, .74, np.pi / 2 + a0, np.pi / 2 + 2 * np.pi - a0), (.60, .74, np.pi / 2 - a0, np.pi / 2 + a0)]:
        T, Q = np.meshgrid(np.linspace(a, b, n if lo == 0 else 9), np.linspace(lo, hi, k if lo == 0 else 6), indexing="ij")
        P = pt(T, Q); P[:, 0, 1] -= .1 * (lo == 0)
        hide(m, P[::-1], np.stack([T * R, Q * H * 1.5], 2)[::-1], 2)
    for i in range(9):
        t = np.pi / 2 + (i + .5) * 2 * np.pi / 9
        q = np.linspace(0, .8, 12)
        C = pt(np.full(12, t), q, .07); C[0, 1] = -.2
        tube(m, C, np.linspace(.12, .075, 12), "os", np.linspace(.65, 1.0, 12), BONE, 8)
    # Calotte de plaques et cornes.
    y1 = H * np.sin(.70 * np.pi / 2) ** .9
    cap = lambda y: max(.3, R * np.cos(np.clip((np.arcsin(min(.999, (y / H) ** (1 / .9)))) , 0, 1.5)) ** .55)
    plates(m, cap, y1 - .1, H * .985, 8, 2, .9)
    m.lathe("fer_noir", [(.95, H * .96), (.55, H + .12), (.42, H + .16), (.42, H + .55), (.50, H + .6), (.34, H + .6), (.34, H + .2)], sides=14, tone=.8)
    m.lathe("braise", [(.01, H + .42), (.36, H + .42)], sides=12)
    for i in range(6):
        a = np.pi / 2 + np.pi / 6 + i * np.pi / 3
        d = V3(np.cos(a), 0, np.sin(a))
        horn(m, [d * 1.35 + V3(0, y1 + .15, 0), d * 2.05 + V3(0, y1 + .35, 0), d * 2.25 + V3(0, y1 + 1.0, 0), d * 1.95 + V3(0, y1 + 1.75, 0)], .17, 1.1)
    z = R * .93
    for s in (-1, 1):
        t = np.linspace(0, 1, 12)
        tube(m, np.stack([s * (.95 + .12 * np.sin(t * np.pi) - .80 * t ** 2.5), -.2 + 2.6 * t, z * (1 - .10 * t) + .12], 1), .15 * (1 - .7 * t ** 2), "os", .8 + .35 * t, BONE)
    g = np.stack(np.meshgrid(np.linspace(-.9, .9, 5), np.linspace(-.05, 2.0, 5), indexing="ij"), -1)
    m.grid("noir", np.stack([g[..., 0], g[..., 1], np.full((5, 5), z * .72)], 2), g, np.full((5, 5), .1))
    u, v = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, 1, 12), indexing="ij")
    m.grid("toile", np.stack([-.82 + u * (.5 + .25 * (1 - v)), 1.95 - v * 1.85, z * .97 + .10 * np.sin(u * 7 + v * 2) * v + .1 * v], 2), np.stack([u * .8, v * 1.9], 2), np.array(RED) * (1.0 + .25 * np.sin(u * 7 + v * 2))[..., None])
    for i in range(24):
        t = np.pi / 2 + a0 + .12 + (2 * np.pi - 2 * a0 - .24) * (i + .3 * m.rng.random()) / 23
        rock(m, (np.cos(t) * (R + .15), .06, np.sin(t) * (R + .15)), m.rng.uniform(.14, .24), m.rng.uniform(.6, .9), 2, 9, .3)


def mat_crane(m):
    """Borne du Serment : pieu de fer, crâne cornu, éclat rouge dans le front, chaînes qui pendent."""
    plates(m, lambda y: .26 - .025 * y, -.3, 3.1, 5, 5, .85)
    for k in range(5):
        a = k * 2 * np.pi / 5 + .3
        d = V3(np.cos(a), 0, np.sin(a))
        spike(m, d * .3 + V3(0, .05, 0), d * .85 + V3(0, .6, 0), .09, tone=.45)
        spike(m, d * .2 + V3(0, 2.2, 0), d * .62 + V3(0, 2.6, 0), .06, tone=.5)
    with m.at((0, 2.95, .10), pitch=.12):
        skull(m, .50)
        crystal(m, (0, 1.05, .52), .42, .09, "mog_rouge", (.5, 0))
    for s in (-1, 1):
        chain(m, (s * .55, 3.35, .2), (s * .22, 1.5, .12), .12, .018, .10)
    u, v = np.meshgrid(np.linspace(0, 1, 6), np.linspace(0, 1, 12), indexing="ij")
    rag = .2 * np.abs(np.sin(u * 8)) * smooth(v, .7, 1)
    m.grid("toile", np.stack([-.24 + u * .48, 2.75 - v * 1.25 + rag, .30 + .05 * np.sin(v * 5 + u * 2) * v], 2), np.stack([u, v], 2), np.array(RED) * (1 + .25 * np.sin(v * 5 + u * 2))[..., None])


def rempart_os(m, L=2.6):
    """Enceinte : côtes et pieux ferrés derrière un tablier de plaques noires."""
    for i in range(7):
        x = -L / 2 + L * (i + .5) / 7
        r = L / 7 * .52
        h = 2.5 + m.rng.uniform(-.2, .35)
        if i % 3 == 1:
            t = np.linspace(0, 1, 12)
            tube(m, np.stack([x + t * 0, -.3 + 3.9 * t, .05 + .75 * np.sin(t * np.pi * .62) ** 2 * t], 1), .19 * (1 - .9 * t ** 2), "os", .72 + .4 * t, BONE, 9)
        else:
            tn = m.rng.uniform(.30, .44)
            m.log((x, -.3, 0), (x, h, 0), r, tone=tn, sides=9, taper=.95, ends=.6, bend=.01)
            spike(m, (x, h - .12, 0), (x, h + .75, 0), r * 1.02, "fer", .55, 6)
            m.lathe("fer_noir", [(r + .005, h - .25), (r + .03, h - .2), (r + .02, h - .02), (r * .8, h + .02)], (x, 0, 0), 10, .9)
    for i in range(2):
        x = -L / 2 + L * (i + .5) / 2
        y = .95 + .06 * (i % 2)
        m.block((x, y, .24), V3(1, 0, 0), unit(V3(0, 1, -.08)), V3(0, .08, 1), L / 2 * 1.04, 1.25, .06, "fer_noir", m.rng.uniform(.75, 1.05))
        for sx in (-1, 1):
            for sy in (-1, 1):
                m.blob("fer", (x + sx * L / 4 * .86, y + sy * .52, .29), .045, .85, sides=7)
    m.log((-L / 2 - .05, 1.95, -.2), (L / 2 + .05, 1.97, -.2), .07, tone=.4, sides=7, taper=1)
    chain(m, (-L / 2, 1.85, .26), (L / 2, 1.85, .26), .14, .022, .07)


# --- marques de région, sur les champs de bataille ------------------------------
def borne_lune(m):
    """Borne humaine : pierre taillée, chapeau d'ardoise, croissant d'or qui retient un petit éclat (à 2,55 m)."""
    for k, (w, h, y) in enumerate([(1.05, .34, -.10), (.80, .26, .22)]):
        m.block((0, y + h / 2, 0), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), w, h, w, "moellon", .8 + .08 * k)
    m.lathe("dalles", [(.34, .44), (.28, .58), (.235, .75), (.215, 1.35), (.25, 1.48), (.33, 1.58), (.33, 1.68), (.20, 1.72)], sides=8, tone=.95)
    m.lathe("ardoise", [(.40, 1.66), (.27, 1.80), (.16, 1.96), (.09, 2.12), (.01, 2.14)], sides=12, tone=1.0, tint=BLUES[1])
    for y in (.72, 1.40):
        m.lathe("or", [(.235, y - .025), (.27, y), (.235, y + .025)], sides=8)
    t = np.linspace(-1.22 * np.pi, .22 * np.pi, 26)
    tube(m, np.stack([np.cos(t) * .30, 2.50 + np.sin(t) * .30, t * 0], 1), .045 * np.sin(np.linspace(.12, np.pi - .12, 26)) + .006, "or", 1.0, sides=8)
    grow(m, .0, (.05, .03), 2.5)


def arche_brisee(m):
    """Grande arche d'un pont de lune effondré : deux piles, l'arc rompu, et des éclats qui tiennent la place des pierres (à 9,6 m)."""
    R, n = 5.2, 30
    for s in (-1, 1):
        for k in range(12):
            w = 2.3 - .05 * k
            for j in range(3):
                m.block((s * R + (j - 1) * w / 3, -.5 + k * .42, m.rng.uniform(-.03, .03)), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), w / 3 * .97, .41, 1.9 - .03 * k, "moellon", m.rng.uniform(.68, 1.05) * (.7 + .3 * min(1, k / 4)))
        m.block((s * R, 4.55, 0), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 2.15, .30, 2.0, "dalles", .9)
        m.block((s * R, 4.74, 0), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 2.0, .07, 1.86, "or", .9)
    for i in range(n):
        a = np.pi * (i + .5) / n
        if 1.20 < a < 1.95:
            continue    # la clef est tombée
        q = V3(np.cos(a) * (R + .05), 4.75 + np.sin(a) * (R - .5), 0)
        d = unit(V3(np.cos(a) * (R - .5), np.sin(a) * R, 0)); tg = V3(-d[1], d[0], 0)
        for z in (-.55, .55):
            m.block(q + V3(0, 0, z) + d * m.rng.uniform(-.04, .04), tg, d, V3(0, 0, 1), np.pi * R / n * .98, 1.0, 1.06, "dalles", m.rng.uniform(.72, 1.05))
        if a < .95 or a > 2.25:    # les tympans montent encore contre l'arc
            m.block(q + d * .82, tg, d, V3(0, 0, 1), np.pi * R / n * 1.1, .62 * m.rng.uniform(.7, 1.0), 1.7, "moellon", m.rng.uniform(.65, .95))
    for s, y in ((-1, 2.6), (1, 2.6)):
        with m.at((s * R, y, 1.0 - .09)):
            rosace(m, (0, 0, .06), .52, 6)
    for i in range(16):
        a = m.rng.uniform(0, 2 * np.pi); r = m.rng.uniform(.6, 3.2)
        ax = unit(m.rng.normal(0, 1, 3)); b = unit(np.cross(ax, V3(.3, 1, .2)))
        m.block((np.cos(a) * r, m.rng.uniform(.0, .28), np.sin(a) * r), ax, b, np.cross(ax, b), .6 * m.rng.uniform(.6, 1.5), .45, .55, "dalles", m.rng.uniform(.6, .95))


def carcasse(m, L=15.0):
    """Squelette d'un géant à demi enterré : crâne cornu couché, échine en arche, côtes dressées. Tête vers +z."""
    n = 37
    t = np.linspace(0, 1, n)
    S = np.stack([1.4 * np.sin(t * 4.0), -.25 + 3.9 * np.sin(np.clip(t * 1.12, 0, 1) * np.pi) ** .8, L * (t - .5)], 1)
    T = unit(np.gradient(S, axis=0))
    for i in range(n):
        k = .7 + .7 * np.sin(t[i] * np.pi)
        up = unit(np.cross(T[i], np.cross(V3(0, 1, 0), T[i]))); sd = np.cross(up, T[i])
        with Turned(m, S[i], sd, T[i], up):
            m.lathe("os", [(.01, -.26), (.30 * k, -.26), (.34 * k, -.18), (.22 * k, 0), (.34 * k, .18), (.30 * k, .26), (.01, .26)], sides=12, tone=m.rng.uniform(.75, 1.0), tint=BONE)
        tube(m, [S[i], S[i] + up * .5 * k, S[i] + up * 1.15 * k - T[i] * .5 * k], [.20 * k, .13 * k, .02], "os", [.8, .95, 1.1], BONE, 7)
        if 7 <= i <= 29 and i % 3 == 1:
            for s in (-1, 1):
                if (i, s) in ((16, 1), (25, -1)):
                    continue
                w = 2.6 * np.sin(np.clip((i - 4) / 29, 0, 1) * np.pi) ** .6 + .3
                h = S[i][1]
                q = np.linspace(0, 1, 16)
                C = S[i] + sd * (s * w * np.sin(q * np.pi * .62) ** .9)[:, None] - V3(0, 1, 0) * ((h + .5) * q ** 1.7)[:, None] + T[i] * (.5 * np.sin(q * 3))[:, None]
                tube(m, C, .17 * (1 - .45 * q) + .01, "os", .95 - .35 * q ** 2, BONE, 9)
    with m.at((1.1, -.55, L / 2 + 1.2), yaw=.25, roll=.22, pitch=.10):
        skull(m, 1.35)
    with m.at((-4.6, -.2, 2.0), yaw=.9, pitch=1.35):
        tube(m, [(0, 0, 0), (.1, 1.2, .1), (0, 2.6, 0)], [.34, .17, .30], "os", .85, BONE, 10)


class Turned:
    """Repère local donné par ses trois axes (x, y, z)."""
    def __init__(self, m, c, x, y, z):
        self.m, self.A, self.c = m, np.stack([unit(np.array(v, float)) for v in (x, y, z)], 1), np.array(c, float)

    def __enter__(self):
        R, t = self.m.stack[-1]
        self.m.stack.append((R @ self.A, R @ self.c + t))

    def __exit__(self, *a):
        self.m.stack.pop()


def monolithe(m):
    """Aiguille du Serment : lame de fer noir fendue, enchaînée, qui serre un éclat rouge (à 5,9 m)."""
    plates(m, lambda y: 1.15 * np.exp(-max(y, 0) / 2.2) + .62 - .035 * y, -.4, 4.9, 7, 6, .85)
    for i in range(5):
        a = i * 2 * np.pi / 5 + .2
        d = V3(np.cos(a), 0, np.sin(a)); s = V3(-d[2], 0, d[0])
        q = np.linspace(0, 1, 14)
        C = d * (.42 + .75 * np.sin(q * np.pi * .9))[:, None] + s * (.35 * np.sin(q * np.pi))[:, None] + V3(0, 1, 0) * (4.6 + 3.4 * q)[:, None]
        tube(m, C, .20 * (1 - q) ** .7 + .012, "fer_noir", .9, sides=7)
        spike(m, d * 1.3 + V3(0, .2, 0), d * 2.5 + V3(0, 1.5, 0), .17, tone=.45)
        horn(m, [d * .55 + V3(0, 3.0, 0), d * 1.15 + V3(0, 3.1, 0), d * 1.55 + V3(0, 3.7, 0), d * 1.45 + V3(0, 4.4, 0)], .13, 1.0)
        chain(m, d * 1.5 + V3(0, 4.05, 0), d * 3.3 + V3(0, .05, 0), .20, .030, .10)
        m.log(d * 3.3 + V3(0, -.3, 0), d * 3.42 + V3(0, .45, 0), .09, "fer", .5, 7, taper=.9, bend=0)
    with m.at((0, 1.9, .98), pitch=-.1):
        skull(m, .42)


def pieu_os(m):
    """Poteau de clôture orc : côte et pieu ferré liés, deux perches et une chaîne vers le voisin (3,6 m, axe z)."""
    t = np.linspace(0, 1, 10)
    tube(m, np.stack([.10 + .32 * np.sin(t * 2.4) * t, -.3 + 2.3 * t, t * 0], 1), .085 * (1 - .9 * t ** 2), "os", .75 + .35 * t, BONE, 7)
    m.log((0, -.3, 0), (.03, 1.25, .02), .075, tone=.38, sides=7, taper=.95, bend=.01)
    spike(m, (.03, 1.2, .02), (.03, 1.68, .02), .085, "fer", .5, 5)
    for y in (.55, .95):
        m.lathe("fer_noir", [(.16, y - .05), (.18, y), (.16, y + .05)], (.06, 0, 0), 8, .8)
    m.log((0, .62, -1.95), (.02, .70, 1.95), .045, tone=.34, sides=6, bend=.02)
    chain(m, (.05, 1.12, -1.8), (.05, 1.12, 1.8), .17, .020, .06)


def belier_orc(m):
    """Bélier de la Cohorte, aux cotes de « belier » : carapace de fer noir, côtes de géant, crâne en proue."""
    L, W = 5.0, .66
    for s in (-1, 1):
        m.beam((s * W, .55, -L / 2), (s * W, .55, L / 2), .19, .22, tone=.32)
        for z in (-1.38, -.23):
            m.beam((s * .64, 1.06, z), (s * .25, 1.06, z), .065, tone=.55)
        for z in (-2.3, -.8, .8, 2.3):
            m.beam((s * W, .5, z), (s * W, 2.0, z), .13, tone=.34)
        m.beam((s * W, 1.95, -L / 2), (s * W, 1.95, L / 2), .13, tone=.34)
        for i in range(6):
            z = -2.3 + 4.6 * i / 5
            q = np.linspace(0, 1, 12)
            tube(m, np.stack([s * (1.16 - 1.10 * q ** 1.6), 1.62 + 1.42 * np.sin(q * np.pi / 2), np.full(12, z)], 1), .10 * (1 - .4 * q), "os", .75 + .3 * q, BONE, 8)
        for i in range(5):
            for k in range(3):
                q = (k + .5) / 3
                z = -2.02 + 1.01 * i
                c = V3(s * (1.10 - 1.02 * q ** 1.5), 1.62 + 1.30 * np.sin(q * np.pi / 2), z)
                e = .01
                up = unit(V3(s * (1.10 - 1.02 * (q + e) ** 1.5), 1.62 + 1.30 * np.sin((q + e) * np.pi / 2), z) - c)
                m.block(c, V3(0, 0, 1), up, np.cross(V3(0, 0, 1), up) * s, 1.04, .62, .05, "fer_noir", m.rng.uniform(.7, 1.05))
        for i in range(4):
            spike(m, (s * .62, 2.62, -1.75 + 1.15 * i), (s * 1.05, 3.15, -1.75 + 1.15 * i), .07, tone=.5)
    for z in (-2.3, 0, 2.3):
        m.beam((-W - .1, .50, z), (W + .1, .50, z), .14, tone=.34)
    for z in (-1.5, 1.5):
        m.beam((-W, 2.0, z), (W, 2.0, z), .14, tone=.34)
    for i in range(11):
        z = -2.4 + .48 * i
        tube(m, [(0, 2.92, z), (0, 3.18, z), (0, 3.42, z - .16)], [.15, .10, .015], "os", [.8, .95, 1.1], BONE, 7)
    with m.at((0, 2.42, 2.45), pitch=.10):
        skull(m, .42)
        crystal(m, (0, 1.05, .42), .36, .08, "mog_rouge", (.5, 0))


def belier_orc_tronc(m):
    """Le tronc, pendu à ses chaînes : poing de fer noir à trois pointes. Mêmes cotes que « belier_tronc »."""
    m.log((0, -.95, -2.1), (0, -.95, 2.75), .20, tone=.34, sides=12, bend=0)
    for z in (-1.9, -.3, 1.3, 2.2):
        with m.at((0, -.95, z), pitch=np.pi / 2):
            m.lathe("fer_noir", [(.18, -.08), (.225, -.08), (.235, 0), (.225, .08), (.18, .08)], sides=14, tone=.9)
    with m.at((0, -.95, 2.55), pitch=np.pi / 2):
        m.lathe("fer_noir", [(.20, -.05), (.31, 0), (.34, .16), (.28, .34), (.12, .44), (.001, .46)], sides=10, tone=.95)
    for i in range(3):
        a = np.pi / 2 + i * 2 * np.pi / 3
        spike(m, (np.cos(a) * .14, -.95 + np.sin(a) * .14, 2.88), (np.cos(a) * .22, -.95 + np.sin(a) * .22, 3.20), .07, tone=.55)
    for z in (-1.5, 1.5):
        for s in (-1, 1):
            chain(m, (s * .20, -.95, z), (s * .05, 0, z), .09, .014, 0)


FAR = ["maison_a", "maison_d", "maison_e", "clocher", "salle_echine", "hutte_cornue", "porte_gueule", "tour_fourneau", "rempart_os", "mat_crane", "arche_brisee", "carcasse", "monolithe", "pieu_os"]
NAMES = [maison_a, maison_d, maison_e, clocher, reverbere, eclat, eclat_rouge, eclat_petit, eclat_petit_rouge, porte_gueule, tour_fourneau, salle_echine, hutte_cornue, rempart_os, mat_crane,
         borne_lune, arche_brisee, carcasse, monolithe, pieu_os, belier_orc, belier_orc_tronc]
if __name__ == "__main__":
    for i, f in enumerate(NAMES):
        if len(sys.argv) > 1 and f.__name__ not in sys.argv[1:]:
            continue
        m = Model(131 + i)
        f(m)
        save(OUT + f.__name__ + ".glb", m.surfaces())
        if f.__name__ in FAR:
            LITE[0] = True
            m = Model(131 + i)
            f(m)
            save(OUT + f.__name__ + "_loin.glb", m.surfaces())
            LITE[0] = False
