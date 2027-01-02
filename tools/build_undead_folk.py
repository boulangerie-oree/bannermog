"""Personnages et armes des morts-vivants (Gauche). Usage : ~/bl/bin/python tools/build_undead_folk.py [nom…]
Des corps secs roulés dans leur linceul, un masque de cire sur le visage, une bougie allumée sur la tête : ils durent autant qu'elle.
Matière « cire » : uv.x dit combien la flamme l'éclaire. « flamme » : uv.x est sa taille, uv.y la hauteur dedans."""
import build_dwarf_folk as N
import build_elf_folk as E
from build_dwarf_folk import *
from build_characters import _kin

GAUNT = {"head/head-fat-decr": 1.0, "head/head-rectangular": .5, "cheek/lr-cheek-bones-incr": 1.0, "cheek/lr-cheek-inner-decr": 1.0, "cheek/lr-cheek-volume-decr": 1.0, "eyes/lr-eye-bag-incr": .3, "nose/nose-scale-horiz-decr": .5, "chin/chin-width-decr": .5, "eyebrows/eyebrows-trans-forward": .5}
DRY = {M + "universal-male-young-maxmuscle-averageweight": 0, M + "universal-male-young-averagemuscle-averageweight": .25, M + "universal-male-young-averagemuscle-minweight": .75}
DRYF = {M + "universal-female-young-averagemuscle-averageweight": .25, M + "universal-female-young-averagemuscle-minweight": .75}
BODIES |= {
    "mort_a": _kin("human", 1.03, t=DRY | both(GAUNT)), "mort_b": _kin("human", .99, t=DRY | both(GAUNT | {"head/head-age-incr": .8, "nose/nose-hump-incr": .6})),
    "mort_old": _kin("man_old", 1.02, t=both(GAUNT)),
    "morte_a": _kin("woman", 1.04, t=DRYF | both(GAUNT)), "morte_b": _kin("woman", 1.07, t=DRYF | both(GAUNT | {"head/head-age-incr": .5})),
    "bougeon_boy": (1, dict(BODIES["boy"][1])), "bougeon_girl": (1, dict(BODIES["girl"][1])),
}
N.TALL |= {"bougeon_boy": .86, "bougeon_girl": .78}
N.SHAPE |= {"bougeon_boy": (1.30, 1.30, 1.10, .62, .84, .86), "bougeon_girl": (1.34, 1.34, 1.10, .60, .82, .84)}


class Mort(Nain):
    def __init__(self, body):
        super().__init__(body)
        self.k = .74 if "bougeon" in body else BODIES[body][0] / 1.8


def wax(p, glow=0.0, top=None, mat="cire", reach=.05):
    """Passe une pièce en cire : éclairée par la flamme posée en `top`."""
    p.mat = mat
    g = np.full(len(p.V), glow, float) if top is None else glow * np.exp(-np.linalg.norm(p.V - np.array(top), axis=1) / reach)
    p.UV = [[(float(round(g[i], 2)), float(round(p.V[i][1], 2))) for i in f] for f in p.F]
    return p


