"""Personnages et armes des hommes-taureaux (Gauche). Usage : ~/bl/bin/python tools/build_bull_folk.py [nom…]
Potiers géants de Hautes-Jarres : vraies têtes de taureau à longs poils, cornes larges coiffées d'émail, garrot, sabots, queue ; armures en terre vernissée."""
import build_undead_folk as D
from build_undead_folk import *
from build_characters import _kin

C, Q, J = K.capsule, K.ball, K.join
BIG = {"torso/torso-vshape-incr": 1.0, "torso/torso-scale-horiz-incr": 1.0, "neck/neck-scale-horiz-incr": 1.0, "neck/neck-scale-depth-incr": 1.0}
BODIES |= {
    "taureau_a": _kin("orc", 2.10 / 1.93, t=BIG), "taureau_b": _kin("orc", 2.04 / 1.93, t=BIG | {"torso/torso-scale-horiz-incr": .7}),
    "taureau_old": _kin("orc", 1.98 / 1.93, t=BIG | {"torso/torso-vshape-incr": .2, M + "universal-male-young-maxmuscle-maxweight": .9}),
    "vache_a": _kin("orc_f", 1.98 / (1.93 * .90), t={"torso/torso-scale-horiz-incr": .5}), "vache_b": _kin("orc_f", 1.94 / (1.93 * .90), t={"torso/torso-scale-horiz-incr": .35}),
    "veau_a": _kin("orc_kid", 1.0, t={"torso/torso-scale-horiz-incr": .5}), "veau_b": _kin("orc_kid", .93, t={"torso/torso-scale-horiz-incr": .4}),
}


class Boeuf(Maker):
    def __init__(self, body):
        super().__init__(body, hero=dict(hand=1.10, forearm=1.05, foot=1.0, shin=1.0, chest=1.0) if body.startswith("veau") else dict(hand=1.32, forearm=1.22, foot=1.0, shin=1.04, chest=1.04)); self.calf = body.startswith("veau"); self.lady = body.startswith("vache")
        self.h = (1.02 if self.calf else 1.24 if self.lady else 1.32)     # échelle de la tête
        c = E.head_axes(self)[0]; self.o = np.array([0, c[1] + (.02 if self.calf else .035), c[2] + .010])
        self.at = lambda p: self.o + np.array(p, float) * self.h
        self.all = self.b.region(lambda n: True)


def poil_uv(m, p):
    """Le grain du poil suit les membres."""
    b = m.b; V = p.V; ax = {}
    for s in "LR":
        a, c = b.p(f"upper_arm.{s}"), b.p(f"hand.{s}"); d = norm(c - a); u = norm(np.cross(d, Z)); ax[s] = (a, d, u)
    arm = b.p("upper_arm.L")[0]
    def uv(i):
        v = V[i]
        if abs(v[0]) > arm and v[1] > b.p("hips")[1] - .25:
            a, d, u = ax["L" if v[0] > 0 else "R"]; q = v - a; return (float(q @ u + q[2]), float(-(q @ d)))
        return (float(v[0] + v[2]), float(v[1]))
    T = [uv(i) for i in range(len(V))]; p.UV = [[T[i] for i in f] for f in p.F]; return p


def toison(m, P, d, L, r, mat="pelage", fall=.6, W=None, seed=0, brins=2):
    """Quelques mèches fines : elles partent de P vers d, puis retombent en ondulant."""
    n = 4; t = np.array([0, .36, .70, 1.0])[:, None]; d = norm(np.array(d, float)); rng = np.random.default_rng(seed)
    for b_ in range(brins):
        w = rng.uniform(-.20, .20, 3) * [1, .3, 1]; l = L * rng.uniform(.72, 1.12); ph = rng.uniform(0, 6)
        X_ = np.array(P) + rng.uniform(-.5, .5, 3) * r + l * (d * (t - .5 * fall * t ** 2) + np.array([0, -1, 0]) * fall * t ** 1.7 * .9 + w * t ** 2 + .035 * np.sin(t * 7 + ph) * np.array([1, 0, .6]) * t)
        q = N.strand(X_, r * .74, mat, lambda u: (.75 + .45 * math.sin(u * 2.6)) * (1 - u ** 2.2) + .02, .50, sides=3); q.UV = [[(u * .6 + seed * .173 + b_ * .31, v * .25) for u, v in f] for f in q.UV]
        q.ao = np.repeat(np.linspace(.50, 1.05, n).clip(0, 1), 3); q.angle = 180
        if isinstance(W, np.ndarray):
            q.W = np.repeat(W[None], len(q.V), 0); m.parts.append(q)
        else:
            m.add(q, **(W or {"head": 1}))


