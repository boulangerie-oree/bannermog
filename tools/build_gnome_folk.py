"""Personnages et armes des gnomes (Droite). Usage : ~/bl/bin/python tools/build_gnome_folk.py [nom…]
Hauts comme un enfant de huit ans, grosse tête, oreilles rondes, long nez, cheveux en aigrette de pissenlit ; casques et boucliers en coquille."""
import build_dwarf_folk as N
import build_elf_folk as E
import heroique as H
from build_dwarf_folk import *
from build_characters import _kin

HEAD = {"ears/lr-ear-shape-round": 1.0, "ears/lr-ear-wing-incr": 1.0, "ears/lr-ear-lobe-incr": .6, "nose/nose-scale-depth-incr": 2.3, "nose/nose-scale-vert-incr": .6, "nose/nose-volume-incr": .8, "nose/nose-point-width-incr": .9, "nose/nose-trans-down": .3,
        "eyes/lr-eye-scale-incr": .8, "cheek/lr-cheek-volume-incr": .7, "cheek/lr-cheek-bones-incr": .5, "head/head-oval": .3}
SIR, DAME = HEAD | {"chin/chin-prominent-incr": .6, "eyebrows/eyebrows-trans-up": .5}, HEAD | {"nose/nose-scale-depth-incr": 1.6, "nose/nose-point-up": .5, "mouth/mouth-angles-up": .4, "chin/chin-width-decr": .5}
BODIES |= {
    "gnome_a": _kin("human", 1, t=both(SIR | {"nose/nose-hump-incr": .5, "head/head-age-incr": .4})),
    "gnome_b": _kin("human", 1, t=both(SIR | {"nose/nose-point-down": .5, "head/head-fat-incr": .7, "head/head-age-incr": .2})),
    "gnome_old": _kin("man_old", 1, t=both(SIR | {"nose/nose-hump-incr": .8, "nose/nose-point-down": .6, "eyes/lr-eye-bag-incr": .7})),
    "gnomide_a": _kin("woman", 1, t=both(DAME)),
    "gnomide_b": _kin("woman", 1, t=both(DAME | {"head/head-age-incr": .4, "nose/nose-hump-incr": .4, "head/head-square": .3})),
    "gnome_boy": (1, dict(BODIES["boy"][1]) | both({"ears/lr-ear-wing-incr": .8, "nose/nose-scale-depth-incr": .6})), "gnome_girl": (1, dict(BODIES["girl"][1]) | both({"ears/lr-ear-wing-incr": .8, "nose/nose-scale-depth-incr": .5})),
}
N.TALL |= {"gnome_a": 1.20, "gnome_b": 1.15, "gnome_old": 1.14, "gnomide_a": 1.14, "gnomide_b": 1.17, "gnome_boy": .84, "gnome_girl": .80}
#            largeur, profondeur, tête, jambes, tronc, bras
N.SHAPE |= {"gnome_a": (1.10, 1.16, 1.62, .70, .80, .84), "gnome_b": (1.22, 1.34, 1.62, .66, .80, .84), "gnome_old": (1.12, 1.24, 1.64, .66, .78, .84), "gnomide_a": (1.14, 1.18, 1.62, .70, .80, .84), "gnomide_b": (1.20, 1.26, 1.60, .70, .80, .84),
            "gnome_boy": (1.04, 1.06, 1.22, .84, .90, .92), "gnome_girl": (1.04, 1.06, 1.22, .84, .90, .92)}


class Gnome(Nain):
    def __init__(self, body, hero=None):
        super().__init__(body, hero)
        kid = body in ("gnome_boy", "gnome_girl")
        self.k = .74 if kid else 1.06
        b = self.b
        raw = Body.src[0]
        eye = raw[[q[0] for f in b.faces["helper-l-eye"] for q in f]].mean(0)
        r = raw - [0, eye[1], 0]
        ear = (np.abs(r[:, 0]) > .74) & (r[:, 1] > -.75) & (r[:, 1] < .45) & (raw[:, 2] < eye[2] - .6) & (np.array(b.dom) == "DEF-head")
        for s in (1, -1):
            i = np.nonzero(ear & (np.sign(raw[:, 0]) == s))[0]
            i = i[i < 13380]
            V = b.V[i]; x = V[:, 0] * s
            t = np.clip((x - x.min()) / np.ptp(x) * 1.6, 0, 1)[:, None]
            c = np.array([s * x.min(), V[:, 1].mean(), V[:, 2].max() - .01])
            # Le pavillon grandit autour de son attache et se décolle : deux anses de part et d'autre de la tête.
            big = .55 if kid else .95
            b.V[i] = V + t * ((V - c) * [.9 * big, big, big * .9] + np.array([s * .016, .012, -.006]) * self.k)
        b.bvh = BVHTree.FromPolygons([Vector(p) for p in b.V], b.polys)
        drop = b.ears = {int(q) for q in np.nonzero(ear)[0]}
        self.head = BVHTree.FromPolygons([Vector(p) for p in b.V], [f for f in b.polys if not any(q in drop for q in f)])


