"""Personnages et armes des morts-vivants (Gauche). Usage : ~/bl/bin/python tools/build_undead_folk.py [nom…]
De vrais morts (Paul, 2027-01-02 : « on dirait des bougies » pour la première version, en cire) : crâne aux orbites où luit un regard froid, côtes à l'air sur un corps desséché, os des bras et des mains, drap et fer mangés par la terre."""
import build_dwarf_folk as N
import build_elf_folk as E
import heroique as H
from build_dwarf_folk import *
import fantasykit as K
from build_characters import _kin
from skimage.measure import marching_cubes
from scipy.ndimage import map_coordinates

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
    def __init__(self, body, hero=None):
        super().__init__(body, hero)
        self.k = .74 if "bougeon" in body else BODIES[body][0] / 1.8


def carved(f, lo, hi, step, mat, at=(0, 0, 0), k=1.0, dark=(), frame=None, tone=1.0):
    """Maille la surface f = 0 (symétrique en x) en une pièce : creux sombres. `dark` : [(centre, rayon)…] noircis."""
    lo, hi = np.array(lo, float), np.array(hi, float)
    G = np.stack(np.meshgrid(*[np.arange(lo[i], hi[i] + step, step) for i in range(3)], indexing="ij"), -1)
    D = f(np.abs(G) * [1, 0, 0] + G * [0, 1, 1], G)
    v, tri, _, _ = marching_cubes(D, 0, spacing=(step,) * 3); v = v + lo
    pick = lambda A: map_coordinates(A, ((v - lo) / step).T, order=1, mode="nearest")
    g = np.stack([pick(x) for x in np.gradient(D, step)], 1)
    T = v[tri]; bad = (np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]) * g[tri].mean(1)).sum(1) < 0
    tri[bad] = tri[bad][:, [0, 2, 1]]
    cav = np.clip((pick(gaussian_filter(D, 2.0)) - pick(D)) / step, -1.5, 1.5)
    ao = tone * np.clip(.86 + .55 * cav, .2, 1.0)
    for c, r in dark:
        ao *= 1 - .94 * np.exp(-(np.linalg.norm((np.abs(v) * [1, 0, 0] + v * [0, 1, 1] - np.array(c)) / np.array(r), axis=1)) ** 4)
    V = v * k if frame is None else frame(v)
    p = Part(V + np.array(at), [list(map(int, t)) for t in tri], [[(float(v[i][0] + v[i][2]), float(v[i][1])) for i in t] for t in tri], mat, angle=180)
    p.ao = np.clip(ao, .04, 1)
    return p


def crane(m, seed=1, gape=.0, mat="old_bone", gold=False, eye="cold"):
    """Crâne : voûte fêlée, arcades, orbites creuses, nez ouvert, dents une à une, mâchoire à part."""
    k = m.k * 1.04; b = m.b; c, rx, rz, top = E.head_axes(m); rng = np.random.default_rng(seed)
    e = np.array([b.V[[q[0] for f in b.faces[f"helper-{s}-eye"] for q in f]].mean(0) for s in "lr"])
    o = np.array([0, e[0][1], c[2]]); big = 1.16 if "bougeon" in m.__dict__.get("kind", "") else 1.0
    C, Q = K.capsule, K.ball
    a0 = rng.uniform(-.5, .5)
    def f(P, G):
        d = Q(P, (0, .045, -.010), (.071, .079, .094))
        d = K.join(d, Q(P, (0, .040, .045), (.058, .050, .048)), .03)                       # front
        d = K.join(d, C(P, (0, -.022, .056), (0, -.054, .066), .033, .027), .018)           # maxillaire
        d = K.join(d, C(P, (.010, .0150, .089), (.050, .0125, .066), .0100, .0095), .010)   # arcade
        d = K.join(d, C(P, (.026, -.028, .078), (.060, -.022, .036), .0095, .0085), .010)   # pommette
        d = K.join(d, C(P, (.060, -.022, .036), (.066, -.012, -.012), .0060, .0070), .008)
        d = K.join(d, C(P, (0, .004, .090), (0, -.014, .101), .0075, .0055), .008)          # os du nez
        d = K.carve(d, Q(P, (.076, .006, .034), (.014, .034, .030)), .010)                  # tempe
        d = K.carve(d, Q(P, (.0315, -.0035, .092), (.0200, .0175, .040)), .005)             # orbite
        d = K.carve(d, np.minimum(Q(P, (.0065, -.031, .100), (.0075, .0135, .022)), Q(P, (.002, -.022, .104), (.0055, .012, .018))), .003)
        d = K.carve(d, Q(P, (0, -.075, .020), (.030, .028, .050)), .008)                    # palais
        # Fêlure : une ligne brisée qui descend du sommet.
        line = np.abs(G[..., 0] - .030 * a0 - .012 * np.sin(G[..., 1] * 90 + seed) - .006 * np.sin(G[..., 1] * 210)) - .0030
        crack = np.maximum(line, .062 - G[..., 1]); crack = np.maximum(crack, -G[..., 2] + .01)
        return np.maximum(d, -np.maximum(crack, -(d + .006)))
    dark = [((.0315, -.0035, .078), (.0170, .0150, .020)), ((.004, -.029, .088), (.0095, .0150, .013))]
    m.add(carved(f, (-.086, -.088, -.110), (.086, .130, .118), .0045, mat, o, k, dark), head=1)
    jaw = np.array([0, -.010 - gape * .030, -.002]); th = gape * .30
    R = np.array([[1, 0, 0], [0, math.cos(th), -math.sin(th)], [0, math.sin(th), math.cos(th)]])
    piv = np.array([0, -.022, .0])
    turn = lambda v: (((v - piv) @ R.T) + piv) * k
    def g(P, G):
        d = C(P, (.0610, -.020, -.004), (.0530, -.078, .012), .0078, .0100)
        d = K.join(d, C(P, (.0530, -.078, .012), (.0210, -.104, .070), .0110, .0115), .012)
        d = K.join(d, C(P, (.0210, -.104, .070), (0, -.106, .078), .0120, .0135), .010)
        return K.join(d, C(P, (.034, -.088, .050), (0, -.088, .074), .0062, .0075), .008)
    m.add(carved(g, (-.076, -.126, -.022), (.076, -.006, .100), .0046, mat, o, k, frame=turn, tone=.92), head=1)
    for up in (1, 0):                                                                       # dents
        n = 12
        for i in range(n):
            a = (i - (n - 1) / 2) * .205
            if rng.random() < .11:
                continue
            p = np.array([math.sin(a) * .0270, -.0735 if up else -.0790, .0610 + .0300 * math.cos(a) - .002 * (1 - up)]); s = np.array([.0036, .0078 if up else .0066, .0034]) * (1 + .15 * (abs(i - 5.5) < 1))
            q = p * k if up else turn(p[None])[0]
            m.add(ball(o + q, s * k, "brass" if gold and i in (4, 8) else "tooth", 5, 7), head=1)
    for s in (1, -1):
        z = o + np.array([s * .0305, -.0030, .0735]) * k
        m.add(ball(z, np.array([.0068, .0068, .0055]) * k, eye, 6, 10), head=1)
    return o