def flame(p, h, sides=7):
    """Flamme : goutte debout posée en p."""
    q = np.array([0, .10, .25, .45, .65, .84, 1.0]); r = .24 * h * np.sin(q ** .62 * math.pi) ** .9 * (1 - .35 * q) * 1.15 + 1e-4
    a = np.arange(sides) * 2 * math.pi / sides
    V = np.array([np.array(p) + [math.sin(t) * R, Q * h, math.cos(t) * R] for Q, R in zip(q, r) for t in a])
    F = [[i * sides + j, i * sides + (j + 1) % sides, (i + 1) * sides + (j + 1) % sides, (i + 1) * sides + j] for i in range(6) for j in range(sides)]
    u = Part(V, F, [[(h, float(q[i // sides])) for i in f] for f in F], "flamme", angle=180)
    if u.face_normals()[sides * 2] @ (V[F[sides * 2]].mean(0) - np.array(p) - [0, V[F[sides * 2]].mean(0)[1] - p[1], 0]) < 0:
        u.F = [f[::-1] for f in u.F]; u.UV = [x[::-1] for x in u.UV]
    return u


def candle(p, r, h, fl=None, sides=9, seed=0, lean=(0, 0), drips=3, mat="cire"):
    """Bougie et sa flamme, en un point."""
    p = np.array(p, float); rng = np.random.default_rng(seed + int(abs(p[0]) * 1e4) + int(abs(p[2]) * 1e4))
    prof = [(0, 1.45), (.10, 1.12), (.45, 1.0), (.90, .98), (1.0, .86), (.93, .45)]
    ph = rng.random() * 6
    ctr = [p + [lean[0] * t, h * t, lean[1] * t] for t, _ in prof]
    ctr = [c if i < 5 else c + [0, -1e-5, 0] for i, c in enumerate(ctr)]
    b = loft(ctr, Z, X, None, M=sides, grow=0, radius=lambda t, a: r * prof[int(round(t * 5))][1] * (1 + .10 * math.sin(a * 3 + ph)), angle=70)
    b.F.append([5 * sides + j for j in range(sides)]); b.UV.append([(0, 0)] * sides)
    if b.face_normals()[-1][1] < 0:
        b.F[-1] = b.F[-1][::-1]
    top = p + [lean[0], h, lean[1]]; fl = fl or r * 4.2
    out = [wax(b, 1.0 if fl else 0, top, mat, h * .45 + .01), flame(top - [0, h * .05, 0], fl)]
    for i in range(drips):
        a = rng.uniform(0, 6.28); L = h * rng.uniform(.35, .9); t = np.linspace(0, 1, 5); o = np.array([math.sin(a), 0, math.cos(a)])
        q = N.strand(np.array([top - [lean[0] * L / h * s, L * s, lean[1] * L / h * s] + o * r * 1.0 for s in t]), r * .26, "cire", lambda s: .9 if s < .8 else 1.5, 1, sides=5); out.append(wax(q, .8, top, mat, h * .45))
    return out


def head_hit(m, a, y, g=0.0, far=.4):
    c, rx, rz, top = E.head_axes(m); o = np.array([math.sin(a), 0, math.cos(a)])
    h = m.head.ray_cast(Vector(tuple(np.array([0, y, c[2]]) + o * far)), Vector(tuple(-o)), far)[0]
    return (np.array(h) if h is not None else np.array([0, y, c[2]]) + o * rx * .8) + o * g


def mask(m, mat="cire", seed=1, gold=True, smile=0.0):
    """Masque mortuaire : le visage moulé, yeux creux où brûle une lueur, une fêlure dorée."""
    k = m.k; c, rx, rz, top = E.head_axes(m); b = m.b
    eye = np.array([b.V[[q[0] for f in b.faces[f"helper-{s}-eye"] for q in f]].mean(0) for s in "lr"]); ex, ey = abs(eye[0][0]), eye[0][1]
    nx, ny = 41, 45
    A, Y = np.linspace(-1.25, 1.25, nx), np.linspace(-.118, .088, ny)
    P = np.array([[head_hit(m, a, c[1] + y * k, 0) for a in A] for y in Y])
    o = np.stack([np.sin(A), 0 * A, np.cos(A)], 1)
    R = ((P - [0, 0, c[2]]) * o[None]).sum(2); R = gaussian_filter(R, (.9, .9), mode="nearest") + .0075 * k
    d = np.hypot(np.abs(np.sin(A)[None] * R) - ex, (P[..., 1] - ey + .001) * 1.25)
    # Arcades lisses, orbites creuses.
    R = R + .004 * k * np.exp(-((d - .021 * k) / (.007 * k)) ** 2) - .0060 * k * np.clip(1.6 * (1 - (d / (.021 * k)) ** 2), 0, 1)
    my = c[1] - .076 * k; mx = np.sin(A)[None] * R
    seam = np.exp(-((P[..., 1] - my - smile * np.abs(mx) ** 2 * 9) / (.0022 * k)) ** 2) * (np.abs(mx) < .026 * k)
    R = R - .003 * k * seam
    # Bord : une ogive, le bas qui a coulé.
    V = np.stack([o[:, 0] * R, P[..., 1], c[2] + o[:, 2] * R], 2)
    for j in range(nx):
        V[0, j, 1] -= k * .010 * (.5 + .5 * math.sin(j * 1.9 + seed)) ** 2
    F = [[i * nx + j, i * nx + j + 1, (i + 1) * nx + j + 1, (i + 1) * nx + j] for i in range(ny - 1) for j in range(nx - 1)]
    V = V.reshape(-1, 3); dd = d.ravel(); ss = seam.ravel()
    edge = lambda f: np.hypot(np.mean([A[i % nx] for i in f]) / 1.27, (np.mean([Y[i // nx] for i in f]) + .015) / .112) ** 2.6 > 1.18
    F = [f for f in F if not edge(f)]
    for fs, mt in ((F, mat),):
        used = sorted({i for f in fs for i in f}); back = {q: n for n, q in enumerate(used)}
        p = Part(V[used], [[back[i] for i in f] for f in fs], [[(V[i][0], V[i][1]) for i in f] for f in fs], mt, angle=180)
        if (p.face_normals() @ np.array([0, 0, 1.0])).sum() < 0:
            p.F = [f[::-1] for f in p.F]; p.UV = [u[::-1] for u in p.UV]
        u = np.array(used)
        p.ao = np.clip(1 - .55 * ss[u] - .45 * np.exp(-((dd[u] - .019 * k) / (.004 * k)) ** 2) - .25 * np.clip((.012 * k - np.abs(V[u][:, 0])) / (.02 * k), 0, 1) * 0, .25, 1)
        if mt == "cire":
            wax(p, .35, (0, top + .02, c[2] + .05), reach=.06)
        m.add(p, head=1)
    for s in (1, -1):
        a = math.atan2(s * ex, eye[0][2] - c[2]); j, i = np.abs(A - a).argmin(), np.abs(P[:, 0, 1] - ey).argmin(); e = np.array([s * ex, ey, c[2] + math.cos(a) * R[i, j]])
        m.add(ball(e, np.array([.0150, .0098, .0052]) * k, "dark", 8, 16), head=1); m.add(ball(e + [0, -.0006 * k, .0030 * k], np.array([.0074, .0046, .0036]) * k, "cold", 5, 8), head=1)
        # Une larme de cire sous l'œil.
        if (seed + s) % 3:
            L = np.array([head_hit(m, a + .02 * s, ey - (.016 + .052 * t) * k, .0095 * k) for t in np.linspace(0, 1, 7)])
            m.add(wax(N.strand(L, .0032 * k, "cire", lambda t: .8 if t < .8 else 1.35, .8, sides=6), .1), head=1)
    if gold:
        rng = np.random.default_rng(seed); a, y = rng.choice([-1, 1]) * .42, .080; L = []
        for i in range(9):
            L.append(head_hit(m, a, c[1] + y * k, .0078 * k)); a += rng.uniform(-.11, .10); y -= .012
        m.add(cord(L, .0011 * k, "brass" if mat == "cire" else "dark", 4), head=1)


def melted(m, seed=2, long=1.0, h=.055):
    """Tête nue : le crâne a fondu comme une bougie, la cire tombe en cheveux, la mèche brûle."""
    k = m.k; c, rx, rz, top = E.head_axes(m); rng = np.random.default_rng(seed); cap = len(m.parts)
    prof = [(.050, 1.03), (.075, 1.00), (.100, .88), (.120, .70), (.135, .56), (.135 + h * .6, .47), (.135 + h, .44), (.130 + h * .9, .30), (.128 + h * .7, .06)]
    prof = [(y, r) if i < 7 else (prof[6][0] + .0005 * i, r) for i, (y, r) in enumerate(prof)]
    p, c, R, ring = skull(m, prof, "cire", grow=.003, M_=26)
    wick = np.array([0, c[1] + (.135 + h) * k, c[2]])
    wax(p, 1.0, wick, reach=.045 * k)
    n = 30
    for i in range(n):
        a = i * 2.39996 + rng.uniform(-.08, .08); aa = abs((a + math.pi) % (2 * math.pi) - math.pi)
        front = aa < 1.05
        end = rng.uniform(.040, .075) if front else (rng.uniform(-.10, .02) if aa < 1.9 else rng.uniform(-.17, -.02) * long)
        ys = np.linspace(.135 + h * .95, end, 15); L = []
        for y in ys:
            if y > .085:
                j = np.interp(-y, [-q[0] for q in prof[6::-1]], range(6, -1, -1)); j0 = int(j); f = j - j0
                r = R(j0, a) * (1 - f) + R(min(6, j0 + 1), a) * f
                L.append(np.array([math.sin(a) * r, c[1] + y * k, c[2] + math.cos(a) * r]))
            else:
                L.append(head_hit(m, a, c[1] + y * k, (.006 + .010 * (y < -.05)) * k))
        L = np.array(L); L[:, [0, 2]] = gaussian_filter(L[:, [0, 2]], (1.2, 0), mode="nearest")
        m.add(wax(N.strand(L, .0098 * k * rng.uniform(.75, 1.2), "cire", lambda t: .8 + .3 * t if t < .82 else 1.5 * (1.06 - t) / .24 + .5, .8, sides=6), 1.0, wick, reach=.05 * k), head=1)
    m.add(flame(wick - [0, .004, 0], .105 * k), head=1)


def crown(m, n=7, tall=1.0, hooded=True, bars=True, mat="iron"):
    """Couronne de veille : un cercle de fer, des bougies piquées tout autour."""
    k = m.k; c, rx, rz, top = E.head_axes(m); g = .034 if hooded else .016
    R = lambda a, e=0.0: 1 / math.sqrt((math.sin(a) / (rx + g + e)) ** 2 + (math.cos(a) / (rz + g + e)) ** 2)
    at = lambda a, y, e=0.0: np.array([math.sin(a) * R(a, e), c[1] + y * k, c[2] + math.cos(a) * R(a, e)])
    for y, r in ((.050, .0062), (.074, .0048)):
        m.add(cord([at(a, y) for a in np.linspace(0, 2 * math.pi, 41)], r * k, mat), head=1)
    if bars:
        for a0 in (0, math.pi / 2):
            L = [at(a0, .062)] + [np.array([math.sin(a0) * math.cos(t) * R(a0) * .98, c[1] + .062 * k + math.sin(t) * (top - c[1] + .018 * k - .062 * k), c[2] + math.cos(a0) * math.cos(t) * R(a0) * .98]) for t in np.linspace(.12, math.pi - .12, 15)] + [at(a0 + math.pi, .062)]
            m.add(cord(L, .0055 * k, mat), head=1)
        t = np.array([0, top + .018 * k, c[2]])
        for q in candle(t, .015 * k, .045 * k * tall, .085 * k):
            m.add(q, head=1)
    for i in range(n):
        a = (i + .5) * 2 * math.pi / n; h = (.050 + .022 * math.sin(i * 2.7 + 1)) * k * tall * (1.25 if math.cos(a) > .6 else 1)
        o = np.array([math.sin(a), 0, math.cos(a)]); p = at(a, .062)
        m.add(cord([p - [0, .012 * k, 0], p + o * .012 * k, p + o * .020 * k + [0, .016 * k, 0]], .0038 * k, mat), head=1)
        m.add(ball(p + o * .020 * k + [0, .018 * k, 0], np.array([.015, .005, .015]) * k, mat, 4, 8), head=1)
        for q in candle(p + o * .020 * k + [0, .020 * k, 0], .0088 * k, h, .058 * k, sides=7, seed=i, drips=2):
            m.add(q, head=1)
    for i in range(n):
        a = i * 2 * math.pi / n; p = at(a, .062, .003); m.add(ball(p, [.0055 * k] * 3, "brass", 4, 6), head=1)


def mantle(m, tree, mat="cire", wide=1.0, seed=3, drip=1.0, low=.03):
    """Collet de cire fondue sur les épaules, coulures sur la poitrine et le dos."""
    b, k = m.b, m.k; n = b.p("neck"); rng = np.random.default_rng(seed); C = 56; rows = 8
    V = np.zeros((rows, C, 3)); ends = []
    lump = .5 + .5 * np.sin(np.arange(C) * 2 * math.pi / C * 9 + 1) * np.sin(np.arange(C) * 2 * math.pi / C * 4 + seed)
    for j in range(C):
        a = 2 * math.pi * j / C; o = np.array([math.sin(a), 0, math.cos(a) * .88])
        side = abs(math.sin(a))
        r1 = (.120 + .055 * side + .030 * lump[j]) * wide
        for i, r in enumerate(np.linspace(.062, r1, rows)):
            q = n + o * r * k + np.array([0, .022 - max(0, r - .07) * (.62 - .25 * side), .008]) * k
            h = tree.find_nearest(Vector(tuple(q))); nn = np.array(h[1]); nn = nn if nn @ (o + [0, .8, 0]) > 0 else -nn
            V[i, j] = np.array(h[0]) + nn * (.020 + .006 * lump[j]) * k * (1 - .5 * (i == rows - 1)) + (np.array([0, .010, 0]) * k if i == 0 else 0)
    V = gaussian_filter(V, (.7, .9, 0), mode=("nearest", "wrap", "nearest"))
    F = [[i * C + j, i * C + (j + 1) % C, (i + 1) * C + (j + 1) % C, (i + 1) * C + j] for i in range(rows - 1) for j in range(C)]
    p = Part(V.reshape(-1, 3), F, [[(0, 0)] * 4] * len(F), mat, angle=180)
    if p.face_normals()[C * 3] @ (V[3, 0] - n + [0, .1, 0]) < 0:
        p.F = [f[::-1] for f in p.F]
    wax(p, .25, (0, n[1] + .25 * k, n[2]), mat, .15); p.ao = np.clip(np.repeat(np.linspace(.6, 1, rows), C) * np.tile(.82 + .18 * lump, rows), .4, 1)
    m.add(p.solid(.004), spine__003=.8, neck=.08, shoulder__L=.06, shoulder__R=.06)
    for j in range(0, C, 2):
        e = V[-1, j]; L = (.035 + .12 * rng.random() ** 2) * k * drip
        if abs(e[0]) > .17 * k or L < low * k:
            continue
        pts = []
        for t in np.linspace(0, 1, 7):
            y = e[1] - L * t; z = e[2]; s = 1 if z > n[2] else -1
            h = tree.ray_cast(Vector((e[0], y, n[2] + s * .5)), Vector((0, 0, -s)), .6)[0]
            pts.append(np.array([e[0], y, (h[2] + s * .009 * k) if h is not None else z]))
        pts[0] = e - [0, -.006 * k, 0]; pts = np.array(pts); pts[:, 2] = gaussian_filter(pts[:, 2], 1, mode="nearest")
        q = wax(N.strand(pts, .0098 * k * rng.uniform(.7, 1.15), mat, lambda t: 1.0 - .25 * t if t < .8 else 1.25, .8, sides=6), 0, None, mat)
        m.add(q)


def ribs(m, tree, mat="iron", n=5, r=.0085):
    """Cage de fer : des côtes rivées sur le linceul, un sternum et une échine."""
    b, k = m.b, m.k; y0 = b.p("neck")[1] - .105 * k; y1 = b.p("spine.001")[1] + .055 * k
    def at(a, y, g=.010):
        zc = b.p("spine.002")[2]; o = np.array([math.sin(a), 0, math.cos(a)])
        h = tree.ray_cast(Vector(tuple(np.array([0, y, zc]) + o * .4)), Vector(tuple(-o)), .4)[0]
        return (np.array(h) if h is not None else np.array([0, y, zc]) + o * .1) + o * g * k
    for i in range(n):
        y = y0 + (y1 - y0) * i / (n - 1)
        for s in (1, -1):
            A = np.linspace(.10 + .10 * (i == n - 1), math.pi - .06, 19)
            P = np.array([at(s * a, y + k * (.050 * (a / math.pi) ** .8 - .020 * math.sin(a))) for a in A]); P = gaussian_filter(P, (1, 0), mode="nearest")
            m.add(N.strand(P, r * k, mat, lambda t: .75 + .6 * math.sin(math.pi * min(1, t * 1.1 + .1)) ** .7, .7, sides=6))
            m.add(ball(P[0] + [0, 0, .004], [.0085 * k] * 3, "brass", 4, 6))
    for a, w in ((0, .020), (math.pi, .018)):
        P = [at(a, y, .014) for y in np.linspace(y0 + .020 * k, y1 - .035 * k, 11)]
        q = cord(P, 1.0, mat, 8)
        for i in range(11):
            q.V[i * 8:i * 8 + 8] = P[i] + (q.V[i * 8:i * 8 + 8] - P[i]) * np.array([w * .85, .01, .008]) * k
        m.add(q)


def tatter(m, sk, seed=1, deep=.10):
    """Déchire l'ourlet d'une jupe."""
    rng = np.random.default_rng(seed); V = sk.V; lo = V[:, 1].min(); hi = V[:, 1].max(); ph = rng.uniform(0, 6, 4)
    a = np.arctan2(V[:, 0], V[:, 2]); j = .5 + .5 * np.sin(a * 11 + ph[0]) * np.sin(a * 5 + ph[1]); j = j * .7 + .3 * (np.abs(((a * 7 + ph[2]) % 2) - 1))
    t = np.clip((hi - V[:, 1]) / (hi - lo), 0, 1)
    V[:, 1] += deep * m.k * j * t ** 5
    # Sous le genou, le drap suit le tibia : en selle, il pend au lieu de filer devant.
    knee = m.b.p("shin.L")[1]; u = np.clip((knee + .06 - V[:, 1]) / .16, 0, 1)
    for q in "LR":
        i, h = rig.index[f"DEF-thigh.{q}"], rig.index[f"DEF-shin.{q}"]; w = sk.W[:, i].copy(); sk.W[:, h] += w * u * .9; sk.W[:, i] -= w * u * .9
    return sk


def wraps(m, s, a="forearm", c="hand", t0=.05, t1=.95, turns=8, grow=.010, mat="shroud", leg=False):
    """Bandelettes : un manchon à crans en spirale."""
    f = lambda t, q: grow + .0055 * ((t * turns + q / (2 * math.pi)) % 1)
    n = turns * 4
    p = m.legging(s, a, c, t0, t1, f, mat, n=n, M=14, soft=(1, 0)) if leg else m.sleeve(s, t0, t1, f, mat, n=n, src=(a, c), M=14, soft=(1, 0))
    p.angle = 35
    m.add(p, W=(m.leg if leg else m.arm)[s])


def shoulder_candles(m, s, n=3, tall=1.0, dish=True):
    """Une soucoupe de fer rivée à l'épaule, des bougies fondues ensemble dessus."""
    b, k = m.b, m.k; g = 1 if s == "L" else -1; o = b.p(f"upper_arm.{s}") + np.array([.012 * g, .078, 0]) * k
    w = {f"shoulder__{s}": .55, f"upper_arm__{s}": .45}
    prof = [(-.050, .088), (-.030, .083), (-.008, .066), (.006, .040), (.008, .01)]
    p = loft([o + np.array([0, y * k, 0]) for y, _ in prof], Z, X, None, M=18, grow=0, mat="iron", radius=lambda t, a: k * prof[int(round(t * 4))][1] * (1 + .12 * abs(math.cos(a))), angle=60)
    m.add(p.solid(.003), **w)
    m.add(cord([o + np.array([math.sin(a) * .090, -.050, math.cos(a) * .100]) * k for a in np.linspace(0, 2 * math.pi, 25)], .0050 * k, "brass"), **w)
    for i in range(n):
        a = i * 2.2 + .6; q = o + np.array([math.cos(a) * .026 * (n > 1), .002, math.sin(a) * .034 * (n > 1)]) * k
        for c in candle(q, (.013 + .003 * (i == 0)) * k, (.050 + .030 * ((i * 2 + 1) % 3)) * k * tall, .065 * k, seed=i):
            m.add(c, **w)
    for i in range(7):    # coulures sur la soucoupe
        a = i * .9 + .3; t = np.linspace(0, 1, 6); R_ = np.interp(t, [0, .5, 1], [.030, .078, .092]); Y = np.interp(t, [0, .5, 1], [.010, -.012, -.050 - .03 * (i % 3)])
        m.add(wax(N.strand(o + np.stack([np.sin(a) * R_, Y, np.cos(a) * R_ * 1.08], 1) * k, .0085 * k, "cire", lambda u: 1 if u < .8 else 1.3, .8, sides=5), .15), **w)


def skin_head(m):
    p = m.flesh(lambda n: n in ("head", "neck"), "wax_skin"); b, k = m.b, m.k
    # Sous le masque, les paupières sont ôtées : elles perceraient la cire.
    eye = np.array([b.V[[q[0] for f in b.faces[f"helper-{s}-eye"] for q in f]].mean(0) for s in "lr"])
    keep = [i for i, f in enumerate(p.F) if np.linalg.norm(p.V[f].mean(0) - eye, axis=1).min() > .030 * k]
    p.F, p.UV = [p.F[i] for i in keep], [p.UV[i] for i in keep]


def fighter(name, body, kind="veilleur", helm=True, seed=3, candles=1):
    """Veilleur (éteignoir et couvercle), archer aux côtes, ou Grande Veilleuse (capitaine)."""
    m = Mort(body); b, k = m.b, m.k; captain, bow = kind == "garde", kind == "arc"
    waist = b.p("spine.001")[1] - .006
    skin_head(m)
    n0 = len(m.parts)
    coarse(hauberk, m, "shroud" if bow else "cloth", grow=.014)
    t = over(m.parts[n0:n0 + 1])
    tatter(m, m.skirt(waist, b.p("foot.L")[1] + (.10 if not captain else .02), .012, "shroud", flare=.07, depth=.020, folds=9), seed + 5, .16)
    tatter(m, m.skirt(waist, b.p("shin.L")[1] - (.04 if not captain else .16), .024, "cloth", flare=.10, depth=.018, folds=7), seed, .20)
    sleeves(m, "cloth2" if not bow else "shroud", t1=.72, grow=.012)
    m.belt(waist + .006, .034, "leather_dark", h=.038, buckle="iron")
    ribs(m, t, "iron" if not captain else "brass", 5 if not bow else 4, .0085 if not bow else .0065)
    if helm:
        hood(m, "cloth" if not captain else "cloth2", point=False, grow=.016)
        mask(m, "cire" if not captain else "brass", seed, smile=.3 if captain else 0)
        mantle(m, over(m.parts[n0:]), seed=seed, wide=1.0 if not bow else .8, drip=1.25 if captain else 1)
        crown(m, 9 if captain else 7 if not bow else 3, 1.9 if captain else 1.15 if not bow else .8, bars=not bow, mat="iron" if not captain else "brass")
    else:
        mask(m, "cire" if not captain else "brass", seed, smile=.3 if captain else 0)
        mantle(m, t, seed=seed, wide=1.0 if not bow else .85)
        melted(m, seed, 1.5 if body.startswith("morte") else 1.0, .055)
    if captain:
        cape(m)
    for s in "LR":
        wraps(m, s)
        wraps(m, s, "shin", "foot", .05, .92, 8, .012, leg=True)
        if captain or not bow and s == "L":
            shoulder_candles(m, s, 3 if captain else candles, 1.35 if captain else 1.0)
        m.boots(s, "leather_dark", tall=.18)
    if not bow:
        bracers(m, "iron", "brass" if captain else "iron", .30, .86, .018)
    else:
        quiver(m, "leather_dark")
    hands(m, "wax_skin", 0)
    trousers(m, "leather_dark", grow=.008)
    m.write(name)


def folk(name, body, kind="robe", hood_=True, seed=3, old=False):
    """Gens de Mille-Veilles : longs linceuls, voiles, tabliers ; la bougie se porte à même la tête."""
    m = Mort(body); b, k = m.b, m.k; lady = body.startswith("morte")
    waist = b.p("spine.001")[1] + (.02 if lady else -.002)
    skin_head(m); n0 = len(m.parts)
    top = hauberk(m, "cloth" if kind != "forge" else "shroud", grow=.014)
    t = over(m.parts[n0:n0 + 1])
    sk = tatter(m, m.skirt(waist, b.p("foot.L")[1] + (.03 if kind == "robe" else .16), .016, "cloth", flare=.10, depth=.022, folds=8, slits=False, n=18), seed, .10)
    if kind == "forge":
        apron(m, top, sk, "leather_dark", .15, b.p("neck")[1] - .07)
    if kind == "porteur":
        apron(m, top, sk, "shroud", .14, b.p("neck")[1] - .09)
    m.belt(waist, .026, "leather_dark", h=.030, buckle="iron")
    sleeves(m, "cloth2", fore="cloth2" if kind == "robe" else None, grow=.014)
    if kind != "robe":
        for s in "LR":
            wraps(m, s)
    if hood_:
        hood(m, "cloth2" if not lady else "shroud", point=not lady, grow=.014)
        mask(m, "cire", seed, gold=seed % 2 == 0, smile=.5 if lady else .1)
        c, rx, rz, tp = E.head_axes(m)
        for i in range(5 if old else 3):    # les bougies tiennent sur la capuche, dans leur propre cire
            a = i * 2.3; p = np.array([math.sin(a) * .030, 0, math.cos(a) * .030 - .005]) * k * (i > 0)
            for q in candle(np.array([p[0], tp + (.010 - .012 * (i > 0)) * k, c[2] + p[2]]), (.016 - .002 * i) * k, (.060 - .009 * i + .03 * old) * k, .075 * k, seed=i):
                m.add(q, head=1)
        for i in range(9):
            a = i * .7; q = np.linspace(0, 1, 6); R_ = (.022 + .060 * q) * k; Y = tp + (.014 - .002 * q - .050 * q ** 2.4 * (1 + .5 * (i % 3))) * k
            m.add(wax(N.strand(np.stack([np.sin(a) * R_, Y, c[2] + np.cos(a) * R_ * 1.15], 1), .010 * k, "cire", lambda u: 1 if u < .8 else 1.3, .8, sides=5), .45, (0, tp + .03, c[2]), reach=.05), head=1)
    else:
        mask(m, "cire", seed, gold=seed % 2 == 0, smile=.5 if lady else .1)
        melted(m, seed, 1.8 if lady else 1.0)
    mantle(m, over(m.parts[n0:n0 + 1]), wide=.78, seed=seed, drip=.8)
    for s in "LR":
        m.boots(s, "leather_dark", tall=.25)
    hands(m, "wax_skin")
    m.write(name)


def bougeon(name, body, seed=3, h=.20):
    """Bougeon : un bout de chandelle qui marche. Ils poussent, puis on leur coud un linceul."""
    m = Mort(body); b, k = m.b, m.k; n = b.p("neck"); c, rx, rz, top = E.head_axes(m); rng = np.random.default_rng(seed)
    n0 = len(m.parts)
    hauberk(m, "cloth", grow=.018); t = over(m.parts[n0:n0 + 1])
    waist = b.p("spine.001")[1]
    tatter(m, m.skirt(waist + .02, b.p("foot.L")[1] + .05, .022, "cloth", flare=.09, depth=.018, folds=7, slits=False), seed, .14)
    sleeves(m, "cloth", fore="cloth", grow=.016)
    # La tête : un gros cierge court, qui a déjà coulé.
    y0, y1 = n[1] - .010, top + h * .30; R0 = .094; zc = (c[2] + n[2]) / 2 + .006
    ph = rng.uniform(0, 6, 4); D = [(rng.uniform(0, 6.28), rng.uniform(.25, .85), rng.uniform(.10, .2)) for _ in range(15)]
    def rad(t_, a):
        r = R0 * (1.10 - .18 * t_ + .30 * math.exp(-t_ / .08)) * (1 + .03 * math.sin(a * 3 + ph[0]))
        for d, L, w in D:
            x = abs((a - d + math.pi) % (2 * math.pi) - math.pi)
            if x < .6 and math.cos(d) < .93:
                r += .014 * math.exp(-(x / w) ** 2) / (1 + math.exp(-(t_ - (1 - L)) / .03))
        return r * (1 - .10 * max(0, (t_ - .93) / .07) ** 2)
    rows = 30
    head = loft([(0, y0 + (y1 - y0) * t_, zc) for t_ in np.linspace(0, 1, rows)], Z, X, None, M=44, grow=0, radius=rad, angle=180)
    th = np.tile(np.arange(44) * 2 * math.pi / 44, rows); head.V[:, 1] += np.repeat(np.linspace(0, 1, rows) ** 3, 44) * .012 * np.sin(th * 2 + ph[1])
    wick = np.array([0, y1 - .006, zc]); fy = y0 + (y1 - y0) * .46
    # Les yeux : deux trous ronds ; la bouche, une petite fente étonnée.
    for s in (1, -1):
        d = np.hypot(head.V[:, 0] - s * .034, (head.V[:, 1] - fy) * .85); f_ = head.V[:, 2] > zc
        head.V[:, 2] -= .010 * np.clip(1 - (d / .019) ** 2, 0, 1) * f_
    wax(head, .8, wick, reach=.07); head.ao = np.clip(.72 + .28 * np.repeat(np.linspace(0, 1, rows), 44), .4, 1); m.add(head, head=1)
    cap = loft([(0, y1 - .004 - .0002 * i, zc) for i in range(4)], Z, X, None, M=44, grow=0, radius=lambda t_, a: rad(1, a) * (1.0 - .32 * round(t_ * 3)), angle=180)
    if cap.face_normals()[44][1] < 0:
        cap.F = [f[::-1] for f in cap.F]
    m.add(wax(cap, 1.1), head=1); m.add(flame(wick, h * .9), head=1)
    hz = lambda x, y: zc + math.sqrt(max(1e-6, (R0 * 1.03) ** 2 - x * x))
    for s in (1, -1):
        x = s * .034
        m.add(ball((x, fy, hz(x, fy) - .007), (.0190, .0235, .008), "dark", 6, 12), head=1); m.add(ball((x, fy - .002, hz(x, fy) + .000), (.0085, .0110, .005), "cold", 5, 8), head=1)
    m.add(ball((0, fy - .040, hz(0, 0) - .003), (.0085 if seed % 2 else .014, .0095 if seed % 2 else .0055, .006), "dark", 5, 10), head=1)
    mantle(m, t, wide=.98, seed=seed, drip=.7)
    hands(m, "wax_skin", .004)
    for s in "LR":
        m.boots(s, "leather_dark", tall=.3)
    m.write(name)


def arms():
    """Éteignoir de guerre, grande faux, arc de côtes, lance-cierge, couvercle de cercueil."""
    W = {}
    shaft = lambda a, c, r=.014, mat="wood_dark": loft([(0, y, 0) for y in np.linspace(a, c, 8)], X, Z, None, M=10, radius=lambda t, q: r, grow=0, mat=mat)
    def cone(y, z0, z1, R, mat="iron"):
        """Cornet couché, pointe vers l'avant."""
        prof = [(0, 1.0), (.04, 1.08), (.10, 1.0), (.35, .70), (.65, .38), (.88, .16), (1.0, .01)]
        p = loft([(0, y, z0 + (z1 - z0) * t) for t, _ in prof], X, U, None, M=16, grow=0, mat=mat, radius=lambda t, a: R * prof[int(round(t * 6))][1], angle=50)
        return [p.solid(.003), cord([(R * 1.05 * math.cos(a), y + R * 1.05 * math.sin(a), z0) for a in np.linspace(0, 2 * math.pi, 21)], R * .13, mat), cord([(R * .74 * math.cos(a), y + R * .74 * math.sin(a), z0 + (z1 - z0) * .33) for a in np.linspace(0, 2 * math.pi, 21)], R * .08, "brass")]
    W["eteignoir"] = [shaft(-.15, .62, .0135), grip(-.13, .10, .0175), ball((0, -.17, 0), (.022, .028, .022), "iron", 6, 10), cord([(0, .12, 0), (0, .145, 0)], .022, "brass", 10), cord([(0, .30, 0), (0, .315, 0)], .019, "iron", 10)] + cone(.60, -.060, .190, .062)
    W["eteignoir"] += [box((0, .60, -.02), (.040, .060, .050), "iron", bevel=.25), blade([(.62, -.014, .014), (.68, -.010, .010), (.75, -.001, .001)], .008, "blade_dark")] + [wax(N.strand(np.array([[x, .565 - q * L, z] for q in np.linspace(0, 1, 5)]), .008, "cire", lambda t: 1 if t < .8 else 1.4, 1, 5)) for x, z, L in ((.02, .0, .10), (-.018, .03, .06), (.0, .06, .08))]
    # Faux : longue lame en croissant, tranchant vers le bas.
    t = np.linspace(0, 1, 18); cz = -.05 + .74 * t; cy = 1.16 + .17 * np.sin(t * 2.3) - .36 * t ** 2.2; w = .088 * (1 - t ** 2.6) ** .8 + .001
    d = np.stack([np.gradient(cy), np.gradient(cz)], 1); d /= np.linalg.norm(d, axis=1)[:, None]
    V = []
    for i in range(18):
        for s, x in ((.28, 0), (.16, .0055), (-.20, .0040), (-.72, 0), (-.20, -.0040), (.16, -.0055)):
            V.append((x, cy[i] + d[i, 1] * s * w[i], cz[i] - d[i, 0] * s * w[i]))
    F = [[i * 6 + j, i * 6 + (j + 1) % 6, (i + 1) * 6 + (j + 1) % 6, (i + 1) * 6 + j] for i in range(17) for j in range(6)] + [[0, 1, 2, 3, 4, 5]]
    V = np.array(V); scythe = Part(V, F, [[(V[q][2], V[q][1]) for q in f] for f in F], "blade", angle=14)
    if scythe.face_normals()[6][0] < 0:
        scythe.F = [f[::-1] for f in scythe.F]; scythe.UV = [u[::-1] for u in scythe.UV]
    bend = lambda y: .035 * math.sin((y + .5) * 2.6)
    wood = loft([(0, y, bend(y)) for y in np.linspace(-.52, 1.20, 20)], X, Z, None, M=10, radius=lambda t, q: .0165 * (1 + .05 * math.sin(t * 40)), grow=0, mat="wood_dark")
    wood.V[:, 2] -= 0
    W["faux_mort"] = [scythe, wood, cord([(0, -.04 + .008 * i, bend(-.04)) for i in range(18)], .0195, "leather_dark", 10), cord([(0, -.42 + .008 * i, bend(-.4)) for i in range(18)], .0195, "leather_dark", 10), box((0, 1.17, bend(1.17) + .012), (.044, .11, .070), "iron", bevel=.25), ball((0, -.53, bend(-.53)), (.022, .035, .022), "iron", 6, 10)]
    for i, (y, zz) in enumerate(((1.235, .020), (1.225, -.018))):
        W["faux_mort"] += candle((0, y, zz + bend(1.2)), .0125, .060 - .02 * i, .075, seed=i)
    W["faux_mort"] += [wax(N.strand(np.array([[x, 1.12 - q * L, bend(1.1) + z] for q in np.linspace(0, 1, 5)]), .009, "cire", lambda u: 1 if u < .8 else 1.4, 1, 5), .1) for x, z, L in ((.018, .01, .16), (-.018, .0, .10), (.0, -.02, .13))]
    # Arc : deux côtes de géant liées dos à dos.
    a = np.linspace(-1, 1, 37); y = .76 * np.sin(a * 1.35) / math.sin(1.35); z = .035 - .30 * np.abs(a) ** 1.9 + .10 * np.exp(-((np.abs(a) - .22) / .16) ** 2)
    L = np.stack([a * 0, y, z], 1); limb = cord(L, 1.0, "bone", sides=8)
    for i in range(37):
        limb.V[i * 8:i * 8 + 8] = L[i] + (limb.V[i * 8:i * 8 + 8] - L[i]) * np.array([1.0, 1.3, 1.3]) * (.0165 - .0105 * abs(a[i]) ** 1.3) * (1 + .05 * math.sin(i * 1.7))
    W["arc_cotes"] = [limb, grip(-.07, .07, .020), cord([L[1], L[-2]], .0018, "linen"), cord([(0, .075, L[18][2] - .0), (0, .09, L[18][2])], .022, "iron", 10), cord([(0, -.09, L[18][2]), (0, -.075, L[18][2])], .022, "iron", 10)]
    W["arc_cotes"][1].V[:, 2] += L[18][2]
    for s in (1, -1):
        W["arc_cotes"] += [wax(N.strand(np.array([L[18 + s * 5] + [x, -q * l, .012] for q in np.linspace(0, 1, 5)]), .006, "cire", lambda u: 1 if u < .8 else 1.4, 1, 5)) for x, l in ((.008, .05), (-.006, .08))]
    # Lance-cierge : la hampe est torsadée, sa garde est une coupelle où la cire brûle encore.
    tw = loft([(0, y, 0) for y in np.linspace(.20, 1.95, 60)], X, Z, None, M=12, grow=0, angle=70, radius=lambda t, q: (.021 - .007 * t) * (1 + .16 * math.sin(q * 3 + t * 46)))
    W["lance_cierge"] = [shaft(-.70, .24, .0165), grip(-.12, .10, .0205), ball((0, -.72, 0), (.022, .030, .022), "iron", 6, 10), wax(tw, .25, (0, .2, 0), reach=.3)]
    cup = [(.13, .030), (.150, .075), (.185, .098), (.190, .090), (.165, .050), (.160, .01)]
    W["lance_cierge"] += [loft([(0, y_, 0) for y_, _ in [(c_[0] + 1e-5 * i, 0) for i, c_ in enumerate(cup)]], X, Z, None, M=20, grow=0, mat="iron", radius=lambda t, q: cup[int(round(t * 5))][1], angle=50)]
    for i in range(3):
        an = i * 2.1 + .8; W["lance_cierge"] += candle((math.sin(an) * .060, .165, math.cos(an) * .060), .0115, .045 + .015 * i, .065, seed=i)
    W["lance_cierge"] += [blade([(1.94, -.010, .010), (2.02, -.030, .030), (2.14, -.019, .019), (2.34, -.001, .001)], .010, "blade_dark"), ball((0, 1.95, 0), (.024, .034, .024), "iron", 6, 10)]
    # Bouclier : un couvercle de cercueil, cerclé, scellé de cire rouge.
    hw = lambda y_: np.interp(y_, [-.56, .20, .48], [.135, .235, .140]); zf = lambda x, y_: .050 - .9 * x * x - .05 * y_ * y_
    parts = []; ys = np.array([-.56, -.40, -.20, 0, .20, .34, .48])
    for i in range(5):    # planches
        x0, x1 = -1 + .4 * i + .012, -1 + .4 * (i + 1) - .012
        V = np.array([(x * hw(y_), y_, zf(x * hw(y_), y_) + (0 if e else .010)) for y_ in ys for x, e in ((x0, 1), (x0 + .03, 0), (x1 - .03, 0), (x1, 1))])
        F = [[r_ * 4 + j, r_ * 4 + j + 1, (r_ + 1) * 4 + j + 1, (r_ + 1) * 4 + j] for r_ in range(6) for j in range(3)]
        p = Part(V, F, [[(V[q][0] + i * .13, V[q][1]) for q in f] for f in F], "wood_dark", angle=30)
        if p.face_normals()[7][2] < 0:
            p.F = [f[::-1] for f in p.F]; p.UV = [u[::-1] for u in p.UV]
        parts.append(p)
    rim = [(s * hw(y_), y_) for s, seq in ((1, ys), (-1, ys[::-1])) for y_ in seq]; rim.append(rim[0]); dense = []
    for p, q in zip(rim[:-1], rim[1:]):
        dense += [np.array(p) + (np.array(q) - np.array(p)) * u for u in np.linspace(0, 1, 5)[:-1]]
    dense.append(dense[0]); parts.append(cord([(x, y_, zf(x, y_) + .002) for x, y_ in dense], .0130, "iron", 7))
    for y_ in (-.34, .20):
        w_ = hw(y_); parts.append(cord([(x, y_, zf(x, y_) + .012) for x in np.linspace(-w_, w_, 13)], .0105, "iron", 6)); parts += [ball((x, y_, zf(x, y_) + .022), [.011] * 3, "brass", 4, 6) for x in (-w_ * .75, -w_ * .38, w_ * .38, w_ * .75)]
    seal = loft([(0, -.06, zf(0, 0) + .008 + z_) for z_ in (0, .014, .022, .0225, .017, .0171)], X, U, None, M=28, grow=0, radius=lambda t, q: [.098, .096, .084, .066, .060, .002][int(round(t * 5))] * (1 + .09 * math.sin(q * 5 + 1) * (t < .5)), angle=60)
    parts.append(wax(seal, 0, None, "cire_rouge")); parts.append(applique(None, parts[-1:], "bougie", (0, -.06), .050))
    for i in range(7):
        x = -.11 + .037 * i; l = .07 + .10 * ((i * 3) % 5) / 4; parts.append(wax(N.strand(np.array([[x, .478 - q * l, zf(x, .478 - q * l) + .012] for q in np.linspace(0, 1, 7)]), .0115, "cire", lambda u: 1 if u < .8 else 1.35, .8, 6), .5, (0, .5, .05), reach=.07))
    for i, x in enumerate((-.075, .0, .070)):
        parts += candle((x, .482, zf(x, .48) - .004), .0145, (.035, .070, .045)[i], .070, seed=i)
    V = np.array([(x * hw(y_), y_, zf(x * hw(y_), y_) - .012) for y_ in ys for x in np.linspace(-1, 1, 7)]); F = [[r_ * 7 + j, (r_ + 1) * 7 + j, (r_ + 1) * 7 + j + 1, r_ * 7 + j + 1] for r_ in range(6) for j in range(6)]
    back = Part(V, F, [[(V[q][0], V[q][1]) for q in f] for f in F], "wood_dark", angle=60)
    if back.face_normals()[10][2] > 0:
        back.F = [f[::-1] for f in back.F]; back.UV = [u[::-1] for u in back.UV]
    parts.append(back)
    for y_ in (-.12, .14):
        parts.append(cord([(x, y_, -.018) for x in np.linspace(-.19, .19, 7)], .012, "iron", 6))
    parts += [cord([(x, y_, -.022 - .052 * math.sin((y_ + .12) / .26 * math.pi)) for y_ in np.linspace(-.12, .14, 9)], .012, "leather_dark", 6) for x in (-.06, .06)]
    W["couvercle"] = parts
    for name, ps in W.items():
        for p in ps:
            p.W = np.zeros((len(p.V), 1)) + 1
        export_static(OUT + "../weapons/" + name + ".glb", ps)


def bridle():
    """Chanfrein de fer du cheval de cire et ses bougies entre les oreilles (repère de la tête : voir build_horse.py)."""
    c_, s_ = math.cos(.98), math.sin(.98)
    o, d, u = np.array([0, 1.90, .94]), np.array([0, -s_, c_]), np.array([0, c_, s_])
    at = lambda f, h=0, x=0: o + d * f + u * h + np.array([x, 0, 0])
    fs = np.array([-.03, .03, .10, .18, .28, .38, .47]); hs = np.array([.120, .126, .116, .098, .076, .064, .056]); ws = np.array([.050, .070, .066, .050, .040, .034, .018])
    V = np.array([at(f, h - .55 * w * abs(t) ** 2.2, t * w) for f, h, w in zip(fs, hs, ws) for t in np.linspace(-1, 1, 7)])
    F = [[i * 7 + j, i * 7 + j + 1, (i + 1) * 7 + j + 1, (i + 1) * 7 + j] for i in range(6) for j in range(6)]
    p = Part(V, F, [[(V[q][0], fs[q // 7]) for q in f] for f in F], "iron", angle=60)
    if p.face_normals()[15] @ u < 0:
        p.F = [f[::-1] for f in p.F]; p.UV = [g[::-1] for g in p.UV]
    parts = [p] + [cord([V[i * 7 + j] for i in range(7)], .006, "brass") for j in (0, 6)]
    top = np.array([0, 2.045, .945])
    for i, (x, z, h) in enumerate(((0, 0, .17), (.045, -.02, .11), (-.045, -.01, .13), (.02, -.075, .14), (-.03, -.09, .09), (.0, -.15, .12), (.01, -.23, .09))):
        parts += candle(top + [x, -.035 - .10 * abs(z), z], .021 - .002 * (i > 2), h, .125 if i < 3 else .10, sides=10, seed=i, drips=4)
    for i in range(12):    # cire tombée sur le front et les joues
        a = i / 11 * 2 - 1; L = .10 + .14 * ((i * 5) % 7) / 6; q = np.linspace(0, 1, 7)
        P = np.array([at(-.02 + L * t * (1 - .4 * abs(a)), .128 - .10 * abs(a) ** 1.6 - .10 * t * abs(a), a * (.055 + .030 * t)) for t in q])
        parts.append(wax(N.strand(P, .012, "cire", lambda t: 1 if t < .8 else 1.3, .8, 6), .5, top, reach=.12))
    for p in parts:
        p.W = np.zeros((len(p.V), 1)) + 1
    export_static(OUT + "../weapons/cierges_cheval.glb", parts)


def emblem():
    """Emblème : une bougie qui coule, sa flamme, et sept rayons."""
    from PIL import Image
    n = 2048
    y, x = np.mgrid[0:n, 0:n] / (n / 2) - 1; y = -y
    top = .02 + .05 * np.cos(x * 16)
    body = (np.abs(x) < .24) & (y < top) & (y > -.72)
    for cx, L, w in ((-.27, .55, .075), (.27, .36, .075), (-.10, .0, .0), (.16, .70, .0)):
        body |= (np.abs(x - cx) < w) & (y < -.02) & (y > -L) | (np.hypot(x - cx, y + L) < w * 1.25)
    for cx, L in ((-.07, .34), (.10, .50)):
        body &= ~((np.abs(np.abs(x - cx) - .055) < .012) & (y < top - .04) & (y > -L) | (np.abs(np.hypot(x - cx, y + L) - .055) < .012) & (y < -L))
    foot = ((x / .52) ** 2 + ((y + .76) / .10) ** 2 < 1)
    q = np.clip((y - .07) / .52, 0, 1); fl = (np.abs(x - .03 * np.sin(q * 5)) < .155 * np.sin(q ** .62 * np.pi) ** .9 * (1 - .3 * q) * 1.15) & (y > .07) & (y < .59)
    q2 = np.clip((y - .12) / .24, 0, 1); fl &= ~((np.abs(x) < .06 * np.sin(q2 ** .7 * np.pi)) & (y > .12) & (y < .36))
    r, a = np.hypot(x, y - .30), np.arctan2(x, y - .30); ray = np.zeros_like(body)
    for i in range(7):
        b = (i - 3) * .52; ray |= (np.abs((a - b + np.pi) % (2 * np.pi) - np.pi) * r < .032 * (1.5 - r)) & (r > .42) & (r < (.66 if i % 2 else .60))
    im_ = Image.fromarray(((body | foot | fl | ray) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS)
    im = Image.new("RGBA", (512, 512), (255, 255, 255, 0)); im.putalpha(im_)
    im.save(OUT + "../textures/embleme_bougie.png")


MORTS = {
    "embleme": emblem, "armes": arms, "bride": bridle,
    "mort_veilleur": lambda: fighter("mort_veilleur", "mort_a"), "mort_veilleur_b": lambda: fighter("mort_veilleur_b", "morte_b", seed=4, candles=2), "mort_veilleur_c": lambda: fighter("mort_veilleur_c", "mort_b", helm=False, seed=5, candles=3), "mort_veilleur_d": lambda: fighter("mort_veilleur_d", "mort_b", seed=8),
    "mort_archer": lambda: fighter("mort_archer", "morte_a", "arc", seed=4), "mort_archer_b": lambda: fighter("mort_archer_b", "mort_b", "arc", helm=False, seed=6), "mort_archer_c": lambda: fighter("mort_archer_c", "morte_b", "arc", helm=False, seed=7),
    "mort_garde": lambda: fighter("mort_garde", "morte_b", "garde", seed=9), "mort_garde_nu": lambda: fighter("mort_garde_nu", "morte_b", "garde", helm=False, seed=9),
    "mort_marchande": lambda: folk("mort_marchande", "morte_a", seed=4), "mort_ancien": lambda: folk("mort_ancien", "mort_old", seed=6, old=True), "mort_forgeron": lambda: folk("mort_forgeron", "mort_a", "forge", hood_=False, seed=5),
    "mort_porteur": lambda: folk("mort_porteur", "mort_b", "porteur", seed=7), "mort_porteuse": lambda: folk("mort_porteuse", "morte_b", "porteur", hood_=False, seed=8),
    "mort_bougeon": lambda: bougeon("mort_bougeon", "bougeon_boy", 3), "mort_bougeon_b": lambda: bougeon("mort_bougeon_b", "bougeon_girl", 4, .15),
}
if __name__ == "__main__":
    for n in sys.argv[1:] or MORTS:
        MORTS[n]()
