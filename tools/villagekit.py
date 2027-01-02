"""Boîte à outils du village : pièces de charpente, torchis, pierre, chaume, bardeaux. Tout est modelé ici, en mètres,
Y vers le haut. Chaque matière porte le nom de sa photo (assets/textures) ; la couleur des sommets porte l'usure et l'ombre."""
import numpy as np


def unit(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)


V3 = lambda *a: np.array(a, float)
TILE = {"chene": .9, "planche": 1.6, "torchis": 2.2, "moellon": 2.1, "roseau": 2.0, "fer": .5, "toile": .3, "lin": .3, "cuir": .35, "bois": .8, "dalles": 1.5, "ardoise": .9, "or": .4, "os": 1.4, "fer_noir": .7, "bois_vif": .8, "basalte": 1.1, "bronze": .8, "vert_de_gris": 1.2}


class Model:
    def __init__(self, seed=1):
        self.rng = np.random.default_rng(seed)
        self.parts = {}
        self.stack = [(np.eye(3), np.zeros(3))]

    # --- repères -------------------------------------------------------------
    def at(self, pos, yaw=0.0, pitch=0.0, roll=0.0):
        """Sous-repère : `with m.at(...)`."""
        c, s = np.cos, np.sin
        Y = np.array([[c(yaw), 0, s(yaw)], [0, 1, 0], [-s(yaw), 0, c(yaw)]])
        X = np.array([[1, 0, 0], [0, c(pitch), -s(pitch)], [0, s(pitch), c(pitch)]])
        Z = np.array([[c(roll), -s(roll), 0], [s(roll), c(roll), 0], [0, 0, 1]])
        R, t = self.stack[-1]
        frame = (R @ Y @ X @ Z, t + R @ np.array(pos, float))
        model = self

        class Ctx:
            def __enter__(self):
                model.stack.append(frame)

            def __exit__(self, *a):
                model.stack.pop()
        return Ctx()

    def tris(self, mat, p, n, uv, col):
        """Ajoute des triangles (par coin). `uv` en mètres, `col` gris ou RVB."""
        R, t = self.stack[-1]
        p, n, uv = np.asarray(p, float).reshape(-1, 3), np.asarray(n, float).reshape(-1, 3), np.asarray(uv, float).reshape(-1, 2)
        col = np.asarray(col, float)
        col = np.repeat(col.reshape(-1, 1), 3, 1) if col.size == len(p) else np.broadcast_to(col.reshape(-1, 3), (len(p), 3))
        self.parts.setdefault(mat, []).append((p @ R.T + t, unit(n @ R.T), uv / TILE.get(mat, 1.0), col))

    def grid(self, mat, P, UV, C, flip=False, smooth=True, N=None):
        """Nappe de points P[i, j] : normales lissées, UV en mètres, couleur par point."""
        P, UV = np.asarray(P, float), np.asarray(UV, float)
        C = np.asarray(C, float)
        if C.ndim < 3:
            C = np.repeat(np.broadcast_to(C, P.shape[:2])[..., None], 3, 2)
        du, dv = np.gradient(P, axis=0), np.gradient(P, axis=1)
        if N is None:
            N = unit(np.cross(du, dv))
        if flip:
            N = -N
        a, b, c, d = np.s_[:-1, :-1], np.s_[1:, :-1], np.s_[1:, 1:], np.s_[:-1, 1:]
        # Le sens des triangles suit la normale : faces avant du bon côté.
        order = [a, c, b, a, d, c] if flip else [a, b, c, a, c, d]
        # glTF : sens trigonométrique vu de face, soit cross(du, dv) vers l'extérieur.
        pick = lambda A: np.stack([A[k] for k in order], 2).reshape(-1, A.shape[-1])
        p = pick(P)
        n = pick(N) if smooth else np.repeat(unit(np.cross(p[1::3] - p[::3], p[2::3] - p[::3])), 3, 0)
        self.tris(mat, p, n, pick(UV), pick(C))

    # --- bois ----------------------------------------------------------------
    def beam(self, a, b, w, h=None, mat="chene", up=(0, 1, 0), tone=1.0, wear=1.35, bend=.012, segs=None, taper=1.0, tint=(1, 1, 1)):
        """Poutre équarrie à la main : arêtes abattues et plus claires, faces un peu gauches."""
        a, b, h = np.array(a, float), np.array(b, float), h or w
        L = np.linalg.norm(b - a)
        z = unit(b - a)
        up = np.array(up, float)
        if abs(z @ unit(up)) > .95:
            up = V3(1, 0, 0) if abs(z[0]) < .9 else V3(0, 0, 1)
        x = unit(np.cross(up, z))
        y = np.cross(z, x)
        segs = segs or max(1, int(L / .9))
        k = min(w, h) * .16
        # Huit arêtes : quatre faces et quatre chanfreins.
        ring = np.array([(w / 2 - k, -h / 2), (w / 2, -h / 2 + k), (w / 2, h / 2 - k), (w / 2 - k, h / 2), (-w / 2 + k, h / 2), (-w / 2, h / 2 - k), (-w / 2, -h / 2 + k), (-w / 2 + k, -h / 2)])
        rng = self.rng
        rows = []
        for i in range(segs + 1):
            t = i / segs
            s = 1 + (taper - 1) * t
            off = rng.normal(size=2) * bend * (0 < i < segs)
            r = (ring * s + off) * (1 + rng.normal(size=(8, 1)) * .018)
            rows.append(a + (b - a) * t + r[:, :1] * x + r[:, 1:] * y)
        R = np.array(rows)
        girth = np.concatenate([[0], np.cumsum(np.linalg.norm(np.roll(ring, -1, 0) - ring, axis=1))])
        u0, v0 = rng.random(2) * 3
        base = tone * rng.uniform(.82, 1.1)
        t = np.linspace(0, L, segs + 1)
        for j in range(8):
            q = R[:, [j, (j + 1) % 8]]
            edge = j % 2 == 0
            c = base * (wear if edge else 1.0) * rng.uniform(.93, 1.05, (segs + 1, 2))
            uv = np.stack([np.broadcast_to(girth[[j, j + 1]] + u0, (segs + 1, 2)), np.repeat(t[:, None], 2, 1) + v0], 2)
            n = np.broadcast_to(unit(np.cross(q[-1, 0] - q[0, 0], q[0, 1] - q[0, 0])), q.shape)
            out = unit(q.mean((0, 1)) - (a + b) / 2 - ((q.mean((0, 1)) - (a + b) / 2) @ z) * z)
            f = (n[0, 0] @ out) < 0
            self.grid(mat, q, uv, np.repeat(c[..., None], 3, 2) * tint, flip=f, N=n)
        for end, sg in [(0, -1), (-1, 1)]:
            c0 = R[end].mean(0)
            for j in range(8):
                p, q = R[end][j], R[end][(j + 1) % 8]
                tri = [c0, p, q] if sg > 0 else [c0, q, p]
                if np.cross(tri[1] - tri[0], tri[2] - tri[0]) @ (z * sg) < 0:
                    tri = [tri[0], tri[2], tri[1]]
                uv = [((v - c0) @ x * .3, (v - c0) @ y * .3) for v in tri]
                self.tris(mat, tri, [z * sg] * 3, uv, np.array([base * 1.15] * 3)[:, None] * np.array(tint))

    def log(self, a, b, r, mat="chene", tone=.6, sides=8, tint=(1, 1, 1), ends=1.5, taper=.9, bend=.02):
        """Rondin ou piquet, bouts sciés clairs."""
        a, b = np.array(a, float), np.array(b, float)
        z = unit(b - a)
        x = unit(np.cross(z, V3(.3, .2, 1)))
        y = np.cross(z, x)
        L, rng = np.linalg.norm(b - a), self.rng
        n = max(2, int(L / .5) + 1)
        th = np.linspace(0, 2 * np.pi, sides + 1)
        wob = rng.normal(size=sides) * .06
        rr = r * (1 + np.append(wob, wob[0]))
        P = []
        for i in range(n):
            t = i / (n - 1)
            o = rng.normal(size=2) * bend * (0 < i < n - 1)
            P.append(a + (b - a) * t + (np.cos(th) * rr * (1 + (taper - 1) * t) + o[0])[:, None] * x + (np.sin(th) * rr * (1 + (taper - 1) * t) + o[1])[:, None] * y)
        P = np.array(P)
        uv = np.stack(np.meshgrid(th * r + rng.random() * 2, np.linspace(0, L, n) + rng.random() * 2), 2)
        N = unit(P - (a + np.linspace(0, 1, n)[:, None] * (b - a))[:, None])
        c = tone * rng.uniform(.85, 1.1) * rng.uniform(.9, 1.1, (n, sides + 1))
        c[:, -1] = c[:, 0]
        self.grid(mat, P, uv, np.repeat(c[..., None], 3, 2) * tint, N=N, flip=True)
        for row, d in [(P[0], -z), (P[-1], z)]:
            c0 = row.mean(0)
            for j in range(sides):
                tri = [c0, row[j], row[j + 1]]
                if np.cross(tri[1] - tri[0], tri[2] - tri[0]) @ d < 0:
                    tri = [c0, row[j + 1], row[j]]
                self.tris(mat, tri, [d] * 3, [((v - c0) @ x, (v - c0) @ y) for v in tri], np.array([tone * ends * .75, tone * ends, tone * ends])[:, None] * np.array(tint))

    @staticmethod
    def face_out(part):
        """Retourne les triangles qui tournent le dos à leur normale."""
        p, n, uv, c = (np.array(a) for a in part)
        t = p.reshape(-1, 3, 3)
        bad = (np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]) * n.reshape(-1, 3, 3).mean(1)).sum(1) < 0
        for a in (p, uv, c, n):
            r = a.reshape(-1, 3, a.shape[1])
            r[bad] = r[bad][:, [0, 2, 1]]
        return p, n, uv, c

    def planks(self, o, u, v, count, mat="planche", thick=.03, gap=.008, tone=1.0, ragged=.03, tint=(1, 1, 1)):
        """Rangée de planches : `o` coin, `u` largeur totale, `v` longueur des planches."""
        o, u, v = (np.array(k, float) for k in (o, u, v))
        W, nrm = np.linalg.norm(u) / count, unit(np.cross(u, v))
        for i in range(count):
            a = o + u * (i + .5) / count + unit(v) * self.rng.uniform(-ragged, ragged) + nrm * self.rng.uniform(-.004, .004)
            self.beam(a, a + v + unit(v) * self.rng.uniform(-ragged, ragged), W - gap, thick, "chene", up=nrm, tone=tone * .9, bend=.002, segs=1, tint=tint)

    # --- murs ----------------------------------------------------------------
    def wall(self, mat, o, u, v, bulge=.025, step=.35, tone=1.0, dirt=.35, frame=.14, tint=(1, 1, 1), poly=None):
        """Panneau de torchis ou de pierre, légèrement bombé, sali en bas et contre les poutres."""
        o, u, v = (np.array(k, float) for k in (o, u, v))
        lu, lv = np.linalg.norm(u), np.linalg.norm(v)
        nu, nv = max(2, int(lu / step) + 1), max(2, int(lv / step) + 1)
        s, t = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv), indexing="ij")
        n = unit(np.cross(u, v))
        ph = self.rng.random(4) * 9
        wave = np.sin(s * lu * 2.1 + ph[0]) * np.sin(t * lv * 2.7 + ph[1]) + .5 * np.sin(s * lu * 5 + ph[2]) * np.sin(t * lv * 4.3 + ph[3])
        P = o + s[..., None] * u + t[..., None] * v + (wave * bulge)[..., None] * n
        edge = np.minimum(np.minimum(s, 1 - s) * lu, np.minimum(t, 1 - t) * lv)
        shade = 1 - frame * np.exp(-edge / .12)
        foot = np.clip(1 - P[..., 1] / .9, 0, 1) * dirt
        c = (tone * shade * (1 + .05 * wave))[..., None] * np.array(tint) * (1 - foot[..., None] * np.array([.55, .62, .75]))
        uv = np.stack([s * lu + ph[0], t * lv + ph[1]], 2)
        # v vers le bas dans l'image : pierres et salissures à l'endroit.
        uv[..., 1] *= -1
        self.grid(mat, P, uv, c)

    def stones(self, center, r, h, count, y0=0.0, thick=.28, mat="roche_taillee", tone=1.0):
        """Assise circulaire de pierres taillées."""
        for i in range(count):
            a = 2 * np.pi * (i + self.rng.uniform(-.06, .06)) / count
            d = V3(np.cos(a), 0, np.sin(a))
            s = V3(-d[2], 0, d[0])
            w = 2 * np.pi * r / count - .015
            c = np.array(center) + d * (r + self.rng.uniform(-.02, .02)) + V3(0, y0 + h / 2, 0)
            self.block(c, s, V3(0, 1, 0), d, w, h - .012, thick, mat, tone * self.rng.uniform(.75, 1.15))

    def block(self, c, x, y, z, w, h, d, mat="moellon", tone=1.0):
        """Pierre : boîte aux arêtes rondes, un peu irrégulière."""
        g = np.array([-1, -.72, .72, 1])
        rng = self.rng
        off = rng.random(2) * 4
        jig = rng.normal(size=(2, 2, 2, 3)) * .035
        for ax in range(3):
            for sg in (-1, 1):
                a, b = np.meshgrid(g, g, indexing="ij")
                q = np.zeros((4, 4, 3))
                q[..., ax], q[..., (ax + 1) % 3], q[..., (ax + 2) % 3] = sg, a, b
                rim = (np.abs(a) > .9).astype(float) + (np.abs(b) > .9)
                q = q * (1 - .07 * rim[..., None])
                lerp = (q + 1) / 2
                j = 0
                for i in np.ndindex(2, 2, 2):
                    ww = np.prod([lerp[..., k] if i[k] else 1 - lerp[..., k] for k in range(3)], 0)
                    j = j + ww[..., None] * jig[i]
                q = q + j
                P = np.array(c) + q[..., :1] * np.array(x) * w / 2 + q[..., 1:2] * np.array(y) * h / 2 + q[..., 2:] * np.array(z) * d / 2
                face = np.array([x, y, z], float)[ax] * sg
                rest = q.copy()
                rest[..., ax] *= .0
                N = unit(face + .55 * ((np.abs(q[..., :1]) > .9) * (ax != 0) * np.sign(q[..., :1]) * np.array(x) + (np.abs(q[..., 1:2]) > .9) * (ax != 1) * np.sign(q[..., 1:2]) * np.array(y) + (np.abs(q[..., 2:]) > .9) * (ax != 2) * np.sign(q[..., 2:]) * np.array(z)))
                size = [w, h, d]
                uv = np.stack([a * size[(ax + 1) % 3] / 2 + off[0], b * size[(ax + 2) % 3] / 2 + off[1]], 2)
                self.grid(mat, P, uv, tone * (1 - .22 * (rim > 0)), N=N)

    # --- toits ---------------------------------------------------------------
    def thatch(self, L, D, y, slope=1.05, hip=None, hip_y=0.0, over=(.45, .5), thick=.34, step=.24, sag=.10, moss=.5):
        """Toit de chaume épais. L suivant x, D suivant z, y : haut des murs. `hip` : pente des croupes, à partir de hip_y au-dessus de l'égout."""
        lx, lz = L / 2 + over[0], D / 2 + over[1]
        nx, nz = int(2 * lx / step) + 1, int(2 * lz / step) + 1
        nz += 1 - nz % 2
        u, w = np.linspace(-1, 1, nx), np.linspace(-1, 1, nz)
        X, Z = np.meshgrid(u * lx, w * lz, indexing="ij")
        # Coins arrondis en plan.
        cx, cz = np.clip(np.abs(X) - lx + .8, 0, None), np.clip(np.abs(Z) - lz + .8, 0, None)
        pull = np.where((cx > 0) & (cz > 0), (np.maximum(cx, cz) / np.maximum(np.hypot(cx, cz), 1e-6)), 1)
        X2 = np.sign(X) * np.where((cx > 0) & (cz > 0), lx - .8 + cx * pull, np.abs(X))
        Z2 = np.sign(Z) * np.where((cx > 0) & (cz > 0), lz - .8 + cz * pull, np.abs(Z))
        X, Z = X2, Z2
        eave = y - over[1] * slope
        side = (lz - np.abs(Z)) * slope
        end = (lx - np.abs(X)) * (hip or 0) + hip_y if hip is not None else np.full_like(side, 1e3)
        k = .22
        blend = np.clip(.5 + .5 * (end - side) / k, 0, 1)
        H = end * (1 - blend) + side * blend - k * blend * (1 - blend)
        ridge = lz * slope
        H = np.where(H > ridge - .3, ridge - .3 + .3 * np.tanh((H - ridge + .3) / .3), H)   # faîte arrondi
        ph = self.rng.random(6) * 9
        lump = (np.sin(X * 1.7 + ph[0]) * np.sin(Z * 1.3 + ph[1]) + .6 * np.sin(X * 4.1 + ph[2] + Z) * np.sin(Z * 3.1 + ph[3])) * .045
        sink = -sag * np.cos(np.clip(X / lx, -1, 1) * np.pi / 2) * (H / ridge)
        Y = eave + thick + H + lump + sink
        # Bord : le chaume s'arrondit avant la coupe.
        d = np.minimum(lz - np.abs(Z), lx - np.abs(X) if hip is not None and hip_y < .3 else 9)
        Y -= .10 * np.exp(-np.clip(d, 0, None) / .12)
        P = np.stack([X, Y, Z], 2)
        on_hip = blend < .5
        along, down = np.where(on_hip, Z, X), np.where(on_hip, (lx - np.abs(X)) * np.hypot(1, hip or 1), (lz - np.abs(Z)) * np.hypot(1, slope))
        nse = np.sin(X * .9 + ph[4]) * np.sin(Z * 1.1 + ph[5]) + .5 * np.sin(X * 2.9 + Z * 2.3 + ph[2])
        green = np.clip(nse * .7 + .15 + .4 * (1 - H / ridge), 0, 1) * moss
        dark = .80 + .28 * H / ridge + .05 * np.sin(X * 7 + ph[1]) + .06 * nse
        col = dark[..., None] * (1 - green[..., None] * (1 - np.array([.60, .68, .40])))
        uv = np.stack([along + ph[0], -down + ph[1]], 2)
        self._quads_by_side("roseau", P, uv, col, on_hip, along, down, ph)
        # Tranche de chaume à l'égout et sur les rives, puis sous-face sombre.
        rim = np.concatenate([P[:, 0], P[-1, 1:], P[::-1, -1][1:], P[0, ::-1][1:]])
        mid = np.array([0, 0, 0])
        inward = unit((mid - rim) * [1, 0, 1])
        gable = np.abs(np.abs(rim[:, 0]) - lx) < .05
        cut = rim - V3(0, 1, 0) * (thick * np.where(gable & (hip is None or hip_y > .3), 1.15, 1.0))[:, None] + inward * .16
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(rim, axis=0), axis=1))])
        G = np.stack([rim, rim * .45 + cut * .55 - inward * .03, cut], 1)
        # Bouts des roseaux : la photo tournée, très contrastée par la couleur.
        t = np.array([0, .55, 1]) * thick
        uvg = np.stack([np.repeat(s[:, None], 3, 1) * 1.0, np.broadcast_to(t, (len(s), 3))], 2)
        cg = np.array([1.12, .95, .5])[None] * self.rng.uniform(.85, 1.1, (len(s), 1))
        N = unit(np.stack([-inward + [0, .5, 0], -inward, -inward - [0, .6, 0]], 1))
        self.grid("roseau", G, uvg, cg, N=N)
        under = np.stack([cut, cut * [0, 0, 0] + np.stack([cut[:, 0] * .55, np.minimum(cut[:, 1] + .9, eave + H[:, nz // 2].min() - .25), cut[:, 2] * .35], 1)], 1)
        self.grid("roseau", under, np.stack([np.repeat(s[:, None], 2, 1), np.broadcast_to([0, 1.0], (len(s), 2))], 2), np.full(under.shape[:2], .30), N=np.broadcast_to(V3(0, -1, 0), under.shape))
        # Faîtière : bande épaisse découpée en festons, tenue par des baguettes.
        half = lx - .05 if hip is None else max(.6, lx - (ridge - hip_y) / hip + .1)
        n = int(half * 2 / .16)
        xs = np.linspace(-half, half, n + 1)
        ry = lambda x, z: eave + thick + ridge - .08 - sag * np.cos(np.clip(x / lx, -1, 1) * np.pi / 2) - np.abs(z) * slope + .07
        for sg in (-1, 1):
            w_ = .62 + .10 * np.abs(np.sin(xs * np.pi / .64))
            rows = []
            for f in [0, .12, .5, 1.0]:
                zz = sg * w_ * f
                yy = ry(xs, zz) - (.10 if f == 1.0 else 0) + (0 if f else -.02) + .02 * np.sin(xs * 3 + ph[0])
                rows.append(np.stack([xs, yy, np.broadcast_to(zz, xs.shape)], 1))
            G = np.stack(rows, 1)
            uvg = np.stack([np.repeat(xs[:, None], 4, 1) + ph[3], -np.array([0, .12, .5, 1.0])[None] * w_[:, None] * 1.5], 2)
            self.grid("roseau", G, uvg, np.broadcast_to([1.0, 1.05, .98, .62], G.shape[:2]), N=np.broadcast_to(unit(V3(0, 1, sg * slope)), G.shape))
            for zf in (.2, .5):
                for i in range(0, n - 3, 4):
                    a, b = xs[i], xs[min(i + 4, n)]
                    self.beam((a, ry(a, zf) + .03, sg * zf), (b, ry(b, zf) + .03, sg * zf), .025, mat="chene", tone=.55, segs=1, bend=0)

    def _quads_by_side(self, mat, P, uv, col, on_hip, along, down, ph):
        """Comme grid, mais l'UV de chaque triangle suit une seule pente (pas d'étirement aux arêtes)."""
        N = unit(np.cross(np.gradient(P, axis=1), np.gradient(P, axis=0)))
        a, b, c, d = np.s_[:-1, :-1], np.s_[1:, :-1], np.s_[1:, 1:], np.s_[:-1, 1:]
        for order in ([a, c, b], [a, d, c]):
            k = lambda A: np.stack([A[s] for s in order], 2).reshape(-1, A.shape[-1])
            hip = np.stack([on_hip[s] for s in order], 2).sum(2).ravel() >= 2
            X, Y, Z = P[..., 0:1], P[..., 1:2], P[..., 2:3]
            uh = np.concatenate([Z + ph[0], Y * 1.25], 2)
            us = np.concatenate([X + ph[0], Y * 1.38], 2)
            u = np.where(np.repeat(hip, 3)[:, None], k(uh), k(us)) * [1, -1]
            self.tris(mat, k(P), k(N), u, k(col))

    def shingles(self, L, run, pitch, y, z0=0.0, w=.17, rows=None, tone=1.0, sides=(1, -1), moss=.35):
        """Toit de bardeaux : chaque planchette est posée une à une."""
        rows = rows or int(run / .24)
        for sg in sides:
            for r in range(rows):
                x = -L / 2 + self.rng.uniform(-.06, 0)
                f = r / rows
                while x < L / 2 - .03:
                    ww = w * self.rng.uniform(.7, 1.3)
                    t0 = run * (1 - f) + self.rng.uniform(-.02, .03)
                    t1 = max(0, t0 - run / rows * 1.55)
                    d = V3(0, -np.sin(pitch), np.cos(pitch) * sg)
                    n = V3(0, np.cos(pitch), np.sin(pitch) * sg)
                    o = V3(x + ww / 2, y, z0) + n * (.015 + self.rng.uniform(0, .012))
                    lift = self.rng.uniform(.018, .034)
                    g = moss * max(0, np.sin(x * 2.3 + r * .7 + sg) + self.rng.uniform(-.3, .3))
                    self.beam(o + d * t1, o + d * t0 + n * lift, ww - .008, .018, "chene", up=n, tone=tone * self.rng.uniform(.5, .85), bend=0, segs=1, tint=(1 - .3 * g, 1, 1 - .5 * g))
                    x += ww

    # --- volumes tournés ------------------------------------------------------
    def lathe(self, mat, profile, center=(0, 0, 0), sides=20, tone=1.0, fn=None, tint=(1, 1, 1), close=False):
        """Volume de révolution : profil (rayon, hauteur). `fn(th, h) -> (dr, ton)` ajoute du relief."""
        pr = np.array(profile, float)
        th = np.linspace(0, 2 * np.pi, sides + 1)
        R, H = np.repeat(pr[:, :1], sides + 1, 1), np.repeat(pr[:, 1:2], sides + 1, 1)
        T = np.repeat(th[None], len(pr), 0)
        c = np.full(R.shape, tone)
        if fn:
            dr, k = fn(T, H)
            R, c = R + dr, c * k
        P = np.stack([np.cos(T) * R, H, np.sin(T) * R], 2) + np.array(center)
        arc = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(pr, axis=0).T))])
        uv = np.stack([T * pr[:, 0].max(), np.repeat(arc[:, None], sides + 1, 1)], 2) + self.rng.random(2)
        d = np.gradient(pr, axis=0)
        nr = unit(np.stack([d[:, 1], -d[:, 0]], 1))
        N = np.stack([np.cos(T) * nr[:, :1], np.repeat(nr[:, 1:], sides + 1, 1), np.sin(T) * nr[:, :1]], 2)
        self.grid(mat, P, uv, np.repeat(c[..., None], 3, 2) * np.array(tint), N=N)

    def blob(self, mat, c, r, tone=1.0, tint=(1, 1, 1), squash=1.0, lump=.08, sides=10):
        """Boule irrégulière : légume, miche, sac."""
        a = np.linspace(-np.pi / 2, np.pi / 2, sides // 2 + 2)
        ph = self.rng.random(3) * 9
        self.lathe(mat, np.stack([np.cos(a) * r + 1e-4, np.sin(a) * r * squash], 1), c, sides,
                   tone * self.rng.uniform(.85, 1.1), lambda t, h: (lump * r * np.sin(t * 3 + ph[0]) * np.cos(h / r * 2 + ph[1]), .85 + .15 * np.clip(h / r, -1, 1)), tint)

    def boulder(self, c, size, tone=.9, sub=4, facets=13, moss=.6, mat="granit"):
        """Bloc de roche : sphère taillée par des plans, arêtes émoussées, grain, mousse sur le dessus."""
        g = (1 + 5 ** .5) / 2
        v = [(-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g), (0, -1, -g), (0, 1, -g), (g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1)]
        v = [np.array(a, float) / np.linalg.norm(a) for a in v]
        f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
             (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
        for _ in range(sub):
            mid, out = {}, []
            def m(a, b):
                k = (min(a, b), max(a, b))
                if k not in mid:
                    q = v[a] + v[b]
                    v.append(q / np.linalg.norm(q)); mid[k] = len(v) - 1
                return mid[k]
            for a, b, d in f:
                x, y, z = m(a, b), m(b, d), m(d, a)
                out += [(a, x, z), (b, y, x), (d, z, y), (x, y, z)]
            f = out
        D, F = np.array(v), np.array(f)
        N = self.rng.normal(size=(facets, 3)); N /= np.linalg.norm(N, axis=1)[:, None]
        cut = self.rng.uniform(.62, 1.0, facets)
        k = D @ N.T
        r = np.where(k > .05, cut / np.maximum(k, .05), 9.0)
        r = np.minimum(-np.log(np.exp(-22 * np.minimum(r, 3)).sum(1)) / 22, 1.15)   # minimum adouci : arêtes usées
        ph = self.rng.random(9) * 9
        w = lambda q, s, i: np.sin(q[:, 0] * s + ph[i]) * np.cos(q[:, 1] * s * 1.3 + ph[i + 1]) * np.sin(q[:, 2] * s * .9 + ph[i + 2] + q[:, 0] * s * .6)
        r = r * (1 + .05 * w(D, 4, 0) + .025 * w(D, 10, 3) + .012 * w(D, 23, 6))
        P = D * r[:, None] * np.array(size)
        T = P[F]
        fn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
        if (fn * T.mean(1)).sum() < 0:
            F = F[:, ::-1]; T = P[F]; fn = -fn
        nv = np.zeros_like(P)
        for i in range(3):
            np.add.at(nv, F[:, i], fn)
        nv /= np.linalg.norm(nv, axis=1)[:, None]
        edge = np.clip((r - .8) * 1.4, -.25, .35)
        green = np.clip((nv[:, 1] - .45 + .35 * w(D, 6, 2)) * 2.5, 0, 1)[:, None] * moss
        h = np.clip((P[:, 1] + c[1]) / max(size[1], .1) * 1.6, 0, 1)[:, None]
        col = (tone * (.86 + edge) * (1 + .10 * w(D, 7, 1)))[:, None] * np.array([1.0, .98, .94])
        col = (col * (1 - green) + np.array([.50, .60, .26]) * tone * green) * (.45 + .55 * h)
        keep = (T[:, :, 1] + c[1]).max(1) > -.12
        F, fn = F[keep], fn[keep]
        ax = np.abs(fn).argmax(1)
        uv = np.where((ax == 0)[:, None, None], P[F][:, :, [2, 1]], np.where((ax == 1)[:, None, None], P[F][:, :, [0, 2]], P[F][:, :, [0, 1]])) * np.array([.55, -.55])
        self.tris(mat, (P[F] + np.array(c)).reshape(-1, 3), nv[F].reshape(-1, 3), uv.reshape(-1, 2), np.clip(col, 0, 2)[F].reshape(-1, 3))

    def surfaces(self):
        """Pièces réunies par matière, au format de build_trees.save. Couleurs divisées par deux (Godot écrête à 1)."""
        out = []
        for mat, lst in self.parts.items():
            p, n, uv, c = self.face_out([np.concatenate([x[i] for x in lst]) for i in range(4)])
            out.append((mat, p, n, uv, np.clip(c ** (2.2 if mat == "lisse" else 1.7) / 2, 0, 1), np.zeros((len(p), 2))))
        return out
