"""Personnages et armes des nains (Droite). Usage : ~/bl/bin/python tools/build_dwarf_folk.py [nom…]
Une tête de moins qu'un homme, larges comme une porte ; bronze coulé, écailles à six pans, barbes et nattes baguées."""
import tempfile
import build_elf_folk as E
import heroique as H
from build_elf_folk import *
from build_characters import _kin

TMP = tempfile.mkdtemp()
FACE = {"head/head-square": .5, "chin/chin-width-incr": .8, "nose/nose-width2-incr": .8, "nose/nose-width3-incr": .6, "nose/nose-scale-depth-incr": .5, "eyebrows/eyebrows-trans-down": .6, "eyebrows/eyebrows-trans-forward": .6, "cheek/lr-cheek-volume-incr": .5}
WIFE = {"head/head-oval": .2, "cheek/lr-cheek-volume-incr": .7, "cheek/lr-cheek-bones-incr": .5, "chin/chin-width-incr": .2, "nose/nose-width2-incr": .4, "nose/nose-point-up": .3, "eyes/lr-eye-scale-incr": .3, "mouth/mouth-angles-up": .2}
BODIES |= {
    "nain_a": _kin("man_strong", 1, t=both(FACE | {"nose/nose-hump-incr": .5, "head/head-age-incr": .5})),
    "nain_b": _kin("man_strong", .97, t=both(FACE | {"nose/nose-point-down": .4, "head/head-fat-incr": .5, "head/head-age-incr": .8})),
    "nain_old": _kin("man_old", 1.03, t=both(FACE | {"nose/nose-hump-incr": .9, "eyes/lr-eye-bag-incr": .6})),
    "naine_a": _kin("woman", 1.02, t=both(WIFE)),
    "naine_b": _kin("woman", 1.04, t=both(WIFE | {"head/head-square": .4, "head/head-age-incr": .4, "nose/nose-hump-incr": .3})),
    "nain_boy": (1.22, dict(BODIES["boy"][1])), "nain_girl": (1.18, dict(BODIES["girl"][1])),
}
TALL = {"nain_a": 1.50, "nain_b": 1.46, "nain_old": 1.45, "naine_a": 1.42, "naine_b": 1.45, "nain_boy": 1.02, "nain_girl": .98}


SHAPE = {}    # autres silhouettes : corps -> (largeur, profondeur, tête, jambes, tronc, longueur des bras)


def squat(kind):
    """Écrit la « cible » qui tasse ce corps : jambes courtes, tronc et cou épais, grosse tête."""
    if kind not in TALL:
        return
    _, targets = BODIES[kind]
    V = Body.src[0].copy()
    for name, k in targets.items():
        f = MH + "targets/" + name + ".target"
        if os.path.exists(f):
            for l in open(f):
                if l[0] != "#" and l.strip():
                    i, x, y, z = l.split(); V[int(i)] += k * np.array([float(x), float(y), float(z)])
    faces = Body.src[2]
    skin = np.unique([c[0] for f in faces["body"] for c in f])
    sk = json.load(open(MH + "rigs/default.mhskel"))
    J = lambda b: V[sk["joints"][sk["bones"][b]["head"]]].mean(0)
    low, hip, neck, head, arm = V[skin][:, 1].min(), J("upperleg01.L")[1], J("neck01")[1], J("head")[1], abs(J("upperarm01.L")[0])
    kid = "boy" in kind or "girl" in kind
    lady = kind.startswith("naine")
    wide, deep, skull_ = (1.14, 1.12, 1.08) if kid else (1.27, 1.24, 1.16) if lady else (1.34, 1.28, 1.20)
    legs, trunk, reach = (.84, .96, 1.0) if kid else (.68, .90, .97)
    if kind in SHAPE:
        wide, deep, skull_, legs, trunk, reach = SHAPE[kind]
    P = V.copy()
    y = V[:, 1]
    st = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
    P[:, 1] = np.where(y < hip, low + (y - low) * legs, low + (hip - low) * legs + (y - hip) * trunk)
    up = st(neck - .2, head + .2, y) * (np.abs(V[:, 0]) < arm * .75)
    top = low + (hip - low) * legs + (neck - hip) * trunk
    headish = top + (y - neck) * skull_ * (.98 if not kid else 1)
    P[:, 1] = P[:, 1] * (1 - up) + headish * up
    sx, sz = wide + (skull_ - wide) * up, deep + (skull_ - deep) * up
    ax = np.abs(V[:, 0])
    # Les bras épaississent sans s'allonger.
    P[:, 0] = np.sign(V[:, 0]) * np.where(ax < arm, ax * sx, arm * wide + (ax - arm) * reach)
    zc = V[np.abs(y - neck) < .3][:, 2].mean()
    P[:, 2] = zc + (V[:, 2] - zc) * sz
    D = P - V
    path = os.path.join(TMP, kind)
    with open(path + ".target", "w") as f:
        for i in np.nonzero(np.abs(D).max(1) > 1e-5)[0]:
            f.write("%d %.5f %.5f %.5f\n" % (i, *D[i]))
    BODIES[kind] = (TALL[kind], dict(targets) | {os.path.relpath(path, MH + "targets"): 1.0})


