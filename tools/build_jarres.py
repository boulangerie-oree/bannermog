"""Bâtiments des hommes-taureaux (Gauche). Usage : ~/bl/bin/python tools/build_jarres.py [nom…]
On ne bâtit pas, on tourne : les maisons sont des jarres géantes, peintes et émaillées, avec des cornes pour anses. Au centre, le Grand Four, une tête de taureau.
Matière « frise » : uv.y choisit une des huit bandes de tools/build_frises.py."""
import sys
import numpy as np
from scipy.interpolate import PchipInterpolator
from fantasykit import *
from build_trees import save
from build_village import OUT, forge

PI = np.pi
NUE, TAUREAUX, DEDALE, VAGUES, SOLEILS, ECAILLES, CHEVRONS, NOIR = range(8)
TURQ, BLEU, ROUGE, CREME, ENCRE = (.10, .50, .50), (.05, .27, .36), (.46, .09, .06), (.86, .74, .54), (.07, .055, .06)
CORNE = (.66, .55, .42)
STEP = {TAUREAUX: .5, NUE: 1, NOIR: 1, DEDALE: .125, SOLEILS: .125}


def polar(a, r, y):
    a, r, y = np.broadcast_arrays(np.asarray(a, float), np.asarray(r, float), np.asarray(y, float))
    return np.stack([np.cos(a) * r, y, np.sin(a) * r], -1)


class Pot:
    """Un pot tourné : profil [(hauteur, rayon)…], bandes peintes [(y0, y1, frise)…], le reste en terre nue."""
    def __init__(self, prof, bands=(), wob=.012, seed=0, dirt=.55, tone=1.0):
        y, r = np.array(prof, float).T
        self.f, self.H, self.y0 = PchipInterpolator(y, r), y[-1], y[0]
        self.R = r.max(); self.bands, self.wob, self.ph, self.dirt, self.tone = sorted(bands), wob, seed * 1.7 + .4, dirt, tone

    def r(self, a, y):
        y = np.asarray(y, float)
        return self.f(np.clip(y, self.y0, self.H)) * (1 + self.wob * np.sin(a * 2 + self.ph + y * .5) + self.wob * .5 * np.sin(a * 3 - y * 1.1))

    def P(self, a, y, grow=0.0):
        return polar(a, self.r(a, y) + grow, y)

    def build(self, m, sides=None, lip=.10, hollow=True, lipmat="terre_cuite", liptint=(1, 1, 1)):
        sides = sides or int(np.clip(26 + self.R * 22, 20, 110))
        if LITE[0]:
            sides = max(10, sides // 4)
        a = LOOP(sides); cuts, y = [], self.y0
        for b0, b1, k in self.bands:
            if b0 > y + .01:
                cuts.append((y, b0, NUE))
            cuts.append((b0, b1, k)); y = b1
        if y < self.H - .01:
            cuts.append((y, self.H, NUE))
        for b0, b1, k in cuts:
            n = max(2, int((b1 - b0) / (.45 if LITE[0] else .16)) + 1)
            A, Y = np.meshgrid(a, np.linspace(b0, b1, n + 1), indexing="ij")
            P = self.P(A, Y); e = 1e-3
            N = unit(np.cross(self.P(A, Y + e) - self.P(A, Y - e), self.P(A + e, Y) - self.P(A - e, Y)))
            N = N * np.sign((N * polar(A, 1, 0)).sum(-1).mean())
            s = STEP.get(k, .0625); reps = max(s, round(2 * PI * float(self.f((b0 + b1) / 2)) / ((b1 - b0) * 8) / s) * s)
            if k in (NUE, NOIR):
                reps = max(1, round(2 * PI * self.R / 9))
            t = (Y - b0) / (b1 - b0)
            uv = np.stack([-A / (2 * PI) * reps, (k + .006 + .988 * (1 - t)) / 8], 2)
            c = self.tone * (1 - self.dirt * np.exp(-np.clip(Y - self.y0, 0, 99) / (.10 * self.H + .15)))[..., None] * np.array([1, .96, .92])
            streak = np.clip(np.sin(A * 7 + self.ph * 3) * np.sin(A * 17 + self.ph) - .35, 0, 1) * np.clip(Y / self.H, 0, 1) ** 2
            m.grid("frise", P, uv, c * (1 - .45 * streak[..., None]), N=N)
        R = self.r(a, self.H)
        if lip:
            tube(m, polar(a, R, self.H), lip, lipmat, 1.0, liptint, sides=9, caps=False)
        if hollow:
            m.lathe("noir", [(float(self.f(self.H)) - lip * .6, self.H), (float(self.f(self.H)) * .9, self.H - .5), (.01, self.H - .55)], sides=min(sides, 24), tone=.2)
        return self

    def at(self, a, y, out=0.0):
        return tuple(self.P(np.array(float(a)), np.array(float(y)), out)), PI / 2 - a


def arc(w, h, n=12):
    """Contour d'une porte ronde du haut, de gauche à droite."""
    t = np.linspace(PI, 0, n)
    return np.array([(-w, 0), (-w, (h - w) * .5)] + [(w * np.cos(x), h - w + w * np.sin(x)) for x in t] + [(w, (h - w) * .5), (w, 0)])


def pane(m, L, mat, z, tone=1.0, tint=(1, 1, 1)):
    c = L.mean(0); L = np.concatenate([L, L[:1]])
    tri = np.array([[V3(*c, z), V3(*p, z), V3(*q, z)] for p, q in zip(L[:-1], L[1:])]).reshape(-1, 3)
    m.tris(mat, tri, np.repeat(V3(0, 0, 1)[None], len(tri), 0), tri[:, :2] * .8, np.repeat(np.array(tint)[None] * tone, len(tri), 0))


def porte(m, p, a, w=.80, h=2.65, steps=True, tint=TURQ):
    """Porte : un col de terre cuite en saillie, une porte de planches ronde du haut, un anneau de bronze dans un mufle."""
    q, yaw = p.at(a, .9, 0)
    low = float(min(p.r(a, .05), p.r(a, h * .8)))
    with m.at((np.cos(a) * low, 0, np.sin(a) * low), yaw=yaw):
        L = arc(w, h); deep = max(.5, p.R - low + .25)
        pane(m, arc(w * .98, h * .99), "noir", deep - .30)
        A = np.concatenate([arc(w * 1.12, h * 1.045, 14)])
        for z0, z1, k, mat, t in ((-.3, deep, 1.12, "terre_cuite", (1, 1, 1)),):          # voussure
            for s, o in ((1.0, 0), (1.22, 1)):
                B = arc(w * s + .04, h * (1 + (s - 1) * .36) + .03, 14)
                G = np.stack([np.stack([B[:, 0], B[:, 1], np.full(len(B), z)], 1) for z in (z0, z1)], 1)
                n = np.stack([np.gradient(B[:, 1]), -np.gradient(B[:, 0]), B[:, 0] * 0], 1); n = unit(n) * (-1 if o else 1)
                m.grid(mat, G, np.stack([np.repeat(np.arange(len(B))[:, None] * .2, 2, 1), np.tile([0, deep], (len(B), 1))], 2), np.full(G.shape, .95) * np.array(t), N=np.repeat(n[:, None], 2, 1))
            B = arc(w * 1.11 + .04, h * 1.04 + .02, 16)
            tube(m, np.stack([B[:, 0], B[:, 1], np.full(len(B), z1)], 1), w * .13 + .02, mat, 1.0, t, sides=9)
        for i in range(0 if LITE[0] else 13):       # perles d'émail sur le col
            u = i / 12 * PI; c = V3(-np.cos(u) * (w * 1.11 + .04), h * 1.04 - w * 1.11 + np.sin(u) * (w * 1.11 + .04), deep + w * .12)
            m.blob("email", c, .055, 1, tint if i % 2 else CREME, lump=0, sides=8)
        n = 5
        for i in range(n):                           # planches
            x0, x1 = -w + 2 * w * i / n + .01, -w + 2 * w * (i + 1) / n - .01; xm = (x0 + x1) / 2
            top = h - w + np.sqrt(max(0, w * w - xm * xm)) - .05
            m.block((xm, top / 2, deep - .22), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), x1 - x0, top, .09, "planche", .62 + .08 * (i % 2))
        for k in (.20, .62):
            m.beam((-w * .95, h * k, deep - .15), (w * .95, h * k, deep - .15), .10, .05, "bronze", up=(0, 0, 1), tone=.7, segs=1, bend=0)
        t = LOOP(14); tube(m, np.stack([.12 * np.cos(t), h * .42 + .12 * np.sin(t), t * 0 + deep - .08], 1), .022, "or", .9, sides=6, caps=False)
        m.blob("bronze", (0, h * .42 + .13, deep - .12), .07, 1, lump=0, sides=8)
        for i in range(2 if steps else 0):
            m.lathe("terre_cuite", [(1.35 + .35 * i, -.1), (1.35 + .35 * i, .22 - .12 * i), (1.25 + .35 * i, .25 - .12 * i), (0, .25 - .12 * i)], (0, 0, deep - .15), 20, .72)


