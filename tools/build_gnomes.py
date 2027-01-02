"""Bâtiments des gnomes (Droite). Usage : ~/bl/bin/python tools/build_gnomes.py [nom…]
On n'y bâtit pas, on emménage : coquilles d'escargots géants polies et rayées, moulinets de toile au vent, bocaux de lucioles."""
import sys
import numpy as np
from fantasykit import *
from build_trees import save
from build_village import OUT, forge, miche, panier, navet

PI = np.pi
CREAM, HONEY, CORAL, SLATE, MINT, PLUM = (1.10, 1.00, .82), (1.00, .66, .30), (1.02, .42, .28), (.30, .42, .72), (.45, .88, .70), (.60, .34, .58)
SAILS = [(1.0, .78, .22), (.95, .30, .22), (.25, .50, .95), (.96, .92, .80)]
LOOKS = [(CREAM, CORAL, HONEY), (CREAM, SLATE, (.62, .70, .88)), ((1.05, .86, .56), (.52, .27, .15), CREAM), (CREAM, MINT, (.30, .58, .56)), ((1.08, .90, .86), PLUM, (.86, .56, .66))]


def polar(a, r, y):
    a, r, y = np.broadcast_arrays(np.asarray(a, float), np.asarray(r, float), np.asarray(y, float))
    return np.stack([np.cos(a) * r, y, np.sin(a) * r], -1)


