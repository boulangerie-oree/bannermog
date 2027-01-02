"""Ciselure : le détail fin des personnages, comme dans les studios. Le modèle léger reçoit un dépliage unique (troisième jeu d'UV),
et un relief sculpté par programme au millimètre (martelage, cannelures, rivets, coutures, broderies, plis, entailles) est cuit dans deux images :
  <nom>_cisele_relief.png  pente du relief, dans le repère des UV en mètres
  <nom>_cisele_masque.png  R creux et contact, V arête frottée, B crasse et rouille, A or ou broderie (seul dans son canal : la compression le garde net)
Usage : m.write(nom, fine=True) ; la matière est dans scripts/view/mats.gd (ciselure)."""
import math
import os
import numpy as np
from PIL import Image, ImageFilter
from scipy.ndimage import gaussian_filter, distance_transform_edt, map_coordinates, maximum_filter
from mathutils import Vector
from scipy.spatial import cKDTree
from skimage.measure import find_contours
from mathutils.bvhtree import BVHTree

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "")
PAD = 5
PLAIN = ("dark", "cold", "eye", "hair", "pelage")      # matières qui n'ont rien à gagner


def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


class Grain:
    """Bruit lisse lu en trois dimensions : il ne se voit pas aux coutures du dépliage."""
    def __init__(self, seed=1, n=64):
        r = np.random.default_rng(seed).normal(size=(n, n, n)); self.g = gaussian_filter(r, 1.0, mode="wrap"); self.g /= self.g.std(); self.n = n

    def __call__(self, P, size, stretch=(1, 1, 1)):
        q = P / (np.array(stretch) * size) * 2.2
        return map_coordinates(self.g, [q[..., i] % self.n for i in range(3)], order=1, mode="wrap")


G = Grain(3)