class Nain(Maker):
    def __init__(self, body, hero=None):
        if Body.src is None:
            Body(rig, {}, 1.8)
        if not any("/" + body in k and ".." in k for k in BODIES[body][1]):
            squat(body)
        super().__init__(body, hero=hero or dict(hand=1.14, forearm=1.10, foot=1.14, shin=1.05, chest=1.02))
        self.head = self.b.bvh
        self.k = {"nain_boy": .86, "nain_girl": .84, "naine_a": 1.05, "naine_b": 1.07}.get(body, 1.14)


def hex_plate(S, side, w, mat="bronze", cup=.2, full=.4, n=6, c=5, rib=True, thick=0, base=1.0):
    """Écaille coulée : bas en pointe à trois pans, bombée, un clou en haut."""
    S = np.array(S, float); t0 = np.linspace(0, 1, len(S)); t = np.array([0, .35, .68, .86, 1.0])
    C = np.stack([np.interp(t, t0, S[:, i]) for i in range(3)], 1); d = norm(np.gradient(C, axis=0))
    side = np.broadcast_to(np.asarray(side, float), C.shape); side = norm(side - d * (side * d).sum(1)[:, None]); nrm = np.cross(side, d)
    W = w * np.array([1, 1, 1, .78, .42]); s = np.array([-1, -.8, 0, .8, 1]); hgt = np.array([0, 1, 1.25, 1, 0]) * .0055
    if nrm[2] @ (C[2] - [0, C[2][1], 0]) < 0:
        nrm = -nrm
    V = (C[:, None] + side[:, None] * (s[None] * W[:, None])[..., None] + nrm[:, None] * (hgt[None] * np.array([.4, 1, 1, .9, .2])[:, None])[..., None]).reshape(-1, 3)
    F = [[i * 5 + j, i * 5 + j + 1, (i + 1) * 5 + j + 1, (i + 1) * 5 + j] for i in range(4) for j in range(4)]
    L = np.linalg.norm(np.diff(C, axis=0), axis=1).sum(); u = S[0][0] * 7 + S[0][1] * 3
    uv = np.stack([u + np.tile(s, 5) * w, np.repeat(t * L, 5)], 1)
    q = Part(V, F, [[tuple(uv[k]) for k in f] for f in F], mat, angle=28)
    if q.face_normals()[5] @ nrm[1] < 0:
        q.F = [f[::-1] for f in q.F]; q.UV = [u[::-1] for u in q.UV]
    q.ao = np.clip(np.repeat([.55, .8, 1, 1, 1.0], 5) * np.tile([.8, 1, 1, 1, .8], 5), .4, 1)
    out = [q]
    if rib:
        out.append(ball(C[1] + nrm[1] * .007, [.0062] * 3, "brass", n=3, m=6))
    return out


def scales(m, tree, y0, count, length, w, grow, mat="bronze", **k):
    old = E.leaf_plate
    E.leaf_plate = hex_plate
    try:
        E.drape(m, tree, y0, count, length, w, grow, mat, **k)
    finally:
        E.leaf_plate = old


def gorget(m, mat="leather"):
    """Collet d'écailles de cuir, posé sur les épaules."""
    b, k = m.b, m.k
    n = b.p("neck")
    for row, (r0, r1, count) in enumerate(((.110, .185, 15), (.072, .135, 13))):
        for i in range(count):
            a = 2 * math.pi * (i + .5 * row) / count; o = np.array([math.sin(a), 0, math.cos(a) * .85])
            pts = []
            for r in np.linspace(r0, r1, 3):
                h = b.bvh.find_nearest(Vector(tuple(n + o * r * k + [0, .015 * k - (r - .07) * .75 * k, .012])))
                pts.append(np.array(h[0]) + np.array(h[1]) * (.030 + .006 * row))
            for q in hex_plate(pts, np.cross(o, U), .040 * k if row == 0 else .030 * k, mat):
                m.add(q, spine__003=.85, neck=.15)


def ring_at(p, d, r, h=.016, mat="brass"):
    """Bague large autour d'une natte."""
    d = norm(np.array(d, float))
    u = norm(np.cross(d, [.3, .1, .9])); v = np.cross(d, u)
    q = loft([np.array(p) + d * h * t for t in (-.5, -.3, .3, .5)], u, v, None, M=10, grow=0, mat=mat, radius=lambda t, a: r * (1.0 if 0 < t < 1 else .86), angle=40)
    return q


def strand(P, r, mat, shape, flat=.7, sides=6):
    n = len(P); q = cord(P, 1.0, mat, sides=sides)
    for j in range(n):
        q.V[j * sides:j * sides + sides] = P[j] + (q.V[j * sides:j * sides + sides] - P[j]) * np.array([1.15, 1, flat]) * r * shape(j / (n - 1))
    q.UV = [[(u * 1.0 + P[0][0] * 9, v * 6) for u, v in f] for f in q.UV]
    return q