def vertebres(m, a, c, n, r, W):
    """Un bout de colonne : des vertèbres et leurs épines."""
    k = m.k
    for i in range(n):
        t = (i + .5) / n; p = np.array(a) * (1 - t) + np.array(c) * t
        for q, s in ((p, (r, r * .46, r * .86)), (p + [0, -.004 * k, -r * k * 1.15], (r * .30, r * .32, r * .75)), (p + [r * k * .95, 0, -r * k * .45], (r * .55, r * .24, r * .26)), (p + [-r * k * .95, 0, -r * k * .45], (r * .55, r * .24, r * .26))):
            m.add(ball(q, np.array(s) * k, "old_bone", 5, 9), **W)


def os(m, a, c, r, W, bulge=1.75, bow=(0, 0, 0), mat="old_bone"):
    """Os long : fût mince, têtes renflées."""
    a, c = np.array(a, float), np.array(c, float); t = np.linspace(0, 1, 13)
    P = a + (c - a) * t[:, None] + np.sin(t * math.pi)[:, None] * np.array(bow) * m.k
    q = cord(P, 1.0, mat, 9); f = .82 + (bulge - .82) * (np.exp(-(t / .085) ** 2) + np.exp(-((1 - t) / .085) ** 2)); f[0] *= .55; f[-1] *= .55
    for i in range(13):
        q.V[i * 9:i * 9 + 9] = P[i] + (q.V[i * 9:i * 9 + 9] - P[i]) * r * m.k * f[i]
    q.UV = [[(u + i * .01, v * 4) for u, v in f_] for i, f_ in enumerate(q.UV)]; q.angle = 180
    m.add(q, **W)


def chair(m, test, thin, mat="dry"):
    """Le corps desséché : la peau rentrée de `thin(points)` mètres, collée aux os."""
    p = m.flesh(test, mat); p.V = p.V - p.vertex_normals() * thin(p.V)[:, None]
    return p


def bras(m, s, dried=False):
    """Bras et main : os nus, ou chair séchée sur l'avant-bras."""
    b, k = m.b, m.k; S, L, H = b.p(f"upper_arm.{s}"), b.p(f"forearm.{s}"), b.p(f"hand.{s}"); g = 1 if s == "L" else -1
    os(m, S, L, .0125, {f"upper_arm__{s}": 1}, 1.9); W = {f"forearm__{s}": 1}
    m.add(ball(S, np.array([.026, .025, .025]) * k, "old_bone", 7, 10), **{f"upper_arm__{s}": .6, f"shoulder__{s}": .4})
    m.add(ball(L, np.array([.019, .018, .020]) * k, "old_bone", 7, 10), **{f"forearm__{s}": .6, f"upper_arm__{s}": .4})
    for o, r in ((np.array([0, .010, .010]), .0088), (np.array([0, -.010, -.008]), .0076)):
        os(m, L + o * k, H + o * k * .8, r, W, 1.6, (0, o[1] * .5, o[2] * .5))
    if dried:
        chair(m, lambda n: n == f"forearm.{s}" or n == f"upper_arm.{s}", lambda V: np.full(len(V), .011 * k))
    for i, f in enumerate(("index", "middle", "ring", "pinky", "thumb")):
        pre = "thumb" if f == "thumb" else f"f_{f}"; J = [b.p(f"{pre}.0{q}.{s}") for q in (1, 2, 3)]; J.append(J[2] + (J[2] - J[1]) * .85)
        os(m, H * .75 + J[0] * .25, J[0], .0056, {f"hand__{s}": 1}, 1.4)
        for q in range(3):
            os(m, J[q], J[q + 1], .0056 - .0007 * q, {f"{pre}__0{q + 1}__{s}": 1}, 1.5)
    for i in range(5):
        m.add(ball(H + np.array([g * (.006 + .006 * (i % 2)), .002, -.016 + .008 * i]) * k, np.array([.008, .0065, .007]) * k, "old_bone", 5, 7), **{f"hand__{s}": 1})


def jambe(m, s):
    b = m.b; T, S, F_ = b.p(f"thigh.{s}"), b.p(f"shin.{s}"), b.p(f"foot.{s}")
    os(m, T, S, .0165, {f"thigh__{s}": 1}, 1.8); m.add(ball(S + np.array([0, .004, .020]) * m.k, np.array([.018, .021, .012]) * m.k, "old_bone", 6, 9), **{f"shin__{s}": .6, f"thigh__{s}": .4})
    os(m, S, F_, .0140, {f"shin__{s}": 1}, 1.7); g = 1 if s == "L" else -1
    os(m, S + np.array([.022 * g, -.02, -.012]) * m.k, F_ + np.array([.018 * g, 0, -.006]) * m.k, .0066, {f"shin__{s}": 1}, 1.5)


