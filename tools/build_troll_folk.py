"""Personnages et armes des trolls (Gauche). Usage : ~/bl/bin/python tools/build_troll_folk.py [nom…]
Les péagers de Pont-Goulu : grands, voûtés, bras jusqu'aux genoux, nez qui pend, crinière de mousse et champignons sur le dos ; armures de barque, de galets et de chaînes de pont."""
import build_bull_folk as B
from build_bull_folk import *
from build_characters import _kin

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
    m.add(carved(f, (-.115, -.155, -.135), (.115, .135, .210), .0058, "troll_skin", o, h, [((eye[0], eye[1], eye[2]), (.022, .016, .020)), (tip + [.019, .0, -.010], (.010, .010, .012)), ((0, -.079, .098), (.05, .0065, .03))]), head=1)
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
    p = carved(f, np.array([-.26 * k, n0[1] - .24 * k, n0[2] - .25 * k]), np.array([.26 * k, nu[1] + .10 * h, nu[2] + .20 * h]), .0105, "troll_skin"); y0, y1 = n0[1] - .05 * k, m.at([0, -.02, 0])[1]; W = b.weights_at(p.V); u = np.clip((p.V[:, 1] - y0) / (y1 - y0), 0, 1)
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
        p = carved(f, np.array([-.12 * k, -.012, -.19 * k]), np.array([.12 * k, .175 * k, .155 * k]), .0080 * k, "troll_skin", (x, 0, z1)); z = p.V[:, 2]; u = np.clip((z - z1 - .01 * k) / (.05 * k), 0, 1); W = np.zeros((len(p.V), m.b.weights_at(p.V[:1]).shape[1])); W[:, rig.index[f"DEF-foot.{s}"]] = 1 - u; W[:, rig.index[f"DEF-toe.{s}"]] = u; p.W = W; m.parts.append(p)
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


def corps(m, seed=1, back=150, shrooms=7, nose=1.0, hair=1.0, mat="jonc"):
    skin = m.flesh(lambda n: n not in ("head",) and not n.startswith(("foot", "toe")), "troll_skin"); hump = bosse(m, seed); tete(m, seed, nose); criniere_troll(m, seed, long=hair, mat=mat); jardin(m, hump, seed, back if not m.calf else 60, shrooms if not m.calf else 3); pieds(m); queue_troll(m)
    return skin


def essai(name="troll_essai", body="troll_a"):
    m = Troll(body); corps(m, 3); w = m.b.p("spine.001")[1] - .01; pagne(m, w, m.b.p("shin.L")[1] + .02, seed=3); m.write(name)


TROLLS = {"troll_essai": essai}
if __name__ == "__main__":
    for n in sys.argv[1:] or TROLLS:
        TROLLS[n]()
