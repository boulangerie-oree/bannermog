"""Cheval de selle, modelé en volumes fondus comme les autres bêtes, avec squelette : assets/characters/cheval.glb.
Repère : il regarde vers +z, sabots à y = 0. Les os n'ont aucune rotation au repos : tourner autour de x plie une jambe.
Chaque volume dit quel os l'entraîne ; les poids viennent de la distance aux volumes. Les allures sont dans scripts/view/horse_view.gd."""
import json, os, struct, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_animals import V, cap, ell, mesh, noise, rot
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets/characters/")

BONES = {"racine": (None, (0, 1.12, -.05)), "croupe": ("racine", (0, 1.24, -.32)), "garrot": ("racine", (0, 1.22, .18)),
         "cou1": ("garrot", (0, 1.30, .50)), "cou2": ("cou1", (0, 1.60, .74)), "tete": ("cou2", (0, 1.87, .90)),
         "queue1": ("croupe", (0, 1.40, -.80)), "queue2": ("queue1", (0, 1.16, -.95)), "queue3": ("queue2", (0, .84, -1.00))}
for s, q in (("G", 1), ("D", -1)):
    BONES |= {"bras" + s: ("garrot", (q * .165, 1.02, .36)), "genou" + s: ("bras" + s, (q * .135, .53, .40)), "boulet" + s: ("genou" + s, (q * .130, .185, .385)),
              "cuisse" + s: ("croupe", (q * .150, 1.16, -.50)), "grasset" + s: ("cuisse" + s, (q * .165, .88, -.40)), "jarret" + s: ("grasset" + s, (q * .140, .56, -.68)), "paturon" + s: ("jarret" + s, (q * .135, .190, -.655))}
NAMES = list(BONES)


def hoof(x, top, sole):
    """Sabot : tronc de cône évasé, pince en pente, sole à plat."""
    def f(p):
        t = np.clip(p[..., 1] / .088, 0, 1)
        z = sole + (top - sole) * t
        d = np.sqrt((p[..., 0] - x) ** 2 + ((p[..., 2] - z) / 1.12) ** 2) - (.060 - .015 * t)
        return np.maximum(np.maximum(d, -p[..., 1]), p[..., 1] - .092) * .9
    return f