def oeil(m, p, a, y, r=.34, lit=True):
    """Fenêtre ronde : un anneau de terre, une lumière de miel, une croix de bois."""
    q, yaw = p.at(a, y, -.02)
    e = .05; slope = float((p.r(a, y + e) - p.r(a, y - e)) / (2 * e))
    with m.at(q, yaw=yaw, pitch=np.arctan(slope) * -1):
        t = LOOP(16)
        L = np.stack([r * np.cos(t[:-1]), r * np.sin(t[:-1])], 1)
        pane(m, L, "vitrail" if lit else "noir", .05, .9)
        tube(m, np.stack([r * 1.12 * np.cos(t), r * 1.12 * np.sin(t), t * 0 + .05], 1), .10, "terre_cuite", 1.05, sides=8, caps=False)
        if not LITE[0]:
            m.beam((0, -r, .09), (0, r, .09), .04, .04, "chene", up=(0, 0, 1), tone=.5, segs=1, bend=0)
            m.beam((-r, 0, .09), (r, 0, .09), .04, .04, "chene", up=(0, 0, 1), tone=.5, segs=1, bend=0)


def anses(m, p, a, y, L=2.6, r=.34, up=1.0, cap=True):
    """Deux cornes en guise d'anses, de part et d'autre (angles a et a + pi) ; un bout émaillé."""
    for s in (0, PI):
        b = a + s; o = polar(b, 1, 0); q = np.array(p.at(b, y, -.15)[0]); t = np.cross(V3(0, 1, 0), o) * .12 * L
        P = [q, q + o * L * .36 + V3(0, .02, 0), q + o * L * .62 + V3(0, L * .26 * up, 0) + t, q + o * L * .60 + V3(0, L * .66 * up, 0) + t, q + o * L * .40 + V3(0, L * .98 * up, 0)]
        horn(m, P, r, 1.15, tint=CORNE, rings=14)
        tube(m, [P[0] - o * .1, P[0] + o * .22], r * 1.28, "terre_cuite", 1.0, sides=12)
        tube(m, [P[0] + o * .20, P[0] + o * .30], r * 1.20, "email", 1.0, TURQ, sides=12)
        if cap and not LITE[0]:
            d = unit(P[2] - P[1]); tube(m, [P[2] - d * .11, P[2] + d * .11], r * .80, "or", .9, sides=10)


def chapeau(m, y, R, H, tint=TURQ, hole=True):
    """Couvercle de jarre émaillé, avec son bouton (ou un pot percé qui sert de cheminée)."""
    m.lathe("email", [(R * 1.10, y - .12), (R * 1.16, y), (R * 1.02, y + .12), (R * .55, y + H * .55), (R * .26, y + H * .8)], sides=14 if LITE[0] else 36, tint=tint)
    with m.at((0, y + H * .72, 0)):
        k = Pot([(0, R * .26), (.30, R * .34), (.62, R * .27), (.8, R * .33)], [(.12, .5, CHEVRONS)], dirt=0).build(m, 18, .05)


def petits(m, n=5, R=.9, h=.9, seed=0):
    """Une poignée de pots posés par terre."""
    for i in range(n):
        a = i * 2.4 + seed; d = R * np.sqrt((i + .3) / n); s = h * m.rng.uniform(.45, 1)
        with m.at(polar(a, d, -.03), roll=m.rng.uniform(-.05, .05)):
            k = [TAUREAUX, ECAILLES, CHEVRONS, VAGUES, NOIR, SOLEILS][(i + seed) % 6]
            Pot([(0, s * .24), (s * .35, s * .40), (s * .62, s * .36), (s * .85, s * .19), (s, s * .26)], [(s * .24, s * .62, k)], seed=i, dirt=.3).build(m, 22, .035 * s + .01)


