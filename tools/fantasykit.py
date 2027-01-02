"""Formes de la fantaisie : toits qui s'envolent couverts d'écailles d'ardoise, éclats de lune, os de géants sculptés, chaînes.
Mêmes règles que villagekit.py : mètres, Y vers le haut, une matière par photo."""
import numpy as np
from skimage.measure import marching_cubes
from villagekit import Model, V3, unit

GOLD = (1.0, 1.0, 1.0)
BONE = (1.16, 1.06, .86)
LITE = [False]      # versions « _loin » pour la carte et l'horizon : mêmes formes, quatre fois moins de triangles
LOOP = lambda n: np.linspace(0, 2 * np.pi, n + 1)


def smooth(x, a=0.0, b=1.0):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def warp(m, fn):
    """Déforme tout le modèle : fn(points) -> points. Les normales suivent à peu près, les déformations restent douces."""
    for lst in m.parts.values():
        for i, (p, n, uv, c) in enumerate(lst):
            lst[i] = (fn(p), n, uv, c)


def tube(m, P, r, mat="or", tone=1.0, tint=(1, 1, 1), sides=10, caps=True):
    """Boudin lisse le long des points P (repère transporté, sans vrille). Rayon et ton constants ou par point."""
    P = np.array(P, float)
    r = np.broadcast_to(np.asarray(r, float), (len(P),))
    tone = np.broadcast_to(np.asarray(tone, float), (len(P),))
    d = unit(np.gradient(P, axis=0))
    u = np.cross(d[0], V3(.31, .17, .93)); u /= np.linalg.norm(u)
    U = []
    for k in range(len(P)):
        u = u - d[k] * (u @ d[k]); u = u / np.linalg.norm(u); U.append(u)
    U = np.array(U); W = np.cross(d, U)
    if LITE[0]:
        sides = max(4, sides // 2)
    th = LOOP(sides)
    N = U[:, None] * np.cos(th)[None, :, None] + W[:, None] * np.sin(th)[None, :, None]
    run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    uv = np.stack([np.repeat(th[None] * r.max(), len(P), 0), np.repeat(run[:, None], sides + 1, 1)], 2)
    c = np.repeat((tone[:, None] * np.array(tint))[:, None], sides + 1, 1)
    if mat == "os":
        # Vieil os : veines, taches brunes, pied noirci par la terre et la fumée.
        ph = m.rng.random(3) * 9
        y = P[:, 1:2] + m.stack[-1][1][1]
        vein = np.sin(th[None] * 3 + run[:, None] * 1.7 + ph[0]) * np.sin(run[:, None] * 4.1 + ph[1]) + .6 * np.sin(th[None] * 7 + run[:, None] * .6 + ph[2])
        dark = np.clip(.16 * vein + .55 * np.exp(-np.clip(y, 0, 9) / 1.1), 0, .8)
        c = c * (1 - dark[..., None] * np.array([.62, .78, .95]))
    m.grid(mat, P[:, None] + N * r[:, None, None], uv, c, N=N)
    if caps:
        for k, s in ((0, -1), (-1, 1)):
            if r[k] > .012:
                ring = P[k] + N[k] * r[k]
                tri = np.stack([np.repeat(P[k][None], sides, 0), ring[:-1], ring[1:]], 1).reshape(-1, 3)
                m.tris(mat, tri, np.repeat((d[k] * s)[None], len(tri), 0), tri[:, [0, 2]], np.repeat((tone[k] * np.array(tint))[None], len(tri), 0))


def spiral(m, a, out, r, size=.55, turns=1.35, mat="or", tone=1.0, stem=.5, up=V3(0, 1, 0)):
    """Crosse : une tige qui part vers `out` et s'enroule en volute."""
    a, out, up = np.array(a, float), unit(np.array(out, float)), np.array(up, float)
    t = np.linspace(0, 1, 26)
    k = size * (1 - t) ** .8
    ang = -np.pi / 2 + t * turns * 2 * np.pi
    c = a + up * (stem + size) + out * .0
    curl = c + out * (np.cos(ang) * k)[:, None] + up * (np.sin(ang) * k)[:, None]
    line = a + (curl[0] - a) * np.linspace(0, 1, 5)[:-1, None]
    P = np.concatenate([line, curl])
    tube(m, P, r * np.linspace(1, .35, len(P)), mat, tone)


def tiles(m, S, width, rows, mat="ardoise", tone=1.0, wide=.30, overlap=1.65, lift=.055, tints=None, close=False, moss=.3):
    """Écailles posées une à une sur la surface S(u, q) -> points ; u de 0 à 1 en largeur, q de 0 (haut) à 1 (bas). `width(q)` : mètres."""
    rng = m.rng
    if LITE[0]:
        rows, wide = max(4, int(rows / 1.7)), wide * 1.9
    s = np.array([-.48, -.48, -.34, 0, .34, .48, .48])
    t = np.array([0, .74, .91, 1.0, .91, .74, 0])
    U, Q, LIFT, col, uvs = [], [], [], [], []
    eps = 1e-3
    for i in range(rows):
        q0, q1 = i / rows, (i + 1) / rows
        top = max(0.0, q1 - overlap / rows)
        n = max(3, int(round(width((q0 + q1) / 2) / wide)))
        off = .5 * (i % 2)
        j = np.arange(n + (0 if close else i % 2))
        mid = (j + .5 - (0 if close else off)) / n + (off / n if close else 0)
        jig = rng.uniform(-.06, .06, len(j)) / n
        drop = rng.uniform(-.05, .09, len(j)) / rows
        uu = mid[:, None] + jig[:, None] + s[None] / n * 1.02
        if not close:
            uu = np.clip(uu, 0, 1)
        qq = top + (q1 - top) * t[None] + drop[:, None] * (t[None] > 0)
        U.append(uu); Q.append(qq)
        LIFT.append(.008 + (lift * rng.uniform(.7, 1.2, len(j)))[:, None] * t[None])
        patch = .5 + .5 * np.sin(mid * 17 + i * .7) * np.sin(i * .9 + mid * 5)
        base = tone * rng.uniform(.68, 1.18, len(j)) * (.88 + .2 * patch)
        tint = np.ones((len(j), 3)) if tints is None else np.array(tints)[rng.integers(0, len(tints), len(j))]
        g = moss * np.clip(patch * 1.6 - 1.0 + rng.uniform(-.2, .3, len(j)), 0, 1)[:, None]
        col.append(base[:, None] * (tint * (1 - g) + g * np.array([.95, 1.25, .62])))
        uvs.append(np.stack([s[None] * wide + rng.random((len(j), 1)) * 3, t[None] * .4 + rng.random((len(j), 1)) * 3], 2))
    U, Q, LIFT, col, uvs = (np.concatenate(k) for k in (U, Q, LIFT, col, uvs))
    P = S(U, np.clip(Q, 0, 1.04))
    du = S(np.clip(U + eps, 0, 1) if not close else U + eps, Q) - S(np.clip(U - eps, 0, 1) if not close else U - eps, Q)
    dq = S(U, Q + eps) - S(U, np.maximum(Q - eps, 0))
    N = unit(np.cross(dq, du))
    if N[..., 1].mean() < 0:
        N = -N
    top, low = P + N * LIFT[..., None], P + N * .002
    fan = [(0, 1, 6), (1, 5, 6), (1, 2, 5), (2, 4, 5), (2, 3, 4)]
    idx = np.array(fan).ravel()
    edge = np.array([1.0, 1.0, 1.08, 1.12, 1.08, 1.0, 1.0]) * (.62 + .38 * t)
    c = col[:, None] * edge[None, :, None]
    m.tris(mat, top[:, idx].reshape(-1, 3), N[:, idx].reshape(-1, 3), uvs[:, idx].reshape(-1, 2), c[:, idx].reshape(-1, 3))
    if LITE[0]:
        return
    mid = P.mean(1, keepdims=True)
    for a, b in ((1, 2), (2, 3), (3, 4), (4, 5)):
        q = np.stack([top[:, a], low[:, a], low[:, b], top[:, a], low[:, b], top[:, b]], 1)
        n = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])
        n = unit(n + 1e-9)
        away = ((q.mean(1) - mid[:, 0]) * n).sum(1) < 0
        n[away] *= -1
        uv = np.stack([uvs[:, k] for k in (a, a, b, a, b, b)], 1) * .5
        m.tris(mat, q.reshape(-1, 3), np.repeat(n, 6, 0), uv.reshape(-1, 2), np.repeat(col * .55, 6, 0))


