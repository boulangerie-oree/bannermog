"""Le style « héroïque sculpté » choisi par Paul (2027-01-02) : mains, avant-bras et pieds plus forts, épaulières à étages, bords épais, gros rivets.
Pièces communes à tous les peuples ; chacun les habille de ses matières."""
from charkit import *

X, U, Z = np.eye(3)


def enfler(b, hand=1.30, forearm=1.18, foot=1.24, shin=1.12, chest=1.08):
    """Grossit les extrémités du corps déjà remis au repos, et les articulations des doigts avec elles."""
    ix = b.rig.index; V = b.V; out = V.copy(); base = V[np.unique([c[0] for f in b.faces["body"] for c in f])][:, 1].min()
    w = lambda *names: sum(b.W[:, ix["DEF-" + n]] for n in names)[:, None]
    for s in "LR":
        fingers = [n for n in b.rig.names if n.endswith("." + s) and n.startswith(("DEF-f_", "DEF-thumb"))]
        h = b.p(f"hand.{s}").copy(); e = b.p(f"forearm.{s}"); d = norm(h - e)
        W = b.W[:, [ix[n] for n in fingers] + [ix[f"DEF-hand.{s}"]]].sum(1)[:, None]; out += W * (hand - 1) * (V - h)
        for n in fingers:
            b.P[ix[n]] = h + hand * (b.P[ix[n]] - h)
        r = (V - e) - ((V - e) @ d)[:, None] * d; out += w(f"forearm.{s}") * (forearm - 1) * r
        a, k_ = b.p(f"foot.{s}").copy(), b.p(f"shin.{s}"); g = np.array([a[0], base, a[2]])
        out += w(f"foot.{s}", f"toe.{s}") * (foot - 1) * (V - g) * [1, .9, 1]; t = ix[f"DEF-toe.{s}"]; b.P[t] = g + (b.P[t] - g) * [foot, 1, foot]
        d = norm(a - k_); r = (V - k_) - ((V - k_) @ d)[:, None] * d; out += w(f"shin.{s}") * (shin - 1) * r
    c = b.p("spine.003"); out += w("spine.003", "spine.002") * (chest - 1) * (V - c) * [1, 0, 1]
    b.V = out; b.bvh = BVHTree.FromPolygons([Vector(p) for p in out], b.polys); b._parts = {}