def sheet(P, uv, mat, out, angle=70):
    """Nappe P[i, j] ; `out` : point intérieur ou direction, pour orienter les faces."""
    n, c = P.shape[:2]
    F = [[i * c + j, i * c + j + 1, (i + 1) * c + j + 1, (i + 1) * c + j] for i in range(n - 1) for j in range(c - 1)]
    V, T = P.reshape(-1, 3), uv.reshape(-1, 2)
    p = Part(V, F, [[tuple(T[q]) for q in f] for f in F], mat, angle=angle)
    N_ = p.face_normals(); C = V[np.array(F)].mean(1)
    d = (C - out[0].reshape(-1, c, 3)[:-1, :-1].reshape(-1, 3)) if len(out) == 1 else np.broadcast_to(np.array(out, float), C.shape)
    if (N_ * d).sum() < 0:
        p.F = [f[::-1] for f in p.F]; p.UV = [u[::-1] for u in p.UV]
    return p


def spire(at, R, H, mat="shell", turns=3.6, W=1.5, sides=12, per=16, lean=(0, 0, 0), ribs=.05, flat=.8):
    """Coquille turbinée : un tube qui s'enroule en montant. `at` : centre du dernier tour, R : rayon total, H : hauteur."""
    k = .60; A = R / (1 + k); n = int(turns * per)
    t, s = np.meshgrid(np.linspace(0, turns, n + 1), np.linspace(-math.pi, math.pi, sides + 1), indexing="ij")
    c = A * W ** -t; r = c * k * (1 + ribs * np.abs(np.sin(t * math.pi * 11)))
    r = r * np.clip(t * 9 + .35, 0, 1) ** .5
    th = math.pi - t * 2 * math.pi
    T = H / A
    y = T * (A - c)
    o = lambda rad: np.stack([np.sin(th) * (c + rad * np.cos(s)), y + rad * flat * np.sin(s), np.cos(th) * (c + rad * np.cos(s))], 2) + np.array(at) + np.array(lean) * (y / H)[..., None] ** 1.5
    p = sheet(o(r), np.stack([s / (2 * math.pi), t], 2), mat, (o(r * 0),))
    return p


def shell_helm(m, tall=1.0, mat="shell", crown=False):
    """Casque : une coquille turbinée posée sur la tête, bord de laiton, nasal court ; celui de la capitaine porte un moulinet."""
    k = m.k
    prof = [(.018, 1.10), (.030, 1.13), (.060, 1.12), (.090, 1.02), (.115, .84), (.13, .5), (.135, .05)]
    p, c, R, ring = skull(m, prof, mat, grow=.010, M_=32)
    ring(.018, 0, .0120, "brass"); ring(.034, 1, .0065, "brass")
    r0 = (R(1, 0) + R(1, math.pi / 2)) / 2
    m.add(spire((0, c[1] + .070 * k, c[2] - .004), r0 * 1.16, .215 * k * tall, mat, lean=(0, 0, -.035 * k)), head=1)
    m.add(box((0, c[1] - .004 * k, c[2] + R(0, 0) + .006), (.018 * k, .060 * k, .007), "brass", bevel=.25), head=1)
    top = np.array([0, c[1] + (.070 + .215 * tall * .80) * k, c[2] - .028 * k])
    if crown:
        m.add(cord([top - [0, .03, 0], top + [0, .075 * k, 0]], .0085 * k, "wood"), head=1)
        for q in vanes(top + np.array([0, .075 * k, .016]), .145 * k, 6):
            m.add(q, head=1)
    else:
        m.add(ball(top + [0, .006, 0], [.019 * k] * 3, "brass", 6, 10), head=1)


def vanes(c, R, n=6, mats=("cloth", "linen"), z=(0, 0, 1)):
    """Petit moulinet : ailes de toile, moyeu de laiton ; face à +z."""
    out = []
    for i in range(n):
        a0 = i * 2 * math.pi / n
        q, u = np.meshgrid(np.linspace(0, 1, 5), np.linspace(0, 1, 4), indexing="ij")
        a = a0 + u * 2 * math.pi / n * 1.1 * (.35 + .65 * q); r = R * (.10 + .90 * q) * (1 - .2 * u * q)
        P = np.stack([np.cos(a) * r, np.sin(a) * r, .24 * R * u ** 1.4 * np.sin(q * 2.4)], 2) + np.array(c, float)
        out.append(sheet(P, np.stack([q * R * 2, u * R], 2), mats[i % len(mats)], (0, 0, 1)).solid(.0015))
        out.append(cord([np.array(c, float), np.array(c) + np.array([math.cos(a0), math.sin(a0), 0]) * R * 1.02], .0022, "wood", 4))
    out.append(ball(np.array(c, float) + [0, 0, .004], [R * .13, R * .13, R * .16], "brass", 5, 8))
    return out