def fil(m, p, a, y0, y1, seed=1):
    """Une fêlure recousue : agrafes de bronze de part et d'autre d'un trait noir."""
    g = np.random.default_rng(seed); n = 11
    t = np.linspace(0, 1, n); A = a + np.cumsum(g.uniform(-.06, .07, n)); Y = y0 + (y1 - y0) * t
    tube(m, p.P(A, Y, .005), .028, "noir", .2, sides=5)
    for i in range(1, n - 1):
        w = .20 / p.R; tube(m, [p.P(np.array(A[i] - w), np.array(Y[i]), .0), p.P(np.array(A[i] - w), np.array(Y[i]), .05), p.P(np.array(A[i] + w), np.array(Y[i] + .04), .05), p.P(np.array(A[i] + w), np.array(Y[i] + .04), .0)], .026, "bronze", 1.0, sides=6)


# --- maisons ---------------------------------------------------------------------
def maison_jarre(m):
    """La maison du peuple : une jarre ventrue, deux cornes pour anses, un couvercle émaillé pour toit."""
    p = Pot([(-.1, 2.05), (1.0, 2.62), (2.5, 3.02), (3.8, 2.72), (4.8, 1.85), (5.3, 1.48), (5.7, 1.55)], [(.55, 1.15, CHEVRONS), (2.75, 3.85, TAUREAUX), (4.0, 4.55, DEDALE)], seed=1).build(m, hollow=False)
    porte(m, p, PI / 2)
    for a, y in ((PI / 2 - .75, 2.25), (PI / 2 + .75, 2.25), (-.35, 2.2), (PI + .35, 2.2), (-PI / 2, 2.2)):
        oeil(m, p, a, y)
    anses(m, p, 0, 4.15, 2.9, .38)
    chapeau(m, 5.72, 1.55, 1.5)
    with m.at((2.3, 0, 2.5)):
        petits(m, 4, .55, .95)


def maison_jarre_b(m):
    """Haute amphore à col long, toute d'écailles ; deux étages."""
    p = Pot([(-.1, 1.75), (1.2, 2.30), (3.0, 2.60), (4.6, 2.35), (5.8, 1.45), (6.6, 1.05), (7.5, 1.10), (7.9, 1.38)], [(2.95, 4.35, ECAILLES), (4.45, 5.2, SOLEILS), (6.4, 7.3, NOIR), (.5, 1.0, VAGUES)], seed=2).build(m, lip=.13)
    porte(m, p, PI / 2, .74, 2.5, tint=ROUGE)
    for a, y in ((PI / 2 - .8, 2.2), (PI / 2 + .8, 2.2), (.0, 1.9), (PI, 1.9), (PI / 2, 5.45)):
        oeil(m, p, a, y, .28)
    for s in (0, PI):      # longues anses du col, en vraies cornes
        o = polar(s, 1, 0); y = V3(0, 1, 0)
        horn(m, [o * 2.0 + y * 5.0, o * 3.0 + y * 5.7, o * 3.2 + y * 7.0, o * 2.3 + y * 8.6, o * 2.5 + y * 9.5], .30, 1.15, tint=CORNE, rings=16)
        tube(m, [o * 1.85 + y * 4.9, o * 2.15 + y * 5.1], .40, "email", 1, TURQ, sides=12)
    fil(m, p, 2.5, 1.0, 2.9)


def maison_couchee(m):
    """Une jarre tombée, jamais relevée : on entre par le col ; calée par des pierres, recousue de bronze."""
    with m.at((0, 2.28, -3.4), pitch=PI / 2, roll=0):
        p = Pot([(0, 1.0), (.25, 1.35), (1.6, 2.25), (3.2, 2.52), (4.7, 2.10), (5.7, 1.50), (6.2, 1.42), (6.55, 1.72)], [(2.1, 3.3, TAUREAUX), (3.5, 4.3, CHEVRONS), (4.9, 5.5, VAGUES)], seed=3, dirt=.15).build(m, lip=.17, hollow=False, lipmat="email", liptint=TURQ)
        m.lathe("terre_cuite", [(.0, .0), (1.0, .0)], sides=20, tone=.8)
        fil(m, p, -1.9, 1.0, 4.6, 4)
        for a, y in ((-PI / 2 + .75, 2.0), (-PI / 2 - .75, 2.0), (-PI / 2 + 1.0, 3.9), (-PI / 2 - 1.0, 3.9)):
            oeil(m, p, a, y, .30)
    with m.at((0, .72, 2.55)):
        t = LOOP(24)[:-1]; r = 1.48
        pane(m, np.stack([r * np.cos(t), 1.56 + r * np.sin(t)], 1), "noir", .30)
        for i in range(8):
            x = -1.31 + .375 * i; q = np.sqrt(max(.01, r * r - x * x)) - .03
            m.block((x, 1.56, .36), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), .355, 2 * q, .09, "planche", .58 + .09 * (i % 2))
        for y in (.85, 2.25):
            m.beam((-1.25, y, .43), (1.25, y, .43), .13, .06, "bronze", up=(0, 0, 1), tone=.7, segs=1, bend=0)
        t = LOOP(16); tube(m, np.stack([.45 + .16 * np.cos(t), 1.5 + .16 * np.sin(t), t * 0 + .47], 1), .03, "or", .9, sides=6, caps=False)
    for i in range(3):
        m.block((0, .58 - .22 * i, 3.45 + .42 * i), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 2.2 + .2 * i, .26, .55, "terre_cuite", .75)
    for x, z, r in ((-1.9, -1.2, .8), (1.9, -1.6, .85), (-1.7, .6, .65), (1.75, .5, .7), (0, -3.5, .6)):
        m.boulder((x, .12, z), (r, r * .8, r * .9), .8)
    with m.at((.0, 4.55, -1.5)):     # cheminée : un pot piqué dans le flanc
        Pot([(0, .38), (.5, .52), (.95, .36), (1.2, .46)], [(.25, .75, DEDALE)], dirt=.1).build(m, 20, .06)
    anses_ = [(s * 2.1, 2.9, .9) for s in (-1, 1)]
    for s in (-1, 1):
        horn(m, [(s * 1.55, 2.9, 1.5), (s * 2.5, 3.1, 1.5), (s * 3.0, 4.0, 1.7), (s * 2.7, 5.2, 2.0)], .30, 1.15, tint=CORNE, rings=14)