def body():
    """[(fonction, couleur, fondu, os)]"""
    bay, dark, black = (.315, .205, .145), (.175, .120, .092), (.060, .048, .042)
    P = []
    def a(f, c, k, b): P.append((f, c, k, b))
    # Tronc : côtes, dos, ventre remonté vers l'arrière, garrot, croupe.
    a(ell((0, 1.14, .10), (.265, .285, .46)), bay, .01, "racine")
    a(ell((0, 1.17, -.28), (.245, .250, .36)), bay, .12, "racine")
    a(ell((0, 1.20, .34), (.225, .285, .26)), bay, .12, "garrot")
    a(ell((0, 1.40, .24), (.070, .105, .26), rot(.12)), bay, .12, "garrot")
    a(ell((0, 1.06, .52), (.185, .185, .145)), bay, .10, "garrot")
    a(ell((0, 1.27, -.52), (.205, .215, .29), rot(-.10)), bay, .12, "croupe")
    a(ell((0, 1.28, -.70), (.140, .160, .135)), bay, .10, "croupe")
    for q, s in ((1, "G"), (-1, "D")):
        # Épaule et bras, avant-bras musclé, genou, canon, boulet, paturon, sabot.
        a(ell((q * .150, 1.17, .40), (.095, .235, .135), rot(.42)), bay, .05, "garrot")
        a(ell((q * .165, .98, .43), (.085, .130, .125), rot(.3)), bay, .06, "bras" + s)
        a(cap((q * .160, .96, .38), (q * .138, .58, .400), .088, .047), bay, .06, "bras" + s)
        a(ell((q * .160, .84, .415), (.060, .130, .068)), bay, .04, "bras" + s)
        a(ell((q * .135, .530, .405), (.045, .062, .050)), dark, .03, "genou" + s)
        a(cap((q * .134, .49, .395), (q * .130, .22, .385), .032, .028), black, .03, "genou" + s)
        a(cap((q * .134, .47, .365), (q * .130, .22, .352), .016, .016), black, .02, "genou" + s)
        a(ell((q * .130, .185, .380), (.038, .042, .046)), black, .025, "boulet" + s)
        a(cap((q * .130, .175, .388), (q * .130, .085, .440), .030, .034), black, .025, "boulet" + s)
        a(hoof(q * .130, .438, .464), (.11, .095, .080), .008, "boulet" + s)
        # Cuisse ronde, grasset, jambe, jarret anguleux, canon, boulet, sabot.
        a(ell((q * .135, 1.10, -.56), (.118, .255, .205), rot(-.18)), bay, .07, "cuisse" + s)
        a(ell((q * .150, .90, -.45), (.085, .130, .120), rot(.5)), bay, .06, "cuisse" + s)
        a(ell((q * .120, .98, -.72), (.075, .190, .075), rot(-.15)), bay, .06, "cuisse" + s)
        a(cap((q * .152, .87, -.46), (q * .140, .60, -.655), .088, .046), bay, .06, "grasset" + s)
        a(cap((q * .135, .80, -.66), (q * .138, .60, -.725), .030, .018), bay, .04, "grasset" + s)
        a(ell((q * .139, .555, -.690), (.043, .066, .058), rot(-.2)), dark, .03, "jarret" + s)
        a(cap((q * .139, .610, -.735), (q * .138, .47, -.715), .021, .022), dark, .025, "jarret" + s)
        a(cap((q * .138, .52, -.685), (q * .135, .22, -.655), .036, .030), black, .03, "jarret" + s)
        a(cap((q * .137, .50, -.715), (q * .135, .22, -.690), .016, .016), black, .02, "jarret" + s)
        a(ell((q * .135, .190, -.660), (.040, .044, .048)), black, .025, "paturon" + s)
        a(cap((q * .135, .180, -.652), (q * .135, .085, -.605), .032, .036), black, .025, "paturon" + s)
        a(hoof(q * .135, -.606, -.582), (.11, .095, .080), .008, "paturon" + s)
    # Encolure : haute et plate, gorge marquée.
    a(cap((0, 1.26, .46), (0, 1.58, .70), .175, .125), bay, .12, "cou1")
    a(cap((0, 1.42, .40), (0, 1.74, .68), .085, .070), bay, .08, "cou1")
    a(cap((0, 1.56, .70), (0, 1.84, .88), .122, .086), bay, .08, "cou2")
    a(cap((0, 1.72, .68), (0, 1.94, .84), .066, .052), bay, .06, "cou2")
    # Tête : front, chanfrein long et droit, ganaches, naseaux, lèvres.
    R = rot(.98)     # axe de la tête : vers l'avant et le bas
    o, d, u = V(0, 1.90, .94), R @ V(0, 0, 1), R @ V(0, 1, 0)
    at = lambda f, h=0, x=0: o + d * f + u * h + V(x, 0, 0)
    a(ell(at(.02, .0), (.082, .100, .110), R), bay, .05, "tete")
    a(ell(at(.16, .012), (.072, .070, .160), R), bay, .05, "tete")
    a(cap(at(.12, .035), at(.46, .012), .044, .040), bay, .04, "tete")
    a(cap(at(.16, -.050), at(.44, -.045), .050, .030), bay, .05, "tete")
    a(ell(at(.50, -.012), (.050, .056, .062), R), dark, .035, "tete")
    a(ell(at(.535, -.055), (.036, .024, .036), R), black, .02, "tete")
    for q in (-1, 1):
        a(ell(at(.10, -.055, q * .042), (.030, .082, .085), R), bay, .03, "tete")
        a(ell(at(.125, .050, q * .066), (.020, .018, .036), R), bay, .018, "tete")       # arcade
        a(cap(at(.17, -.005, q * .064), at(.33, -.010, q * .046), .012, .008), bay, .02, "tete")
        a(ell(at(.520, .012, q * .036), (.019, .020, .030), R), black, .014, "tete")
        e = at(-.055, .070, q * .050)
        a(ell(e + V(q * .006, .055, .0), (.022, .070, .018), rot(.05, q * .5, -q * .16)), dark, .018, "tete")
    return P, at, R


def skin_weights(D, bones, soft=.030):
    W = np.exp(-(D - D.min(1, keepdims=True)) / soft)
    out = np.zeros((len(D), len(NAMES)))
    for j, b in enumerate(bones):
        out[:, NAMES.index(b)] = np.maximum(out[:, NAMES.index(b)], W[:, j])
    top = np.argsort(-out, 1)[:, :4]
    w = np.take_along_axis(out, top, 1)
    return top, w / w.sum(1, keepdims=True)