def braid(m, P, r, mat, W, rings=(.55, .95), tail=.05):
    """Natte à trois brins le long de P, deux bagues de bronze, un toupet au bout."""
    P = np.array(P, float); n = len(P); d = norm(np.gradient(P, axis=0))
    u = norm(np.cross(d, [0, .05, 1.0])); v = np.cross(d, u)
    L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    for i in range(3):
        a = L / r * 1.15 + i * 2 * math.pi / 3
        Q = P + u * (np.cos(a) * r * .62)[:, None] + v * (np.sin(2 * a) * r * .34)[:, None]
        q = strand(Q, r * .74, mat, lambda t: 1 - .25 * t, 1.0)
        q.ao = np.clip(.62 + .38 * np.tile([.9, 1, .9, .6, .5, .6], n), .3, 1)
        W(q); m.parts.append(q)
    for t in rings:
        i = int(t * (n - 1)); q = ring_at(P[i], d[i], r * 1.22, r * 1.1); W(q); m.parts.append(q)
    e = P[-1]
    for i in range(5):
        a = i * 1.26; o = np.array([math.cos(a), 0, math.sin(a)]) * r
        q = strand(np.array([e + o * .3, e + o * .75 + d[-1] * tail * .5, e + o * .5 + d[-1] * tail]), r * .55, mat, lambda t: 1 - .85 * t); W(q); m.parts.append(q)


def hang(m, top):
    """Poids d'une barbe ou d'une natte : la tête en haut, la poitrine plus bas."""
    def f(q):
        W = np.zeros((len(q.V), len(rig.names)))
        t = np.clip((top - q.V[:, 1]) / .16, 0, 1)
        W[:, rig.index["DEF-head"]] = 1 - t; W[:, rig.index["DEF-spine.003"]] = t * .9; W[:, rig.index["DEF-spine.002"]] = t * .1
        q.W = W
    return f


def beard(m, mat="hair_nain", tails=2, low=None, seed=3, over_=.045, full=1.0):
    """Barbe : des mèches de la mâchoire jusqu'au sternum, puis une, deux ou trois nattes baguées ; moustaches tombantes."""
    b, k = m.b, m.k
    c, rx, rz, top = E.head_axes(m)
    rng = np.random.default_rng(seed)
    chest = b.p("spine.003")[1]
    low = low if low is not None else b.p("spine.001")[1] + .03
    mid = b.p("neck")[1] - .085 * k
    hit = lambda a, y: (lambda h: np.array(h) if h is not None else None)(b.bvh.ray_cast(Vector((math.sin(a) * .5, y, c[2] + math.cos(a) * .5)), Vector((-math.sin(a), 0, -math.cos(a))), .6)[0])
    def front(x, y):
        h = b.bvh.ray_cast(Vector((x, y, 1.0)), Vector((0, 0, -1)), 1.5)[0]
        return h[2] if h is not None else 0.0
    W = hang(m, c[1] - .125 * k)
    ends = {1: [0], 2: [-.055, .055], 3: [-.085, 0, .085]}[tails]
    for layer, (count, r, lift) in enumerate([(19, .0165, .014), (16, .0150, .004)]):
        for i in range(count):
            s = -1 + 2 * (i + .5) / count
            a = s * 1.42
            y0 = c[1] - (.082 - .060 * abs(s) ** 1.6 + .012 * layer) * k
            p0 = hit(a, y0)
            if p0 is None:
                continue
            o = np.array([math.sin(a), 0, math.cos(a)])
            e = min(ends, key=lambda x: abs(x - s * .085)) * k
            q = np.linspace(0, 1, 9); pts = []
            y1 = mid - .02 * (1 - abs(s)) * k
            for t in q:
                y = y0 + (y1 - y0) * t
                x = p0[0] * (1 + .10 * math.sin(t * math.pi)) * (1 - t ** 1.5) + (e + s * .020) * t ** 1.5
                zc = max(p0[2] + .012, front(x, y) + over_) if t > .35 else p0[2] + .012
                z = p0[2] * (1 - t) + max(zc, front(0, y1) + over_ * .9) * t + (.030 * math.sin(t * math.pi) + lift) * k * (1 - .5 * abs(s))
                pts.append([x + o[0] * .004, y, z])
            P = np.array(pts); P[:, 2] = gaussian_filter(P[:, 2], .8, mode="nearest")
            g = strand(P, r * k * full, mat, lambda t: .75 + .55 * math.sin(math.pi * min(1, t * .9 + .15)), .85)
            g.ao = np.clip(.62 + .38 * np.tile([.9, 1, .9, .6, .5, .6], len(P)) + rng.uniform(-.08, .08), .35, 1)
            W(g); m.parts.append(g)
    for x in ends:
        y = np.linspace(mid + .012 * k, low + .03 * abs(x / .05) * (tails == 3), 26)
        P = np.array([[x * k * (1 - .15 * t), yy, 0] for t, yy in zip(np.linspace(0, 1, 26), y)])
        P[:, 2] = np.maximum.accumulate([front(p[0], p[1]) for p in P[::1]]) * 0 + np.array([max(front(p[0], p[1]), front(p[0], mid) - .03) for p in P]) + over_ + .004
        P[:, 2] = gaussian_filter(P[:, 2], 2, mode="nearest")
        braid(m, P, (.030 if tails == 1 else .023 if tails == 2 else .019) * k, mat, W, (.08, .55, .96))
    for s in (1, -1):    # moustaches
        for j in range(4):
            y0 = c[1] - (.056 + .004 * j) * k
            pts = []
            for t in np.linspace(0, 1, 11):
                a = s * (.05 + .62 * t ** .8); y = y0 - (.006 * t + .085 * t ** 2.2) * k
                h = hit(a, y); h = h if h is not None else pts[-1]
                o = np.array([math.sin(a), 0, math.cos(a)])
                pts.append(h * [1, 0, 1] + [0, y, 0] + o * (.010 + .030 * math.sin(t * math.pi * .6) - .002 * j) * k)
            g = strand(np.array(pts), .0095 * k, mat, lambda t: .55 + .75 * math.sin(math.pi * min(1, .15 + t * .75)) - .5 * max(0, t - .8), 1)
            g.ao = np.clip(.66 + .34 * np.tile([.9, 1, .9, .6, .5, .6], len(pts)), .35, 1)
            m.add(g, head=1)