class Roof:
    """Toit à deux pans en chapeau : raide au faîte, évasé à l'égout, pignons en proue relevée. Le faîte suit x."""
    def __init__(self, L, D, y, steep=1.7, over=.62, prow=.75, lift=.85, sag=.25, power=1.6):
        self.L, self.D, self.half, self.over, self.prow, self.lift, self.sag, self.power = L, D, D / 2 + over, over, prow, lift, sag, power
        self.rise = self.half * steep
        self.base = y + .12 - self.rise * (1 - (D / 2) / self.half) ** power
        self.top = self.base + self.rise

    def at(self, u, q, side):
        v = u * 2 - 1
        k = np.clip(1 - q, 0, 1)
        x = v * (self.L / 2 + self.over * .8 + self.prow * k ** 1.4)
        y = self.base + self.rise * k ** self.power - .10 * np.clip(q - 1, 0, 1) + self.lift * np.abs(v) ** 3.5 * (.35 + .65 * k) - self.sag * np.cos(v * np.pi / 2) * k
        return np.stack([x, y, side * self.half * q], -1)

    def half_at(self, y):
        """Demi-largeur du pignon à la hauteur y."""
        return self.half * (1 - np.clip((y - self.base) / self.rise, 0, 1) ** (1 / self.power))

    def cover(self, m, mat="ardoise", tone=1.0, tints=None, wide=.34, row=.33, moss=.3, gold=True):
        slope = np.linalg.norm(np.diff(self.at(np.full(30, .5), np.linspace(0, 1, 30), 1), axis=0), axis=1).sum()
        width = lambda q: self.L + 2 * self.over + self.prow * 2 * (1 - q)
        g = np.meshgrid(np.linspace(0, 1, 17), np.linspace(0, 1, 15), indexing="ij")
        for side in (1, -1):
            S = lambda u, q: self.at(u, q, side)
            tiles(m, S, width, int(slope / row), mat, tone, wide, tints=tints, moss=moss)
            # Voliges dessous, vues depuis la rue.
            P = S(*g)
            n = unit(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1)))
            n = n * np.sign(n[..., 1:2].mean())
            m.grid("chene", P - n * .07, np.stack([g[0] * self.L, g[1] * slope], 2), np.full(g[0].shape, .34), N=-n)
            m.grid("noir", P - n * .01, np.stack([g[0] * self.L, g[1] * slope], 2), np.full(g[0].shape, .2), N=n)
            # Planches de rive galbées, sous les écailles.
            for u in (0, 1):
                q = np.linspace(.02, 1, 13)
                E = S(np.full(13, float(u)), q) - V3(0, .10, 0)
                for a, b in zip(E[:-1], E[1:]):
                    m.beam(a, b + (b - a) * .06, .10, .24, tone=.50, up=V3(0, 1, 0), segs=1, bend=0)
            E = S(np.linspace(0, 1, 13), np.full(13, .99)) - V3(0, .09, 0)
            for a, b in zip(E[:-1], E[1:]):
                m.beam(a, b + (b - a) * .05, .11, .13, tone=.42, segs=1, bend=0)
        R = self.at(np.linspace(0, 1, 31), np.zeros(31), 1) + V3(0, .05, 0)
        tube(m, R, .10, "ardoise", .8)
        if gold:
            tube(m, R + V3(0, .09, 0), .035, "or", 1.0, sides=7)
            for u, s in ((0, -1), (-1, 1)):
                spiral(m, R[u] - V3(s * .08, .05, 0), (s, 0, 0), .060, .30, 1.3, stem=.35)

    def gable(self, m, x, sign, tint, tone=.38, y0=None, mat="torchis", eye=.52):
        """Pignon plein sous le toit, charpente courbe et rosace éclairée."""
        y0 = y0 if y0 is not None else self.base + .1
        top = self.top - self.sag * .2 + self.lift * .5 - .3
        f = np.linspace(0, 1, 14)
        y = y0 + (min(top, self.base + self.rise * .97) - y0) * f
        w = np.minimum(self.half_at(y) - .02, self.D / 2)
        with m.at((x, 0, 0), yaw=sign * np.pi / 2):
            v = np.linspace(-1, 1, 11)
            P = np.stack([v[None] * w[:, None], np.repeat(y[:, None], 11, 1), np.zeros((14, 11))], 2)
            m.grid(mat, P, P[..., :2] * [1, -1], np.array(tint)[None, None] * (.98 - .15 * f[:, None, None]) * np.ones((14, 11, 1)), N=np.broadcast_to(V3(0, 0, 1), P.shape))
            for s in (-1, 1):
                E = np.stack([s * (w - .06), y, np.full(14, .05)], 1)
                for a, b in zip(E[:-1], E[1:]):
                    m.beam(a, b + (b - a) * .05, .17, .16, tone=tone, up=(0, 0, 1), segs=1, bend=0)
            H = y[-1] - y0
            m.beam((0, y0, .05), (0, y[-1], .05), .17, .16, tone=tone, up=(0, 0, 1))
            for k in (.26, .60):
                hw = float(np.interp(y0 + H * k, y, w))
                m.beam((-hw, y0 + H * k, .045), (hw, y0 + H * k, .045), .15, .15, tone=tone)
            hw = float(np.interp(y0 + H * .05, y, w))
            for s in (-1, 1):
                # Jambes courbes, en accolade.
                t = np.linspace(0, 1, 7)
                C = np.stack([s * (hw * .90 * (1 - t) ** 1.7 + .08), y0 + H * (.02 + .24 * t ** .8), np.full(7, .04)], 1)
                for a, b in zip(C[:-1], C[1:]):
                    m.beam(a, b + (b - a) * .08, .13, .13, tone=tone, up=(0, 0, 1), segs=1, bend=0)
            rosace(m, (0, y0 + H * .43, .10), eye)


