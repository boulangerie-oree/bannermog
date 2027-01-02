"""Personnages et armes des trolls (Gauche). Usage : ~/bl/bin/python tools/build_troll_folk.py [nom…]
Les péagers de Pont-Goulu : grands, voûtés, bras jusqu'aux genoux, nez qui pend, crinière de mousse et champignons sur le dos ; armures de barque, de galets et de chaînes de pont."""
import build_bull_folk as B
from build_bull_folk import *
from build_characters import _kin
import heroique as H

LONG = {"torso/torso-vshape-incr": .5, "torso/torso-scale-horiz-incr": .3, "neck/neck-scale-horiz-incr": .6, "neck/neck-scale-depth-incr": .6}
BODIES |= {
    "troll_a": _kin("orc", 1.0, t=LONG), "troll_b": _kin("orc", 1.0, t=LONG | {"torso/torso-vshape-incr": .9}),
    "troll_old": _kin("orc", 1.0, t=LONG | {"torso/torso-vshape-incr": .1}),
    "trolle_a": _kin("orc_f", 1.0, t={"torso/torso-scale-horiz-incr": .3}), "trolle_b": _kin("orc_f", 1.0, t={"torso/torso-scale-horiz-incr": .5}),
    "trollin_a": _kin("orc_kid", 1.0, t={}), "trollin_b": _kin("orc_kid", 1.0, t={}),
}
N.TALL |= {"troll_a": 2.12, "troll_b": 2.05, "troll_old": 1.96, "trolle_a": 2.00, "trolle_b": 1.95, "trollin_a": 1.26, "trollin_b": 1.16}
# largeur, profondeur, tête, jambes, tronc, longueur des bras
N.SHAPE |= {k: (1.00, 1.02, 1.0, .84, .98, 1.26) for k in ("troll_a", "troll_b", "troll_old")} | {k: (1.02, 1.04, 1.0, .86, .98, 1.20) for k in ("trolle_a", "trolle_b")} | {k: (1.05, 1.05, 1.0, .86, .96, 1.16) for k in ("trollin_a", "trollin_b")}


Y = np.array([0, 1.0, 0])


def toison(m, P, d, L, r, mat="mousse", fall=.6, W=None, seed=0, brins=2):
    """Mousse et joncs : moins de brins que le pelage, plus larges (les trolls sont les plus lourds du jeu)."""
    n = len(m.parts); B.toison(m, P, d, L, r * 1.18, mat, fall, W, seed, max(1, brins - 1))
    for q in m.parts[n:]:       # un anneau sur deux
        if len(q.V) == 18:
            keep = [0, 2, 3, 5]; V = q.V.reshape(6, 3, 3)[keep].reshape(-1, 3); ao = np.asarray(q.ao).reshape(6, 3)[keep].reshape(-1); F = [[i * 3 + j, i * 3 + (j + 1) % 3, (i + 1) * 3 + (j + 1) % 3, (i + 1) * 3 + j] for i in range(3) for j in range(3)]
            q.V, q.ao, q.F, q.UV = V, ao, F, [[((j + c) * r * 2 + seed * .17, (i + e) * L * .33) for c, e in ((0, 0), (1, 0), (1, 1), (0, 1))] for i in range(3) for j in range(3)]; q.W = None if q.W is None else q.W[:12]


class Troll(Maker):
    def __init__(self, body):
        if Body.src is None:
            Body(rig, {}, 1.8)
        if not any("/" + body in k and ".." in k for k in BODIES[body][1]):
            N.squat(body)
        super().__init__(body)
        self.calf = body.startswith("trollin"); self.lady = body.startswith("trolle"); self.old = body.endswith("old")
        self.h = 1.10 if self.calf else 1.24 if self.lady else 1.34
        c = E.head_axes(self)[0]; self.o = np.array([0, c[1] - .030 * self.k, c[2] + .060 * self.k])       # tête portée bas, en avant
        self.at = lambda p: self.o + np.array(p, float) * self.h


def tete(m, seed=1, nose=1.0, hair=True, moss_brow=True):
    """Tête de troll : arcade en corniche, nez qui pend jusqu'à la lèvre, grande bouche à dents de galet, oreilles en feuilles."""
    h, o, at = m.h, m.o, m.at; rng = np.random.default_rng(seed); j = m.calf; ns = nose * (.62 if j else .84 if m.lady else 1.0)
    eye = np.array([.036, .004, .088 if not j else .084]); tip = np.array([0, -.052 - .040 * ns, .128 + .030 * ns])
    def f(P, G):
        d = Q(P, (0, .040, -.012), (.078, .074, .098))
        d = J(d, Q(P, (0, -.030, .030), (.066, .060, .066)), .035)                                          # face
        d = J(d, C(P, (0, .030, .080), (.056, .024, .058), .0190, .0165), .014)                             # corniche des arcades
        d = J(d, C(P, (.046, -.030, .066), (.060, -.022, .020), .022, .018), .018)                          # pommettes hautes
        d = J(d, C(P, (0, -.098, .070), (.040, -.088, .034), .026, .020), .022)                             # mâchoire en avant
        d = J(d, C(P, (0, .016, .086), (0, -.022, .120 + .012 * ns), .0140, .0175), .010)                   # arête du nez
        d = J(d, C(P, (0, -.022, .120 + .012 * ns), tip, .0175, .0235 * (.7 + .3 * ns)), .010)
        d = J(d, Q(P, tip + [.019, .012, -.016], (.0150, .0125, .017)), .008)                               # narines
        d = J(d, C(P, (0, -.072, .088), (.046, -.066, .058), .0100, .0075), .010)                           # lèvre du haut
        d = J(d, C(P, (0, -.0885, .094), (.044, -.080, .060), .0105, .0080), .008)                          # lippe
        d = K.carve(d, C(P, (0, -.0795, .108), (.056, -.069, .060), .0030, .0024), .004)                    # bouche
        d = K.carve(d, Q(P, tip + [.019, .000, -.010], (.0068, .0075, .009)), .004)
        d = K.carve(d, Q(P, eye + [.000, -.002, .006], (.0165, .0120, .020)), .006)
        d = K.carve(d, C(P, (.030, -.030, .108), (.044, -.058, .084), .0030, .0030), .006)                  # pli du nez à la bouche
        for i in range(2 if not j else 0):                                                                   # rides du front
            y = .050 + .016 * i; d = K.carve(d, C(P, (0, y + .004, .098), (.040, y, .070), .0022, .0022), .005)
        return d - .0016 * np.sin(P[..., 0] * 95 + seed) * np.sin(G[..., 1] * 110) * np.sin(G[..., 2] * 90 + 1)
    m.add(carved(f, (-.115, -.155, -.135), (.115, .135, .210), .0076, "troll_skin", o, h, [((eye[0], eye[1], eye[2]), (.022, .016, .020)), (tip + [.019, .0, -.010], (.010, .010, .012)), ((0, -.079, .098), (.05, .0065, .03))]), head=1)
    for s in (1, -1):
        e = at(eye * [s, 1, 1] + [0, -.001, -.0045]); n = norm(np.array([s * .20, -.02, 1.0])); rot = align(Z, n); R = .0150 * h * (1.25 if j else 1.12 if m.lady else 1)
        P, F, UV = [], [], []
        for i in range(8):
            a = math.pi * .5 * i / 7
            for q in range(14):
                t = 2 * math.pi * q / 14; P.append(R * np.array([math.sin(a) * math.cos(t), math.sin(a) * math.sin(t), math.cos(a)]))
        for i in range(7):
            for q in range(14):
                k_ = (q + 1) % 14; f_ = [i * 14 + q, (i + 1) * 14 + q, (i + 1) * 14 + k_, i * 14 + k_]; F.append(f_); UV.append([tuple(np.array(P[z])[:2] / R * .5 + .5) for z in f_])
        m.add(Part([e + rot @ q for q in P], F, UV, "eye_troll", angle=180), head=1)
        for g, sh, r in ((1, .58, .0046), (-1, .62, .0036)):           # paupières lourdes
            m.add(cord([e + rot @ (R * 1.05 * np.array([math.cos(t), g * math.sin(t) * sh, .66 - .40 * math.cos(t) ** 2])) for t in np.linspace(0, math.pi, 11)], r * h, "troll_skin", 6), head=1)
        oreille_troll(m, s, seed)
        # Dents de galet : elles débordent de la lippe.
        for i, x in enumerate((.010, .024, .036)):
            if rng.random() < .82:
                m.add(ball(at([s * x, -.0765 + .002 * i, .1015 - 14 * x * x]), np.array([.0058, .0075 + .002 * (i == 1), .0045]) * h, "tooth", 6, 8), head=1)
        if moss_brow:
            for i in range(13):
                u = i / 12; toison(m, at([s * (.006 + .056 * u), .040 - .010 * u, .094 - .030 * u]), [s * (.3 + u), -.10 + .5 * u, 1.0 - .4 * u], .046 * h * (1 + .5 * u), .0066 * h, fall=.75, seed=seed * 31 + i + 50 * (s > 0), mat="mousse")
    for i in range(3 if not j else 1):                                  # verrues et lichen sur le nez
        p = tip + np.array([rng.uniform(-.018, .018), rng.uniform(.010, .040), rng.uniform(-.002, .012)]); m.add(ball(at(p), [.0048 * h] * 3, "troll_skin", 5, 8), head=1)
    return tip


