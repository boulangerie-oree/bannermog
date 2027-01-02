"""Mobilier du campement orc : foyer, séchoir, étal, forge. Huttes, salle et porte : build_peoples.py. Usage : ~/bl/bin/python tools/build_camp.py [nom…]
Face avant vers +z, comme les maisons de build_village.py."""
import sys
import numpy as np
from villagekit import Model, V3, unit
from build_trees import save
from build_village import OUT, forge, tonneau, sac

HIDES = [(.95, 1.02, .86), (.66, .70, .60), (1.15, 1.30, 1.10), (.52, .55, .50), (.84, .98, .90)]
BONE = (1.25, 1.12, .88)
RED = (.40, .10, .07)


class Camp(Model):
    """Bois gris et fumé : plus sombre que celui des maisons."""
    def log(self, a, b, r, mat="chene", tone=.6, sides=8, tint=(1, 1, 1), **k):
        if mat == "chene" and tuple(tint) == (1, 1, 1):
            tone, tint = tone * .80, (.96, .95, .97)
        super().log(a, b, r, mat, tone, sides, tint, **k)


def back(P):
    """Envers d'une nappe, un centimètre derrière l'endroit."""
    n = unit(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1)))
    return (P - n * .012)[::-1]


def tusk(m, a, b, r, bow=V3(0, 1, 0), amount=.25, n=7):
    """Défense courbe, de la racine `a` à la pointe `b`."""
    a, b = np.array(a, float), np.array(b, float)
    t = np.linspace(0, 1, n + 1)
    P = a + (b - a) * t[:, None] + np.array(bow, float) * (np.linalg.norm(b - a) * amount * np.sin(t * np.pi * .9))[:, None]
    tube(m, P, r * (1 - .92 * t ** 1.3), "chene", (.80 + .35 * t)[:, None] * np.array(BONE), 11)


def tube(m, P, r, mat, c, sides=10):
    """Boudin lisse le long des points P, rayon et couleur par point."""
    P, r = np.array(P, float), np.broadcast_to(np.asarray(r, float), (len(P),))
    d = unit(np.gradient(P, axis=0))
    u = unit(np.cross(d, V3(.31, .17, .93)))
    w = np.cross(d, u)
    th = np.linspace(0, 2 * np.pi, sides + 1)
    N = u[:, None] * np.cos(th)[None, :, None] + w[:, None] * np.sin(th)[None, :, None]
    Q = P[:, None] + N * r[:, None, None]
    run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    uv = np.stack([np.repeat(run[:, None], sides + 1, 1), np.repeat(th[None] * r.max(), len(P), 0)], 2)
    m.grid(mat, Q, uv, np.repeat(np.broadcast_to(np.asarray(c, float), (len(P), 3))[:, None], sides + 1, 1), N=N, flip=False)


def rock(m, c, r, tone, sub=2, facets=9, moss=.4):
    m.boulder(np.array(c, float), np.array([r, r * .8, r]) * 1.0, tone, sub, facets, moss)


def hide(m, P, uv, seed=0, tint=None):
    """Nappe de peaux cousues : chaque pièce a sa teinte, les coutures sont sombres."""
    u, v = uv[..., 0], uv[..., 1]
    wob = .16 * np.sin(v * 3.1 + seed) + .10 * np.sin(u * 4.3 + seed * 2)
    iu, iv = (u + wob) / 1.15 + .5 * np.floor((v + wob) / .95), (v + wob) / .95
    k = (np.floor(iu) * 3 + np.floor(iv) * 5 + seed).astype(int) % len(HIDES)
    c = np.array(HIDES)[k] if tint is None else np.broadcast_to(np.array(tint), k.shape + (3,))
    edge = np.minimum(np.abs(iu - np.round(iu)), np.abs(iv - np.round(iv)))
    shade = (.55 + .45 * np.clip(edge / .07, 0, 1)) * (.86 + .22 * np.sin(u * 2.3 + seed) * np.sin(v * 1.9))
    m.grid("cuir", P, uv, c * shade[..., None])


