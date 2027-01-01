"""Vrais arbres Poly Haven (CC0, un à cinq millions de triangles) ramenés à quelques milliers :
tronc et grosses branches simplifiés, feuillage remplacé par des rameaux photographiés sur le modèle d'origine.
Usage : ~/bl/bin/python tools/build_trees.py [nom…]. Sources dans ~/tex (voir fetch_assets.py)."""
import glob, json, os, struct, sys
import numpy as np
from PIL import Image
import bpy
from scipy.sparse import coo_matrix
from scipy.spatial import cKDTree
from scipy.sparse.csgraph import connected_components

SRC = os.path.expanduser("~/tex/polyhaven-models-")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "")
# nom : dossier, préfixe du nœud, fin du nom des feuilles, échelle, rayon d'un rameau (m, source), nombre de rameaux, triangles de bois
TREES = {
    "chene_a": ("nature-2/island_tree_01", "", "leaves", 2.3, .36, 760, 7000),
    "chene_b": ("nature-3/jacaranda_tree", "", "leaves", .62, 1.25, 900, 8000),
    "sapin_a": ("nature-2/fir_tree_01", "fir_tree_01_a", "twig", .9, .62, 850, 4500),
    "sapin_b": ("nature-2/fir_tree_01", "fir_tree_01_b", "twig", .95, .56, 620, 4000),
}
CELL = 512
TYPES = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}


