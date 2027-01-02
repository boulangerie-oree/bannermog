"""Bâtiments des morts-vivants (Gauche). Usage : ~/bl/bin/python tools/build_veilles.py [nom…]
Un mort dure tant que sa bougie brûle. Leur ville est de cire : maisons-cierges à demi fondues, flammes froides, fer noir, cire rouge des sceaux.
Matière « cire » : uv.x dit combien la flamme éclaire la cire par dedans (0 à 1). Matière « flamme » : uv.y est la hauteur dans la flamme."""
import sys
import numpy as np
from fantasykit import *
from build_trees import save
from build_village import OUT, forge

PI = np.pi
IVORY, HONEY, RED, SOOT = (.98, .87, .66), (.84, .64, .38), (.27, .020, .022), (.16, .15, .17)


def polar(a, r, y):
    a, r, y = np.broadcast_arrays(np.asarray(a, float), np.asarray(r, float), np.asarray(y, float))
    return np.stack([np.cos(a) * r, y, np.sin(a) * r], -1)


def flamme(m, p, h=.5, w=None):
    """Flamme froide : une goutte debout, qui ondule (shader)."""
    w = w or h * .21
    n = 5 if LITE[0] else 9
    a = LOOP(6 if LITE[0] else 12); q = np.linspace(0, 1, n)
    A, Q = np.meshgrid(a, q, indexing="ij")
    r = w * np.sin(np.clip(Q, 0, 1) ** .62 * PI) ** .9 * (1 - .35 * Q) * 1.15
    P = polar(A, r, Q * h) + np.array(p, float)
    N = unit(polar(A, 1, (Q - .30) * .9))
    m.grid("flamme", P, np.stack([A * 0 + h, Q], 2), np.ones(P.shape), N=N)
    if not LITE[0]:
        tube(m, [np.array(p) - V3(0, h * .10, 0), np.array(p) + V3(h * .02, h * .16, 0)], h * .022, "fer_noir", .4, sides=5)