def torse(m):
    """Tronc : peau noire et sèche collée au fond, cage de côtes, clavicules, colonne qui descend dans le bassin."""
    b, k = m.b, m.k; body = m.flesh(lambda n: n.startswith(("spine", "hips", "shoulder", "neck")), "dry"); m.parts.pop(); t = over([body])
    lo, hi = b.p("spine.001")[1], b.p("spine.003")[1]
    belly = lambda V: k * (.032 + .036 * np.clip((hi - V[:, 1]) / (hi - lo), 0, 1) ** .8 * np.clip((V[:, 2] - b.p("spine.002")[2] + .05) / .08, .15, 1))
    chair(m, lambda n: n.startswith(("spine", "hips", "shoulder")), belly)
    ribs(m, t, "old_bone", 7, .0105, .003)
    for g, s in ((1, "L"), (-1, "R")):
        n_ = b.p("neck") + np.array([.014 * g, -.022, .040]) * k; e = b.p(f"upper_arm.{s}") + np.array([-.006 * g, .030, .012]) * k
        os(m, n_, e, .0080, {f"shoulder__{s}": .6, "spine__003": .4}, 1.5, (0, .008, .012))
    vertebres(m, b.p("neck") + np.array([0, -.03, -.004]) * k, b.p("head") + np.array([0, .035, .0]) * k, 6, .0215, {"neck": .7, "head": .3})
    z = np.array([0, 0, .030]) * k
    vertebres(m, b.p("hips") + z, b.p("spine.002") + z * .6, 5, .027, {"spine__001": .6, "hips": .4})
    return t


def troue(p, seed, much=.35, size=.05, keep=None):
    """Mange un tissu : des trous aux bords nets, taillés au travers des mailles. `keep(points)` : 1 là où il doit tenir."""
    rng = np.random.default_rng(seed); ph = rng.uniform(0, 6.28, 9); D = norm(rng.normal(size=(9, 3)))
    n = sum(np.sin((p.V @ D[i]) * (6.28 / size) * (.45 + .25 * i) + ph[i]) / (1 + .22 * i) for i in range(9)) / 2.4
    n = n + rng.normal(0, .10, len(n)) - (0 if keep is None else 3 * keep(p.V)); n = n - np.quantile(n, 1 - much) + 1e-9
    V, W, ao = list(p.V), None if p.W is None else list(p.W), None if p.ao is None else list(np.broadcast_to(p.ao, (len(p.V),))); new = {}
    def cut(a, b):
        q = (min(a, b), max(a, b))
        if q not in new:
            t = n[q[0]] / (n[q[0]] - n[q[1]]); new[q] = len(V); V.append(p.V[q[0]] * (1 - t) + p.V[q[1]] * t)
            if W is not None:
                W.append(p.W[q[0]] * (1 - t) + p.W[q[1]] * t)
            if ao is not None:
                ao.append(ao[q[0]] * (1 - t) + ao[q[1]] * t)
        return new[q]
    F, UV = [], []
    for f, u in zip(p.F, p.UV):
        if all(n[i] < 0 for i in f):
            F.append(f); UV.append(u); continue
        if all(n[i] >= 0 for i in f):
            continue
        g, h = [], []
        for i in range(len(f)):
            a, b = f[i], f[(i + 1) % len(f)]; ua, ub = np.array(u[i]), np.array(u[(i + 1) % len(f)])
            if n[a] < 0:
                g.append(a); h.append(tuple(ua))
            if (n[a] < 0) != (n[b] < 0):
                t = n[a] / (n[a] - n[b]); g.append(cut(a, b)); h.append(tuple(ua * (1 - t) + ub * t))
        if len(g) > 2:
            F.append(g); UV.append(h)
    p.V, p.F, p.UV = np.array(V), F, UV
    if W is not None:
        p.W = np.array(W)
    if ao is not None:
        p.ao = np.array(ao)
    return p


def heaume(m, seed=0, horns=False):
    """Casque de fosse : calotte rouillée, cercle, nasal, une brèche."""
    k = m.k; prof = [(.022, 1.04), (.050, 1.04), (.075, 1.00), (.100, .88), (.118, .68), (.130, .42), (.137, .06)]
    p, c, R, ring = skull(m, prof, "rust", grow=.010, M_=32)
    cc = p.V[p.F].mean(1) if all(len(f) == 4 for f in p.F) else np.array([p.V[f].mean(0) for f in p.F])
    g = np.linalg.norm((cc - (c + np.array([(-1) ** seed * .070, .085, .035]) * k)) / k, axis=1); ok = [i for i in range(len(p.F)) if g[i] > .027]
    p.F, p.UV = [p.F[i] for i in ok], [p.UV[i] for i in ok]
    at = lambda a, y, e=0.0: np.array([math.sin(a) * (R(0, a) + e), c[1] + y * k, c[2] + math.cos(a) * (R(0, a) + e)])
    for y, r in ((.026, .0115), (.050, .0070)):
        m.add(cord([at(a, y, .002) for a in np.linspace(0, 2 * math.pi, 41)], r * k, "rust"), head=1)
    nose = [at(0, y, .004 + .006 * (y < .0)) for y in (.05, .02, -.01, -.035)]; q = cord(nose, 1.0, "rust", 6)
    for i, w in enumerate((.010, .012, .011, .007)):
        q.V[i * 6:i * 6 + 6] = nose[i] + (q.V[i * 6:i * 6 + 6] - nose[i]) * np.array([w, w, .004]) * k
    m.add(q, head=1)
    for i in range(9):
        m.add(ball(at(i * .698 + .35, .038, .004), [.0085 * k] * 3, "iron", 5, 8), head=1)
    return at