def oreille_troll(m, s, seed=0):
    """Grande oreille en feuille, tombante, entaillée, un anneau de corde ou de laiton."""
    at, h = m.at, m.h; n = 11; c = 7; L = .150 if m.calf else .172; base = np.array([s * .070, .012, -.006]); d = norm(np.array([s * 1.0, -.10 + .1 * math.sin(seed), -.42])); w = norm(np.cross(d, [s * .25, .1, 1.0])); w = w if w[1] > 0 else -w; nr = np.cross(d, w); nr = nr if nr[2] > 0 else -nr
    V = []
    for u in np.linspace(0, 1, n):
        hw = (.044 * math.sin(math.pi * min(1, .20 + u * .80)) ** .8 + .002) * (1 - .22 * (abs(u - .58) < .06)); cen = base + d * L * u + np.array([0, .020 * u - .075 * u * u, 0])
        for a in np.linspace(-1, 1, c):
            V.append(at(cen + w * hw * a + nr * (.022 * a * a * (1 - u * .5) - .004)))
    F = [[i * c + j, i * c + j + 1, (i + 1) * c + j + 1, (i + 1) * c + j] for i in range(n - 1) for j in range(c - 1)]
    p = Part(V, F, [[(float(V[q][1]), float(V[q][0])) for q in f] for f in F], "troll_skin", angle=150); p.ao = np.tile([1, .85, .62, .5, .62, .85, 1], n); m.add(p.solid(.0055 * h), head=1)
    q = V[7 * c + 1]; r = .012 * h
    m.add(cord([q + r * np.array([0, math.cos(t) - .6, math.sin(t)]) for t in np.linspace(0, 2 * math.pi, 15)], .0026 * h, "brass", 6), head=1)
    for i in range(7):
        toison(m, V[(1 + i) * c], [s * .5, -.9, .1], .050 * h, .0060 * h, fall=.4, seed=seed * 17 + i + 400, mat="mousse")


def bosse(m, seed=1):
    """Cou porté en avant et bosse du dos : le troll passe sa vie sous des arches trop basses."""
    b, k, h = m.b, m.k, m.h; n0 = b.p("neck"); w = .62 if m.calf else .84 if m.lady else 1.12 if m.old else 1.0; nu = m.at([0, .010, -.050]); go = m.at([0, -.080, .000])
    def f(P, G):
        d = C(P, np.array([0, n0[1] - .060 * k, n0[2] - .030 * k]), nu, .090 * k, .062 * h)
        d = J(d, Q(P, (0, n0[1] - .050 * k, n0[2] - .085 * k * w), np.array([.165, .120, .095]) * k * w), .07 * k)
        d = J(d, C(P, (.05 * k, n0[1] - .03 * k, n0[2] - .02 * k), (.170 * k, n0[1] - .050 * k, n0[2] - .030 * k), .060 * k * w, .040 * k * w), .05 * k)
        return J(d, C(P, np.array([0, n0[1] - .090 * k, n0[2] + .045 * k]), go, .046 * k, .040 * h), .05 * k)
    p = carved(f, np.array([-.26 * k, n0[1] - .24 * k, n0[2] - .25 * k]), np.array([.26 * k, nu[1] + .10 * h, nu[2] + .20 * h]), .0165, "troll_skin"); y0, y1 = n0[1] - .05 * k, m.at([0, -.02, 0])[1]; W = b.weights_at(p.V); u = np.clip((p.V[:, 1] - y0) / (y1 - y0), 0, 1)
    R = np.zeros_like(W); R[:, rig.index["DEF-neck"]] = np.clip(1 - np.abs(u - .5) * 2, 0, 1); R[:, rig.index["DEF-head"]] = np.clip(u * 2 - 1, 0, 1); R[:, rig.index["DEF-spine.003"]] += np.clip(1 - u * 2, 0, 1); a = np.clip(u * 3, 0, 1)[:, None]
    p.W = W * (1 - a) + R * a; m.parts.append(p); return p


def champignon(m, p, n, r, tall, W, mat="amanite", seed=0):
    """Un champignon qui pousse sur son porteur : pied, lamelles claires, chapeau à pastilles."""
    n = norm(np.array(n, float)); top = np.array(p) + n * tall; up = norm(n * .6 + Y * .5); u = norm(np.cross(up, [.3, .1, .9])); v = np.cross(up, u); M_ = 16; out = []
    out.append(tuyau([np.array(p) - n * .01, np.array(p) + n * tall * .5, top], [r * .30, r * .22, r * .24], "champi", 9))
    out.append(tour((top, up), [(-.10 * r, .22 * r), (-.16 * r, .60 * r), (-.22 * r, .97 * r)], u, v, "champi", None, M_))
    out.append(tour((top, up), [(-.24 * r, .99 * r), (-.10 * r, 1.04 * r), (.16 * r, .93 * r), (.38 * r, .68 * r), (.52 * r, .36 * r), (.56 * r, .01)], u, v, mat, None, M_))
    rng = np.random.default_rng(seed)
    if mat == "amanite":
        for i in range(9):
            a = i * 2.4; q = .25 + .62 * ((i * .37) % 1); out.append(ball(top + up * r * (.57 * (1 - q ** 2.2) + .00) + (u * math.cos(a) + v * math.sin(a)) * r * q, [r * rng.uniform(.07, .13)] * 3, "champi", 4, 6))
    for q in out:
        if isinstance(W, np.ndarray):
            q.W = np.repeat(W[None], len(q.V), 0); m.parts.append(q)
        else:
            m.add(q, **W)


def jardin(m, hump, seed=1, n=150, shrooms=7, long=1.0):
    """Ce qui pousse sur le dos : mousse épaisse, joncs, champignons."""
    b, k = m.b, m.k; nV = hump.vertex_normals(); rng = np.random.default_rng(seed); n0 = b.p("neck"); y = hump.V[:, 1]
    back = np.where((nV[:, 2] < .25) & (y > n0[1] - .17 * k) & ((nV[:, 1] > -.2)))[0]
    for j, i in enumerate(rng.choice(back, n)):
        d = nV[i] * .9 + [0, -.35, -.1]; toison(m, hump.V[i] - nV[i] * .004, d, rng.uniform(.06, .17) * k * long, .0100 * k, fall=.65, W=hump.W[i], seed=seed * 300 + j, brins=3, mat=("mousse", "mousse", "mousse_claire", "jonc")[j % 4])
    up = np.where((nV[:, 1] > .25) & (nV[:, 2] < .2) & (np.abs(hump.V[:, 0]) > .03 * k) & (y < n0[1] + .06 * k))[0]; done = []
    for j, i in enumerate(rng.permutation(up)):
        if len(done) >= shrooms:
            break
        if all(np.linalg.norm(hump.V[i] - q) > .062 * k for q in done):
            done.append(hump.V[i]); r = rng.uniform(.022, .050) * k; champignon(m, hump.V[i], nV[i] + [0, .5, 0], r, r * rng.uniform(1.0, 1.7), hump.W[i], "amanite" if j % 3 else "champi_bleu", seed + j)