def rosace(m, c, R, petals=6, mat="vitrail"):
    """Fenêtre ronde : verre coloré lumineux, cercle de pierre, réseau en fleur."""
    with m.at(c, pitch=np.pi / 2):
        m.lathe("dalles", [(R * .86, -.10), (R * .86, .10), (R * .95, .14), (R * 1.14, .12), (R * 1.18, .04), (R * 1.18, -.12)][::-1], sides=28, tone=.95)
    th = LOOP(24)
    k = np.linspace(.02, .9, 5)
    P = np.stack([np.cos(th)[None] * R * k[:, None], np.sin(th)[None] * R * k[:, None], np.zeros((5, 25))], 2) + np.array(c)
    wedge = np.stack([(np.sin(th * petals / 2 + k_ * 4) > 0) * 1.0 for k_ in k])
    col = np.where(wedge[..., None] > 0, np.array([1.0, .62, .25]), np.array([.45, .70, 1.15]))
    m.grid(mat, P, P[..., :2], col, N=np.broadcast_to(V3(0, 0, 1), P.shape))
    for i in range(petals):
        a = i * 2 * np.pi / petals
        d = V3(np.cos(a), np.sin(a), 0)
        m.beam(np.array(c) + V3(0, 0, .03), np.array(c) + d * R * .92 + V3(0, 0, .03), .045, .05, "dalles", tone=.9, up=(0, 0, 1), segs=1, bend=0)
    tube(m, np.array(c) + np.stack([np.cos(th) * R * .42, np.sin(th) * R * .42, th * 0 + .03], 1), .028, "dalles", .9, sides=6, caps=False)