def couronne(m, grand=True):
    """Couronne de la Grande Veilleuse : un cercle noirci, des lames hautes, des pierres froides."""
    k = m.k; c, rx, rz, top = E.head_axes(m); R = lambda a, e: 1 / math.sqrt((math.sin(a) / (rx + .012 + e)) ** 2 + (math.cos(a) / (rz + .012 + e)) ** 2)
    at = lambda a, y, e=0.0: np.array([math.sin(a) * R(a, e), c[1] + y * k, c[2] + math.cos(a) * R(a, e)])
    for y, r in ((.052, .0095), (.074, .0070)):
        m.add(cord([at(a, y) for a in np.linspace(0, 2 * math.pi, 41)], r * k, "brass"), head=1)
    n = 11
    for i in range(n):
        a = i * 2 * math.pi / n; h = (.105 + .075 * (math.cos(a) * .5 + .5) ** 2 + .018 * (i % 2)) * k; P = [at(a, .056 + (h / k) * t, .004 + .020 * t ** 1.6) for t in np.linspace(0, 1, 7)]; q = cord(P, 1.0, "brass", 6)
        for j in range(7):
            t = j / 6; w = .0200 * (1 - t) ** .7 * (1 + .5 * math.sin(t * 5)) + .0008
            o = np.array([math.cos(a), 0, -math.sin(a)]); d = q.V[j * 6:j * 6 + 6] - P[j]
            q.V[j * 6:j * 6 + 6] = P[j] + (np.outer(d @ o, o) * w + (d - np.outer(d @ o, o)) * .0032) * k
        m.add(q, head=1)
        if i % 2 == 0:
            m.add(ball(at(a, .063, .007), np.array([.0120, .0150, .0100]) * k, "cold" if i == 0 else "dark", 6, 8), head=1)


def meches(m, seed=2, long=1.0, n=44, mat="hair_grey", bald=.15):
    """Ce qui reste de cheveux : des mèches longues et rares collées au crâne."""
    k = m.k; c, rx, rz, top = E.head_axes(m); rng = np.random.default_rng(seed); n = int(n * 1.5)
    for i in range(n):
        a = 2 * math.pi * .15 + (i + rng.uniform(0, 1)) / n * 2 * math.pi * .70; y0 = rng.uniform(.030, max(.045, .125 - bald * .15)); end = y0 - rng.uniform(.10, .24) * long; L = []
        for y in np.linspace(y0, end, 11):
            r = head_hit(m, a, c[1] + max(y, -.045) * k, (.012 + .05 * max(0, -.045 - y)) * k); L.append(np.array([r[0], c[1] + y * k, r[2] - .02 * max(0, -.02 - y)]))
        L = np.array(L); L[:, [0, 2]] = gaussian_filter(L[:, [0, 2]], (1.4, 0), mode="nearest")
        m.add(N.strand(L, .0040 * k * rng.uniform(.6, 1.3), mat, lambda t: 1.0 - .85 * t, .5, sides=5), head=1)


def head_hit(m, a, y, g=0.0, far=.4):
    c, rx, rz, top = E.head_axes(m); o = np.array([math.sin(a), 0, math.cos(a)])
    h = m.head.ray_cast(Vector(tuple(np.array([0, y, c[2]]) + o * far)), Vector(tuple(-o)), far)[0]
    return (np.array(h) if h is not None else np.array([0, y, c[2]]) + o * rx * .8) + o * g


def epaule(m, s, seed=0, spikes=2, skull_=True):
    """Épaule de fosse : plaques rouillées à étages, pointes d'os, un crâne cloué dessus."""
    k = m.k; g = 1 if s == "L" else -1
    o, ax, R, P, W = H.epauliere(m, s, "rust", "iron", R=.168 if spikes < 3 else .184, tiers=2 if spikes > 1 else 1, rim=.0105, rivets=7, crest=False)
    for i in range(spikes):
        q = (i - (spikes - 1) / 2) * (.95 if spikes == 3 else 1.5); d = norm(ax * math.cos(q) + Z * math.sin(q) + U * .35)
        H.pique(m, o + (ax * .76 * math.cos(q) + Z * .88 * math.sin(q)) * R, d, (.175 - .030 * abs(q)) * k, .021 * k, W, mat="old_bone", bend=(-g * .15, .55, 0), base="iron")
    if skull_:
        petit_crane(m, o + ax * R * (.60 if spikes == 3 else .66) + np.array([0, -.035, .060]) * k, .80 if spikes < 3 else .88, g * .75, W)


def cordcone(P, r, mat, sides=8):
    from scipy.interpolate import CubicSpline
    t = np.linspace(0, 1, 9); Q = CubicSpline(np.linspace(0, 1, len(P)), np.array(P))(t); q = cord(Q, 1.0, mat, sides)
    for i in range(9):
        q.V[i * sides:i * sides + sides] = Q[i] + (q.V[i * sides:i * sides + sides] - Q[i]) * r * (1 - .95 * t[i])
    return q


def ribs(m, tree, mat="old_bone", n=7, r=.0098, lift=.004):
    """Cage thoracique posée sur `tree` : côtes qui descendent vers l'avant, sternum, échine."""
    b, k = m.b, m.k; y0 = b.p("neck")[1] - .075 * k; y1 = b.p("spine.002")[1] - .015 * k
    def at(a, y, g=lift):
        zc = b.p("spine.002")[2]; o = np.array([math.sin(a), 0, math.cos(a)])
        h = tree.ray_cast(Vector(tuple(np.array([0, y, zc]) + o * .4)), Vector(tuple(-o)), .4)[0]
        q = (np.array(h) if h is not None else np.array([0, y, zc]) + o * .1)
        d = np.hypot(q[0], q[2] - zc); lim = .185 * k
        return np.array([0, y, zc]) + o * (min(d, lim) + g * k)
    for i in range(n):
        y = y0 + (y1 - y0) * i / (n - 1); short = max(0, i - n + 3) * .22
        for s in (1, -1):
            A = np.linspace(.07 + short, math.pi - .08, 21)
            P = np.array([at(s * a, y + k * (.070 * (a / math.pi) ** .8 - .026 * math.sin(a))) for a in A]); P = gaussian_filter(P, (1.3, 0), mode="nearest")
            q = N.strand(P, r * k, mat, lambda t: .72 + .5 * math.sin(math.pi * min(1, t * 1.1 + .1)) ** .7, .75, sides=7); q.angle = 180; m.add(q)
    P = [at(0, y, lift + .003) for y in np.linspace(y0 + .030 * k, y1 + .035 * k, 11)]; q = cord(P, 1.0, mat, 8)
    for i in range(11):
        q.V[i * 8:i * 8 + 8] = P[i] + (q.V[i * 8:i * 8 + 8] - P[i]) * np.array([.019 * (1.3 - .07 * i), .01, .008]) * k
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