def plaits(m, mat="hair_nain", low=None, over_=.040, seed=2):
    """Deux grosses nattes, des tempes à la poitrine ; cheveux tirés en arrière."""
    b, k = m.b, m.k
    c, rx, rz, top = E.head_axes(m)
    low = low if low is not None else b.p("spine.002")[1]
    W = hang(m, c[1] - .07 * k)
    for s in (1, -1):
        P = []
        for t in np.linspace(0, 1, 34):
            y = c[1] + .005 * k + (low - c[1]) * t
            x = s * (rx * (1.13 + .28 * math.sin(min(1, t * 2.2) * math.pi / 2)))
            h = b.bvh.ray_cast(Vector((x, y, 1.0)), Vector((0, 0, -1)), 1.6)[0]
            z = h[2] + over_ if h is not None and y < b.p("neck")[1] + .02 else c[2] - .012 * k
            P.append([x, y, z])
        P = np.array(P); P[:, 2] = gaussian_filter(P[:, 2], 3, mode="nearest")
        braid(m, P, .026 * k, mat, W, (.02, .62, .97), .07)


def scalp(m, mat="hair_nain", knot=True):
    k = m.k
    hair(m, mat, grow=.016, low=-.060)
    if knot:    # queue nouée haut, baguée
        c, rx, rz, top = E.head_axes(m)
        t = np.linspace(0, 1, 16)
        P = np.stack([t * 0, c[1] + (.085 + .05 * np.sin(t * 2.6) - .20 * t ** 2) * k, c[2] - rz - (.000 + .085 * np.sin(t * 1.9)) * k], 1)
        braid(m, P, .024 * k, mat, lambda q: q.rigid(rig, head=1), (.10, .9), .06)


def bell_helm(m, tall=1.0, nose=True, crown=False, mat="bronze"):
    """Casque coulé comme une cloche : lèvre évasée, cordon, anse au sommet. Le capitaine porte une couronne d'orgues."""
    k = m.k
    prof = [(.012, 1.46), (.020, 1.47), (.034, 1.24), (.060, 1.14), (.095, 1.08), (.126, .97), (.148, .78), (.162, .50), (.168, .20), (.169, .03)]
    prof = [(y if y < .05 else .05 + (y - .05) * tall, r) for y, r in prof]
    p, c, R, ring = skull(m, prof, mat, grow=.012, M_=40)
    ring(.016, 1, .0115, "brass"); ring(prof[3][0], 3, .0080, "brass"); ring(prof[6][0], 6, .0070, "brass")
    for a in np.linspace(0, 2 * math.pi, 17)[:-1]:
        m.add(ball((0, c[1] + prof[4][0] * k, c[2]) + (R(4, a) + .002) * np.array([math.sin(a), 0, math.cos(a)]), np.array([.0115] * 3) * k, "brass", n=4, m=7), head=1)
    o = np.array([0, c[1] + prof[-1][0] * k, c[2]])
    for e in (X, Z):
        m.add(cord([o + np.array(e, float) * math.cos(t) * .036 * k + np.array(U) * (math.sin(t) * .050 + .004) * k for t in np.linspace(-.2, math.pi + .2, 12)], .0105 * k, mat), head=1)
    if nose:
        m.add(box((0, c[1] - .012 * k, c[2] + R(3, 0) + .008), (.020 * k, .085 * k, .007), mat, bevel=.25), head=1)
        m.add(ball((0, c[1] - .052 * k, c[2] + R(3, 0) + .010), np.array([.014, .016, .007]) * k, "brass", n=4, m=6), head=1)
    if crown:
        for i in range(13):
            a = (i - 6) * .30
            d = np.array([math.sin(a), 0, math.cos(a)]); q0 = np.array([0, c[1] + .045 * k, c[2]]) + d * (R(2, a) + .006)
            hgt = (.205 - .016 * abs(i - 6) + .016 * (i % 2)) * k
            pr = loft([q0 + np.array(U) * y for y in (0, hgt * .97, hgt)], X, Z, None, M=6, grow=0, mat="iron", radius=lambda t, a_: .0190 * k * (.84 if t == 1 else 1), angle=20)
            pr.F.append([12 + j for j in range(6)]); pr.UV.append([(0, 0)] * 6)
            if pr.face_normals()[-1][1] < 0:
                pr.F[-1] = pr.F[-1][::-1]
            m.add(pr, head=1)


def big_belt(m, y, grow=.040):
    b, k = m.b, m.k
    H.ceinturon(m, y, "leather_dark", "brass", h=.088, grow=grow + .004, boss=.03)
    z = b.bvh.ray_cast(Vector((0, y, 1)), Vector((0, 0, -1)), 2)[0][2] + grow * k + .010
    a = np.arange(6) * math.pi / 3
    hexa = lambda r, d, mat: (lambda q: (q.F.append([6 + j for j in range(6)]), q.UV.append([(0, 0)] * 6), q)[2])(loft([(0, y, z + d0) for d0 in (0, d)], X, U, None, M=6, grow=0, mat=mat, radius=lambda t, a_: r, angle=20))
    for r, d, mat in ((.078, .014, "bronze"), (.056, .024, "brass"), (.034, .030, "iron")):
        q = hexa(r * k, d, mat)
        if q.face_normals()[-1][2] < 0:
            q.F[-1] = q.F[-1][::-1]
        m.add(q, hips=.7, spine__001=.3)