def crystal(m, c, h, r, mat="mog", tilt=(0, 0), facets=6, tone=1.0):
    """Éclat de lune : prisme irrégulier à deux pointes, facettes franches."""
    rng = m.rng
    with m.at(c, pitch=tilt[0], roll=tilt[1], yaw=rng.uniform(0, 3)):
        a = LOOP(facets)[:-1] + rng.uniform(-.16, .16, facets)
        rr = r * rng.uniform(.82, 1.12, facets)
        ring = lambda k, y: np.stack([np.cos(a) * rr * k, y + rng.uniform(-.05, .05, facets) * h, np.sin(a) * rr * k], 1)
        lo, mi, hi = ring(.62, -h * .22), ring(1.0, h * .06), ring(.66, h * .30)
        tips = V3(rng.uniform(-.2, .2) * r, -h * .5, 0), V3(rng.uniform(-.2, .2) * r, h * .5, rng.uniform(-.2, .2) * r)
        out = []
        for i in range(facets):
            j = (i + 1) % facets
            out += [(tips[0], lo[j], lo[i]), (lo[i], lo[j], mi[j]), (lo[i], mi[j], mi[i]), (mi[i], mi[j], hi[j]), (mi[i], hi[j], hi[i]), (hi[i], hi[j], tips[1])]
        T = np.array(out)
        n = unit(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]))
        n = n * np.sign((n * T.mean(1)).sum(1))[:, None]
        shade = tone * rng.uniform(.55, 1.25, len(T))
        m.tris(mat, T.reshape(-1, 3), np.repeat(n, 3, 0), T.reshape(-1, 3)[:, :2], np.repeat(shade, 3))