def fighter(name, body, kind="veilleur", helm=True, seed=3, candles=1):
    """Veilleur (fer de fosse), archer (côtes à l'air), ou Grande Veilleuse (capitaine)."""
    m = Mort(body, dict(hand=1.38, forearm=1.20, foot=1.22, shin=1.08, chest=1.05)); b, k = m.b, m.k; captain, bow = kind == "garde", kind == "arc"; lady = body.startswith("morte")
    waist = b.p("spine.001")[1] - .006
    torse(m); crane(m, seed, .55 if seed % 3 == 0 else .2 if seed % 3 == 1 else .0, gold=captain)
    for s in "LR":
        bras(m, s, dried=(s == "R") == bool(seed % 2)); jambe(m, s)
    y0 = b.p("neck")[1]
    if not bow:      # cotte en lambeaux : elle tient aux épaules et sur un flanc
        side = 1 if seed % 2 else -1
        p = coarse(hauberk, m, "mail_rust" if not captain else "cloth2", grow=.022)
        troue(p, seed, .50 if not captain else .34, .11, lambda c: np.clip((c[:, 1] - y0 + .07 * k) / .05, 0, 1) * .5 + .30 * (c[:, 0] * side > .05 * k))
    n0 = len(m.parts)
    for lo, g, mat, fl, e, d in ((b.p("foot.L")[1] + (.12 if not captain else .03), .014, "shroud", .07, seed + 5, .22), (b.p("shin.L")[1] - (.02 if not captain else .18), .026, "cloth", .10, seed, .26)):
        q = tatter(m, m.skirt(waist, lo, g, mat, flare=fl, depth=.020, folds=8), e, d)
        troue(q, e, .20 if not captain else .10, .13, lambda c: np.clip((c[:, 1] - waist + .10) / .06, 0, 1))
    H.ceinturon(m, waist + .006, "leather_dark", "iron", h=.072, grow=.038, boss=.060, device="old_bone")
    for i in range(3 if captain else 1):      # crânes pendus à la ceinture
        a = (-.75, .75, 2.4)[i]; o = np.array([math.sin(a) * .170, waist - .075 * k, b.p("hips")[2] + math.cos(a) * .140]) if captain else np.array([-.165 * k, waist - .065 * k, b.p("hips")[2] + .070 * k])
        petit_crane(m, o, .36, a if captain else -.9, {"hips": 1})
    if captain:
        if helm:
            couronne(m)
        meches(m, seed, 1.5, 60); c_ = len(m.parts); cape(m); [troue(p, seed + 3, .16, .16, lambda c: np.clip((c[:, 1] - 1.0 * k) / .2, 0, 1)) for p in m.parts[c_:c_ + 1]]
        for s in "LR":
            epaule(m, s, 0, 3)
    elif bow:
        if helm:
            p0 = len(m.parts); hood(m, "cloth", point=False, grow=.018); troue(m.parts[p0], seed, .16, .07)
        else:
            meches(m, seed, 1.25 if lady else .8, 46 if lady else 26)
        quiver(m, "leather_dark")
    else:
        heaume(m, seed) if helm else meches(m, seed, .9, 30)
        epaule(m, "L" if seed % 2 else "R", 0, 2)
        if seed % 4 == 0:
            epaule(m, "L" if seed % 2 == 0 else "R", 0, 1, False)
    for s in "LR":
        m.boots(s, "leather_dark", tall=.24)
        if (s == "L") == bool(seed % 2) and not captain:
            wraps(m, s, turns=6, t0=.35)
    if not bow:
        bracers(m, "rust", "brass" if captain else "iron", .34, .86, .012)
        greaves(m, "rust", "brass" if captain else "iron")
    m.write(name)


def petit_crane(m, o, size, yaw, W):
    """Trophée : un petit crâne pendu à un lacet."""
    C, Q = K.capsule, K.ball
    f = lambda P, G: K.carve(K.carve(K.join(Q(P, (0, .045, -.01), (.071, .079, .094)), C(P, (0, -.01, .050), (0, -.050, .062), .036, .030), .03), Q(P, (.0315, -.0035, .092), (.022, .020, .05)), .006), Q(P, (0, -.030, .100), (.010, .016, .03)), .004)
    c, s = math.cos(yaw), math.sin(yaw); R = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    m.add(carved(f, (-.080, -.085, -.110), (.080, .130, .115), .0095, "old_bone", o, 1, [((.0315, -.0035, .080), (.018, .017, .024))], frame=lambda v: v @ R.T * size * m.k), **W)
    m.add(cord([o + [0, .12 * size * m.k, 0], o + [0, .07 * m.k, 0]], .0025, "leather_dark", 5), **W)