def valve_plate(S, side, w, mat="nacre", cup=.2, full=.4, n=6, c=9, rib=True, thick=0, base=1.0):
    """Petite valve de Saint-Jacques : charnière en haut, éventail ondulé, bord en feston."""
    S = np.array(S, float); t0 = np.linspace(0, 1, len(S)); t = np.array([0, .18, .45, .72, .92, 1.0])
    C = np.stack([np.interp(t, t0, S[:, i]) for i in range(3)], 1); d = norm(np.gradient(C, axis=0))
    side = np.broadcast_to(np.asarray(side, float), C.shape); side = norm(side - d * (side * d).sum(1)[:, None]); nrm = np.cross(side, d)
    if nrm[2] @ (C[2] - [0, C[2][1], 0]) < 0:
        nrm = -nrm
    W = w * np.array([.34, .62, .96, 1.04, .84, .52]); s = np.linspace(-1, 1, c)
    wave = np.cos(np.arange(c) * math.pi) * .5 + .5
    hgt = ((1 - s ** 2) * .30 * w)[None] * np.array([.3, .8, 1, .8, .45, .15])[:, None] + wave[None] * .0035 * np.array([.2, .6, 1, 1, 1, .8])[:, None]
    P = C[:, None] + side[:, None] * (s[None] * W[:, None])[..., None] + nrm[:, None] * hgt[..., None]
    q = sheet(P, np.stack([np.broadcast_to(s, (6, c)) * .1, np.repeat(t[:, None], c, 1) * .2], 2), mat, nrm[2], angle=50)
    q.ao = np.clip((np.array([.62, .75, .88, 1, 1, 1])[:, None] * (.72 + .28 * wave[None])).ravel(), .4, 1)
    return [q]


def valves(m, tree, y0, count, length, w, grow, mat="nacre", **k):
    old = E.leaf_plate
    E.leaf_plate = valve_plate
    try:
        E.drape(m, tree, y0, count, length, w, grow, mat, **k)
    finally:
        E.leaf_plate = old


def ruff(m, mat="nacre", count=13):
    """Fraise : un tour de petites valves autour du cou."""
    b, k = m.b, .8 * m.k
    n = b.p("neck")
    for i in range(count):
        a = 2 * math.pi * (i + .5) / count; o = np.array([math.sin(a), 0, math.cos(a) * .9])
        pts = []
        for r in np.linspace(.082, .150, 3):
            h = b.bvh.find_nearest(Vector(tuple(n + o * r * k + [0, .01 - (r - .07) * .6 * k, .010])))
            pts.append(np.array(h[0]) + np.array(h[1]) * .032)
        for q in valve_plate(pts, np.cross(o, U), .034 * k, mat):
            m.add(q, spine__003=.85, neck=.15)


def puff(m, mat="hair_gnome", length=.085, count=330, low=-.045, rim=None, seed=4, lift=.35):
    """Aigrette de pissenlit : des mèches fines dressées tout autour du crâne. `rim` : seulement sous cette hauteur (sous un casque)."""
    k = m.k
    c, rx, rz, top = E.head_axes(m)
    rng = np.random.default_rng(seed)
    i = made = 0
    while made < count and i < count * 6:
        i += 1
        y_ = 1 - 2 * ((i * .7548776662) % 1); a = i * 2.39996 + rng.uniform(-.1, .1)
        o = np.array([math.sin(a) * math.sqrt(1 - y_ * y_), y_, math.cos(a) * math.sqrt(1 - y_ * y_)])
        org = np.array([0, c[1] + .020 * k, c[2] - .008 * k])
        h = m.head.ray_cast(Vector(tuple(org + o * .35)), Vector(tuple(-o)), .4)[0]
        if h is None:
            continue
        p = np.array(h); dy = (p[1] - c[1]) / k
        # Ni sur le visage, ni sur les oreilles, ni dans le cou.
        if o[2] > .25 and dy < .060 + .03 * (o[2] - .25) or dy < low or abs(o[0]) > .93 and dy < .0:
            continue
        if rim is not None and dy > rim:
            continue
        d = norm(o + np.array([0, lift, 0]) + rng.uniform(-.18, .18, 3))
        L = length * k * rng.uniform(.75, 1.2)
        q = np.linspace(0, 1, 5)[:, None]
        P = p - o * .006 + d * L * q + np.array([0, -.10, 0]) * L * q ** 2 + norm(np.cross(d, U)) * L * .10 * math.sin(i) * q ** 2
        g = N.strand(P, .0048 * k, mat, lambda t: (.8 + .6 * t) if t < .75 else 1.25 * (1.15 - t) / .4, 1, sides=3)
        g.ao = np.clip(.50 + .55 * np.repeat(np.linspace(0, 1, 5), 3) + rng.uniform(-.1, .1), .3, 1)
        m.add(g, head=1); made += 1