def robes():
    """Robes des coquilles, peintes en images (u : tour du tube, v : un tour de spire) : bandes, flammèches, stries de croissance."""
    from PIL import Image
    from scipy.ndimage import gaussian_filter
    n = 1024
    v, u = np.mgrid[0:n, 0:n] / n
    wild = ((.80, .78, .70), (.50, .48, .40), (.60, .62, .48))
    for i, look in enumerate(LOOKS + [wild]):
        rng = np.random.default_rng(40 + i)
        N = lambda s: (lambda g: (g - g.min()) / np.ptp(g))(gaussian_filter(rng.random((n, n)), s, mode="wrap"))
        slow, fine = N((60, 24)) - .5, N((3, 14)) - .5
        a, b, c = (np.array(x, float) for x in look)
        w = u + .020 * np.sin(v * 2 * PI * 5) + .05 * slow
        e = lambda m_, h: smooth(h - np.abs((w - m_ + .5) % 1 - .5), -.0035, .0035)
        wide = np.clip(sum(e(m_, h) for m_, h in [(.04, .030), (.155, .050), (.27, .014), (.315, .010), (.43, .035), (.57, .035), (.70, .014), (.80, .050), (.925, .012)]), 0, 1)
        # Flammèches : des dents qui débordent des bandes larges, une fois par strie.
        saw = (v * 23 + .25 * np.sin(u * 2 * PI * 3) + slow) % 1
        flame = smooth(.085 * (1 - saw) ** 2 + .004 - np.minimum(np.abs((w - .235 + .5) % 1 - .5), np.abs((w - .635 + .5) % 1 - .5)), -.003, .003)
        col = a + (b - a) * wide[..., None]
        col = col + (c - col) * (.85 * flame * (1 - wide))[..., None]
        ridge = ((v * 46 + .6 * slow + .02 * np.sin(u * 2 * PI * 7)) % 1)
        col = col * (1 - .22 * smooth(ridge, .86, 1.0) + .05 * smooth(-ridge, -.14, 0) + .16 * fine + .10 * slow)[..., None]
        spots = smooth(N(5), .80, .84)[..., None]; col = col * (1 - .25 * spots)
        # L'image porte la couleur à demi : la matière la double, comme pour les autres photos.
        Image.fromarray((np.clip(np.clip(col, 0, 1.2) / 1.2, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)).save(OUT + "../textures/coquille_%d.png" % i)


class Shell:
    """Coquille : un cercle qui grandit en tournant. Axe selon +y local, sommet vers le haut ; l'ouverture est à l'angle `end`.
    W : agrandissement par tour. k : rayon du tube / distance à l'axe. T : descente. A : distance du centre de l'ouverture à l'axe."""
    def __init__(self, A, W=2.1, k=.42, T=0.0, turns=3.6, end=0.0, wide=1.0):
        self.A, self.W, self.k, self.T, self.turns, self.end, self.wide = A, W, k, T, turns, end, wide

    def c(self, t):
        return self.A * self.W ** (-np.asarray(t, float))

    def P(self, t, s, grow=0.0):
        """t : tours avant l'ouverture (0 = bouche) ; s : angle dans le tube (0 = dehors, PI/2 = haut)."""
        c = self.c(t); r = c * self.k + grow
        th = self.end - 2 * PI * np.asarray(t, float)
        rho = c + r * np.cos(s)
        y = self.T * (self.A - c) + r * self.wide * np.sin(s)
        return np.stack(np.broadcast_arrays(np.cos(th) * rho, y, np.sin(th) * rho), -1)

    def build(self, m, look, tone=1.0, lip=True, ribs=0.0, sides=32, per=40, cut=None):
        if LITE[0]:
            sides, per = 12, 14
        ph = m.rng.random(3) * 9
        n = int(self.turns * per)
        t = self.turns * (1 - np.linspace(0, 1, n) ** .8)
        s = np.linspace(-PI, PI, sides + 1) if cut is None else np.linspace(cut[0], cut[1], sides + 1)
        t_, s_ = np.meshgrid(t, s, indexing="ij")
        r = self.c(t_) * self.k
        g = .035 * r * np.exp(-t_ * 16) * 4 if lip else 0 * r
        g = g + ribs * r * np.abs(np.sin(t_ * PI * 15)) ** .7 * (t_ > .03)
        g = g - .012 * r * np.clip(np.sin(t_ * 2 * PI * 17), 0, 1) ** 4
        P = self.P(t_, s_, g)
        e = 1e-3
        C = self.P(t_, s_, -r)      # cœur du tube
        N = unit(P - C)
        if ribs:
            dt = self.P(t_ + e, s_, ribs * r * np.abs(np.sin((t_ + e) * PI * 15)) ** .7) - self.P(t_ - e, s_, ribs * r * np.abs(np.sin((t_ - e) * PI * 15)) ** .7)
            ds = self.P(t_, s_ + e) - self.P(t_, s_ - e)
            Q = unit(np.cross(dt, ds)); Q = Q * np.sign((Q * N).sum(-1))[..., None]; N = unit(N * .35 + Q)
        robe = LOOKS.index(look) if look in LOOKS else len(LOOKS)
        col = np.ones(s_.shape) * tone
        # Creux entre deux tours : là où le tour suivant recouvre celui-ci.
        deep = np.clip((np.abs(s_) - 1.45) / .9, 0, 1) if self.T == 0 else np.clip((s_ - .7) / .9, 0, 1) * (np.abs(s_) < 2.6) * .6
        col = col * (1 - .50 * deep)
        m.grid("robe_%d" % robe, P, np.stack([s_ / (2 * PI), t_], 2), col, N=N)
        e = self.P(np.array(self.turns), np.array(0.0), -self.c(self.turns) * self.k)
        m.blob("robe_%d" % robe, e * V3(0, 1, 0), self.c(self.turns) * (1 + self.k) * .98, .9, squash=self.wide * .6, sides=10, lump=0)
        # Dedans, nacré, jusqu'à un tiers de tour.
        tt = np.linspace(0, .33, 5 if LITE[0] else 12); a, b = np.meshgrid(tt, s, indexing="ij")
        r = self.c(a) * self.k
        I = self.P(a, b, -.07 * r)
        m.grid("nacre", I, np.stack([b * r, a * 9], 2), (1.0 - 2.3 * a)[..., None] * np.array([1.0, .84, .80]), N=-unit(I - self.P(a, b, -r)))
        if lip:
            tube(m, self.P(np.zeros(33), np.linspace(-PI, PI, 33), .045 * self.A * self.k), .075 * (self.A * self.k) ** .5 + .03, "nacre", .98, (1.12, .96, .80), sides=10, caps=False)


def rings(m, c, R, d, mat="nacre", tone=1.0, tint=(1, 1, 1), th=.03, n=33):
    """Cercle de rayon R autour de c, de normale d."""
    d = unit(np.array(d, float)); u = unit(np.cross(d, V3(.1, 1, .2))); v = np.cross(d, u); a = np.linspace(0, 2 * PI, n)
    tube(m, np.array(c, float) + u * (np.cos(a) * R)[:, None] + v * (np.sin(a) * R)[:, None], th, mat, tone, tint, sides=8, caps=False)


def hublot(m, c, d, R=.30, tint=(1.0, .85, .35)):
    """Hublot : verre bombé éclairé, cercle de laiton. c : centre, d : vers dehors."""
    d = unit(np.array(d, float)); u = unit(np.cross(V3(0, 1, 0), d)); v = np.cross(d, u); c = np.array(c, float)
    a = np.linspace(0, 2 * PI, 9 if LITE[0] else 21); q = np.linspace(0, 1, 4)
    A, Q = np.meshgrid(a, q, indexing="ij")
    P = c + u * (np.cos(A) * Q * R)[..., None] + v * (np.sin(A) * Q * R)[..., None] + d * (.10 * R * 2 * (1 - Q ** 2) + .03)[..., None]
    m.grid("vitrail", P, np.stack([A, Q], 2), np.broadcast_to(np.array(tint), P.shape) * (1.15 - .35 * Q[..., None]), N=np.broadcast_to(d, P.shape))
    rings(m, c + d * .03, R * 1.12, d, "or", .9, th=R * .17, n=21)
    if not LITE[0]:
        for w in (u, v):
            m.beam(c + w * R + d * .10, c - w * R + d * .10, .035, .035, "or", up=d, tone=.8, segs=1, bend=0)


def porte(m, R, z=0.0, y=0.0, tint=(.30, .62, .58), x=0.0):
    """Porte ronde en planches peintes dans la bouche d'une coquille : battant, œil éclairé, clenche en volute, marche. Face à +z."""
    with m.at((x, y, z)):
        a = LOOP(28)
        disc = np.array([[V3(0, 0, -.02), V3(np.cos(p) * R, np.sin(p) * R, -.02), V3(np.cos(q) * R, np.sin(q) * R, -.02)] for p, q in zip(a[:-1], a[1:])]).reshape(-1, 3)
        m.tris("chene", disc, np.repeat(V3(0, 0, 1)[None], len(disc), 0), disc[:, :2], np.repeat(np.array([[.42, .36, .30]]), len(disc), 0))
        r = R * .74; n = 5 if LITE[0] else 9
        for i in range(n):
            px = -r + 2 * r * (i + .5) / n; h = np.sqrt(max(.02, r * r - px * px))
            m.beam((px, -h, .05), (px, h, .05), 2 * r / n - .012, .07, "planche", up=(0, 0, 1), tone=.95 * m.rng.uniform(.85, 1.1), segs=1, bend=0, tint=tint)
        rings(m, (0, 0, .07), r * 1.03, (0, 0, 1), "or", .85, th=.05)
        hublot(m, (0, r * .34, .08), (0, 0, 1), r * .30)
        for s in (-1, 1):
            k = np.linspace(0, 1, 20); cy = s * r * .30 - .05
            q = .62 * r * (1 - k) ** .8 * .42
            C = np.stack([-r * .20 + np.cos(k * 8) * q * 1.0, cy + np.sin(k * 8) * q * s, k * 0 + .11], 1)
            tube(m, np.concatenate([[[-r * .93, cy, .11]], C]), .022, "fer_noir", 1.0, sides=6)
        spiral(m, (r * .62, -r * .12, .13), (-1, 0, 0), .020, .09, 1.2, "or", 1, stem=.02)


def pales(m, R=1.0, n=8, tints=SAILS, twist=.55, c=(0, 0, 0)):
    """Moulinet de toile : chaque aile part du moyeu, s'ouvre et se rabat au centre, comme un moulinet de papier. Axe z."""
    for i in range(n):
        a0 = i * 2 * PI / n; w = 2 * PI / n
        q, u = np.meshgrid(np.linspace(0, 1, 4 if LITE[0] else 9), np.linspace(0, 1, 4 if LITE[0] else 7), indexing="ij")
        ang = a0 + u * w * 1.18 * (.35 + .65 * q); r = R * (.10 + .90 * q) * (1 - .22 * u * q)
        z = .46 * R * twist * u ** 1.4 * np.sin(q * PI * .80) + .02
        P = np.stack([np.cos(ang) * r, np.sin(ang) * r, z], 2) + np.array(c)
        N = unit(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1))); N = N * np.sign(N[..., 2:])
        t = np.array(tints[i % len(tints)], float)
        col = (.95 - .22 * u + .10 * q)[..., None] * t
        m.grid("toile", P, np.stack([q * R, u * w * R], 2), col, N=N)
        d = V3(np.cos(a0), np.sin(a0), 0)
        m.log(np.array(c) + d * .05 * R + V3(0, 0, -.01), np.array(c) + d * R * 1.02, .020 * R ** .5, "chene", .8, 5)
        m.blob("or", np.array(c) + d * R * 1.03, .035 * R ** .5, 1, sides=6, lump=0)
    with m.at(np.array(c, float), pitch=PI / 2):
        m.lathe("or", [(.10 * R, -.06), (.13 * R, .05 * R), (.09 * R, .22 * R), (.03 * R, .30 * R), (.001, .34 * R)], sides=14, tone=.95)


def lucioles(m, c, r=.20, n=9):
    """Bocal de lucioles : verre mince, bouchon de bois, points de lumière. c : milieu du bocal."""
    with m.at(c):
        prof = [(.45, -1.0), (.86, -.92), (1.0, -.60), (1.0, .35), (.84, .70), (.56, .86), (.58, 1.02)]
        m.lathe("bocal", [(a * r, y * r * 1.15) for a, y in prof], sides=8 if LITE[0] else 18, tone=1.0)
        m.lathe("chene", [(.50 * r, 1.02 * r), (.52 * r, 1.42 * r), (.30 * r, 1.50 * r), (.001, 1.50 * r)], sides=10, tone=.9)
        rings(m, (0, 1.02 * r, 0), .60 * r, (0, 1, 0), "or", .9, th=.06 * r, n=15)
        for i in range(4 if LITE[0] else n):
            p = polar(m.rng.uniform(0, 6.28), .72 * r * np.sqrt(m.rng.random()), (((i * .618 + .3) % 1) * 1.5 - .85) * r)
            m.blob("luciole", p, r * (.07 + .035 * (i % 3)), 1.0, sides=6, lump=0)