def cells(P, size, seed=0):
    """Distance au plus proche point semé et au deuxième : facettes de martelage."""
    q = P / size; b = np.floor(q).astype(int); d1 = np.full(q.shape[:-1], 9.0); d2 = d1.copy()
    for i in range(-1, 2):
        for j in range(-1, 2):
            for k in range(-1, 2):
                c = b + [i, j, k]; h = (c[..., 0] * 73856093 ^ c[..., 1] * 19349663 ^ c[..., 2] * 83492791 ^ seed * 7919) & 0x7fffffff
                o = np.stack([(h % 1021) / 1021, (h // 1021 % 1019) / 1019, (h // 1040399 % 1013) / 1013], -1)
                d = np.linalg.norm(c + o - q, axis=-1); d2 = np.where(d < d1, d1, np.minimum(d2, d)); d1 = np.minimum(d, d1)
    return d1, d2


class Ilot:
    """Un morceau déplié : ses points, ses coordonnées en mètres, et les couches à remplir."""
    def __init__(self, part, mat, tag, P, N, u, v, ok, ring, dens):
        self.part, self.mat, self.tag, self.P, self.N, self.u, self.v, self.ok, self.ring, self.dens = part, mat, tag, P, N, u, v, ok, ring, dens
        self.h = np.zeros(ok.shape); self.gold = np.zeros(ok.shape); self.grime = np.zeros(ok.shape); self.wear = np.zeros(ok.shape); self.dark = np.zeros(ok.shape)
        self.v0, self.v1 = v[ok].min(), v[ok].max(); self.u0, self.u1 = u[ok].min(), u[ok].max(); self._bord()

    def _bord(self, skip=None):
        """Distance au bord de la pièce (e) et chemin parcouru le long de ce bord (run). `skip(points)` : bords à oublier, comme un raccord."""
        ok, n = self.ok, self.ok.shape[1]; wide = np.concatenate([ok] * 3, 1) if self.ring else ok; pts, run = [], []
        for c in find_contours(np.pad(wide, 2).astype(float), .5):
            c = c - 2; d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(gaussian_filter(c, (4, 0), mode="nearest"), axis=0), axis=1))]); good = np.ones(len(c), bool)
            if self.ring:
                c = c - [0, n]; good = (c[:, 1] > -n * .6) & (c[:, 1] < n * 1.6)
            if skip is not None:
                i = np.clip(np.round(c).astype(int), 0, [ok.shape[0] - 1, n - 1]); good &= ~skip(self.P[i[:, 0], i[:, 1]])
            pts.append(c[good]); run.append(d[good])
        pts, run = np.concatenate(pts), np.concatenate(run)
        if not len(pts):
            self.e = np.full(ok.shape, 1.0); self.run = self.u; return
        y, x = np.mgrid[0:ok.shape[0], 0:n]; d, i = cKDTree(pts).query(np.stack([y.ravel(), x.ravel()], 1)); self.e = (d / self.dens).reshape(ok.shape); self.run = (run[i] / self.dens).reshape(ok.shape)

    # --- outils de sculpteur (mètres) ---
    def marteler(self, size=.020, deep=.00035, seed=0):
        d1, d2 = cells(self.P, size, seed); self.h += deep * (np.clip(d1, 0, 1) ** 2 - .35); self.h += deep * 1.1 * G(self.P, .09)

    def bosses(self, n, seed, r=(.006, .018), deep=.0011):
        """Coups reçus : quelques creux francs."""
        rng = np.random.default_rng(seed); ys, xs = np.where(self.ok)
        for i in range(n):
            k = rng.integers(len(ys)); c = self.P[ys[k], xs[k]]; R = rng.uniform(*r); d = np.linalg.norm(self.P - c, axis=-1) / R
            self.h -= deep * rng.uniform(.4, 1) * np.exp(-d ** 2 * 1.6); self.h += deep * .25 * np.exp(-((d - 1.35) / .35) ** 2)

    def entailles(self, n, seed, L=(.02, .07), deep=.0007, w=.0011):
        """Coups de lame : des traits fins, bords relevés."""
        rng = np.random.default_rng(seed); ys, xs = np.where(self.ok)
        for i in range(n):
            k = rng.integers(len(ys)); u, v = self.u[ys[k], xs[k]], self.v[ys[k], xs[k]]; a = rng.normal(.9, .5) * rng.choice([1, -1]); l = rng.uniform(*L) / 2; du, dv = self.u - u, self.v - v
            s = du * math.cos(a) + dv * math.sin(a); t = -du * math.sin(a) + dv * math.cos(a) + .06 * s * s / l; g = np.clip(1 - (s / l) ** 2, 0, 1); ww = w * rng.uniform(.5, 1.2)
            self.h -= deep * g * np.exp(-(t / ww) ** 2); self.h += deep * .35 * g * np.exp(-((np.abs(t) - 2 * ww) / ww) ** 2); self.wear += .9 * g * np.exp(-(t / (1.5 * ww)) ** 2)

    def rayures(self, amount=.5):
        """Frottement : mille traits presque invisibles qui accrochent la lumière."""
        for a, k in ((.5, 1), (-.35, 2), (1.3, 3)):
            s, t = self.u * math.cos(a) + self.v * math.sin(a), -self.u * math.sin(a) + self.v * math.cos(a); q = np.stack([s / .055 + k * 7, t / .0011, np.full_like(s, k * 3.3)], -1)
            n = map_coordinates(G.g, [q[..., i] % 64 for i in range(3)], order=1, mode="wrap"); m = smooth(G(self.P + k, .05), -.3, 1.2)
            self.h -= .00007 * amount * smooth(n, .9, 1.9) * m; self.wear += .35 * amount * smooth(n, 1.2, 2.2) * m

    def ride(self, d, w, high):
        self.h += high * np.exp(-(d / w) ** 2)

    def rivet(self, u, v, r=.0042, high=.0020, gold=0.0):
        d = np.hypot((self.u - u + self.turn() / 2) % self.turn() - self.turn() / 2 if self.ring else self.u - u, self.v - v) / r
        self.h += high * np.sqrt(np.clip(1 - d ** 2, 0, 1)) - .0004 * np.exp(-((d - 1.25) / .22) ** 2); self.gold = np.maximum(self.gold, gold * (d < 1)); self.grime += .7 * np.exp(-((d - 1.3) / .35) ** 2); self.wear += .5 * (d < .6)

    def turn(self):
        return self.u1 - self.u0

    def bande(self, d, a, b, motif="rinceau", gold=1.0, high=.0005, run=None):
        """Bande gravée entre les distances a et b : deux filets et un motif doré."""
        m = (d > a) & (d < b); w = b - a; t = (d - a) / w * 2 - 1; s = (self.run if run is None else run)
        q = (s / (w * 2.2)) % 1 * 2 - 1; line = np.minimum(np.abs(np.abs(t) - .90), 9)
        if motif == "rinceau":      # une tige qui serpente, une feuille dans chaque creux
            stem = np.abs(t - .42 * np.sin(q * math.pi)) - .10; f = np.minimum(*[((q - c) / .30) ** 2 + ((t - s_ * .30) / .26) ** 2 - 1 for c, s_ in ((.5, -1), (-.5, 1))]) * .28; z = np.minimum(stem, np.minimum(f, np.hypot(q / .5, t + 0) * .9 - .0 + .5))
        elif motif == "losange":
            z = np.minimum(np.abs(np.abs(q) * 1.15 + np.abs(t) - .78) - .10, np.hypot(q * 1.1, t) - .24); z = np.minimum(z, np.hypot((1 - np.abs(q)) * 1.1, np.abs(t) - .55) - .15)
        elif motif == "galon":      # ruban plein, percé de losanges
            z = np.maximum(np.abs(t) - .86, .40 - (np.abs(q) * 1.5 + np.abs(t)))
        else:      # corde
            z = np.abs(((s / (w * .9) + t * .6) % 1) - .5) * 1.6 - .52
        ink = (1 - smooth(z, -.04, .06)) * m; rule = (1 - smooth(line, .06, .11)) * m; ink = np.maximum(ink, rule)
        self.h += high * (gaussian_filter(ink, .7) - .55 * gaussian_filter(m.astype(float), 1.0)); self.gold = np.maximum(self.gold, gold * ink); self.grime += .55 * m * (1 - ink); return ink

    def couture(self, d, pitch=.0062, w=.0018, run=None, high=.0008, gold=0.0):
        """Fil : des points inclinés le long de la ligne d = 0, l'étoffe pincée dessous."""
        s = (self.v if run is None else run); q = (s / pitch) % 1 - .5; self.h -= high * 1.1 * np.exp(-(d / (w * 2.2)) ** 2)
        pt = np.clip(1 - (q / .36) ** 2 - ((d - q * w * .9) / w) ** 2, 0, 1) ** .5; self.h += high * 1.7 * pt; self.gold = np.maximum(self.gold, gold * (pt > .2)); self.grime += .35 * np.exp(-(d / (w * 2)) ** 2) * (pt < .2)

    def brode(self, image, size, step, high=.0009, row=.5, keep=1.0, flip=False):
        """Sème un motif brodé au fil d'or. `image` : 0 à 1."""
        uu, vv = self.P[..., 0], self.P[..., 1]; b = np.floor(vv / step[1]); uu = uu + b * row * step[0]; x = (uu / step[0]) % 1 - .5; y = (vv / step[1]) % 1 - .5; n = image.shape[0]
        px = x * step[0] / size + .5; py = .5 - (y * step[1] / size); q = map_coordinates(image, [np.clip(py, 0, 1) * (n - 1), np.clip(px, 0, 1) * (n - 1)], order=1) * ((px > 0) & (px < 1) & (py > 0) & (py < 1)) * keep
        self.fil(q, high)

    def blason(self, image, center, size):
        """Brode l'emblème sur la poitrine et le dos."""
        x, y = self.P[..., 0] - center[0], self.P[..., 1] - center[1]; n = image.shape[0]; x = np.where(self.N[..., 2] < 0, -x, x)
        q = map_coordinates(image, [np.clip(.5 - y / size / 2, 0, 1) * (n - 1), np.clip(.5 + x / size / 2, 0, 1) * (n - 1)], order=1) * (np.abs(x) < size) * (np.abs(y) < size); self.fil(q, .0014); return q

    def fil(self, q, high=.0009):
        """Point de satin : des fils serrés, en biais, bombés au milieu."""
        q = q * self.ok; soft = np.clip(gaussian_filter(q, .0016 * self.dens) * 1.5, 0, 1); th = np.sin((self.u * .55 + self.v) * 2 * math.pi / .0024)
        self.h += high * soft * q + .00012 * th * q; self.gold = np.maximum(self.gold, smooth(q, .35, .6)); self.grime += .30 * np.clip(gaussian_filter(q, .0022 * self.dens) - q, 0, 1)

    def plis(self, deep, size, fall=7.0, seed=0, where=1.0, slant=.0):
        """Plis d'étoffe qui tombent : des crêtes longues, pincées par endroits, qui naissent et meurent."""
        P = self.P + seed * .37; P = P + np.stack([P[..., 1] * slant, 0 * P[..., 1], 0 * P[..., 1]], -1); n = G(P, size, (1, fall, 1)) + .35 * G(P, size * .5, (1, fall * .7, 1)); r = np.exp(-(n / .50) ** 2) - .5
        self.h += deep * where * r * smooth(G(P + 1.7, size * 4, (1, 1.6, 1)), -1.0, 1.0)

    def fronces(self, d, reach, deep, pitch):
        """Étoffe serrée : de courts plis perpendiculaires à la ligne d = 0."""
        q = self.u / pitch + .5 * G(self.P, pitch * 3); self.h += deep * np.exp(-np.abs(d) / reach) * (np.abs(np.sin(q * math.pi)) ** .7 - .6) * smooth(G(self.P + .9, pitch * 4), -1.2, .6)