def maison_pile(m):
    """Deux jarres l'une sur l'autre, une galerie de bois entre les deux, une échelle."""
    p = Pot([(-.1, 2.2), (1.4, 2.75), (2.7, 2.55), (3.5, 1.95), (3.8, 1.9)], [(1.75, 2.75, SOLEILS), (.45, 1.0, DEDALE)], seed=4).build(m, hollow=False)
    porte(m, p, PI / 2, .78, 2.45)
    for a in (PI / 2 - .8, PI / 2 + .8, 0, PI):
        oeil(m, p, a, 1.5, .28)
    m.lathe("planche", [(1.5, 3.62), (2.95, 3.66), (2.95, 3.80), (1.5, 3.80)], sides=12 if LITE[0] else 30, tone=.55)
    for i in range(8 if LITE[0] else 16):
        a = i * PI / 8; b = polar(a, 2.8, 3.8)
        m.beam(b, b + V3(0, .95, 0), .10, tone=.55, segs=1)
        m.beam(polar(a, 1.9, 2.95), polar(a, 2.75, 3.62), .13, tone=.5, segs=1)
    tube(m, polar(LOOP(32), 2.8, 4.72), .065, "chene", .6, sides=7, caps=False)
    with m.at((0, 3.8, 0)):
        q = Pot([(0, 1.35), (1.0, 1.92), (1.9, 1.75), (2.7, 1.05), (3.1, 1.15)], [(.75, 1.65, VAGUES), (1.85, 2.3, CHEVRONS)], seed=5, dirt=.2).build(m, hollow=False)
        porte(m, q, PI / 2, .52, 1.75, False, ROUGE)
        oeil(m, q, .2, 1.25, .25); oeil(m, q, PI - .2, 1.25, .25)
        anses(m, q, 0, 2.05, 2.1, .25)
        chapeau(m, 3.12, 1.1, 1.1, ROUGE)
    for s in (-1, 1):
        m.beam((2.6 + .0, -.05, 1.6 + .28 * s), (1.95, 4.5, 1.9 + .28 * s), .08, tone=.6)
    for i in range(0 if LITE[0] else 11):
        k = (i + .7) / 11.5; c = V3(2.6, -.05, 1.6) * (1 - k) + V3(1.95, 4.5, 1.9) * k
        m.log(c - V3(0, 0, .3), c + V3(0, 0, .3), .035, tone=.65)


def maison_bol(m):
    """Un grand bol retourné sur un muret de pierre : la maison basse, son pied en lanterneau."""
    m.stones((0, 0, 0), 2.95, .55, 22, -.05, .5, "moellon", .8)
    with m.at((0, .42, 0)):
        p = Pot([(0, 3.05), (.25, 3.10), (1.2, 2.80), (2.2, 2.05), (2.8, 1.15), (2.95, 1.0), (3.5, 1.12)], [(.30, 1.05, DEDALE), (1.2, 2.15, TAUREAUX)], seed=6).build(m, hollow=False, lip=.14)
    p2 = Pot([(0, 3.05), (.67, 3.10), (1.62, 2.80), (2.62, 2.05), (3.4, 1.0)], ())
    porte(m, p2, PI / 2, .80, 2.35)
    for a in (PI / 2 - .7, PI / 2 + .7, 0, PI, -PI / 2):
        oeil(m, p2, a, 1.45 if a in (0, PI) else 1.3, .27)
    m.lathe("vitrail", [(.98, 3.9), (.98, 4.45)], sides=20)
    for i in range(8):
        a = i * PI / 4; m.beam(polar(a, 1.02, 3.85), polar(a, 1.02, 4.5), .13, mat="terre_cuite", tone=1, segs=1)
    m.lathe("email", [(1.25, 4.42), (1.30, 4.52), (.9, 4.75), (.2, 5.1), (.0, 5.12)], sides=28, tint=TURQ)
    for s in (-1, 1):
        horn(m, [(s * .75, 4.75, 0), (s * 1.5, 4.95, 0), (s * 1.95, 5.6, .1), (s * 1.7, 6.5, .3)], .20, 1.15, tint=CORNE, rings=12)
    with m.at((-2.9, 0, 2.3)):
        petits(m, 5, .6, .8, 2)