def tuyau(P, R, mat, sides=12):
    """Tube de rayon variable, sans vrille."""
    P = np.array(P, float); d = norm(np.gradient(P, axis=0)); u = norm(np.cross(d[0], [.3, .2, .9])); V = []; L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    for i in range(len(P)):
        u = norm(u - d[i] * (u @ d[i])); w = np.cross(d[i], u); V += [P[i] + R[i] * (u * math.cos(a) + w * math.sin(a)) for a in np.arange(sides) * 2 * math.pi / sides]
    F = [[i * sides + j, i * sides + (j + 1) % sides, (i + 1) * sides + (j + 1) % sides, (i + 1) * sides + j] for i in range(len(P) - 1) for j in range(sides)]
    return Part(V, F, [[((f[0] % sides + c) * R[0] * .5, L[f[0] // sides + e]) for c, e in ((0, 0), (1, 0), (1, 1), (0, 1))] for f in F], mat, angle=70)


def tete(m, seed=1, horn=1.0, up=.35, fringe=1.0, ring=True, cap="glaze", old=False):
    """Tête de taureau : front large, chanfrein, mufle humide, oreilles basses, cornes, anneau, longue frange."""
    h, o, at = m.h, m.o, m.at; rng = np.random.default_rng(seed); L = .78 if m.calf else .92 if m.lady else 1.0
    Mz = np.array([0, -.088 * L - .012, .060 + .135 * L])                      # centre du mufle
    eye = np.array([.066, .006, .078])
    def f(P, G):
        d = Q(P, (0, .040, -.005), (.092, .082, .105))
        d = J(d, C(P, (0, .078, .015), (.050, .078, .000), .042, .040), .03)           # chignon
        d = J(d, C(P, (0, .020, .060), Mz + [0, .018, -.022], .070, .050), .035)        # chanfrein
        d = J(d, C(P, (0, -.055, .000), Mz + [0, -.034, -.030], .062, .034), .03)       # mâchoire
        d = J(d, C(P, (.052, -.030, .010), (.040, -.060, .070), .038, .028), .03)       # joue
        d = J(d, C(P, (.034, .030, .094), (.082, .020, .060), .0175, .0165), .014)        # arcade
        d = J(d, Q(P, Mz + [0, .0, -.010], (.060, .046, .046)), .020)
        d = K.carve(d, Q(P, eye + [.004, -.001, .008], (.0150, .0110, .020)), .006)
        return d
    lo, hi = (-.135, -.20, -.13), (.135, .165, .29)
    m.add(carved(f, lo, hi, .0062, "pelage", o, h, [((eye[0], eye[1], eye[2] + .002), (.021, .015, .020))]), head=1)
    def g(P, G):      # mufle nu, naseaux, lèvres
        d = Q(P, Mz + [0, .010, .008], (.0585, .036, .042)); d = J(d, Q(P, Mz + [.030, .012, .018], (.026, .024, .028)), .012)
        d = J(d, C(P, Mz + [0, -.034, .010], Mz + [.030, -.032, -.006], .0175, .016), .006)                                # lèvre du bas
        d = K.carve(d, Q(P, Mz + [.031, .016, .044], (.0115, .0085, .022)), .005)
        d = K.carve(d, Q(P, Mz + [.045, .009, .036], (.010, .0045, .018)), .004)
        return K.carve(d, C(P, Mz + [0, .004, .056], Mz + [0, -.018, .052], .0035, .003), .004)
    c0 = Mz + [0, 0, .01]
    m.add(carved(g, c0 - [.075, .065, .050], c0 + [.075, .060, .065], .0042, "mufle", o, h, [(Mz + [.031, .016, .036], (.013, .010, .016)), (Mz + [0, -.020, .038], (.040, .0045, .03))]), head=1)
    for s in (1, -1):
        e = at(eye * [s, 1, 1] + [0, -.001, -.0035]); n = norm(np.array([s * .55, .05, .80])); rot = align(Z, n); R = .0150 * h * (1.12 if m.calf or m.lady else 1)
        P, F, UV = [], [], []
        for i in range(8):
            a = math.pi * .5 * i / 7
            for j in range(14):
                t = 2 * math.pi * j / 14; P.append(R * np.array([math.sin(a) * math.cos(t), math.sin(a) * math.sin(t), math.cos(a)]))
        for i in range(7):
            for j in range(14):
                k_ = (j + 1) % 14; f_ = [i * 14 + j, (i + 1) * 14 + j, (i + 1) * 14 + k_, i * 14 + k_]; F.append(f_); UV.append([tuple(np.array(P[q])[:2] / R * .5 + .5) for q in f_])
        p = Part([e + rot @ q for q in P], F, UV, "eye_bull", angle=180); m.add(p, head=1)
        lid = [e + rot @ (R * 1.06 * np.array([math.cos(t), math.sin(t) * .74 + .05, .62 - .42 * math.cos(t) ** 2])) for t in np.linspace(.0, math.pi, 11)]
        m.add(cord(lid, .0036 * h, "mufle", 6), head=1); m.add(cord([e + rot @ (R * 1.04 * np.array([math.cos(t), -math.sin(t) * .66, .62 - .42 * math.cos(t) ** 2])) for t in np.linspace(0, math.pi, 11)], .0028 * h, "mufle", 6), head=1)
        if m.lady or m.calf:
            for i in range(6):
                t = math.pi * (.15 + .12 * i) if s > 0 else math.pi * (.85 - .12 * i); q = e + rot @ (R * np.array([math.cos(t), math.sin(t) * .78 + .05, .75])); m.add(N.strand(np.array([q, q + rot @ np.array([math.cos(t) * .008, .006, .010]), q + rot @ np.array([math.cos(t) * .014, .016, .014])]) , .0016 * h, "dark", lambda u: 1 - .8 * u, 1, 4), head=1)
        oreille(m, s, seed)
        corne(m, s, horn, up, cap)
    if ring:
        c_ = at(Mz + [0, -.008, .047]); m.add(cord([c_ + .021 * h * np.array([math.sin(t), -.55 - math.cos(t) * -1.0 - .45, .25 * (1 - math.cos(t)) * .6]) for t in np.linspace(0, 2 * math.pi, 21)], .0036 * h, "brass", 7), head=1)
    # Frange : elle part du chignon, tombe sur le front jusqu'aux yeux.
    n = int((34 if m.calf else 64) * fringe)
    for i in range(n):
        a = (i + .5) / n * 2 - 1; r = rng.uniform(.7, 1.15); root = at([a * .070, .112 - .020 * a * a + rng.uniform(-.006, .008), .020 + rng.uniform(-.02, .02)])
        side = abs(a) > .62; Ln = (.165 if side else .138) * r * h * (.75 if m.calf else 1)
        toison(m, root, [a * 1.0, .40, 1.15 - abs(a) * .5], Ln, .0105 * h, fall=.72, seed=seed * 50 + i, mat="pelage_clair" if i % 3 == 0 else "pelage")
    # Joues et barbe.
    for i in range(0 if m.calf else 34 if not m.lady else 14):
        a = rng.uniform(-1, 1); z = rng.uniform(-.03, .105); root = at([a * .060, -.088 - .30 * max(0, z) + .035 * abs(a), z]); toison(m, root, [a * .9, -.6, .1], rng.uniform(.07, .13) * h * (1.7 if old else 1), .0095 * h, fall=.5, seed=900 + seed * 40 + i, mat="hair_grey" if old else "pelage")
    return Mz


def oreille(m, s, seed=0):
    at, h = m.at, m.h; n = 9; t = np.linspace(0, 1, n); base = np.array([s * .088, .046, -.012]); d = norm(np.array([s * 1.0, -.30, .05])); w = norm(np.cross(d, [0, .25, 1.0])) ; nr = np.cross(d, w)
    if nr[2] < 0:
        nr = -nr
    L = .135 if not m.calf else .125; V = []
    for k_, mat, lift in ((0, "pelage", -.006), (1, "mufle", .0015)):
        V = []; A = np.linspace(-1, 1, 7)
        for u in t:
            hw = (.036 * math.sin(math.pi * min(1, .18 + u * .80)) ** .75 + .002) * (1 if k_ == 0 else .74); cen = base + d * L * (u if k_ == 0 else .08 + u * .84) + np.array([0, -.030 * u * u, 0])
            for a in A:
                V.append(at(cen + w * hw * a + nr * (.018 * a * a + lift - .008)))
        F = [[i * 7 + j, i * 7 + j + 1, (i + 1) * 7 + j + 1, (i + 1) * 7 + j] for i in range(n - 1) for j in range(6)]
        p = Part(V, F, [[(float(V[q][1]), float(V[q][0])) for q in f] for f in F], mat, angle=120); m.add(p.solid(.004 * h), head=1)
    for i in range(11):
        u = .15 + .08 * i; toison(m, at(base + d * L * u + [0, -.030 * u * u - .018, 0]), [s * .7, -.7, .15], .075 * h * (1 - .3 * abs(u - .6)), .0085 * h, fall=.5, seed=seed * 9 + i + 300)


def corne(m, s, size=1.0, up=.35, cap="glaze"):
    """Corne large, annelée au pied, pointe coiffée d'émail et de laiton."""
    at, h = m.at, m.h; n = 26; t = np.linspace(0, 1, n); S_ = size
    x = .070 + S_ * (.240 * np.sin(t * 1.75) / math.sin(1.57)); y = .092 + S_ * (-.018 * np.sin(t * math.pi) + up * .42 * t ** 2.1); z = .004 + S_ * (.100 * np.sin(t * 2.2) - .03 * t ** 2)
    P = np.array([at([s * x[i], y[i], z[i]]) for i in range(n)]); r0 = .0335 * (.55 + .45 * S_) * h; k = 12
    def piece(i0, i1, mat, grow):
        u = t[i0:i1]; R = r0 * (1 - u) ** .62 * (1 - .10 * u) * (1 + .06 * np.sin(u * 95) * np.clip(1 - u * 2.4, 0, 1)) + .0012 + grow
        q = tuyau(P[i0:i1], R, mat, k); q.ao = np.repeat(np.clip(.62 + .5 * u, 0, 1), k); m.add(q, head=1)
    piece(0, n, "corne", 0)
    if cap and S_ > .5:
        j = 17; piece(j, n, cap, .0022 * h)
        for i, g in ((j, .0050), (j + 2, .0036), (7, .0046)):
            d = norm(P[i + 1] - P[i - 1]); r = r0 * (1 - t[i]) ** .62 + g * h; m.add(N.ring_at(P[i], d, r, .012 * h), head=1)
    m.add(ball(P[0], [r0 * 1.25] * 3, "pelage", 6, 10), head=1)


def garrot(m, seed=1):
    """Le cou de taureau : il monte du dos jusqu'à la nuque, avec sa bosse et son fanon."""
    b, k, h = m.b, m.k, m.h; n0 = b.p("neck"); sp = b.p("spine.003"); w = .55 if m.calf else .78 if m.lady else 1.0
    top = m.at([0, .035, -.030]); th = m.at([0, -.060, .015]); ch = np.array([0, n0[1] - .085 * k, n0[2] + .060 * k])
    def f(P, G):
        d = C(P, np.array([0, n0[1] - .035 * k, n0[2] - .030 * k * w]), top, .100 * k * (.65 + .35 * w), .088 * h)
        d = J(d, Q(P, (0, n0[1] - .030 * k, n0[2] - .075 * k * w), np.array([.150, .095, .090]) * k * w), .06 * k)
        d = J(d, C(P, (.06 * k, n0[1] - .020 * k, n0[2] - .01), (.150 * k, n0[1] - .055 * k, n0[2] - .030 * k), .065 * k * w, .040 * k * w), .05 * k)
        return J(d, C(P, ch, th, .050 * k, .046 * h), .05 * k)
    lo = np.array([-.24 * k, n0[1] - .20 * k, n0[2] - .22 * k]); hi = np.array([.24 * k, top[1] + .12 * h, top[2] + .20 * h])
    p = carved(f, lo, hi, .0105, "pelage"); y0, y1 = n0[1] - .05 * k, m.at([0, -.02, 0])[1]; W = b.weights_at(p.V); u = np.clip((p.V[:, 1] - y0) / (y1 - y0), 0, 1)
    R = np.zeros_like(W); R[:, rig.index["DEF-neck"]] = np.clip(1 - np.abs(u - .5) * 2, 0, 1); R[:, rig.index["DEF-head"]] = np.clip(u * 2 - 1, 0, 1); R[:, rig.index["DEF-spine.003"]] += np.clip(1 - u * 2, 0, 1); a = np.clip(u * 3, 0, 1)[:, None]
    p.W = W * (1 - a) + R * a; m.parts.append(p); return p


def criniere(m, neck, seed=1, n=170, long=1.0):
    """Crinière : des mèches longues sur la nuque, les épaules, le poitrail."""
    b, k = m.b, m.k; nV = neck.vertex_normals(); rng = np.random.default_rng(seed); n0 = b.p("neck"); y = neck.V[:, 1]
    ok = np.where((y > n0[1] - .10 * k) & (y < m.at([0, .07, 0])[1]) & ((nV[:, 2] < .75) | (y < m.at([0, -.10, 0])[1])))[0]
    for j, i in enumerate(rng.choice(ok, min(n, len(ok)), replace=False)):
        d = nV[i] * .75 + [0, -.55, 0]; toison(m, neck.V[i] - nV[i] * .004, d, rng.uniform(.11, .21) * k * long, .0088 * k, fall=.5, W=neck.W[i], seed=seed * 300 + j, brins=3, mat="pelage_clair" if j % 4 == 0 else "pelage")


def touffes(m, src, test, n, L, r, seed=1, down=None, fall=.45):
    """Mèches piquées sur une peau, couchées vers le bas du membre."""
    nV = src.vertex_normals(); rng = np.random.default_rng(seed); ok = np.where(test(src.V))[0]
    if len(ok):
        for j, i in enumerate(rng.choice(ok, n)):
            toison(m, src.V[i] - nV[i] * .003, nV[i] * .42 + (np.array([0, -1, 0]) if down is None else down(src.V[i])), L * rng.uniform(.7, 1.25), r, fall=fall, W=src.W[i], seed=seed * 700 + j, mat="pelage_clair" if j % 5 == 0 else "pelage")


def sabots(m):
    """Deux onglons par pied, et les longs poils qui retombent dessus."""
    b, k = m.b, m.k; g = .82 if m.calf else 1.0
    for s in "LR":
        sg = 1 if s == "L" else -1; a = b.p(f"foot.{s}"); t_ = b.p(f"toe.{s}"); x = (a[0] + t_[0]) / 2; z1 = t_[2] + .055 * k
        for q in (1, -1):
            sec = []; H = np.linspace(0, 1, 6)
            for u in H:
                y_ = .105 * k * g * u; L_ = (.088 - .030 * u) * k * g; w = (.047 - .010 * u) * k * g; zc = z1 - .075 * k - .050 * k * u
                for j in range(14):
                    an = 2 * math.pi * j / 14; c_, s_ = math.cos(an), math.sin(an); xx = w * c_ * (1 - .28 * max(0, s_) ** 2) * (1 if c_ * q > 0 else .62)
                    sec.append((x + q * .040 * k * g + xx + q * -.010 * k * max(0, s_), y_, zc + L_ * s_))
            F = [[i * 14 + j, i * 14 + (j + 1) % 14, (i + 1) * 14 + (j + 1) % 14, (i + 1) * 14 + j] for i in range(5) for j in range(14)] + [[70 + j for j in range(14)]]
            p = Part(sec, F, [[(float(sec[v][0]), float(sec[v][1])) for v in f] for f in F], "sabot", angle=50)
            if p.face_normals()[7] @ (np.array(sec[7]) - [x + q * .04 * k, 0, z1 - .08 * k]) < 0:
                p.F = [f[::-1] for f in p.F]; p.UV = [v[::-1] for v in p.UV]
            p.ao = np.repeat([.55, .8, .9, 1, .9, .6], 14); m.add(p, **{f"foot__{s}": .75, f"toe__{s}": .25})
        m.add(ball((a[0] * .5 + x * .5, .115 * k * g, (a[2] + z1 - .10 * k) / 2), np.array([.066, .055, .085]) * k * g, "pelage", 9, 14), **{f"foot__{s}": 1})
        S_ = b.p(f"shin.{s}"); rng = np.random.default_rng(7)
        for i in range(70 if not m.calf else 40):
            an = i * 2.4; u = rng.uniform(.30, .97); c_ = S_ * (1 - u) + a * u; c_[1] = max(c_[1], .10 * k); hit = m.leg[s][0].ray_cast(Vector(tuple(c_ + np.array([math.sin(an), 0, math.cos(an)]) * .3)), Vector((-math.sin(an), 0, -math.cos(an))), .3)[0]
            p0 = np.array(hit) if hit is not None else c_; Ln = min(.17 * k, p0[1] - .035) * rng.uniform(.75, 1.0)
            toison(m, p0, [math.sin(an) * .50, -1, math.cos(an) * .45], Ln, .0135 * k, fall=.25, W={f"shin__{s}": 1 - max(0, u - .6) * 1.6, f"foot__{s}": max(0, u - .6) * 1.6}, seed=i + 40 * (s == "L"), mat="pelage_clair" if i % 4 == 0 else "pelage")


def queue(m):
    b, k = m.b, m.k; o = b.p("hips") + np.array([0, .02, -.12 * k]); h = m.trunk[0].ray_cast(Vector((0, o[1], -.8)), Vector((0, 0, 1)), 1.0)[0]; o = np.array(h) if h is not None else o
    P = np.array([o + np.array([.05 * math.sin(t * 2.4), .03 * math.sin(t * 3.1) - .56 * t ** 1.25, -.13 * math.sin(t * 2.0) - .02]) * k for t in np.linspace(0, 1, 15)]); m.add(N.strand(P, .021 * k, "pelage", lambda t: 1.15 - .62 * t, 1, 8), hips=1)
    for i in range(18):
        toison(m, P[-1 - i % 3], [math.sin(i * 2.4) * .35, -1, math.cos(i * 2.4) * .35], .20 * k, .0120 * k, fall=.3, W={"hips": 1}, seed=i + 60, mat="pelage_clair" if i % 2 else "pelage")


def corps(m, seed=1, mane=150, chest=True, **tt):
    b, k = m.b, m.k; skin = poil_uv(m, m.flesh(lambda n: n not in ("head",) and not n.startswith(("foot", "toe")), "pelage")); neck = garrot(m, seed); tete(m, seed, **tt); criniere(m, neck, seed, mane if not m.calf else 60); sabots(m); queue(m)
    y = b.p("neck")[1]; sh = b.p("upper_arm.L")[0]
    for s, g in (("L", 1), ("R", -1)):
        A, E_, H = b.p(f"upper_arm.{s}"), b.p(f"forearm.{s}"), b.p(f"hand.{s}"); d = norm(H - A)
        touffes(m, skin, lambda V, g=g: (V[:, 0] * g > abs(E_[0]) - .05) & (V[:, 0] * g < abs(H[0]) - .03), 60 if not m.calf else 22, .085 * k, .0100 * k, seed + 5, lambda v, d=d: d * 1.1)
    if chest:
        touffes(m, skin, lambda V: (np.abs(V[:, 0]) < .13 * k) & (V[:, 1] < y - .07 * k) & (V[:, 1] > y - .30 * k) & (V[:, 2] > b.p("spine.002")[2]), 70 if not m.calf else 20, .085 * k, .0110 * k, seed + 9)
    return skin


def bande(p, k_, v0, v1, reps, mat="frise"):
    """Peint une frise sur une pièce tournée : `v0..v1` borne la hauteur (fonction des sommets), `reps` tours."""
    p.mat = mat; return p


def tour(path_c, prof, u, v, mat, band=None, M_=30, arc=None, reps=1.0):
    """Terre tournée autour d'un axe : prof [(s, r)…] ; `band` peint la frise n° band du premier au dernier rang."""
    c = [np.array(path_c[0]) + np.array(path_c[1]) * s for s, _ in prof]; n = len(prof)
    for i in range(1, n):
        if np.linalg.norm(c[i] - c[i - 1]) < 1e-5:
            c[i] = c[i] + np.array(path_c[1]) * 1e-4
    p = loft(c, u, v, None, M=M_, arc=arc, grow=0, mat=mat, radius=lambda t, a: prof[int(round(t * (n - 1)))][1], angle=45)
    if band is not None:
        w = len(p.V) // n; S = np.concatenate([[0], np.cumsum([math.hypot(prof[i + 1][0] - prof[i][0], prof[i + 1][1] - prof[i][1]) for i in range(n - 1)])]); S /= S[-1]; UV = []
        for f in p.F:
            js = [i % w for i in f]; wrap = max(js) - min(js) > w / 2; UV.append([(((j + (w if wrap and j < w / 2 else 0)) / (w if arc is None else w - 1)) * reps, (band + .012 + .976 * (1 - S[i // w])) / 8) for i, j in zip(f, js)])
        p.UV = UV; p.mat = "frise"
    return p


def spalliere(m, s, band=4, big=1.0, horn=False):
    """Un grand bol peint retourné sur l'épaule, une lame d'émail dessous."""
    b, k = m.b, m.k; g = 1 if s == "L" else -1; o = b.p(f"upper_arm.{s}") + np.array([.012 * g, .012, 0]) * k; ax = norm(np.array([g * .80, .60, 0])); u = Z; v = norm(np.cross(ax, u)); R = .198 * k * big; W = {f"shoulder__{s}": .55, f"upper_arm__{s}": .45}
    dome = [(-.035, .99), (.02, 1.0), (.25, .965), (.45, .87), (.60, .74)]; cap = [(.60, .74), (.72, .58), (.80, .38), (.84, .14), (.843, .01)]
    m.add(tour((o, ax * R), [(a, r * R) for a, r in dome], u, v, "frise", band, 34, reps=.75).solid(.005), **W); m.add(tour((o, ax * R), [(a, r * R) for a, r in cap], u, v, "glaze", None, 34), **W)
    for a, r, t in ((-.035, 1.0, .0160), (.60, .745, .0095)):
        m.add(cord([o + ax * R * a + R * r * (u * math.cos(q) + v * math.sin(q)) for q in np.linspace(0, 2 * math.pi, 35)], t * k, "brass", 9), **W)
    d = norm(b.p(f"forearm.{s}") - b.p(f"upper_arm.{s}"))
    for i in range(2):
        m.add(tour((b.p(f"upper_arm.{s}") + d * (.075 + .050 * i) * k, d), [(0, .112 * k), (.03 * k, .122 * k), (.066 * k, .132 * k)], Z, np.cross(d, Z), "glaze", None, 24, arc=(-2.0, 2.0) if g > 0 else (-2.0, 2.0)).solid(.004), **{f"upper_arm__{s}": 1})
    if horn:
        for z in (-.055, .055):
            m.add(cordcone([o + ax * R * .70 + [0, 0, z * k], o + ax * R * 1.05 + np.array([.02 * g, .02, z * 1.3]) * k, o + ax * R * 1.25 + np.array([.0, .14, z * 1.5]) * k], .032 * k, "corne", 12), **W)


def colliers(m, skin, seed=1, n=2):
    """Perles de terre cuite et d'émail autour du cou."""
    b, k = m.b, m.k; t = over([skin] + [p for p in m.parts if p.mat.startswith(("linen", "cloth", "leather", "glaze")) and len(p.V) > 20]); n0 = b.p("neck")
    for j in range(n):
        cnt = 30 + 8 * j; L = []
        for i in range(cnt):
            u = i / (cnt - 1) * 2 - 1; x = u * (.120 + .012 * j) * k; y = n0[1] - (.045 + (.100 + .055 * j) * (1 - abs(u) ** 2.4)) * k; h = t.ray_cast(Vector((x, y, 1.0)), Vector((0, 0, -1)), 1.5)[0]
            if h is not None:
                L.append(np.array(h))
        L = np.array(L); G_ = np.maximum(gaussian_filter(L, (2.5, 0), mode="nearest"), -9); G_[:, 2] = np.maximum(G_[:, 2], L[:, 2]); m.add(cord(G_, .0030 * k, "leather_dark", 5))
        for i, p in enumerate(G_):
            r = .0105 * k * (1.7 if i == len(G_) // 2 else 1.25 if i % 4 == 0 else 1); q = ball(p + np.array([0, 0, r * .6]), [r, r, r], ("glaze", "clay", "glaze_noir", "glaze_ocre")[i % 4], 6, 9); q.W = np.repeat(b.weights_at(q.V).mean(0)[None], len(q.V), 0); m.parts.append(q)


def ceinture(m, y, band=2, h=.105, grow=.036):
    b, k = m.b, m.k; z = b.p("hips")[2] - .005; n = 5
    p = loft([(0, y + h * k * (t - .5), z) for t in np.linspace(0, 1, n)], Z, X, m.trunk[0], M=44, grow=lambda t, a: grow * k + .004 * math.sin(t * math.pi), mat="frise", soft=(3, 1)); w = 44; UV = []
    for f in p.F:
        js = [i % w for i in f]; wr = max(js) - min(js) > w / 2; UV.append([((j + (w if wr and j < w / 2 else 0)) / w * 1.75, (band + .012 + .976 * (1 - (i // w) / (n - 1))) / 8) for i, j in zip(f, js)])
    p.UV = UV; W = {"hips": .7, "spine__001": .3}; front = p.V[2 * w].copy(); m.add(p.solid(.005), **W)
    m.add(tour((front + [0, 0, -.006], Z), [(0, .088 * k), (.014, .085 * k), (.026, .066 * k)], X, U, "frise", 7, 26), **W); m.add(tour((front + [0, 0, .012], Z), [(0, .066 * k), (.016, .058 * k), (.028, .032 * k), (.031, .001)], X, U, "glaze", None, 26), **W)


def pagne(m, y, lo, mat="cloth", seed=3, band=6, flare=.09, pan=True):
    """Pagne de laine épaisse, grand pan peint devant."""
    k = m.k; sk = tatter(m, m.skirt(y, lo, .020 * k, mat, flare=flare, depth=.018, folds=8, n=14), seed, .020)
    # Ourlet peint : les rangs du bas, recopiés un cheveu plus loin.
    R = np.round((y - sk.V[:, 1]) / (y - lo) * 13).astype(int); n_ = sk.vertex_normals(); w = 72; hi = 13 - max(2, int(round(.11 * k / ((y - lo) / 13)))); F, UV = [], []
    if len(sk.V) % w == 0 or True:
        row = np.arange(len(sk.V)) // w
        for f in sk.F:
            rs = [row[i] for i in f]
            if min(rs) >= hi - 1 and max(rs) <= 12 and max(f) < 14 * w:
                js = [i % w for i in f]; wr = max(js) - min(js) > w / 2; F.append(f); UV.append([((j + (w if wr and j < w / 2 else 0)) / w * 2.5, (band + .012 + .976 * (r_ - hi + 1) / (13 - hi)) / 8) for r_, j in zip(rs, js)])
    if F:
        out = np.where((n_ * (sk.V - [0, 0, m.b.p("hips")[2]]) * [1, 0, 1]).sum(1) < 0, -1, 1)[:, None]; used = sorted({i for f in F for i in f}); back = {i: j for j, i in enumerate(used)}
        q = Part((sk.V + n_ * out * .0045)[used], [[back[i] for i in f] for f in F], UV, "frise", sk.W[used], angle=60); m.parts.append(q)
    return sk


def cuirasse(m, rows=6, gold=False):
    """Écailles de terre vernissée, rang sur rang, liées sur un gilet de cuir."""
    b, k = m.b, m.k; y1 = b.p("neck")[1] - .075 * k; y0 = b.p("hips")[1] + .02; sx = b.p("upper_arm.L")[0] - .045 * k
    polys = b.region(lambda q: q.startswith(("hips", "spine", "shoulder", "neck")), ("helper-tights",))[1]
    v = shell(b, polys, "leather_dark", .014 * k, [((0, y0 - .04, 0), (0, 1, 0)), ((sx, 0, 0), (-1, 0, 0)), ((-sx, 0, 0), (1, 0, 0)), ((0, y1 + .02 * k, 0), (0, -1, 0))], smooth=14); m.add(v.solid(.005))
    t = over([v]); ys = np.linspace(y0 + .09 * k, y1 - .0 * k, rows); L = (ys[1] - ys[0]) * 1.55
    for i, y in enumerate(ys):
        N.scales(m, t, y, 22, L, .040 * k, .012 + .001 * i, "glaze" if (i % 3 or not gold) else "glaze_ocre", phase=.5 * (i % 2), skip=lambda a, y=y: y > y1 - .14 * k and abs(math.sin(a)) > .80)
    return v


def brassards(m, band=3, t0=.18, t1=.86):
    for s in "LR":
        n = 5; w = 24; v = m.sleeve(s, t0, t1, lambda t, a: (.020 + .024 * (1 - t)) * m.k, "frise", src=("forearm", "hand"), M=w, soft=(2.5, 1.5), n=n); UV = []
        for f in v.F:
            js = [i % w for i in f]; wr = max(js) - min(js) > w / 2; UV.append([((j + (w if wr and j < w / 2 else 0)) / w * .5, (band + .012 + .976 * (i // w) / (n - 1)) / 8) for i, j in zip(f, js)])
        v.UV = UV; ed = [v.V[:w].copy(), v.V[-w:].copy()]; m.add(v.solid(.004), **{f"forearm__{s}": 1})
        for e in ed:
            m.add(cord(list(e) + [e[0]], .0115 * m.k, "brass", 9), **{f"forearm__{s}": 1})


def combattant(name, body, kind="massier", seed=3, helm=True, **tt):
    m = Boeuf(body); b, k = m.b, m.k; cap, bow = kind == "chef", kind == "arc"; w = b.p("spine.001")[1] - .01
    skin = corps(m, seed, 150 if not cap else 190, chest=bow, horn=tt.pop("horn", 1.25 if cap else 1.0), **tt)
    pagne(m, w, b.p("shin.L")[1] + (.02 if not cap else -.14), seed=seed)
    if bow:
        quiver(m, "leather_dark"); colliers(m, skin, seed, 2)
        # Baudrier de cuir en travers du poitrail.
        t = over([skin]); P = []
        for q in np.linspace(0, 2 * math.pi, 41):
            a = q; y = b.p("spine.003")[1] + .00 * k + .17 * k * math.sin(a + .0); d = np.array([math.sin(a), 0, math.cos(a)]); c = np.array([0, y, b.p("spine.002")[2]]); h = t.ray_cast(Vector(tuple(c + d * .5)), Vector(tuple(-d)), .5)[0]
            if h is not None:
                r = np.array(h) - c; l = np.linalg.norm(r); P.append(c + d * (min(l, .24 * k) + .012))
        P = gaussian_filter(np.array(P), (1.5, 0), mode="wrap"); q = cord(P, 1.0, "leather", 8); n = len(P)
        for i in range(n):
            q.V[i * 8:i * 8 + 8] = P[i] + (q.V[i * 8:i * 8 + 8] - P[i]) * np.array([.010, .030, .010]) * k
        m.add(q); spalliere(m, "L", 6, .80)
    else:
        cuirasse(m, 6, cap)
        spalliere(m, "L", 1 if cap else 4, 1.1 if cap else 1.0, horn=cap); spalliere(m, "R", 1 if cap else 2, 1.1 if cap else .9, horn=cap)
        if cap:
            strips(m, w + .01, .30 * k, grow=.036, mat="leather_dark"); cape(m, "cloth"); colliers(m, skin, seed, 1)
    ceinture(m, w + .012, 2 if not cap else 4); brassards(m, 3 if not bow else 6)
    if helm and not bow:
        frontal(m, cap)
    m.write(name)


def frontal(m, cap=False):
    """Plaque de front en terre vernissée, tenue par un lien entre les cornes."""
    at, h = m.at, m.h; rows = [(.126, .000, .050), (.118, .062, .056), (.085, .098, .050), (.050, .112, .036), (.010, .134, .024), (-.020, .158, .012)]; V = []
    for y, z, w in rows:
        for a in np.linspace(-1, 1, 9):
            V.append(at([a * w, y + .004, z + .022 - .030 * a * a * (w / .05)]))
    F = [[i * 9 + j, (i + 1) * 9 + j, (i + 1) * 9 + j + 1, i * 9 + j + 1] for i in range(5) for j in range(8)]; p = Part(V, F, [[(float(V[q][0]), float(V[q][1])) for q in f] for f in F], "glaze", angle=60)
    if p.face_normals()[20][2] < 0:
        p.F = [f[::-1] for f in p.F]; p.UV = [u[::-1] for u in p.UV]
    edge = [V[i * 9] for i in range(6)] + [V[i * 9 + 8] for i in range(5, -1, -1)]; edge = edge + [V[4], edge[0]]
    m.add(p.solid(.006), head=1); m.add(cord(edge, .0052 * h, "brass", 7), head=1)
    c = at([0, .092, .118]); n = norm(np.array([0, .55, .8])); m.add(tour((c - n * .004, n), [(0, .027 * h), (.008, .026 * h), (.013, .018 * h)], X, np.cross(n, X), "glaze_noir", None, 20), head=1); m.add(ball(c + n * .010, [.014 * h] * 3, "glaze_ocre", 7, 10), head=1)


def habitant(name, body, kind="potier", seed=3, old=False, **tt):
    m = Boeuf(body); b, k = m.b, m.k; w = b.p("spine.001")[1] + (.02 if m.lady else -.005); skin = corps(m, seed, 110, chest=kind in ("forge", "porteur") and not m.lady, old=old, **tt)
    y0 = b.p("neck")[1]; top = None
    if m.lady or old or kind == "potier":
        sx = b.p("upper_arm.L")[0] + .02 * k; polys = b.region(lambda q: q.startswith(("hips", "spine", "shoulder", "neck", "upper_arm")), ("helper-tights",))[1]
        top = shell(b, polys, "linen" if not old else "cloth2", (.030 if m.lady else .018) * k, [((0, w - .05, 0), (0, 1, 0)), ((sx, 0, 0), (-1, 0, 0)), ((-sx, 0, 0), (1, 0, 0)), ((0, y0 - .045 * k, 0), (0, -1, 0))], smooth=14); m.add(top.solid(.005))
    sk = pagne(m, w, b.p("foot.L")[1] + (.10 if m.lady or old else .30), "cloth", seed, flare=.12 if m.lady else .08)
    if kind in ("forge", "potier", "porteur"):
        apron(m, top if top is not None else None, sk, "leather" if kind != "porteur" else "leather_dark", .16, y0 - .12 * k)
    ceinture(m, w + .012, {"potier": 6, "forge": 7, "porteur": 2}.get(kind, 3), .070, .050 if m.lady else .034); colliers(m, skin, seed, 3 if m.lady or old else 1)
    if old:      # châle peint
        cape(m, "cloth2")
    if kind == "forge":
        brassards(m, 7)
    m.write(name)


def veau(name, body, seed=3):
    m = Boeuf(body); b, k = m.b, m.k; w = b.p("spine.001")[1]; corps(m, seed, chest=False, horn=.26, up=.8, ring=False, cap=None, fringe=1.3)
    polys = b.region(lambda q: q.startswith(("hips", "spine", "shoulder", "neck")), ("helper-tights",))[1]; sx = b.p("upper_arm.L")[0] - .01
    top = shell(b, polys, "linen", .016 * k, [((0, w - .04, 0), (0, 1, 0)), ((sx, 0, 0), (-1, 0, 0)), ((-sx, 0, 0), (1, 0, 0)), ((0, b.p("neck")[1] - .03, 0), (0, -1, 0))], smooth=10); m.add(top.solid(.004))
    pagne(m, w, b.p("shin.L")[1] + .02, "cloth", seed); ceinture(m, w + .01, 6 if seed % 2 else 3, .075, .026); m.write(name)


def disque(c, prof, mat="glaze", band=None, reps=1.0, M_=40):
    """Pièce tournée autour de l'axe z (plat, soleil)."""
    return tour((np.array(c, float), Z), prof, X, U, mat, band, M_, reps=reps)


def arms():
    """Maillet de grès, grande hache en croissant, lance, arc de cornes, plat peint."""
    W = {}; shaft = lambda a, c, r=.016, mat="wood": loft([(0, y, 0) for y in np.linspace(a, c, 8)], X, Z, None, M=10, radius=lambda t, q: r, grow=0, mat=mat); ring = lambda y, r, mat="brass", h=.016: N.ring_at((0, y, 0), (0, 1, 0), r, h, mat)
    plume = lambda y, n=12, L=.13, r=.018: [N.strand(np.array([[math.sin(i * 2.4) * (r + .03 * t), y - L * t, math.cos(i * 2.4) * (r + .03 * t)] for t in np.linspace(0, 1, 6)]), .009, "hair_nain", lambda t: 1 - .7 * t, .6, 4) for i in range(n)]
    # Maillet : un tambour de grès peint couché dans des frettes de laiton.
    ax = np.array([0, 0, 1.0]); head = tour(((0, .60, 0), ax), [(-.145, .098), (-.08, .112), (0, .116), (.08, .112), (.145, .098)], X, U, "frise", 2, 26, reps=.5)
    W["maillet"] = [shaft(-.17, .66, .0205), grip(-.14, .12, .0205), head, ball((0, -.19, 0), (.026, .030, .026), "glaze", 7, 10), ring(.13, .024), ring(.30, .022), ring(.50, .024)] + plume(.49, 10, .11)
    for g in (1, -1):
        W["maillet"] += [tour(((0, .60, g * .145), ax * g), [(-.006, .110), (.030, .113), (.036, .098), (.066, .072), (.076, .028), (.078, .001)], X, U * g, "brass", None, 26)]
    W["maillet"] += [blade([(.68, -.016, .016), (.74, -.012, .012), (.80, -.001, .001)], .010, "blade_dark")]
    # Hache : deux croissants d'acier, cornes vers le haut, oeil d'émail.
    def crescent(g, R=.33, c=1.08, dep=.26):
        a = np.linspace(-1.28, 1.12, 21); V = []
        for x in a:
            tip = (1 - (abs(x + .08) / 1.20) ** 4) ** .5 if abs(x + .08) < 1.2 else 0; o_ = np.array([0, c + R * math.sin(x), g * (R * math.cos(x) + .0)]); d = norm(np.array([0, math.sin(x), g * math.cos(x)])); q = dep * (.16 + .84 * math.exp(-(x / .55) ** 2)) * tip
            for s_, t_ in ((0, 0), (.022, .0060), (min(.07, q), .0100), (max(q, .004), .0125 if abs(x) < .5 else .003), (min(.07, q), -.0100), (.022, -.0060)):
                V.append(o_ - d * min(s_, max(q, .004)) + [t_, 0, 0])
        F = [[i * 6 + j, i * 6 + (j + 1) % 6, (i + 1) * 6 + (j + 1) % 6, (i + 1) * 6 + j] for i in range(20) for j in range(6)]; V = np.array(V); p = Part(V, F, [[(V[q][2], V[q][1]) for q in f] for f in F], "blade", angle=16)
        if p.face_normals()[10 * 6 + 1][0] < 0:
            p.F = [f[::-1] for f in p.F]; p.UV = [u_[::-1] for u_ in p.UV]
        return p
    W["hache_croissant"] = [crescent(1), crescent(-1, .21, 1.11, .15), shaft(-.50, 1.30, .0230), grip(-.14, .12, .0225), grip(-.46, -.24, .0225), box((0, 1.11, .01), (.046, .15, .10), "brass", bevel=.3), ring(.95, .026), ring(1.22, .026), ball((0, -.52, 0), (.028, .034, .028), "glaze", 7, 10), ball((0, 1.33, 0), (.024, .034, .024), "glaze", 7, 10)]
    W["hache_croissant"] += [ball((g * .024, 1.11, .01), (.010, .026, .026), "glaze", 7, 12) for g in (1, -1)] + plume(.94, 14, .17)
    # Lance : fer en feuille, deux petites cornes en arrêt.
    W["lance_taureau"] = [shaft(-.70, 1.98, .0175), grip(-.12, .10, .0215), tour(((0, .17, 0), U), [(0, .030), (.02, .085), (.045, .098), (.06, .090), (.10, .026)], X, Z, "frise", 6, 24, reps=.5), ball((0, -.72, 0), (.022, .032, .022), "brass", 6, 9), ring(1.96, .024), ring(1.74, .022), ball((0, 1.90, 0), (.026, .044, .026), "glaze", 8, 12),
                          blade([(1.96, -.012, .012), (2.05, -.040, .040), (2.16, -.030, .030), (2.38, -.001, .001)], .012, "blade")] + plume(1.73, 14, .20) + [cordcone([(0, 1.88, g * .015), (0, 1.90, g * .070), (0, 2.00, g * .100)], .013, "corne", 9) for g in (1, -1)]
    # Arc : deux cornes dos à dos, poignée de cuir, bouts d'émail.
    parts = []; L = []
    for g in (1, -1):
        t = np.linspace(0, 1, 22); y = g * (.05 + .74 * t ** .95); z = .030 + .085 * np.sin(t * 2.5) - .26 * t ** 2.4; P = np.stack([t * 0, y, z], 1); R = .0350 * (1 - t) ** .55 * (1 + .05 * np.sin(t * 70) * (t < .55)) + .0065; parts.append(tuyau(P, R, "corne", 10)); parts.append(tuyau(P[16:], R[16:] + .0022, "glaze", 10)); parts += [N.ring_at(P[i], P[i + 1] - P[i - 1], R[i] + .004, .014) for i in (2, 16)]; L.append(P[-2])
    hold = grip(-.085, .085, .0245); hold.V[:, 2] += .034; W["arc_corne"] = parts + [hold, cord([L[0], L[1]], .0019, "linen")]
    # Plat : grand plat creux, trois frises concentriques, soleil d'émail au centre.
    pz = lambda r: .075 - .62 * r * r; rim = .345; pr = lambda a, b, n: [(pz(r), r) for r in np.linspace(a, b, n)]
    W["plat"] = [disque((0, 0, 0), pr(rim, .235, 4), "frise", 1, 1.5, 48), disque((0, 0, 0.0), pr(.235, .155, 3), "frise", 6, 1.5, 48), disque((0, 0, 0), pr(.155, .085, 3), "glaze_noir", None, 1, 40), disque((0, 0, .004), pr(.100, .002, 5), "glaze", None, 1, 40)]
    for r, w_, mat in ((rim, .0230, "brass"), (.235, .0060, "brass"), (.155, .0060, "brass")):
        W["plat"].append(cord([(r * math.sin(a), r * math.cos(a), pz(r)) for a in np.linspace(0, 2 * math.pi, 49)], w_, mat, 7))
    for i in range(12):
        a = i * math.pi / 6; d = np.array([math.sin(a), math.cos(a), 0]); W["plat"].append(cordcone([d * .088 + Z * (pz(.088) + .004), d * .118 + Z * (pz(.118) + .008), d * .146 + Z * (pz(.146) + .004)], .010, "glaze_ocre", 6))
    for g in (1, -1):      # deux cornes sur le marli
        W["plat"].append(cordcone([(g * .10, rim - .030, pz(.33) + .006), (g * .19, rim + .020, pz(.3) + .03), (g * .20, rim + .115, .035)], .034, "corne", 12)); W["plat"].append(ball((g * .10, rim - .030, pz(.33)), [.027] * 3, "brass", 7, 10))
    back = disque((0, 0, -.012), pr(rim, .002, 7), "clay", None, 1, 48); back.F = [f[::-1] for f in back.F]; back.UV = [u_[::-1] for u_ in back.UV]; W["plat"].append(back)
    W["plat"] += [cord([(x, y_, -.010 + pz(.15) - .060 * math.sin((y_ + .13) / .26 * math.pi)) for y_ in np.linspace(-.13, .13, 9)], .013, "leather_dark", 6) for x in (-.07, .07)]
    for p in W["plat"][:4]:
        if p.face_normals()[len(p.F) // 2][2] < 0:
            p.F = [f[::-1] for f in p.F]; p.UV = [u_[::-1] for u_ in p.UV]
    for name, ps in W.items():
        for p in ps:
            p.W = np.zeros((len(p.V), 1)) + 1
        export_static(OUT + "../weapons/" + name + ".glb", ps)


def bride():
    """Chanfrein de terre vernissée à cornes, pour la tête du cheval (repère : voir build_undead_folk.bridle)."""
    c_, s_ = math.cos(.98), math.sin(.98); o, d, u = np.array([0, 1.90, .94]), np.array([0, -s_, c_]), np.array([0, c_, s_]); fr = lambda x, y, z: o + z * d + y * u + x * X
    parts = []; zs = np.linspace(-.03, .44, 10); wd = np.interp(zs, [-.03, .08, .2, .44], [.085, .104, .080, .052]); hg = np.interp(zs, [-.03, .05, .2, .44], [.150, .158, .125, .088]); V = []
    for z, w, y in zip(zs, wd, hg):
        V += [fr(w * math.sin(a), y - w * 1.0 * (1 - math.cos(a)) + .010, z) for a in np.linspace(-1.25, 1.25, 13)]
    F = [[i * 13 + j, i * 13 + j + 1, (i + 1) * 13 + j + 1, (i + 1) * 13 + j] for i in range(9) for j in range(12)]; UV = [[(((v % 13) / 12 - .5) * .32 + .125, (4 + .012 + .976 * 0) / 8) for v in f] for f in F]
    UV = [[((v // 13) / 9 * .5, (6 + .012 + .976 * (v % 13) / 12) / 8) for v in f] for f in F]; p = Part(V, F, UV, "frise", angle=70)
    if p.face_normals()[54] @ u < 0:
        p.F = [f[::-1] for f in p.F]; p.UV = [q[::-1] for q in p.UV]
    parts.append(p.solid(.006)); edge = [V[j] for j in range(13)] + [V[i * 13 + 12] for i in range(1, 10)] + [V[9 * 13 + j] for j in range(11, -1, -1)] + [V[i * 13] for i in range(8, -1, -1)]; parts.append(cord(edge, .0085, "glaze_noir", 7))
    c = fr(0, .172, .06); n = norm(u + d * .1); parts += [tour((c - n * .006, n), [(0, .046), (.012, .044), (.022, .028), (.026, .001)], X, np.cross(n, X), "glaze", None, 24), N.ring_at(c, n, .049, .014)]
    for g in (1, -1):
        t = np.linspace(0, 1, 20); P = np.array([fr(g * (.060 + .26 * math.sin(q * 1.6)), .135 + .02 * math.sin(q * 3) + .26 * q ** 2, -.005 + .07 * math.sin(q * 2.4)) for q in t]); R = .034 * (1 - t) ** .6 * (1 + .05 * np.sin(t * 80) * (t < .5)) + .002; parts.append(tuyau(P, R, "corne", 11)); parts.append(tuyau(P[13:], R[13:] + .0025, "glaze", 11)); parts += [N.ring_at(P[i], P[i + 1] - P[i - 1], R[i] + .005, .016) for i in (1, 13)]
    for p in parts:
        p.W = np.zeros((len(p.V), 1)) + 1
    export_static(OUT + "../weapons/chanfrein_taureau.glb", parts)


def embleme():
    """Emblème : tête de taureau de face, disque entre les cornes."""
    from PIL import Image
    n = 2048; y, x = np.mgrid[0:n, 0:n] / (n / 2) - 1; y = -y; a = np.abs(x)
    body = (a < np.interp(-y, [-.18, -.05, .15, .45, .62, .74], [.20, .29, .25, .15, .17, .02])) & (y < .16) & (y > -.74)
    for t in np.linspace(0, 1, 160):      # cornes
        cx, cy, r = .16 + .62 * math.sin(t * 1.75), .10 + .02 * math.sin(t * 3) + .68 * t ** 2.0, .115 * (1 - t) ** .6 + .006; body |= (a - cx) ** 2 + (y - cy) ** 2 < r * r
    ear = (((a - .44) * .93 + (y + .10) * .36) / .17) ** 2 + ((-(a - .44) * .36 + (y + .10) * .93) / .070) ** 2 < 1; body |= ear
    body &= ~((((a - .165) * .9 + (y + .10) * .35) / .060) ** 2 + ((-(a - .165) * .35 + (y + .10) * .9) / .036) ** 2 < 1); body &= ~(((a - .075) / .032) ** 2 + ((y + .58) / .045) ** 2 < 1)
    body &= ~((a < .012) & (y < .10) & (y > -.42)); r = np.hypot(x, y - .48); body |= (r < .105); body |= (r > .150) & (r < .185)
    im_ = Image.fromarray((body * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS); im = Image.new("RGBA", (512, 512), (255, 255, 255, 0)); im.putalpha(im_); im.save(OUT + "../textures/embleme_taureau.png")


TAUREAUX = {
    "armes": arms, "bride": bride, "embleme": embleme,
    "taureau_massier": lambda: combattant("taureau_massier", "taureau_a", seed=3), "taureau_massier_b": lambda: combattant("taureau_massier_b", "taureau_b", seed=4, up=.75), "taureau_massier_c": lambda: combattant("taureau_massier_c", "taureau_b", seed=5, helm=False, up=.05), "taureau_massier_d": lambda: combattant("taureau_massier_d", "vache_a", seed=6, up=.95, horn=.9),
    "taureau_archer": lambda: combattant("taureau_archer", "vache_a", "arc", seed=7, up=.85, horn=.85), "taureau_archer_b": lambda: combattant("taureau_archer_b", "taureau_b", "arc", seed=8, up=.2), "taureau_archer_c": lambda: combattant("taureau_archer_c", "taureau_a", "arc", seed=9, up=.55),
    "taureau_garde": lambda: combattant("taureau_garde", "taureau_a", "chef", seed=10, up=.60), "taureau_garde_nu": lambda: combattant("taureau_garde_nu", "taureau_a", "chef", seed=10, helm=False, up=.60),
    "taureau_marchande": lambda: habitant("taureau_marchande", "vache_a", "robe", 11, up=.9, horn=.85), "taureau_ancien": lambda: habitant("taureau_ancien", "taureau_old", "robe", 12, old=True, up=.15, horn=1.25), "taureau_forgeron": lambda: habitant("taureau_forgeron", "taureau_a", "forge", 13, up=.3),
    "taureau_porteur": lambda: habitant("taureau_porteur", "taureau_b", "potier", 14, up=.65), "taureau_porteuse": lambda: habitant("taureau_porteuse", "vache_b", "potier", 15, up=.7, horn=.75),
    "taureau_veau": lambda: veau("taureau_veau", "veau_a", 16), "taureau_veau_b": lambda: veau("taureau_veau_b", "veau_b", 17),
}
if __name__ == "__main__":
    for n in sys.argv[1:] or TAUREAUX:
        TAUREAUX[n]()