def crosse(m, a, h, out, r=.06, hook=.55, mat="chene", tone=.75):
    """Perche de bois qui se courbe et s'enroule en escargot ; rend le point où pend la lampe."""
    q = np.linspace(0, 1, 34)
    out = unit(np.array(out, float)); side = np.cross(V3(0, 1, 0), out)
    P = np.array(a, float) + V3(0, 1, 0) * (q * h)[:, None] + side * (np.sin(q * 7) * .07)[:, None] + out * (-.10 * np.sin(q * PI))[:, None]
    e = P[-1]; k = np.linspace(0, 1, 30); R = hook * (1 - .80 * k); ang = PI - k * 2.15 * PI
    C = e + out * (hook + np.cos(ang) * R - 0)[:, None] + V3(0, 1, 0) * (np.sin(ang) * R)[:, None]
    L = np.concatenate([P[:-1], C])
    tube(m, L, r * np.linspace(1.25, .42, len(L)), mat, tone, sides=8)
    i = np.argmin(np.abs(ang + .12 * PI))
    return C[i]


def peigne(m, R=.8, tint=CORAL, ribs=11, cup=.28, tone=1.0, open_=1.18, under=True):
    """Valve de coquille Saint-Jacques dressée : charnière à l'origine, éventail vers +y, bombée vers +z."""
    n = ribs * (2 if LITE[0] else 6)
    a, q = np.meshgrid(np.linspace(-open_, open_, n + 1), np.linspace(0, 1, 4 if LITE[0] else 12), indexing="ij")
    f = a / open_
    rad = R * (1 - .10 * np.abs(f) ** 3) * (1 + .018 * np.cos(f * ribs * PI))
    wave = np.cos(f * ribs * PI)
    x, y = np.sin(a) * rad * q, np.cos(a) * rad * q
    z = cup * R * np.sin(np.clip(q * 1.25, 0, 1.25) * PI / 2) * (1 - .55 * f ** 2) + .030 * R * wave * q
    P = np.stack([x, y + .02, z], 2)
    N = unit(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1))); N = N * np.sign(N[..., 2:].mean())
    band = .5 + .5 * np.sin(q * 15 + .3 * np.sin(f * 9))
    col = (np.array(CREAM) * (1 - .8 * q ** .7 * (.55 + .45 * band))[..., None] + np.array(tint) * (.8 * q ** .7 * (.55 + .45 * band))[..., None]) * (.84 + .16 * wave)[..., None] * tone
    m.grid("nacre", P, P[..., :2], col, N=N)
    if under:
        m.grid("nacre", P - N * .025 * R ** .5, P[..., :2], np.array([1.0, .86, .82]) * (.62 + .25 * q)[..., None], N=-N)
        tube(m, P[:, -1] - N[:, -1] * .012, .020 * R ** .5 + .006, "nacre", 1.0, tuple(tint), sides=6)
    for s in (-1, 1):    # oreillettes
        E = np.array([[0, -.02, .02], [s * .26 * R, -.02, .02], [s * .24 * R, .15 * R, .06 * R], [0, .24 * R, .12 * R]])
        m.grid("nacre", np.array([[E[0], E[1]], [E[3], E[2]]]), np.array([[E[0][:2], E[1][:2]], [E[3][:2], E[2][:2]]]), np.broadcast_to(np.array(CREAM) * .8, (2, 2, 3)), N=np.broadcast_to(V3(0, 0, 1), (2, 2, 3)))


def cheminee(m, a, h=1.3, lean=(.3, 0, .1), r=.13):
    """Conduit tordu de terre cuite, chapeau pointu (sommet fumant)."""
    q = np.linspace(0, 1, 14); a = np.array(a, float)
    P = a + np.array(lean, float) * (np.sin(q * PI * 1.5) * .5 + q * .4)[:, None] + V3(0, 1, 0) * (q * h)[:, None]
    tube(m, P, r * (1.15 - .25 * q), "terre_cuite", .85, sides=10)
    for k in (.3, .62):
        i = int(k * 13); rings(m, P[i], r * 1.1, P[i + 1] - P[i], "or", .8, th=.03, n=13)
    e = P[-1]
    for i in range(3):
        m.log(e + polar(i * 2.1, r * .8, -.03), e + polar(i * 2.1, r * .95, .20), .018, "fer_noir", .9, 4)
    m.lathe("terre_cuite", [(r * 1.75, e[1] + .17), (r * 1.1, e[1] + .30), (r * .3, e[1] + .52), (.001, e[1] + .60)], (e[0], 0, e[2]), 12, .7)


def echelle(m, a, b, w=.34, rung=.26):
    a, b = np.array(a, float), np.array(b, float); d = b - a; L = np.linalg.norm(d); s = unit(np.cross(d, V3(0, .3, 1))) * w / 2
    for k in (-1, 1):
        m.log(a + s * k, b + s * k, .030, "chene", .85, 6)
    for i in range(int(L / rung)):
        p = a + d * (i + .6) * rung / L
        m.log(p - s * 1.15, p + s * 1.15, .020, "chene", 1.0, 5)


def fanions(m, a, b, n=9, sag=.45, drop=.30, tints=SAILS):
    """Guirlande de fanions entre a et b."""
    a, b = np.array(a, float), np.array(b, float); t = np.linspace(0, 1, 25)
    L = lambda t: a + (b - a) * np.asarray(t)[..., None] - V3(0, 1, 0) * (sag * 4 * np.asarray(t) * (1 - np.asarray(t)))[..., None]
    tube(m, L(t), .010, "chene", .6, sides=4, caps=False)
    side = unit(np.cross(b - a, V3(0, 1, 0)))
    for i in range(n):
        u0, u1 = (i + .12) / n, (i + .88) / n; p, q = L(np.array([u0, u1])); e = (p + q) / 2 - V3(0, drop, 0) + side * m.rng.uniform(-.06, .06)
        tri = np.array([p, q, e]); N = np.cross(q - p, e - p); N = unit(N)
        m.tris("toile", tri, [N] * 3, [(0, 0), (.2, 0), (.1, .3)], np.repeat(np.array([tints[i % len(tints)]]) * .95, 3, 0))


def volute(m, look=0, A=2.75, W=2.05, k=.50, wide=1.34):
    """Coquille d'escargot posée sur sa tranche, la bouche à terre face à +z. Rend la coquille et la hauteur de l'axe."""
    S = Shell(A, W, k, 0.0, 4.2, end=0.0, wide=wide)
    r = A * k; y0 = A + r * .84
    return S, y0


class Turn:
    """Repère : axe de la coquille couché selon x, bouche en bas, ouverte vers +z."""
    def __init__(self, m, pos=(0, 0, 0), flip=1):
        R = np.array([[0, flip, 0], [-1, 0, 0], [0, 0, 1]], float)    # local x -> -y monde ; local y -> x ; local z -> z
        if np.linalg.det(R) < 0:
            R[1:] = R[1:]
        self.m, self.R, self.t = m, R, np.array(pos, float)

    def __enter__(self):
        R, t = self.m.stack[-1]; self.m.stack.append((R @ self.R, t + R @ self.t))

    def __exit__(self, *a):
        self.m.stack.pop()

    def __call__(self, p):
        return np.asarray(p) @ self.R.T + self.t