def grand_four(m):
    """Le Grand Four : une tête de taureau de dix mètres, la gueule ouverte sur la braise ; derrière, la chambre de cuisson."""
    with m.at((0, 0, -4.2)):
        p = Pot([(-.2, 4.3), (1.5, 4.95), (4.0, 5.1), (6.4, 4.1), (8.0, 2.4), (9.0, 1.5), (10.6, 1.35), (11.2, 1.75)], [(.6, 1.5, CHEVRONS), (2.3, 4.1, TAUREAUX), (4.3, 5.5, SOLEILS), (5.7, 6.7, DEDALE), (9.2, 10.4, VAGUES)], seed=7).build(m, lip=.22)
        m.lathe("fonte", [(1.2, 10.95), (0, 11.0)], sides=20)
        for a in (-PI / 2 - .9, -PI / 2, -PI / 2 + .9, -.15, PI + .15):
            oeil(m, p, a, 3.2 if a == -PI / 2 else 1.95, .42)
    def f(P):
        d = ball(P, (0, 6.0, -.6), (3.05, 2.9, 3.0))
        d = join(d, capsule(P, (0, 5.8, .8), (0, 3.9, 3.7), 2.25, 1.72), .9)                 # chanfrein
        d = join(d, ball(P, (0, 3.55, 4.5), (1.98, 1.25, 1.35)), .5)                       # mufle
        d = join(d, capsule(P, (1.9, 4.0, .5), (1.35, 3.1, 3.6), 1.05, .75), .5)            # joue
        d = join(d, capsule(P, (1.6, .75, -1.5), (.95, .62, 4.1), .95, .72), .35)           # mâchoire du bas
        d = join(d, capsule(P, (2.2, 1.0, -1.4), (2.3, 4.6, -.9), 1.05, 1.2), .5)           # montant
        d = join(d, capsule(P, (1.95, .9, .9), (2.0, 3.6, 1.3), .62, .7), .4)                # coin de la gueule
        d = join(d, capsule(P, (0, .35, -1.0), (0, .42, 4.4), 1.0, .82), .4)
        d = join(d, capsule(P, (.85, 7.25, 2.25), (2.75, 6.75, 1.0), .62, .5), .22)         # arcade
        d = join(d, capsule(P, (0, 8.3, .2), (0, 6.6, 2.7), .5, .34), .5)                   # front
        d = join(d, capsule(P, (2.4, 7.9, -.9), (3.1, 8.05, -.9), 1.0, .95), .35)           # bosse de corne
        d = join(d, capsule(P, (2.7, 6.5, -1.1), (4.6, 6.0, -.9), .62, .30), .25)           # oreille
        d = carve(d, ball(P, (4.1, 6.3, -.35), (1.0, .22, .55)), .12)
        d = carve(d, ball(P, (2.02, 5.95, 1.95), (.62, .55, .8)), .14)                    # œil
        d = carve(d, ball(P, (.92, 3.75, 5.75), (.46, .36, .75)), .14)                    # naseau
        d = carve(d, ball(P, (0, 1.85, 3.0), (1.42, .98, 5.2)), .12)                      # gueule
        q = np.hypot(P[..., 0], P[..., 1] - 7.0)                                           # boucles gravées du front
        groove = .05 * np.exp(-(((q % .46) - .23) / .07) ** 2) * (q > 1.0) * smooth(P[..., 1], 6.7, 7.3) * (P[..., 2] > 0)
        return d + groove
    sculpt(m, f, (-5.4, -.3, -4.0), (5.4, 9.6, 6.6), .11, "terre_cuite", 1.0, (1, 1, 1), dirt=.6)
    for i in range(14):                               # bûches et braises dans la gueule
        x = m.rng.uniform(-.8, .8); z = m.rng.uniform(.6, 3.4); m.log((x - .5, 1.42, z), (x + .5, 1.5, z + m.rng.uniform(-.6, .6)), .12, "bois_noir", .35)
        m.blob("braise", (m.rng.uniform(-.9, .9), 1.42, m.rng.uniform(.4, 3.5)), .16, .8, sides=7)
    pane(m, np.array([(-1.5, .15), (-1.5, 2.8), (1.5, 2.8), (1.5, .15)]), "braise", .9, .8)
    m.grid("fonte", np.array([[(-1.0, 1.30, 3.6), (-1.0, 1.42, .1)], [(1.0, 1.30, 3.6), (1.0, 1.42, .1)]]), np.array([[(0, 0), (0, 3)], [(2, 0), (2, 3)]]), np.ones((2, 2, 3)))
    for s in (-1, 1):
        m.blob("braise", (s * 1.92, 5.93, 1.72), .50, 1, lump=0, sides=16)
        horn(m, [(s * 3.0, 8.1, -.9), (s * 5.2, 8.4, -1.0), (s * 7.2, 9.6, -.4), (s * 7.9, 11.8, .5), (s * 7.0, 14.0, 1.1)], .92, 1.15, tint=CORNE, rings=20, sides=18)
        for x, r, mat, t in ((3.75, 1.06, "email", TURQ), (4.15, 1.0, "or", (1, 1, 1))):
            tube(m, [(s * (x - .14), 8.16, -.93), (s * (x + .14), 8.2, -.94)], r, mat, 1.0, t, sides=18)
        for i in range(5):                            # dents
            m.block((s * (.16 + .30 * i - .02 * i * i), 2.62 - .03 * i, 5.15 - .11 * i * i), V3(1, 0, -.15 * i * s), V3(0, 1, 0), V3(.15 * i * s, 0, 1), .27, .38, .22, "os", 1.15)
        with m.at((s * 2.9, 0, 5.0)):
            petits(m, 6, .9, 1.15, 1 if s > 0 else 3)
    t = LOOP(28); tube(m, np.stack([.72 * np.cos(t), 3.12 + .72 * np.sin(t), 5.95 + .12 * np.sin(t)], 1), .15, "or", 1.0, sides=10, caps=False)     # anneau
    with m.at((0, 7.05, 2.95), pitch=-.62):                   # soleil du front
        m.lathe("email", [(.01, .0), (.01, .0)], sides=6)
        L = LOOP(28)[:-1]
        pane(m, np.stack([.82 * np.cos(L), .82 * np.sin(L)], 1), "or", .22); pane(m, np.stack([.50 * np.cos(L), .50 * np.sin(L)], 1), "email", .25, 1, TURQ)
        tube(m, np.stack([.82 * np.cos(LOOP(28)), .82 * np.sin(LOOP(28)), LOOP(28) * 0 + .18], 1), .09, "or", .9, sides=7, caps=False)


def tour_pots(m):
    """La tour de guet : cinq pots en équilibre, un brasero entre deux cornes tout en haut."""
    y = -.1; g = [(1.65, 2.6, DEDALE, 0), (1.45, 2.2, SOLEILS, .10), (1.25, 2.0, ECAILLES, -.12), (1.05, 1.7, TAUREAUX, .12), (.95, 1.3, CHEVRONS, -.05)]
    for i, (R, H, k, x) in enumerate(g):
        with m.at((x, y, x * .6), roll=x * .25, yaw=i * 1.1):
            p = Pot([(0, R * .72), (H * .4, R), (H * .75, R * .88), (H * .93, R * .62), (H, R * .68)], [(H * .28, H * .72, k)], seed=i, dirt=.5 if i == 0 else .15).build(m, lip=.09, hollow=i == 4)
        y += H * .97
    p = Pot([(0, 1.25), (1.0, 1.66), (2.4, 1.4)], ()); porte(m, p, PI / 2, .58, 1.9)
    for i in range(0 if LITE[0] else 30):     # échelons de bronze en spirale
        a = .6 + i * .36; h = 1.0 + i * .27; k = np.interp(h, [0, 2.5, 4.7, 6.6, 8.3], [1.6, 1.3, 1.15, 1.0, .9])
        tube(m, [polar(a - .1, k, h), polar(a - .1, k + .24, h), polar(a + .1, k + .24, h), polar(a + .1, k, h)], .028, "bronze", .9, sides=6)
    m.lathe("email", [(.55, y - .05), (1.15, y + .35), (1.22, y + .55), (1.10, y + .52), (.9, y + .40)], sides=24, tint=TURQ)
    m.lathe("fonte", [(1.05, y + .46), (0, y + .58)], sides=18)
    for s in (-1, 1):
        horn(m, [(s * .9, y + .2, 0), (s * 1.8, y + .45, 0), (s * 2.3, y + 1.3, .1), (s * 2.0, y + 2.5, .3)], .24, 1.15, tint=CORNE, rings=14)