def _islands(p):
    """Faces reliées par les mêmes coins d'UV."""
    top = {}; par = list(range(len(p.F)))
    def find(i):
        while par[i] != i:
            par[i] = par[par[i]]; i = par[i]
        return i
    for i, (f, uv) in enumerate(zip(p.F, p.UV)):
        for a, c in zip(f, uv):
            k = (a, round(c[0], 4), round(c[1], 4))
            if k in top:
                par[find(i)] = find(top[k])
            else:
                top[k] = i
    out = {}
    for i in range(len(p.F)):
        out.setdefault(find(i), []).append(i)
    return list(out.values())


def _pack(boxes, size):
    """Range des rectangles (mètres) sur des étagères : cherche la plus forte densité qui tient."""
    order = sorted(range(len(boxes)), key=lambda i: -boxes[i][1])
    def place(d):
        sky = [(0, 0, size)]; pos = [None] * len(boxes)      # ligne d'horizon : (x, y, largeur)
        for i in order:
            w, h = math.ceil(boxes[i][0] * d) + 2 * PAD, math.ceil(boxes[i][1] * d) + 2 * PAD; best = None
            for k in range(len(sky)):
                x = sky[k][0]; y = 0; j, left = k, w
                if x + w > size:
                    break
                while left > 0:
                    y = max(y, sky[j][1]); left -= sky[j][2]; j += 1
                if y + h <= size and (best is None or y + h < best[0]):
                    best = (y + h, x, y)
            if best is None:
                return None
            _, x, y = best; pos[i] = (x + PAD, y + PAD); new = []
            for a, b, c in sky:
                if a + c <= x or a >= x + w:
                    new.append((a, b, c)); continue
                if a < x:
                    new.append((a, b, x - a))
                if a + c > x + w:
                    new.append((x + w, b, a + c - x - w))
            new.append((x, y + h, w)); new.sort(); sky = [new[0]]
            for s in new[1:]:
                if s[1] == sky[-1][1]:
                    sky[-1] = (sky[-1][0], s[1], sky[-1][2] + s[2])
                else:
                    sky.append(s)
        return pos
    lo, hi = 50.0, 4000.0
    for _ in range(18):
        mid = (lo * hi) ** .5
        if place(mid):
            lo = mid
        else:
            hi = mid
    return lo, place(lo)