def maison_volute(m, look=0, A=2.7):
    """Maison-escargot : la spirale se voit des deux côtés, la porte est dans la bouche, face à +z."""
    S, y0 = volute(m, look, A); r = A * S.k
    T = Turn(m, (0, y0, 0))
    with T:
        S.build(m, LOOKS[look % len(LOOKS)], ribs=.0)
    door = -y0 * 0 + .84 * r - .02
    porte(m, r * .90, -.16, door, [(.28, .58, .62), (.80, .36, .24), (.88, .64, .20), (.34, .48, .76), (.42, .62, .34)][look % 5])
    for i in range(3):
        m.block((m.rng.uniform(-.03, .03), .02 + .0 * i, .42 + .34 * i), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 1.25 - .16 * i, .16 - .03 * i, .36, "dalles", 1.05)
    for t, s in ((.16, .15), (.30, -.2), (.47, .25), (.66, -.1), (.12, -.9), (.36, 1.0), (.55, .9), (.42, -1.0), (.60, -.95), (1.02, 1.1), (1.30, -1.1)):
        rr = S.c(t) * S.k
        for sd in ((s, PI - s)[:1] if abs(s) < .5 else (s,)):
            p = T(S.P(np.array(t), np.array(sd))); c = T(S.P(np.array(t), np.array(sd), -rr))
            if p[1] > .7:
                hublot(m, p - unit(p - c) * .02, p - c, min(.30, .26 * rr + .03))
    # Cales de bois au pied.
    for s in (-1, 1):
        for z in (-.9, -2.0):
            m.beam((s * (r * 1.15 + .25), -.1, z), (s * r * .88, r * .62 + .1 * abs(z), z), .15, .15, tone=.75, segs=1)
    top = T(S.P(np.array(.5), np.array(0.0)))
    cheminee(m, T(S.P(np.array(.64), np.array(.5))) - V3(0, .15, 0), 1.35, (.35, 0, -.15))
    # Auvent rayé au-dessus de la porte.
    a, q = np.meshgrid(np.linspace(-1.05, 1.05, 15), np.linspace(0, 1, 5), indexing="ij")
    P = np.stack([np.sin(a) * (r * 1.06 + .22 * q), door + np.cos(a) * (r * 1.06) + .10 - .30 * q ** 1.5, .05 + .95 * q], 2)
    N = unit(np.stack([np.sin(a), np.cos(a), .35 + 0 * a], 2)); t = np.array([SAILS[(look * 2) % 4], SAILS[3]])[(np.arange(15) // 2) % 2]
    m.grid("toile", P, np.stack([a, q], 2), np.repeat(t[:, None], 5, 1) * .95, N=N)
    for s in (-1, 1):
        e = P[1 if s < 0 else -2, -1]
        m.log((e[0], -.1, e[2]), e, .035, "chene", .85, 6)
        lucioles(m, (e[0], e[1] - .36, e[2] + .02), .13, 6)
        tube(m, [e, e - V3(0, .2, 0)], .010, "fer_noir", 1, sides=4)
    # Mât du moulinet (le moulinet tourne à part : voir VillageScene).
    tube(m, [top - V3(0, .3, 0), top + V3(0, .95, 0)], .055, "chene", .8, sides=7)
    m.beam(top + V3(0, .95, -.25), top + V3(0, .95, .30), .09, .09, tone=.85, segs=1)
    m.blob("or", top + V3(0, 1.05, 0), .07, 1, sides=8, lump=0)
    print("  moyeu", np.round(top + V3(0, .95, .32), 2))


def maison_toupie(m, look=3):
    """Maison-toupie : coquille debout, en cône, trois étages de spirale, la porte sous le dernier tour, face à +z."""
    S = Shell(1.75, 1.52, .60, 2.05, 5.6, end=0.0, wide=1.0)
    r = S.A * S.k; y0 = r * .90
    dx = -S.A
    with m.at((dx * .55, y0, 0)):
        S.build(m, LOOKS[look], ribs=.045)
        for t, s in ((.20, .25), (.36, .1), (.55, .25), (.72, .1), (.90, .2), (1.22, .2), (1.48, .25), (1.72, .2), (2.1, .2), (2.5, .25)):
            rr = S.c(t) * S.k; p = S.P(np.array(t), np.array(s)); c = S.P(np.array(t), np.array(s), -rr)
            hublot(m, p, p - c, .30 * rr ** .8)
    x = S.A + dx * .55
    porte(m, r * .88, -.14, y0, (.86, .52, .22), x)
    m.lathe("moellon", [(1.45, -.3), (1.38, .55), (1.22, 1.25), (.9, 1.5)], (dx * .55, 0, 0), 20, .9)    # socle de pierre
    for i in range(3):
        m.block((x, .02, .42 + .33 * i), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 1.1 - .14 * i, .15 - .03 * i, .34, "dalles", 1.05)
    a = np.array([dx * .55, 0, 0]); top = y0 + S.T * S.A + .12
    # Balcon de planches au deuxième tour, échelle dehors.
    R = 1.78; h = 2.95
    for i in range(15):
        t = -.5 + i * .17; m.beam(a + polar(PI / 2 + t, 1.15, h), a + polar(PI / 2 + t, R + .35, h), .33, .05, "planche", tone=.9, segs=1, bend=0)
    P = np.array([a + polar(PI / 2 + t, R + .30, h + .48) for t in np.linspace(-.55, 1.95, 20)]); tube(m, P, .032, "chene", .9, sides=6)
    for i in range(0, 20, 2):
        m.log(P[i] - V3(0, .5, 0), P[i], .022, "chene", .9, 5)
    for t in (-.3, .5, 1.3):
        m.beam(a + polar(PI / 2 + t, 1.5, h - .75), a + polar(PI / 2 + t, R + .25, h - .04), .09, .09, tone=.7, segs=1)
    e = a + polar(PI / 2 + 1.95, R + .2, h); echelle(m, e * V3(1.45, 0, 1.45) - V3(0, .1, 0), e + V3(0, .25, 0))
    with m.at((x + r * 1.20, y0 + .65, .18)):
        lucioles(m, (0, 0, 0), .15, 7)
    tube(m, [(x + r * .7, y0 + r * .85, .05), (x + r * 1.1, y0 + 1.15, .15), (x + r * 1.2, y0 + .88, .18)], .022, "fer_noir", 1, sides=5)
    cheminee(m, a + V3(0, y0 - .15, 0) + S.P(np.array(1.30), np.array(.6)), 1.35, (-.3, 0, -.2), .12)
    tube(m, [a + V3(0, top - .4, 0), a + V3(0, top + .7, 0)], .05, "chene", .8, sides=7)
    m.beam(a + V3(0, top + .7, -.2), a + V3(0, top + .7, .28), .08, .08, tone=.85, segs=1)
    print("  moyeu", np.round(a + V3(0, top + .7, .30), 2))


def grand_nautile(m, A=5.0, W=3.0):
    """Le Grand Nautile : coquille fendue en deux, chaque loge fermée d'un vitrail. L'axe est selon z, la coupe regarde +z ;
    la dernière loge, ouverte, sert de salle commune."""
    k = .5; S = Shell(A, W, k, 0, 3.6, wide=.92)
    end = -.10 * PI
    cy = 0.0
    at = lambda t: end - 2 * PI * np.asarray(t, float)     # angle dans le plan de coupe (sens horaire en remontant vers le centre)
    out = lambda t: A * (1 + k) * W ** (-np.asarray(t, float))
    inn = lambda t: np.maximum(A * (1 - k) * W ** (-np.asarray(t, float)), 0)
    low = max(-np.sin(at(t)) * out(t) for t in np.linspace(0, 1, 200)); cy = low - .35
    pt = lambda t, r, z=0.0: np.stack(np.broadcast_arrays(np.cos(at(t)) * r, cy + np.sin(at(t)) * r, z), -1)
    # Dos de la coquille : la moitié arrière.
    look = (CREAM, (.92, .36, .20), (.98, .62, .30)); ph = m.rng.random(3) * 9
    n = 60 if LITE[0] else 190; sd = 10 if LITE[0] else 24
    t = 3.6 * (1 - np.linspace(0, 1, n) ** .8); s = np.linspace(-PI, 0, sd)
    t_, s_ = np.meshgrid(t, s, indexing="ij"); c = A * W ** -t_; r = c * k
    P = pt(t_, c + r * np.cos(s_), r * .92 * np.sin(s_)); N = unit(np.stack([np.cos(at(t_)) * np.cos(s_), np.sin(at(t_)) * np.cos(s_), np.sin(s_)], 2))
    fl = np.clip(np.sin(t_ * 2 * PI * 9 + 1.2 * np.sin(s_ * 2)) * 2.2 - .2, 0, 1) * smooth(-np.abs(s_ + .3), -1.5, -.6) * smooth(t_, .10, .3)
    col = np.array(look[0]) * (1 - fl[..., None]) + np.array(look[1]) * fl[..., None]
    col = col * (1 - .10 * np.clip(np.sin(t_ * 2 * PI * 40), 0, 1) ** 4)[..., None]
    m.grid("nacre", P, np.stack([s_ * r, t_ * 9], 2), col, N=N)
    # Dedans : nacre rosée, plus sombre au fond des loges.
    Q = pt(t_, c + r * .95 * np.cos(s_), r * .87 * np.sin(s_))
    m.grid("nacre", Q, np.stack([s_ * r, t_ * 9], 2), np.array([1.0, .80, .76]) * (.55 + .35 * smooth(np.cos(s_), -.5, 1))[..., None], N=-N)
    # Tranche : bord extérieur et spire, en nacre claire soulignée d'or.
    tt = np.linspace(0, 3.3, 60 if LITE[0] else 200)
    tube(m, pt(tt, out(tt) * .985, .02), np.maximum(.045, .034 * out(tt)), "nacre", 1.0, (1.14, 1.04, .88), sides=10)
    tube(m, pt(tt, out(tt) * .985, .02 + np.maximum(.045, .034 * out(tt))), .030, "or", 1.0, sides=6)
    edge = pt(np.zeros(20), A + A * k * np.cos(np.linspace(-PI, 0, 20)), A * k * .92 * np.sin(np.linspace(-PI, 0, 20))); tube(m, edge, .16, "nacre", 1.0, (1.14, 1.0, .84), sides=10)
    # Cloisons et vitraux.
    body = .36; walls = [body]
    while walls[-1] < 2.9:
        walls.append(walls[-1] + .062 + .004 * len(walls))
    bend = lambda f: .050 * np.sin(f * PI)
    hue = [(1.25, .78, .25), (1.25, .45, .22), (1.1, .30, .45), (.60, .42, 1.15), (.28, .62, 1.25), (.25, .95, .85), (.50, 1.10, .40), (1.1, 1.0, .30)]
    f = np.linspace(0, 1, 5 if LITE[0] else 11)
    lineof = lambda w, z=0.0: pt(w + bend(f), inn(w + bend(f)) * (1 - f) * 1.0 + out(w + bend(f)) * f * .98, z)
    for i, w in enumerate(walls):
        L = lineof(w, .03); size = out(w) - inn(w)
        tube(m, L, .018 * size + .022, "nacre", .98, (1.14, 1.02, .86), sides=7); 
        if size > .5:
            tube(m, L + V3(0, 0, .018 * size + .03), .018, "or", 1.0, sides=5)
        # Cloison pleine derrière le vitrail.
        if i + 1 < len(walls):
            w2 = walls[i + 1]; u, g = np.meshgrid(np.linspace(0, 1, 5), f, indexing="ij")
            tq = (w + bend(g)) * (1 - u) + (w2 + bend(g)) * u
            G = pt(tq, inn(tq) * (1 - g) + out(tq) * g * .97, -.06 * size)
            h = np.array(hue[i % 8]); c = (.62 + .55 * np.sin(u * PI) * np.sin(np.clip(g, .05, .95) * PI))[..., None] * h
            m.grid("loge", G, G[..., :2], c, N=np.broadcast_to(V3(0, 0, 1), G.shape))
            if size > 1.1 and not LITE[0]:    # plombs
                for q in (.33, .66):
                    j = tq[:, 0] * 0 + np.linspace(w, w2, 5)
                    tube(m, pt(j + bend(q), inn(j + bend(q)) * (1 - q) + out(j + bend(q)) * q * .97, -.02), .016, "fer_noir", .9, sides=4)
    # Salle commune : plancher, comptoir de tonneaux, bocaux pendus, grand mur du fond au fond de la dernière loge.
    L0 = lineof(walls[0], 0); g, b = np.meshgrid(f, np.linspace(0, 1, 7), indexing="ij")
    rr = (out(walls[0]) - inn(walls[0])) / 2
    G = L0[:, None] + V3(0, 0, -1) * (b * rr * .9 * np.sqrt(np.clip(1 - (2 * g - 1) ** 2, 0, 1)))[..., None]
    nn = unit(pt(walls[0] - .01, 1.0) - pt(walls[0], 1.0))
    m.grid("nacre", G, np.stack([g * 2 * rr, b * rr], 2), np.broadcast_to(np.array([.95, .78, .72]) * .8, G.shape), N=np.broadcast_to(nn, G.shape))
    y = .22
    xs = [x for x in np.arange(-2.4, 6.6, .42)]
    for x in xs:    # plancher
        rho = np.hypot(x, y - cy)
        if rho < A * 1.47:
            d = min(2.0, .92 * np.sqrt(max(0.02, (A * k * .92) ** 2 - (rho - A * 1.02) ** 2))) if rho > A * .5 else 1
            m.beam((x, y, .55), (x, y, -d), .40, .10, "planche", tone=m.rng.uniform(.75, 1.0), segs=1, bend=0)
    for i, x in enumerate((-.6, .6, 1.8, 3.0, 4.2)):
        h = cy - .55 if abs(x) < 2.0 else cy - .7 - .1 * i
        p = V3(x, 0, -.2); rho = A * (1 - k) * 1.0
        yy = cy - np.sqrt(max(.05, (inn(.18) * .9) ** 2 - min(x, 1.2) ** 2)) if x < 1.3 else cy - .9
        yy = min(yy, 3.1 + .15 * (i % 2)) if x < 1.3 else 2.9 - .22 * (i % 2)
        tube(m, [(x, yy + .9, -.15), (x, yy + .26, -.15)], .012, "fer_noir", 1, sides=4); lucioles(m, (x, yy, -.15), .19, 8)
    for i, x in enumerate((-.9, .05)):
        with m.at((x, y + .05, -.95), pitch=0):
            m.lathe("chene", [(.001, 0), (.27, 0), (.34, .3), (.35, .42), (.34, .54), (.27, .84), (.001, .84)], sides=14, tone=.85)
            for h in (.14, .70):
                rings(m, (0, h, 0), .315, (0, 1, 0), "or", .7, th=.022, n=19)
    m.beam((1.0, y + .72, -.9), (3.2, y + .72, -.9), .55, .08, "planche", tone=1.0, segs=1, tint=(1, .85, .6))
    for x in (1.2, 3.0):
        m.log((x, y, -.9), (x, y + .7, -.9), .07, "chene", .8, 7)
    for i in range(6):
        m.lathe("terre_cuite", [(.05, 0), (.07, .05), (.065, .13), (.05, .13), (.045, .03)], (1.25 + .3 * i, y + .76, -.8 - .12 * (i % 2)), 9, .8 + .1 * (i % 3))
    for i in range(4):    # marches
        m.block((2.6, .16 - .05 * i, .78 + .36 * i), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 3.4 - .3 * i, .14, .38, "dalles", 1.05)
    # Étais et mât.
    for s, x0 in ((-1, -5.3), (1, 7.2)):
        for z in (-.5, -1.7):
            m.beam((x0, -.1, z), (x0 - s * 1.5, 2.0, z), .20, .20, tone=.7, segs=2)
    i = np.argmax([pt(np.array(q), out(q))[1] for q in np.linspace(.3, 1.2, 90)]); q = np.linspace(.3, 1.2, 90)[i]; top = pt(np.array(q), out(q))
    tube(m, [top - V3(0, .3, 0), top + V3(0, 1.9, 0)], .09, "chene", .8, sides=8); m.beam(top + V3(0, 1.9, -.3), top + V3(0, 1.9, .5), .16, .16, tone=.85, segs=1)
    print("  moyeu", np.round(top + V3(0, 1.9, .55), 2), "axe", round(cy, 2), "bouche", np.round(pt(np.array(0.), A), 2))


def tour_vis(m):
    """La tour-vis : coquille haute et fine de dix tours, rampe de bois enroulée, vigie au sommet."""
    S = Shell(1.55, 1.235, .62, 6.6, 11.5, end=.5 * PI, wide=1.15)
    r = S.A * S.k; y0 = r * .9
    with m.at((0, y0, 0)):
        S.build(m, LOOKS[1], ribs=.05, per=34, sides=24)
        for i in range(17):
            t = .22 + i * .31; rr = S.c(t) * S.k; p = S.P(np.array(t), np.array(.1)); c = S.P(np.array(t), np.array(.1), -rr); hublot(m, p, p - c, .26 * rr ** .7)
    h = S.T * S.A
    # Rampe : planches en porte-à-faux le long de la suture.
    n = 24 if LITE[0] else 74
    P = []
    for i in range(n):
        t = .12 + 4.6 * (i / n); rr = S.c(t) * S.k; c = S.c(t)
        y = y0 + S.T * (S.A - c) + rr * .95; th = S.end - 2 * PI * t; o = polar(th, 1, 0)
        ra = c + rr * .25; rb = c + rr + .52
        m.beam(o * ra + V3(0, y, 0), o * rb + V3(0, y, 0), 2 * PI * 4.6 * (c + rr) / n * 1.02, .05, "planche", tone=m.rng.uniform(.8, 1.0), segs=1, bend=0)
        P.append(o * (rb - .05) + V3(0, y + .55, 0))
        if i % 3 == 0:
            m.log(P[-1] - V3(0, .6, 0), P[-1], .022, "chene", .9, 5)
            m.beam(o * (c + rr * .75) + V3(0, y - .55, 0), o * (rb - .1) + V3(0, y - .03, 0), .07, .07, tone=.7, segs=1)
    tube(m, P, .030, "chene", .95, sides=6)
    # Vigie.
    y = y0 + h - 1.1
    for i in range(12):
        a = i * 2 * PI / 12; m.beam(polar(a, .15, y), polar(a, 1.25, y), .52, .06, "planche", tone=.9, segs=1, bend=0); m.log(polar(a, 1.18, y), polar(a, 1.18, y + .62), .024, "chene", .9, 5)
        m.beam(polar(a, .35, y - .8), polar(a, 1.1, y - .05), .07, .07, tone=.7, segs=1) if i % 3 == 0 else None
    rings(m, (0, y + .62, 0), 1.18, (0, 1, 0), "chene", .95, th=.035)
    for i in range(4):
        a = i * PI / 2 + .4; m.log(polar(a, 1.1, y), polar(a, 1.0, y + 1.75), .035, "chene", .85, 6)
    with m.at((0, y + 1.72, 0), pitch=-PI / 2 * 0):
        m.lathe("toile", [(1.42, -.12), (1.30, .02), (.62, .40), (.18, .95), (.03, 1.45)], sides=16, tone=.95, tint=SAILS[1])
    lucioles(m, (0, y + 1.15, 0), .30, 12)
    tube(m, [(0, y + 3.0, 0), (0, y + 3.7, 0)], .04, "chene", .8, sides=6); m.beam((0, y + 3.7, -.2), (0, y + 3.7, .3), .08, .08, tone=.85, segs=1)
    porte(m, r * .88, 0, y0, (.28, .50, .80)) if False else None
    with m.at((0, 0, 0), yaw=PI / 2 * 0):
        # La bouche regarde +x à l'angle PI/2 : on l'ouvre vers le joueur en tournant le repère.
        with m.at((0, y0, S.A), yaw=-PI / 2):
            porte(m, r * .9, -.14, 0, (.28, .50, .80))
    print("  moyeu", np.round([0, y + 3.7, .32], 2), "vigie", round(y, 2))


def moulinet(m):
    """Moulinet de maison, rayon 1, axe z : il tourne."""
    pales(m, 1.0)


def moulinet_geant(m):
    pales(m, 2.3, 12, [SAILS[i] for i in (0, 3, 1, 3, 2, 3)], .5)


def mat_moulinet(m):
    """Perche plantée au bord du chemin, pour un moulinet (moyeu à 3,05 m, 0,2 m vers +z)."""
    q = np.linspace(0, 1, 20)
    tube(m, np.stack([.10 * np.sin(q * 5), -.2 + 3.25 * q, .06 * np.sin(q * 8)], 1), .065 - .022 * q, "chene", .85, sides=8)
    e = V3(.10 * np.sin(5), 3.05, .06 * np.sin(8)); m.beam(e - V3(0, 0, .12), e + V3(0, 0, .2), .07, .07, tone=.9, segs=1)
    for i in range(4):
        with m.at(polar(i * 1.6, .16, -.03), yaw=-i * 1.6 + PI / 2, pitch=.35):
            peigne(m, .26, [CORAL, HONEY, SLATE, MINT][i], 7)
    fanions(m, e - V3(0, .25, 0), e + V3(.0, -1.1, -.03), 3, .02, .22)


def lampe_bocal(m):
    """Lampadaire : perche enroulée en escargot, bocal de lucioles (lueur à 2,2 m, 0,62 m vers +z)."""
    e = crosse(m, (0, -.1, 0), 2.45, (0, 0, 1), .060, .40)
    p = V3(0, 2.14, .62)
    tube(m, [e, (e + p) / 2 + V3(0, .1, 0), p + V3(0, .30, 0)], .012, "fer_noir", 1, sides=5)
    lucioles(m, p, .22, 12)
    for i in range(3):
        with m.at(polar(i * 2.1 + .5, .13, -.03), yaw=-(i * 2.1 + .5) + PI / 2, pitch=.4):
            peigne(m, .24, [HONEY, CORAL, MINT][i], 7)


def porte_cornes(m):
    """La porte du bourg : deux grandes ammonites dressées dos à dos, fanions et bocaux entre les deux (passage de 5,4 m)."""
    for s in (-1, 1):
        S = Shell(1.55, 1.95, .44, 0, 4.0, end=.0, wide=.85)
        # Axe selon z : plan du portail. La spirale s'enroule vers dehors, la bouche est au sol côté chemin.
        R = np.array([[0, 0, -s], [-1, 0, 0], [0, 1, 0]], float).T
        frame = np.stack([V3(0, -1, 0), V3(0, 0, 1), V3(-s, 0, 0)], 1)
        T, t = m.stack[-1]; o = V3(s * 4.25, 2.15, 0)
        m.stack.append((T @ frame, t + T @ o)); S.build(m, LOOKS[0 if s > 0 else 1], ribs=.085); m.stack.pop()
        m.blob("or", o + V3(0, 0, .0), .16, 1, sides=10, lump=0, sq=(1, 1, 3.2)) if False else None
        for z in (-.62, .62):
            m.beam((s * 5.9, -.1, z), (s * 4.6, 1.3, z * .9), .14, .14, tone=.7, segs=1)
        # Mât au-dessus de chaque ammonite.
        q = np.linspace(0, 1, 16)
        tube(m, np.stack([s * (3.35 + .55 * np.sin(q * PI) * .5), -.2 + 5.5 * q, -.75 + q * 0], 1), .10 - .03 * q, "chene", .85, sides=8)
        m.beam((s * 3.35, 5.25, -.95), (s * 3.35, 5.25, -.42), .10, .10, tone=.9, segs=1)
    a, b = V3(-3.35, 4.75, -.75), V3(3.35, 4.75, -.75)
    fanions(m, a, b, 15, .55, .42)
    fanions(m, a - V3(0, .75, 0), b - V3(0, .75, 0), 13, .30, .30, SAILS[::-1]) if False else None
    for i, x in enumerate((-2.2, -1.1, 0, 1.1, 2.2)):
        y = 4.75 - .55 * (1 - (x / 3.35) ** 2) - .62 - .12 * (i % 2)
        tube(m, [(x, y + .62 + .12 * (i % 2), -.75), (x, y + .25, -.75)], .010, "fer_noir", 1, sides=4); lucioles(m, (x, y, -.75), .17, 8)
    print("  moyeux", (-3.35, 5.25, -.40), (3.35, 5.25, -.40))


def muret_peigne(m, L=2.6):
    """Clôture : coquilles Saint-Jacques plantées côte à côte, une corde à fanions par-dessus (section de 2,6 m)."""
    n = 4; cols = [CORAL, HONEY, SLATE, CREAM, MINT, PLUM]
    for i in range(n):
        x = -L / 2 + L * (i + .5) / n
        with m.at((x, -.06, .05 * (i % 2)), yaw=m.rng.uniform(-.12, .12), pitch=m.rng.uniform(-.06, .06), roll=m.rng.uniform(-.08, .08)):
            peigne(m, .62 + .08 * ((i * 7) % 3), (CORAL, HONEY, SLATE, MINT)[i], 9)
    for s in (-1, 1):
        m.log((s * (L / 2 - .02), -.1, -.05), (s * (L / 2 - .02), 1.05, -.05), .035, "chene", .8, 6)
    if not LITE[0]:
        fanions(m, (-L / 2, 1.0, -.05), (L / 2, 1.0, -.05), 8, .10, .16)


def etal_gnome(m):
    """Étal : une Saint-Jacques géante pour auvent, plateau posé sur deux bénitiers, bocaux et fruits."""
    with m.at((0, 1.05, -.95), pitch=.72):
        peigne(m, 2.25, CORAL, 13, .30)
    for s in (-1, 1):
        q = np.linspace(0, 1, 10)
        tube(m, np.stack([s * (1.25 + .10 * np.sin(q * PI)), -.1 + 2.0 * q + .30 * q, .50 - .25 * q], 1), .05, "chene", .8, sides=7)
        with m.at((s * .95, .0, 0), pitch=-1.35):
            peigne(m, .55, CREAM, 7, .5)
        m.log((s * .95, -.05, -.1), (s * .95, .68, -.1), .09, "chene", .7, 8)
    m.log((0, -.1, -.92), (0, 1.25, -.98), .10, "chene", .7, 8)
    m.beam((-1.5, .74, .05), (1.5, .74, .05), .95, .07, "planche", up=(0, 1, 0), tone=.95, segs=2)
    m.beam((-1.5, .74, .50), (1.5, .74, .50), .05, .14, tone=.8, segs=1)
    with m.at((-1.05, .78, .1)):
        panier(m, .24, .16, fill=(navet, 15))
    for i in range(4):
        x = -.50 + .27 * i; c = [(.9, .3, .2), (.95, .7, .2), (.4, .7, .3), (.5, .3, .7)][i]
        with m.at((x, .78, .10 - .10 * (i % 2))):
            m.lathe("terre_cuite", [(.001, .01), (.085, .01), (.10, .05), (.10, .16), (.08, .20)], sides=12, tone=1.0, tint=c)
            m.lathe("toile", [(.105, .17), (.09, .22), (.04, .235), (.001, .24)], sides=10, tone=.95, tint=SAILS[i % 4])
    for x, z in ((.68, .12), (.95, .0), (.82, .30)):
        miche(m, (x, .79, z), .12)
    for i, x in enumerate((-.75, 0, .75)):
        y = 1.95 + (.10 if x == 0 else 0); tube(m, [(x, y + .34, .1), (x, y + .2, .1)], .009, "fer_noir", 1, sides=4); lucioles(m, (x, y, .1), .13, 6)


def source_gnome(m):
    """Fontaine : un bénitier géant plein d'eau, une petite vis au milieu d'où l'eau redescend en colimaçon."""
    n = 10; a, q = np.meshgrid(np.linspace(0, 2 * PI, 91), np.linspace(0, 1, 10), indexing="ij")
    w = np.cos(a * n); R = 1.28 + .12 * w * q
    P = polar(a, R * (.25 + .75 * np.sin(q * PI / 2)), -.10 + .78 * q ** 1.6 + .09 * w * q ** 3)
    d = unit(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1))); d = d * np.sign((d * polar(a, 1, 0)).sum(-1).mean())
    col = np.array(CREAM) * (.72 + .28 * q + .10 * w - .10 * np.clip(np.sin(q * 30), 0, 1))[..., None]
    m.grid("nacre", P, np.stack([a * 1.2, q], 2), col, N=d)
    m.grid("nacre", P * V3(.93, 1, .93) + V3(0, .02, 0), np.stack([a * 1.2, q], 2), np.array([.75, .90, .95]) * (.6 + .4 * q)[..., None], N=-d)
    tube(m, (P[:, -1] + P[:, -1] * V3(.93, 1, .93)) / 2 + V3(0, .01, 0), .055, "nacre", 1.0, (1.14, .98, .84), sides=8, caps=False)
    m.lathe("eau_elfe", [(1.12, .50), (.001, .51)], sides=30, tone=1.0)
    S = Shell(.36, 1.32, .60, 4.2, 6.5, wide=1.1)
    with m.at((0, .62, 0)):
        S.build(m, LOOKS[3], ribs=.05, sides=16, per=26)
    for i in range(7):
        g = np.linspace(0, 1, 11); y = 2.0 - .17 * i; r0 = .14 + .050 * i
        tube(m, polar(i * 2.4, r0 + .55 * g ** .8, y + .22 * np.sin(g * PI * .9) - (y - .5) * g ** 2.2), .010 + .008 * g, "verre_elfe", 1.0, (.55, .85, .95), sides=5)
    for i in range(5):
        with m.at(polar(i * 1.257 + .3, 1.38, -.05), yaw=-(i * 1.257 + .3) + PI / 2, pitch=.5):
            peigne(m, .34, [CORAL, MINT, HONEY, SLATE, PLUM][i], 7)