def solid(mat, parts, step, lo, hi, disp=None, paint=None, soft=.030):
    X, N, I, C, D = mesh([p[:3] for p in parts], step, lo, hi, disp, paint, raw=True)
    J, W = skin_weights(D, [p[3] for p in parts], soft)
    return mat, X, N, I, C, J, W


def coat(X, N, C, who):
    # Robe baie : ventre et fesses plus clairs, reflets, pommelures légères ; sel aux paturons.
    f = 1 + .10 * noise(X, 9, .7) + .07 * noise(X * np.array([1, .5, 1]), 130, .2)
    low = np.clip((1.02 - X[:, 1]) * 3, 0, 1) * np.clip((X[:, 1] - .80) * 6, 0, 1)
    C = C * f[:, None] * (1 + .22 * low)[:, None]
    dark = np.clip((.72 - X[:, 1]) * 3.2, 0, .85)[:, None]
    C = C * (1 - dark) + np.array((.055, .045, .040)) * dark
    sock = ((X[:, 0] > 0) & (X[:, 2] < 0) & (X[:, 1] < .215 + .015 * noise(X, 60)) & (X[:, 1] > .085))[:, None]
    return np.where(sock, np.array((.66, .62, .56)), C)


class Hair:
    """Crins en rubans : chaque ruban porte une poignée de crins, découpés par la matière (UV : travers, longueur)."""

    def __init__(self):
        self.X, self.N, self.I, self.C, self.U, self.W = [], [], [], [], [], []

    def lock(self, path, wide, across, normal, weigh, seed):
        """`path` : points de la racine à la pointe ; `across` : sens de la largeur ; `normal(p)` : normale adoucie."""
        path = np.array(path, float)
        n, base = len(path), len(self.X)
        for i, p in enumerate(path):
            t = i / (n - 1)
            way = path[min(i + 1, n - 1)] - path[max(i - 1, 0)]
            flat = across - way * (across @ way) / max(way @ way, 1e-9)
            flat = flat / np.linalg.norm(flat) * wide * (.62 + .9 * t - .85 * t ** 3) * .5
            for q in (-1, 1):
                self.X.append(p + flat * q)
                m = normal(p + flat * q)
                self.N.append(m / np.linalg.norm(m))
                self.C.append((.5 + .5 * min(1, t * 3), 0, 0))
                self.U.append((seed * .137 % 1 + (q * .5 + .5) * wide * 1.9, t))
                w = np.zeros(len(NAMES))
                for bone, k in weigh(p, t).items(): w[NAMES.index(bone)] += k
                self.W.append(w / w.sum())
            if i:
                a = base + 2 * i
                self.I += [(a - 2, a - 1, a), (a - 1, a + 1, a)]

    def surface(self):
        W = np.array(self.W)
        top = np.argsort(-W, 1)[:, :4]
        return ("crin", np.array(self.X), np.array(self.N), np.array(self.I), np.array(self.C), top, np.take_along_axis(W, top, 1), np.array(self.U))


def mane(H, at, R):
    crest = np.array([(0, 1.455, .30), (0, 1.60, .48), (0, 1.755, .625), (0, 1.885, .75), (0, 1.975, .855)])
    bones = ["garrot", "cou1", "cou1", "cou2", "cou2"]
    rng = np.random.default_rng(4)
    for layer in range(3):
        for i in range(34):
            t = min((i + rng.random()) / 34 * 4, 3.999)
            k = int(t)
            p = crest[k] * (1 - t + k) + crest[k + 1] * (t - k)
            long = (.30 - .018 * t) * rng.uniform(.75, 1.12) + .02 * layer
            out = .135 - .017 * t + .010 * layer
            back = rng.normal(-.03, .025)
            # Il sort de la crête, passe par-dessus, puis pend le long de l'encolure.
            path = [p + V(-.014, .002, 0), p + V(.012, .030 + .004 * layer, 0), p + V(out * .55, .010, back * .2), p + V(out * .92, -.07, back * .5),
                    p + V(out * 1.04, -.07 - (long - .07) * .55, back * .9), p + V(out * .98, -long, back * 1.4)]
            def weigh(q, _t, t=t, k=k):
                return {bones[k]: 1 - t + k, **({bones[k + 1]: t - k} if bones[k + 1] != bones[k] else {bones[k]: 1.0})}
            H.lock(path, .060, V(0, .62, .78), lambda q, p=p: V(.75, .0, 0) + (q - p - V(0, -.12, 0)) * 2.2, weigh, i * 3 + layer)
    for i in range(9):       # toupet
        x = (i - 4) * .010
        path = [at(-.06, .088, x * .5), at(-.01, .112, x), at(.06, .098, x * 1.3), at(.14 + .03 * (i % 3), .088, x * 1.5)]
        H.lock(path, .034, V(1, 0, 0), lambda q: R @ V(q[0] * 6, 1, 0), lambda q, t: {"tete": 1}, 200 + i)


