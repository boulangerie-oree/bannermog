"""Boîte à outils de construction des personnages : corps MakeHuman (CC0), squelette et animations Quaternius UAL (CC0),
armures modelées ici par-dessus le vrai corps. Tout est en mètres, Y vers le haut, visage vers +Z, gauche du personnage vers +X."""
import json, math, os, struct
import numpy as np
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HOME = os.environ.get("SOURCES", "/home/claude")
MH = HOME + "/makehumancommunity/makehuman/makehuman/data/"
UAL = HOME + "/j-ponzo/gltf-universal-animation-library/glTF/AnimationLibrary_Godot_Standard.gltf"


def norm(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)


def quat_to_mat(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def align(a, b):
    """Plus petite rotation amenant a sur b."""
    a, b = norm(a), norm(b)
    v, c = np.cross(a, b), float(a @ b)
    k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + k + k @ k / (1 + c)


class Rig:
    """Squelette UAL : mêmes rotations au repos, longueurs d'os du corps choisi."""

    def __init__(self):
        g = json.load(open(UAL))
        self.g, self.bin = g, open(UAL.replace(".gltf", ".bin"), "rb").read()
        joints = g["skins"][0]["joints"]
        parent = {c: i for i, n in enumerate(g["nodes"]) for c in n.get("children", [])}
        order, seen = [], set()

        def visit(j):
            if j in seen or j not in joints:
                return
            if parent.get(j) in joints:
                visit(parent[j])
            seen.add(j)
            order.append(j)
        for j in joints:
            visit(j)
        self.nodes = order
        self.names = [g["nodes"][j]["name"] for j in order]
        self.index = {n: i for i, n in enumerate(self.names)}
        self.parent = [order.index(parent[j]) if parent.get(j) in joints else -1 for j in order]
        self.local_q = [np.array(g["nodes"][j].get("rotation", [0, 0, 0, 1.0])) for j in order]
        self.local_t = [np.array(g["nodes"][j].get("translation", [0, 0, 0.0])) for j in order]
        self.rot, self.ual_pos = [], []
        for i in range(len(order)):
            r, t = quat_to_mat(self.local_q[i]), self.local_t[i]
            if self.parent[i] >= 0:
                p = self.parent[i]
                t = self.ual_pos[p] + self.rot[p] @ t
                r = self.rot[p] @ r
            self.rot.append(r)
            self.ual_pos.append(t)

    def accessor(self, i):
        a = self.g["accessors"][i]
        v = self.g["bufferViews"][a["bufferView"]]
        n = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]]
        o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.frombuffer(self.bin, np.float32, a["count"] * n, o).reshape(-1, n)


def mh_bone_to_ual(b):
    side = "." + b[-1] if b.endswith((".L", ".R")) else ""
    s = b[:-2] if side else b
    if s.startswith("finger"):
        f, k = s[6:].split("-")
        return ("DEF-thumb" if f == "1" else "DEF-f_" + {"2": "index", "3": "middle", "4": "ring", "5": "pinky"}[f]) + ".0" + k + side
    table = [("root", "DEF-hips"), ("pelvis", "DEF-hips"), ("spine05", "DEF-hips"), ("spine04", "DEF-spine.001"), ("spine03", "DEF-spine.002"),
             ("spine02", "DEF-spine.003"), ("spine01", "DEF-spine.003"), ("breast", "DEF-spine.003"), ("neck", "DEF-neck")]
    for k, v in table:
        if s.startswith(k):
            return v
    table = [("clavicle", "shoulder"), ("shoulder01", "shoulder"), ("upperarm", "upper_arm"), ("lowerarm", "forearm"), ("wrist", "hand"),
             ("metacarpal", "hand"), ("upperleg", "thigh"), ("lowerleg", "shin"), ("foot", "foot"), ("toe", "toe")]
    for k, v in table:
        if s.startswith(k):
            return "DEF-" + v + side
    return "DEF-head"