def criniere_troll(m, seed=1, n=46, long=1.0, mat="jonc"):
    """Cheveux : joncs et mousse, du front à la nuque, rejetés en arrière."""
    h = m.h; rng = np.random.default_rng(seed)
    for i in range(n if not m.calf else 26):
        t = (i + .5) / n if not m.calf else (i + .5) / 26; a = rng.uniform(-1, 1); p = np.array([a * .050 * (1 - .2 * t), .108 - .10 * t ** 2.2 - .018 * a * a, .050 - .150 * t])
        toison(m, m.at(p), [a * .8, 1.0 - .9 * t, -.55 - .3 * t], rng.uniform(.13, .25) * h * long, .0088 * h, fall=.80, seed=seed * 70 + i, brins=3, mat=mat if i % 3 else "mousse")


def pieds(m):
    """Longs pieds nus, quatre gros orteils, ongles d'ardoise."""
    b, k = m.b, m.k
    for s in "LR":
        g = 1 if s == "L" else -1; a = b.p(f"foot.{s}"); t_ = b.p(f"toe.{s}"); x = (a[0] + t_[0]) / 2; z1 = t_[2] + .02 * k
        def f(P, G):
            X_ = np.stack([G[..., 0] * g, G[..., 1], G[..., 2]], -1); c = np.array([0, 0, 0])
            d = C(X_, (0, .100 * k, a[2] - z1), (.004 * k, .040 * k, -.01 * k), .056 * k, .044 * k); d = J(d, C(X_, (0, .034 * k, a[2] - z1 - .035 * k), (0, .030 * k, -.01), .040 * k, .046 * k), .03 * k)
            d = J(d, C(X_, (-.030 * k, .030 * k, 0), (.034 * k, .026 * k, -.012 * k), .034 * k, .030 * k), .03 * k)
            for i, (px, l, r) in enumerate(((-.048, .100, .0250), (-.013, .108, .0215), (.020, .092, .0200), (.050, .068, .0190))):
                d = J(d, C(X_, (px * k * .8, .026 * k, .02 * k), (px * k * 1.1, .0205 * k, l * k), r * k, r * k * .95), .010 * k)
            return np.maximum(d, -G[..., 1])
        p = carved(f, np.array([-.12 * k, -.012, -.19 * k]), np.array([.12 * k, .175 * k, .155 * k]), .0125 * k, "troll_skin", (x, 0, z1)); z = p.V[:, 2]; u = np.clip((z - z1 - .01 * k) / (.05 * k), 0, 1); W = np.zeros((len(p.V), m.b.weights_at(p.V[:1]).shape[1])); W[:, rig.index[f"DEF-foot.{s}"]] = 1 - u; W[:, rig.index[f"DEF-toe.{s}"]] = u; p.W = W; m.parts.append(p)
        for px, l, r in ((-.048, .100, .0250), (-.013, .108, .0215), (.020, .092, .0200), (.050, .068, .0190)):
            m.add(ball((x + g * px * k * 1.1, .026 * k, z1 + (l + .014) * k), np.array([r * .72, r * .50, r * .95]) * k, "ongle", 6, 9), **{f"toe__{s}": 1})
        for i in range(16):
            an = i * 2.4; toison(m, np.array([x + .050 * k * math.sin(an), .125 * k, a[2] + .050 * k * math.cos(an)]), [math.sin(an) * .6, -1, math.cos(an) * .5], .075 * k, .0090 * k, fall=.25, W={f"shin__{s}": .4, f"foot__{s}": .6}, seed=i + 40 * (s == "L"), mat="mousse")


def queue_troll(m, tuft=True):
    """Longue queue de vache, un nœud dedans."""
    b, k = m.b, m.k; o = b.p("hips") + np.array([0, .02, -.12 * k]); h = m.trunk[0].ray_cast(Vector((0, o[1], -.8)), Vector((0, 0, 1)), 1.0)[0]; o = np.array(h) if h is not None else o
    P = np.array([o + np.array([.10 * math.sin(t * 3.0), -.62 * t ** 1.2 + .10 * max(0, t - .7) ** 1.0, -.16 * math.sin(t * 2.2) - .02]) * k for t in np.linspace(0, 1, 18)]); m.add(N.strand(P, .020 * k, "troll_skin", lambda t: 1.15 - .68 * t, 1, 8), hips=1)
    m.add(N.ring_at(P[13], P[14] - P[12], .013 * k, .020, "rope"), hips=1)
    for i in range(16 if tuft else 0):
        toison(m, P[-1 - i % 3], [math.sin(i * 2.4) * .45, -1, math.cos(i * 2.4) * .45], .17 * k, .0110 * k, fall=.3, W={"hips": 1}, seed=i + 60, mat="mousse" if i % 2 else "jonc")


def corps(m, seed=1, back=150, shrooms=7, nose=1.0, hair=1.0, mat="jonc", cuisses=True, buste=True):
    skin = m.flesh(lambda n: n not in ("head",) and (cuisses or not n.startswith("thigh")) and (buste or n not in ("hips", "spine", "spine.001", "spine.002")) and not n.startswith(("foot", "toe")), "troll_skin")
    if not buste:      # rien sous la chemise : la poitrine nue la traversait
        y = m.b.p("neck")[1] - .12 * m.k; keep = [i for i, f in enumerate(skin.F) if not (skin.V[f].mean(0)[1] < y and abs(skin.V[f].mean(0)[0]) < .17 * m.k and skin.V[f].mean(0)[2] > m.b.p("spine.003")[2])]; skin.F = [skin.F[i] for i in keep]; skin.UV = [skin.UV[i] for i in keep]
    hump = bosse(m, seed); tete(m, seed, nose); criniere_troll(m, seed, long=hair, mat=mat); jardin(m, hump, seed, back if not m.calf else 60, shrooms if not m.calf else 3); pieds(m); queue_troll(m)
    return skin


def essai(name="troll_essai", body="troll_a"):
    m = Troll(body); corps(m, 3); w = m.b.p("spine.001")[1] - .01; pagne(m, w, m.b.p("shin.L")[1] + .02, seed=3); m.write(name)


# --- Habits : bordages à clins, galets sanglés, cordages, chaînes de pont ------------------------------------------------

def galet(m, c, r, W, seed=0, squash=(1, 1, 1), mat="galet"):
    """Gros galet de rivière, un peu bosselé."""
    rng = np.random.default_rng(seed); p = ball((0, 0, 0), [1, 1, 1], mat, 6 if r < .04 else 8, 8 if r < .04 else 12); a, d = rng.random(3) * 6, rng.normal(size=3)
    p.V = p.V * (1 + .10 * np.sin(p.V * 2.3 + a).sum(1) / 3)[:, None] * np.array(squash) * r + np.array(c); p.UV = [[(u[0] * r * 4, u[1] * r * 4) for u in f] for f in p.UV]; m.add(p, **W); return p


