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
        a(cap((q * .130, .070, .445), (q * .130, .012, .462), .045, .062), (.11, .095, .080), .008, "boulet" + s)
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
        a(cap((q * .135, .070, -.600), (q * .135, .012, -.585), .045, .061), (.11, .095, .080), .008, "paturon" + s)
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


def mane(at, R):
    hair = (.050, .040, .036)
    P = []
    crest = [V(0, 1.47, .33), V(0, 1.62, .50), V(0, 1.77, .635), V(0, 1.90, .76), V(0, 1.985, .86)]
    rng = np.random.default_rng(4)
    for i in range(30):
        t = i / 29 * 3.999
        k = int(t)
        p = crest[k] * (1 - t + k) + crest[k + 1] * (t - k)
        L = .20 + .09 * rng.random() - .05 * (t > 3.4)
        out = .150 - .016 * t
        q = p + V(out * .72, -.050, .01)
        r = q + V(.030 - .008 * t, -L, -.03 + .06 * rng.random())
        b = "garrot" if t < .5 else "cou1" if t < 2.1 else "cou2"
        P.append((cap(p + V(-.012, .016, 0), q, .026, .027), hair, .012, b))
        P.append((cap(q, r, .027, .005), hair, .010, b))
    for i in range(5):       # toupet
        x = (i - 2) * .013
        P.append((cap(at(-.05, .085, x), at(.075 + .02 * (i % 2), .072, x * 1.5), .014, .004), hair, .008, "tete"))
    return P


def tail():
    hair = (.055, .043, .038)
    P = [(cap((0, 1.42, -.78), (0, 1.30, -.90), .040, .034), hair, .02, "queue1")]
    rng = np.random.default_rng(7)
    for i in range(16):
        x, z = rng.normal(0, .022), rng.normal(0, .018)
        a, b = V(x * .5, 1.36, -.86 + z * .5), V(x * 1.3, 1.12, -.965 + z)
        c, e = V(x * 2.0, .82, -1.00 + z * 1.6), V(x * 1.7, .50 + .10 * rng.random(), -.985 + z * 1.5)
        P += [(cap(a, b, .020, .024), hair, .012, "queue1"), (cap(b, c, .024, .021), hair, .012, "queue2"), (cap(c, e, .021, .004), hair, .012, "queue3")]
    return P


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
    seat = lambda p: np.maximum(np.maximum(np.abs(p[..., 2] - .03) - .25, 1.335 + .0 * p[..., 0] - p[..., 1]), skin(p) - (.030 + .9 * np.maximum(0, np.abs(p[..., 2] - .03) - .09) ** 1.35 - 1.6 * np.maximum(0, np.abs(p[..., 2] - .03) - .20) - .25 * np.abs(p[..., 0]) * (np.abs(p[..., 2] - .03) > .09)))
    flap = wrap(lambda p: np.maximum(np.sqrt(((p[..., 2] - .07) / .20) ** 2 + ((p[..., 1] - 1.19) / .27) ** 2) * .2 - .2, p[..., 1] - 1.42), .036)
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
    cloth = [(wrap(lambda p: np.maximum(np.maximum(np.abs(p[..., 2] + .01) - .37, .93 + .10 * np.abs(p[..., 2] + .01) - p[..., 1]), -1 + 0 * p[..., 0]), .022), C, .002, "racine")]
    box = ((-.42, .62, -.45), (.42, 1.72, .50))
    return [solid("leather_dark", leather, .0125, (-.42, .62, -.30), (.42, 2.06, 1.46), soft=.05), solid("leather_dark", reins, .0068, (-.21, 1.30, .18), (.21, 1.72, 1.34), soft=.02), solid("iron", iron, .0075, (-.40, .64, .06), (.40, .83, .14), soft=.01),
            solid("cloth", cloth, .0145, box[0], box[1], soft=.05)]


def lighten(s, goal):
    """Réduit le nombre de triangles (Blender), puis reprend normale, couleur et poids du point d'origine le plus proche."""
    import bpy
    from mathutils.kdtree import KDTree
    mat, X, N, I, C, J, W = s
    if len(I) <= goal: return s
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
    for mat, X, N, I, C, J, W in surfaces:
        used, inv = np.unique(I, return_inverse=True)
        I = inv.reshape(-1, 3); X, N, C, J, W = X[used], N[used], C[used], J[used], W[used]
        side = np.abs(N[:, 0:1]) > .5
        uv = np.where(side, X[:, [2, 1]], X[:, [0, 2]])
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


if __name__ == "__main__":
    B, at, R = body()
    fine = lambda p: .0016 * noise(p, 60, .9)
    surfaces = [solid("bete", B, .0185, (-.34, -.06, -1.0), (.34, 2.12, 1.50), fine, coat), solid("bete", eyes(at, R), .007, (-.10, 1.70, .90), (.10, 1.98, 1.14)),
                solid("crin", mane(at, R) + tail(), .0125, (-.14, .42, -1.10), (.20, 2.10, 1.16))]
    # Yeux et corps : même matière, une surface chacun.
    write(OUT + "cheval.glb", [lighten(s, g) for s, g in zip(surfaces + tack(at, R), GOAL)])