class Cierge:
    """Un cierge : fût qui fond, coulures, cuvette au sommet, nappe au pied. R : rayon, H : hauteur, door : angle laissé libre de coulures."""
    def __init__(self, m, R, H, drips=14, flare=.55, tors=0.0, lobes=7, taper=.16, door=None, lean=(0, 0), tint=IVORY, red=0, seed=None, rim=.10, keep=.5):
        g = np.random.default_rng(seed if seed is not None else m.rng.integers(1 << 30))
        self.R, self.H, self.flare, self.tors, self.lobes, self.taper, self.lean, self.tint, self.rim = R, H, flare, tors, lobes, taper, lean, tint, rim
        self.ph = g.random(6) * 9
        D = []
        for i in range(drips + red):
            a = (i + g.uniform(-.35, .35)) * 2 * PI / (drips + red)
            L = g.uniform(.25, .95) * H
            if door is not None and abs((a - door + PI) % (2 * PI) - PI) * R < keep * 1.9:
                L = min(L, H - keep * 3.6) * .8
            D.append((a, max(.3, L), g.uniform(.10, .24) * min(1.0, .45 + R * .35), g.uniform(.11, .25) * min(1, R), i % max(1, (drips + red) // max(1, red)) == 1 if red else False))
        self.D = D
        self.door, self.keep = door, keep

    def top(self, a):
        return self.H * (1 + self.rim * .35 * np.sin(a * 2 + self.ph[0]) + self.rim * .25 * np.sin(a * 5 + self.ph[1]))

    def r(self, a, y):
        """Rayon à l'angle a et à la hauteur y, et le poids des coulures rouges."""
        k = np.clip(y / self.H, 0, 1)
        r = self.R * (1 - self.taper * k + .03 * np.sin(k * 7 + self.ph[2]))
        r = r * (1 + .022 * np.sin(a * 3 + k * 5 + self.ph[3]))
        if self.tors:
            r = r * (1 + .085 * np.abs(np.sin((a * self.lobes + k * self.tors * 2 * PI) / 2)) - .04)
        foot = np.exp(-np.clip(y, 0, 99) / (.16 * self.R + .10))
        r = r + self.flare * self.R * foot * (.62 + .38 * np.sin(a * 5 + self.ph[4]) * np.sin(a * 2 + self.ph[5]))
        red = np.zeros(np.broadcast(a, y).shape)
        top = self.top(a)
        for d, L, w, h, isred in self.D:
            x = (a - d + PI) % (2 * PI) - PI
            x = x * self.R + .05 * np.sin(y * 3 + d * 5)
            end = self.H - L
            body = 1 / (1 + np.exp(-(y - end) / (.05 + w * .25))) * (.62 + .38 * np.clip((top - y) / self.H, 0, 1))
            bulb = np.exp(-((y - end - w * .5) / (w * 1.15)) ** 2) * .75
            bump = np.exp(-(x / w) ** 2)
            r = r + h * bump * np.maximum(body, bulb)
            if isred:
                red = np.maximum(red, smooth(bump, .28, .55) * smooth(y, end - w * .8, end - w * .3))
        return r, red

    def axis(self, y):
        k = np.clip(np.asarray(y, float) / self.H, 0, 2)
        return np.stack([self.lean[0] * k ** 1.5, 0 * k, self.lean[1] * k ** 1.5], -1)

    def P(self, a, y, grow=0.0):
        r, _ = self.r(a, y)
        return polar(a, r + grow, y) + self.axis(y)

    def build(self, m, glow=1.0, sides=None, rows=None, soot=.5):
        sides = sides or int(np.clip(40 + self.R * 26, 32, 150)); rows = rows or int(np.clip(18 + self.H * 5, 20, 70))
        if LITE[0]:
            sides, rows = max(12, sides // 4), max(8, rows // 4)
        a = LOOP(sides); q = np.concatenate([np.linspace(0, .22, rows // 3, endpoint=False) ** 1.2 * .9, np.linspace(.22 ** 1.2 * .9, 1, rows - rows // 3)])
        A, Q = np.meshgrid(a, q, indexing="ij")
        T = self.top(A); Y = Q * T
        r, red = self.r(A, Y)
        round_ = np.clip((Q - .955) / .045, 0, 1)
        r = r - .10 * min(1, self.R) * round_ ** 2
        P = polar(A, r, Y) + self.axis(Y)
        e = 1e-3
        da = (self.P(A + e, Y) - self.P(A - e, Y)) / (2 * e); dy = (self.P(A, Y + e) - self.P(A, Y - e)) / (2 * e)
        N = unit(np.cross(dy, da)); N = N * np.sign((N * polar(A, 1, 0)).sum(-1).mean())
        N = unit(N + V3(0, 1, 0) * round_[..., None] ** 2 * 1.4)
        # Creux entre les coulures : plus sombres, plus chauds.
        m1 = (self.r(A + .09 / self.R ** .5, Y)[0] + self.r(A - .09 / self.R ** .5, Y)[0]) / 2
        cav = np.clip((r - m1) / (.05 * min(1, self.R) + .01), -1, 1)
        col = np.array(self.tint) * (1 + .13 * cav[..., None])
        col = col * (1 - np.clip(-cav, 0, 1)[..., None] * np.array([.10, .20, .34]))
        col = col * (1 + .05 * np.sin(A * 9 + Y * 2.1 + self.ph[1]) * np.sin(Y * 3.7 + self.ph[2]))[..., None]
        old = np.exp(-Y / (.9 + .12 * self.H)) * soot
        col = col * (1 - old[..., None] * np.array([.42, .54, .66]))
        col = col * (1 - red[..., None]) + np.array(RED) * (1 + .35 * cav[..., None]) * red[..., None]
        g = glow * np.exp(-(T - Y) / (.16 * self.H + .35)) * (1 - .75 * red) * (1 - .3 * np.clip(cav, 0, 1))
        m.grid("cire", P, np.stack([g, Y * .5], 2), col, N=N)
        # Cuvette de cire chaude.
        k = np.linspace(1, 0, 4 if LITE[0] else 7); A, K = np.meshgrid(a, k, indexing="ij")
        rt = self.r(A, self.top(A))[0] - .10 * min(1, self.R)
        dip = .24 * self.R + .05
        C = polar(A, rt * K, self.top(A) * (1 - (1 - K) ** .6) + (self.H - dip) * (1 - K) ** .6 - 0 * K) + self.axis(np.full(A.shape, self.H))
        m.grid("cire", C, np.stack([glow * (1.15 - .25 * K), K], 2), np.array(self.tint) * (1.0 - .15 * (1 - K))[..., None], N=unit(-polar(A, .55 * K, 0) + V3(0, 1, 0)))
        return self

    def heart(self):
        return self.axis(np.array(self.H)) + V3(0, self.H - .24 * self.R - .03, 0)

    def light(self, m, h=None):
        flamme(m, self.heart() + V3(0, .02, 0), h or self.R * 1.1 + .15)
        return self

    def at(self, a, y, out=0.0):
        """Repère posé sur le fût, face dehors : position et lacet."""
        p = self.P(np.array(float(a)), np.array(float(y)), out)
        return tuple(p), PI / 2 - a


def ogive(w, h, n=14):
    """Contour d'une ogive, de la gauche du pied à la droite : points (x, y)."""
    s = h - w * 1.25
    t = np.linspace(0, 1, n)
    R = [(w * np.cos(x * PI / 2) ** .75, s + (h - s) * np.sin(x * PI / 2) ** 1.0) for x in t]
    R = [(w, 0), (w, s * .5)] + R
    return np.array([(-x, y) for x, y in R] + R[::-1][1:])


def pane(m, w, h, mat="vitre_froide", z=0.0, tone=1.0):
    O = ogive(w, h); c = np.array([0, h * .45])
    tri = np.array([[V3(*c, z), V3(*a, z), V3(*b, z)] for a, b in zip(O[:-1], O[1:])] + [[V3(*c, z), V3(*O[-1], z), V3(*O[0], z)]]).reshape(-1, 3)
    d = 1 - np.clip(np.linalg.norm((tri[:, :2] - c) / [w * 1.3, h * .62], axis=1), 0, 1) * .6
    m.tris(mat, tri, np.repeat(V3(0, 0, 1)[None], len(tri), 0), tri[:, :2], np.repeat((d * tone)[:, None], 3, 1))


def fenetre(m, c, a, y, w=.26, h=.95, sink=.05):
    """Fenêtre en ogive percée dans la cire : verre froid, ourlet de cire qui a coulé, croisillon de fer."""
    p, yaw = c.at(a, y, -.02)
    with m.at(p, yaw=yaw):
        pane(m, w, h, z=.05)
        O = ogive(w * 1.08, h * 1.04, 8)
        tube(m, np.concatenate([O, O[:1]]) @ np.array([[1, 0, 0], [0, 1, 0]]) + V3(0, -.02, .05), .05 + .05 * w, "cire", 1.0, IVORY, sides=7, caps=False)
        if not LITE[0]:
            m.beam((0, 0, .09), (0, h * .97, .09), .022, .022, "fer_noir", up=(0, 0, 1), tone=.5, segs=1, bend=0)
            for k in (.33, .66):
                m.beam((-w, h * k, .09), (w, h * k, .09), .022, .022, "fer_noir", up=(0, 0, 1), tone=.5, segs=1, bend=0)
            # Coulure sous l'appui.
            for x in (-.6, .1, .7):
                L = h * m.rng.uniform(.25, .7); t = np.linspace(0, 1, 7)
                tube(m, np.stack([w * x + 0 * t, -.02 - L * t, .06 - .02 * t], 1), .035 * (1 - .3 * t) + .022 * np.exp(-((t - .92) / .1) ** 2), "cire", 1.0, IVORY, sides=6)


def porte_biere(m, c, a, w=.62, h=2.25):
    """Porte : un couvercle de cercueil, cerclé de fer, un sceau de cire rouge au milieu."""
    p, yaw = c.at(a, .05, -.05)
    with m.at((p[0], 0, p[2]), yaw=yaw):
        coffin(m, w, h, .14, tone=.62, z=.10)
        L = np.array([(-.60, 0), (-1.0, .68), (-.58, 1.0), (.58, 1.0), (1.0, .68), (.60, 0)]) * [w * 1.18, h * 1.05]
        tube(m, np.stack([L[:, 0], L[:, 1] - .02, np.full(6, .06)], 1), .13, "cire", 1.0, IVORY, sides=9)
        for x in (-.95, -.5, .3, .9):
            t = np.linspace(0, 1, 7); D = h * m.rng.uniform(.10, .26)
            tube(m, np.stack([w * x + 0 * t, h * (1.0 if abs(x) < .6 else .78) - D * t, .17 + 0 * t], 1), .05 * (1 - .3 * t) + .03 * np.exp(-((t - .9) / .12) ** 2), "cire", 1.0, IVORY, sides=7)
        sceau(m, (0, h * .62, .20), .17)
        m.beam((w * .42, h * .36, .21), (w * .42, h * .48, .21), .04, .05, "fer_noir", up=(0, 0, 1), tone=.6, segs=1, bend=0)
        for i in range(2):
            m.block((0, .05 - .05 * i, .55 + .38 * i), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 1.7 - .2 * i, .16, .42, "dalles", .62)


def coffin(m, w, h, d, tone=.6, z=0.0, mat="planche", lid=True):
    """Cercueil debout face à +z : épaules larges, pied étroit, ferrures."""
    L = np.array([(-.60, 0), (-1.0, .68), (-.58, 1.0), (.58, 1.0), (1.0, .68), (.60, 0)]) * [w, h]
    c = L.mean(0)
    for s, f in ((1, z + d / 2), (-1, z - d / 2)):
        K = L if s > 0 else L[::-1]
        tri = np.array([[V3(*c, f + .03 * s), V3(*K[i], f), V3(*K[(i + 1) % 6], f)] for i in range(6)])
        n = unit(np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])); n = n * (np.sign(n[:, 2]) * s)[:, None]
        m.tris(mat, tri.reshape(-1, 3), np.repeat(n, 3, 0), tri.reshape(-1, 3)[:, :2] * .8, np.repeat(np.full((18, 1), tone), 3, 1) * [1, .88, .82])
    for i in range(6):
        a, b = L[i], L[(i + 1) % 6]; e = b - a; n = unit(V3(e[1], -e[0], 0)); n = n * np.sign((n[:2] * ((a + b) / 2 - c)).sum())
        q = [V3(*a, z - d / 2), V3(*b, z - d / 2), V3(*b, z + d / 2), V3(*a, z - d / 2), V3(*b, z + d / 2), V3(*a, z + d / 2)]
        m.tris(mat, q, [n] * 6, [(0, 0), (1, 0), (1, .2), (0, 0), (1, .2), (0, .2)], np.full((6, 3), tone * .8))
        if not LITE[0]:
            m.beam(V3(*a, z + d / 2 + .01), V3(*b, z + d / 2 + .01), .05, .03, "fer_noir", up=(0, 0, 1), tone=.7, segs=1, bend=0)
    if not LITE[0]:
        for k in (.22, .68):
            x = np.interp(k, [0, .68, 1], [.6, 1, .58]) * w
            m.beam((-x, h * k, z + d / 2 + .03), (x, h * k, z + d / 2 + .03), .06, .025, "fer_noir", up=(0, 0, 1), tone=.75, segs=1, bend=0)


def sceau(m, c, R):
    """Sceau de cire rouge : galette aux bords coulés, une flamme en creux."""
    a, q = np.meshgrid(LOOP(20), np.linspace(0, 1, 6), indexing="ij")
    ph = m.rng.random() * 9
    r = R * q * (1 + .12 * np.sin(a * 5 + ph) * q)
    z = .05 * R / .17 * (.55 + .45 * smooth(q, .55, .78)) * (1 - smooth(q, .84, 1.0))
    P = np.stack([np.cos(a) * r, np.sin(a) * r, z], 2) + np.array(c)
    N = np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1)); N = unit(N + V3(0, 0, 1e-6)); N = N * np.where(N[..., 2:] < 0, -1, 1)
    m.grid("cire", P, np.stack([a * 0, q], 2), np.array(RED) * (1.1 + .25 * smooth(q, .6, .8))[..., None], N=N)


def ferrure(m, c, y, out=.05, th=.06, spikes=0, a0=0.0, n=None):
    """Cercle de fer autour d'un cierge ; `spikes` : piques qui portent des bougies."""
    a = np.linspace(0, 2 * PI, (n or 40) // (2 if LITE[0] else 1) + 1)
    r = np.max(c.r(a, np.full(a.shape, y))[0]) + out
    P = polar(a, r, y) + c.axis(np.full(a.shape, float(y)))
    tube(m, P, th, "fer_noir", .7, sides=7, caps=False); tube(m, P + V3(0, .22, 0), th * .7, "fer_noir", .7, sides=6, caps=False)
    for i in range(spikes):
        b = a0 + i * 2 * PI / spikes; o = polar(b, 1, 0); p = polar(b, r, y) + c.axis(np.array(float(y)))
        e = p + o * .55 + V3(0, .18, 0)
        tube(m, [p, p + o * .28 - V3(0, .12, 0), e], th * .6, "fer_noir", .75, sides=6)
        m.lathe("fer_noir", [(.02, -.05), (.19, .0), (.22, .05), (.19, .05)], tuple(e), 10, .8)
        k = Cierge(m, .11, m.rng.uniform(.3, .6), 5, .4)
        with m.at(tuple(e + V3(0, .03, 0))):
            k.build(m, sides=14, rows=9); k.light(m, .36)


def bougies(m, n=7, R=.7, hmax=.8, r0=.10, skip=0):
    """Une poignée de bougies posées par terre, fondues ensemble."""
    for i in range(n):
        a = i * 2.4; d = R * np.sqrt((i + .3) / n); h = hmax * m.rng.uniform(.35, 1) * (1.15 - .5 * d / R)
        with m.at(polar(a, d, -.03)):
            c = Cierge(m, r0 * m.rng.uniform(.8, 1.5), h, 6, .9, red=1 if i % 4 == 2 else 0); c.build(m, sides=18, rows=12)
            if i % 4 != 3:
                c.light(m, .24 + .9 * c.R)


# --- maisons ---------------------------------------------------------------------
def maison_cierge(m, R=2.45, H=5.4, red=2, seed=3, tint=IVORY):
    """Maison-cierge : un gros cierge creusé, porte de cercueil face à +z, la flamme pour cheminée."""
    c = Cierge(m, R, H, 17, .30, door=PI / 2, keep=.95, red=red, seed=seed, tint=tint).build(m)
    c.light(m, 1.9)
    porte_biere(m, c, PI / 2)
    for a, y in ((PI / 2 - .62, 2.5), (PI / 2 + .66, 2.7), (PI / 2 + .04, 3.35), (-.45, 1.4), (PI + .35, 1.5), (-1.3, 2.6), (PI + 1.25, 2.4)):
        fenetre(m, c, a, y)
    with m.at((1.75, 0, R + .25)):
        bougies(m, 5, .38, .75)
    for s in (-1, 1):    # petits cierges collés au fût
        a = PI / 2 + s * 1.15
        with m.at(polar(a, R * 1.16, -.05)):
            k = Cierge(m, .42 + .1 * s, 2.1 + .7 * s, 8, .6, red=1); k.build(m); k.light(m)
    return c


def maison_cierge_b(m):
    maison_cierge(m, 2.15, 6.6, 3, 9, HONEY)


def maison_torse(m):
    """Maison torsadée : le cierge a tourné en brûlant ; balcon de fer à mi-hauteur."""
    c = Cierge(m, 1.95, 7.4, 6, .42, tors=1.15, lobes=8, taper=.34, door=PI / 2, keep=.95, red=0, seed=5, lean=(.55, -.2), tint=(1.0, .84, .62)).build(m, sides=110)
    c.light(m, 1.7)
    porte_biere(m, c, PI / 2)
    for a, y in ((PI / 2 - .8, 2.2), (PI / 2 + .75, 2.5), (.1, 1.5), (PI + .1, 1.5), (PI / 2 + .1, 4.9), (-.9, 4.6), (PI + .8, 4.6)):
        fenetre(m, c, a, y, .23, .85)
    ferrure(m, c, 3.9, .10, .055, 7, .2)


def maison_eteinte(m):
    """Maison en deuil : l'éteignoir de fer posé dessus en guise de toit, et le crochet pour l'ôter."""
    c = Cierge(m, 2.25, 3.7, 15, .35, door=PI / 2, keep=.95, red=4, seed=7, tint=(.78, .72, .64)).build(m, glow=0, soot=.9)
    porte_biere(m, c, PI / 2)
    for a, y in ((PI / 2 - .7, 1.5), (PI / 2 + .7, 1.6), (-.3, 1.4), (PI + .3, 1.5)):
        fenetre(m, c, a, y, .24, .85)
    with m.at((.15, 3.15, 0), roll=-.10):
        m.lathe("fer_noir", [(2.62, -.35), (2.72, -.22), (2.56, -.05), (1.9, 1.05), (1.15, 2.6), (.52, 4.2), (.22, 5.1), (.05, 5.4)], sides=16 if LITE[0] else 40, tone=.95)
        m.lathe("noir", [(.05, 5.0), (2.5, -.3)], sides=16, tone=.2)
        for y, r in ((-.28, 2.72), (1.05, 1.95), (2.6, 1.20)):
            a = LOOP(36); tube(m, polar(a, r, y), .065, "fer_noir", 1.1, sides=6, caps=False)
        for i in range(0 if LITE[0] else 18):
            m.blob("fer_noir", polar(i * 2 * PI / 18, 2.70, -.12), .06, 1.2, sides=6, lump=0)
        a = np.linspace(-PI / 2, PI, 16); tube(m, np.stack([.42 * np.cos(a), 5.75 + .42 * np.sin(a), 0 * a], 1), .085, "fer_noir", 1.0, sides=8)
    with m.at((-1.9, 0, 2.5)):
        bougies(m, 6, .5, .6)
    with m.at((2.3, 0, 2.1)):
        bougies(m, 4, .35, .9)


def mere_veille(m):
    """La Mère-Veille : le premier cierge, jamais éteint. Trois portails, une couronne de sept cierges, le lustre de fer à mi-corps."""
    c = Cierge(m, 4.7, 9.6, 26, .22, taper=.24, door=PI / 2, keep=1.7, red=5, seed=12, rim=.07).build(m, sides=150, rows=80)
    c.light(m, 5.2)
    # Trois portails en ogive, l'un dans l'autre.
    for a, w, h in ((PI / 2, 1.25, 4.4), (PI / 2 - .78, .80, 3.1), (PI / 2 + .78, .80, 3.1)):
        p, yaw = c.at(a, .1, -.35)
        with m.at((p[0], 0, p[2]), yaw=yaw):
            pane(m, w * .96, h * .97, "noir", .30)
            pane(m, w * .80, h * .90, "vitre_froide", .34, .9)
            for i in range(3):
                O = ogive(w * (1.0 + .20 * i), h * (1.0 + .075 * i), 12); z = .42 + .20 * i
                tube(m, np.stack([O[:, 0], O[:, 1], np.full(len(O), z)], 1), .15, ["fer_noir", "cire", "cire"][i], [.8, 1, 1][i], [(1, 1, 1), RED, IVORY][i], sides=9)
            for i in range(4 if w > 1 else 2):
                m.block((0, .18 - .09 * i, .95 + .40 * i), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 2 * w + 1.1 - .1 * i, .18, .44, "dalles", .62)
    for i in range(9):
        a = PI / 2 + .36 + i * (2 * PI - .72) / 8
        fenetre(m, c, a, 4.9 + .5 * (i % 2), .40, 1.9)
    for a in (PI + .2, -.2, -PI / 2, PI + .9, -.9):
        fenetre(m, c, a, 1.6, .34, 1.5)
    ferrure(m, c, 7.35, .22, .11, 14, .1, 80)
    # Couronne : des cierges poussés sur le bord.
    for i in range(7):
        a = .35 + i * 2 * PI / 7; p = c.P(np.array(a), np.array(8.6), -.45)
        with m.at(tuple(p - V3(0, .5, 0))):
            k = Cierge(m, .55 + .12 * (i % 3), 2.6 + 1.1 * ((i * 3) % 4) / 2, 8, .55, red=1 if i % 3 == 0 else 0); k.build(m); k.light(m, 1.1)
    # Cierges de garde, au pied.
    for s in (-1, 1):
        for a, r, h in ((.52, .60, 3.9), (1.25, .8, 5.4), (1.75, .55, 3.2)):
            with m.at(polar(PI / 2 + s * a, 5.2 + .3 * r, -.05)):
                k = Cierge(m, r, h + .4 * s, 9, .6, red=1); k.build(m); k.light(m)
    for x, z in ((-2.5, 6.2), (2.6, 6.1)):
        with m.at((x, 0, z)):
            bougies(m, 8, .7, .8)


def tour_cierge(m):
    """Le long cierge : douze mètres de torsade, un escalier de fer enroulé, la flamme qui guide les égarés."""
    c = Cierge(m, 1.35, 12.6, 5, .75, tors=3.2, lobes=6, taper=.30, door=PI / 2, keep=.8, seed=21, lean=(-.5, .25), tint=(1.02, .90, .70)).build(m, sides=84, rows=110)
    c.light(m, 2.4)
    porte_biere(m, c, PI / 2, .50, 1.95)
    n = 26 if LITE[0] else 84; P = []
    for i in range(n):
        k = i / n; a = PI / 2 + .9 + k * 4.2 * 2 * PI; y = .5 + 10.3 * k
        r = float(c.r(np.array(a), np.array(y))[0]); o = polar(a, 1, 0); q = c.axis(np.array(y)) + V3(0, y, 0)
        m.beam(q + o * (r - .1), q + o * (r + .72), .34 if not LITE[0] else .9, .045, "fer_noir", tone=.85, segs=1, bend=0)
        P.append(q + o * (r + .70) + V3(0, .78, 0))
        if i % 3 == 0:
            tube(m, [P[-1] - V3(0, .8, 0), P[-1]], .020, "fer_noir", .8, sides=5)
    tube(m, P, .030, "fer_noir", .9, sides=6)
    for i in range(9):
        fenetre(m, c, .6 + i * 2.3, 2.4 + i * .95, .17, .62)
    ferrure(m, c, 11.3, .18, .06, 6)


def main_cire(m, side=1):
    """Main de cire sortie de terre, une flamme au bout de chaque doigt (gloire des veilleurs). Paume vers +z."""
    def f(P):
        P = P * [side, 1, 1]
        d = capsule(P, (0, -.4, 0), (0, 1.5, 0), .78, .62)
        d = join(d, ball(P, (.05, 2.25, .02), (1.02, 1.05, .52)), .35)
        d = join(d, ball(P, (-.62, 1.75, .28), (.48, .70, .40)), .25)
        T = [((-.70, 2.75), (-.95, 3.75), (-.98, 4.55), .27), ((-.22, 2.95), (-.30, 4.10), (-.26, 5.05), .285), ((.27, 2.90), (.36, 4.0), (.46, 4.85), .27), ((.72, 2.65), (.98, 3.45), (1.18, 4.10), .235)]
        for a, b, e, r in T:
            z = .10 + .1 * abs(a[0])
            d = join(d, capsule(P, (*a, .0), (*b, z), r * 1.12, r), .12); d = join(d, capsule(P, (*b, z), (*e, z + .22), r * 1.02, r * .86), .05)
        d = join(d, capsule(P, (-.85, 1.75, .25), (-1.50, 2.45, .62), .32, .29), .2); d = join(d, capsule(P, (-1.50, 2.45, .62), (-1.72, 3.15, .88), .285, .24), .05)
        d = carve(d, ball(P, (.10, 2.25, .72), (.62, .72, .36)), .25)
        # Coulures le long du poignet et des doigts.
        a = np.arctan2(P[..., 0], P[..., 2])
        y = P[..., 1]
        drip = .055 * np.clip(np.sin(a * 7 + .8 * np.sin(y * 1.3)) + .2 * np.sin(y * 2.1 + a * 3), 0, 1) * smooth(-y, -2.6, -.9) + .25 * np.exp(-np.clip(y, 0, 9) / .28)
        return d - drip
    lo, hi = np.array([-2.35, -.25, -1.5]), np.array([2.35, 5.5, 1.7]); step = .055 * (2.4 if LITE[0] else 1)
    G = np.stack(np.meshgrid(*[np.arange(lo[i], hi[i] + step, step) for i in range(3)], indexing="ij"), -1)
    from skimage.measure import marching_cubes
    from scipy.ndimage import map_coordinates, gaussian_filter
    F = f(G); v, tri, _, _ = marching_cubes(F, 0, spacing=(step,) * 3)
    at = lambda A: map_coordinates(A, (v / step).T, order=1, mode="nearest")
    n = unit(np.stack([at(x) for x in np.gradient(F, step)], 1)); cav = np.clip((at(gaussian_filter(F, 2.2)) - at(F)) / step, -1.2, 1.2); v = v + lo
    T = v[tri]; bad = (np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]) * n[tri].mean(1)).sum(1) < 0; tri[bad] = tri[bad][:, [0, 2, 1]]
    tips = [(-.98, 4.80, .40), (-.26, 5.30, .35), (.46, 5.08, .37), (1.18, 4.30, .40), (-1.72, 3.38, .90)]
    g = np.zeros(len(v))
    for t in tips:
        g = np.maximum(g, np.exp(-np.linalg.norm(v - np.array(t) * [side, 1, 1], axis=1) / .55))
    col = np.array(IVORY) * (1 + .22 * cav)[:, None] * (1 - np.clip(-cav, 0, 1)[:, None] * np.array([.10, .22, .36])) * (1 - .5 * np.exp(-np.clip(v[:, 1], 0, 9) / .8)[:, None] * np.array([.7, .9, 1.1]))
    m.tris("cire", v[tri].reshape(-1, 3), n[tri].reshape(-1, 3), np.stack([g, v[:, 1]], 1)[tri].reshape(-1, 2), col[tri].reshape(-1, 3))
    for t, h in zip(tips, (.75, .9, .8, .65, .65)):
        flamme(m, np.array(t) * [side, 1, 1] - V3(0, .10, 0), h)


def porte_mains(m):
    """La porte de la ville : deux mains de cire qui laissent passer (passage de 5,4 m), une chaîne et une lanterne entre les deux."""
    for s in (-1, 1):
        with m.at((s * 4.1, 0, 0), yaw=-s * .30, roll=s * .06):
            main_cire(m, s)
        with m.at((s * 5.6, 0, .9)):
            bougies(m, 6, .55, .8)
        with m.at((s * 3.0, 0, .35)):
            bougies(m, 3, .22, .5)
    a, b = V3(-2.55, 3.25, .55), V3(2.55, 3.25, .55)
    chain(m, a, b, .20, .028, .16, .7)
    lanterne(m, V3(0, 1.98 + .32, .55), 1.0)


def lanterne(m, p, k=1.0):
    """Cage de fer et sa bougie ; p : dessus de la cage."""
    with m.at(tuple(p)):
        m.lathe("fer_noir", [(.02, .0), (.10 * k, -.05 * k), (.21 * k, -.16 * k), (.20 * k, -.20 * k)], sides=8, tone=.8)
        m.lathe("fer_noir", [(.20 * k, -.74 * k), (.20 * k, -.70 * k), (.02, -.70 * k)], sides=8, tone=.8)
        for i in range(6):
            a = i * PI / 3; q = np.linspace(0, 1, 6)
            tube(m, polar(a, k * (.19 + .05 * np.sin(q * PI)), -k * (.18 + .54 * q)), .012 * k, "fer_noir", .8, sides=5)
        with m.at((0, -.70 * k, 0)):
            c = Cierge(m, .085 * k, .20 * k, 5, .5); c.build(m, sides=12, rows=8); c.light(m, .26 * k)


def lampe_veille(m):
    """Lampadaire : crosse de fer forgé, lanterne pendue (lueur à 1,95 m, 0,62 m vers +z), cire au pied."""
    t = np.linspace(0, 1, 26); a = np.clip((t - .55) / .45, 0, 1) * PI * 1.05
    R = .31; P = np.stack([0 * t, np.where(t < .55, -.1 + 2.35 * t / .55, 2.25 + R * np.sin(a)), np.where(t < .55, 0, R - R * np.cos(a))], 1)
    tube(m, P, .045 - .015 * t, "fer_noir", .85, sides=8)
    for y in (.5, 1.3, 2.1):
        m.lathe("fer_noir", [(.045, y - .05), (.075, y), (.045, y + .05)], sides=8, tone=.9)
    spiral(m, (0, 1.75, .02), (0, 0, -1), .018, .15, 1.3, "fer_noir", .9, stem=.05)
    lanterne(m, P[-1] + V3(0, .02, 0), .88)
    with m.at((0, -.02, 0)):
        bougies(m, 3, .22, .30, .06)


def grille_veille(m, L=2.6):
    """Clôture : piques de fer noir entre deux cierges trapus (section de 2,6 m)."""
    for s in ((-1,) if LITE[0] else (-1, 1)):
        with m.at((s * (L / 2 - .02), -.06, 0)):
            c = Cierge(m, .15, .95 + .15 * s, 6, .8, red=1 if s > 0 else 0); c.build(m, sides=20, rows=14); c.light(m, .34)
    for y in (.28, .82):
        m.beam((-L / 2, y, 0), (L / 2, y, 0), .05, .035, "fer_noir", tone=.7, segs=1, bend=0)
    n = 6 if LITE[0] else 11
    for i in range(n):
        x = -L / 2 + L * (i + 1) / (n + 1); h = 1.12 + .10 * np.cos(i * PI)
        tube(m, [(x, 0, 0), (x, h - .12, 0), (x, h - .06, 0), (x, h + .10, 0)], [.016, .016, .034, .002], "fer_noir", .75, sides=5)


def etal_veille(m):
    """Étal : un cercueil sur tréteaux, un linceul rayé tendu au-dessus, sceaux, flacons et mèches."""
    with m.at((1.25, .80, .05), pitch=-PI / 2, yaw=PI / 2):
        coffin(m, .46, 2.5, .22, .72)
    for x in (-.85, .85):
        for z in (-.32, .42):
            m.beam((x + .15, -.05, z), (x - .05, .70, z * .7), .07, .07, tone=.5, segs=1)
    for s in (-1, 1):
        for z, h in ((-.85, 2.65), (.85, 2.15)):
            tube(m, [(s * 1.45, -.1, z), (s * 1.45, h, z), (s * 1.45, h + .22, z)], [.045, .035, .004], "fer_noir", .8, sides=7)
    a, q = np.meshgrid(np.linspace(-1, 1, 25), np.linspace(0, 1, 9), indexing="ij")
    P = np.stack([a * 1.5, 2.62 - .50 * q - .16 * (1 - a ** 2) * np.sin(q * PI) - .06 * np.cos(a * 9) * q, -.88 + 1.85 * q], 2)
    N = unit(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1))); N = N * np.sign(N[..., 1:2])
    t = np.where((np.arange(25) // 3 % 2)[:, None, None] > 0, np.array([.24, .03, .05]), np.array([.46, .41, .33]))
    m.grid("toile", P, np.stack([a, q], 2), np.broadcast_to(t, P.shape), N=N)
    E = P[:, -1]; d = .22 + .10 * np.abs(np.sin(a[:, 0] * 8)); S = np.stack([E, E - V3(0, 1, 0) * d[:, None]], 1)
    m.grid("toile", S, np.stack([np.stack([a[:, 0]] * 2, 1), np.stack([d * 0, d], 1)], 2), np.broadcast_to(t, S.shape) * .9, N=np.broadcast_to(V3(0, .2, 1), S.shape))
    for i in range(5):
        with m.at((-.95 + .32 * i, .92, .22 - .28 * (i % 2)), pitch=-PI / 2):
            sceau(m, (0, 0, 0), .11)
    for i in range(4):
        m.lathe("verre_elfe", [(.001, 0), (.06, .0), (.08, .05), (.06, .13), (.025, .17), (.03, .22)], (.35 + .17 * i, .93, -.12 + .1 * (i % 2)), 10, 1.0, tint=[(.35, .55, .95), (.75, .12, .12), (.85, .8, .6), (.35, .30, .55)][i])
    for x, z, h in ((-1.05, -.15, .30), (.95, .2, .42), (1.10, .0, .25)):
        with m.at((x, .91, z)):
            c = Cierge(m, .07, h, 5, .7); c.build(m, sides=14, rows=9); c.light(m, .24)
    for i in range(6):    # mèches pendues
        x = -1.1 + .42 * i; tube(m, [(x, 2.10, .92), (x + .02, 1.82, .93), (x, 1.62, .92)], .014, "toile", .95, (.9, .85, .7), sides=5)


def bassin_veille(m):
    """Fontaine : vasque de fer pleine de cire chaude, des bougies qui flottent, un cierge qui pleure au milieu."""
    m.lathe("dalles", [(1.55, -.1), (1.55, .16), (1.42, .20), (1.30, .20)], sides=12, tone=.6)
    m.lathe("fer_noir", [(.55, .15), (1.02, .30), (1.30, .62), (1.38, .80), (1.32, .84), (1.22, .76)], sides=32, tone=.95)
    for i in range(8):
        a = i * PI / 4; tube(m, [polar(a, 1.02, .32), polar(a, 1.38, .66), polar(a, 1.48, .98), polar(a, 1.44, 1.10)], [.05, .045, .03, .005], "fer_noir", .9, sides=6)
    a, q = np.meshgrid(LOOP(40), np.linspace(0, 1, 9), indexing="ij")
    P = polar(a, 1.27 * q, .74 + .012 * np.sin(q * 18) + 0 * a)
    m.grid("cire", P, np.stack([.75 - .45 * q, q], 2), np.array(IVORY) * (.95 - .2 * q)[..., None], N=np.broadcast_to(V3(0, 1, 0), P.shape))
    with m.at((0, .62, 0)):
        c = Cierge(m, .34, 1.35, 10, .9, red=2, seed=4); c.build(m); c.light(m, .75)
    for i in range(6):
        with m.at(polar(i * 1.05 + .3, .85 + .12 * (i % 2), .72)):
            k = Cierge(m, .07, .12, 4, .5); k.build(m, sides=12, rows=7); k.light(m, .22)
    for i in range(7):    # débordements
        b = i * .9; t = np.linspace(0, 1, 9); L = m.rng.uniform(.25, .55)
        tube(m, polar(b, 1.37 - .10 * t, .84 - L * t), .05 * (1 - .3 * t) + .03 * np.exp(-((t - .92) / .1) ** 2), "cire", 1, IVORY, sides=7)


def forge_veille(m):
    """La forge, sous un grand éteignoir de fer suspendu à quatre cierges ; même foyer et même enclume qu'ailleurs."""
    forge(m, shelter=False)
    for s in (-1, 1):
        for z in (-1.45, 1.45):
            with m.at((s * 2.0, -.05, z)):
                c = Cierge(m, .22, 2.75, 7, .9, red=1 if s * z > 0 else 0); c.build(m, glow=.0, sides=26); 
    with m.at((0, 2.62, 0)):
        m.lathe("fer_noir", [(2.72, -.16), (2.80, -.02), (2.66, .10), (1.7, .85), (.95, 1.75), (.50, 2.75), (.42, 3.5), (.50, 3.55)], sides=36, tone=.95)
        m.lathe("noir", [(.4, 3.4), (.9, 1.7), (2.62, -.1)], sides=24, tone=.2)
        for y, r in ((-.06, 2.80), (.85, 1.74), (1.75, 1.0)):
            tube(m, polar(LOOP(36), r, y), .055, "fer_noir", 1.1, sides=6, caps=False)
    lanterne(m, V3(1.55, 2.35, 1.35), .8)


def borne_veille(m):
    """Borne : une stèle noyée de cire, un sceau rouge, trois bougies dessus (2,2 m)."""
    m.block((0, .75, 0), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), .72, 1.7, .34, "granit", .9)
    sceau(m, (0, 1.05, .19), .20)
    for x, h, r in ((-.22, .42, .10), (.02, .62, .12), (.24, .30, .09)):
        with m.at((x, 1.55, 0)):
            c = Cierge(m, r, h, 6, .8); c.build(m, sides=18, rows=10); c.light(m, .34)
    for i in range(11):
        a = -1.9 + i * .38; x = .40 * np.clip(a * .6, -1, 1); z = .17 * np.cos(a * .7) + .03
        t = np.linspace(0, 1, 9); L = m.rng.uniform(.2, .9)
        tube(m, np.stack([x + 0 * t, 1.62 - L * t, z + .02 * np.sin(t * 3)], 1), .055 * (1 - .35 * t) + .03 * np.exp(-((t - .93) / .09) ** 2), "cire", 1, IVORY, sides=7)
    with m.at((.42, 0, .25)):
        bougies(m, 4, .3, .4)


def banniere_veille(m):
    """Bannière : une pique de fer, un drap lie-de-vin déchiré, scellé de cire."""
    tube(m, [(0, -.1, 0), (0, 3.3, 0), (0, 3.45, 0), (0, 3.75, 0)], [.035, .03, .06, .004], "fer_noir", .8, sides=7)
    m.beam((-.62, 3.12, .05), (.62, 3.12, .05), .045, .045, "fer_noir", up=(0, 0, 1), tone=.8, segs=1, bend=0)
    a, q = np.meshgrid(np.linspace(-1, 1, 29), np.linspace(0, 1, 15), indexing="ij")
    L = 1.55 + .22 * np.abs(((a * 3.5) % 2) - 1) - .25 * np.abs(a)
    P = np.stack([a * .55, 3.10 - L * q, .09 + .05 * np.sin(a * 7 + q * 3) * q], 2)
    N = unit(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1))); N = N * np.sign(N[..., 2:])
    m.grid("toile", P, np.stack([a * .55, q * 1.5], 2), np.broadcast_to(np.array([.20, .035, .075]), P.shape) * (1 - .35 * q[..., None]), N=N)
    sceau(m, (0, 2.35, .14), .24)
    for s in (-1, 1):
        with m.at((s * .58, 3.14, .05)):
            c = Cierge(m, .06, .24, 5, .6); c.build(m, sides=14, rows=8); c.light(m, .24)
    with m.at((0, -.02, 0)):
        bougies(m, 4, .3, .4)