def folk(name, body, kind="robe", hood_=True, seed=3, old=False):
    """Gens de Mille-Veilles : longs linceuls mangés, voiles, tabliers ; ils ont gardé leurs manies, pas leur chair."""
    m = Mort(body); b, k = m.b, m.k; lady = body.startswith("morte"); waist = b.p("spine.001")[1] + (.02 if lady else -.002)
    torse(m); crane(m, seed, .7 if old else .25 if seed % 2 else 0, gold=old)
    for s in "LR":
        bras(m, s, dried=(s == "L") == bool(seed % 2)); jambe(m, s)
    y0 = b.p("neck")[1]; n0 = len(m.parts)
    top = hauberk(m, "cloth" if kind != "forge" else "shroud", grow=.016)
    sk = tatter(m, m.skirt(waist, b.p("foot.L")[1] + (.04 if kind == "robe" else .18), .018, "cloth", flare=.10, depth=.022, folds=8, slits=False, n=18), seed, .16)
    if kind in ("forge", "porteur"):
        apron(m, top, sk, "leather_dark" if kind == "forge" else "shroud", .15, y0 - (.07 if kind == "forge" else .09))
    troue(top, seed, .24 if kind != "forge" else .36, .10, lambda c: np.clip((c[:, 1] - y0 + .06 * k) / .05, 0, 1) * .6)
    troue(sk, seed + 2, .12, .14, lambda c: np.clip((c[:, 1] - waist + .10) / .06, 0, 1))
    m.belt(waist, .028, "leather_dark", h=.030, buckle="rust")
    if kind == "robe":
        p0 = len(m.parts); sleeves(m, "cloth2", t1=.98, fore="cloth2", grow=.012)
        for i, p in enumerate(m.parts[p0:]):
            troue(p, seed + i, .26, .09)
    if hood_ and not old:
        p0 = len(m.parts); hood(m, "cloth2" if not lady else "shroud", point=not lady, grow=.016); troue(m.parts[p0], seed, .10, .07)
    else:
        meches(m, seed, 1.5 if lady else .8, 54 if lady else 24, bald=.5 if not lady else .1)
    if old:      # la barbe a tenu
        c, rx, rz, top_ = E.head_axes(m); rng = np.random.default_rng(3)
        for i in range(30):
            a = rng.uniform(-.55, .55); p = np.array([math.sin(a) * .040, -.118, .050 + .030 * math.cos(a)]) * k + [0, c[1] + .015 * k, c[2]]; L = rng.uniform(.10, .24) * k * (1 - abs(a) * .6)
            m.add(N.strand(np.array([p + [math.sin(i) * .012 * t * t, -L * t, .030 * k * math.sin(t * 2.4)] for t in np.linspace(0, 1, 9)]), .0075 * k, "hair_grey", lambda t: 1 - .85 * t, .6, sides=5), head=1)
    for s in "LR":
        m.boots(s, "leather_dark", tall=.25)
    m.write(name)


def bougeon(name, body, seed=3, h=.20):
    """Osselet : un petit squelette dans une chemise trop grande."""
    m = Mort(body); b, k = m.b, m.k; m.k = .88; waist = b.p("spine.001")[1]
    torse(m); m.k = 1.06; crane(m, seed, .5 if seed % 2 else .1); m.k = .88
    for s in "LR":
        bras(m, s); jambe(m, s)
    y0 = b.p("neck")[1]; top = hauberk(m, "cloth", grow=.020); troue(top, seed, .18, .09, lambda c: np.clip((c[:, 1] - y0 + .05) / .05, 0, 1) * .6)
    troue(tatter(m, m.skirt(waist + .02, b.p("shin.L")[1] - .06, .024, "cloth", flare=.09, depth=.018, folds=7, slits=False), seed, .16), seed, .08, .1, lambda c: np.clip((c[:, 1] - waist + .08) / .06, 0, 1))
    if seed % 2 == 0:
        meches(m, seed, .9, 30)
        for s in (1, -1):      # deux couettes, un ruban
            c, rx, rz, t_ = E.head_axes(m); o = np.array([s * (rx + .012), c[1] + .050, c[2] - .03])
            m.add(ball(o, [.014] * 3, "cloth2", 5, 8), head=1)
            for i in range(7):
                m.add(N.strand(np.array([o + [s * .055 * t + .01 * math.sin(i * 2) * t, .03 * math.sin(t * 3) - .09 * t * t, .012 * math.cos(i * 2) * t] for t in np.linspace(0, 1, 7)]), .006, "hair_grey", lambda t: 1 - .8 * t, .8, sides=5), head=1)
    for s in "LR":
        m.boots(s, "leather_dark", tall=.3)
    m.write(name)