def tail(H):
    rng = np.random.default_rng(7)
    def weigh(p, t):
        y = p[1]
        a = np.clip((y - 1.02) / .22, 0, 1)
        b = np.clip((y - .68) / .22, 0, 1)
        return {"queue1": a, "queue2": (1 - a) * b, "queue3": (1 - a) * (1 - b)}
    for i in range(150):
        u = rng.random() ** .8                     # où il naît le long du tronçon
        root = V(0, 1.455, -.755) * (1 - u) + V(0, 1.16, -.945) * u
        ang = rng.uniform(-np.pi, np.pi)
        side, rear = np.sin(ang), np.cos(ang)
        r = rng.uniform(.35, 1) ** .6
        low = .36 + .26 * rng.random() ** 1.5
        x = side * r
        z = rear * r
        path = [root + V(x * .012, .004, -.010 - z * .006)]
        fall = [(1.34, -.866, .040), (1.20, -.955, .060), (1.00, -1.010, .080), (.80, -1.025, .088), (.60, -1.020, .074), (low, -1.000, .046)]
        wave = rng.normal(0, .010)
        for h, (y, zc, w) in enumerate(fall):
            y = min(y, root[1] - .03 * (h + 1))
            if y < low: y = low + .004 * (6 - h)
            path.append(V(x * w + wave * np.sin(h * 1.3), y, zc - z * w * .8))
        H.lock(path, .050, V(rear, 0, side) if abs(side) > .25 else V(1, 0, 0), lambda q: V(q[0] * 1.5, .012, (q[2] + .93) * 1.0 - .035), weigh, 300 + i)


def eyes(at, R):
    P = []
    for q in (-1, 1):
        P.append((ell(at(.128, .030, q * .074), (.014, .017, .020), R), (.018, .012, .008), .002, "tete"))
    return P