def porte_taureau(m):
    """L'entrée du bourg : deux piles de pots, une paire de cornes géantes en arche, des clochettes de terre."""
    for s in (-1, 1):
        with m.at((s * 3.3, -.1, 0), yaw=s):
            Pot([(0, .95), (1.1, 1.3), (1.9, 1.1), (2.3, .78), (2.5, .85)], [(.6, 1.6, TAUREAUX)], seed=s + 2).build(m, hollow=False)
        with m.at((s * 3.3, 2.38, 0), yaw=s * 2):
            Pot([(0, .66), (.75, .95), (1.3, .78), (1.6, .62), (1.75, .7)], [(.35, 1.05, VAGUES)], seed=s + 4, dirt=.1).build(m, hollow=False)
        horn(m, [(s * 3.3, 4.0, 0), (s * 3.9, 5.6, 0), (s * 3.4, 7.3, 0), (s * 1.9, 8.3, 0), (s * .35, 8.5, .1)], .52, 1.15, tint=CORNE, rings=24, sides=16)
        tube(m, [(s * 3.3, 3.95, 0), (s * 3.42, 4.35, 0)], .68, "email", 1, TURQ, sides=16); tube(m, [(s * 3.42, 4.36, 0), (s * 3.48, 4.55, 0)], .62, "or", .9, sides=16)
        with m.at((s * 4.4, 0, .9)):
            petits(m, 4, .5, .8, 3 - s)
    for i in range(7):        # clochettes
        x = -2.4 + .8 * i; y = np.interp(abs(x), [0, 1.9, 2.5, 3.4], [8.1, 7.9, 7.55, 7.0]); L = .5 + .35 * (i % 3) + .5 * (i % 2)
        tube(m, [(x, y, 0), (x, y - L, 0)], .018, "chene", .5, sides=5)
        m.lathe("email", [(.24, y - L - .42), (.22, y - L - .36), (.15, y - L - .12), (.07, y - L - .02), (0, y - L)], (x, 0, 0), 14, 1.0, tint=[TURQ, ROUGE, CREME][i % 3])
        m.blob("bronze", (x, y - L - .44, 0), .05, 1, lump=0, sides=7)
    m.lathe("or", [(0, 8.1), (.3, 8.2), (.42, 8.5), (.3, 8.8), (0, 8.9)], sides=18)


def lampe_percee(m):
    """Réverbère : un pot percé de trous, pendu à une corne ; la lumière sort par les trous."""
    tube(m, [(0, -.1, 0), (.03, 1.2, 0), (0, 2.3, 0)], [.10, .075, .07], "chene", .55, sides=8)
    with m.at((0, -.05, 0)):
        Pot([(0, .22), (.22, .33), (.42, .22), (.5, .25)], [(.1, .36, CHEVRONS)]).build(m, 18, .03)
    horn(m, [(0, 2.2, 0), (.05, 2.75, 0), (.38, 3.05, 0), (.80, 2.88, 0)], .09, 1.1, tint=CORNE, rings=12)
    tube(m, [(0, 2.18, 0), (0, 2.34, 0)], .115, "email", 1, TURQ, sides=10)
    tube(m, [(.72, 2.92, 0), (.72, 2.66, 0)], .012, "bronze", .8, sides=5)
    with m.at((.72, 1.98, 0)):
        p = Pot([(0, .12), (.25, .26), (.48, .20), (.62, .09), (.68, .11)], ()).build(m, 20, .02, hollow=False)
        for j, y in enumerate((.12, .24, .36, .48)):
            for i in range(9):
                a = (i + .5 * (j % 2)) * 2 * PI / 9; q, yaw = p.at(a, y, .004)
                with m.at(q, yaw=yaw):
                    t = LOOP(7)[:-1]; r = .036 if y < .45 else .024
                    pane(m, np.stack([r * np.cos(t), r * np.sin(t)], 1), "braise", .004)


def muret_tessons(m):
    """Clôture de 2,2 m : terre battue, tessons peints piqués dans le faîte, un pot au bout."""
    n = 15; x = np.linspace(-1.1, 1.1, n); h = .72 + .05 * np.sin(x * 4)
    S = np.array([(-.24, 0), (-.21, .5), (-.13, .92), (0, 1.0), (.13, .92), (.21, .5), (.24, 0)])
    P = np.stack([np.stack([x, y * h - .04, z * (1 + .15 * np.sin(x * 5 + y * 3))], 1) for z, y in S], 1)
    N = unit(np.broadcast_to(np.array([[0, y * .5 + (abs(z) < .15), z * 5] for z, y in S]), P.shape))
    m.grid("terre_cuite", P, np.stack([P[..., 0], np.broadcast_to(np.linspace(0, 1.9, 7), P.shape[:2])], 2), (.55 + .35 * np.clip(P[..., 1:2], 0, 1)) * np.ones(3), N=N)
    for i in range(11):
        c = V3(-1.0 + .2 * i, .76 + .05 * np.sin((-1 + .2 * i) * 4), 0); a = m.rng.uniform(-.6, .6); s = m.rng.uniform(.10, .19)
        with m.at(c, yaw=a, roll=m.rng.uniform(-.5, .5)):
            pane(m, np.array([(-s, -.1), (-s * .8, s), (s * .1, s * 1.5), (s, s * .6), (s * .8, -.1)]), "email", .012, 1, [TURQ, CREME, ROUGE, BLEU, ENCRE][i % 5])
            with m.at((0, 0, 0), yaw=PI):
                pane(m, np.array([(-s, -.1), (-s * .8, s * .6), (-s * .1, s * 1.5), (s * .8, s), (s * .8, -.1)]), "terre_cuite", .012)
    with m.at((1.1, -.03, 0)):
        Pot([(0, .22), (.5, .33), (.95, .24), (1.08, .28)], [(.35, .8, [ECAILLES, CHEVRONS][0])]).build(m, 20, .04)