def ciseler(parts, name, recipe, size=2048, weight=None, rays=20, body=None):
    """Déplie, sculpte, cuit. Ajoute p.UV3 à chaque pièce ; un coin sans détail pointe sur la pastille neutre en bas à droite."""
    jobs, boxes = [], [(.02, .02)]; neutral = None
    for p in parts:
        p.UV3 = [[None] * len(f) for f in p.F]
        if p.mat.startswith(PLAIN) or p.mat.startswith("emblem"):
            continue
        for isl in _islands(p):
            uv = np.array([c for i in isl for c in p.UV[i]]); w, h = np.ptp(uv[:, 0]), np.ptp(uv[:, 1]); inner = getattr(p, "inner", 10 ** 9) <= min(p.F[isl[0]])
            if min(w, h) < .012 or w * h < .0006 or len(isl) < 6 or (min(w, h) < .035 and max(w, h) > .45) or p.mat == "brass":
                continue
            k = (.30 if inner else .45 if p.mat.startswith("mail") else 1.0) * (weight(p) if weight else 1.0)
            if k <= 0:
                continue
            jobs.append((p, isl, uv.min(0), k, inner)); boxes.append((w * k, h * k))
    dens, pos = _pack(boxes, size); print("densité", round(dens), "points par mètre,", len(jobs), "îlots")
    relief = np.zeros((size, size, 2)); mask = np.zeros((size, size, 4)); mask[..., 0] = 1; mask[..., 1] = .5; full = np.zeros((size, size), bool); nx, ny = pos[0]; neutral = ((nx + .01 * dens) / size, (ny + .01 * dens) / size)
    V = np.concatenate([p.V for p in parts]); F, o = [], 0
    for p in parts:
        F += [[i + o for i in f] for f in p.F]; o += len(p.V)
    tree = BVHTree.FromPolygons([Vector(map(float, v)) for v in V], F); Pm = np.zeros((size, size, 3), np.float32); Nm = np.zeros((size, size, 3), np.float32)
    for (p, isl, org, k, inner), (x0, y0) in zip(jobs, pos[1:]):
        d = dens * k; vn = p.vertex_normals(); uv = np.array([c for i in isl for c in p.UV[i]]); w, h = np.ceil((uv.max(0) - org) * d).astype(int) + 1
        P = np.zeros((h, w, 3)); N = np.zeros((h, w, 3)); ok = np.zeros((h, w), bool)
        for i in isl:
            f, c = p.F[i], (np.array(p.UV[i]) - org) * d
            p.UV3[i] = [((x0 + q[0]) / size, (y0 + (h - 1) - q[1]) / size) for q in c]
            for a in range(1, len(f) - 1):
                T = c[[0, a, a + 1]]; I = [f[0], f[a], f[a + 1]]; lo = np.floor(T.min(0) - 1).astype(int).clip(0); hi = np.ceil(T.max(0) + 1).astype(int); xs, ys = np.arange(lo[0], min(hi[0], w - 1) + 1), np.arange(lo[1], min(hi[1], h - 1) + 1)
                if not len(xs) or not len(ys):
                    continue
                X_, Y_ = np.meshgrid(xs, ys); M = np.array([[T[1][0] - T[0][0], T[2][0] - T[0][0]], [T[1][1] - T[0][1], T[2][1] - T[0][1]]]); det = np.linalg.det(M)
                if abs(det) < 1e-9:
                    continue
                q = np.linalg.solve(M, np.stack([X_.ravel() - T[0][0], Y_.ravel() - T[0][1]])); b = np.stack([1 - q[0] - q[1], q[0], q[1]], 1); tol = .6 / max(1.0, np.sqrt(abs(det))); g = (b > -tol).all(1)
                ii = (h - 1 - Y_.ravel()[g], X_.ravel()[g]); P[ii] = b[g] @ p.V[I]; N[ii] = b[g] @ vn[I]; ok[ii] = True
        if not ok.any():
            continue
        # Le dehors prend la valeur du point le plus proche : ni couture ni fausse pente.
        near = distance_transform_edt(~ok, return_distances=False, return_indices=True); P, N = P[tuple(near)], N[tuple(near)]
        U, W_ = np.meshgrid(org[0] + np.arange(w) / d, org[1] + (h - 1 - np.arange(h)) / d)
        left, right = P[:, 0], P[:, -1]; ring = bool(np.median(np.linalg.norm(left - right, axis=1)) < .012 and (uv[:, 0].max() - org[0]) > .05)
        s = Ilot(p, p.mat, getattr(p, "tag", ""), P, N, U, W_, ok, ring, d); s.inner = inner; s.b = body
        recipe(s)
        if not inner and w * h > 20000:
            print("  ", s.tag, s.mat, w, h, "manchon" if ring else "")
        H = s.h; mode = "wrap" if ring else "nearest"; gy = np.zeros_like(H); gx = np.zeros_like(H); gx[:, 1:-1] = (H[:, 2:] - H[:, :-2]) * d / 2; gy[1:-1] = -(H[2:] - H[:-2]) * d / 2
        cav = (gaussian_filter(H, (.0030 * d, .0030 * d), mode=("nearest", mode)) - H) * 900 + (gaussian_filter(H, (.0100 * d, .0100 * d), mode=("nearest", mode)) - H) * 260
        sl = (slice(y0 - 3, y0 + h + 3), slice(x0 - 3, x0 + w + 3)); big = np.pad(ok, 3); fr = ~full[sl]
        put = lambda A: np.pad(A, ((3, 3), (3, 3)) + ((0, 0),) * (A.ndim - 2), mode="edge")
        relief[sl][fr] = put(np.stack([gx, gy], 2))[fr]
        ao = np.clip(1 - np.clip(cav, 0, .75) - s.dark, .1, 1); ed = np.clip(.5 + np.clip(-cav, 0, 1) * .42 + s.wear * .45 - np.clip(cav, 0, 1) * .5, 0, 1)
        mask[sl][fr] = put(np.stack([ao, ed, np.clip(s.grime + np.clip(cav, 0, 1) * .5, 0, 1), np.clip(s.gold, 0, 1)], 2))[fr]
        Pm[y0:y0 + h, x0:x0 + w] = P; Nm[y0:y0 + h, x0:x0 + w] = N; full[y0:y0 + h, x0:x0 + w] |= ok
    for p in parts:
        p.UV3 = [[neutral if c is None else c for c in f] for f in p.UV3]
    # Ombre de contact vraie : des rayons lancés depuis un point sur seize.
    st = 4; ys, xs = np.where(full[::st, ::st]); rng = np.random.default_rng(1); D = rng.normal(size=(rays, 3)); D /= np.linalg.norm(D, axis=1)[:, None]; occ = np.ones(full[::st, ::st].shape); got = full[::st, ::st].copy()
    for y, x in zip(ys, xs):
        n = Nm[y * st, x * st].astype(float); n /= np.linalg.norm(n) + 1e-9; o = Vector(tuple(Pm[y * st, x * st].astype(float) + n * .003)); s_ = 0.0
        for q in D:
            e = q + n * 1.02; e /= np.linalg.norm(e) + 1e-9; hit = tree.ray_cast(o, Vector(tuple(e)), .16)
            s_ += 1 if hit[0] is None else min(1, hit[3] / .16) ** .7
        occ[y, x] = s_ / rays
    near = distance_transform_edt(~got, return_distances=False, return_indices=True); occ = occ[tuple(near)]; wgt = gaussian_filter(got.astype(float), .9) + 1e-6; occ = np.where(got, gaussian_filter(np.where(got, occ, 0), .9) / wgt, occ)
    occ = np.asarray(Image.fromarray(occ.astype(np.float32)).resize((size, size), Image.BILINEAR)); mask[..., 0] *= np.clip(.12 + occ * 1.0, 0, 1)
    n = np.dstack([-relief[..., 0], -relief[..., 1], np.ones((size, size))]); n /= np.linalg.norm(n, axis=2)[..., None]
    Image.fromarray(((n * .5 + .5) * 255 + .5).astype(np.uint8)).save(OUT + name + "_cisele_relief.png"); Image.fromarray((mask * 255 + .5).astype(np.uint8), "RGBA").save(OUT + name + "_cisele_masque.png")
    print("remplissage", round(full.mean(), 2))