def tack(at, R):
    """Bride, rênes, selle à troussequin, sangle, étriers : cuir. Tapis de selle : tissu aux couleurs de l'armée."""
    B, L, C = body()[0], (.5, .5, .5), (.5, .5, .5)
    hide = [p[:3] for p in B]
    memo = {}
    def skin(p):
        if memo.get('p') is p: return memo['d']
        d = None
        for f, _, k in hide:
            e = f(p)
            if d is None: d = e; continue
            h = np.clip(.5 + .5 * (d - e) / k, 0, 1); d = d * (1 - h) + e * h - k * h * (1 - h)
        memo.update(p=p, d=d)
        return d
    def wrap(inside, thick):
        """Pièce posée sur le corps : là où inside(p) < 0, épaisse de thick."""
        return lambda p: np.maximum(np.maximum(skin(p) - thick, -skin(p) - .004), inside(p))
    def band(point, normal, half, where=None):
        n = np.array(normal, float); n /= np.linalg.norm(n)
        g = lambda p: np.abs((p - np.array(point)) @ n) - half
        return wrap(g if where is None else lambda p: np.maximum(g(p), where(p)), .016)
    head = lambda p: np.maximum(1.50 - p[..., 1], .86 - p[..., 2])
    chest = lambda p: np.maximum(p[..., 2] - .62, .95 - p[..., 1])
    d, u = R @ V(0, 0, 1), R @ V(0, 1, 0)
    leather = [(band(at(.40), d, .011, head), L, .002, "tete"), (band(at(.015), d + u * .35, .011, head), L, .002, "tete"), (band(at(.055), d - u * .9, .010, head), L, .002, "tete"),
               (lambda p: np.maximum(wrap(lambda x: np.abs((x - at(.2)) @ u - .002) - .009, .016)(p), np.maximum(head(p), np.abs((p - at(.20)) @ d) - .22)), L, .002, "tete"),
               (band((0, 1.0, .20), (0, 0, 1), .038, lambda p: p[..., 1] - 1.34), L, .002, "racine")]
    # Selle : arçon creusé, pommeau et troussequin, quartiers.
    seat = lambda p: np.maximum(np.maximum(np.abs(p[..., 2] - .03) - .25, 1.335 + .0 * p[..., 0] - p[..., 1]), skin(p) - (.044 + .9 * np.maximum(0, np.abs(p[..., 2] - .03) - .09) ** 1.35 - 1.6 * np.maximum(0, np.abs(p[..., 2] - .03) - .20) - .10 * np.abs(p[..., 0]) * (np.abs(p[..., 2] - .03) > .09)))
    flap = wrap(lambda p: np.maximum(np.sqrt(((p[..., 2] - .07) / .20) ** 2 + ((p[..., 1] - 1.19) / .27) ** 2) * .2 - .2, p[..., 1] - 1.42), .040)
    leather += [(lambda p: np.maximum(seat(p), -skin(p)), L, .004, "racine"), (flap, L, .012, "racine")]
    reins = []
    for q in (-1, 1):
        x = q * .305
        leather += [(cap((q * .285, 1.20, .08), (x, .80, .10), .011, .009), L, .002, "racine")]
        # Rênes : du mors au pommeau.
        a, b = at(.455, -.045, q * .052), V(q * .060, 1.50, .22)
        mid = [a * (1 - t) + b * t + V(q * .125 * np.sin(np.pi * t), -.10 * np.sin(np.pi * t), 0) for t in np.linspace(0, 1, 7)]
        for i in range(6):
            reins.append((cap(mid[i], mid[i + 1], .0085, .0085), L, .003, "tete" if i < 1 else "cou2" if i < 3 else "cou1" if i < 5 else "garrot"))
    iron = []
    for q in (-1, 1):
        x = q * .305
        pts = [V(x, .80, .10), V(x - .055, .74, .10), V(x - .058, .67, .10), V(x + .058, .67, .10), V(x + .055, .74, .10), V(x, .80, .10)]
        iron += [(cap(pts[i], pts[i + 1], .008, .008), C, .002, "racine") for i in range(5)]
        iron.append((ell(at(.455, -.040, q * .056), (.006, .026, .026), R), C, .001, "tete"))
    cloth = [(wrap(lambda p: np.maximum(np.maximum(np.abs(p[..., 2] + .01) - .37, .93 + .10 * np.abs(p[..., 2] + .01) - p[..., 1]), -1 + 0 * p[..., 0]), .016), C, .002, "racine")]
    box = ((-.42, .62, -.45), (.42, 1.72, .50))
    return [solid("leather_dark", leather, .0125, (-.42, .62, -.30), (.42, 2.06, 1.46), soft=.05), solid("leather_dark", reins, .0068, (-.21, 1.30, .18), (.21, 1.72, 1.34), soft=.02), solid("iron", iron, .0075, (-.40, .64, .06), (.40, .83, .14), soft=.01),
            solid("cloth", cloth, .0145, box[0], box[1], soft=.05)]


def lighten(s, goal):
    """Réduit le nombre de triangles (Blender), puis reprend normale, couleur et poids du point d'origine le plus proche."""
    import bpy
    from mathutils.kdtree import KDTree
    if len(s[3]) <= goal: return s
    mat, X, N, I, C, J, W = s
    me = bpy.data.meshes.new("m"); me.from_pydata(X.tolist(), [], I.tolist())
    o = bpy.data.objects.new("m", me); bpy.context.scene.collection.objects.link(o)
    d = o.modifiers.new("d", "DECIMATE"); d.ratio = goal / len(I)
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles()
    X2 = np.array([v.co[:] for v in e.vertices]); I2 = np.array([t.vertices[:] for t in e.loop_triangles])
    tree = KDTree(len(X))
    for i, x in enumerate(X): tree.insert(x, i)
    tree.balance()
    k = np.array([tree.find(x)[1] for x in X2])
    bpy.data.objects.remove(o)
    return mat, X2, N[k], I2, C[k], J[k], W[k]


GOAL = [20000, 400, 9000, 9000, 2400, 2400, 2500]