def goatee(m, mat="hair_gnome", L=.10, count=44, seed=5, wide=.55):
    """Barbiche en pinceau et sourcils en bataille."""
    k = m.k
    c, rx, rz, top = E.head_axes(m)
    rng = np.random.default_rng(seed)
    hit = lambda a, y: (lambda h: np.array(h) if h is not None else None)(m.head.ray_cast(Vector((math.sin(a) * .5, y, c[2] + math.cos(a) * .5)), Vector((-math.sin(a), 0, -math.cos(a))), .6)[0])
    for i in range(count if L else 0):
        s = rng.uniform(-1, 1); a = s * wide
        p = hit(a, c[1] - (.100 - .020 * abs(s) + rng.uniform(0, .012)) * k)
        if p is None:
            continue
        d = norm(np.array([math.sin(a) * .5 - s * .25, -1.0, .55])); l = L * k * (1 - .45 * abs(s)) * rng.uniform(.8, 1.15)
        q = np.linspace(0, 1, 5)[:, None]
        P = p - [0, 0, .004] + d * l * q + np.array([0, .10, .20]) * l * q ** 2
        g = N.strand(P, .0054 * k, mat, lambda t: .9 + .5 * t - 1.15 * max(0, t - .55), 1, sides=4); g.ao = np.clip(np.full(20, rng.uniform(.55, 1.0)), .3, 1)
        m.add(g, head=1)
    for s in (1, -1):    # sourcils
        for i in range(9):
            a = s * (.13 + .40 * i / 8); p = hit(a, c[1] + (.022 + .008 * math.sin(i / 8 * math.pi)) * k)
            if p is None:
                continue
            d = norm(np.array([s * (.55 + .5 * i / 8), .55 - .3 * i / 8, .55])); q = np.linspace(0, 1, 4)[:, None]
            g = N.strand(p + d * .030 * k * q, .0045 * k, mat, lambda t: 1.1 - .8 * t, 1, sides=4); m.add(g, head=1)


def pompons(m, mat="hair_gnome", r=.062, seed=8):
    """Deux boules de duvet au-dessus des oreilles."""
    k = m.k
    c, rx, rz, top = E.head_axes(m)
    rng = np.random.default_rng(seed)
    for s in (1, -1):
        o = np.array([s * (rx + .035 * k), c[1] + .072 * k, c[2] - .020 * k])
        m.add(ball(o, [r * .62 * k] * 3, mat, 6, 10), head=1)
        m.add(ball(o - [s * .026 * k, .018 * k, 0], [.016 * k] * 3, "brass", 5, 8), head=1)
        for i in range(70):
            y = 1 - 2 * (i + .5) / 70; a = i * 2.39996; d = np.array([math.cos(a) * math.sqrt(1 - y * y), y, math.sin(a) * math.sqrt(1 - y * y)]); q = np.linspace(0, 1, 4)[:, None]
            g = N.strand(o + d * k * r * (.5 + .75 * q * rng.uniform(.85, 1.15)), .0060 * k, mat, lambda t: 1.1 if t < .8 else .4, 1, sides=4); g.ao = np.clip(.5 + .5 * np.repeat(np.linspace(0, 1, 4), 4), .3, 1)
            m.add(g, head=1)


def hat(m, mat="cloth", tall=1.0, seed=1):
    """Bonnet de feutre enroulé en colimaçon, la pointe retombe et porte un grelot."""
    k = m.k
    c, rx, rz, top = E.head_axes(m)
    prof = [(.030, 1.12), (.045, 1.16), (.080, 1.08), (.110, .88), (.13, .5), (.135, .05)]
    p, c, R, ring = skull(m, prof, mat, grow=.012, M_=28)
    ring(.032, 0, .0125, "cloth2")
    r0 = (R(1, 0) + R(1, math.pi / 2)) / 2
    m.add(spire((0, c[1] + .078 * k, c[2] - .006), r0 * 1.06, .150 * k * tall, mat, turns=3.0, W=1.62, lean=(.030 * k, 0, -.060 * k), ribs=.02, sides=10, per=14), head=1)
    e = np.array([.024 * k, c[1] + (.078 + .135 * tall) * k, c[2] - .055 * k]); q = np.linspace(0, 1, 9)
    P = np.stack([e[0] + .05 * k * q ** 1.5, e[1] + .030 * k * np.sin(q * 3.2) - .05 * k * q ** 2, e[2] - .075 * k * q], 1)
    m.add(N.strand(P, .020 * k, mat, lambda t: 1.1 - .75 * t, 1, sides=8), head=1); m.add(ball(P[-1] - [0, .010 * k, 0], [.014 * k] * 3, "brass", 6, 10), head=1)