def forge_gnome(m):
    """La forge, sous deux valves de Saint-Jacques tenues par des perches ; même foyer et même enclume qu'ailleurs."""
    forge(m, shelter=False)
    for s in (-1, 1):
        for z in (-1.35, 1.35):
            q = np.linspace(0, 1, 9)
            tube(m, np.stack([s * (1.95 + .12 * np.sin(q * PI)), -.1 + (2.75 if z < 0 else 2.45) * q, z + 0 * q], 1), .075, "chene", .8, sides=7)
        m.beam((s * 1.95, 2.55, -1.5), (s * 1.95, 2.35, 1.5), .13, .13, tone=.75, segs=2)
    for s in (-1, 1):
        with m.at((s * .15, 3.35, -.1), yaw=s * PI / 2, pitch=PI / 2 + .30):
            peigne(m, 2.55, CORAL if s > 0 else HONEY, 13, .16, open_=1.05)
    m.beam((0, 3.30, -1.55), (0, 3.30, 1.5), .16, .16, tone=.7, segs=2)
    for z in (-1.35, 1.35):
        m.beam((-1.95, 2.45, z), (1.95, 2.45, z), .12, .12, tone=.75, segs=2); m.beam((0, 2.45, z), (0, 3.3, z), .11, .11, tone=.75, segs=1)
    cheminee(m, (-.35, 1.9, -.75), 2.2, (-.2, 0, -.2), .20)
    lucioles(m, (1.6, 1.95, 1.45), .15, 7); tube(m, [(1.6, 2.45, 1.4), (1.6, 2.15, 1.45)], .01, "fer_noir", 1, sides=4)