def maillons(m, P, r, W, mat="iron", thick=.30):
    """Chaîne le long d'une ligne : maillons croisés, gros et peu nombreux."""
    P = np.array(P, float); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); n = max(2, int(L[-1] / (r * 2.5))); S = (np.arange(n) + .5) / n * L[-1]; at = lambda s: np.array([np.interp(s, L, P[:, i]) for i in range(3)])
    for i, s in enumerate(S):
        c = at(s); d = norm(at(min(L[-1], s + r)) - at(max(0, s - r))); u = norm(np.cross(d, [.13, .21, .97])); w = np.cross(d, u); u = u if i % 2 else w
        q = H.jonc([c + d * r * 1.55 * math.cos(t) + u * r * .92 * math.sin(t) for t in np.linspace(0, 2 * math.pi, 10)], r * thick, mat, 5, True)
        if isinstance(W, dict):
            m.add(q, **W)
        else:
            q.W = np.repeat(m.b.weights_at(c[None]), len(q.V), 0); m.parts.append(q)


def cordage(m, y, r=.0135, turns=3, grow=.030, W=None, tree=None):
    """Grosse corde de marine enroulée à la taille."""
    b, k = m.b, m.k; z = b.p("hips")[2] - .005
    for i in range(turns):
        p = loft([(0, y + (i - (turns - 1) / 2) * r * 1.85 * k + j * .002, z) for j in range(2)], Z, X, tree or m.trunk[0], M=40, grow=lambda t, a, i=i: (grow + .004 * (i % 2)) * k, mat="rope", soft=(3, 1)); G = p.V[:40]
        n = 84; Q = np.array([G[int(q) % 40] * (1 - q % 1) + G[(int(q) + 1) % 40] * (q % 1) for q in np.linspace(0, 40, n)]); c = Q.mean(0)
        for s in range(2):       # deux torons qui se croisent
            ph = np.arange(n) * 2 * math.pi * 14 / (n - 1) + s * math.pi; o = norm_rows((Q - c) * [1, 0, 1]); m.add(H.jonc(Q + o * (r * .46 * k * np.cos(ph))[:, None] + U * (r * .46 * k * np.sin(ph))[:, None], r * .60 * k, "rope", 5, True), **(W or {"hips": .7, "spine__001": .3}))


norm_rows = lambda V: V / np.maximum(1e-9, np.linalg.norm(V, axis=1))[:, None]


def bordages(m, rows=6, paint="bordage", w=None):
    """Cuirasse en bordages de barque : des virures à clins autour du torse, clous de fer, bretelles de corde."""
    b, k = m.b, m.k; y1 = b.p("neck")[1] - .125 * k; y0 = (w or b.p("hips")[1]) + .030 * k; sx = b.p("upper_arm.L")[0] - .045 * k
    polys = b.region(lambda q: q.startswith(("hips", "spine", "shoulder", "neck")), ("helper-tights",))[1]
    v = shell(b, polys, "leather_dark", .012 * k, [((0, y0 - .04, 0), (0, 1, 0)), ((sx, 0, 0), (-1, 0, 0)), ((-sx, 0, 0), (1, 0, 0)), ((0, y1 + .01 * k, 0), (0, -1, 0))], smooth=14, level=0); m.add(v.solid(.005)); tree = over([v]); M_ = 40; h = (y1 - y0) / rows
    for i in range(rows):
        ys = y0 + h * i + h * np.array([-.16, .0, .5, 1.0]); z = b.p("spine.002")[2] - .01; gr = np.array([.030, .032, .024, .012]) * k
        p = loft([(0, y, z) for y in ys], Z, X, tree, M=M_, grow=lambda t, a: float(np.interp(t, np.linspace(0, 1, 4), gr)), mat=(paint if i % 3 == 1 else "derive"), soft=(4, 1.5), rmax=.36 * k); G = p.V.reshape(4, M_, 3).copy(); p.UV = [[(u[1], u[0]) for u in f] for f in p.UV]; m.add(p.solid(.008))
        for j in range(1, M_, 5):
            m.add(ball(G[1][j] + [0, .012 * k, 0], [.0085 * k] * 3, "iron", 3, 6))
    for g in (1, -1):     # bretelles
        t = over([v]); P = []
        for q in np.linspace(0, 1, 22):
            a = math.pi * q; x = g * (.105 - .02 * math.sin(a)) * k; y = y1 - .03 * k; c = np.array([x, y, b.p("spine.003")[2]]); d = np.array([0, math.sin(a), math.cos(a)]); hit = t.ray_cast(Vector(tuple(c + d * .6)), Vector(tuple(-d)), .6)[0]
            if hit is not None:
                P.append(np.array(hit) + d * .012 * k)
        if len(P) > 6:
            m.add(H.jonc(gaussian_filter(np.array(P), (1.2, 0), mode="nearest"), .017 * k, "rope", 7))
    return v


def epaule_coque(m, s, R=.190, paint="bordage", fer=True, shroom=True, seed=1):
    """Épaulière taillée dans une barque : quatre virures qui se chevauchent, une quille, l'étrave vers l'extérieur."""
    b, k = m.b, m.k; g = 1 if s == "L" else -1; o = b.p(f"upper_arm.{s}") + np.array([.012 * g, .0, -.004]) * k; ax = norm(np.array([g * .62, .80, 0])); R = R * k; W = {f"shoulder__{s}": .60, f"upper_arm__{s}": .40}; out = norm(np.cross(Z, ax)) * -g; out = out if out[0] * g > 0 else -out
    lob = lambda a, t: 1 + .26 * max(0, math.cos(a)) ** 4
    prof = [(-.16, 1.05), (.10, 1.06), (.10, 1.00), (.34, .94), (.34, .88), (.56, .74), (.56, .67), (.74, .44), (.74, .36), (.82, .02)]
    for i in range(0, 10, 2):
        P = H.dome(o, ax, out, R, prof[i:i + 2], m_=29, lobe=lob); p = H.coque(P, paint if i in (2, 6) else "derive", .007, out=o); m.add(p, **W)
        if i == 0:
            m.add(H.jonc(P[0], .0125 * k, "iron" if fer else "rope", 7, True), **W)
            for j in range(1, 29, 4):
                m.add(ball(P[0][j] * .45 + P[1][j] * .55, [.0105 * k] * 3, "iron", 3, 6), **W)
    K = [o + ax * R * h + out * R * r * lob(0, 0) for h, r in [(-.22, 1.10), (.1, 1.12), (.38, 1.0), (.60, .78), (.80, .44), (.90, .0)]] + [o + ax * R * h - out * R * r for h, r in [(.80, .42), (.60, .76), (.36, .96), (.05, 1.06)]]
    m.add(H.jonc(gaussian_filter(np.array(K), (.6, 0), mode="nearest"), .0175 * k, "wood_dark", 7), **W)
    d = norm(b.p(f"forearm.{s}") - b.p(f"upper_arm.{s}"))
    for i in range(2):
        a0 = b.p(f"upper_arm.{s}") + d * (.085 + .055 * i) * k; A = np.linspace(-1.9, 1.9, 21); sd = norm(np.cross(d, Z)); sd = sd if sd[1] > 0 else -sd
        G = np.array([[a0 + d * (t * .078) * k + (.112 + .026 * t) * k * (sd * math.cos(a) * 1.05 + Z * math.sin(a)) for a in A] for t in (0, .5, 1)]); m.add(H.coque(G, "derive" if i else paint, .007, out=a0), **{f"upper_arm__{s}": 1}); m.add(H.jonc(G[-1], .0085 * k, "iron" if fer else "rope", 6), **{f"upper_arm__{s}": 1})
    if shroom:
        for i, (t, a) in enumerate(((.62, 2.3), (.70, 1.2), (.40, 2.9))):
            p = o + ax * R * t + R * .72 * (1.1 - t * .6) * (out * math.cos(a) + np.cross(ax, out) * math.sin(a)); champignon(m, p, ax + .3 * (p - o) / R, (.040, .028, .024)[i] * k, .045 * k, W, "amanite" if i != 1 else "champi_bleu", seed + i)
    for i in range(18):
        a = i * 2.4; h = .30 + .5 * ((i * .37) % 1); p = o + ax * R * h + R * (1.02 - h * .6) * (out * math.cos(a) + np.cross(ax, out) * math.sin(a)); toison(m, p, norm(p - o) - U * .3, .060 * k, .0095 * k, fall=.7, W=W, seed=seed * 9 + i, mat=("mousse", "mousse_claire")[i % 2])
    return o, ax, R