def etal_jarre(m):
    """Étal : une planche sur deux jarres, une toile rayée tendue entre quatre cornes, des pots, des fruits, du grain."""
    for s in (-1, 1):
        with m.at((s * .95, -.03, 0)):
            Pot([(0, .25), (.35, .40), (.70, .30), (.84, .34)], [(.18, .62, VAGUES)], seed=s + 1).build(m, 22, .035)
        for z in (-.85, .95):
            horn(m, [(s * 1.4, -.1, z), (s * 1.62, .9, z), (s * 1.5, 1.9, z), (s * 1.28, 2.5 - .25 * (z > 0), z)], .085, 1.1, tint=CORNE, rings=16)
    for i in range(3):
        m.beam((-1.4, .86, -.28 + .28 * i), (1.4, .86, -.28 + .28 * i), .27, .06, "planche", tone=.75, segs=2)
    a, q = np.meshgrid(np.linspace(-1, 1, 25), np.linspace(0, 1, 9), indexing="ij")
    P = np.stack([a * 1.42, 2.48 - .30 * q - .20 * (1 - a ** 2) * np.sin(q * PI) - .1 * (1 - a * a), -.95 + 2.0 * q], 2)
    N = unit(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1))); N = N * np.sign(N[..., 1:2])
    t = np.where((np.arange(25) // 3 % 2)[:, None, None] > 0, np.array([.06, .26, .26]), np.array([.50, .42, .30]))
    m.grid("toile", P, np.stack([a, q], 2), np.broadcast_to(t, P.shape), N=N)
    for i in range(5):
        s = .30 + .07 * (i % 3)
        with m.at((-1.1 + .42 * i, .89, -.22)):
            Pot([(0, s * .25), (s * .4, s * .45), (s * .8, s * .2), (s, s * .28)], [(s * .2, s * .65, [TAUREAUX, ECAILLES, NOIR, SOLEILS, CHEVRONS][i])], dirt=0, seed=i).build(m, 16, .014)
    for j in range(3):
        x = -.85 + .8 * j; m.lathe("email", [(.10, .89), (.24, .97), (.26, 1.0), (.22, .98)], (x, 0, .2), 18, 1, tint=[CREME, TURQ, ROUGE][j])
        for i in range(7):
            m.blob("torchis", (x + .11 * np.cos(i * 2.4) * (i > 0), 1.01 + .03 * (i == 0), .2 + .11 * np.sin(i * 2.4) * (i > 0)), .055, 1, [(.75, .16, .08), (.85, .60, .15), (.30, .12, .30)][j], sides=8)
    with m.at((1.75, 0, .35)):
        petits(m, 3, .3, .6, 2)


def bassin_jarre(m):
    """Fontaine : un plat géant, trois jarres penchées qui y versent leur eau."""
    m.lathe("terre_cuite", [(1.5, -.1), (1.1, .18), (.9, .3)], sides=28, tone=.8)
    p = Pot([(.2, .9), (.45, 1.5), (.72, 1.85)], [(.28, .66, SOLEILS)], dirt=.2).build(m, 56, .07, hollow=False, lipmat="email", liptint=TURQ)
    m.lathe("email", [(1.84, .72), (1.45, .48), (0, .42)], sides=40, tint=BLEU)
    a, q = np.meshgrid(LOOP(40), np.linspace(0, 1, 5), indexing="ij")
    m.grid("eau_claire", polar(a, 1.74 * q, .63 + 0 * a), np.stack([np.cos(a) * q, np.sin(a) * q], 2), np.ones(a.shape + (3,)), N=np.broadcast_to(V3(0, 1, 0), a.shape + (3,)))
    with m.at((0, .42, 0)):
        Pot([(0, .42), (.6, .55), (1.0, .40), (1.25, .30)], [(.3, .85, DEDALE)], dirt=.2).build(m, 26, .06, hollow=False)
        for i in range(3):
            b = i * 2 * PI / 3 + .5; o = polar(b, 1, 0)
            with m.at(tuple(o * .12 + V3(0, 1.22, 0)), yaw=PI / 2 - b, pitch=1.08):
                Pot([(0, .16), (.3, .30), (.6, .22), (.76, .14), (.86, .19)], [(.16, .5, [VAGUES, ECAILLES, CHEVRONS][i])], dirt=0).build(m, 20, .028)
            t = np.linspace(0, 1, 9)[:, None]; s = o * .88 + V3(0, 1.58, 0)
            tube(m, s + o * .34 * t - V3(0, 1, 0) * (1.34 * t ** 2), .055 - .02 * t[:, 0], "eau_claire", 1, sides=7)
    horn(m, [(-.2, 1.9, 0), (-.5, 2.2, 0), (-.55, 2.65, 0)], .07, 1.1, tint=CORNE); horn(m, [(.2, 1.9, 0), (.5, 2.2, 0), (.55, 2.65, 0)], .07, 1.1, tint=CORNE)
    m.blob("terre_cuite", (0, 1.85, 0), .25, 1, lump=0, sides=14)


def forge_jarre(m):
    """La forge, sous un plat géant posé sur quatre piles de pots."""
    forge(m, shelter=False)
    for s in (-1, 1):
        for z in (-1.5, 1.5):
            for i in range(3):
                with m.at((s * 2.05, -.05 + .92 * i, z), yaw=i + s):
                    Pot([(0, .22), (.4, .36), (.75, .28), (.92, .22)], [(.2, .68, [CHEVRONS, TAUREAUX, ECAILLES][(i + (s > 0)) % 3])], seed=i, dirt=.4 * (i == 0)).build(m, 20, .035, hollow=False)
    with m.at((0, 2.70, 0)):
        p = Pot([(0, 3.0), (.18, 2.98), (.8, 2.3), (1.35, 1.2), (1.55, .75), (1.95, .85)], [(.16, .62, VAGUES), (.68, 1.2, DEDALE)], dirt=0).build(m, 66, .10, lipmat="email", liptint=TURQ)
        m.lathe("noir", [(2.95, .02), (1.2, 1.25), (0, 1.3)], sides=24, tone=.2); tube(m, polar(LOOP(40), 3.0, 0), .11, "email", 1, TURQ, sides=8, caps=False)
        for s in (-1, 1):
            horn(m, [(s * 2.2, .75, 0), (s * 3.1, 1.0, 0), (s * 3.55, 1.8, .1), (s * 3.2, 2.9, .3)], .24, 1.15, tint=CORNE, rings=14)


def borne_corne(m):
    """Borne : une jarre pleine de terre, deux cornes plantées dedans, un disque d'émail (2,3 m)."""
    with m.at((0, -.08, 0)):
        Pot([(0, .38), (.5, .58), (.9, .48), (1.1, .36), (1.2, .42)], [(.28, .85, SOLEILS)]).build(m, 28, .06)
    m.blob("boue", (0, 1.06, 0), .34, .8, squash=.4, sides=10)
    for s in (-1, 1):
        horn(m, [(s * .12, 1.0, 0), (s * .45, 1.35, 0), (s * .62, 1.85, .05), (s * .42, 2.4, .12)], .12, 1.15, tint=CORNE, rings=12)
    L = LOOP(20); t = L[:-1]
    for z, k in ((.05, 1), (-.05, -1)):
        with m.at((0, 1.72, 0), yaw=0 if k > 0 else PI):
            pane(m, np.stack([.26 * np.cos(t), .26 * np.sin(t)], 1), "email", .05, 1, TURQ); pane(m, np.stack([.11 * np.cos(t), .11 * np.sin(t)], 1), "email", .056, 1, CREME)
    tube(m, np.stack([.27 * np.cos(L), 1.72 + .27 * np.sin(L), 0 * L], 1), .055, "or", .9, sides=8, caps=False)
    tube(m, [(0, 1.05, 0), (0, 1.5, 0)], .035, "bronze", .8, sides=6)


def banniere_taureau(m):
    """Bannière : une hampe, une traverse en cornes, un drap rouge, la tête de taureau au soleil."""
    tube(m, [(0, -.1, 0), (0, 3.2, 0)], [.045, .035], "chene", .5, sides=8)
    for s in (-1, 1):
        horn(m, [(0, 3.12, 0), (s * .4, 3.10, 0), (s * .72, 3.28, 0), (s * .78, 3.72, .05)], .075, 1.15, tint=CORNE, rings=14)
    m.blob("or", (0, 3.15, 0), .11, 1, lump=0, sides=12)
    a, q = np.meshgrid(np.linspace(-1, 1, 29), np.linspace(0, 1, 15), indexing="ij")
    L = 1.75 - .28 * np.abs(a)
    P = np.stack([a * .54, 3.02 - L * q, .07 + .05 * np.sin(a * 6 + q * 3) * q], 2)
    N = unit(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1))); N = N * np.sign(N[..., 2:])
    c = np.where((q[..., None] > .86) | (np.abs(a)[..., None] > .88), np.array([.05, .25, .25]), np.array([.30, .05, .035]))
    m.grid("toile", P, np.stack([a * .54, q * 1.7], 2), c, N=N)
    f = lambda x, y: (x, y, .145)
    for s in (-1, 1):
        t = np.linspace(0, 1, 9); tube(m, np.stack([s * (.06 + .26 * np.sin(t * 1.7)), 2.36 + .40 * t ** 1.6, 0 * t + .14], 1), .035 * (1.05 - t), "or", 1, sides=6)
    pane(m, np.array([(-.15, 2.42), (.15, 2.42), (.13, 2.15), (.07, 1.92), (-.07, 1.92), (-.13, 2.15)]), "or", .145)
    m.blob("or", (0, 2.72, .13), .075, 1, lump=0, sides=10)
    with m.at((0, -.05, 0)):
        Pot([(0, .2), (.25, .3), (.5, .2), (.56, .24)], [(.1, .42, ECAILLES)]).build(m, 18, .03)