def arms():
    """Masse de fosse, grande faux, arc de côtes, lance d'os torsadé, couvercle de cercueil."""
    W = {}; candle = lambda *a, **k: []; wax = lambda p, *a, **k: p
    shaft = lambda a, c, r=.014, mat="wood_dark": loft([(0, y, 0) for y in np.linspace(a, c, 8)], X, Z, None, M=10, radius=lambda t, q: r, grow=0, mat=mat)
    def cone(y, z0, z1, R, mat="iron"):
        """Cornet couché, pointe vers l'avant."""
        prof = [(0, 1.0), (.04, 1.08), (.10, 1.0), (.35, .70), (.65, .38), (.88, .16), (1.0, .01)]
        p = loft([(0, y, z0 + (z1 - z0) * t) for t, _ in prof], X, U, None, M=16, grow=0, mat=mat, radius=lambda t, a: R * prof[int(round(t * 6))][1], angle=50)
        return [p.solid(.003), cord([(R * 1.05 * math.cos(a), y + R * 1.05 * math.sin(a), z0) for a in np.linspace(0, 2 * math.pi, 21)], R * .13, mat), cord([(R * .74 * math.cos(a), y + R * .74 * math.sin(a), z0 + (z1 - z0) * .33) for a in np.linspace(0, 2 * math.pi, 21)], R * .08, "brass")]
    W["eteignoir"] = [shaft(-.15, .64, .0175), grip(-.13, .10, .0175), ball((0, -.17, 0), (.022, .028, .022), "iron", 6, 10), cord([(0, .12, 0), (0, .145, 0)], .022, "brass", 10), cord([(0, .30, 0), (0, .315, 0)], .019, "iron", 10)] + cone(.60, -.075, .250, .092)
    W["eteignoir"] += [box((0, .60, -.02), (.040, .060, .050), "iron", bevel=.25), blade([(.62, -.014, .014), (.68, -.010, .010), (.75, -.001, .001)], .008, "blade_dark")] + [wax(N.strand(np.array([[x, .565 - q * L, z] for q in np.linspace(0, 1, 5)]), .008, "cire", lambda t: 1 if t < .8 else 1.4, 1, 5)) for x, z, L in ((.02, .0, .10), (-.018, .03, .06), (.0, .06, .08))]
    # Faux : longue lame en croissant, tranchant vers le bas.
    t = np.linspace(0, 1, 18); cz = -.05 + .74 * t; cy = 1.16 + .17 * np.sin(t * 2.3) - .36 * t ** 2.2; w = .135 * (1 - t ** 2.6) ** .8 + .001
    d = np.stack([np.gradient(cy), np.gradient(cz)], 1); d /= np.linalg.norm(d, axis=1)[:, None]
    V = []
    for i in range(18):
        for s, x in ((.28, 0), (.16, .0095), (-.20, .0070), (-.72, 0), (-.20, -.0070), (.16, -.0095)):
            V.append((x, cy[i] + d[i, 1] * s * w[i], cz[i] - d[i, 0] * s * w[i]))
    F = [[i * 6 + j, i * 6 + (j + 1) % 6, (i + 1) * 6 + (j + 1) % 6, (i + 1) * 6 + j] for i in range(17) for j in range(6)] + [[0, 1, 2, 3, 4, 5]]
    V = np.array(V); scythe = Part(V, F, [[(V[q][2], V[q][1]) for q in f] for f in F], "blade", angle=14)
    if scythe.face_normals()[6][0] < 0:
        scythe.F = [f[::-1] for f in scythe.F]; scythe.UV = [u[::-1] for u in scythe.UV]
    bend = lambda y: .035 * math.sin((y + .5) * 2.6)
    wood = loft([(0, y, bend(y)) for y in np.linspace(-.52, 1.20, 20)], X, Z, None, M=10, radius=lambda t, q: .0205 * (1 + .05 * math.sin(t * 40)), grow=0, mat="wood_dark")
    wood.V[:, 2] -= 0
    W["faux_mort"] = [scythe, wood, cord([(0, -.04 + .008 * i, bend(-.04)) for i in range(18)], .0240, "leather_dark", 10), cord([(0, -.42 + .008 * i, bend(-.4)) for i in range(18)], .0240, "leather_dark", 10), box((0, 1.17, bend(1.17) + .012), (.044, .11, .070), "iron", bevel=.25), ball((0, -.53, bend(-.53)), (.022, .035, .022), "iron", 6, 10)]
    for i, (y, zz) in enumerate(((1.235, .020), (1.225, -.018))):
        W["faux_mort"] += candle((0, y, zz + bend(1.2)), .0125, .060 - .02 * i, .075, seed=i)
    W["faux_mort"] += [wax(N.strand(np.array([[x, 1.12 - q * L, bend(1.1) + z] for q in np.linspace(0, 1, 5)]), .009, "cire", lambda u: 1 if u < .8 else 1.4, 1, 5), .1) for x, z, L in ((.018, .01, .16), (-.018, .0, .10), (.0, -.02, .13))]
    # Arc : deux côtes de géant liées dos à dos.
    a = np.linspace(-1, 1, 37); y = .76 * np.sin(a * 1.35) / math.sin(1.35); z = .035 - .30 * np.abs(a) ** 1.9 + .10 * np.exp(-((np.abs(a) - .22) / .16) ** 2)
    L = np.stack([a * 0, y, z], 1); limb = cord(L, 1.0, "bone", sides=8)
    for i in range(37):
        limb.V[i * 8:i * 8 + 8] = L[i] + (limb.V[i * 8:i * 8 + 8] - L[i]) * np.array([1.0, 1.3, 1.3]) * (.0240 - .0145 * abs(a[i]) ** 1.3) * (1 + .05 * math.sin(i * 1.7))
    W["arc_cotes"] = [limb, grip(-.07, .07, .020), cord([L[1], L[-2]], .0018, "linen"), cord([(0, .075, L[18][2] - .0), (0, .09, L[18][2])], .022, "iron", 10), cord([(0, -.09, L[18][2]), (0, -.075, L[18][2])], .022, "iron", 10)]
    W["arc_cotes"][1].V[:, 2] += L[18][2]
    for s in (1, -1):
        W["arc_cotes"] += [wax(N.strand(np.array([L[18 + s * 5] + [x, -q * l, .012] for q in np.linspace(0, 1, 5)]), .006, "cire", lambda u: 1 if u < .8 else 1.4, 1, 5)) for x, l in ((.008, .05), (-.006, .08))]
    # Lance-cierge : la hampe est torsadée, sa garde est une coupelle où la cire brûle encore.
    tw = loft([(0, y, 0) for y in np.linspace(.20, 1.95, 60)], X, Z, None, M=12, grow=0, angle=70, radius=lambda t, q: (.021 - .007 * t) * (1 + .16 * math.sin(q * 3 + t * 46)))
    tw.mat = "old_bone"; W["lance_cierge"] = [shaft(-.70, .24, .0165), grip(-.12, .10, .0205), ball((0, -.72, 0), (.022, .030, .022), "iron", 6, 10), wax(tw, .25, (0, .2, 0), reach=.3)]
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
    dense.append(dense[0]); parts.append(cord([(x, y_, zf(x, y_) + .002) for x, y_ in dense], .0210, "iron", 9))
    for y_ in (-.34, .20):
        w_ = hw(y_); parts.append(cord([(x, y_, zf(x, y_) + .012) for x in np.linspace(-w_, w_, 13)], .0165, "iron", 8)); parts += [ball((x, y_, zf(x, y_) + .022), [.019] * 3, "brass", 5, 9) for x in (-w_ * .75, -w_ * .38, w_ * .38, w_ * .75)]
    seal = loft([(0, -.06, zf(0, 0) + .008 + z_) for z_ in (0, .014, .022, .0225, .017, .0171)], X, U, None, M=28, grow=0, radius=lambda t, q: [.098, .096, .084, .066, .060, .002][int(round(t * 5))] * (1 + .09 * math.sin(q * 5 + 1) * (t < .5)), angle=60)
    seal.mat = "rust"; parts.append(seal); parts.append(applique(None, parts[-1:], "crane", (0, -.06), .050))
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
        ps = [p for p in ps if p.mat != "cire"]
        for p in ps:
            p.W = np.zeros((len(p.V), 1)) + 1
        export_static(OUT + "../weapons/" + name + ".glb", ps)


