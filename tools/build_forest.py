"""Sous-bois entièrement fabriqué ici : tapis de feuilles, fougères, souche, tronc couché, grands arbres de futaie.
Usage : ~/bl/bin/python tools/build_forest.py [litiere fougeres bois arbres]"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_trees import save, unit, OUT
from build_oaks import leaf_shape, oak, CELL, UP
from build_firs import fir

ink = lambda c: tuple(int(v) for v in np.clip(c, 0, 255))


def litter(px=1024, up=2, count=5200):
    """Feuilles mortes dessinées une à une, sur deux mètres qui se répètent sans couture."""
    rng = np.random.default_rng(11)
    S = px * up
    co, hi = Image.new("RGB", (S, S), (38, 27, 18)), Image.new("L", (S, S), 20)
    dc, dh = ImageDraw.Draw(co), ImageDraw.Draw(hi)
    tones = np.array([[88, 66, 45], [72, 54, 39], [108, 84, 56], [58, 45, 34], [92, 60, 40], [84, 72, 50]], float)
    for i in range(count):
        z = i / count
        f, w = leaf_shape(rng.random() < .55)
        L, a, sq = rng.uniform(.030, .052), rng.uniform(0, 7), rng.uniform(.55, 1)
        d, n = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)])
        o = rng.random(2)
        mid = o + d * (f * L)[:, None] + n * (rng.normal(0, .25) * L * f ** 2)[:, None]
        tone = tones[rng.integers(6)] * (.45 + .6 * z) * rng.uniform(.8, 1.2)
        h = 40 + 170 * z
        for sx in (-1, 0, 1):
            for sy in (-1, 0, 1):
                m = mid + [sx, sy]
                if m.max() < -.01 or m.min() > 1.01 or m[:, 0].min() > 1.01 or m[:, 1].min() > 1.01 or m[:, 0].max() < -.01 or m[:, 1].max() < -.01:
                    continue
                # Ombre portée sur les feuilles du dessous.
                edge = lambda s: m + n * (s * w * L * sq)[:, None]
                sh = [tuple((p + [.0022, .0026]) * S) for p in np.concatenate([edge(1), edge(-1)[::-1]])]
                dc.polygon(sh, fill=ink(tone * .30))
                for s in (-1, 1):
                    poly = [tuple(p * S) for p in np.concatenate([m, edge(s)[::-1]])]
                    dc.polygon(poly, fill=ink(tone * (1.10 if s > 0 else .84)))
                    dh.polygon(poly, fill=int(h + s * 14))
                dc.line([tuple(p * S) for p in m], fill=ink(tone * 1.35 + 8), width=up)
    co, hi = co.resize((px, px), Image.BOX), np.asarray(hi.resize((px, px), Image.BOX), float) / 255
    hi = gaussian_filter(hi, .8, mode="wrap")
    gx, gy = np.roll(hi, -1, 1) - np.roll(hi, 1, 1), np.roll(hi, -1, 0) - np.roll(hi, 1, 0)
    nrm = unit(np.dstack([-gx * 3.2, gy * 3.2, np.ones_like(hi)]))
    co.save(OUT + "textures/litiere_couleur.jpg", quality=91)
    Image.fromarray(np.uint8((nrm * .5 + .5) * 255)).save(OUT + "textures/litiere_relief.jpg", quality=90)


def pebbles(px=1024, count=2600):
    """Lit de galets roulés : des dômes posés les uns sur les autres, sur 1,6 m qui se répète sans couture."""
    rng = np.random.default_rng(23)
    hi = gaussian_filter(rng.normal(0, 1, (px, px)), 1.6, mode="wrap") * .05
    sand = gaussian_filter(rng.normal(0, 1, (px, px)), 1.0, mode="wrap")
    co = np.array([112, 98, 80.]) * (1 + .5 * sand[..., None])
    tones = np.array([[128, 124, 116], [150, 140, 122], [98, 100, 102], [142, 120, 94], [84, 82, 78], [168, 162, 150], [112, 92, 76]], float)
    vein = gaussian_filter(rng.normal(0, 1, (px, px)), 5, mode="wrap") * 12
    grain = gaussian_filter(rng.normal(0, 1, (px, px)), .8, mode="wrap")
    size = np.sort(.008 + .034 * rng.random(count) ** 3.2)
    for i in rng.permutation(count):
        r = size[i] * px / 1.6 * 1.25
        sq, a, c = rng.uniform(.58, .95), rng.uniform(0, 7), rng.integers(0, px, 2)
        R = int(r * 1.15) + 2
        y, x = np.mgrid[-R:R + 1, -R:R + 1]
        th = np.arctan2(y, x)
        u, v = (x * np.cos(a) + y * np.sin(a)) / r, (y * np.cos(a) - x * np.sin(a)) / (r * sq)
        d = (np.abs(u) ** 2.3 + np.abs(v) ** 2.3) ** (1 / 2.3) * (1 + .05 * np.sin(th * 3 + a * 9) + .03 * np.sin(th * 5 + a * 4))
        h = np.sqrt(np.clip(1 - d ** 2.4, 0, 1)) * (r / px * 9) + rng.uniform(0, .10)
        iy, ix = np.ix_((c[0] + np.arange(-R, R + 1)) % px, (c[1] + np.arange(-R, R + 1)) % px)
        on = (d < 1) & (h > hi[iy, ix])
        tone = tones[rng.integers(7)] * rng.uniform(.75, 1.15)
        px_c = tone * (1 + .10 * vein[iy, ix] * rng.uniform(.2, 1.2) + .22 * grain[iy, ix])[..., None]
        co[iy, ix] = np.where(on[..., None], px_c, co[iy, ix])
        hi[iy, ix] = np.where(on, h, hi[iy, ix])
    # Creux assombris : l'ombre entre les pierres.
    hole = np.clip((gaussian_filter(hi, 7, mode="wrap") - hi) * 5.0, 0, .72)
    co *= (1 - hole)[..., None]
    hi = gaussian_filter(hi, .8, mode="wrap")
    gx, gy = np.roll(hi, -1, 1) - np.roll(hi, 1, 1), np.roll(hi, -1, 0) - np.roll(hi, 1, 0)
    nrm = unit(np.dstack([-gx * 9, gy * 9, np.ones_like(hi)]))
    Image.fromarray(np.uint8(np.clip(co, 0, 255))).save(OUT + "textures/galets_couleur.jpg", quality=91)
    Image.fromarray(np.uint8((nrm * .5 + .5) * 255)).save(OUT + "textures/galets_relief.jpg", quality=90)


def fronds():
    """Quatre frondes de fougère aigle, folioles dentées, pied en bas."""
    rng = np.random.default_rng(7)
    full, rel = np.zeros((2 * CELL, 2 * CELL, 4)), np.zeros((2 * CELL, 2 * CELL, 3)) + [.5, .5, 1]
    S = CELL * UP
    for k in range(4):
        co, no, al = Image.new("RGB", (S, S)), Image.new("RGB", (S, S), (128, 128, 255)), Image.new("L", (S, S))
        dc, dn, da = ImageDraw.Draw(co), ImageDraw.Draw(no), ImageDraw.Draw(al)
        dark, light = [(np.array([40, 62, 24.]), np.array([96, 124, 50.])), (np.array([44, 66, 26.]), np.array([108, 128, 52.])),
                       (np.array([38, 58, 24.]), np.array([88, 116, 48.])), (np.array([92, 74, 36.]), np.array([150, 116, 58.]))][k]

        def line(a, b, w, c):
            q = [tuple(a * S), tuple(b * S)]
            dc.line(q, fill=ink(c), width=w)
            da.line(q, fill=255, width=w)
        root, bow = np.array([.5, .995]), rng.uniform(-.02, .02)
        stem = lambda f: root + np.array([bow * np.sin(f * np.pi), -.97 * f])
        for i in range(40):
            line(stem(i / 40), stem((i + 1) / 40), max(3, int(10 * (1 - i / 44))), np.array([104, 96, 48]))
        m = 21
        for i in range(m):
            f = .12 + .86 * (i / m) ** .92
            wide = .46 * min(1, (1 - f) * 1.25 + .02) * (1 if i > 1 else .86)
            for s in (-1, 1):
                a = np.radians(68 - 26 * f + rng.normal(0, 3))
                d = np.array([s * np.sin(a), -np.cos(a)])
                L = wide * rng.uniform(.9, 1.04)
                count = max(5, int(L / .0135))
                p = stem(f + .012 * s)
                tone = dark + (light - dark) * np.clip(.25 + .55 * f + rng.normal(0, .12), 0, 1)
                pts = [p]
                for j in range(count):
                    d = unit(d + [0, -.006])
                    pts.append(pts[-1] + d * L / count)
                line(pts[0], pts[-1], UP + 1, tone * 1.2)
                for j in range(count):
                    g = j / count
                    t = unit(pts[j + 1] - pts[j])
                    for q in (-1, 1):
                        side = np.array([-t[1], t[0]]) * q
                        l = .030 * (1 - .78 * g) * (1.25 - .55 * f) * rng.uniform(.9, 1.1)
                        e = unit(side + t * .35)
                        b, h = pts[j], .0062 * (1 - .4 * g)
                        poly = [tuple(v * S) for v in (b - t * h, b + e * l * .6 - t * h * .8, b + e * l, b + e * l * .6 + t * h * .8, b + t * h)]
                        dc.polygon(poly, fill=ink(tone * (1.07 if q > 0 else .88) * rng.uniform(.92, 1.08)))
                        da.polygon(poly, fill=255)
                        v = unit(np.array([side[0] * .35, -side[1] * .35, 1.0]))
                        dn.polygon(poly, fill=ink((v * .5 + .5) * 255))
        small = lambda im: np.asarray(im.resize((CELL, CELL), Image.BOX), float) / 255
        a = small(al)
        c = small(co) / np.maximum(a, 1e-3)[..., None]
        box = np.s_[(k // 2) * CELL:(k // 2 + 1) * CELL, (k % 2) * CELL:(k % 2 + 1) * CELL]
        full[box] = np.dstack([np.where(a[..., None] > .05, c, (c * a[..., None]).sum((0, 1)) / a.sum()), np.clip(a * 1.25, 0, 1)])
        rel[box] = small(no)
        print("  fronde", k, "couvre", round(float(a.mean()), 2))
    img = lambda m: Image.fromarray(np.uint8(np.clip(m, 0, 1) * 255))
    img(full).save(OUT + "textures/rameau_fougere.png")
    img(rel).save(OUT + "textures/rameau_fougere_relief.jpg", quality=90)


def heather():
    """Quatre bouquets de bruyère en fleur : tiges droites, aiguilles, clochettes roses."""
    rng = np.random.default_rng(5)
    full, rel = np.zeros((2 * CELL, 2 * CELL, 4)), np.zeros((2 * CELL, 2 * CELL, 3)) + [.5, .5, 1]
    S = CELL * UP
    for k in range(4):
        co, al = Image.new("RGB", (S, S)), Image.new("L", (S, S))
        dc, da = ImageDraw.Draw(co), ImageDraw.Draw(al)
        bloom = [.62, .50, .70, .12][k]
        for i in range(46):
            z = i / 46
            p = np.array([.5 + rng.normal(0, .13), .995])
            d = unit(np.array([(p[0] - .5) * 2.2 + rng.normal(0, .22), -1.0]))
            L = rng.uniform(.55, .93) * (1 - .5 * abs(p[0] - .5))
            n = int(L / .012)
            pink = np.array([[128, 86, 116], [146, 104, 132], [106, 66, 96]][rng.integers(3)], float) * (.55 + .55 * z)
            for j in range(n):
                f = j / n
                d = unit(d + rng.normal(0, .035, 2) + [0, -.01])
                q = p + d * L / n
                dc.line([tuple(p * S), tuple(q * S)], fill=ink(np.array([72, 52, 36]) * (.6 + .5 * z)), width=max(2, int(6 * (1 - f))))
                da.line([tuple(p * S), tuple(q * S)], fill=255, width=max(2, int(6 * (1 - f))))
                side = np.array([-d[1], d[0]])
                for s in (-1, 1):
                    if f > 1 - bloom and rng.random() < .8:
                        c, r = q + side * s * rng.uniform(.006, .014), rng.uniform(.0055, .0085) * (1.25 - .5 * f)
                        box = [(c[0] - r) * S, (c[1] - r * 1.25) * S, (c[0] + r) * S, (c[1] + r * 1.25) * S]
                        dc.ellipse(box, fill=ink(pink * rng.uniform(.75, 1.25)))
                        da.ellipse(box, fill=255)
                    else:
                        e = q + (side * s + d * .9) * rng.uniform(.010, .018)
                        dc.line([tuple(q * S), tuple(e * S)], fill=ink(np.array([66, 78, 40]) * (.55 + .6 * z) * rng.uniform(.8, 1.2)), width=UP + 1)
                        da.line([tuple(q * S), tuple(e * S)], fill=255, width=UP + 1)
                p = q
        small = lambda im: np.asarray(im.resize((CELL, CELL), Image.BOX), float) / 255
        a = small(al)
        c = small(co) / np.maximum(a, 1e-3)[..., None]
        box = np.s_[(k // 2) * CELL:(k // 2 + 1) * CELL, (k % 2) * CELL:(k % 2 + 1) * CELL]
        full[box] = np.dstack([np.where(a[..., None] > .05, c, (c * a[..., None]).sum((0, 1)) / a.sum()), np.clip(a * 1.35, 0, 1)])
    img = lambda m: Image.fromarray(np.uint8(np.clip(m, 0, 1) * 255))
    img(full).save(OUT + "textures/rameau_bruyere.png")
    img(rel).save(OUT + "textures/rameau_bruyere_relief.jpg", quality=90)


def cushion(name, count, wide, tall, seed):
    """Touffe de bruyère : cartes en couronne, plus couchées au bord."""
    rng = np.random.default_rng(seed)
    V, N, T, C, W = [], [], [], [], []
    for i in range(count):
        a, d = 2.4 * i, wide * (i / count) ** .6
        out = np.array([np.cos(a), 0, np.sin(a)])
        face = unit(np.array([np.cos(a + rng.normal(0, .8)), 0, np.sin(a + rng.normal(0, .8))]))
        side = np.cross([0, 1.0, 0], face)
        up = unit(np.array([0, 1.0, 0]) + out * (.15 + .75 * d / wide))
        h = tall * rng.uniform(.8, 1.15) * (1 - .25 * d / wide)
        k = 3 if rng.random() < .12 else rng.integers(3)
        o = out * d - [0, .03, 0]
        for x, y in [(0, 0), (1, 0), (1, 1), (0, 0), (1, 1), (0, 1)]:
            V.append(o + side * (x - .5) * h * 1.15 + up * h * y)
            N.append(unit(out * .5 * d / wide + [0, 1, 0]))
            T.append(((k % 2 + x) * .5, (k // 2 + 1 - y) * .5))
            C.append([.40 + .60 * y] * 3)
            W.append((.5 * y, 0))
    save(OUT + f"nature/{name}.glb", [("rameau_bruyere", *(np.array(a, float) for a in (V, N, T, C, W)))])


def fern(name, count, long, seed):
    """Un pied : des frondes en gerbe, pliées en gouttière, qui retombent au bout."""
    rng = np.random.default_rng(seed)
    V, N, T, C, W = [], [], [], [], []
    for i in range(count):
        a = 2.4 * i + rng.normal(0, .25)
        out, side = np.array([np.cos(a), 0, np.sin(a)]), np.array([-np.sin(a), 0, np.cos(a)])
        k = 3 if rng.random() < .10 else rng.integers(3)
        L, half = long * rng.uniform(.75, 1.15), .30 * long * rng.uniform(.9, 1.15)
        e = np.radians(rng.uniform(58, 76))
        p, pts, ups = out * .03 - [0, .03, 0], [], []
        for j in range(6):
            pts.append(p)
            d = out * np.cos(e) + np.array([0, np.sin(e), 0])
            ups.append(np.cross(d, side) * (1 if np.cross(d, side)[1] > 0 else -1))
            p = p + d * L / 5
            e -= np.radians(rng.uniform(13, 21))
        for j in range(5):
            for s in (-1, 1):
                def at(m, u):
                    f = m / 5
                    return (pts[m] + (side * s * .95 + ups[m] * .28) * half * u, unit(ups[m] + side * s * u * .35 + [0, .5, 0]),
                            ((k % 2 + .5 + .5 * s * u) * .5, (k // 2 + 1 - f * .995) * .5), [.38 + .62 * min(1, f * 1.5)] * 3, (f * 1.1, 0))
                for m, u in [(j, 0), (j, 1), (j + 1, 1), (j, 0), (j + 1, 1), (j + 1, 0)]:
                    for arr, x in zip((V, N, T, C, W), at(m, u)):
                        arr.append(x)
    save(OUT + f"nature/{name}.glb", [("rameau_fougere", *(np.array(a, float) for a in (V, N, T, C, W)))])


def noise(seed):
    """Bosses douces : quelques ondes tirées au sort."""
    rng = np.random.default_rng(seed)
    k, ph = rng.normal(0, 1, (9, 3)) * np.linspace(2, 9, 9)[:, None], rng.uniform(0, 7, 9)
    amp = 1 / np.linspace(1, 3, 9)
    return lambda p: float((np.sin(k @ p + ph) * amp).sum() / 2.2)


def grid(rows, faces, color, uv, flip=False):
    """Surface quadrillée fermée en rond : rows[i][s] = point."""
    P = np.array(rows, float)
    n, m = P.shape[:2]
    du = np.roll(P, -1, 1) - np.roll(P, 1, 1)
    dv = np.gradient(P, axis=0)
    nr = unit(np.cross(du, dv)) * (-1 if flip else 1)
    out = ([], [], [], [], [])
    for i in range(n - 1):
        for s in range(m):
            q = [(i, s), (i, s + 1), (i + 1, s + 1), (i, s), (i + 1, s + 1), (i + 1, s)]
            if not faces(P[i, s]):
                continue
            for a, b in (q if not flip else q[::-1]):
                for arr, x in zip(out, (P[a, b % m], nr[a, b % m], uv(a, b), color(P[a, b % m]), (0, 0))):
                    arr.append(x)
    return [np.array(a, float).reshape(-1, k) for a, k in zip(out, (3, 3, 2, 3, 2))]


def log(name, path, rad, bark, seed, sides=30):
    """Bois mort : écorce bosselée, mousse sur le dessus, coupe à cernes."""
    bump, moss = noise(seed), noise(seed + 50)
    path, rng = np.array(path, float), np.random.default_rng(seed)
    rows, shell, run = [], [], [0]
    ref = None
    for i, c in enumerate(path):
        t = unit(path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)])
        ref = unit(np.cross(t, [0, 0, 1.0]) if abs(t[2]) < .9 else np.cross(t, [0, 1.0, 0]))
        bi = np.cross(t, ref)
        if i:
            run.append(run[-1] + np.linalg.norm(c - path[i - 1]))
        ring, top = [], []
        for s in range(sides):
            a = 2 * np.pi * s / sides
            d = ref * np.cos(a) + bi * np.sin(a)
            r = rad(run[-1], a) * (1 + .07 * bump(c + d * .3))
            p = c + d * r
            ring.append(p)
            upright = d[1] if abs(t[1]) < .7 else .35 - 1.1 * c[1]
            top.append(p + d * (.040 * np.clip(upright * .9 + .75 * moss(p * 1.3) + .30 * moss(p * 7) - .2, -.5, .8) + rng.uniform(-.006, .006)))
        rows.append(ring)
        shell.append(top)
    flip = np.dot(np.cross(np.array(rows[0][1]) - rows[0][0], path[1] - path[0]), np.array(rows[0][0]) - path[0]) < 0
    dark = lambda p: [.62 * np.clip(.45 + p[1] * 1.6, .35, 1)] * 3
    green = lambda p: list(np.array([.010, .0125, .004]) * (.5 + (np.sin(np.round(p, 4) @ [91, 57, 73.]) * 4375.8) % 1) * np.clip(.5 + p[1] * 1.2, .4, 1))
    faces = lambda p: True
    parts = [(bark, *grid(rows, faces, dark, lambda a, b: (b / sides * 2, run[a] * .5), flip)),
             ("bete", *grid(shell, faces, green, lambda a, b: (b / sides, run[a]), flip))]
    # Coupes : cernes clairs et sombres, du bord au cœur.
    cap = ([], [], [], [], [])
    for end, c, t in [(0, path[0], unit(path[0] - path[1])), (-1, path[-1], unit(path[-1] - path[-2]))]:
        edge = np.array(rows[end])
        for i in range(9):
            f0, f1 = 1 - i / 9, 1 - (i + 1) / 9
            for s in range(sides):
                n = (s + 1) % sides
                tri = [(s, f0), (n, f0), (n, f1), (s, f0), (n, f1), (s, f1)]
                pts = [c + (edge[a] - c) * f + t * .004 * np.sin(round(f * 9) * 2 + a) for a, f in tri]
                if np.dot(np.cross(pts[1] - pts[0], pts[2] - pts[0]), t) < 0:
                    order = [0, 2, 1, 3, 5, 4]
                else:
                    order = range(6)
                for o in order:
                    tone = np.array([.052, .038, .024]) * (.62 + .30 * (round(tri[o][1] * 9) % 2) - .25 * (tri[o][1] == 1)) * (.9 + .12 * np.sin(tri[o][0] * 2.3))
                    for arr, x in zip(cap, (pts[o], t, (0, 0), tone, (0, 0))):
                        arr.append(x)
    parts.append(("bete", *(np.array(a, float) for a in cap)))
    save(OUT + f"nature/{name}.glb", parts)


if __name__ == "__main__":
    what = sys.argv[1:] or ["litiere", "galets", "fougeres", "bruyere", "bois", "arbres"]
    if "litiere" in what:
        litter()
    if "galets" in what:
        pebbles()
    if "fougeres" in what:
        fronds()
        fern("fougere_a", 11, .95, 3)
        fern("fougere_b", 7, .70, 4)
    if "bruyere" in what:
        heather()
        cushion("bruyere_a", 13, .42, .40, 1)
        cushion("bruyere_b", 8, .26, .30, 2)
    if "bois" in what:
        # Tronc de 5,6 m posé au sol, souche évasée (mêmes places que dans scripts/sim/grove.gd).
        log("tronc_couche", [(x, .20 + .03 * np.sin(x), .05 * np.sin(x * 1.3)) for x in np.linspace(-2.8, 2.8, 64)], lambda r, a: .27 - .016 * r, "ecorce_chene_a2", 3)
        log("souche", [(0, y, 0) for y in (-.12, -.04, 0, .035, .07, .11, .15, .19, .24, .28, .33, .37, .42, .46, .50)], lambda r, a: .36 + .30 * np.exp(-r * 6.5) * (1 + .55 * np.sin(a * 5)), "ecorce_chene_a2", 9, 40)
    if "arbres" in what:
        oak("futaie", "rameau_chene_b", "ecorce_chene_b", 21, 7.5, (0, 12.6, 0), (3.5, 4.4, 3.5), 5, 1500, .37, .68, 420)
        fir("sapin_haut", "rameau_sapin_a", "ecorce_sapin_a2", 19.0, 2.9, 6.2, .70, 5)