def jonc(P, r, mat, sides=9, closed=False):
    """Bourrelet rond, épais, sans vrille ; rayon constant ou par point."""
    sides = min(sides, 7 if np.max(r) > .008 else 6); P = np.array(P, float); R = np.broadcast_to(np.asarray(r, float), (len(P),)); d = norm(np.gradient(P, axis=0))
    if closed:
        d[0] = d[-1] = norm(P[1] - P[-2])
    u = norm(np.cross(d[0], [.31, .17, .93])); V = []; L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    for i in range(len(P)):
        u = norm(u - d[i] * (u @ d[i])); w = np.cross(d[i], u); V += [P[i] + R[i] * (u * math.cos(a) + w * math.sin(a)) for a in np.arange(sides) * 2 * math.pi / sides]
    F = [[i * sides + j, i * sides + (j + 1) % sides, (i + 1) * sides + (j + 1) % sides, (i + 1) * sides + j] for i in range(len(P) - 1) for j in range(sides)]
    UV = [[((f[0] % sides + c) * R[0] * .7, L[f[0] // sides + e]) for c, e in ((0, 0), (1, 0), (1, 1), (0, 1))] for f in F]
    if not closed:
        n = (len(P) - 1) * sides; F += [list(range(sides))[::-1], [n + j for j in range(sides)]]; UV += [[(0, 0)] * sides] * 2
    return Part(V, F, UV, mat, angle=80)


def coque(P, mat, thick=.006, angle=50, out=None):
    """Plaque à partir d'une grille de points (n, m, 3), tournée vers `out` (point intérieur), épaissie."""
    n, m_ = P.shape[:2]; V = P.reshape(-1, 3); su = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[n // 2], axis=0), axis=1))]); sv = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[:, m_ // 2], axis=0), axis=1))])
    F = [[i * m_ + j, i * m_ + j + 1, (i + 1) * m_ + j + 1, (i + 1) * m_ + j] for i in range(n - 1) for j in range(m_ - 1)]; p = Part(V, F, [[(su[q % m_], sv[q // m_]) for q in f] for f in F], mat, angle=angle)
    c = len(F) // 2
    if out is not None and p.face_normals()[c] @ (V[F[c]].mean(0) - np.array(out)) < 0:
        p.F = [f[::-1] for f in p.F]; p.UV = [u[::-1] for u in p.UV]
    return p.solid(thick) if thick else p


def dome(o, ax, fr, R, prof, span=(0, 2 * math.pi), m_=33, lobe=None):
    """Grille d'un bol d'axe `ax`, `fr` vers l'avant : prof [(hauteur, rayon)…]. `lobe(a, t)` : facteur de rayon."""
    sd = norm(np.cross(ax, fr)); A = np.linspace(*span, m_); n = len(prof)
    return np.array([[o + ax * R * h + R * r * (lobe(a, i / (n - 1)) if lobe else 1) * (fr * math.cos(a) + sd * math.sin(a)) for a in A] for i, (h, r) in enumerate(prof)])


def epauliere(m, s, mat="steel", trim="brass", R=.168, tiers=2, rim=.0105, guard=.0, rivets=9, crest=True, mat2=None, tilt=.62):
    """Grande épaulière : un bol bombé à arête, un ou deux étages évasés dessous, bourrelets épais, gros rivets ; `guard` : plaque dressée contre les coups au cou."""
    b, k = m.b, m.k; g = 1 if s == "L" else -1; o = b.p(f"upper_arm.{s}") + np.array([.018 * g, .004, -.004]) * k; ax = norm(np.array([g * math.cos(tilt) * 1.0, math.sin(tilt) * 1.25, 0])); fr = Z; R = R * k
    W0 = {f"shoulder__{s}": .62, f"upper_arm__{s}": .38}; W1 = {f"shoulder__{s}": .30, f"upper_arm__{s}": .70}
    ridge = lambda a, t: 1 + (.055 * math.exp(-(math.sin(a) / .16) ** 2) * (1 - t) ** .4 if crest else 0)
    prof = [(-.10, 1.07), (-.03, 1.03), (.10, 1.0), (.28, .95), (.46, .85), (.62, .69), (.74, .48), (.80, .24), (.82, .02)]
    # Étages du dessous, du plus bas au plus haut, le long du bras.
    d = norm(b.p(f"forearm.{s}") - b.p(f"upper_arm.{s}")); sd = norm(np.cross(d, Z)); sd = sd if sd[1] > 0 else -sd
    for i in range(tiers, 0, -1):
        a0 = b.p(f"upper_arm.{s}") + d * (.030 + .058 * i) * k; A = np.linspace(-1.95, 1.95, 23); r0, r1 = (.112 - .004 * i) * k, (.136 - .006 * i) * k
        G = np.array([[a0 + d * (t * .078 - .012) * k + (r0 + (r1 - r0) * t ** 1.5) * (sd * math.cos(a) * 1.04 + Z * math.sin(a)) for a in A] for t in np.linspace(0, 1, 6)])
        W = W1 if i == 1 else {f"upper_arm__{s}": 1}; m.add(coque(G, mat2 or mat, .005, out=a0), **W); m.add(jonc(G[-1], rim * .78 * k, trim), **W)
        for a in (3, 11, 19):
            m.add(ball(G[3, a] + norm(G[3, a] - a0 - d * ((G[3, a] - a0) @ d)) * .002, [.0078 * k] * 3, trim, 4, 7), **W)
    P = dome(o, ax, fr, R, prof, m_=33, lobe=ridge); m.add(coque(P, mat, .006, out=o), **W0)
    m.add(jonc(P[0], rim * k, trim, 10, True), **W0); m.add(jonc(P[4] * .997 + o * .003, rim * .52 * k, trim, 8, True), **W0)
    for i in range(rivets):
        a = 2 * math.pi * (i + .5) / rivets; q = P[2, int(round(a / (2 * math.pi) * 32)) % 32]; m.add(ball(q, [.0098 * k] * 3, trim, 4, 7), **W0)
    if guard:      # garde-cou : une lame dressée sur le bord intérieur, plus haute devant
        A = np.linspace(-1.15, 1.15, 23); up = norm(U * 1.0 + np.array([g * .34, 0, 0])); c0 = o + ax * R * .42 - np.array([g * .050, 0, 0]) * k; L = []
        for t in np.linspace(0, 1, 6):
            L.append([c0 + np.array([-g * .080 * math.cos(a) + g * .012, 0, .148 * math.sin(a)]) * k + up * guard * k * t * (.55 + .45 * math.cos(a * 1.2)) + np.array([0, -.030 * k * (1 - math.cos(a)), 0]) for a in A])
        G = np.array(L); m.add(coque(G, mat, .006, out=b.p("neck")), **W0); edge = list(G[:, 0]) + list(G[-1, 1:-1]) + list(G[::-1, -1]); m.add(jonc(edge, rim * .72 * k, trim, 9), **W0)
    return o, ax, R, P, W0


def canon(m, s, mat="steel", trim="brass", limb="arm", t0=.20, t1=.90, r0=.020, r1=.044, rim=.0095, rivets=5, M_=26):
    """Canon d'avant-bras ou jambière évasée : plus large vers le coude (ou le genou), deux bourrelets épais, des rivets devant."""
    k = m.k; gr = lambda t, a: (r1 + (r0 - r1) * min(1, t * 1.25) ** .7) * k
    if limb == "arm":
        v = m.sleeve(s, t0, t1, gr, mat, src=("forearm", "hand"), M=M_, soft=(3, 2), n=9); W = {f"forearm__{s}": 1}
    else:
        keel = lambda t, a: gr(t, a) + .012 * k * math.exp(-(a if a < math.pi else a - 2 * math.pi) ** 2 / .025)
        v = m.legging(s, "shin", "foot", t0, t1, keel, mat, n=12, M=M_, soft=(2.4, 1.6)); W = {f"shin__{s}": 1}
    n = len(v.V) // M_; G = v.V.reshape(n, M_, 3).copy(); m.add(v.solid(.0045), **W)
    for row, f in ((0, 1.0), (-1, .82)):
        m.add(jonc(list(G[row]) + [G[row][0]], rim * f * k, trim, 9, True), **W)
    for i in range(rivets):
        q = G[1 if n < 11 else 2][int(round((i + .5) / rivets * M_)) % M_]; m.add(ball(q, [.0075 * k] * 3, trim, 4, 7), **W)
    return G


def genouillere(m, s, mat="steel", trim="brass", r=1.0, rim=.0085):
    """Gros genou bombé, ailettes sur les côtés, un clou doré au milieu."""
    p, k = m.b.p(f"shin.{s}") + np.array([0, .004, .030]) * m.k, m.k; W = {f"shin__{s}": .5, f"thigh__{s}": .5}; R = .098 * k * r
    P = dome(p, norm(np.array([0, .10, 1.0])), U, R, [(-.10, 1.08), (.05, 1.0), (.30, .90), (.50, .72), (.64, .46), (.70, .20), (.71, .02)], m_=29, lobe=lambda a, t: 1 + .12 * abs(math.sin(a)) ** 3 * (1 - t)); m.add(coque(P, mat, .005, out=p - Z * .1), **W)
    m.add(jonc(P[0], rim * k, trim, 9, True), **W); m.add(ball(P[-1].mean(0), np.array([.018, .018, .012]) * k, trim, 6, 12), **W)


def ceinturon(m, y, mat="leather", trim="brass", h=.085, grow=.036, boss=.066, device=None):
    """Large ceinture à bords épais, grosse boucle ronde."""
    b, k = m.b, m.k; M_ = 44; n = 5
    p = loft([(0, y + h * k * (t - .5), b.p("hips")[2] - .005) for t in np.linspace(0, 1, n)], Z, X, m.trunk[0], M=M_, grow=lambda t, a: grow * k + .005 * math.sin(t * math.pi), mat=mat, soft=(3, 1)); G = p.V.reshape(n, M_, 3).copy(); W = {"hips": .7, "spine__001": .3}; m.add(p.solid(.006), **W)
    for r_ in (0, -1):
        m.add(jonc(list(G[r_]) + [G[r_][0]], .0085 * k, trim, 8, True), **W)
    for i in range(3, M_ - 2, 4):
        m.add(ball(G[2][i], [.0098 * k] * 3, trim, 4, 7), **W)
    c = G[2][0] + np.array([0, 0, .006]); R = boss * k; P = dome(c, Z, U, R, [(0, 1.0), (.16, .98), (.28, .84), (.30, .70), (.22, .62)], m_=33); m.add(coque(P, trim, 0, out=c - Z * .1), **W)
    Q = dome(c, Z, U, R, [(.20, .66), (.30, .52), (.38, .30), (.40, .02)], m_=25); m.add(coque(Q, device or "steel", 0, out=c - Z * .1), **W)
    return G


def pique(m, o, d, L, r, W, mat="tusk", bend=(0, 0, 0), base="iron", n=9):
    """Croc ou pointe d'os courbe, plantée dans une virole."""
    d = norm(np.array(d, float)); bend = np.array(bend, float); T = np.linspace(0, 1, n); P = [np.array(o) + d * L * t + bend * L * t * t for t in T]
    m.add(jonc(P, [r * (1 - t ** 1.6) + .0012 for t in T], mat, 10), **W)
    if base:
        u = norm(np.cross(d, [.2, .3, .9])); w = np.cross(d, u); m.add(jonc([np.array(o) + d * r * .35 + r * 1.04 * (u * math.cos(a) + w * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 17)], r * .30, base, 7, True), **W)