def chain(m, a, b, size=.16, r=.022, sag=.25, tone=.5):
    """Chaîne forgée, maillon par maillon, qui pend entre a et b."""
    a, b = np.array(a, float), np.array(b, float)
    L = np.linalg.norm(b - a)
    if LITE[0]:
        return tube(m, [a, (a + b) / 2 - V3(0, sag * L, 0), b], r * 1.6, "fer", tone)
    n = max(3, int(L / (size * 1.35)))
    t = np.linspace(0, 1, n + 1)
    P = a + (b - a) * t[:, None] - V3(0, 1, 0) * (sag * L * 4 * t * (1 - t))[:, None]
    th = LOOP(10)
    for i in range(n):
        d = unit(P[i + 1] - P[i]); c = (P[i] + P[i + 1]) / 2
        s = unit(np.cross(d, V3(.2, 1, .1)) if i % 2 else np.cross(d, np.cross(d, V3(.2, 1, .1))))
        half = np.linalg.norm(P[i + 1] - P[i]) * .5 + r * 1.3
        tube(m, c + d * (np.cos(th) * half)[:, None] + s * (np.sin(th) * size * .42)[:, None], r, "fer", tone, sides=5, caps=False)


def spike(m, a, b, r, mat="fer", tone=.5, sides=6):
    """Pointe de fer forgée à pans."""
    m.log(a, b, r, mat, tone, sides, taper=.06, bend=0, ends=.5)


# --- sculpture -----------------------------------------------------------------
def capsule(P, a, b, r0, r1=None):
    a, b = np.array(a, float), np.array(b, float)
    r1 = r0 if r1 is None else r1
    d = b - a
    t = np.clip(((P - a) @ d) / (d @ d), 0, 1)
    return np.linalg.norm(P - a - t[..., None] * d, axis=-1) - (r0 + (r1 - r0) * t)


def ball(P, c, r):
    q = (P - np.array(c)) / np.array(r)
    k = np.linalg.norm(q, axis=-1)
    return (k - 1) * np.min(r)


def join(a, b, k=.15):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def carve(a, b, k=.08):
    return -join(-a, b, k)