class Body:
    """Corps MakeHuman morphé, remis dans la pose de repos du squelette."""
    src = None

    def __init__(self, rig, targets, height):
        if Body.src is None:
            v, vt, faces, group = [], [], {}, None
            for l in open(MH + "3dobjs/base.obj"):
                if l.startswith("v "):
                    v.append([float(x) for x in l.split()[1:4]])
                elif l.startswith("vt "):
                    vt.append([float(x) for x in l.split()[1:3]])
                elif l.startswith("g "):
                    group = l.split()[1]
                elif l.startswith("f "):
                    faces.setdefault(group, []).append([tuple(int(x) - 1 for x in c.split("/")) for c in l.split()[1:]])
            Body.src = (np.array(v), np.array(vt), faces)
        self.rig = rig
        V, self.vt, self.faces = Body.src
        V = V.copy()
        for name, k in targets.items():
            for l in open(MH + "targets/" + name + ".target"):
                if l[0] != "#" and l.strip():
                    i, x, y, z = l.split()
                    V[int(i)] += k * np.array([float(x), float(y), float(z)])
        skin = np.unique([c[0] for f in self.faces["body"] for c in f])
        scale = height / np.ptp(V[skin][:, 1])
        V[:, 1] -= V[skin][:, 1].min()
        V *= scale
        sk = json.load(open(MH + "rigs/default.mhskel"))
        joint = lambda b, e="head": V[sk["joints"][sk["bones"][b][e]]].mean(0)
        W = np.zeros((len(V), len(rig.names)))
        for b, ws in json.load(open(MH + "rigs/default_weights.mhw"))["weights"].items():
            i = rig.index[mh_bone_to_ual(b)]
            a = np.array(ws)
            np.add.at(W[:, i], a[:, 0].astype(int), a[:, 1])
        bare = W.sum(1) < 1e-6
        W[bare, rig.index["DEF-hips"]] = 1
        self.W = W / W.sum(1, keepdims=True)
        # Position des articulations dans la pose d'origine.
        where = {"root": np.zeros(3), "DEF-hips": joint("spine05"), "DEF-spine.001": joint("spine04"), "DEF-spine.002": joint("spine03"),
                 "DEF-spine.003": joint("spine02"), "DEF-neck": joint("neck01"), "DEF-head": joint("head")}
        for s in "LR":
            for u, m in [("shoulder", "clavicle"), ("upper_arm", "upperarm01"), ("forearm", "lowerarm01"), ("hand", "wrist"), ("thigh", "upperleg01"),
                         ("shin", "lowerleg01"), ("foot", "foot"), ("toe", "toe3-1")]:
                where[f"DEF-{u}.{s}"] = joint(f"{m}.{s}")
            for k in "123":
                where[f"DEF-thumb.0{k}.{s}"] = joint(f"finger1-{k}.{s}")
                for n, f in enumerate(["index", "middle", "ring", "pinky"]):
                    where[f"DEF-f_{f}.0{k}.{s}"] = joint(f"finger{n + 2}-{k}.{s}")
        P = np.array([where[n] for n in rig.names])
        # Redressement des membres pour coller au repos UAL (bras en T).
        nxt = {"upper_arm": "forearm", "forearm": "hand", "hand": "f_middle.01", "thigh": "shin", "shin": "foot", "foot": "toe"}
        R, Q = [np.eye(3)] * len(P), P.copy()
        for i, n in enumerate(rig.names):
            p = rig.parent[i]
            if p >= 0:
                R[i] = R[p]
                Q[i] = Q[p] + R[p] @ (P[i] - P[p])
            key = n[4:-2]
            if n.endswith((".L", ".R")) and key in nxt:
                c = rig.index[f"DEF-{nxt[key]}{n[-2:]}"]
                R[i] = align(P[c] - P[i], rig.ual_pos[c] - rig.ual_pos[i])
            elif key.startswith(("f_", "thumb")) and not key.endswith("3"):
                c = rig.index[n[:-3] + str(int(n[-3]) + 1) + n[-2:]]
                R[i] = align(P[c] - P[i], rig.ual_pos[c] - rig.ual_pos[i])
        out = np.zeros_like(V)
        for i in range(len(P)):
            w = self.W[:, i:i + 1]
            out += w * ((V - P[i]) @ np.array(R[i]).T + Q[i])
        low = out[skin][:, 1].min()
        out[:, 1] -= low
        Q[1:, 1] -= low
        Q[rig.index["root"]] = 0
        self.V, self.P, self.scale = out, Q, scale
        polys = [[c[0] for c in f] for g in ("body",) for f in self.faces[g]]
        self.polys = polys
        self.bvh = BVHTree.FromPolygons([Vector(p) for p in out], polys)
        dom = self.W.argmax(1)
        names = np.array(rig.names)
        self.dom = names[dom]
        self._parts = {}

    def p(self, bone):
        return self.P[self.rig.index["DEF-" + bone]]

    def region(self, test, source=("body",)):
        """BVH limité aux faces dont l'os dominant passe le test."""
        key = (test.__name__ if test.__name__ != "<lambda>" else id(test), source)
        ok = np.array([bool(test(n[4:])) for n in self.dom])
        polys = [[c[0] for c in f] for g in source for f in self.faces[g] if all(ok[c[0]] for c in f)]
        return BVHTree.FromPolygons([Vector(p) for p in self.V], polys), polys

    def weights_at(self, pts, only=None):
        """Poids de peau copiés de la surface la plus proche."""
        out = np.zeros((len(pts), self.W.shape[1]))
        bvh, polys = (self.bvh, self.polys) if only is None else only
        for k, p in enumerate(pts):
            loc, _, f, _ = bvh.find_nearest(Vector(p))
            ids = polys[f]
            d = 1 / (np.linalg.norm(self.V[ids] - np.array(loc), axis=1) + 1e-4)
            out[k] = (self.W[ids] * d[:, None]).sum(0) / d.sum()
        return out