def write(path, surfaces):
    blob, views, acc = bytearray(), [], []
    def put(x, kind, ctype, target=None, bounds=False):
        x = np.ascontiguousarray(x)
        while len(blob) % 4: blob.append(0)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": x.nbytes, **({"target": target} if target else {})})
        blob.extend(x.tobytes())
        acc.append({"bufferView": len(views) - 1, "componentType": ctype, "count": len(x), "type": kind, **({"min": x.reshape(len(x), -1).min(0).tolist(), "max": x.reshape(len(x), -1).max(0).tolist()} if bounds else {})})
        return len(acc) - 1
    prims, mats = [], []
    for mat, X, N, I, C, J, W, *given in surfaces:
        used, inv = np.unique(I, return_inverse=True)
        I = inv.reshape(-1, 3); X, N, C, J, W = X[used], N[used], C[used], J[used], W[used]
        side = np.abs(N[:, 0:1]) > .5
        uv = np.where(side, X[:, [2, 1]], X[:, [0, 2]])
        if given: uv = given[0][used]
        fur = mat in ("bete", "crin")
        c = np.clip(C ** 2.2 / 2, 0, 1) if fur else np.ones_like(C)
        # Alpha : part de robe (le reste, crins et extrémités, garde sa couleur quelle que soit la robe).
        bay = np.clip((C[:, 0:1] - .085) / .11, 0, 1) * (C[:, 2:3] < C[:, 0:1] * .8) if mat == "bete" else np.ones((len(C), 1))
        prims.append({"attributes": {"POSITION": put(X.astype(np.float32), "VEC3", 5126, 34962, True), "NORMAL": put(N.astype(np.float32), "VEC3", 5126, 34962), "TEXCOORD_0": put(uv.astype(np.float32), "VEC2", 5126, 34962),
            "COLOR_0": put(np.concatenate([c, bay], 1).astype(np.float32), "VEC4", 5126, 34962), "TEXCOORD_1": put(np.stack([X[:, 1] / 2.5, np.full(len(X), .5)], 1).astype(np.float32), "VEC2", 5126, 34962),
            "JOINTS_0": put(J.astype(np.uint16), "VEC4", 5123, 34962), "WEIGHTS_0": put(W.astype(np.float32), "VEC4", 5126, 34962)},
            "indices": put(I.reshape(-1).astype(np.uint32), "SCALAR", 5125, 34963), "material": len(mats)})
        mats.append({"name": mat, "pbrMetallicRoughness": {"baseColorFactor": [.7, .7, .7, 1]}})
    nodes, ibm = [], np.zeros((len(NAMES), 4, 4), np.float32)
    for i, n in enumerate(NAMES):
        up, p = BONES[n]
        t = np.array(p, float) - (np.array(BONES[up][1]) if up else 0)
        nodes.append({"name": n, "translation": t.tolist()})
        kids = [k for k, m in enumerate(NAMES) if BONES[m][0] == n]
        if kids: nodes[-1]["children"] = kids
        ibm[i] = np.eye(4); ibm[i][3, :3] = -np.array(p)
    skin = {"joints": list(range(len(NAMES))), "inverseBindMatrices": put(ibm, "MAT4", 5126)}
    nodes += [{"name": "Corps", "mesh": 0, "skin": 0}]
    doc = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0, len(NAMES)]}], "nodes": nodes, "meshes": [{"name": "Corps", "primitives": prims}], "skins": [skin], "materials": mats, "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    while len(blob) % 4: blob.append(0)
    doc["buffers"][0]["byteLength"] = len(blob)
    j = json.dumps(doc).encode(); j += b" " * (-len(j) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(blob)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))
    print("écrit", path, sum(len(s[3]) for s in surfaces), "triangles")


def crins(at, R):
    H = Hair()
    mane(H, at, R)
    tail(H)
    # Le tronçon de la queue, sous les crins.
    return H.surface()


if __name__ == "__main__":
    B, at, R = body()
    fine = lambda p: .0016 * noise(p, 60, .9)
    surfaces = [solid("bete", B, .0185, (-.34, -.06, -1.0), (.34, 2.12, 1.50), fine, coat), solid("bete", eyes(at, R), .007, (-.10, 1.70, .90), (.10, 1.98, 1.14)),
                crins(at, R)]
    # Yeux et corps : même matière, une surface chacun.
    write(OUT + "cheval.glb", [lighten(s, g) for s, g in zip(surfaces + tack(at, R), GOAL)])