def foyer(m):
    """Grand feu : cercle de pierres, bûches en faisceau, marmite sur son trépied."""
    for i in range(16):
        a = i * np.pi / 8 + m.rng.uniform(-.06, .06)
        rock(m, (np.cos(a) * 1.05, .08, np.sin(a) * 1.05), m.rng.uniform(.20, .28), m.rng.uniform(.5, .8), 2, 9, .1)
    for i in range(9):
        a = i * 2 * np.pi / 9
        m.log((np.cos(a) * .75, .05, np.sin(a) * .75), (np.cos(a + .4) * .08, .55 + .1 * m.rng.random(), np.sin(a + .4) * .08), .065, tone=.20, sides=8)
    for i in range(70):
        a, q = m.rng.uniform(0, 6.28), np.sqrt(m.rng.random())
        m.blob("braise" if i % 3 else "noir", (np.cos(a) * q * .68, .05 + .14 * (1 - q), np.sin(a) * q * .68), m.rng.uniform(.05, .085), 1.0, (1, 1, 1), .8, .3, 6)
    for i in range(3):
        a = i * 2 * np.pi / 3 + .4
        m.log((np.cos(a) * 1.35, -.1, np.sin(a) * 1.35), (-np.cos(a) * .12, 2.35, -np.sin(a) * .12), .045, tone=.5, sides=8)
    m.log((0, 2.1, 0), (0, 1.38, 0), .012, "fer", .6, 5, bend=0)
    m.lathe("fer", [(.001, .72), (.22, .74), (.38, .90), (.41, 1.08), (.36, 1.24), (.40, 1.29), (.36, 1.29), (.33, 1.2), (.001, 1.17)], sides=24, tone=.42)
    for s in (-1, 1):
        m.log((s * .37, 1.25, 0), (0, 1.5, 0), .010, "fer", .6, 5, bend=0)


def sechoir(m):
    """Peau tendue sur son cadre."""
    for s in (-1, 1):
        m.log((s * .95, -.2, 0), (s * .9, 2.1, -.25), .05, tone=.5, sides=8)
        m.log((s * .93, 1.6, -.2), (s * 1.0, -.1, -1.0), .04, tone=.5, sides=7)
    m.log((-1.15, 1.98, -.24), (1.15, 2.0, -.24), .045, tone=.5, sides=8)
    m.log((-1.1, .38, -.06), (1.1, .36, -.06), .045, tone=.5, sides=8)
    u, v = np.meshgrid(np.linspace(-1, 1, 21), np.linspace(-1, 1, 21), indexing="ij")
    # Contour de bête : pattes aux coins, flancs rentrés.
    w = .56 + .20 * np.abs(v) ** 2.5
    hgt = .60 + .10 * np.abs(u) ** 3
    X, Y = u * w, 1.18 + v * hgt
    Z = -.15 - (Y - 1.18) * .11 + .03 * np.sin(u * 3) * np.sin(v * 3)
    P, uv = np.stack([X, Y, Z], 2), np.stack([X, Y], 2)
    c = np.array((1.1, 1.15, .95)) * (.8 + .3 * (1 - np.abs(u) ** 3) * (1 - np.abs(v) ** 3))[..., None]
    for flip in (0, 1):
        m.grid("cuir", back(P) if flip else P, uv[::-1] if flip else uv, c)
    for s in (-1, 1):
        for q in np.linspace(-.9, .9, 6):
            e = V3(s * (.56 + .20 * abs(q) ** 2.5), 1.18 + q * .6, -.15 - q * .066)
            m.log(e, (s * .93, 1.18 + q * .68, -.15 - q * .08), .008, tone=1.0, sides=4, tint=(1, .9, .7), bend=0)
            t = V3(q * .6, 1.18 + s * .60, -.15 - s * .066)
            m.log(t, (q * .75, 1.18 + s * .81, -.15 - s * .09), .008, tone=1.0, sides=4, tint=(1, .9, .7), bend=0)