def fighter(name, body, kind="marteau", helm=True, tails=2, woman_=False, seed=3):
    """Battant (marteau et pavois), tireur (arbalète) ou maîtresse de fonte (capitaine)."""
    m = Nain(body, dict(hand=1.30, forearm=1.22, foot=1.26, shin=1.12, chest=1.06)); b, k = m.b, m.k
    waist = b.p("spine.001")[1] - .005
    captain = kind == "garde"
    face(m, beard=1.0 if woman_ else .15, brow=.2, lash="hair_nain", scalp=3)
    n0 = len(m.parts)
    coarse(hauberk, m, "mail" if kind != "tir" else "padding", grow=.016)
    t = over(m.parts[n0:n0 + 1])
    low = b.p("shin.L")[1] - (.06 if captain else .0)
    sk = m.skirt(waist, low, .026, "cloth", trim="brass", flare=.07, depth=.014, folds=9)
    hem = over([sk])
    if kind != "tir":
        y0 = b.p("neck")[1] - .050 * k; rows = 5
        step = (y0 - waist) / rows
        for r in range(rows):
            scales(m, t, y0 - step * r, 17, step * 1.55, .050 * k, .007 + .002 * (rows - r), "bronze" if r % 2 == 0 or captain else "iron", phase=.5 * (r % 2), rib=r % 2 == 0)
        scales(m, hem, waist - .006, 15, .19, .056 * k, .008, "bronze", legs=True, zc=b.p("hips")[2], lift=.03, rib=True)
    else:
        gorget(m)
        scales(m, hem, waist - .006, 13, .15, .062 * k, .008, "leather", legs=True, zc=b.p("hips")[2], lift=.03, rib=True)
    sleeves(m, "cloth2", fore="cloth2", grow=.012)
    big_belt(m, waist + .006, .044 if kind != "tir" else .034)
    if helm:
        bell_helm(m, 1.0 if kind != "tir" else .80, nose=kind != "tir", crown=captain)
        coarse(hair, m, "hair_nain", grow=.010, low=-.060)
    else:
        scalp(m, knot=not woman_ or not captain)
    if woman_:
        plaits(m, low=b.p("spine.001")[1] + .06, over_=.062 if kind != "tir" else .05)
    else:
        beard(m, tails=tails, over_=.058 if kind != "tir" else .048, seed=seed)
    for s in "LR":
        if kind != "tir":
            # Épaule coulée comme une cloche, à deux lèvres, un écrou à six pans au sommet.
            o, ax, R, P, W0 = H.epauliere(m, s, "bronze", "brass", R=.192 if captain else .172, tiers=2, rim=.0125, rivets=8, crest=False, guard=.100 if captain else .0, mat2="iron")
            u = norm(np.cross(ax, Z)); v = np.cross(ax, u)
            for r_, lo, hi, mat in ((.062, .70, .92, "iron"), (.036, .80, 1.06, "brass")):
                q = loft([o + ax * R * t for t in (lo, hi)], u, v, None, M=6, grow=0, mat=mat, radius=lambda t, a_, r_=r_: r_ * k, angle=20); q.F.append([6 + j for j in range(6)]); q.UV.append([(0, 0)] * 6)
                if q.face_normals()[-1] @ ax < 0:
                    q.F[-1] = q.F[-1][::-1]
                m.add(q, **W0)
        m.boots(s, "leather_dark", tall=.30)
    bracers(m, "bronze" if kind != "tir" else "leather_dark", "brass", .12, .92, .018)
    if kind != "tir":
        greaves(m, "bronze", "brass")
    else:
        H.epauliere(m, "L", "leather", "brass", R=.160, tiers=2, rim=.0100, rivets=8, mat2="leather_dark")
        quiver(m, "leather_dark")
    if captain:
        cape(m)
    hands(m, "leather_dark", .004)
    trousers(m, "leather_dark", grow=.014)
    m.write(name)