def toes(m, mat):
    """Bout des bottes enroulé."""
    b, k = m.b, m.k
    for s in "LR":
        i = [i for i, d in enumerate(b.dom) if d in (f"DEF-toe.{s}", f"DEF-foot.{s}") and i < 13380]; V = b.V[i]; e = V[V[:, 2].argmax()]
        p0 = np.array([V[V[:, 2] > e[2] - .03][:, 0].mean(), .026 * k, e[2] - .012]); t = np.linspace(0, 1, 15); R = .030 * k * (1 - .68 * t); a = -math.pi / 2 + t * 4.6
        C = p0 + [0, .012 * k, .014 * k]
        P = np.stack([t * 0 + p0[0], C[1] + R * np.sin(a) + .004, C[2] + R * np.cos(a)], 1)
        m.add(N.strand(np.concatenate([[p0 - [0, .004, .012]], P]), .0165 * k, mat, lambda t: 1.15 - .8 * t, 1, sides=8), **{f"toe__{s}": 1})


def fighter(name, body, kind="crochet", helm=True, lady=False, seed=3, shell_="shell"):
    """Crocheteur (sabre et rondache), tireur (arbalète à ressort) ou Grande Moulinière (capitaine)."""
    m = Gnome(body, dict(hand=1.36, forearm=1.20, foot=1.30, shin=1.10, chest=1.04)); b, k = m.b, m.k
    captain, bow = kind == "garde", kind == "tir"
    waist = b.p("spine.001")[1] - .002
    face(m, beard=1.0, brow=.6, lash="hair_gnome", scalp=0)
    n0 = len(m.parts)
    coarse(hauberk, m, "padding" if bow else "cloth2", grow=.014)
    t = over(m.parts[n0:n0 + 1])
    low = b.p("shin.L")[1] + (.02 if not captain else -.05)
    sk = m.skirt(waist, low, .022, "cloth", trim="brass", flare=.075, depth=.014, folds=8)
    hem = over([sk])
    y0 = b.p("neck")[1] - .040
    if not bow:
        rows = 4; step = (y0 - waist) / rows
        for r in range(rows):
            valves(m, t, y0 - step * r, 14, step * 1.65, .034, .006 + .002 * (rows - r), "nacre" if r % 2 == 0 else "brass", phase=.5 * (r % 2))
        valves(m, hem, waist - .004, 13, .115, .040, .006, "nacre", legs=True, zc=b.p("hips")[2], lift=.022)
    else:
        valves(m, hem, waist - .004, 12, .085, .038, .006, "leather", legs=True, zc=b.p("hips")[2], lift=.02)
    ruff(m)
    sleeves(m, "cloth2", fore="cloth2", grow=.012)
    H.ceinturon(m, waist + .004, "leather_dark", "brass", h=.066, grow=.036, boss=.054, device="nacre")
    if helm:
        shell_helm(m, 1.25 if captain else 1.0 if not bow else .72, shell_, crown=captain)
        puff(m, count=100, rim=.020, length=.075, lift=-.25, seed=seed)
    else:
        coarse(hair, m, "hair_gnome", grow=.008, low=-.045)
        if lady and not captain:
            pompons(m)
        else:
            puff(m, seed=seed, length=.105 if captain else .085)
    goatee(m, L=0 if lady else .085 + .02 * (seed % 3), seed=seed)
    for s in "LR":
        if not bow or s == "L":    # épaule en coquille d'escargot, ourlée de laiton
            g = 1 if s == "L" else -1; o = b.p(f"upper_arm.{s}") + np.array([.030 * g, .006, 0]); ax = norm(np.array([g * .95, .62, .10])); R = (.158 if captain else .142 if not bow else .122) * k
            W0 = {f"shoulder__{s}": .55, f"upper_arm__{s}": .45}; u = norm(np.cross(ax, Z)); v = np.cross(u, ax); B = np.stack([u, ax, v], 1)
            if np.linalg.det(B) < 0:
                B[:, 0] *= -1
            q = spire((0, 0, 0), R, R * (1.55 if captain else 1.25), shell_, turns=3.2); q.V = q.V @ B.T + o - ax * R * .18; m.add(q, **W0)
            c = lambda rr, h: [o + ax * R * h + B @ np.array([rr * math.cos(t), 0, rr * math.sin(t)]) for t in np.linspace(0, 2 * math.pi, 41)]
            m.add(H.jonc(c(R * 1.10, -.20), .0115 * k, "brass", 9, True), **W0)
            d = norm(b.p(f"forearm.{s}") - o)
            S = [[o + d * (t * .11 + .035) * k + (.088 + .030 * t * t) * k * (norm(np.cross(Z, d)) * g * math.cos(a_) + Z * math.sin(a_)) * (1 + .05 * abs(math.cos(a_ * 4))) for a_ in np.linspace(-1.9, 1.9, 31)] for t in np.linspace(0, 1, 6)]
            G = np.array(S); W1 = {f"shoulder__{s}": .15, f"upper_arm__{s}": .85}; m.add(H.coque(G, "nacre" if not bow else "leather", .005, out=o + d * .08), **W1); m.add(H.jonc(G[-1], .0085 * k, "brass", 8), **W1)
        m.boots(s, "leather", tall=.35)
    toes(m, "leather")
    bracers(m, "leather_dark", "brass", .15, .92, .012)
    if not bow:
        greaves(m, "brass", "brass")
    else:
        quiver(m, "leather_dark")
    if captain:
        cape(m)
    hands(m, "leather_dark" if not bow else "skin", .003 if not bow else 0)
    trousers(m, "leather_dark", grow=.010)
    m.write(name)