def sculpt(m, f, lo, hi, step, mat="os", tone=1.0, tint=BONE, mirror=True, dirt=.5):
    """Maille la surface f(P) = 0. Creux sombres, arêtes claires, pied sali. `mirror` : sculpté d'un côté, symétrique en x."""
    lo, hi = np.array(lo, float), np.array(hi, float)
    if LITE[0]:
        step *= 2.4
    ax = [np.arange(lo[i], hi[i] + step, step) for i in range(3)]
    G = np.stack(np.meshgrid(*ax, indexing="ij"), -1)
    F = f(np.abs(G) * [1, 0, 0] + G * [0, 1, 1]) if mirror else f(G)
    v, tri, _, _ = marching_cubes(F, 0, spacing=(step,) * 3)
    v = v + lo
    from scipy.ndimage import map_coordinates, gaussian_filter
    at = lambda A: map_coordinates(A, ((v - lo) / step).T, order=1, mode="nearest")
    g = np.gradient(F, step)
    n = unit(np.stack([at(x) for x in g], 1))
    # Le champ flouté dit si l'on est sur une bosse ou dans un creux.
    cav = np.clip((at(gaussian_filter(F, 2.2)) - at(F)) / step, -1.5, 1.5)
    T = v[tri]
    bad = (np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]) * n[tri].mean(1)).sum(1) < 0
    tri[bad] = tri[bad][:, [0, 2, 1]]
    ph = m.rng.random(3) * 9
    grain = np.sin(v[:, 0] * 5 + ph[0]) * np.sin(v[:, 1] * 6 + ph[1]) * np.sin(v[:, 2] * 5.3 + ph[2])
    c = tone * (1 + .42 * cav + .09 * grain)
    col = np.clip(c, .18, 1.5)[:, None] * np.array(tint)
    col = col * (1 - np.clip(-cav, 0, 1)[:, None] * dirt * np.array([.4, .6, .8]))
    stain = np.clip(.5 + .5 * np.sin(v[:, 0] * 2.1 + ph[1]) * np.sin(v[:, 1] * 2.7 + v[:, 2] * 1.3 + ph[2]) - .35, 0, 1)
    col = col * (1 - stain[:, None] * np.array([.35, .48, .62]))
    pick = np.abs(n[tri].mean(1)).argmax(1)
    q = v[tri]
    uv = np.where((pick == 0)[:, None, None], q[:, :, [2, 1]], np.where((pick == 1)[:, None, None], q[:, :, [0, 2]], q[:, :, [0, 1]])) * .8
    m.tris(mat, q.reshape(-1, 3), n[tri].reshape(-1, 3), uv.reshape(-1, 2), col[tri].reshape(-1, 3))


def horn(m, P, r, tone=1.0, rings=22, mat="os", tint=(.62, .52, .42), sides=12):
    """Corne annelée le long de P, pointe claire."""
    P = np.array(P, float)
    t = np.linspace(0, 1, 46)
    k = np.linspace(0, 1, len(P))
    from scipy.interpolate import CubicSpline
    Q = CubicSpline(k, P)(t)
    rr = r * (1 - .95 * t ** 1.25) * (1 + .05 * np.sin(t * rings * 2 * np.pi) * (1 - t))
    c = tone * (.70 + .85 * t ** 2) * (1 + .22 * np.sin(t * rings * 2 * np.pi) * (1 - t))
    tube(m, Q, rr, mat, c, tint, sides)


def skull(m, size=1.0, tone=1.0, jaw=False, horns=True):
    """Crâne de bête géante, face à +z ; l'origine est sous la mâchoire du haut. Largeur : environ 2,8 m à l'échelle 1."""
    def f(P):
        d = ball(P, (0, 1.45, -.45), (1.16, .95, 1.25))
        d = join(d, ball(P, (0, .92, .95), (.66, .50, 1.25)), .35)
        d = join(d, capsule(P, (0, 1.55, .55), (0, 1.02, 2.05), .34, .26), .22)        # chanfrein
        d = join(d, capsule(P, (.28, 1.70, 1.02), (1.22, 2.02, .30), .21, .20), .10)     # arcade
        d = join(d, capsule(P, (.62, .88, 1.05), (1.38, 1.02, .05), .19, .17), .12)      # pommette
        d = join(d, capsule(P, (1.38, 1.02, .05), (1.06, 1.15, -.95), .17, .20), .12)
        d = join(d, capsule(P, (.42, .55, 1.95), (.50, .50, .2), .17, .17), .14)         # gencive
        d = join(d, capsule(P, (0, 2.34, -.1), (0, 2.02, -1.35), .12, .10), .18)         # crête
        d = carve(d, ball(P, (.74, 1.38, .86), (.40, .34, .55)), .06)                   # orbite
        d = carve(d, ball(P, (.19, 1.02, 2.28), (.13, .22, .34)), .05)                  # naseaux
        d = carve(d, ball(P, (1.02, 1.28, -.05), (.24, .38, .42)), .08)                 # tempe
        d = carve(d, ball(P, (0, .18, .7), (.40, .42, 1.8)), .08)                       # palais
        # Fêlures.
        crack = np.abs(P[..., 0] - .42 - .10 * np.sin(P[..., 2] * 7) - .05 * np.sin(P[..., 2] * 17)) + .9 * np.clip(1.7 - P[..., 1], 0, 9)
        return np.maximum(d, .022 - crack * 1.0)
    with Scale(m, size):
        sculpt(m, f, (-1.75, .05, -1.95), (1.75, 2.65, 2.45), .055 * max(1.0, .95 / size), tone=tone)
        for s in (-1, 1):
            z = 1.98
            for i in range(7):
                h = [.62, .34, .30, .30, .32, .30, .26][i]
                x = s * (.34 + .03 * i)
                tusk = np.array([(x, .62, z), (x + s * .03, .62 - h * .6, z + .05), (x + s * .05, .62 - h * 1.35, z - .02)])
                tube(m, tusk, [.105 - .006 * i, .075, .012], "os", [.9, 1.05, 1.15], BONE, 8)
                z -= .27
            if horns:
                horn(m, [(s * 1.0, 1.95, -.35), (s * 1.75, 2.25, -.5), (s * 2.5, 2.05, -.05), (s * 2.95, 2.5, .75), (s * 2.9, 3.25, 1.25)], .34)