def folk(name, body, kind="robe", tails=1, grey=False, hat=None):
    """Gens de Sonnebraise : tuniques épaisses à galon de bronze, tabliers de cuir, barbes et nattes."""
    m = Nain(body); b, k = m.b, m.k
    lady, kid = body.startswith("naine") or body == "nain_girl", body in ("nain_boy", "nain_girl")
    hm = "hair_grey" if grey else "hair_nain"
    face(m, beard=1.0 if lady or kid else .2, brow=.3 if not lady else .7, lash=hm, scalp=3)
    waist = b.p("spine.001")[1] + (.04 if lady else -.005)
    main = "linen" if kind == "forge" else "cloth"
    top = hauberk(m, main, grow=.017)
    top.ao = np.clip(.86 + .14 * np.sin(top.V[:, 1] * 55 + top.V[:, 0] * 25), .6, 1)
    for q in top.edge_trim(.0065, "brass", pick=lambda v: v[:, 1].min() > b.p("neck")[1] - .06):
        m.parts.append(q)
    long = b.p("foot.L")[1] + .03 if kind == "robe" else b.p("shin.L")[1] - .01
    sk = m.skirt(waist, long, .024, "cloth", trim="brass", flare=.07, depth=.016, folds=9, slits=kind != "robe", n=18)
    if kind in ("forge", "mine"):
        apron(m, top, sk, "leather_dark", .19, b.p("neck")[1] - .10)
    if not kid:
        gorget(m)
    big_belt(m, waist - .002, .034) if not kid else m.belt(waist, .030, "leather_dark", h=.035)
    if kind == "forge":
        for s in "LR":
            m.add(m.sleeve(s, .74, 1.08, lambda t, a: .024 + .006 * math.sin(t * 9 + a), "linen", n=5, soft=(2, 1)).solid(.004), W=m.arm[s])
        m.flesh(lambda n: n.startswith(("forearm", "hand", "f_", "thumb")), "skin")
        bracers(m, "leather_dark", "brass", .45, .92, .012)
    else:
        sleeves(m, "cloth2", fore="cloth2", grow=.015); hands(m)
    if hat == "cloche":
        bell_helm(m, .72, nose=False); coarse(hair, m, hm, grow=.010, low=-.060)
    else:
        scalp(m, hm, knot=not kid and not grey and (not lady or kind != "robe"))
    if lady:
        plaits(m, hm, low=b.p("spine.002")[1] - (.02 if not kid else -.02), over_=.045)
    elif not kid:
        beard(m, hm, tails=tails, low=b.p("hips")[1] - .02 if grey else None, over_=.048)
    trousers(m, "leather_dark", grow=.014)
    for s in "LR":
        m.boots(s, "leather", tall=.5)
    m.write(name)


def prism(y0, y1, r, mat, axis="y", at=(0, 0, 0), n=6, bevel=.006, squash=1.0):
    """Prisme à n pans, arêtes cassées, le long de y ou de z."""
    L = y1 - y0; u, v, w = {"y": (X, Z, U), "z": (X, U, Z)}[axis]
    u, v, w = (np.array(q, float) for q in (u, v, w))
    ts = [(y0, r - bevel), (y0 + bevel, r), (y1 - bevel, r), (y1, r - bevel)]
    V = [np.array(at) + w * t + (u * math.cos(a) * squash + v * math.sin(a)) * q for t, q in ts for a in np.arange(n) * 2 * math.pi / n + math.pi / n]
    F = [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(3) for j in range(n)] + [list(range(n))[::-1], [3 * n + j for j in range(n)]]
    uv = lambda f: [(V[q] @ u + V[q] @ v * .5, V[q] @ w + V[q] @ v * .3) for q in f]
    p = Part(np.array(V), F, [uv(f) for f in F], mat, angle=15)
    c = np.mean(V, axis=0); N = p.face_normals()
    bad = [(p.V[f].mean(0) - c) @ N[i] < 0 for i, f in enumerate(F)]
    p.F = [f[::-1] if q else f for f, q in zip(p.F, bad)]; p.UV = [f[::-1] if q else f for f, q in zip(p.UV, bad)]
    return p


def bell(at, R, H, mat="bronze", axis=(0, 0, 1), M_=18):
    """Petite cloche, lèvre vers `axis`."""
    d = norm(np.array(axis, float)); u = np.array(X, float); v = np.cross(d, u)
    prof = [(0, .02), (.02, .30), (.10, .52), (.30, .62), (.60, .70), (.80, .82), (.93, 1.0), (1.0, 1.04), (1.0, .88), (.7, .55), (.68, .01)]
    q = loft([np.array(at) + d * H * t for t, _ in prof], u, v, None, M=M_, grow=0, mat=mat, angle=45, radius=lambda t, a: R * prof[int(round(t * (len(prof) - 1)))][1])
    if q.face_normals()[3 * M_] @ (q.V[3 * M_] - np.array(at) - d * ((q.V[3 * M_] - np.array(at)) @ d)) < 0:
        q.F = [f[::-1] for f in q.F]; q.UV = [f[::-1] for f in q.UV]
    return q