def folk(name, body, kind="robe", grey=False, hat_=True, lady=False, seed=3):
    """Gens de Tournecoque : tuniques à festons, gilets de cuir, bonnets en colimaçon."""
    m = Gnome(body); b, k = m.b, m.k
    kid = body in ("gnome_boy", "gnome_girl"); hm = "hair_grey" if grey else "hair_gnome"
    face(m, beard=1.0, brow=.6, lash=hm, scalp=0)
    waist = b.p("spine.001")[1] + (.02 if lady else -.002)
    top = hauberk(m, "linen" if kind == "forge" else "cloth", grow=.014)
    top.ao = np.clip(.86 + .14 * np.sin(top.V[:, 1] * 65 + top.V[:, 0] * 25), .6, 1)
    long = b.p("foot.L")[1] + .035 if kind == "robe" else b.p("shin.L")[1] + .015
    sk = m.skirt(waist, long, .020, "cloth", trim="brass", flare=.085, depth=.016, folds=8, slits=False, n=16)
    if kind in ("forge", "moulin"):
        apron(m, top, sk, "leather_dark" if kind == "forge" else "linen", .15, b.p("neck")[1] - .07)
    if not kid:
        ruff(m, "nacre" if kind != "forge" else "leather")
        valves(m, over([sk]), waist - .004, 12, .070, .036, .006, "nacre" if kind == "robe" else "leather", legs=True, zc=b.p("hips")[2], lift=.02) if kind != "forge" else None
    m.belt(waist, .030, "leather_dark", h=.034 if not kid else .026)
    if kind == "forge":
        for s in "LR":
            m.add(m.sleeve(s, .74, 1.08, lambda t, a: .020 + .005 * math.sin(t * 9 + a), "linen", n=5, soft=(2, 1)).solid(.004), W=m.arm[s])
        m.flesh(lambda n: n.startswith(("forearm", "hand", "f_", "thumb")), "skin")
    else:
        sleeves(m, "cloth2", fore="cloth2", grow=.014); hands(m)
    if hat_:
        hat(m, "cloth2" if kind != "robe" else "cloth", 1.0 if not kid else .8)
        puff(m, hm, count=110, rim=.030, length=.075, lift=-.15, seed=seed)
    else:
        coarse(hair, m, hm, grow=.008, low=-.045)
        pompons(m, hm) if lady else puff(m, hm, seed=seed, count=330 if not kid else 240, length=.095)
    if not kid:
        goatee(m, hm, L=0 if lady else .19 if grey else .10, count=34 if not grey else 60, seed=seed)
    trousers(m, "leather_dark", grow=.010)
    for s in "LR":
        m.boots(s, "leather", tall=.45)
    toes(m, "leather")
    m.write(name)