class Part:
    """Morceau de maillage : sommets, faces, UV par coin (en mètres), poids, matière, ombrage de contact."""

    def __init__(self, V, F, UV, mat, W=None, ao=None, angle=50):
        self.V, self.F, self.UV, self.mat, self.W = np.asarray(V, float), F, UV, mat, W
        self.ao = np.ones(len(self.V)) if ao is None else ao
        self.angle = angle

    def face_normals(self):
        n = np.zeros((len(self.F), 3))
        for i, f in enumerate(self.F):
            p = self.V[f]
            n[i] = np.cross(p[1] - p[0], p[2] - p[0]) if len(f) == 3 else np.cross(p[2] - p[0], p[3] - p[1])
        return n

    def vertex_normals(self):
        fn, out = self.face_normals(), np.zeros_like(self.V)
        for n, f in zip(fn, self.F):
            out[f] += n
        return norm(out)

    def clip(self, co, no):
        """Coupe nette par un plan : garde le côté de la normale, en calculant sommets, poids et UV sur la ligne de coupe."""
        d = (self.V - np.array(co, float)) @ np.array(no, float)
        V, W, ao, seen = list(self.V), None if self.W is None else list(self.W), list(self.ao), {}
        F, UV = [], []
        for f, uv in zip(self.F, self.UV):
            g, h = [], []
            for a, b, ua, ub in zip(f, f[1:] + f[:1], uv, uv[1:] + uv[:1]):
                if d[a] >= 0:
                    g.append(a); h.append(ua)
                if (d[a] >= 0) != (d[b] >= 0):
                    t = d[a] / (d[a] - d[b])
                    key = (min(a, b), max(a, b))
                    if key not in seen:
                        seen[key] = len(V)
                        V.append(self.V[a] + t * (self.V[b] - self.V[a]))
                        ao.append(self.ao[a] + t * (self.ao[b] - self.ao[a]))
                        if W is not None:
                            W.append(self.W[a] + t * (self.W[b] - self.W[a]))
                    g.append(seen[key]); h.append((ua[0] + t * (ub[0] - ua[0]), ua[1] + t * (ub[1] - ua[1])))
            for i in range(1, len(g) - 1) if len(g) > 4 else ():
                F.append([g[0], g[i], g[i + 1]]); UV.append([h[0], h[i], h[i + 1]])
            if 3 <= len(g) <= 4:
                F.append(g); UV.append(h)
        used = sorted({i for f in F for i in f})
        back = {v: k for k, v in enumerate(used)}
        return Part(np.array(V)[used], [[back[i] for i in f] for f in F], UV, self.mat, None if W is None else np.array(W)[used], np.array(ao)[used], self.angle)

    def boundary(self):
        """Contours ouverts, sous forme de suites de sommets."""
        count = {}
        for f in self.F:
            for a, b in zip(f, f[1:] + f[:1]):
                count[(a, b)] = 1
        edge = {a: b for a, b in count if (b, a) not in count}
        loops = []
        while edge:
            a, b = next(iter(edge.items()))
            loop = [a]
            while b in edge and b != loop[0]:
                loop.append(b)
                b = edge.pop(b)
            edge.pop(a, None)
            loops.append(loop)
        return loops

    def solid(self, t):
        """Épaisseur visible : face intérieure uniquement près des bords."""
        loops = self.boundary()
        near = {i for l in loops for i in l}
        for _ in range(2):
            near |= {i for f in self.F if near & set(f) for i in f}
        n, base = self.vertex_normals(), len(self.V)
        V = np.vstack([self.V, self.V - n * t])
        F, UV = list(self.F), list(self.UV)
        for f, uv in zip(self.F, self.UV):
            if set(f) <= near:
                F.append([i + base for i in f[::-1]])
                UV.append(uv[::-1])
        for l in loops:
            for a, b in zip(l, l[1:] + l[:1]):
                F.append([b, a, a + base, b + base])
                UV.append([(0, 0), (.01, 0), (.01, .01), (0, .01)])
        out = Part(V, F, UV, self.mat, None if self.W is None else np.vstack([self.W, self.W]), np.hstack([self.ao, self.ao * .5]), self.angle)
        out.inner = base      # la doublure : peu de détail dans la ciselure
        return out

    def edge_trim(self, r, mat=None, sides=6, pick=None, out=0.0):
        """Ourlet roulé le long des bords."""
        parts = []
        n = self.vertex_normals()
        for l in self.boundary():
            if pick and not pick(self.V[l]):
                continue
            P = self.V[l] + n[l] * out
            m = len(l)
            tan = norm(np.roll(P, -1, 0) - np.roll(P, 1, 0))
            a = norm(n[l] - (n[l] * tan).sum(1, keepdims=True) * tan)
            b = np.cross(tan, a)
            V = np.concatenate([P[:, None] + r * (math.cos(t) * a[:, None] + math.sin(t) * b[:, None]) for t in np.arange(sides) * 2 * math.pi / sides], 1).reshape(-1, 3)
            length = np.hstack([0, np.cumsum(np.linalg.norm(np.roll(P, -1, 0) - P, axis=1))])
            F, UV = [], []
            for i in range(m):
                for j in range(sides):
                    i2, j2 = (i + 1) % m, (j + 1) % sides
                    F.append([i * sides + j, i2 * sides + j, i2 * sides + j2, i * sides + j2])
                    UV.append([(length[i], j * r), (length[i + 1], j * r), (length[i + 1], (j + 1) * r), (length[i], (j + 1) * r)])
            p = Part(V, F, UV, mat or self.mat, None if self.W is None else np.repeat(self.W[l], sides, 0), angle=80)
            # Orientation vers l'extérieur.
            if np.sum(p.face_normals()[0] * (p.V[p.F[0]].mean(0) - P[0])) < 0:
                p.F = [f[::-1] for f in p.F]
                p.UV = [u[::-1] for u in p.UV]
            parts.append(p)
        return parts

    def moved(self, M, t):
        return Part(self.V @ np.asarray(M).T + np.asarray(t), self.F, self.UV, self.mat, self.W, self.ao, self.angle)

    def rigid(self, rig, **bones):
        """Attache toute la pièce à un ou plusieurs os : rigid(rig, **{'head': 1})."""
        w = np.zeros(len(rig.names))
        for b, k in bones.items():
            w[rig.index["DEF-" + b.replace("__", ".")]] = k
        self.W = np.tile(w / w.sum(), (len(self.V), 1))
        return self


