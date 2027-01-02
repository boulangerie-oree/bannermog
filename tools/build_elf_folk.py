"""Personnages et armes des elfes (Droite). Usage : ~/bl/bin/python tools/build_elf_folk.py [nom…]
Grands, minces, oreilles longues ; des plates en forme de feuilles, d'un métal vert pâle, et des cheveux clairs qui tombent dans le dos."""
import heroique as H
from build_characters import *
import build_characters
from build_characters import _kin

EAR = {"ears/lr-ear-shape-pointed": 1.0, "ears/lr-ear-scale-vert-incr": .5, "ears/lr-ear-lobe-decr": .8}
SLIM = {M + "universal-male-young-maxmuscle-averageweight": .15, M + "universal-male-young-averagemuscle-averageweight": .45, M + "universal-male-young-averagemuscle-minweight": .4, "chin/chin-width-incr": 0, "nose/nose-hump-incr": 0, "head/head-age-incr": 0, "torso/torso-vshape-incr": .35}
both = lambda t: {q: v for k, v in t.items() for q in ([k.replace("lr-", s + "-") for s in "lr"] if "lr-" in k else [k])}
LADY = {M + "universal-female-young-averagemuscle-averageweight": .5, M + "universal-female-young-averagemuscle-minweight": .5}
BODIES |= {
    "elf_m": _kin("human", 1.055, t=SLIM | both(EAR | {"head/head-oval": .5, "head/head-rectangular": .25, "head/head-fat-decr": .6, "chin/chin-width-decr": .5, "chin/chin-triangle": .5, "cheek/lr-cheek-bones-incr": .9, "nose/nose-greek-incr": .4, "nose/nose-scale-horiz-decr": .4,
                                         "eyes/lr-eye-corner2-up": .8, "eyes/lr-eye-scale-incr": .35, "eyebrows/eyebrows-angle-up": .6})),
    "elf_m2": _kin("human", 1.035, t=SLIM | both(EAR | {"head/head-oval": .7, "head/head-age-decr": .3, "chin/chin-width-decr": .7, "chin/chin-triangle": .3, "cheek/lr-cheek-bones-incr": .7, "nose/nose-hump-decr": .4, "nose/nose-point-up": .2, "nose/nose-scale-horiz-decr": .5,
                                          "eyes/lr-eye-corner2-up": .9, "eyes/lr-eye-scale-incr": .55, "eyebrows/eyebrows-angle-up": .4})),
    "elf_f": _kin("woman", 1.065, t=LADY | both(EAR | {"head/head-oval": .5, "chin/chin-width-decr": .8, "chin/chin-triangle": .6, "cheek/lr-cheek-bones-incr": .9, "nose/nose-scale-horiz-decr": .5, "nose/nose-greek-incr": .3, "eyes/lr-eye-corner2-up": .9, "eyes/lr-eye-scale-incr": .6, "eyebrows/eyebrows-angle-up": .5,
                                          "mouth/mouth-upperlip-volume-incr": .5, "mouth/mouth-lowerlip-volume-incr": .4})),
    "elf_f2": _kin("woman", 1.04, t=LADY | both(EAR | {"head/head-rectangular": .3, "head/head-age-incr": .25, "chin/chin-width-decr": .6, "chin/chin-triangle": .4, "cheek/lr-cheek-bones-incr": 1, "nose/nose-hump-incr": .25, "nose/nose-scale-horiz-decr": .5, "eyes/lr-eye-corner2-up": 1, "eyes/lr-eye-scale-incr": .4, "eyebrows/eyebrows-angle-up": .8})),
    "elf_old": _kin("man_old", 1.07, t=both(EAR | {"head/head-rectangular": .4, "head/head-fat-decr": .5, "cheek/lr-cheek-bones-incr": .9, "eyes/lr-eye-corner2-up": .6, "chin/chin-height-incr": .3})),
    "elf_boy": (1.27, BODIES["boy"][1] | both(EAR)),
    "elf_girl": (1.22, BODIES["girl"][1] | both(EAR)),
}


class Elf(Maker):
    def __init__(self, body, ears=.17, hero=None):
        super().__init__(body, hero=hero or dict(hand=1.14, forearm=1.10, foot=1.12, shin=1.05, chest=1.02))
        b = self.b
        raw = Body.src[0]
        eye = raw[[q[0] for f in b.faces["helper-l-eye"] for q in f]].mean(0)
        r = raw - [0, eye[1], 0]
        ear = (np.abs(r[:, 0]) > .74) & (r[:, 1] > -.75) & (r[:, 1] < .45) & (raw[:, 2] < eye[2] - .6) & (np.array(b.dom) == "DEF-head")
        for s in (1, -1):
            i = np.nonzero(ear & (np.sign(raw[:, 0]) == s))[0]
            i = i[i < 13380]
            y = b.V[i, 1]
            t = np.clip((y - (y.min() + .45 * np.ptp(y))) / (.55 * np.ptp(y)), 0, 1)[:, None]
            # Le pavillon s'étire vers le haut, l'arrière et un peu le côté.
            c = b.V[i].mean(0)
            b.V[i] = b.V[i] + t ** 1.6 * (np.array([s * .50, .46, -.80]) * ears * self.k + (c - b.V[i]) * [.0, 0, .45])
        b.bvh = BVHTree.FromPolygons([Vector(p) for p in b.V], b.polys)
        # La tête sans oreilles, pour poser casque et cheveux.
        drop = b.ears = {int(q) for q in np.nonzero(ear)[0]}
        self.head = BVHTree.FromPolygons([Vector(p) for p in b.V], [f for f in b.polys if not any(q in drop for q in f)])