def epaule_galets(m, s, seed=1, big=1.0):
    """De l'autre côté : des galets sanglés dans un filet de corde."""
    b, k = m.b, m.k; g = 1 if s == "L" else -1; o = b.p(f"upper_arm.{s}") + np.array([.03 * g, .035, 0]) * k; W = {f"shoulder__{s}": .55, f"upper_arm__{s}": .45}
    for i, (x, y, z, r, q) in enumerate(((.035, .070, .010, .112, (1.0, .74, 1.05)), (.085, .012, .085, .070, (.9, .85, 1)), (.090, .010, -.080, .074, (.9, .85, 1)), (-.050, .085, .085, .058, (1, .8, 1)), (-.050, .085, -.080, .060, (1, .8, 1)), (.128, -.045, .005, .062, (.75, 1, 1.1)))):
        galet(m, o + np.array([x * g, y, z]) * k * big, r * k * big, W, seed + i, q)
    for z in (-.045, .050):
        m.add(H.jonc([o + np.array([g * (.026 + .140 * math.sin(a)), -.004 + .140 * math.cos(a), z * (1 + .25 * math.sin(a))]) * k * big for a in np.linspace(-1.2, 2.2, 21)], .0125 * k, "rope", 7), **W)
    champignon(m, o + np.array([-.02 * g, .150, .03]) * k * big, [g * .1, 1, .1], .034 * k, .050 * k, W, "amanite", seed); champignon(m, o + np.array([-.045 * g, .140, -.03]) * k * big, [-g * .2, 1, -.2], .022 * k, .036 * k, W, "champi_bleu", seed + 1)


def brassard(m, s, chain=False, planks=True):
    k = m.k; W = {f"forearm__{s}": 1}
    if planks:      # douelles de tonneau cerclées de fer
        M_ = 24; v = m.sleeve(s, .16, .88, lambda t, a: (.046 - .026 * t + .0040 * (1 if int(a / (2 * math.pi) * 12) % 2 else 0)) * k, "derive", src=("forearm", "hand"), M=M_, soft=(3, 2), n=5); G = v.V.reshape(5, M_, 3).copy(); m.add(v.solid(.005), **W)
        for i, t in ((0, .0120), (2, .0085), (4, .0110)):
            m.add(H.jonc(list(G[i]) + [G[i][0]], t * k, "iron", 7, True), **W)
    if chain:
        e, h = m.b.p(f"forearm.{s}"), m.b.p(f"hand.{s}"); d = norm(h - e); u = norm(np.cross(d, Z)); w = np.cross(d, u); maillons(m, [e + (h - e) * (.18 + .66 * t) + (.082 - .018 * t) * k * (u * math.cos(t * 14) + w * math.sin(t * 14)) for t in np.linspace(0, 1, 60)], .021 * k, W)


def bandes(m, s, leg=True, turns=7, mat="rope"):
    """Corde enroulée autour du mollet ou de l'avant-bras."""
    k = m.k; t = m.leg[s][0] if leg else None; a, c = (m.b.p(f"shin.{s}"), m.b.p(f"foot.{s}")) if leg else (m.b.p(f"forearm.{s}"), m.b.p(f"hand.{s}")); d = norm(c - a); u = norm(np.cross(d, X if leg else Z)); w = np.cross(d, u); P = []; tr = t if leg else m.arm[s][0]
    for q in np.linspace(0, 1, turns * 9):
        o = a + (c - a) * (.22 + .60 * q); e = u * math.cos(q * turns * 2 * math.pi) + w * math.sin(q * turns * 2 * math.pi); h = tr.ray_cast(Vector(tuple(o + e * .3)), Vector(tuple(-e)), .3)[0]; P.append((np.array(h) if h is not None else o + e * .07 * k) + e * .010 * k)
    m.add(H.jonc(gaussian_filter(np.array(P), (1, 0), mode="nearest"), .0125 * k, mat, 6), **{(f"shin__{s}" if leg else f"forearm__{s}"): 1})


def jeton(m, c, r, W, n=Z):
    """Le jeton du péage : bronze percé d'une bouche à trois dents."""
    n = norm(np.array(n, float)); u = norm(np.cross(U, n)); v = np.cross(n, u); c = np.array(c, float); m.add(H.coque(H.dome(c, n, v, 1.0, [(0, r), (.020, r * .97), (.028, r * .84), (.020, r * .76), (.021, r * .4), (.021, .001)], m_=29), "brass", 0, out=c - n * .2), **W)
    c = np.array(c) + n * .024; P = [c + r * .44 * (u * math.cos(a)) + v * r * (.50 * math.sin(a) - .22) for a in np.linspace(0, math.pi, 13)]; m.add(H.jonc(P, r * .085, "iron", 6), **W)
    for x in (-.22, 0, .22):
        q = c + u * r * x + v * r * (.24 - abs(x) * .4); m.add(H.jonc([q, q - v * r * .15, q - v * r * .30], [r * .085, r * .05, .001], "tooth", 6), **W)
    for g in (1, -1):
        m.add(ball(c + u * g * r * .24 + v * r * .50, [r * .10] * 3, "iron", 5, 8), **W)