def smooth_ring(r, s_theta, s_t, closed):
    """Lissage gaussien d'un profil [anneau, angle] ; les trous (nan) sont comblés."""
    n, m = r.shape
    for i in range(n):
        bad = np.isnan(r[i])
        if bad.all():
            continue
        x = np.arange(m)
        r[i, bad] = np.interp(x[bad], x[~bad], r[i, ~bad], period=m if closed else None)
    for i in range(n):
        if np.isnan(r[i]).any():
            good = [k for k in range(n) if not np.isnan(r[k]).any()]
            r[i] = r[min(good, key=lambda k: abs(k - i))]

    def blur(a, s, axis, mode):
        if s <= 0:
            return a
        k = int(3 * s) + 1
        g = np.exp(-.5 * (np.arange(-k, k + 1) / s) ** 2)
        g /= g.sum()
        pad = [(0, 0), (0, 0)]
        pad[axis] = (k, k)
        return np.apply_along_axis(lambda c: np.convolve(c, g, "valid"), axis, np.pad(a, pad, mode=mode))
    return blur(blur(r, s_theta, 1, "wrap" if closed else "edge"), s_t, 0, "edge")


def loft(centers, u, v, bvh, M=28, arc=None, grow=0.01, mat="steel", soft=(1.0, 1.0), rmax=0.45, rmin=0.0, radius=None, angle=50):
    """Tube autour d'un axe, moulé sur le corps par lancer de rayons. `grow` : marge, nombre ou fonction(t, angle).
    `arc` : (début, fin) en radians pour une pièce ouverte. u = angle 0, v = angle 90°."""
    centers, u, v = np.asarray(centers, float), np.asarray(u, float), np.asarray(v, float)
    n = len(centers)
    closed = arc is None
    th = np.arange(M) * 2 * math.pi / M if closed else np.linspace(arc[0], arc[1], M)
    R = np.full((n, M), np.nan)
    D = np.cos(th)[:, None] * u + np.sin(th)[:, None] * v
    for i in range(n):
        for j in range(M):
            if radius is not None:
                R[i, j] = radius(i / (n - 1), th[j])
                continue
            o = centers[i] + D[j] * rmax
            hit = bvh.ray_cast(Vector(o), Vector(-D[j]), rmax)
            if hit[0] is not None:
                R[i, j] = max(rmin, rmax - hit[3])
    if radius is None:
        R = smooth_ring(R, soft[0], soft[1], closed)
    G = np.array([[grow(i / (n - 1), t) if callable(grow) else grow for t in th] for i in range(n)])
    R = R + G
    V = (centers[:, None] + R[..., None] * D[None]).reshape(-1, 3)
    along = np.hstack([0, np.cumsum(np.linalg.norm(np.diff(centers, axis=0), axis=1) + np.abs(np.diff(R.mean(1))) * .7)])
    rm = R.mean()
    F, UV = [], []
    for i in range(n - 1):
        for j in range(M if closed else M - 1):
            k = (j + 1) % M
            a0, a1 = th[j] * rm, (th[j] + (2 * math.pi / M if closed else th[1] - th[0])) * rm
            F.append([i * M + j, i * M + k, (i + 1) * M + k, (i + 1) * M + j])
            UV.append([(a0, along[i]), (a1, along[i]), (a1, along[i + 1]), (a0, along[i + 1])])
    p = Part(V, F, UV, mat, angle=angle)
    f = len(F) // 2
    if p.face_normals()[f] @ (V[F[f]].mean(0) - centers[F[f][0] // M]) < 0:
        p.F = [x[::-1] for x in F]
        p.UV = [x[::-1] for x in UV]
    return p


def ball(center, radii, mat, n=10, m=14, top=0.0, bottom=math.pi, angle=80):
    """Ellipsoïde (ou calotte : angles comptés depuis +Y)."""
    V, F, UV = [], [], []
    for i in range(n + 1):
        a = top + (bottom - top) * i / n
        for j in range(m):
            b = 2 * math.pi * j / m
            V.append(np.array(center) + np.array(radii) * [math.sin(a) * math.sin(b), math.cos(a), math.sin(a) * math.cos(b)])
    r = float(np.mean(radii))
    for i in range(n):
        for j in range(m):
            k = (j + 1) % m
            F.append([i * m + j, (i + 1) * m + j, (i + 1) * m + k, i * m + k])
            s = 2 * math.pi * r / m
            t = (bottom - top) * r / n
            UV.append([(j * s, -i * t), (j * s, -(i + 1) * t), ((j + 1) * s, -(i + 1) * t), ((j + 1) * s, -i * t)])
    return Part(V, F, UV, mat, angle=angle)


def box(center, size, mat, rot=None, bevel=0.15):
    """Boîte à arêtes adoucies."""
    s = np.array(size) / 2
    b = min(size) * bevel
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.object
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    m = o.modifiers.new("b", "BEVEL")
    m.width, m.segments = b, 1
    me = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    V = np.array([v.co[:] for v in me.vertices])
    F = [list(p.vertices) for p in me.polygons]
    bpy.data.objects.remove(o)
    if rot is not None:
        V = V @ np.asarray(rot).T
    UV = []
    for f in F:
        n = np.abs(np.cross(V[f[1]] - V[f[0]], V[f[2]] - V[f[0]]))
        a = [(1, 2), (0, 2), (0, 1)][int(n.argmax())]
        UV.append([(V[i][a[0]], V[i][a[1]]) for i in f])
    return Part(V + np.array(center), F, UV, mat, angle=35)


def shell(body, polys, mat, grow, planes=(), level=1, smooth=6, uv="torso", angle=60):
    """Vêtement taillé dans la surface du corps : décollé, lissé, coupé net par des plans (point, normale gardée)."""
    import bmesh
    ids = sorted({i for f in polys for i in f})
    back = {i: k for k, i in enumerate(ids)}
    bm = bmesh.new()
    vs = [bm.verts.new(body.V[i]) for i in ids]
    for f in polys:
        try:
            bm.faces.new([vs[back[i]] for i in f])
        except ValueError:
            pass
    for _ in range(smooth):
        bmesh.ops.smooth_vert(bm, verts=[v for v in bm.verts if not v.is_boundary], factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    for p, n in planes:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=Vector(p), plane_no=Vector(n), clear_inner=True)
    me = bpy.data.meshes.new("s")
    bm.to_mesh(me)
    o = bpy.data.objects.new("s", me)
    bpy.context.collection.objects.link(o)
    if level:
        o.modifiers.new("s", "SUBSURF").levels = level
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    V = np.array([v.co[:] for v in e.vertices])
    F = [list(p.vertices) for p in e.polygons]
    bpy.data.objects.remove(o)
    part = Part(V, F, [[(0, 0)] * len(f) for f in F], mat, angle=angle)
    n = part.vertex_normals()
    g = np.array([grow(p, q) if callable(grow) else grow for p, q in zip(V, n)])
    part.V = V + n * g[:, None]
    # Bords lissés : une coupe de couturier, pas une déchirure.
    for l in part.boundary():
        for _ in range(25):
            part.V[l] = .5 * part.V[l] + .25 * (part.V[np.roll(l, 1)] + part.V[np.roll(l, -1)])
    part.UV = cylinder_uv(part, body)
    return part


def cylinder_uv(part, body):
    """Dépliage en mètres : autour du tronc, ou autour du bras dès qu'on dépasse l'épaule."""
    sx = abs(body.p("upper_arm.L")[0]) - .01
    out = []
    for f in part.F:
        P = part.V[f]
        c = P.mean(0)
        if abs(c[0]) > sx:
            o = body.p("upper_arm.L")
            a, b, along, r = P[:, 1] - o[1], P[:, 2] - o[2], P[:, 0], .07
            ca = math.atan2(c[1] - o[1], c[2] - o[2])
        else:
            o = body.p("spine.003")
            a, b, along, r = P[:, 0], P[:, 2] - o[2], P[:, 1], .15
            ca = math.atan2(c[0], c[2] - o[2])
        t = np.arctan2(a, b)
        t = ca + (t - ca + math.pi) % (2 * math.pi) - math.pi
        out.append([(x * r, y) for x, y in zip(t, along)])
    return out


CLIPS = ["Idle_Loop", "Sword_Idle", "Walk_Loop", "Jog_Fwd_Loop", "Sprint_Loop", "Crouch_Idle_Loop", "Crouch_Fwd_Loop", "Hit_Chest", "Hit_Head",
         "Death01", "Roll", "Sword_Attack", "Interact", "Idle_Torch_Loop"]


def export_static(path, parts):
    export_glb(path, None, parts)


def wear_of(p, fn, touch):
    """Par sommet : 1 sur les arêtes vives et les bords libres, 0 au creux (0,5 : plat)."""
    N = np.array([fn[t].sum(0) if t else (0, 1, 0) for t in touch])
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12)
    bend, num, edges = np.zeros(len(p.V)), np.zeros(len(p.V)), {}
    for f in p.F:
        for i, j in zip(f, list(f[1:]) + [f[0]]):
            d = p.V[i] - p.V[j]
            l = max(np.linalg.norm(d), 1e-6)
            bend[i] += N[i] @ d / l; bend[j] -= N[j] @ d / l
            num[i] += 1; num[j] += 1
            k = (min(i, j), max(i, j))
            edges[k] = edges.get(k, 0) + 1
    w = np.clip(.5 + bend / np.maximum(num, 1) * 1.1, 0, 1)
    for (i, j), n in edges.items():
        if n == 1:
            w[i], w[j] = max(w[i], .85), max(w[j], .85)
    return w


def export_glb(path, body, parts, clips=CLIPS):
    """Écrit un GLB : un maillage à peau, une surface par matière, le squelette et les animations."""
    rig = body.rig if body else None
    blob, views, acc = bytearray(), [], []

    def put(a, kind, ctype, target=None, bounds=False):
        a = np.ascontiguousarray(a)
        while len(blob) % 4:
            blob.append(0)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, **({"target": target} if target else {})})
        blob.extend(a.tobytes())
        acc.append({"bufferView": len(views) - 1, "componentType": ctype, "count": len(a), "type": kind,
                    **({"min": [float(x) for x in np.atleast_2d(a.T).min(1)], "max": [float(x) for x in np.atleast_2d(a.T).max(1)]} if bounds else {})})
        return len(acc) - 1

    mats, prims = [], []
    by = {}
    for p in parts:
        by.setdefault(p.mat, []).append(p)
    total = 0
    for mat, group in by.items():
        VV, NN, TT, CC, JJ, WW, II, EE, AA = [], [], [], [], [], [], [], [], []
        for p in group:
            fn = p.face_normals()
            unit = norm(fn)
            touch = [[] for _ in p.V]
            for k, f in enumerate(p.F):
                for i in f:
                    touch[i].append(k)
            top = np.argsort(-p.W, 1)[:, :4]
            w4 = np.take_along_axis(p.W, top, 1)
            w4 /= w4.sum(1, keepdims=True)
            # Peau : la deuxième valeur porte le poil (1) ou les lèvres (-1).
            wear = getattr(p, "mask", np.zeros(len(p.V))) if p.mat.endswith("skin") else wear_of(p, fn, touch)
            lim, seen = math.cos(math.radians(p.angle)), {}
            for k, f in enumerate(p.F):
                ids = []
                fine = getattr(p, "UV3", None)
                for h_, (i, uv) in enumerate(zip(f, p.UV[k])):
                    t = touch[i]
                    n = fn[t][(unit[t] @ unit[k]) > lim].sum(0)
                    n = n / max(np.linalg.norm(n), 1e-12)
                    key = (i, round(uv[0], 4), round(uv[1], 4), round(n[0], 2), round(n[1], 2), round(n[2], 2)) + (() if fine is None else (round(fine[k][h_][0], 5), round(fine[k][h_][1], 5)))
                    if key not in seen:
                        AA.append((0, 0) if fine is None else fine[k][h_])
                        seen[key] = len(VV)
                        VV.append(p.V[i]); NN.append(n); TT.append(uv); CC.append(p.ao[i]); JJ.append(top[i]); WW.append(w4[i]); EE.append((p.V[i][1] / 2.5 if body else 1.0, wear[i]))
                    ids.append(seen[key])
                for a in range(1, len(ids) - 1):
                    II += [ids[0], ids[a], ids[a + 1]]
        total += len(II) // 3
        c = np.clip(np.array(CC), 0, 1)
        prims.append({"attributes": {
            "POSITION": put(np.array(VV, np.float32), "VEC3", 5126, 34962, True), "NORMAL": put(np.array(NN, np.float32), "VEC3", 5126, 34962),
            "TEXCOORD_0": put(np.array(TT, np.float32), "VEC2", 5126, 34962), "COLOR_0": put(np.stack([c, c, c, np.ones_like(c)], 1).astype(np.float32), "VEC4", 5126, 34962),
            "TEXCOORD_1": put(np.array(EE, np.float32), "VEC2", 5126, 34962),
            **({"TEXCOORD_2": put(np.array(AA, np.float32), "VEC2", 5126, 34962)} if hasattr(group[0], "UV3") else {}),
            "JOINTS_0": put(np.array(JJ, np.uint16), "VEC4", 5123, 34962), "WEIGHTS_0": put(np.array(WW, np.float32), "VEC4", 5126, 34962)},
            "indices": put(np.array(II, np.uint32), "SCALAR", 5125, 34963), "material": len(mats)})
        mats.append({"name": mat, "pbrMetallicRoughness": {"baseColorFactor": [.7, .7, .7, 1]}})
    if body is None:
        for q in prims:
            q["attributes"].pop("JOINTS_0"), q["attributes"].pop("WEIGHTS_0")
        nodes, skin, anims = [{"name": "Objet", "mesh": 0}], None, []
    else:
        nodes = []
        for i, n in enumerate(rig.names):
            p = rig.parent[i]
            t = body.P[i] if p < 0 else rig.rot[p].T @ (body.P[i] - body.P[p])
            nodes.append({"name": n.replace("DEF-", "").replace(".", "_"), "translation": t.tolist(), "rotation": rig.local_q[i].tolist(),
                          "children": [k for k in range(len(rig.names)) if rig.parent[k] == i]})
            if not nodes[-1]["children"]:
                del nodes[-1]["children"]
        ibm = np.zeros((len(nodes), 4, 4), np.float32)
        for i in range(len(nodes)):
            m = np.eye(4)
            m[:3, :3] = rig.rot[i].T
            m[:3, 3] = -rig.rot[i].T @ body.P[i]
            ibm[i] = m.T
        skin = {"joints": list(range(len(nodes))), "skeleton": 0, "inverseBindMatrices": put(ibm.reshape(-1, 16), "MAT4", 5126)}
        nodes.append({"name": "Corps", "mesh": 0, "skin": 0})
        anims, hips = [], rig.index["DEF-hips"]
        ratio = body.P[hips][1] / rig.ual_pos[hips][1]
        for a in rig.g["animations"]:
            if a["name"] not in clips:
                continue
            samplers, channels, times = [], [], {}
            for ch in a["channels"]:
                node, path_ = ch["target"]["node"], ch["target"]["path"]
                if node not in rig.nodes:
                    continue
                i, s = rig.nodes.index(node), a["samplers"][ch["sampler"]]
                if path_ == "scale" or (path_ == "translation" and i != hips):
                    continue
                if s["input"] not in times:
                    times[s["input"]] = put(rig.accessor(s["input"])[:, 0].copy(), "SCALAR", 5126, None, True)
                val = rig.accessor(s["output"]).copy()
                if path_ == "translation":
                    val = (val * ratio).astype(np.float32)
                samplers.append({"input": times[s["input"]], "output": put(val, "VEC3" if path_ == "translation" else "VEC4", 5126), "interpolation": s.get("interpolation", "LINEAR")})
                channels.append({"sampler": len(samplers) - 1, "target": {"node": i, "path": path_}})
            anims.append({"name": a["name"], "samplers": samplers, "channels": channels})
    while len(blob) % 4:
        blob.append(0)
    doc = {"asset": {"version": "2.0", "generator": "BannerMog"}, "scene": 0, "scenes": [{"nodes": [0, len(nodes) - 1] if body else [0]}], "nodes": nodes,
           "meshes": [{"name": "Corps", "primitives": prims}], **({"skins": [skin], "animations": anims} if body else {}), "materials": mats,
           "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    js = json.dumps(doc, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(blob)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))
    print(os.path.basename(path), total, "triangles,", len(mats), "matières,", os.path.getsize(path) // 1024, "Ko")