def leaf_plate(S, side, w, mat="jade", cup=.22, full=.42, n=11, c=7, rib=True, thick=.0028, base=.35, edge=0):
    """Plate en forme de feuille le long de S, large de 2w à `full`, creusée, avec sa nervure."""
    from scipy.interpolate import CubicSpline
    S = np.array(S, float); t0 = np.linspace(0, 1, len(S)); t = np.linspace(0, 1, n)
    C = CubicSpline(t0, S)(t); d = norm(np.gradient(C, axis=0))
    side = np.broadcast_to(np.asarray(side, float), C.shape); side = norm(side - d * (side * d).sum(1)[:, None]); nrm = np.cross(side, d)
    p = math.log(.5) / math.log(full)
    W = np.maximum(w * np.sin(math.pi * t ** p) ** .8, base * w * (1 - t) ** .5); W[-1] = .0008
    s = np.linspace(-1, 1, c)
    V = (C[:, None] + side[:, None] * (s[None] * W[:, None])[..., None] + nrm[:, None] * ((1 - np.abs(s) ** 1.8)[None] * cup * W[:, None])[..., None]).reshape(-1, 3)
    F = [[i * c + j, i * c + j + 1, (i + 1) * c + j + 1, (i + 1) * c + j] for i in range(n - 1) for j in range(c - 1)]
    L = np.linalg.norm(np.diff(C, axis=0), axis=1).sum()
    uv = np.stack([np.tile(s, n) * np.repeat(W, c), np.repeat(t * L, c)], 1)
    q = Part(V, F, [[tuple(uv[k]) for k in f] for f in F], mat, angle=70)
    if q.face_normals()[(n // 2) * (c - 1) + c // 2] @ nrm[n // 2] < 0:
        q.F = [f[::-1] for f in q.F]; q.UV = [u[::-1] for u in q.UV]
    q.ao = np.clip(np.repeat(np.linspace(.72, 1.0, n), c) * (1 - .25 * np.tile(np.abs(s), n) ** 3), .4, 1)
    out = [q.solid(thick) if thick else q]
    if rib:
        k = cord(C[:-1] + nrm[:-1] * (cup * W[:-1] + .0012)[:, None], .0026, "brass", sides=5)
        out.append(k)
    if edge:      # gros liseré d'or, du pied à la pointe
        G = V.reshape(n, c, 3); out.append(H.jonc(np.concatenate([G[:, 0], G[-2::-1, -1]]), edge, "brass", 8))
    return out


def head_axes(m):
    """Comme pour les humains, mais sans compter les oreilles."""
    b = m.b
    skip = getattr(b, "ears", set())
    hd = b.V[[i for i, d in enumerate(b.dom) if d == "DEF-head" and i < 13380 and i not in skip]]
    eye = b.V[[c[0] for f in b.faces["helper-l-eye"] for c in f]].mean(0)
    up = hd[hd[:, 1] > eye[1] + .03]
    return np.array([0, eye[1], (up[:, 2].min() + up[:, 2].max()) / 2]), np.ptp(up[:, 0]) / 2, np.ptp(up[:, 2]) / 2, hd[:, 1].max()


build_characters.head_axes = head_axes


def coarse(f, *a, **k):
    """Un vêtement presque caché sous les plates : taillé sans subdivision."""
    fine = build_characters.shell
    build_characters.shell = lambda b, p, m, g, planes=(), level=1, **q: fine(b, p, m, g, planes, 0, **q)
    try:
        return f(*a, **k)
    finally:
        build_characters.shell = fine


def over(parts):
    """Surface des vêtements déjà posés : les feuilles s'appuient dessus."""
    V, F, o = [], [], 0
    for p in parts:
        V += [Vector(v) for v in p.V]; F += [[i + o for i in f] for f in p.F]; o += len(p.V)
    return BVHTree.FromPolygons(V, F)


def drape(m, tree, y0, count, length, w, grow, mat="jade", phase=0.0, zc=None, legs=False, skip=None, rib=True, lift=.010):
    """Un rang de feuilles qui se recouvrent autour du tronc, du rang y0 vers le bas."""
    b = m.b
    zc = b.p("spine.002")[2] if zc is None else zc
    ys = np.linspace(y0, y0 - length, 9)
    hips = b.p("thigh.L")[1] - .02
    ring = loft([(0, max(y, hips), zc) for y in np.maximum(ys, hips) - np.arange(9) * 1e-5], Z, X, tree, M=count * 4, grow=0, soft=(2, 1)).V.reshape(9, -1, 3)
    for i in range(count):
        a = 2 * math.pi * (i + phase) / count
        if skip and skip(a):
            continue
        j = (a / (2 * math.pi) * count * 4) % (count * 4)
        j0, f = int(j), j % 1
        P = ring[:, j0] * (1 - f) + ring[:, (j0 + 1) % (count * 4)] * f
        out = norm(np.array([math.sin(a), 0, math.cos(a)]))
        t = np.linspace(0, 1, 9)
        P = P + out * (grow + lift * t + .006 * np.sin(t * math.pi))[:, None]
        P[:, 1] = ys
        side = np.cross(out, U)
        for q in leaf_plate(P, side, w, mat, .28, .45, n=8, c=5, base=.75, rib=rib, thick=.0028 if legs else 0):
            if legs:
                W = np.zeros((len(q.V), len(rig.names)))
                u = np.clip((b.p("thigh.L")[1] + .09 - q.V[:, 1]) / .28, 0, 1) * .88
                lr = np.clip(.5 + q.V[:, 0] / .16, 0, 1)
                W[:, rig.index["DEF-hips"]] = 1 - u; W[:, rig.index["DEF-thigh.L"]] = u * lr; W[:, rig.index["DEF-thigh.R"]] = u * (1 - lr)
                q.W = W; m.parts.append(q)
            else:
                # Chaque feuille est rigide : elle suit le point du corps qui la porte.
                w_ = b.weights_at(P[2:3], None)[0]
                q.W = np.tile(w_, (len(q.V), 1)); m.parts.append(q)


def mane(m, mat="hair_elfe", low=None, wide=1.0, seed=2):
    """Longs cheveux lisses : des mèches du sommet du crâne jusqu'au milieu du dos, tenues derrière les oreilles."""
    b, k = m.b, m.k
    c, rx, rz, top = head_axes(m)
    rx = min(rx, .078 * k)
    low = low if low is not None else b.p("spine.002")[1] + .02
    rng = np.random.default_rng(seed)
    nape = b.p("neck")[1]
    for layer, (count, r, inn) in enumerate([(15, .0135, 0), (14, .0125, .006)]):
        for i in range(count):
            s = -1 + 2 * (i + .5 * layer + .25) / count
            pts = []
            end = low + (.10 * abs(s) + rng.uniform(0, .05)) * k
            # Sur le crâne : de la raie vers l'arrière de l'oreille.
            for t in np.linspace(.0, 1, 9):
                a = s * (1.05 + .55 * t)
                y = c[1] + (.082 - .125 * t ** 1.3) * k
                x = math.sin(a) * rx * 1.25; z = c[2] - math.cos(a) * rz * 1.25
                hit = m.head.ray_cast(Vector((x, y, z)), Vector(tuple(norm(np.array([-x, 0, c[2] - z])))), .5)[0]
                h = np.array(hit) if hit is not None else np.array([x * .8, y, c[2] + (z - c[2]) * .8])
                pts.append(h + norm(h - [0, y, c[2]]) * (.010 - inn) * k)
            p = pts[-1]
            for t in np.linspace(0, 1, 13)[1:]:
                y = p[1] + (end - p[1]) * t
                x = p[0] * (1 + (.45 * wide) * math.sin(min(1, t * 1.5) * math.pi / 2)) + .006 * k * math.sin(t * 7 + i * 1.7)
                hit = b.bvh.ray_cast(Vector((np.clip(x, -.11 * k, .11 * k), y, -.8)), Vector((0, 0, 1)), 1.2)[0]
                z = (hit[2] if hit is not None else p[2]) - (.030 - inn) * k
                pts.append(np.array([x, y, min(z, p[2] + (.02 if t > .5 else .0) + .03 * abs(s) * t)]))
            P = np.array(pts); P[8:, 2] = gaussian_filter(P[8:, 2], 1.3, mode="nearest"); P = np.array(P)
            n = len(P)
            q = cord(P, 1.0, mat, sides=6)
            for j in range(n):
                t = j / (n - 1)
                R = np.array([1.35, 1, .75]) * r * k * (.55 + .55 * math.sin(math.pi * min(1, t * 1.25 + .12)) ** .6 if t < .7 else 1.02 * (1 - ((t - .7) / .3) ** 2 * .85))
                q.V[j * 6:j * 6 + 6] = P[j] + (q.V[j * 6:j * 6 + 6] - P[j]) * R
            q.UV = [[(u * 1.0 + .13 * i, v * 6) for u, v in f] for f in q.UV]
            q.ao = np.clip(.60 + .4 * np.tile([.9, 1, .9, .6, .5, .6], n) + rng.uniform(-.1, .1), .35, 1)
            W = np.zeros((len(q.V), len(rig.names)))
            t = np.clip((nape + .05 * k - q.V[:, 1]) / (.16 * k), 0, 1)
            W[:, rig.index["DEF-head"]] = 1 - t; W[:, rig.index["DEF-spine.003"]] = t
            q.W = W
            m.parts.append(q)


def wisps(m, mat="hair_elfe"):
    """Deux nattes fines qui partent des tempes et se nouent derrière la tête."""
    k = m.k
    c, rx, rz, top = head_axes(m)
    for s in (1, -1):
        for w in range(2):
            pts = []
            for t in np.linspace(0, 1, 26):
                a = s * (.62 + 2.5 * t); y = c[1] + (.062 - .022 * t + .006 * math.sin(t * 30 + w * math.pi)) * k
                o = np.array([math.sin(a), 0, math.cos(a)])
                hit = m.head.ray_cast(Vector(tuple(np.array([0, y, c[2]]) + o * .3)), Vector(tuple(-o)), .4)[0]
                if hit is not None:
                    pts.append(np.array(hit) + o * (.014 + .003 * math.cos(t * 30 + w * math.pi)) * k)
            m.add(cord(pts, .0052 * k, mat, sides=6), head=1)


def diadem(m, mat="jade"):
    k = m.k
    c, rx, rz, top = head_axes(m)
    at = lambda a, y, g: (lambda o: (lambda h: np.array(h) + o * g if h is not None else np.array([0, y, c[2]]) + o * rz)(m.head.ray_cast(Vector(tuple(np.array([0, y, c[2]]) + o * .3)), Vector(tuple(-o)), .4)[0]))(np.array([math.sin(a), 0, math.cos(a)]))
    m.add(cord([at(a, c[1] + (.052 + .010 * math.cos(a)) * k, .016 * k) for a in np.linspace(-math.pi, math.pi, 49)], .0062 * k, "brass"), head=1)
    for a, L in ((0, .085), (-.30, .062), (.30, .062), (-.58, .045), (.58, .045)):
        p = at(a, c[1] + .060 * k, .017 * k)
        for q in leaf_plate([p - [0, .008, 0], p + [0, L * .5 * k, .004], p + [math.sin(a) * .01, L * k, -.002]], (math.cos(a), 0, -math.sin(a)), .017 * k, mat, .3, .4, n=7, c=5, edge=.0026 * k):
            m.add(q, head=1)


def leaf_helm(m, crest=3, mat="jade", high=1.0):
    """Casque élancé : calotte en goutte tirée vers l'arrière, feuilles couchées en cimier et deux ailes au-dessus des oreilles."""
    k = m.k
    prof = [(.026, 1.10), (.045, 1.11), (.075, 1.05), (.100, .94), (.125, .77), (.148, .54), (.170, .30), (.192, .13), (.208, .02)]
    c, rx, rz, top = head_axes(m)
    rx = min(rx, .080 * k)
    R = lambda i, a: prof[i][1] / math.sqrt((math.sin(a) / (rx + .020)) ** 2 + (math.cos(a) / (rz + .022)) ** 2)
    lean = lambda y: -.10 * max(0, (y - .05) / .2) ** 1.6 * k
    ctr = [(0, c[1] + y * k, c[2] + lean(y)) for y, _ in prof]
    p = loft(ctr, Z, X, None, M=36, grow=0, mat=mat, angle=50, radius=lambda t, a: R(int(round(t * 8)), a) * (1 + .035 * abs(math.cos(a * 4)) ** 6))
    p.F.append([8 * 36 + j for j in range(36)]); p.UV.append([(0, 0)] * 36)
    if p.face_normals()[-1][1] < 0:
        p.F[-1] = p.F[-1][::-1]
    m.add(p.solid(.0035), head=1)
    m.add(cord([np.array(ctr[0]) + R(0, a) * np.array([math.sin(a), 0, math.cos(a)]) for a in np.linspace(0, 2 * math.pi, 49)], .0085 * k, "brass"), head=1)
    # Frontal en feuille, pointe entre les sourcils.
    f = np.array(ctr[0]) + [0, 0, R(0, 0)]
    for q in leaf_plate([f + [0, -.030 * k, .000], f + [0, .02 * k, .008], f + [0, .075 * k, -.004], f + [0, .135 * k, -.040 * k]], X, .032 * k, mat, .3, .45, edge=.0042 * k):
        m.add(q, head=1)
    # Joues longues et nuque.
    for s in (1, -1):
        a = s * 1.02
        o = np.array([math.sin(a), 0, math.cos(a)]); q0 = np.array(ctr[0]) + o * R(0, a)
        for q in leaf_plate([q0 + [0, .012, 0], q0 + o * .002 + [0, -.045 * k, .004], q0 - o * .010 + [0, -.105 * k, .014]], (-math.cos(a), 0, math.sin(a)), .021 * k, mat, .2, .4, base=.9):
            m.add(q, head=1)
        # Aile : feuille couchée au-dessus de l'oreille, vers l'arrière.
        a = s * 1.35; o = np.array([math.sin(a), 0, math.cos(a)]); q0 = np.array(ctr[0]) + o * (R(0, a) + .004)
        for L, y, w in ((.29, .034, .044), (.20, .066, .034)):
            for q in leaf_plate([q0 + [0, y * .6 * k, .02], q0 + [s * .012, (y + .02) * k, -.05 * k], q0 + [s * .034, (y + .06) * k, -.12 * k], q0 + [s * .056, (y + .10) * k, -L * k]], (-.55, -.7 * s, -.45 * s), w * k * high, mat, .18, .4, edge=.0044 * k):
                m.add(q, head=1)
    for i in range(7):
        a = math.pi + (i - 3) * .30; o = np.array([math.sin(a), 0, math.cos(a)]); q0 = np.array(ctr[0]) + o * (R(0, a) - .002)
        for q in leaf_plate([q0 + [0, .01, 0], q0 + o * .010 + [0, -.04 * k, 0], q0 + o * .030 * k + [0, -.095 * k, 0]], (-math.cos(a), 0, math.sin(a)), .020 * k, mat, .25, .45, n=7, c=5, rib=False, base=.9):
            m.add(q, head=1)
    # Cimier aux couleurs du camp : trois plumes-feuilles.
    for i in range(crest):
        x = (i - (crest - 1) / 2) * .016 * k
        q0 = np.array(ctr[6]) + [x, .0, .02]
        for q in leaf_plate([q0, q0 + [x, .075 * k, -.045 * k], q0 + [x * 1.8, .100 * k * high, -.17 * k], q0 + [x * 2.5, -.010 * k, -.33 * k * high]], X, .026 * k, "cloth", .3, .5, n=9, c=5, rib=False):
            m.add(q, head=1)


def leaf_pauldron(m, s, mat="jade", big=1.0):
    """Épaule héroïque : trois étages de grandes feuilles bordées d'or, une feuille dressée qui la couronne."""
    b, k, g = m.b, m.k, 1 if s == "L" else -1
    o = b.p(f"upper_arm.{s}") + np.array([.012 * g, .004, -.004]) * k
    w0, w1 = {f"shoulder__{s}": .55, f"upper_arm__{s}": .45}, {f"shoulder__{s}": .25, f"upper_arm__{s}": .75}; e = .0062 * k
    for tier, (drop, far, wide, w) in enumerate(((.085, .150, .075, w1), (.0, .175, .100, w0))):
        for dz, lean in ((.085, .75), (-.085, -.75), (.0, 0)):
            S = [o + np.array([-.085 * g, .085 - drop, dz * .35]) * k, o + np.array([.0, .125 - drop - abs(dz) * .30, dz * .95]) * k, o + np.array([.095 * g, .085 - drop - abs(dz) * .45, dz * 1.45]) * k, o + np.array([far * g * big, -.045 - drop * 1.1 - abs(dz) * .5, dz * 1.75]) * k]
            for q in leaf_plate(S, (0, -lean * .9 * g, g), wide * k * (1 if dz == 0 else .9), mat, .38, .45, base=.6, edge=e):
                m.add(q, **w)
    for i, (h, z, L) in enumerate(((.245, -.035, 1.0), (.185, .055, .8))[:2 if big > 1 else 1]):
        S = [o + np.array([-.055 * g, .105, z * .4]) * k, o + np.array([.015 * g, .155, z * .7]) * k, o + np.array([.10 * g * big, .195 * L * big, z]) * k, o + np.array([.155 * g * big, (.105 + h * .9) * L * big, z * 1.6]) * k]
        for q in leaf_plate(S, (0, 0, g), .052 * k * L, mat, .3, .42, edge=e * .8):
            m.add(q, **w0)
    m.add(ball(o + np.array([.005 * g, .128, .012]) * k, np.array([.024, .018, .024]) * k, "email_bleu", 7, 12), **w0)


def leaf_limb(m, s, a, c, t0, t1, w, mat="jade", front=Z, grow=.012, leg=True):
    """Grève ou brassard : une longue feuille sur le devant du membre, deux courroies."""
    b = m.b
    tree = (m.leg if leg else m.arm)[s][0]
    L = m.line(f"{a}.{s}", f"{c}.{s}", 9, t0, t1)
    P = []
    for p in L:
        h = tree.ray_cast(Vector(tuple(p + np.array(front) * .3)), Vector(tuple(-np.array(front, float))), .4)[0]
        P.append((np.array(h) if h is not None else p) + np.array(front) * (grow + .006))
    P = np.array(P); P = gaussian_filter(P, (1, 0), mode="nearest")
    for q in leaf_plate(P[::-1], X if leg else Z * (-1 if s == "L" else 1), w * 1.18, mat, .55, .55, base=.7, edge=.0060 * m.k):
        m.add(q, **{f"{a}__{s}": 1})


def cuirass(m, tree, mat="jade", rows=6):
    b, k = m.b, m.k
    y0 = b.p("neck")[1] - .075 * k
    waist = b.p("spine.001")[1] - .01
    step = (y0 - waist) / rows
    for r in range(rows):
        drape(m, tree, y0 - step * r, 14, step * 1.75, .043 * k, .006 + .002 * (rows - r), mat, phase=.5 * (r % 2), rib=r % 2 == 0)
    leaf_collar(m, mat)


def leaf_collar(m, mat="jade"):
    b, k = m.b, m.k
    n = b.p("neck")
    for i in range(12):
        a = 2 * math.pi * (i + .5) / 12; o = np.array([math.sin(a), 0, math.cos(a) * .8])
        p0 = n + [0, .012 * k, .012] + o * .078 * k
        q1, q2 = p0 + o * .030 * k + [0, -.018 * k, 0], p0 + o * .065 * k + [0, -.055 * k, 0]
        for u_ in (q1, q2):
            h = b.bvh.find_nearest(Vector(tuple(u_)))
            u_[:] = np.array(h[0]) + np.array(h[1]) * .036
        for q in leaf_plate([p0 + o * .012, q1, q2], np.cross(o, U), .029 * k, mat, .25, .45, n=7, c=5, rib=i % 2 == 0, base=.8):
            m.add(q, spine__003=.8, neck=.2)


def fighter(name, body, kind="lame", helm=True, loose=True):
    """Lame de Ramelune, traqueur à l'arc, ou gardien (capitaine)."""
    m = Elf(body, 0 if kind == "arc" and helm else .17, dict(hand=1.20, forearm=1.14, foot=1.16, shin=1.08, chest=1.04)); b, k = m.b, m.k
    waist = b.p("spine.001")[1] - .01
    face(m, beard=1.0, brow=.75, lash="hair_elfe", scalp=0)
    low = b.p("shin.L")[1]
    n0 = len(m.parts)
    if kind == "arc":
        coarse(surcoat, m, "leather_leaf", low=low + .02, trim="brass", grow=.022, shoulders=-.005, flare=.10)
        t = over(m.parts[n0:n0 + 1]); sk = over([p for p in m.parts[n0:] if p.mat == "leather_leaf"][1:2])
        cuirass(m, t, "leaf", 5)
        drape(m, sk, waist - .004, 13, .26 * k, .050 * k, .006, "leaf", legs=True, zc=b.p("hips")[2], rib=False, lift=.03)
        sleeves(m, "cloth", fore="cloth", grow=.012)
    else:
        coarse(surcoat, m, "cloth", low=low + (-.06 if kind == "garde" else .03), trim="brass", grow=.021, flare=.11)
        t = over(m.parts[n0:n0 + 1]); sk = over([p for p in m.parts[n0:] if p.mat == "cloth"][1:2])
        cuirass(m, t)
        drape(m, sk, waist - .004, 12, .30 * k, .056 * k, .006, legs=True, zc=b.p("hips")[2], lift=.035)
        drape(m, sk, waist - .003, 12, .17 * k, .050 * k, .014, legs=True, zc=b.p("hips")[2], phase=.5, lift=.03, rib=False)
        sleeves(m, "cloth2", fore="cloth2", grow=.010)
    H.ceinturon(m, waist + .006, "leather_dark", "brass", h=.066, grow=.060 if kind != "arc" else .046, boss=.056, device="jade")
    if helm:
        leaf_helm(m, crest=5 if kind == "garde" else 3, high=1.25 if kind == "garde" else 1.0) if kind != "arc" else hood(m, "leather_leaf", point=True, grow=.020)
    else:
        hair(m, "hair_elfe", grow=.010, low=-.050); wisps(m)
        if kind == "garde":
            diadem(m)
    if kind == "garde":
        cape(m)
    if not (kind == "arc" and helm):
        mane(m, low=b.p("spine.002")[1] + (.0 if kind != "garde" else .06))
    for s in "LR":
        if kind != "arc":
            leaf_pauldron(m, s, big=1.2 if kind == "garde" else 1.0)
            leaf_limb(m, s, "forearm", "hand", .06, .92, .040 * k, front=(0, 1, 0), leg=False)
            leaf_limb(m, s, "thigh", "shin", .45, 1.03, .060 * k, grow=.020)
        leaf_limb(m, s, "shin", "foot", .05, .90, .050 * k, "jade" if kind != "arc" else "leaf", grow=.022)
        m.boots(s, "leather_leaf" if kind == "arc" else "leather_dark", tall=.25)
    if kind == "arc":
        bracers(m, "leather_dark", "brass", .2, .92, .014); quiver(m, "leather_leaf")
        leaf_pauldron(m, "L", "leaf", .95)
    hands(m, "leather_leaf" if kind != "arc" else "skin", .003 if kind != "arc" else 0)
    trousers(m, "leather_dark" if kind == "arc" else "cloth2", grow=.011)
    m.write(name)


def folk(name, body, kind="robe"):
    """Gens de Ramelune : longues robes croisées, ourlets dorés, cheveux libres."""
    m = Elf(body, .17 if body not in ("elf_boy", "elf_girl") else .075); b, k = m.b, m.k
    small = body in ("elf_boy", "elf_girl")
    old = body == "elf_old"
    hm = "hair_grey" if old else "hair_elfe"
    face(m, beard=1.0, brow=.75, lash=hm, scalp=0)
    waist = b.p("spine.001")[1] + (.05 * k if body.startswith("elf_f") else -.01)
    top = hauberk(m, "cloth", grow=.013)
    top.ao = np.clip(.88 + .12 * np.sin(top.V[:, 1] * 55 + top.V[:, 0] * 25), .6, 1)
    for q in top.edge_trim(.0055, "brass", pick=lambda v: v[:, 1].min() > b.p("neck")[1] - .06):
        m.parts.append(q)
    long = b.p("foot.L")[1] + .02 if kind == "robe" else b.p("shin.L")[1] - .02
    sk = m.skirt(waist, long, .019, "cloth", trim="brass", flare=.07, depth=.020, folds=10, slits=kind != "robe", n=20)
    if kind != "robe" or old:
        # Col et basques de feuilles cousues.
        leaf_collar(m, "leaf")
        drape(m, over([sk]), waist - .003, 13, .24 * k, .050 * k, .006, "leaf", legs=True, zc=b.p("hips")[2], rib=False, lift=.03)
    m.belt(waist - .004, .030, "leather_leaf", h=.040 * k)
    if kind == "forge":
        for s in "LR":
            m.add(m.sleeve(s, .74, 1.08, lambda t, a: .020 + .006 * math.sin(t * 9 + a), "cloth", n=5, soft=(2, 1)).solid(.004), W=m.arm[s])
        m.flesh(lambda n: n.startswith(("forearm", "hand", "f_", "thumb")), "skin")
    else:
        for s in "LR":    # manches larges au poignet
            p = m.sleeve(s, -.08, .90, lambda t, a: .012 + (.050 if kind == "robe" else .008) * t ** 2.2, "cloth2", n=12, src=("forearm", "hand"), soft=(2, 1))
            m.add(p.solid(.003), W=m.arm[s])
            for q in p.edge_trim(.004, "brass", pick=lambda v: abs(v[:, 0]).max() > abs(b.p(f"forearm.{s}")[0]) + .05):
                m.add(q, W=m.arm[s])
        hands(m)
    hair(m, hm, grow=.010, low=-.050); mane(m, hm, low=b.p("spine.002")[1] - (.06 if kind == "robe" else -.02) * k); wisps(m, hm)
    if kind == "robe" and not small:
        diadem(m, "jade")
    if kind != "robe":
        trousers(m, "leather_dark", grow=.010)
    for s in "LR":
        m.boots(s, "leather_leaf", tall=.55 if kind != "robe" else .8)
    m.write(name)


def arms():
    """Lame courbe, arc long à volutes, écu en feuille."""
    W = {}
    bend = lambda y: .055 * max(0, y - .1) ** 2 - .012
    prof = [(y, bend(y) - w * .9, bend(y) + w) for y, w in ((.07, .020), (.14, .030), (.24, .025), (.50, .034), (.72, .046), (.86, .040), (.96, .022), (1.04, .001))]
    gold = leaf_plate([(0, .05, 0), (0, .075, .045), (0, .060, .10), (0, .015, .165)], X, .027, "brass", .2, .4, rib=False) + leaf_plate([(0, .05, 0), (0, .085, -.045), (0, .095, -.09), (0, .135, -.155)], X, .024, "brass", .2, .4, rib=False)
    W["lame_elfe"] = [blade(prof, .0085, "blade"), grip(-.16, .055, .0152, "leather_leaf"), ball((0, -.18, 0), (.021, .042, .027), "brass", 8, 12), ball((.014, .050, .0), (.014, .020, .020), "email_bleu", 7, 12), ball((-.014, .050, .0), (.014, .020, .020), "email_bleu", 7, 12), cord([(0, .05 + .02 * t, 0) for t in range(2)], .016, "brass", 10)] + gold
    a = np.linspace(-1, 1, 33)
    y = .80 * np.sin(a * 1.25) / math.sin(1.25)
    z = -.26 * np.abs(a) ** 1.7 + .17 * np.clip(np.abs(a) - .72, 0, 1) ** 1.5 * 6.0 * .28
    limb = np.stack([a * 0, y, z + .02], 1)
    wood = cord(limb, 1.0, "wood_pale", sides=8)
    for i in range(33):
        wood.V[i * 8:i * 8 + 8] = limb[i] + (wood.V[i * 8:i * 8 + 8] - limb[i]) * (.0205 - .0100 * abs(a[i]))
    tip = lambda s: cord([limb[0 if s < 0 else -1] + np.array([0, s * (.03 * math.sin(q)), .025 * (1 - math.cos(q))]) for q in np.linspace(0, 4.2, 12)], .0052, "brass")
    W["arc_elfe"] = [wood, grip(-.07, .07, .0155, "leather_leaf"), cord([limb[2], limb[-3]], .0017, "bone"), tip(1), tip(-1)]
    for s in (1, -1):
        W["arc_elfe"] += leaf_plate([limb[16 + s * 3], limb[16 + s * 6] + [0, 0, .010], limb[16 + s * 10] + [0, 0, .014]], X, .026, "jade", .3, .4, n=7, c=5)
    # Écu : une seule grande feuille de métal, nervurée, bord d'or.
    S = [(0, -.56, -.07), (0, -.30, .01), (0, .0, .045), (0, .30, .02), (0, .50, -.05)]
    face_, rib = leaf_plate(S, X, .235, "jade", .22, .60, n=23, c=15, thick=.007, base=.06)
    parts = [face_, rib]
    P = face_.V[:23 * 15].reshape(23, 15, 3)
    if P[11, 7, 2] < P[11, 0, 2]:
        raise SystemExit("écu creusé à l'envers")
    for q in (P[:, 0], P[:, 14]):
        parts.append(H.jonc(q, .0150, "brass", 9))
    for i in (5, 8, 11, 14):
        for s in (1, -1):
            j = [7 + s * d for d in range(0, 7)]
            parts.append(cord([P[min(22, i + int(d * .7)), jj] + [0, 0, .004] for d, jj in enumerate(j)], .0052, "brass", sides=5))
    parts.append(applique(None, [face_], "feuille", (0, .06), .15))
    # Le dos, qu'on voit toute la bataille : bois clair, d'une seule pièce.
    n_, c_ = 23, 15
    parts.append(Part(P.reshape(-1, 3) - [0, 0, .010], [[i * c_ + j, (i + 1) * c_ + j, (i + 1) * c_ + j + 1, i * c_ + j + 1] for i in range(n_ - 1) for j in range(c_ - 1)],
                      [[(x * .02, y * .05) for x, y in ((j, i), (j, i + 1), (j + 1, i + 1), (j + 1, i))] for i in range(n_ - 1) for j in range(c_ - 1)], "wood_dark", angle=70))
    if parts[-1].face_normals()[150][2] > 0:
        parts[-1].F = [f[::-1] for f in parts[-1].F]; parts[-1].UV = [u[::-1] for u in parts[-1].UV]
    bar = lambda y0: cord([(x, y0, -.030) for x in np.linspace(-.17, .17, 7)], .013, "wood_dark", 6)
    parts += [bar(.14), bar(-.12)] + [cord([(x, y_, -.030 - .05 * math.sin((y_ + .12) / .26 * math.pi)) for y_ in np.linspace(-.12, .14, 9)], .012, "leather_dark", 6) for x in (-.07, .07)]
    W["ecu_feuille"] = parts
    for name, ps in W.items():
        for p in ps:
            p.W = np.zeros((len(p.V), 1)) + 1
        export_static(OUT + "../weapons/" + name + ".glb", ps)


def antlers():
    """Bois d'argent de la monture des elfes, à l'échelle du cheval (origine au sol, comme son modèle)."""
    parts = []
    for s in (1, -1):
        q = np.linspace(0, 1, 22)
        beam = np.stack([s * (.055 + .34 * np.sin(q * 2.0)), 2.00 + .72 * q ** .9, .86 - .42 * np.sin(q * 2.2) + .30 * q ** 3], 1)
        def horn(P, r0):
            n = len(P); c = cord(P, 1.0, "wood_pale", sides=8)
            for i in range(n):
                c.V[i * 8:i * 8 + 8] = P[i] + (c.V[i * 8:i * 8 + 8] - P[i]) * (r0 * (1 - (i / (n - 1)) ** 1.6) + .0025) * (1 + .12 * math.sin(i * 2.4))
            parts.append(c)
        horn(beam, .024)
        for i, L, up, fwd in ((2, .24, .35, .95), (7, .26, .75, .65), (11, .24, .9, .35), (15, .20, 1.0, .05), (18, .15, .9, -.35)):
            t = np.linspace(0, 1, 9)
            d = norm(np.array([s * .25, up, fwd]))
            horn(beam[i] + np.outer(t, d) * L + np.outer(t ** 2, [0, .07, 0]), .015)
        for i in (9, 16):
            o = beam[i]
            parts.extend(leaf_plate([o, o + [s * .03, -.05, .01], o + [s * .035, -.12, .0]], Z, .018, "jade", .3, .45, n=7, c=5, rib=False))
    for p in parts:
        p.W = np.zeros((len(p.V), 1)) + 1
    export_static(OUT + "../weapons/bois_argent.glb", parts)


def emblem():
    """Emblème : une feuille dressée dans un croissant de lune."""
    from PIL import Image
    n = 2048
    y, x = np.mgrid[0:n, 0:n] / (n / 2) - 1; y = -y
    moon = (np.hypot(x, y) < .92) & (np.hypot(x, y - .26) > .78)
    t = np.clip((y + .42) / 1.30, 0, 1)
    half = .30 * np.sin(math.pi * t ** .8) ** .9
    leaf = (np.abs(x) < half) & (t > 0) & (t < 1)
    vein = (np.abs(x) < .018) | (np.abs(((y - np.abs(x) * 1.1) * 5.2) % 1 - .5) < .085)
    stem = (np.abs(x) < .030) & (y < -.1) & (y > -.72)
    a = Image.fromarray((((leaf & ~(vein & (np.abs(x) < half * .82))) | moon | stem) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS)
    im = Image.new("RGBA", (512, 512), (255, 255, 255, 0)); im.putalpha(a)
    im.save(OUT + "../textures/embleme_feuille.png")


ELVES = {
    "elfe_lame": lambda: fighter("elfe_lame", "elf_m"), "elfe_lame_b": lambda: fighter("elfe_lame_b", "elf_f"), "elfe_lame_c": lambda: fighter("elfe_lame_c", "elf_m2", helm=False),
    "elfe_archer": lambda: fighter("elfe_archer", "elf_f2", "arc"), "elfe_archer_b": lambda: fighter("elfe_archer_b", "elf_m2", "arc", helm=False), "elfe_archer_c": lambda: fighter("elfe_archer_c", "elf_f", "arc", helm=False),
    "elfe_garde": lambda: fighter("elfe_garde", "elf_m", "garde"), "elfe_garde_nu": lambda: fighter("elfe_garde_nu", "elf_m", "garde", helm=False),
    "elfe_dame": lambda: folk("elfe_dame", "elf_f"), "elfe_sage": lambda: folk("elfe_sage", "elf_old"), "elfe_forgeron": lambda: folk("elfe_forgeron", "elf_m2", "forge"), "elfe_cueilleur": lambda: folk("elfe_cueilleur", "elf_m", "tunique"),
    "elfe_cueilleuse": lambda: folk("elfe_cueilleuse", "elf_f2", "tunique"), "elfe_garcon": lambda: folk("elfe_garcon", "elf_boy", "tunique"), "elfe_fillette": lambda: folk("elfe_fillette", "elf_girl"),
    "armes": arms, "bois": antlers, "embleme": emblem,
}
if __name__ == "__main__":
    for n in sys.argv[1:] or ELVES:
        ELVES[n]()