class Gltf:
    def __init__(self, folder):
        f = glob.glob(SRC + folder + "/1k/*.gltf")[0]
        self.dir, self.g = os.path.dirname(f) + "/", json.load(open(f))
        self.bins = [np.fromfile(self.dir + b["uri"], np.uint8) for b in self.g["buffers"]]

    def acc(self, i):
        a = self.g["accessors"][i]
        v = self.g["bufferViews"][a["bufferView"]]
        t, n = TYPES[a["componentType"]], {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        o, size = v.get("byteOffset", 0) + a.get("byteOffset", 0), n * t().itemsize
        st = v.get("byteStride", size)
        raw = self.bins[v["buffer"]][o:o + st * (a["count"] - 1) + size]
        rows = np.lib.stride_tricks.as_strided(raw, (a["count"], size), (st, 1))
        return np.ascontiguousarray(rows).view(t).reshape(-1, n)

    def parts(self, prefix):
        for n in self.g["nodes"]:
            if "mesh" in n and n["name"].startswith(prefix):
                for p in self.g["meshes"][n["mesh"]]["primitives"]:
                    m = self.g["materials"][p["material"]]
                    tex = self.g["textures"][m["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]
                    at = p["attributes"]
                    yield (m["name"], self.acc(at["POSITION"]).astype(float), self.acc(at["TEXCOORD_0"]).astype(float),
                           self.acc(p["indices"]).reshape(-1, 3).astype(np.int64), self.dir + self.g["images"][tex]["uri"])


def unit(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)


def splat(tris, uv, img, tone, center, basis, r, px, rng, acc):
    """Dessine des triangles vus de face dans acc = (couleur, normale, profondeur)."""
    q = (tris - center) @ basis.T
    a, b, c = q[:, 0], q[:, 1], q[:, 2]
    area = .5 * np.linalg.norm(np.cross(b - a, c - a), axis=1)
    n = np.clip(np.ceil(area / (2 * r / px) ** 2 * 5), 1, 4000).astype(int)
    k = np.repeat(np.arange(len(q)), n)
    s, t = rng.random(len(k)), rng.random(len(k))
    f = s + t > 1
    s[f], t[f] = 1 - s[f], 1 - t[f]
    p = a[k] + (b - a)[k] * s[:, None] + (c - a)[k] * t[:, None]
    w = uv[k, 0] + (uv[:, 1] - uv[:, 0])[k] * s[:, None] + (uv[:, 2] - uv[:, 0])[k] * t[:, None]
    x, y = ((p[:, 0] / r * .5 + .5) * px).astype(int), ((.5 - p[:, 1] / r * .5) * px).astype(int)
    ok = (x >= 0) & (x < px) & (y >= 0) & (y < px)
    h, wd = img.shape[:2]
    nrm = unit(np.cross(b - a, c - a))[k]
    nrm = np.where(nrm[:, 2:] < 0, -nrm, nrm)
    i = np.where(ok)[0]
    i = i[np.argsort(p[i, 2], kind="stable")]
    # Le fond noir des photos de feuilles est leur transparence.
    i = i[img[((w[i, 1] % 1) * (h - 1)).astype(int), ((w[i, 0] % 1) * (wd - 1)).astype(int)].sum(1) > .17]
    color, normal, depth = acc
    i = i[p[i, 2] >= depth[y[i], x[i]]]
    color[y[i], x[i]] = img[((w[i, 1] % 1) * (h - 1)).astype(int), ((w[i, 0] % 1) * (wd - 1)).astype(int)] * tone
    normal[y[i], x[i]], depth[y[i], x[i]] = nrm[i], p[i, 2]


def decimate(v, uv, f, goal, name):
    """Maillage simplifié par Blender : position, normale et UV par coin."""
    m = bpy.data.meshes.new(name)
    m.from_pydata(v.tolist(), [], f.tolist())
    m.uv_layers.new().data.foreach_set("uv", uv[f.ravel()].ravel())
    o = bpy.data.objects.new(name, m)
    bpy.context.collection.objects.link(o)
    o.modifiers.new("w", "WELD").merge_threshold = 1e-4
    o.modifiers.new("d", "DECIMATE").ratio = min(1.0, goal / len(f))
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    e.calc_loop_triangles()
    e.polygons.foreach_set("use_smooth", [True] * len(e.polygons))
    tri = np.array([t.loops[:] for t in e.loop_triangles])
    P = np.array([x.co[:] for x in e.vertices])
    N = np.array([x.normal[:] for x in e.vertices])
    li = np.array([x.vertex_index for x in e.loops])
    U = np.array([x.uv[:] for x in e.uv_layers[0].data])
    bpy.data.objects.remove(o)
    return P[li[tri]].reshape(-1, 3), N[li[tri]].reshape(-1, 3), U[tri].reshape(-1, 2)


def islands(v, f):
    """Numéro de morceau de chaque sommet (sommets confondus réunis)."""
    _, same = np.unique(np.round(v, 4), axis=0, return_inverse=True)
    g = same.ravel()[f]
    e = np.concatenate([g[:, [0, 1]], g[:, [1, 2]]])
    n = g.max() + 1
    return connected_components(coo_matrix((np.ones(len(e), bool), (e[:, 0], e[:, 1])), (n, n)), directed=False)[1][same.ravel()]


def build(name):
    folder, prefix, leafy, scale, r, count, budget = TREES[name]
    rng = np.random.default_rng(4)
    leaves, wood = [], []
    for mat, v, uv, f, img in Gltf(folder).parts(prefix):
        pic = np.asarray(Image.open(img).convert("RGB")).astype(np.float32) / 255
        v, uv, f = v.astype(np.float32), uv.astype(np.float32), f.astype(np.int32)
        (leaves if mat.endswith(leafy) else wood).append((mat, v, uv, f, pic, img))
    LT = np.concatenate([v[f] for _, v, _, f, _, _ in leaves])
    LU = np.concatenate([uv[f] for _, _, uv, f, _, _ in leaves])
    mid = LT.mean(1)
    del leaves[1:]
    leaves[0] = (None, None, None, None, leaves[0][4], None)
    base = min(v[:, 1].min() for _, v, *_ in wood)
    print(name, len(LT), "triangles de feuilles ; hauteur", round((mid[:, 1].max() - base) * scale, 1), "m", flush=True)

    # Emplacement des rameaux : points du feuillage bien répartis.
    pool = mid[rng.choice(len(mid), min(20000, len(mid)), replace=False)]
    seeds = [pool[0]]
    d = np.linalg.norm(pool - seeds[0], axis=1)
    while len(seeds) < count:
        seeds.append(pool[d.argmax()])
        d = np.minimum(d, np.linalg.norm(pool - seeds[-1], axis=1))
    seeds = np.array(seeds)
    for _ in range(3):
        near = cKDTree(seeds).query(pool)[1]
        seeds = np.array([pool[near == k].mean(0) if (near == k).any() else seeds[k] for k in range(count)])
    conifer = name.startswith("sapin")
    heart = mid.mean(0)
    axis = np.array([heart[0], 0, heart[2]])

    def outward(p):
        if conifer:
            return unit(unit((p - axis) * [1, 0, 1]) + [0, -.18, 0])
        return unit((p - heart) * [1, .8, 1] + np.array([0, .5 * r, 0]))

    # Quatre rameaux vus de face, pris là où le feuillage est dense.
    dens = np.array([(np.linalg.norm(pool - s, axis=1) < r).sum() for s in seeds])
    away = np.linalg.norm((seeds - axis) * [1, 0, 1], axis=1)
    order = np.argsort(-dens * (away > np.median(away) * .8))
    best = [order[0]]
    for i in order:
        if len(best) < 4 and min(np.linalg.norm(seeds[i] - seeds[j]) for j in best) > 2.2 * r:
            best.append(i)
    px = CELL * 2
    sheet = np.zeros((2 * CELL, 2 * CELL, 4))
    relief = np.zeros((2 * CELL, 2 * CELL, 3)) + [.5, .5, 1]
    WT = [(v[f], uv[f], p) for _, v, uv, f, p, _ in wood]
    pool2 = lambda m: m.reshape(CELL, 2, CELL, 2, -1).mean((1, 3))
    for k, i in enumerate(best):
        up = outward(seeds[i])
        side = unit(np.cross(up, [0, 1, .01]))
        B = np.stack([side, up, np.cross(side, up)])
        acc = np.zeros((px, px, 3)), np.zeros((px, px, 3)), np.full((px, px), -1e9)
        # Une tranche mince : le rameau reste ajouré.
        rel = (mid - seeds[i]) @ B.T
        ragged = r * (.97 - .22 * (np.sin(np.arctan2(rel[:, 1], rel[:, 0]) * 7 + k) > .3))
        keep = (np.linalg.norm(rel, axis=1) < ragged) & (np.abs(rel[:, 2]) < .28 * r)
        splat(LT[keep], LU[keep], leaves[0][4], 1.0, seeds[i], B, r, px, rng, acc)
        for T, U, p in WT:
            rel = (T.mean(1) - seeds[i]) @ B.T
            kw = (np.linalg.norm(rel, axis=1) < r * .8) & (np.abs(rel[:, 2]) < .3 * r)
            if kw.any():
                splat(T[kw], U[kw], p, .8, seeds[i], B, r, px, rng, acc)
        hit = acc[2] > -1e8
        z = np.where(hit, acc[2], 0)
        # Les feuilles du fond sont dans l'ombre de celles du dessus.
        shade = np.clip(.62 + .38 * (z / r + .5), .5, 1.0)[..., None]
        a = hit.astype(float)[..., None]
        al = pool2(a)
        co = pool2(acc[0] * shade * a) / np.maximum(al, 1e-3)
        no = pool2(acc[1] * a) / np.maximum(al, 1e-3)
        # La couleur déborde sous la transparence : pas de liseré noir au loin.
        co = np.where(al > .05, co, (co * al).sum((0, 1)) / al.sum())
        box = np.s_[(k // 2) * CELL:(k // 2 + 1) * CELL, (k % 2) * CELL:(k % 2 + 1) * CELL]
        sheet[box] = np.dstack([co, np.clip(al * 1.25, 0, 1)])
        relief[box] = np.where(al > .05, unit(no + [0, 0, .3]) * .5 + .5, [.5, .5, 1])
        print("  rameau", k, "couvre", round(float(al.mean()), 2), flush=True)
    Image.fromarray((np.clip(sheet, 0, 1) * 255).astype(np.uint8)).save(OUT + f"textures/rameau_{name}.png")
    Image.fromarray((np.clip(relief, 0, 1) * 255).astype(np.uint8)).save(OUT + f"textures/rameau_{name}_relief.jpg", quality=92)

    # Cartes : deux plans croisés par rameau, normales arrondies vers l'extérieur de la couronne.
    far = np.linalg.norm(seeds - heart, axis=1)
    far = far / np.percentile(far, 95)
    V, N, T, C, W = [], [], [], [], []
    for i, s in enumerate(seeds):
        up = outward(s)
        flat = unit(np.cross(up, [0, 1, .01] if conifer else unit(rng.normal(size=3))))
        size, k = r * rng.uniform(1.0, 1.3), rng.integers(4)
        for a in ([0.0, .9] if conifer else [0.0, 1.57]):
            side = np.cos(a) * flat + np.sin(a) * np.cross(flat, up)
            for x, y in [(0, 0), (1, 0), (1, 1), (0, 0), (1, 1), (0, 1)]:
                p = s + ((2 * x - 1) * side + (2 * y - 1) * up) * size
                V.append(p)
                N.append(unit(p - heart + np.array([0, .35 * r, 0])))
                T.append(((k % 2 + x) * .5, (k // 2 + 1 - y) * .5))
                low = np.clip((p[1] - mid[:, 1].min()) / np.ptp(mid[:, 1]), 0, 1)
                C.append([(.55 + .45 * min(1.0, far[i])) * (.72 + .28 * low)] * 3)
                W.append((.35 + .65 * y, 0))
    surf = [("rameau_" + name, np.array(V), np.array(N), np.array(T), np.array(C), np.array(W))]
    total = sum(len(f) for _, _, _, f, _, _ in wood)
    for mat, v, uv, f, p, img in wood:
        # Les brindilles disparaissent : elles sont déjà dans les rameaux.
        lab = islands(v, f)
        lo, hi = np.full((lab.max() + 1, 3), 1e9), np.full((lab.max() + 1, 3), -1e9)
        np.minimum.at(lo, lab, v)
        np.maximum.at(hi, lab, v)
        trunk = not mat.endswith(("branches", "bark"))
        part = budget * .5 if trunk else max(600, budget * .5 * len(f) / total)
        keep = np.isin(lab[f[:, 0]], np.argsort(-np.linalg.norm(hi - lo, axis=1))[:max(1, int(part / (40 if not trunk and len(f) < 1e6 else 160)))])
        P, Nn, U = decimate(v, uv, f[keep], part, mat)
        if len(P) > 6 * part:
            # Brindilles trop hachées : on ne garde que les plus longues branches.
            one = np.argsort(-np.linalg.norm(hi - lo, axis=1))[:12]
            P, Nn, U = decimate(v, uv, f[np.isin(lab[f[:, 0]], one)], part, mat)
        short = "ecorce_" + name + ("" if len(surf) == 1 else str(len(surf)))
        for src, dst in [("diff", "couleur"), ("nor_gl", "relief"), ("arm", "orm")]:
            Image.open(img.replace("diff", src)).convert("RGB").save(OUT + f"textures/{short}_{dst}.jpg", quality=88)
        up = np.clip((P[:, 1] - base) / 1.2, 0, 1)
        surf.append((short, P, Nn, U, np.repeat((.6 + .4 * up)[:, None], 3, 1), np.zeros((len(P), 2))))
        print("  ", short, mat, len(f), "->", len(P) // 3, flush=True)
    if name == "chene_b":
        # Ses branches d'origine ne se simplifient pas : on les remplace par des branches courbes, du tronc vers le feuillage.
        bark, trunk = surf[1], surf[2][1]
        del surf[1]
        goals = pool[rng.choice(len(pool), 300)]
        for _ in range(5):
            near = cKDTree(goals[:42]).query(pool)[1]
            goals = np.array([pool[near == k].mean(0) for k in range(42)])
        P, Nn, U = [], [], []
        for g in goals:
            d = np.linalg.norm(trunk - g, axis=1) - 1.1 * (trunk[:, 1] - base)
            a = trunk[d.argmin()]
            L = np.linalg.norm(g - a)
            bow = rng.normal(size=3) * .10 * L + np.array([0, .14 * L, 0])
            ring = []
            for q in np.linspace(0, 1, 5):
                c = a + (g - a) * q + bow * np.sin(q * np.pi)
                z = unit(g - a)
                x = unit(np.cross(z, [0, 1, .1]))
                y = np.cross(z, x)
                th = np.arange(6) / 5 * 2 * np.pi
                dirs = np.cos(th)[:, None] * x + np.sin(th)[:, None] * y
                ring.append((c + dirs * (.13 * (1 - .8 * q)) / scale, dirs, np.stack([th / 6.28, np.full(6, q * L * scale / 1.2)], 1)))
            for r0, r1 in zip(ring[:-1], ring[1:]):
                for j in range(5):
                    for arr, k in [(P, 0), (Nn, 1), (U, 2)]:
                        arr += [r0[k][j], r0[k][j + 1], r1[k][j + 1], r0[k][j], r1[k][j + 1], r1[k][j]]
        P, Nn, U = np.array(P), np.array(Nn), np.array(U)
        bad = (np.cross(P[1::3] - P[::3], P[2::3] - P[::3]) * Nn[::3]).sum(1) < 0
        for arr in (P, Nn, U):
            t = arr.reshape(-1, 3, arr.shape[1])
            t[bad] = t[bad][:, ::-1]
        surf.append((bark[0], P, Nn, U, np.full((len(P), 3), .8), np.zeros((len(P), 2))))
    low = np.concatenate([s[1] for s in surf[1:]])
    low = low[low[:, 1] < base + .1 * np.ptp(low[:, 1])]
    foot = np.array([low[:, 0].mean(), base, low[:, 2].mean()])
    save(OUT + f"nature/{name}.glb", [(n, (p - foot) * scale, q, t, c, w) for n, p, q, t, c, w in surf])
    # Version lointaine : un rameau sur deux, plus grand et sur un seul plan ; bois réduit à presque rien.
    step = 12
    far_ = []
    for n, p, q, t, c, w in surf:
        if n.startswith("rameau"):
            skip = 1 if conifer else 2
            cards = p.reshape(-1, step, 3)[::skip]
            pick = lambda a: a.reshape(-1, step, a.shape[1])[::skip, :6].reshape(-1, a.shape[1])
            mid_ = cards[:, :6].mean(1, keepdims=True)
            p = (mid_ + (cards[:, :6] - mid_) * (1.3 if conifer else 1.5)).reshape(-1, 3)
            q, t, c, w = pick(q), pick(t), pick(c), pick(w)
        else:
            uniq, inv = np.unique(np.round(p, 4), axis=0, return_inverse=True)
            uu = np.zeros((len(uniq), 2))
            uu[inv.ravel()] = t
            p, q, t = decimate(uniq, uu, inv.reshape(-1, 3), 260, n)
            c, w = np.full((len(p), 3), .85), np.zeros((len(p), 2))
        far_.append((n, (p - foot) * scale, q, t, c, w))
    save(OUT + f"nature/{name}_loin.glb", far_)


def mini(name, leaf, tall, wide, count, seed, conifer=False, trunk=.25):
    """Arbre de la carte de campagne : quelques rameaux et un tronc, une soixantaine de triangles."""
    rng = np.random.default_rng(seed)
    V, N, T, C, W = [], [], [], [], []
    for i in range(count):
        f = (i + .5) / count
        a = i * 2.4
        if conifer:
            y, r = tall * (trunk + (1 - trunk) * f), wide * (1 - f) * .55
            size = wide * (.30 + .55 * (1 - f))
        else:
            y = tall * (trunk + .12 + (1 - trunk - .2) * (.5 - .5 * np.cos(f * np.pi)))
            r = wide * .55 * np.sin(np.pi * np.clip(f * .85 + .1, 0, 1)) * rng.uniform(.6, 1)
            size = wide * rng.uniform(.42, .56)
        s = np.array([np.cos(a) * r, y, np.sin(a) * r])
        up = unit(np.array([np.cos(a), -.2 if conifer else .5, np.sin(a)]))
        side = unit(np.cross(up, [0, 1, .01]))
        k = rng.integers(4)
        for d in (side, np.cross(side, up)):
            for x, y_ in [(0, 0), (1, 0), (1, 1), (0, 0), (1, 1), (0, 1)]:
                p = s + ((2 * x - 1) * d + (2 * y_ - 1) * up) * size
                V.append(p); N.append(unit(p - [0, tall * .45, 0] + [0, .3 * tall, 0])); T.append(((k % 2 + x) * .5, (k // 2 + 1 - y_) * .5))
                C.append([.55 + .45 * np.clip(p[1] / tall, 0, 1)] * 3); W.append((0, 0))
    wood = ([], [], [], [], [])
    for j in range(5):
        for q, h in [(j, 0), (j + 1, 0), (j + 1, 1), (j, 0), (j + 1, 1), (j, 1)]:
            a = q * 2 * np.pi / 5
            d = np.array([np.cos(a), 0, np.sin(a)])
            for arr, v in zip(wood, (d * tall * (.028 - .018 * h) + [0, tall * .75 * h, 0], d, (q / 5, h * 2), [.7] * 3, (0, 0))):
                arr.append(v)
    bark = "ecorce_" + leaf[7:]
    save(OUT + f"nature/{name}.glb", [(leaf, *(np.array(a) for a in (V, N, T, C, W))), (bark, *(np.array(a) for a in wood))])


def bush(name, leaf, size, seed, lobes=4):
    """Buisson : rameaux de chêne en dômes serrés."""
    rng = np.random.default_rng(seed)
    V, N, T, C, W = [], [], [], [], []
    for l in range(lobes):
        a = rng.uniform(0, 6.28)
        o = np.array([np.cos(a), 0, np.sin(a)]) * size * (.55 if l else 0)
        R = size * rng.uniform(.55, .9)
        for i in range(44):
            d = unit(rng.normal(size=3) * [1, .7, 1] + [0, .45, 0])
            s = o + d * R * rng.uniform(.55, 1) * [1, .85, 1]
            s[1] = max(s[1], .12 * size)
            flat = unit(np.cross(d, unit(rng.normal(size=3))))
            k = rng.integers(4)
            h = size * rng.uniform(.17, .27)
            for side in (flat, np.cross(flat, d)):
                for x, y in [(0, 0), (1, 0), (1, 1), (0, 0), (1, 1), (0, 1)]:
                    p = s + ((2 * x - 1) * side + (2 * y - 1) * d) * h
                    V.append(p)
                    N.append(unit(p - o + [0, .3 * size, 0]))
                    T.append(((k % 2 + x) * .5, (k // 2 + 1 - y) * .5))
                    C.append([.45 + .55 * np.clip(p[1] / size, 0, 1)] * 3)
                    W.append((.3 + .5 * y, 0))
    save(OUT + f"nature/{name}.glb", [(leaf, *(np.array(a) for a in (V, N, T, C, W)))])


def save(path, surfaces):
    """GLB minimal : une surface par matière, avec couleurs et second jeu d'UV (souplesse au vent)."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    blob, views, accs, prims = b"", [], [], []

    def put(a, kind, target=34962):
        nonlocal blob
        a = a.astype(np.uint32 if kind == "SCALAR" else np.float32)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, "target": target})
        accs.append({"bufferView": len(views) - 1, "componentType": 5125 if kind == "SCALAR" else 5126, "count": len(a), "type": kind,
                     **({"min": a.min(0).tolist(), "max": a.max(0).tolist()} if kind == "VEC3" else {})})
        blob += a.tobytes()
        return len(accs) - 1
    for name, p, n, t, c, w in surfaces:
        key = np.round(np.concatenate([p, n, t, c, w], 1), 5)
        _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
        prims.append({"attributes": {"POSITION": put(p[first], "VEC3"), "NORMAL": put(n[first], "VEC3"), "TEXCOORD_0": put(t[first], "VEC2"),
                                     "TEXCOORD_1": put(w[first], "VEC2"), "COLOR_0": put(c[first], "VEC3")},
                      "indices": put(inv.ravel(), "SCALAR", 34963), "material": len(prims)})
    title = os.path.basename(path)[:-4]
    g = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": title}],
         "meshes": [{"primitives": prims, "name": title}], "materials": [{"name": s[0]} for s in surfaces],
         "buffers": [{"byteLength": len(blob)}], "bufferViews": views, "accessors": accs}
    j = json.dumps(g).encode()
    j += b" " * (-len(j) % 4)
    with open(path, "wb") as out:
        out.write(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(blob)) + struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    print("  écrit", title, sum(len(s[1]) for s in surfaces) // 3, "triangles")


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for n in sys.argv[1:] or [*TREES, "buissons"]:
        if n == "buissons":
            bush("buisson_a", "rameau_chene_a", 1.1, 2)
            bush("buisson_b", "rameau_chene_a", .8, 5, 3)
            mini("mini_chene", "rameau_chene_a", 8, 3.6, 15, 1)
            mini("mini_hetre", "rameau_chene_b", 9, 3.2, 14, 2)
            mini("mini_sapin", "rameau_sapin_a", 11, 2.4, 13, 3, True, .15)
        else:
            build(n)