def etal_peaux(m):
    """Étal bas : planche sur deux billots, auvent de peau, jarres et viande séchée."""
    for s in (-1, 1):
        m.log((s * .95, -.05, 0), (s * .95, .68, 0), .24, tone=.5, sides=12)
        m.log((s * 1.3, -.2, -.75), (s * 1.3, 2.0, -.75), .05, tone=.5, sides=8)
        m.log((s * 1.3, -.2, .75), (s * 1.3, 2.35, .75), .05, tone=.5, sides=8)
    m.beam((-1.35, .72, 0), (1.35, .72, 0), .74, .08, tone=.7, segs=4)
    m.log((-1.45, 2.3, .75), (1.45, 2.34, .75), .04, tone=.5, sides=7)
    m.log((-1.45, 1.96, -.75), (1.45, 1.98, -.75), .04, tone=.5, sides=7)
    u, v = np.meshgrid(np.linspace(0, 1, 17), np.linspace(0, 1, 11), indexing="ij")
    P = np.stack([-1.5 + u * 3.0, 2.0 + v * .37 - .14 * np.sin(u * np.pi) * np.sin(v * np.pi), -.95 + v * 1.9], 2)
    uv = np.stack([u * 3, v * 2], 2)
    for flip in (0, 1):
        hide(m, back(P) if flip else P, uv[::-1] if flip else uv, 1)
    for i in range(7):
        x = -1.1 + i * .36
        m.log((x, 2.28, .75), (x, 2.02, .76), .006, tone=.9, sides=4, bend=0)
        m.beam((x, 2.04, .76), (x + m.rng.uniform(-.02, .02), 1.68 - .1 * (i % 2), .77), .10, .035, "cuir", tone=.55, tint=(.95, .35, .25), segs=3, bend=.02)
    for i, (x, r) in enumerate([(-1.0, .14), (-.62, .11), (.95, .15)]):
        m.lathe("torchis", [(r * .6, 0), (r, r * .8), (r * .9, r * 1.6), (r * .5, r * 2.0), (r * .62, r * 2.2), (r * .45, r * 2.2), (r * .4, r * 1.9), (.001, r * 1.8)], (x, .76, .05 - .1 * (i % 2)), 16, .75, tint=(1.05, .62, .42))
    for i in range(3):
        with m.at((-.1 + i * .28, .76, -.05), yaw=i * .4):
            m.log((-.22, .07 + .0 * i, 0), (.22, .07, 0), .07, "cuir", .8, 10, tint=HIDES[i], taper=1, bend=0)
    with m.at((1.55, 0, .35), yaw=.5):
        sac(m)
    with m.at((-1.62, 0, .2)):
        tonneau(m, .27, .7)


def forge_camp(m):
    """Forge de campagne de la troupe : la même sous une bâche."""
    forge_orc(m, tusks=False, tint=(1.5, 1.42, 1.22))


def forge_orc(m, tusks=True, tint=None):
    """Même foyer et même enclume que la forge du village, sous une peau tendue."""
    W, D = 3.8, 3.0
    forge(m, shelter=False)
    for sx in (-1, 1):
        m.log((sx * W / 2, -.2, D / 2), (sx * W / 2 * 1.03, 2.7, D / 2 + .1), .085, tone=.45, sides=9)
        m.log((sx * W / 2, -.2, -D / 2), (sx * W / 2 * 1.03, 2.2, -D / 2), .085, tone=.45, sides=9)
        if tusks:
            tusk(m, (sx * W / 2, 2.5, D / 2 + .12), (sx * (W / 2 + .5), 3.5, D / 2 + .4), .085, bow=V3(sx, -.3, .2), amount=.3)
    m.log((-W / 2 - .3, 2.62, D / 2 + .1), (W / 2 + .3, 2.66, D / 2 + .1), .065, tone=.45, sides=8)
    m.log((-W / 2 - .3, 2.14, -D / 2), (W / 2 + .3, 2.16, -D / 2), .065, tone=.45, sides=8)
    u, v = np.meshgrid(np.linspace(0, 1, 31), np.linspace(0, 1, 25), indexing="ij")
    hole = np.exp(-(((u - .5) * W / .9) ** 2 + ((v - .27) * 3.4 / .8) ** 2) ** 2)          # la hotte pointe dessous
    P = np.stack([-W / 2 - .25 + u * (W + .5), 2.24 + v * .50 - .16 * np.sin(u * np.pi) * np.sin(v * np.pi) * (1 - hole) + hole * 1.15, -D / 2 - .2 + v * (D + .55)], 2)
    uv = np.stack([u * 4.3, v * 3.5], 2)
    for flip in (0, 1):
        hide(m, back(P) if flip else P, uv[::-1] if flip else uv, 4, tint)


NAMES = [foyer, sechoir, etal_peaux, forge_orc, forge_camp]
if __name__ == "__main__":
    for i, f in enumerate(NAMES):
        if len(sys.argv) > 1 and f.__name__ not in sys.argv[1:]:
            continue
        m = Camp(71 + i)
        f(m)
        save(OUT + f.__name__ + ".glb", m.surfaces())