# --- recettes -------------------------------------------------------------------

def motif(name):
    """Emblème réduit, pour les semis brodés."""
    a = np.asarray(Image.open(OUT + "embleme_%s.png" % name).split()[-1].filter(ImageFilter.MedianFilter(9)).resize((200, 200), Image.LANCZOS), float) / 255; return a


def chevalier(s, seme="couronne"):
    """Le chevalier de Valbrume : acier martelé et gravé, drap brodé de couronnes, cuir cousu."""
    m, seed = s.mat, abs(hash((s.tag, round(float(s.P[s.ok].mean(0)[0]), 2), round(float(s.P[s.ok].mean(0)[1]), 2)))) % 9973 if False else int(abs(s.P[s.ok].sum()) * 10) % 9973
    if s.inner:
        s.plis(.0010, .05) if m.startswith("cloth") else s.marteler(.03, .0003, 5); return
    if m == "steel":
        w, t = s.turn(), s.v1 - s.v0; small = min(w, t) < .05
        s.marteler(.019, .00014, 1); s.rayures(1.0); s.bosses(1 if small else 4, seed); s.entailles(1 if small else 5, seed + 1)
        s.grime += .8 * smooth(G(s.P, .045) + .6 * G(s.P, .013), 1.3, 2.4)
        if s.tag == "great_helm":
            a = np.arctan2(s.P[..., 0], s.P[..., 2] - s.P[s.ok][:, 2].mean()); y = s.P[..., 1]; y0, y1 = y[s.ok].min(), y[s.ok].max()
            s.bande(y - y0, .008, .030, "rinceau"); back = np.abs(a) > 1.35
            for c in np.linspace(1.55, 2.95, 6):      # cannelures sur la nuque
                s.ride((np.abs(a) - c) * .11, .0045, .0016 * smooth(y, y0 + .045, y0 + .07) * smooth(-y, -y1 + .050, -y1 + .075) * back)
            s.h -= .0011 * np.exp(-((y - (y1 - .048)) / .0012) ** 2); s.grime += .9 * np.exp(-((y - (y1 - .048)) / .003) ** 2)      # joint de la calotte
            for c in np.linspace(-math.pi, math.pi, 25)[:-1]:
                d = np.hypot((((a - c + math.pi) % (2 * math.pi)) - math.pi) * .11, y - (y1 - .040)) / .0036; s.h += .0017 * np.sqrt(np.clip(1 - d * d, 0, 1)); s.grime += .6 * np.exp(-((d - 1.35) / .4) ** 2)
            run = smooth(G(s.P, .012, (1, 9, 1)), .6, 1.8) * smooth(-y, -(y0 + .17), -(y0 + .05)); s.grime += .9 * run * (np.abs(a) < 1.1)      # coulures de rouille sous les trous
            s.entailles(6, 77, (.03, .09), .0011, .0015)
        elif not small:
            e = s.e; s.bande(e, .0065, .0185 if t > .09 else .0145, "rinceau" if t > .09 else "corde"); s.ride(e - .0035, .0022, .0009)
            if t > .09:      # grandes plaques : arête médiane et deux cannelures
                c = s.u0 + w / 2 if not s.ring else None
                front = s.P[..., 0] - s.P[s.ok][:, 0].mean(); zf = s.P[..., 2] > s.P[s.ok][:, 2].mean(); fade = smooth(e, .020, .045)
                for q, hi in ((0, .0022), (.016, -.0011), (-.016, -.0011)):
                    s.ride(front - q, .0050, hi * fade * zf)
            if not s.ring:
                n = max(2, int(w / .045))
                for i in range(n):
                    s.rivet(s.u0 + w * (i + .5) / n, s.v0 + t - .0035 if t < .09 else s.v0 + .026, .0034, .0017, 1.0)
        else:
            s.ride(s.e - .003, .0018, .0006)
    elif m.startswith("mail"):
        s.plis(.0016, .050, 2.0); s.grime += .5 * smooth(G(s.P, .05), .2, 1.6)
    elif m.startswith("cloth"):
        big = s.tag in ("cape", "skirt"); mid = lambda p: np.abs(p[:, 0]) < .006
        if not big or s.tag == "skirt":
            s._bord(mid)      # le raccord du mi-parti n'est pas un ourlet
        y = s.P[..., 1]; d = s.e
        if big:
            s.plis(.0052, .060, 8.0, 1, slant=.06); s.plis(.0015, .022, 6.0, 2, slant=-.10)
        else:
            s.plis(.0030, .050, 2.6, 1, slant=.5); s.plis(.0026, .045, 2.6, 2, slant=-.5); s.fronces(y - y[s.ok].min(), .045, .0034, .028)
        b = (.010, .040) if s.tag == "cape" else (.008, .030) if big else (.0065, .0200); keep = smooth(d, b[1] + .012, b[1] + .016)
        ink = s.bande(d, b[0], b[1], "losange" if s.tag == "cape" else "galon", 0.0, 0.0); s.fil(ink, .0008); s.couture(d - .0045, .0058, .0012, run=s.run)
        if s.tag == "cape":
            s.brode(motif(seme), .046, (.105, .125), .0010, keep=keep)
        elif not big:
            s.blason(motif(seme), (0, s.b.p("spine.003")[1] + .07 * s.b.p("head")[1] / 1.6), .105)
            s.h += .0012 * smooth(np.abs(s.P[..., 0]), .0, .0030); s.couture(np.abs(s.P[..., 0]) - .0062, .0062, .0011)
        s.grime += .45 * smooth(G(s.P, .07), .6, 1.8)
    elif m.startswith("leather"):
        s.plis(.0008, .020, 1.0, 4); s.plis(.0005, .012, 1.0, 5); s.grime += .4 * smooth(G(s.P, .03), .3, 1.6)
        if s.v1 - s.v0 > .030 and s.tag not in ("hands", "knight"):
            s.couture(s.e - .0055, .0060, .0013, run=s.run); s.h -= .0007 * np.exp(-((s.e - .0105) / .0010) ** 2)


RECIPES = {"chevalier": chevalier}