def borne_gnome(m):
    """Borne : trois galets peints d'une spirale, empilés, une petite coquille au sommet (2,2 m)."""
    y = 0
    for i, (r, h) in enumerate(((.46, .58), (.37, .50), (.28, .42))):
        with m.at((.04 * (-1) ** i, y + h / 2, 0), roll=.07 * (-1) ** i):
            a, q = np.meshgrid(np.linspace(0, 2 * PI, 25), np.linspace(-PI / 2, PI / 2, 13), indexing="ij")
            N = np.stack([np.cos(q) * np.cos(a), np.sin(q), np.cos(q) * np.sin(a)], 2)
            m.grid("moellon", N * V3(r, h * .56, r * .9), np.stack([a * r, q * h], 2), np.full(a.shape, .95 - .12 * i), N=N)
            k = np.linspace(0, 1, 50); R = h * .36 * k ** .8; X = np.cos(k * 15) * R; Y = np.sin(k * 15) * R
            Z = r * .9 * np.sqrt(np.clip(1 - (X / r) ** 2 - (Y / (h * .56)) ** 2, 0, 1)) + .006
            tube(m, np.stack([X, Y, Z], 1), .018, "nacre", 1, [SLATE, CORAL, HONEY][i], sides=5)
        y += h * .94
    S = Shell(.17, 1.6, .58, 2.6, 4.6)
    with m.at((0, y + .06, 0)):
        S.build(m, LOOKS[0], ribs=.05, sides=14, per=24)
    lucioles(m, (.55, 1.05, .1), .13, 6); tube(m, [(.15, 1.45, .05), (.45, 1.55, .08), (.55, 1.28, .1)], .018, "chene", .8, sides=5)