def arms():
    """Marteau-battant, grand marteau, arbalète de bronze, pavois à six pans."""
    W = {}
    shaft = lambda a, c, r=.0185: loft([(0, y, 0) for y in np.linspace(a, c, 8)], X, Z, None, M=10, radius=lambda t, q: r, grow=0, mat="wood_dark")
    def head(y, s):
        return [prism(-.075 * s, .050 * s, .052 * s, "iron", "z", (0, y, 0)), prism(-.090 * s, -.072 * s, .060 * s, "bronze", "z", (0, y, 0)), bell((0, y, .030 * s), .080 * s, .115 * s), ball((0, y, .135 * s), np.array([.036, .036, .030]) * s, "iron", 6, 10),
                prism(y - .060 * s, y + .062 * s, .030 * s, "brass", at=(0, 0, 0)), blade([(y + .060 * s, -.016 * s, .016 * s), (y + .12 * s, -.011 * s, .011 * s), (y + .17 * s, -.001, .001)], .009 * s, "bronze")]
    W["marteau_nain"] = [shaft(-.16, .60), grip(-.14, .10, .0215), prism(-.20, -.15, .032, "bronze"), prism(.13, .16, .030, "brass")] + head(.57, 1.34)
    W["grand_marteau"] = [shaft(-.34, .92, .021), grip(-.30, .12, .0205), prism(-.40, -.33, .036, "bronze"), prism(.15, .19, .034, "brass"), prism(.50, .54, .032, "brass")] + head(.92, 1.75)
    lath = [np.array([x, .36 - .13 * (abs(x) / .30) ** 1.6, .0]) for x in np.linspace(-.30, .30, 17)]
    limb = cord(lath, 1.0, "bronze", sides=8)
    for i in range(17):
        limb.V[i * 8:i * 8 + 8] = lath[i] + (limb.V[i * 8:i * 8 + 8] - lath[i]) * np.array([1, 1, 1.5]) * (.023 - .011 * abs(i - 8) / 8)
    W["arbalete_naine"] = [box((0, .06, 0), (.058, .76, .060), "wood_dark", bevel=.25), box((0, -.28, -.035), (.050, .16, .10), "wood_dark", bevel=.3), limb, cord([lath[0], np.array([0, .10, .040]), lath[-1]], .0028, "bone"),
                           prism(.30, .42, .048, "bronze"), box((0, .10, .036), (.036, .04, .024), "brass"), box((0, .02, -.055), (.014, .16, .014), "iron"), box((0, -.17, 0), (.064, .03, .066), "bronze"), prism(-.012, .012, .050, "bronze", "z", (.046, .06, 0), squash=.3),
                           cord([np.array([-.035, .44, 0]), np.array([-.04, .51, 0]), np.array([0, .54, 0]), np.array([.04, .51, 0]), np.array([.035, .44, 0])], .006, "iron")]
    # Pavois : hexagone allongé, sept cellules de bronze serties dans un cadre de fer.
    zf = lambda x, y: .045 - .9 * x * x - .10 * y * y
    def cell(cx, cy, r, mat, lift, sy=1.0, bev=.014):
        a = np.arange(6) * math.pi / 3 + math.pi / 6
        P = lambda q, z: [np.array([cx + math.cos(t) * q, cy + math.sin(t) * q * sy, zf(cx + math.cos(t) * q, cy + math.sin(t) * q * sy) + z]) for t in a]
        V = P(r, -.004) + P(r, lift * .5) + P(r - bev, lift) + [np.array([cx, cy, zf(cx, cy) + lift * 1.15])]
        F = [[i * 6 + j, i * 6 + (j + 1) % 6, i * 6 + 6 + (j + 1) % 6, i * 6 + 6 + j] for i in range(2) for j in range(6)] + [[12 + j, 12 + (j + 1) % 6, 18] for j in range(6)]
        p = Part(np.array(V), F, [[(V[q][0], V[q][1]) for q in f] for f in F], mat, angle=15)
        if p.face_normals()[-1][2] < 0:
            p.F = [f[::-1] for f in p.F]; p.UV = [u[::-1] for u in p.UV]
        return p
    r = .118; parts = []
    sites = [(0, 0)] + [(math.cos(t) * r * math.sqrt(3), math.sin(t) * r * math.sqrt(3)) for t in np.arange(6) * math.pi / 3]
    sites = [(x * .94, y * 1.10) for x, y in sites]
    a = np.arange(7) * math.pi / 3 + math.pi / 2
    out = lambda q: [np.array([math.cos(t) * q * .90, math.sin(t) * q * 1.12, 0]) for t in a]
    edge = []
    for p, q in zip(out(.335)[:-1], out(.335)[1:]):
        edge += [p + (q - p) * t for t in np.linspace(0, 1, 7)[:-1]]
    edge.append(edge[0]); edge = [e + [0, 0, zf(e[0], e[1])] for e in edge]
    plate = Part(np.array(edge[:-1] + [np.array([0, 0, zf(0, 0)])]), [[j, (j + 1) % 36, 36] for j in range(36)], [[(edge[j][0], edge[j][1]), (edge[(j + 1) % 36][0], edge[(j + 1) % 36][1]), (0, 0)] for j in range(36)], "cloth", angle=60)
    if plate.face_normals()[0][2] < 0:
        plate.F = [f[::-1] for f in plate.F]; plate.UV = [u[::-1] for u in plate.UV]
    parts += [plate, H.jonc(edge, .0230, "iron", 9, True)]
    for i, (x, y) in enumerate(sites):
        parts.append(cell(x, y, r * .90, "bronze" if i else "iron", .016 if i else .030, 1.10))
        if i:
            parts.append(ball((x, y, zf(x, y) + .020), [.021] * 3, "brass", 5, 9))
    parts.append(bell((0, 0, zf(0, 0) + .075), .062, .060, "bronze", (0, 0, -1)))
    back = Part(plate.V - [0, 0, .012], [f[::-1] for f in plate.F], [u[::-1] for u in plate.UV], "wood_dark", angle=70)
    parts.append(back)
    for y in (-.15, .15):
        parts.append(cord([(x, y, zf(x, y) - .024) for x in np.linspace(-.24, .24, 9)], .014, "iron", 6))
    parts += [cord([(x, y, -.006 - .055 * math.sin((y + .13) / .26 * math.pi)) for y in np.linspace(-.13, .13, 9)], .012, "leather_dark", 6) for x in (-.07, .07)]
    W["pavois_nain"] = parts
    for name, ps in W.items():
        for p in ps:
            p.W = np.zeros((len(p.V), 1)) + 1
        export_static(OUT + "../weapons/" + name + ".glb", ps)