def arms():
    """Sabre à crochet, arbalète à ressort, perche à moulinet tranchant, lance, rondache en coquille."""
    W = {}
    guard = spire((0, .055, 0), .066, .034, "shell", turns=2.6, sides=8, per=14, flat=.7)
    bend = lambda y: .18 * max(0, y - .15) ** 2
    prof = [(y, bend(y) - w, bend(y) + w * .9) for y, w in ((.08, .024), (.25, .032), (.45, .038), (.60, .042), (.72, .036))]
    hook = [(.72, bend(.72) - .036, bend(.72) + .032), (.79, bend(.79) - .055, bend(.79) + .022), (.85, bend(.85) - .100, bend(.85) - .008), (.890, bend(.890) - .155, bend(.890) - .065), (.898, bend(.898) - .200, bend(.898) - .190)]
    W["crochet_gnome"] = [blade(prof, .0085, "blade"), blade(hook, .0085, "blade"), guard, grip(-.10, .05, .0155, "leather"), ball((0, -.115, 0), (.030, .030, .030), "nacre", 6, 10)]
    shaft = lambda a, c, r=.014, mat="wood": loft([(0, y, 0) for y in np.linspace(a, c, 8)], X, Z, None, M=10, radius=lambda t, q: r, grow=0, mat=mat)
    # Perche : six pales d'acier en moulinet derrière un fer de pique.
    steel = []
    for i in range(6):
        a = i * math.pi / 3
        q, u = np.meshgrid(np.linspace(0, 1, 5), np.linspace(0, 1, 4), indexing="ij")
        an = a + u * .72 * (.4 + .6 * q); r = .030 + .185 * q * (1 - .15 * u)
        P = np.stack([.05 * u ** 1.3 * np.sin(q * 2.4) + .004, 1.06 + np.sin(an) * r, np.cos(an) * r], 2)
        steel.append(sheet(P, np.stack([q * .2, u * .1], 2), "blade", (1, 0, 0)).solid(.003))
    W["perche_moulinet"] = [shaft(-.36, 1.22, .0165), grip(-.30, .12, .020, "leather"), ball((0, -.37, 0), (.022, .03, .022), "brass", 6, 10), ball((.016, 1.06, 0), (.030, .036, .036), "brass", 6, 12),
                            blade([(1.20, -.010, .010), (1.26, -.030, .030), (1.36, -.020, .020), (1.50, -.001, .001)], .009, "blade"), cord([(0, .14, 0), (0, .17, 0)], .024, "brass", 10)] + steel
    W["lance_gnome"] = [shaft(-.70, 1.10, .0165), shaft(1.05, 2.12, .0130), grip(-.12, .10, .020, "leather"), spire((0, .15, 0), .070, .045, "shell", turns=3, sides=8, per=14, flat=.7), ball((0, -.70, 0), (.020, .028, .020), "brass", 6, 8),
                        blade([(2.12, -.008, .008), (2.19, -.024, .024), (2.28, -.017, .017), (2.40, -.001, .001)], .009, "blade"), ball((0, 2.10, 0), (.017, .03, .017), "brass", 6, 8)] + vanes((0, 1.86, .030), .15, 6)
    lath = lambda y, L, r: cord([np.array([x, y - .12 * (abs(x) / L) ** 1.6, .0]) for x in np.linspace(-L, L, 15)], r * 1.5, "brass")
    tip = [.25, .36 - .0]
    W["arbalete_gnome"] = [box((0, .07, 0), (.042, .70, .046), "wood", bevel=.25), box((0, -.25, -.03), (.038, .16, .08), "wood", bevel=.3), lath(.36, .26, .009), lath(.31, .20, .008),
                           cord([np.array([-.26, .24, 0]), np.array([0, .10, .032]), np.array([.26, .24, 0])], .0022, "bone"), box((0, .10, .030), (.028, .03, .02), "brass"), box((0, .02, -.045), (.012, .14, .012), "iron"),
                           ball((0, .33, 0), (.030, .045, .032), "brass", 6, 10)]
    # Le ressort : une coquille de laiton montée sur le côté, avec sa manivelle.
    sp = spire((0, 0, 0), .060, .030, "shell", turns=3, sides=8, per=14, flat=.8); M_ = np.array([[0, 1, 0], [1, 0, 0], [0, 0, -1]], float)
    sp.V = sp.V @ M_.T + [.030, .06, 0]
    W["arbalete_gnome"] += [sp, cord([(.066, .06, 0), (.088, .06, 0), (.088, .005, .03)], .005, "iron"), ball((.092, .002, .03), (.011, .011, .011), "wood", 5, 8)]
    # Rondache : une coquille plate vue de face, la spirale en relief.
    R = .285; g = 2.25
    th, q = np.meshgrid(np.linspace(0, 2 * math.pi, 73), np.linspace(0, 1, 30) ** .8, indexing="ij")
    rho = .010 + (R - .010) * q
    w = np.log(rho / R) / math.log(g) - th / (2 * math.pi) + 1e-6; f = w - np.floor(w)
    width = rho * g ** (.5 - f) * .36
    z = .085 * (1 - (rho / R) ** 2) + .020 + width * .42 * np.sqrt(np.clip(1 - (2 * f - 1) ** 2, 0, 1)) * np.clip((R - rho) / .03, 0, 1)
    P = np.stack([np.cos(th) * rho, np.sin(th) * rho, z], 2)
    # Le saut de f d'un tour au suivant déchirerait l'image : bandes lues sur une seule période, symétriques.
    disc = sheet(P, np.stack([.5 - .5 * np.abs(2 * f - 1), th / (2 * math.pi) * 2], 2), "shell", (0, 0, 1), angle=80)
    disc.ao = np.clip(.45 + .75 * np.sqrt(np.clip(1 - (2 * f - 1) ** 2, 0, 1)), .4, 1).ravel()
    B = P.copy(); B[..., 2] = .085 * (1 - (rho / R) ** 2) + .004
    back = sheet(B, np.stack([P[..., 0], P[..., 1]], 2), "wood_dark", (0, 0, -1))
    a = np.linspace(0, 2 * math.pi, 49)
    W["rondache_gnome"] = [disc, back, cord(np.stack([np.cos(a) * R, np.sin(a) * R, a * 0 + .014], 1), .0175, "brass", 9), ball((0, 0, .118), (.046, .046, .030), "brass", 6, 12)]
    for y in (-.11, .11):
        W["rondache_gnome"].append(cord([(x, y, .085 * (1 - (x * x + y * y) / R ** 2) - .004) for x in np.linspace(-.23, .23, 9)], .011, "wood", 6))
    W["rondache_gnome"] += [cord([(x, y, .050 - .055 * math.sin((y + .11) / .22 * math.pi)) for y in np.linspace(-.11, .11, 9)], .011, "leather_dark", 6) for x in (-.06, .06)]
    for name, ps in W.items():
        for p in ps:
            p.W = np.zeros((len(p.V), 1)) + 1
        export_static(OUT + "../weapons/" + name + ".glb", ps)