def banc_veille(m):
    """Banc : un couvercle de cercueil sur deux cierges morts."""
    for s in (-1, 1):
        with m.at((s * .62, -.05, 0)):
            Cierge(m, .17, .38, 6, .6).build(m, glow=0, sides=22, rows=10)
    with m.at((1.0, .40, 0), pitch=-PI / 2, yaw=PI / 2):
        coffin(m, .27, 2.0, .08, .75)


def cercueil(m):
    """Cercueil dressé, entrouvert : on y dort debout."""
    with m.at((0, 0, 0), pitch=-.10):
        coffin(m, .52, 2.15, .40, .55)
        pane(m, .36, 1.75, "noir", .25)
    with m.at((.62, 0, .32), yaw=.9, pitch=-.06):
        coffin(m, .52, 2.15, .08, .66)
    with m.at((-.55, 0, .35)):
        bougies(m, 4, .28, .45)


def tas_bougies(m):
    bougies(m, 11, 1.0, 1.15, .13)


def arbre_bougies(m):
    """Arbre mort : bois noir tordu, une bougie au bout de chaque branche, la cire qui pend."""
    rng = m.rng; tips = []
    def grow(p, d, L, r, depth):
        n = 7; P = [p]; q = p.copy(); w = d.copy()
        for i in range(n):
            w = unit(w + rng.normal(0, .17, 3) + V3(0, .05 if depth else .10, 0)); q = q + w * L / n; P.append(q.copy())
        k = np.linspace(0, 1, n + 1)
        tube(m, P, r * (1 - .45 * k) * (1 + .9 * np.exp(-k * 9) * (depth == 0)), "bois_noir", .5, sides=max(5, 10 - 2 * depth))
        if depth == 3 or r < .03:
            tips.append(P[-1]); return
        for j in range([3, 3, 2][depth]):
            a = rng.uniform(0, 2 * PI) if depth else j * 2.1 + rng.uniform(-.3, .3)
            side = unit(np.cross(w, polar(a, 1, .1))); at = P[-1] if j < 2 else P[-3]
            grow(np.array(at), unit(w * .55 + side * .85 + V3(0, .18, 0)), L * rng.uniform(.58, .78), r * .56, depth + 1)
    grow(V3(0, -.2, 0), V3(.08, 1, .03), 2.5, .26, 0)
    for i in range(5):
        a = i * 1.26; t = np.linspace(0, 1, 6); tube(m, polar(a + .3 * t, .15 + .75 * t, .30 * (1 - t) ** 1.6 - .08 * t), .11 * (1 - .75 * t), "bois_noir", .45, sides=6)
    for i, t in enumerate(tips):
        if LITE[0] and i % 3:
            continue
        with m.at(tuple(t - V3(0, .04, 0))):
            c = Cierge(m, .055, rng.uniform(.14, .26), 4, .6); c.build(m, sides=10, rows=7); c.light(m, .26)
        L = rng.uniform(.10, .32); tube(m, [t, t - V3(0, L * .6, 0), t - V3(0, L, 0)], [.022, .012, .018], "cire", 1, IVORY, sides=5)


FAR = ["maison_cierge", "maison_cierge_b", "maison_torse", "maison_eteinte", "mere_veille", "tour_cierge", "porte_mains", "lampe_veille", "grille_veille", "borne_veille", "arbre_bougies", "tas_bougies"]
NAMES = [maison_cierge, maison_cierge_b, maison_torse, maison_eteinte, mere_veille, tour_cierge, porte_mains, lampe_veille, grille_veille, etal_veille, bassin_veille, forge_veille, borne_veille, banniere_veille, banc_veille, cercueil, tas_bougies, arbre_bougies]
if __name__ == "__main__":
    for i, f in enumerate(NAMES):
        if len(sys.argv) > 1 and f.__name__ not in sys.argv[1:]:
            continue
        for lite in ([False, True] if f.__name__ in FAR else [False]):
            LITE[0] = lite
            m = Model(911 + i)
            f(m)
            m.parts = {k: [Model.face_out(p) for p in v] for k, v in m.parts.items()}
            save(OUT + f.__name__ + ("_loin" if lite else "") + ".glb", m.surfaces())
        LITE[0] = False