def banc_gnome(m):
    """Banc : une planche dans une valve couchée, dossier en éventail."""
    with m.at((0, .05, -.18), pitch=-.20):
        peigne(m, .95, SLATE, 11, .22, open_=1.25)
    for s in (-1, 1):
        m.log((s * .55, -.05, .1), (s * .55, .33, .1), .08, "chene", .7, 8)
    m.beam((-.82, .36, .12), (.82, .36, .12), .40, .07, "planche", tone=.95, segs=2)


def coquille_vide(m):
    """Ammonite sauvage à demi enterrée, mangée de mousse : abords du bourg et champs de bataille."""
    S = Shell(1.35, 1.9, .43, 0, 4.0, wide=.9)
    with Turn(m, (0, 1.05, 0)):
        S.build(m, None, ribs=.10)
    for i in range(4):
        a = i * 1.9 + .6
        with m.at(polar(a, 1.25, -.05), yaw=-a + PI / 2, pitch=.5 + .1 * i):
            peigne(m, .42, [CREAM, HONEY, CREAM, CORAL][i], 7, tone=.75)


def maison_volute_b(m):
    maison_volute(m, 1, 2.9)


def maison_volute_c(m):
    maison_volute(m, 2, 2.45)


FAR = ["maison_volute", "maison_volute_b", "maison_volute_c", "maison_toupie", "grand_nautile", "tour_vis", "porte_cornes", "muret_peigne", "borne_gnome", "lampe_bocal", "coquille_vide", "moulinet", "moulinet_geant"]
NAMES = [maison_volute, maison_volute_b, maison_volute_c, maison_toupie, grand_nautile, tour_vis, moulinet, moulinet_geant, mat_moulinet, lampe_bocal, porte_cornes, muret_peigne, etal_gnome, source_gnome, forge_gnome, borne_gnome, banc_gnome, coquille_vide]
if __name__ == "__main__":
    if len(sys.argv) < 2 or "robes" in sys.argv:
        robes()
    for i, f in enumerate(NAMES):
        if len(sys.argv) > 1 and f.__name__ not in sys.argv[1:]:
            continue
        for lite in ([False, True] if f.__name__ in FAR else [False]):
            LITE[0] = lite
            m = Model(811 + i)
            f(m)
            m.parts = {k: [Model.face_out(p) for p in v] for k, v in m.parts.items()}
            save(OUT + f.__name__ + ("_loin" if lite else "") + ".glb", m.surfaces())
        LITE[0] = False