def chanfron():
    """Chanfrein du poney de mine, à l'échelle du cheval (repère de la tête : voir build_horse.py), et sa lampe-creuset."""
    c_, s_ = math.cos(.98), math.sin(.98)
    o, d, u = np.array([0, 1.90, .94]), np.array([0, -s_, c_]), np.array([0, c_, s_])
    at = lambda f, h=0, x=0: o + d * f + u * h + np.array([x, 0, 0])
    parts = []
    fs = np.array([-.03, .03, .10, .18, .28, .38, .47]); hs = np.array([.118, .124, .114, .096, .074, .062, .054]); ws = np.array([.055, .078, .080, .064, .052, .046, .030])
    V = np.array([at(f, h - .55 * w * abs(t) ** 2.2, t * w) for f, h, w in zip(fs, hs, ws) for t in np.linspace(-1, 1, 7)])
    F = [[i * 7 + j, i * 7 + j + 1, (i + 1) * 7 + j + 1, (i + 1) * 7 + j] for i in range(6) for j in range(6)]
    p = Part(V, F, [[(V[q][0], fs[q // 7]) for q in f] for f in F], "bronze", angle=60)
    if p.face_normals()[15] @ u < 0:
        p.F = [f[::-1] for f in p.F]; p.UV = [g[::-1] for g in p.UV]
    parts += [p, cord([at(f, h + .006) for f, h in zip(fs, hs)], .006, "brass")]
    parts += [cord([V[i * 7 + j] for i in range(7)], .006, "brass") for j in (0, 6)]
    for f, h in ((.10, .116), (.28, .078)):
        parts += [ball(at(f, h, x), [.012] * 3, "brass", 4, 6) for x in (-.035, .035)]
    # Lampe : une petite cloche retournée au bout d'une crosse, pleine de métal fondu.
    hook = [at(-.01, .12) + np.array([0, .16 * math.sin(t * 1.9), .13 * (1 - math.cos(t * 1.9))]) for t in np.linspace(0, 1, 10)]
    e = hook[-1]
    parts += [cord(hook, .010, "iron"), cord([e, e - [0, .05, 0]], .005, "iron"), bell(e - [0, .125, 0], .050, .075, "bronze", (0, 1, 0)), ball(e - [0, .052, 0], [.040, .018, .040], "ember", 6, 10)]
    for p in parts:
        p.W = np.zeros((len(p.V), 1)) + 1
    export_static(OUT + "../weapons/chanfrein_nain.glb", parts)


def emblem():
    """Emblème : une cloche au-dessus de trois colonnes à six pans."""
    from PIL import Image
    n = 2048
    y, x = np.mgrid[0:n, 0:n] / (n / 2) - 1; y = -y
    t = np.clip((y + .18) / .92, 0, 1)
    half = np.interp(t, [0, .05, .12, .3, .6, .8, .92, 1], [.66, .66, .56, .45, .39, .33, .2, .0])
    b = (np.abs(x) < half) & (y > -.18) & (y < .74)
    b &= ~((np.abs(y - .02) < .022) | (np.abs(y - .50) < .020))
    loop = (np.hypot(x, (y - .80)) < .15) & (np.hypot(x, y - .80) > .075)
    clap = np.hypot(x, y + .27) < .10
    col = np.zeros_like(b)
    for cx, top in ((-.36, -.50), (0, -.42), (.36, -.50)):
        col |= (np.abs(x - cx) < .155) & (y < top - .35 * np.abs(x - cx)) & (y > -.92)
    a = Image.fromarray(((b | loop | clap | col) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS)
    im = Image.new("RGBA", (512, 512), (255, 255, 255, 0)); im.putalpha(a)
    im.save(OUT + "../textures/embleme_cloche.png")


NAINS = {
    "nain_battant": lambda: fighter("nain_battant", "nain_a"), "nain_battant_b": lambda: fighter("nain_battant_b", "naine_b", woman_=True), "nain_battant_c": lambda: fighter("nain_battant_c", "nain_b", helm=False, tails=3, seed=5), "nain_battant_d": lambda: fighter("nain_battant_d", "nain_b", tails=1, seed=7),
    "nain_tireur": lambda: fighter("nain_tireur", "nain_b", "tir", tails=1), "nain_tireur_b": lambda: fighter("nain_tireur_b", "naine_a", "tir", helm=False, woman_=True), "nain_tireur_c": lambda: fighter("nain_tireur_c", "nain_a", "tir", helm=False, tails=2),
    "nain_garde": lambda: fighter("nain_garde", "naine_b", "garde", woman_=True), "nain_garde_nu": lambda: fighter("nain_garde_nu", "naine_b", "garde", helm=False, woman_=True),
    "nain_marchande": lambda: folk("nain_marchande", "naine_a"), "nain_ancien": lambda: folk("nain_ancien", "nain_old", tails=1, grey=True), "nain_forgeron": lambda: folk("nain_forgeron", "nain_a", "forge", tails=2),
    "nain_mineur": lambda: folk("nain_mineur", "nain_b", "mine", tails=3, hat="cloche"), "nain_mineuse": lambda: folk("nain_mineuse", "naine_b", "mine"),
    "nain_garcon": lambda: folk("nain_garcon", "nain_boy", "tunique"), "nain_fillette": lambda: folk("nain_fillette", "nain_girl", "robe"),
    "armes": arms, "chanfrein": chanfron, "embleme": emblem,
}
if __name__ == "__main__":
    for n in sys.argv[1:] or NAINS:
        NAINS[n]()