def horns():
    """Cornes de bélier enroulées du cheval gnome (repère de la tête : voir build_horse.py)."""
    c_, s_ = math.cos(.98), math.sin(.98)
    o, d, u = np.array([0, 1.90, .94]), np.array([0, -s_, c_]), np.array([0, c_, s_])
    parts = []
    for s in (1, -1):
        t = np.linspace(0, 1, 40); a = 1.9 - t * 7.6; R = .195 * (1 - .76 * t)
        c = o + d * .060 + u * .000
        P = c + d * (np.cos(a) * R * .95 - .060)[:, None] + u * (np.sin(a) * R)[:, None] + np.array([s, 0, 0]) * (.050 + .125 * t ** .8)[:, None]
        q = cord(P, 1.0, "tusk", sides=10)
        for i in range(40):
            r = .044 * (1 - .80 * t[i]) * (1 + .09 * math.sin(i * 2.1)); q.V[i * 10:i * 10 + 10] = P[i] + (q.V[i * 10:i * 10 + 10] - P[i]) * r
        q.ao = np.clip(np.repeat(.78 + .22 * np.sin(np.arange(40) * 2.1), 10), .4, 1)
        parts.append(q)
        parts.append(cord([P[0] + (np.array([0, math.cos(w), math.sin(w)])) * .046 for w in np.linspace(0, 2 * math.pi, 15)], .006, "brass"))
    for p in parts:
        p.W = np.zeros((len(p.V), 1)) + 1
    export_static(OUT + "../weapons/cornes_belier.glb", parts)


def emblem():
    """Emblème : une spirale et huit ailes de moulinet autour."""
    from PIL import Image
    n = 2048
    y, x = np.mgrid[0:n, 0:n] / (n / 2) - 1; y = -y
    r, a = np.hypot(x, y), np.arctan2(y, x)
    w = np.log(np.maximum(r, .01) / .52) / math.log(2.1) - a / (2 * math.pi)
    f = w - np.floor(w)
    sp = (r < .52) & (r > .035) & (f > .30)
    k = (a / (2 * math.pi) * 8) % 1
    wing = (r > .58) & (r < .92 - .26 * k) & (k < .80) & (k > .04)
    im_ = Image.fromarray(((sp | wing) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS)
    im = Image.new("RGBA", (512, 512), (255, 255, 255, 0)); im.putalpha(im_)
    im.save(OUT + "../textures/embleme_spirale.png")


GNOMES = {
    "gnome_crochet": lambda: fighter("gnome_crochet", "gnome_a"), "gnome_crochet_b": lambda: fighter("gnome_crochet_b", "gnomide_b", lady=True, shell_="shell_b"), "gnome_crochet_c": lambda: fighter("gnome_crochet_c", "gnome_b", helm=False, seed=5), "gnome_crochet_d": lambda: fighter("gnome_crochet_d", "gnome_b", seed=7, shell_="shell_b"),
    "gnome_tireur": lambda: fighter("gnome_tireur", "gnome_b", "tir", seed=4), "gnome_tireur_b": lambda: fighter("gnome_tireur_b", "gnomide_a", "tir", helm=False, lady=True), "gnome_tireur_c": lambda: fighter("gnome_tireur_c", "gnome_a", "tir", helm=False, seed=6),
    "gnome_garde": lambda: fighter("gnome_garde", "gnomide_b", "garde", lady=True), "gnome_garde_nu": lambda: fighter("gnome_garde_nu", "gnomide_b", "garde", helm=False, lady=True),
    "gnome_marchande": lambda: folk("gnome_marchande", "gnomide_a", lady=True), "gnome_ancien": lambda: folk("gnome_ancien", "gnome_old", grey=True, seed=6), "gnome_forgeron": lambda: folk("gnome_forgeron", "gnome_b", "forge", hat_=False),
    "gnome_meunier": lambda: folk("gnome_meunier", "gnome_a", "moulin", seed=5), "gnome_meuniere": lambda: folk("gnome_meuniere", "gnomide_b", "moulin", lady=True, hat_=False),
    "gnome_garcon": lambda: folk("gnome_garcon", "gnome_boy", "tunique", hat_=False), "gnome_fillette": lambda: folk("gnome_fillette", "gnome_girl", "robe", lady=True),
    "armes": arms, "cornes": horns, "embleme": emblem,
}
if __name__ == "__main__":
    for n in sys.argv[1:] or GNOMES:
        GNOMES[n]()