def banc_jarre(m):
    for s in (-1, 1):
        with m.at((s * .75, -.03, 0)):
            Pot([(0, .18), (.2, .27), (.38, .20), (.44, .23)], [(.09, .34, CHEVRONS)], seed=s + 1).build(m, 18, .03)
    for z in (-.13, .13):
        m.beam((-1.15, .48, z), (1.15, .48, z), .25, .08, "planche", tone=.7, segs=3)


def tour_potier(m):
    """Le tour : une roue de pierre, un pot pas fini dessus, encore luisant, un seau de terre."""
    m.lathe("chene", [(.5, -.05), (.5, .10), (.14, .14), (.12, .62)], sides=16, tone=.6)
    m.lathe("dalles", [(.0, .60), (.62, .60), (.64, .66), (.62, .72), (.0, .72)], sides=26, tone=.8)
    with m.at((0, .72, 0)):
        p = Pot([(0, .2), (.2, .34), (.42, .30), (.55, .24), (.62, .29)], ()); m.lathe("email", [(float(p.f(y)), y) for y in np.linspace(0, .62, 12)], sides=26, tint=(.40, .22, .14), tone=1.0)
        m.lathe("noir", [(.27, .61), (.2, .3), (0, .25)], sides=14)
    m.beam((-.5, .42, -.85), (.5, .42, -.85), .32, .07, "planche", tone=.65, segs=1)
    for s in (-1, 1):
        m.beam((s * .42, -.05, -.85), (s * .42, .40, -.85), .09, tone=.55, segs=1)
    with m.at((.9, 0, .1)):
        m.lathe("terre_cuite", [(.16, 0), (.25, .28), (.24, .30), (.0, .26)], sides=14, tone=.7); m.blob("email", (0, .28, 0), .16, 1, (.40, .22, .14), sides=9)
    with m.at((-.95, 0, .25)):
        petits(m, 3, .28, .5)


def sechoir_jarres(m):
    """Râtelier de pots qui sèchent : trois planches sur des montants."""
    for x in (-1.2, 1.2):
        for z in (-.25, .25):
            m.beam((x, -.1, z), (x, 2.0, z), .10, tone=.55)
    for j in range(3):
        y = .35 + .68 * j
        for z in (-.15, .15):
            m.beam((-1.4, y, z), (1.4, y, z), .28, .05, "planche", tone=.68, segs=2)
        for i in range(5):
            s = .34 + .12 * ((i * 2 + j) % 3)
            with m.at((-1.0 + .5 * i, y + .03, 0)):
                Pot([(0, s * .26), (s * .4, s * .44), (s * .8, s * .24), (s, s * .3)], [(s * .2, s * .68, [NUE, TAUREAUX, CHEVRONS, NUE, VAGUES, ECAILLES, SOLEILS][(i + j * 2) % 7])], dirt=0, seed=i + j).build(m, 16, .016)
    horn(m, [(-1.2, 1.95, 0), (-1.5, 2.15, 0), (-1.5, 2.6, 0)], .07, 1.1, tint=CORNE); horn(m, [(1.2, 1.95, 0), (1.5, 2.15, 0), (1.5, 2.6, 0)], .07, 1.1, tint=CORNE)


def pile_pots(m):
    petits(m, 9, 1.0, 1.25, 1)
    for i in range(7):       # tessons
        a = i * 1.1; s = m.rng.uniform(.08, .16)
        with m.at(polar(a, m.rng.uniform(.9, 1.4), .02), yaw=a, pitch=-PI / 2 + m.rng.uniform(-.2, .2)):
            pane(m, np.array([(-s, -s), (-s * .8, s), (s * .1, s * 1.3), (s, s * .6), (s * .8, -s)]), "email", .01, 1, [TURQ, CREME, ROUGE][i % 3])


FAR = ["maison_jarre", "maison_jarre_b", "maison_couchee", "maison_pile", "maison_bol", "grand_four", "tour_pots", "porte_taureau", "lampe_percee", "muret_tessons", "borne_corne", "pile_pots"]
NAMES = [maison_jarre, maison_jarre_b, maison_couchee, maison_pile, maison_bol, grand_four, tour_pots, porte_taureau, lampe_percee, muret_tessons, etal_jarre, bassin_jarre, forge_jarre, borne_corne, banniere_taureau, banc_jarre, tour_potier, sechoir_jarres, pile_pots]
if __name__ == "__main__":
    for i, f in enumerate(NAMES):
        if len(sys.argv) > 1 and f.__name__ not in sys.argv[1:]:
            continue
        for lite in ([False, True] if f.__name__ in FAR else [False]):
            LITE[0] = lite
            m = Model(1011 + i)
            f(m)
            m.parts = {k: [Model.face_out(p) for p in v] for k, v in m.parts.items()}
            save(OUT + f.__name__ + ("_loin" if lite else "") + ".glb", m.surfaces())
        LITE[0] = False
