"""Épicéas entièrement fabriqués ici : rameaux dessinés aiguille par aiguille, branches en étages qui retombent.
Usage : ~/bl/bin/python tools/build_firs.py"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_trees import save, unit, OUT

CELL, UP = 512, 3


def sheet(name, seed, dark, light):
    """Planche de quatre rameaux, pied en bas, pointe en haut."""
    rng = np.random.default_rng(seed)
    full = np.zeros((2 * CELL, 2 * CELL, 4))
    rel = np.zeros((2 * CELL, 2 * CELL, 3)) + [.5, .5, 1]
    S = CELL * UP
    for k in range(4):
        co, hi, al = Image.new("RGB", (S, S)), Image.new("L", (S, S)), Image.new("L", (S, S))
        dc, dh, da = ImageDraw.Draw(co), ImageDraw.Draw(hi), ImageDraw.Draw(al)

        def line(a, b, w, c, h):
            q = [tuple(a * S), tuple(b * S)]
            dc.line(q, fill=tuple(int(v) for v in np.clip(c, 0, 255)), width=w)
            dh.line(q, fill=int(h), width=w)
            da.line(q, fill=255, width=w)

        def twig(a, d, L, order):
            """Un brin : sa tige, puis ses aiguilles en arête, plus claires au bout."""
            n = max(4, int(L / .011))
            p, pts = a.copy(), [a.copy()]
            for i in range(n):
                d = unit(d + np.array([0, -.012]) + rng.normal(0, .02, 2))
                p = p + d * L / n
                pts.append(p.copy())
            for i in range(n):
                line(pts[i], pts[i + 1], max(2, int((4.5 - 2 * i / n) * UP / 3 * (1.4 if order == 0 else 1))), np.array([62, 46, 30]), 90)
            for i in range(n + 1):
                f = i / n
                t = unit(pts[min(i + 1, n)] - pts[max(i - 1, 0)])
                side = np.array([-t[1], t[0]])
                for s in (-1, 1, -1, 1):
                    ang = rng.uniform(.45, .95) * (1 - .45 * f)
                    q = t * np.cos(ang) + side * s * np.sin(ang)
                    l = rng.uniform(.020, .033) * (1 - .25 * f)
                    c = dark + (light - dark) * np.clip(.15 + .65 * f + rng.normal(0, .16), 0, 1)
                    o = pts[i] + t * rng.uniform(-.006, .006)
                    line(o, o + q * l, UP + 1, c, 120 + 90 * f + rng.uniform(-25, 25))

        root, tip = np.array([.5, .995]), np.array([.5, .05])
        bow = rng.uniform(-.03, .03)
        stem = lambda f: root + (tip - root) * f + np.array([bow * np.sin(f * np.pi), 0])
        m = 15
        for i in range(m):
            f = .07 + .84 * i / m
            wide = .47 * np.clip(f / .22, .35, 1) * (1 - f) ** .72 + .03
            for s in (-1, 1):
                a = np.radians(rng.uniform(46, 60)) * (1 - .25 * f)
                twig(stem(f + rng.uniform(-.015, .015)), np.array([s * np.sin(a), -np.cos(a)]), wide / np.sin(a) * rng.uniform(.82, 1.04), 1)
        twig(stem(0), np.array([0.0, -1.0]), .93, 0)
        small = lambda im: np.asarray(im.resize((CELL, CELL), Image.BOX), float) / 255
        a = small(al)
        c = small(co) / np.maximum(a, 1e-3)[..., None]
        mean = (c * a[..., None]).sum((0, 1)) / a.sum()
        c = np.where(a[..., None] > .05, c, mean)
        h = small(hi)
        gy, gx = np.gradient(h)
        n = unit(np.dstack([-gx * 2.2, gy * 2.2, np.ones_like(h)]))
        box = np.s_[(k // 2) * CELL:(k // 2 + 1) * CELL, (k % 2) * CELL:(k % 2 + 1) * CELL]
        full[box] = np.dstack([c, np.clip(a * 1.3, 0, 1)])
        rel[box] = np.where(a[..., None] > .05, n * .5 + .5, [.5, .5, 1])
        print("  rameau", k, "couvre", round(float(a.mean()), 2))
    img = lambda m: Image.fromarray(np.uint8(np.clip(m, 0, 1) * 255))
    img(full).save(OUT + f"textures/{name}.png")
    img(rel).save(OUT + f"textures/{name}_relief.jpg", quality=90)


def fir(name, leaf, bark, tall, wide, first, gap, seed, far=False):
    rng = np.random.default_rng(seed)
    V, N, T, C, W = [], [], [], [], []
    lean = lambda y: np.array([.10 * np.sin(y * .35), 0, .08 * np.sin(y * .27 + 1)])

    def quad(p, uv, tone, sway):
        """p : quatre coins pied gauche, pied droit, bout droit, bout gauche."""
        for i in (0, 1, 2, 0, 2, 3):
            q = p[i]
            V.append(q)
            N.append(unit(q * [1, 0, 1] + [0, .55 * np.hypot(q[0], q[2]) + .15, 0]))
            T.append(uv[i])
            C.append([tone[i]] * 3)
            W.append((sway[i], 0))

    y, turn = first, 0.0
    while y < tall - .35:
        t = (y - first) / (tall - first)
        R = wide * ((1 - t) ** .82) * (1 if t > .10 else .72 + 2.8 * t) + .22
        count = max(4, int(round((8 if not far else 6) * (1 - .32 * t))))
        for b in range(count):
            a = turn + 2 * np.pi * b / count + rng.normal(0, .17)
            L = R * rng.uniform(.78, 1.10)
            if rng.random() < .05 and t < .6:
                continue
            k = rng.integers(4)
            out, side = np.array([np.cos(a), 0, np.sin(a)]), np.array([-np.sin(a), 0, np.cos(a)])
            # Montante en haut de l'arbre, retombante en bas, pointe relevée.
            rise = np.radians(34 * t ** 1.3 - 14 * (1 - t) + rng.normal(0, 5))
            segs = 1 if far else 3
            pts = [lean(y) + [0, y + rng.normal(0, .10), 0]]
            for i in range(segs):
                f = (i + .5) / segs
                e = rise + (0 if far else np.radians(-16 * np.sin(f * np.pi) * (1 - t) + 13 * (f - .5)))
                pts.append(pts[-1] + (out * np.cos(e) + np.array([0, np.sin(e), 0])) * L / segs)
            half = L * .56 * rng.uniform(.9, 1.1) * (1.3 if far else 1)
            fold = np.radians(rng.uniform(22, 40))
            roll = rng.normal(0, .10)
            cell = lambda u, v: ((k % 2 + u) * .5, (k // 2 + 1 - v) * .5)
            for i in range(segs):
                f0, f1 = i / segs, (i + 1) / segs
                tone = [(.36 + .64 * f ** .7) * (.70 + .30 * t) for f in (f0, f0, f1, f1)]
                sway = [.15 + .85 * f for f in (f0, f0, f1, f1)]
                for s in (-1, 1):
                    edge = s * side * np.cos(fold) - np.array([0, np.sin(fold) + s * roll, 0])
                    quad([pts[i], pts[i] + edge * half, pts[i + 1] + edge * half, pts[i + 1]],
                         [cell(.5, f0), cell(.5 + .5 * s, f0), cell(.5 + .5 * s, f1), cell(.5, f1)], tone, sway)
                # Rideau de brindilles sous la branche.
                drop = np.array([0, -half * .62, 0]) + side * rng.normal(0, .08) * half
                quad([pts[i], pts[i] + drop, pts[i + 1] + drop, pts[i + 1]], [cell(.5, f0), cell(1, f0), cell(1, f1), cell(.5, f1)], [v * .82 for v in tone], sway)
        turn += 2.4
        y += gap * (1.0 - .58 * t) * rng.uniform(.85, 1.15) * (1.2 if far else 1)
    # Flèche.
    top = lean(tall) + [0, tall - .75, 0]
    for a in (0, 1.57):
        s = np.array([np.cos(a), 0, np.sin(a)]) * .34
        quad([top - s, top + s, top + s + [0, 1.1, 0], top - s + [0, 1.1, 0]], [(0, .5), (.5, .5), (.5, 0), (0, 0)], [.9] * 4, [.5] * 4)
    wood = ([], [], [], [], [])
    rings = [0, .18, .6, 2, tall * .35, tall * .7, tall - .3]
    sides = 6 if far else 11
    r0 = tall * .0155
    rad = lambda y, a: (r0 * (1 - .93 * y / tall) + .13 * r0 / .25 * np.exp(-y * 4.5) * (1.3 + .7 * np.sin(a * 5 + seed)))
    for lo, hi in zip(rings[:-1], rings[1:]):
        for j in range(sides):
            for q, h in [(j, lo), (j + 1, lo), (j + 1, hi), (j, lo), (j + 1, hi), (j, hi)][::-1]:
                a = q * 2 * np.pi / sides
                d = np.array([np.cos(a), 0, np.sin(a)])
                for arr, v in zip(wood, (d * rad(h, a) + lean(h) * min(1, h) + [0, h - .05, 0], d, (q / sides * 2, h * .45), [.55 + .35 * min(1, h / 1.5)] * 3, (0, 0))):
                    arr.append(v)
    save(OUT + f"nature/{name}.glb", [(leaf, *(np.array(a, float) for a in (V, N, T, C, W))), (bark, *(np.array(a, float) for a in wood))])


if __name__ == "__main__":
    sheet("rameau_sapin_a", 4, np.array([26, 39, 25.]), np.array([76, 94, 52.]))
    sheet("rameau_sapin_b", 9, np.array([29, 43, 33.]), np.array([80, 102, 70.]))
    for far in (False, True):
        fir("sapin_a" + "_loin" * far, "rameau_sapin_a", "ecorce_sapin_a2", 17.5, 3.5, 1.9, .62, 3, far)
        fir("sapin_b" + "_loin" * far, "rameau_sapin_b", "ecorce_sapin_b2", 12.0, 3.0, .75, .52, 8, far)