def bridle():
    """Crâne de cheval posé sur la tête, et ses côtes sur le tonneau (repères : voir build_horse.py)."""
    c_, s_ = math.cos(.98), math.sin(.98); o, d, u = np.array([0, 1.90, .94]), np.array([0, -s_, c_]), np.array([0, c_, s_])
    frame = lambda v: o + v[:, 2:3] * d + v[:, 1:2] * u + v[:, :1] * np.array([1, 0, 0])
    C, Q = K.capsule, K.ball
    def f(P, G):
        q = Q(P, (0, .030, .035), (.108, .112, .130))
        q = K.join(q, C(P, (0, .034, .12), (0, .008, .50), .088, .062), .05)
        q = K.join(q, C(P, (.050, .095, .060), (.098, .060, .120), .022, .020), .02); q = K.join(q, C(P, (.096, .030, .165), (.070, .000, .33), .018, .012), .02)
        q = K.carve(q, Q(P, (.112, .052, .100), (.046, .034, .044)), .010); q = K.carve(q, Q(P, (.014, .066, .50), (.020, .030, .100)), .008)
        q = K.carve(q, Q(P, (.110, .080, .0), (.028, .05, .05)), .02)
        return np.maximum(q, -P[..., 1] - .045)
    parts = [carved(f, (-.150, -.060, -.110), (.150, .170, .580), .0095, "old_bone", dark=[((.095, .052, .100), (.034, .028, .036)), ((.014, .060, .52), (.020, .024, .05))], frame=frame)]
    for s in (1, -1):
        parts.append(ball(frame(np.array([[s * .088, .050, .100]]))[0], [.0125] * 3, "cold", 6, 9))
        for i in range(11):
            z = .30 + .024 * i; w = .060 - .022 * max(0, (i - 6) / 5); parts.append(ball(frame(np.array([[s * w, -.048, z]]))[0], np.array([.010, .022, .011]), "tooth", 5, 7))
    for p in parts:
        p.W = np.zeros((len(p.V), 1)) + 1
    export_static(OUT + "../weapons/crane_cheval.glb", parts)
    # Côtes : posées sur la robe du cheval, lue dans son fichier.
    import json as J, struct
    raw = open(OUT + "cheval.glb", "rb").read(); n = struct.unpack("<I", raw[12:16])[0]; j = J.loads(raw[20:20 + n]); B = raw[28 + n:]
    def read(i, t, w):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; t = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[a["componentType"]]
        return np.frombuffer(B, t, a["count"] * w, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, w)
    pr = j["meshes"][0]["primitives"][0]; V = read(pr["attributes"]["POSITION"], 0, 3); T = read(pr["indices"], 0, 1).reshape(-1, 3)
    tree = BVHTree.FromPolygons([Vector(map(float, v)) for v in V], [tuple(map(int, t)) for t in T]); parts = []
    def at(a, z, g=.004):
        q = np.array([math.sin(a), math.cos(a), 0]); c = np.array([0, 1.18, z]); h = tree.ray_cast(Vector(tuple(c + q * .6)), Vector(tuple(-q)), .6)[0]
        return (np.array(h) if h is not None else c + q * .26) + q * g
    for i in range(11):
        z = -.60 + .088 * i
        for s in (1, -1):
            P = np.array([at(s * a, z - .10 * math.sin(a * .8) * (.3 + i * .05)) for a in np.linspace(.10, 2.35 + .05 * min(i, 8), 19)]); P = gaussian_filter(P, (1.2, 0), mode="nearest")
            q = N.strand(P, .0125, "old_bone", lambda t: 1.15 - .45 * t, .9, sides=7); q.angle = 180; parts.append(q)
        parts.append(ball(at(0, z, .006), (.020, .020, .026), "old_bone", 6, 9))
    for i in range(5):
        parts.append(ball(at(0, -.65 - .05 * i, .004), (.018, .018, .020), "old_bone", 6, 9))
    for p in parts:
        p.W = np.zeros((len(p.V), 1)) + 1
    export_static(OUT + "../weapons/cotes_cheval.glb", parts)


def emblem():
    """Emblème : un crâne de face, sept rayons."""
    from PIL import Image
    n = 2048
    y, x = np.mgrid[0:n, 0:n] / (n / 2) - 1; y = -y + .06; X_ = np.abs(x)
    body = ((x / .46) ** 2 + ((y - .16) / .44) ** 2 < 1) | ((X_ < .27) & (y < 0) & (y > -.34)) | ((np.hypot((X_ - .27) / .9, y + .10) < .13))
    body &= ~((((X_ - .195) / .135) ** 2 + ((y - .08 + .25 * (X_ - .195)) / .125) ** 2) < 1)
    body &= ~((X_ < (.10 + y) * -.42 + .004) & (y > -.20) & (y < -.06))
    for t in (0, .09, .18):
        body &= ~((np.abs(X_ - t) < .011) & (y < -.235))
    crack = np.abs(x - .10 - .05 * np.sin(y * 23)) < .012; body &= ~(crack & (y > .30))
    jaw = (X_ < .24 - .25 * np.clip(-.40 - y, 0, 1)) & (y < -.385) & (y > -.60); jaw &= ~((np.abs(((X_ + .045) % .09) - .045) < .011) & (y > -.47))
    r, a = np.hypot(x, y - .10), np.arctan2(x, y - .10); ray = np.zeros_like(body)
    for i in range(7):
        b = (i - 3) * .50; ray |= (np.abs((a - b + np.pi) % (2 * np.pi) - np.pi) * r < .045 * (1.5 - r)) & (r > .60) & (r < (.86 if i % 2 else .78))
    im_ = Image.fromarray(((body | jaw | ray) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS)
    im = Image.new("RGBA", (512, 512), (255, 255, 255, 0)); im.putalpha(im_)
    im.save(OUT + "../textures/embleme_crane.png")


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