class Scale:
    """Agrandit tout ce qui est ajouté dedans autour de l'origine du repère courant."""
    def __init__(self, m, k):
        self.m, self.k = m, k

    def __enter__(self):
        R, t = self.m.stack[-1]
        self.m.stack.append((R * self.k, t))

    def __exit__(self, *a):
        self.m.stack.pop()


_block, _beam = Model.block, Model.beam


def _lite_block(self, c, x, y, z, w, h, d, mat="moellon", tone=1.0):
    """De loin, une pierre est une simple boîte."""
    if not LITE[0]:
        return _block(self, c, x, y, z, w, h, d, mat, tone)
    c, axes, size = np.array(c, float), [np.array(a, float) for a in (x, y, z)], (w, h, d)
    for i in range(3):
        a, b = axes[(i + 1) % 3] * size[(i + 1) % 3] / 2, axes[(i + 2) % 3] * size[(i + 2) % 3] / 2
        for s in (-1, 1):
            n = axes[i] * s
            o = c + n * size[i] / 2
            self.tris(mat, [o - a - b, o + a - b, o + a + b, o - a - b, o + a + b, o - a + b], [n] * 6, [(0, 0), (.4, 0), (.4, .4), (0, 0), (.4, .4), (0, .4)], np.full(6, tone * .95))


def _lite_beam(self, a, b, w, h=None, mat="chene", up=(0, 1, 0), tone=1.0, wear=1.35, bend=.012, segs=None, taper=1.0, tint=(1, 1, 1)):
    if not LITE[0]:
        return _beam(self, a, b, w, h, mat, up, tone, wear, bend, segs, taper, tint)
    a, b, up = np.array(a, float), np.array(b, float), np.array(up, float)
    z = unit(b - a)
    if abs(z @ unit(up)) > .95:
        up = V3(1, 0, 0) if abs(z[0]) < .9 else V3(0, 0, 1)
    x = unit(np.cross(up, z)); y = np.cross(z, x)
    size = (w, h or w, np.linalg.norm(b - a))
    for i, n0 in ((0, x), (1, y)):
        q, side = (y, size[1]) if i == 0 else (x, size[0])
        for s in (-1, 1):
            o = (a + b) / 2 + n0 * s * size[i] / 2
            p, r = q * side / 2, z * size[2] / 2
            self.tris(mat, [o - p - r, o + p - r, o + p + r, o - p - r, o + p + r, o - p + r], [n0 * s] * 6, [(0, 0), (side, 0), (side, size[2]), (0, 0), (side, size[2]), (0, size[2])], np.full((6, 3), tone * .95) * np.array(tint))


Model.block, Model.beam = _lite_block, _lite_beam