def proue(m, grand=True):
    """Casque du péager en chef : l'avant d'une barque posé à l'envers, l'étrave en visière, une lanterne au bout."""
    h, at = m.h, m.at; o = at([0, .052, -.018]); ax = norm(np.array([0, 1.0, -.16])); fr = norm(np.cross(X, ax)); fr = fr if fr[2] > 0 else -fr; R = .128 * h; W = {"head": 1}; lob = lambda a, t: 1 + .58 * max(0, math.cos(a)) ** 5 + .10 * max(0, -math.cos(a)) ** 2
    prof = [(-.10, .98), (.18, 1.0), (.18, .94), (.48, .86), (.48, .80), (.76, .58), (.76, .50), (.94, .02)]
    for i in range(0, 8, 2):
        P = H.dome(o, ax, fr, R, prof[i:i + 2], m_=33, lobe=lob); m.add(H.coque(P, ("derive", "bordage", "derive", "bordage")[i // 2], .006, out=o), **W)
        if i == 0:
            m.add(H.jonc(P[0], .0100 * h, "iron", 7, True), **W)
            for j in range(1, 33, 4):
                m.add(ball((P[0][j] + P[1][j]) / 2, [.0080 * h] * 3, "iron", 3, 6), **W)
    K = np.array([o + ax * R * y + fr * R * z for y, z in ((-.10, 1.60), (.10, 1.66), (.34, 1.56), (.60, 1.26), (.84, .70), (.98, .0), (.86, -.52), (.56, -.86), (.1, -1.10))]); m.add(H.jonc(gaussian_filter(K, (.5, 0), mode="nearest"), .0130 * h, "wood_dark", 7), **W)
    if grand:      # figure de proue : la bouche du pont
        m.add(H.jonc([K[1], K[1] + fr * .05 * h + ax * .030 * h, K[1] + fr * .075 * h + ax * .085 * h, K[1] + fr * .050 * h + ax * .130 * h], [.016 * h, .014 * h, .011 * h, .004 * h], "wood_dark", 8), **W)
        for g in (1, -1):
            H.pique(m, o + X * g * R * .92 + ax * R * .25, [g * 1.0, .18, -.05], .15 * h, .026 * h, W, "tusk", bend=(g * .01, .10, .02))


def sangle_ancre(m, skin):
    """Chaîne en bandoulière, une petite ancre sur le ventre."""
    b, k = m.b, m.k; t = over([skin] + [p for p in m.parts if p.mat in ("derive", "bordage", "bordage_ocre", "leather_dark")]); P = []
    for a in np.linspace(0, 2 * math.pi, 61):
        d = np.array([math.sin(a), 0, math.cos(a)]); y = b.p("spine.003")[1] - .02 * k + .16 * k * math.sin(a); c = np.array([0, y, b.p("spine.002")[2]]); h = t.ray_cast(Vector(tuple(c + d * .5)), Vector(tuple(-d)), .5)[0]; r = np.array(h) - c if h is not None else d * .2; l = min(np.linalg.norm(r), .27 * k); P.append(c + d * (l + .018 * k))
    maillons(m, gaussian_filter(np.array(P), (1.5, 0), mode="wrap"), .026 * k, None)


def jupe(m, y, lo, seed=3, mat="cloth", flare=.09, deep=.055, slits=True):
    """Voile déchirée nouée à la taille : lés de deux tons, bas en lambeaux."""
    return tatter(m, m.skirt(y, lo, .036 * m.k, mat, flare=flare, depth=.022, folds=9, n=14, slits=slits), seed, deep)


def filet(m, y, drop=.20, n=22):
    """Filet de pêche noué à la ceinture, des galets percés pour le lester."""
    b, k = m.b, m.k; t = over([p for p in m.parts if p.mat.startswith("cloth")] + [m.parts[0]]); z = b.p("hips")[2]
    def at(a, h):
        d = np.array([math.sin(a), 0, math.cos(a)]); c = np.array([0, y - h * k, z]); q = t.ray_cast(Vector(tuple(c + d * .8)), Vector(tuple(-d)), .8)[0]; return (np.array(q) if q is not None else c + d * .2 * k) + d * .010 * k
    for g in (1, -1):
        for i in range(n):
            a0 = 2 * math.pi * i / n
            if abs(math.sin(a0 / 2)) < .30:
                continue
            m.add(H.jonc([at(a0 + g * u * .62, .01 + drop * u) for u in np.linspace(0, 1, 7)], .0042 * k, "rope", 6), hips=1)
            if g > 0 and i % 2:
                galet(m, at(a0 + .62, drop + .012), .020 * k, {"hips": 1}, i)


def combattant(name, body, kind="peagers", seed=3, helm=True, nose=1.0, mat="jonc", paint="bordage", hair=1.0):
    m = Troll(body); b, k = m.b, m.k; w = b.p("spine.001")[1] - .01; cap, jet = kind == "chef", kind == "jet"
    skin = corps(m, seed, 110, 5, nose=nose, hair=hair, mat=mat, buste=jet and not m.lady)
    jupe(m, w, b.p("shin.L")[1] + (-.08 if cap else -.02), seed); filet(m, w, .22); cordage(m, w + .020, turns=3 if not jet else 2, grow=.034)
    c = m.trunk[0].ray_cast(Vector((0, w + .02, 1.0)), Vector((0, 0, -1)), 1.5)[0]; jeton(m, np.array(c) + [0, 0, .092 * k], (.088 if cap else .072) * k, {"hips": .7, "spine__001": .3})
    for g in (1, -1):       # bouts de chaîne qui pendent
        q = np.array([g * .105 * k, w - .01, 0]); h = m.trunk[0].ray_cast(Vector((q[0], q[1], 1.0)), Vector((0, 0, -1)), 1.5)[0]; h = np.array(h) + [0, 0, .078 * k]; maillons(m, [h, h + [g * .005, -.10 * k, .03 * k], h + [g * .012, -(.24 if g > 0 else .19) * k, .045 * k]], .019 * k, {"hips": 1})
    if jet:
        if m.lady:      # gilet court en toile de voile
            y0 = b.p("neck")[1]; sx = b.p("upper_arm.L")[0] - .02 * k; polys = b.region(lambda q: q.startswith(("spine", "shoulder", "neck")), ("helper-tights",))[1]
            skin = shell(b, polys, "linen", .024 * k, [((0, y0 - .36 * k, 0), (0, 1, 0)), ((sx, 0, 0), (-1, 0, 0)), ((-sx, 0, 0), (1, 0, 0)), ((0, y0 - .03 * k, 0), (0, -1, 0))], smooth=14, level=0); m.add(skin.solid(.005))
        epaule_galets(m, "L", seed, .80); sangle_ancre(m, skin); brassard(m, "L"); bandes(m, "R", False)
    else:
        bordages(m, 6, paint, w); epaule_coque(m, "L", .205 if cap else .185, paint, seed=seed)
        if cap:
            epaule_coque(m, "R", .205, paint, seed=seed + 4); cape(m, "cloth")
        else:
            epaule_galets(m, "R", seed)
        brassard(m, "L"); brassard(m, "R", chain=True)
    for s in "LR":
        bandes(m, s)
    if helm and cap:
        proue(m)
    m.write(name)


def poisson(m, p, d, L, W, seed=0):
    """Poisson séché, pendu par la queue."""
    d = norm(np.array(d, float)); P = [np.array(p) + d * L * t for t in np.linspace(0, 1, 8)]; q = H.jonc(P, np.array([.10, .035, .09, .16, .17, .14, .09, .03]) * L, "nacre", 8); m.add(q, **W)


def habitant(name, body, kind="marin", seed=3, old=False, nose=1.0, mat="jonc", hair=1.0):
    m = Troll(body); b, k = m.b, m.k; w = b.p("spine.001")[1] + (.02 if m.lady else -.005); skin = corps(m, seed, 120 if not old else 190, 5 if not old else 11, nose=nose, mat=mat, hair=hair, cuisses=False, buste=kind == "forge"); y0 = b.p("neck")[1]; top = None
    if kind != "forge":
        sx = b.p("upper_arm.L")[0] + .02 * k; polys = b.region(lambda q: q.startswith(("hips", "spine", "shoulder", "neck", "upper_arm")), ("helper-tights",))[1]
        top = shell(b, polys, "linen" if not old else "cloth2", (.028 if m.lady else .018) * k, [((0, w - .05, 0), (0, 1, 0)), ((sx, 0, 0), (-1, 0, 0)), ((-sx, 0, 0), (1, 0, 0)), ((0, y0 - .02 * k, 0), (0, -1, 0))], smooth=14, level=0); m.add(top.solid(.005))
    sk = jupe(m, w, b.p("foot.L")[1] + (.12 if m.lady or old else .28), seed, flare=.12 if m.lady else .08, deep=.02, slits=False)
    if kind in ("forge", "poisson"):
        apron(m, top, sk, "leather" if kind == "forge" else "leather_dark", .16, 0)
    cordage(m, w + .015, turns=2, r=.0120, grow=.046 if m.lady else .034); t = over([skin] + ([top] if top is not None else []) + [p for p in m.parts if p.mat.startswith("leather")])
    if kind == "poisson":      # collier de poissons
        for i in range(7):
            u = i / 6 * 2 - 1; x, y = u * .125 * k, y0 - (.085 + .10 * (1 - u * u)) * k; h = t.ray_cast(Vector((x, y, 1.0)), Vector((0, 0, -1)), 1.5)[0]
            if h is not None:
                poisson(m, np.array(h) + [0, 0, .030 * k], [u * .15, -1, .12], (.10 + .02 * (i % 2)) * k, {"spine__003": 1}, i)
    elif kind != "forge":
        c = m.trunk[0].ray_cast(Vector((0, w + .02, 1.0)), Vector((0, 0, -1)), 1.5)[0]; jeton(m, np.array(c) + [0, 0, .100 * k], .058 * k, {"hips": .7, "spine__001": .3})
    if kind == "forge":
        brassard(m, "L"); brassard(m, "R"); maillons(m, [m.at([x, -.075 - .10 * (1 - (x / .09) ** 2), .075 + .03 * (1 - (x / .09) ** 2)]) for x in np.linspace(-.09, .09, 15)], .018 * k, {"spine__003": 1})
    if kind == "marin":        # un cordage en bandoulière
        sangle_ancre(m, skin) if not m.lady else filet(m, w, .26)
    if old:
        cape(m, "cloth2")
    for s in "LR":
        bandes(m, s, turns=5)
    m.write(name)


def petit(name, body, seed=3):
    m = Troll(body); b, k = m.b, m.k; w = b.p("spine.001")[1]; corps(m, seed, hair=.9)
    polys = b.region(lambda q: q.startswith(("hips", "spine", "shoulder", "neck")), ("helper-tights",))[1]; sx = b.p("upper_arm.L")[0] - .01
    top = shell(b, polys, "linen", .016 * k, [((0, w - .04, 0), (0, 1, 0)), ((sx, 0, 0), (-1, 0, 0)), ((-sx, 0, 0), (1, 0, 0)), ((0, b.p("neck")[1] - .05 * k, 0), (0, -1, 0))], smooth=10, level=0); m.add(top.solid(.004))
    jupe(m, w, b.p("shin.L")[1] + .0, seed, deep=.04); cordage(m, w + .01, turns=2, r=.012, grow=.030); m.write(name)


def arms():
    """Ancres, gaffe, harpon de jet, écu en proue."""
    W = {}; shaft = lambda a, c, r=.016, mat="wood_dark": loft([(0, y, 0) for y in np.linspace(a, c, 8)], X, Z, None, M=10, radius=lambda t, q: r, grow=0, mat=mat); ring = lambda y, r, h=.018: H.jonc([(r * math.cos(a), y, r * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 17)], h * .6, "iron", 6, True)
    corde = lambda a, c, r, n: H.jonc([(r * math.cos(t * n * 6.283), a + (c - a) * t, r * math.sin(t * n * 6.283)) for t in np.linspace(0, 1, n * 10)], .0068, "rope", 6)
    def tete_d_ancre(y, s, t=.030):
        """Tête d'ancre : la couronne en haut, deux bras qui redescendent, des pattes larges et tranchantes (plan y-z)."""
        a = np.linspace(-1.30, 1.30, 23); R = .30 * s; P = np.stack([a * 0, y + R * np.cos(a) - R, R * 1.06 * np.sin(a)], 1); out = [H.jonc(P, t * s * (1.12 - .45 * (np.abs(a) / 1.3) ** 2), "iron", 7), ball((0, y + .012 * s, 0), (.046 * s, .050 * s, .052 * s), "iron", 8, 12)]
        for g in (1, -1):
            e, d = P[-1 if g > 0 else 0], norm(np.array([0, -math.sin(1.30), g * math.cos(1.30)])); side = np.array([0, g * d[2] * 1.0, -g * d[1]]); tip = e + d * .17 * s; V = []
            base = [e - d * .05 * s, e + side * .0]; w_ = .085 * s
            pts = [e - d * .07 * s, e - d * .00 * s + side * w_, tip, e - d * .00 * s - side * w_ * .8]
            for x in (.011, -.011):
                V += [q + X * x * s for q in pts]
            V += [(pts[0] * .5 + pts[1] * .25 + pts[3] * .25) + X * .030 * s, (pts[0] * .5 + pts[1] * .25 + pts[3] * .25) - X * .030 * s]
            F = []
            for i in range(4):
                j = (i + 1) % 4; F += [[i, j, 8], [j + 4, i + 4, 9], [i, i + 4, j + 4, j]]
            V = np.array(V); p = Part(V, F, [[(V[q][2], V[q][1]) for q in f] for f in F], "blade_dark", angle=20); c = V.mean(0); fn = p.face_normals()
            for i, f in enumerate(F):
                if fn[i] @ (V[f].mean(0) - c) < 0:
                    p.F[i] = f[::-1]; p.UV[i] = p.UV[i][::-1]
            out.append(p)
        return out
    W["ancre"] = [shaft(-.17, .60, .0195), grip(-.14, .12, .0205), ring(.14, .024), ring(.40, .024), corde(.42, .54, .0245, 5), ring(-.18, .024)] + tete_d_ancre(.70, .86) + [H.jonc([(0, .52, 0), (0, .70, 0)], .026, "iron", 7), H.jonc([(0, -.215 + .032 * math.cos(a), .032 * math.sin(a)) for a in np.linspace(0, 6.283, 15)], .0075, "iron", 6, True)]
    W["grande_ancre"] = [shaft(-.50, 1.00, .0235), grip(-.14, .12, .0235), grip(-.46, -.24, .0235), H.jonc([(0, .86, 0), (0, 1.26, 0)], [.036, .034], "iron", 8), ring(.86, .036, .022), ring(-.20, .027), corde(.62, .80, .0285, 7)] + tete_d_ancre(1.30, 1.28, .034) + [box((0, .98, 0), (.34, .050, .050), "wood_dark", bevel=.3), ring(-.50, .027)] + [H.jonc([(x, .98 + .034 * math.cos(a), .034 * math.sin(a)) for a in np.linspace(0, 6.283, 13)], .008, "iron", 6, True) for x in (-.13, .13)]
    for x, t in ((.02, .0), (-.02, .5)):       # bout de chaîne qui pend du jas
        pass
    croc = [H.jonc([(0, 1.86, 0), (0, 1.98, .030), (0, 2.03, .090), (0, 1.98, .140), (0, 1.90, .140)], [.020, .019, .016, .012, .002], "iron", 8)]
    W["gaffe"] = [shaft(-.70, 1.92, .0180), grip(-.12, .10, .0215), ring(1.70, .024), ring(1.90, .025), corde(1.72, 1.86, .0235, 6), blade([(1.90, -.014, .014), (1.98, -.040, .040), (2.08, -.032, .032), (2.34, -.001, .001)], .013, "blade_dark"), ball((0, -.72, 0), (.026, .034, .026), "iron", 6, 9)] + croc + [champ(0, .18, .07)]
    W["harpon"] = [shaft(-.62, .74, .0135), corde(-.06, .06, .0165, 6), ring(.72, .018, .014), blade([(.72, -.009, .009), (.80, -.030, .030), (.83, -.052, .052), (.84, -.020, .020), (.92, -.034, .034), (.93, -.013, .013), (1.06, -.001, .001)], .008, "blade_dark"), H.jonc([(0, .70 - .30 * t, .020 + .035 * math.sin(t * 3.14)) for t in np.linspace(0, 1, 9)], .0055, "rope", 6)]
    # Écu : la proue d'une barque, l'étrave au milieu.
    parts = []; top, bot = .46, -.50; rows = 7
    hw = lambda y: .285 * (1 - max(0, (-y - .05) / .47) ** 2.2 * .80) * (1 - max(0, (y - .30) / .22) ** 2 * .25); pz = lambda x, y: .125 * (1 - (abs(x) / .30) ** 1.35) - .05 * (y / .5) ** 2
    for i in range(rows):
        y0, y1 = bot + (top - bot) * i / rows, bot + (top - bot) * (i + 1.16) / rows; y1 = min(y1, top); G = np.array([[(u * hw(y), y, pz(u * hw(y), y) + l) for u in np.linspace(-1, 1, 15)] for y, l in ((y0, .014), ((y0 + y1) / 2, .009), (y1, .0))]); parts.append(H.coque(G, "cloth_planche" if False else ("bordage" if i % 3 == 1 else "derive"), .010, out=(0, 0, -1)))
        for u in (-.72, .72):
            y = y0 + .035; parts.append(ball((u * hw(y), y, pz(u * hw(y), y) + .018), [.011] * 3, "iron", 3, 6))
    edge = [(-hw(y), y, pz(hw(y), y) + .004) for y in np.linspace(top, bot, 15)] + [(u * hw(bot), bot, pz(u * hw(bot), bot) + .004) for u in (-.4, .4)] + [(hw(y), y, pz(hw(y), y) + .004) for y in np.linspace(bot, top, 15)] + [(u * hw(top), top, pz(u * hw(top), top) + .004) for u in np.linspace(.8, -.8, 7)]
    parts.append(H.jonc(edge, .0205, "iron", 7, True)); parts.append(H.jonc([(0, y, pz(0, y) + .018 + .05 * max(0, y / top) ** 3) for y in np.linspace(bot - .03, top + .10, 13)], [.020] * 12 + [.014], "wood_dark", 8))
    class M_:       # petit carnet pour réutiliser le jeton
        def add(self, p, **k_): parts.append(p); return p
    jeton(M_(), (0, .06, pz(0, .06) + .018), .125, {}); parts += [cord([(x, y_, .010 - .060 * math.sin((y_ + .13) / .26 * math.pi)) for y_ in np.linspace(-.13, .13, 9)], .013, "leather_dark", 6) for x in (-.07, .07)]
    W["ecu_proue"] = parts
    for name, ps in W.items():
        for p in ps:
            p.W = np.zeros((len(p.V), 1)) + 1
        export_static(OUT + "../weapons/" + name + ".glb", ps)


def champ(x, y, r):
    """Rondelle de garde en bois, pour la gaffe."""
    return tour(((x, y, 0), U), [(0, .024), (.012, r), (.034, r * 1.04), (.046, .024)], X, Z, "derive", None, 20)


def bride():
    """Tête du cheval de rivière : chanfrein d'écorce, algues, champignons, une lanterne de bateau au front (repère : build_bull_folk.bride)."""
    c_, s_ = math.cos(.98), math.sin(.98); o, d, u = np.array([0, 1.90, .94]), np.array([0, -s_, c_]), np.array([0, c_, s_]); fr = lambda x, y, z: o + z * d + y * u + x * X; parts = []
    zs = np.linspace(-.04, .45, 11); wd = np.interp(zs, [-.04, .08, .2, .45], [.088, .108, .084, .056]); hg = np.interp(zs, [-.04, .05, .2, .45], [.152, .160, .127, .090])
    for a0, a1, mat in ((-1.30, -.42, "derive"), (-.46, .46, "bordage"), (.42, 1.30, "derive")):
        G = np.array([[fr(w * math.sin(a), y - w * (1 - math.cos(a)) + .012 + (.006 if mat == "bordage" else 0), z) for a in np.linspace(a0, a1, 6)] for z, w, y in zip(zs, wd, hg)]); parts.append(H.coque(G, mat, .008, out=fr(0, 0, .2)))
    for i in (0, 4, 10):
        z, w, y = zs[i], wd[i], hg[i]; parts.append(H.jonc([fr((w + .010) * math.sin(a), y - w * (1 - math.cos(a)) + .022, z) for a in np.linspace(-1.35, 1.35, 15)], .011, "iron", 7))
    for g in (1, -1):        # bois flottés en guise de cornes
        P = np.array([fr(g * (.062 + .17 * math.sin(q * 1.5)), .14 + .24 * q + .02 * math.sin(q * 7), -.02 - .05 * q) for q in np.linspace(0, 1, 12)]); parts.append(H.jonc(P, .026 * (1 - np.linspace(0, 1, 12)) ** .7 + .006, "ecorce", 8)); parts.append(H.jonc([P[6], P[6] + [g * .05, .05, .05], P[6] + [g * .07, .12, .06]], [.014, .010, .003], "ecorce", 7))
    class Petit:
        parts = []; k = 1.0
        def add(self, p, **k_): parts.append(p); return p
    q = Petit(); W = {}
    for i, (x, y, z, r) in enumerate(((.045, .158, .03, .042), (-.050, .155, .06, .030), (.020, .165, -.03, .026), (-.020, .140, .17, .024))):
        champignon(q, fr(x, y, z), u + X * x * 4, r, r * 1.3, W, "amanite" if i % 3 else "champi_bleu", i)
    rng = np.random.default_rng(4)
    for i in range(70):
        x, z = rng.uniform(-.09, .09), rng.uniform(-.07, .10); P0 = fr(x, .150 - abs(x) * .35, z); L = rng.uniform(.10, .26); dd = norm(X * (x * 9 + rng.normal() * .2) + d * .35 + u * .25); P = np.array([P0 + dd * L * t - U * .55 * L * t * t for t in np.linspace(0, 1, 5)]); parts.append(N.strand(P, .0085, ("mousse", "mousse_claire", "jonc")[i % 3], lambda t: 1 - .75 * t, .6, 4))
    for p in parts:
        p.W = np.zeros((len(p.V), 1)) + 1
    export_static(OUT + "../weapons/chanfrein_troll.glb", parts)


def embleme():
    """Emblème : la bouche du pont, deux yeux ronds, des dents."""
    from PIL import Image
    n = 2048; y, x = np.mgrid[0:n, 0:n] / (n / 2) - 1; y = -y; a = np.abs(x)
    dome_ = ((a / .78) ** 2 + ((y + .70) / 1.28) ** 2 < 1) & (y > -.70); body = dome_ & ~(((a / .47) ** 2 + ((y + .70) / .78) ** 2 < 1) & (y > -.71))
    for g, c in ((0, .0), (1, .20), (2, .37)):      # dents
        yt = -.70 + .78 * np.sqrt(max(0, 1 - (c / .47) ** 2)); body |= (np.abs(a - c) < .075 * np.clip((y - yt + .24) / .24, 0, 1)) & (y < yt + .03) & (y > yt - .24)
    body &= ~(np.hypot(a - .25, y - .22) < .115); body |= np.hypot(a - .25, y - .22) < .05
    ear = (((a - .86) * .87 + (y - .22) * .5) / .24) ** 2 + ((-(a - .86) * .5 + (y - .22) * .87) / .085) ** 2 < 1; body |= ear
    im_ = Image.fromarray((body * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS); im = Image.new("RGBA", (512, 512), (255, 255, 255, 0)); im.putalpha(im_); im.save(OUT + "../textures/embleme_pont.png")


TROLLS = {
    "armes": arms, "bride": bride, "embleme": embleme,
    "troll_peager": lambda: combattant("troll_peager", "troll_a", seed=3), "troll_peager_b": lambda: combattant("troll_peager_b", "troll_b", seed=4, nose=1.3, paint="bordage_ocre", hair=.7), "troll_peager_c": lambda: combattant("troll_peager_c", "troll_b", seed=5, nose=.85, mat="mousse", hair=1.3), "troll_peager_d": lambda: combattant("troll_peager_d", "trolle_a", seed=6, paint="bordage_ocre", hair=1.3),
    "troll_haleur": lambda: combattant("troll_haleur", "trolle_a", "jet", seed=7, nose=.9), "troll_haleur_b": lambda: combattant("troll_haleur_b", "troll_b", "jet", seed=8, nose=1.2, mat="mousse"), "troll_haleur_c": lambda: combattant("troll_haleur_c", "troll_a", "jet", seed=9, hair=.6),
    "troll_garde": lambda: combattant("troll_garde", "troll_a", "chef", seed=10, nose=1.15), "troll_garde_nu": lambda: combattant("troll_garde_nu", "troll_a", "chef", seed=10, nose=1.15, helm=False, hair=1.25),
    "troll_marchande": lambda: habitant("troll_marchande", "trolle_b", "poisson", 11, hair=1.3), "troll_ancien": lambda: habitant("troll_ancien", "troll_old", "vieux", 12, old=True, nose=1.5, mat="mousse", hair=1.2), "troll_forgeron": lambda: habitant("troll_forgeron", "troll_a", "forge", 13, nose=1.1, hair=.6),
    "troll_marin": lambda: habitant("troll_marin", "troll_b", "marin", 14), "troll_marine": lambda: habitant("troll_marine", "trolle_a", "marin", 15, mat="mousse", hair=1.4),
    "troll_petit": lambda: petit("troll_petit", "trollin_a", 16), "troll_petite": lambda: petit("troll_petite", "trollin_b", 17),
}
if __name__ == "__main__":
    for n in sys.argv[1:] or TROLLS:
        TROLLS[n]()
