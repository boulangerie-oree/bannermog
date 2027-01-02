"""Chênes et hêtres entièrement fabriqués ici : la ramure pousse vers la lumière, les feuilles sont dessinées une à une.
Usage : ~/bl/bin/python tools/build_oaks.py"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.spatial import cKDTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_trees import save, unit, OUT

CELL, UP = 512, 3


def leaf_shape(lobed):
    """Contour d'une feuille, pied en 0, pointe en 1 (demi-largeur le long de la nervure)."""
    f = np.linspace(0, 1, 29)
    w = np.sin(np.pi * f ** (1.25 if lobed else .85)) ** .8 * (.30 if lobed else .33)
    if lobed:
        w = w * (.74 + .34 * np.cos(f * 2 * np.pi * 3.6 + .6)) + .012
    return f, w


def sheet(name, seed, lobed, count, size, dark, light):
    rng = np.random.default_rng(seed)
    full, rel = np.zeros((2 * CELL, 2 * CELL, 4)), np.zeros((2 * CELL, 2 * CELL, 3)) + [.5, .5, 1]
    S = CELL * UP
    f, w = leaf_shape(lobed)
    for k in range(4):
        co, no, al = Image.new("RGB", (S, S)), Image.new("RGB", (S, S), (128, 128, 255)), Image.new("L", (S, S))
        dc, dn, da = ImageDraw.Draw(co), ImageDraw.Draw(no), ImageDraw.Draw(al)
        ink = lambda c: tuple(int(v) for v in np.clip(c, 0, 255))
        # Brindilles : une tige et ses fourches.
        twigs = []
        for i in range(13):
            a = np.array([.5, .99]) if i == 0 else twigs[0][int(rng.uniform(.12, .75) * 18)]
            s = 0 if i == 0 else (1 if i % 2 else -1)
            d = unit(np.array([s * rng.uniform(.6, 1.1), -1.0]))
            L = .84 if i == 0 else rng.uniform(.30, .50)
            pts = [a]
            for j in range(18):
                d = unit(d + rng.normal(0, .09, 2) + [0, -.02])
                pts.append(pts[-1] + d * L / 18)
            twigs.append(pts)
        for i, pts in enumerate(twigs):
            for j in range(18):
                q = [tuple(pts[j] * S), tuple(pts[j + 1] * S)]
                wd = max(3, int((11 if i == 0 else 6) * (1 - j / 22)))
                dc.line(q, fill=(70, 55, 38), width=wd)
                da.line(q, fill=255, width=wd)
        for i in range(count):
            z = i / count                      # de l'arrière vers l'avant
            pts = twigs[0 if rng.random() < .28 else rng.integers(1, 13)]
            j = int(np.clip(rng.beta(1.6, 1.0) * 18, 1, 18))
            t = unit(pts[j] - pts[j - 1])
            a = np.arctan2(t[1], t[0]) + rng.normal(0, .85)
            L = size * rng.uniform(.72, 1.2)
            sq = rng.uniform(.45, 1.0)          # feuille vue plus ou moins de biais
            d, n = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)])
            bend = rng.normal(0, .10)
            o = pts[j] + rng.normal(0, .012, 2)
            mid = o + d * (f * L)[:, None] + n * (bend * L * f ** 2)[:, None]
            tone = (dark + (light - dark) * np.clip(.15 + .6 * z + rng.normal(0, .16), 0, 1)) * (1 + np.array([.10, .0, -.06]) * rng.normal())
            tilt = rng.normal(0, .35, 2)
            for s in (-1, 1):
                edge = mid + n * (s * w * L * sq)[:, None]
                poly = [tuple(p * S) for p in np.concatenate([mid, edge[::-1]])]
                dc.polygon(poly, fill=ink(tone * (1.06 if s > 0 else .88)))
                da.polygon(poly, fill=255)
                v = unit(np.array([tilt[0] + n[0] * s * .32, -(tilt[1] + n[1] * s * .32), 1.0]))
                dn.polygon(poly, fill=ink((v * .5 + .5) * 255))
            dc.line([tuple(p * S) for p in mid], fill=ink(tone * 1.28 + 10), width=UP)
            for c in range(4, 24, 4):
                for s in (-1, 1):
                    e = mid[min(c + 4, 28)] + n * s * w[min(c + 2, 28)] * L * sq * .8
                    dc.line([tuple(mid[c] * S), tuple(e * S)], fill=ink(tone * 1.14 + 4), width=max(1, UP - 1))
        small = lambda im: np.asarray(im.resize((CELL, CELL), Image.BOX), float) / 255
        a = small(al)
        c = small(co) / np.maximum(a, 1e-3)[..., None]
        mean = (c * a[..., None]).sum((0, 1)) / a.sum()
        box = np.s_[(k // 2) * CELL:(k // 2 + 1) * CELL, (k % 2) * CELL:(k % 2 + 1) * CELL]
        full[box] = np.dstack([np.where(a[..., None] > .05, c, mean), np.clip(a * 1.2, 0, 1)])
        rel[box] = small(no)
        print("  rameau", k, "couvre", round(float(a.mean()), 2))
    img = lambda m: Image.fromarray(np.uint8(np.clip(m, 0, 1) * 255))
    img(full).save(OUT + f"textures/{name}.png")
    img(rel).save(OUT + f"textures/{name}_relief.jpg", quality=90)


def grow(rng, clear, center, size, lobes, points, wild=False):
    """Colonisation de l'espace : chaque bourgeon pousse vers les points de lumière les plus proches."""
    balls = [(np.array(center), np.array(size))]
    for i in range(lobes):
        a = i * 2.4 + rng.uniform(-.3, .3)
        up = rng.uniform(-.35, .55)
        balls.append((np.array(center) + np.array([np.cos(a), up, np.sin(a)]) * np.array(size) * .74, np.array(size) * rng.uniform(.36, .52)))
    if wild:
        # Arbre de futaie : une cime en plusieurs têtes, des étages séparés, et quelques branches basses.
        balls = [(np.array(center) + [0, size[1] * .25, 0], np.array(size) * [.62, .75, .62])]
        for i in range(lobes):
            a = i * 2.4 + rng.uniform(-.5, .5)
            f = (i + .5) / lobes
            y = center[1] - size[1] * 1.05 + 2.0 * size[1] * f
            out = size[0] * (1.05 - .75 * f ** 1.6) * rng.uniform(.75, 1.15)
            balls.append((np.array([np.cos(a) * out, y, np.sin(a) * out]), np.array(size) * [.40, .24, .40] * rng.uniform(.75, 1.2)))
    light = []
    while len(light) < points:
        c, s = balls[0] if rng.random() < (.16 if wild else .35) else balls[rng.integers(len(balls))]
        light.append(c + unit(rng.normal(size=3)) * s * rng.uniform(.45, 1) ** .5)
    light = np.array(light)
    step = .36
    P, par = [np.zeros(3)], [-1]
    d = np.array([0, 1.0, 0])
    while P[-1][1] < clear:
        d = unit(d + rng.normal(0, .06, 3) * [1, 0, 1] + [0, .12, 0])
        P.append(P[-1] + d * step)
        par.append(len(P) - 2)
    for _ in range(90):
        dist, near = cKDTree(np.array(P)).query(light)
        light = light[dist > .60]
        dist, near = dist[dist > .60], near[dist > .60]
        if not len(light):
            break
        new = []
        for i in np.unique(near):
            to = light[near == i] - P[i]
            g = unit(unit(to).mean(0) + rng.normal(0, .12, 3) + [0, .10, 0])
            q = P[i] + g * step
            new.append((q, i))
        for q, i in new:
            if np.linalg.norm(np.array(P[-400:]) - q, axis=1).min() > .12:
                P.append(q)
                par.append(int(i))
    return np.array(P), np.array(par)


def oak(name, leaf, bark, seed, clear, center, size, lobes, points, base, card, extra, wild=False):
    rng = np.random.default_rng(seed)
    P, par = grow(rng, clear, center, size, lobes, points, wild)
    n = len(P)
    kids = np.bincount(par[1:], minlength=n)
    R = np.zeros(n)
    for i in range(n - 1, 0, -1):
        if kids[i] == 0:
            R[i] = .013
        R[par[i]] = (R[par[i]] ** 2.35 + R[i] ** 2.35) ** (1 / 2.35)
    R *= base / R[1]
    R[0] = R[1]
    mid = np.array(center)
    reach = np.linalg.norm((P - mid) / size, axis=1)
    bottom, top = mid[1] - size[1], mid[1] + size[1]

    # Bouquets : au bout de chaque brindille, et le long des rameaux fins du pourtour.
    spots = [i for i in range(n) if kids[i] == 0]
    thin = [i for i in range(n) if kids[i] > 0 and R[i] < .06 and P[i][1] > clear]
    spots += list(rng.choice(thin, min(len(thin), extra), replace=False))

    def leaves(chosen, big):
        V, N, T, C, W = [], [], [], [], []
        for i in chosen:
            s = P[i]
            up = unit(unit(s - P[par[i]]) * .8 + unit((s - mid) * [1, .7, 1]) * .8 + [0, .25, 0] + rng.normal(0, .25, 3))
            flat = unit(np.cross(up, unit(rng.normal(size=3))))
            h, k = card * big * rng.uniform(.8, 1.25), rng.integers(4)
            o = s + up * h * .55
            deep = np.clip(reach[i], .35, 1.1)
            own = rng.uniform(.68, 1.22)
            for side in (flat, np.cross(flat, up)):
                for x, y in [(0, 0), (1, 0), (1, 1), (0, 0), (1, 1), (0, 1)]:
                    p = o + ((2 * x - 1) * side + (2 * y - 1) * up) * h
                    V.append(p)
                    N.append(unit((p - mid) * [1, 1.1, 1] + [0, .3 * size[1], 0]))
                    T.append(((k % 2 + x) * .5, (k // 2 + 1 - y) * .5))
                    C.append([own * (.34 + .60 * deep) * (.70 + .32 * np.clip((p[1] - bottom) / (top - bottom), 0, 1))] * 3)
                    W.append((.3 + .7 * y * deep, 0))
        return [np.array(a, float) for a in (V, N, T, C, W)]

    def wood(least, sides_of, jump):
        V, N, T, C, W = [], [], [], [], []
        frame = {}
        heavy = np.zeros(n, int) - 1
        for i in range(1, n):
            p = par[i]
            if heavy[p] < 0 or R[i] > R[heavy[p]]:
                heavy[p] = i
        for start in range(1, n):
            p = par[start]
            if p > 0 and heavy[p] == start or R[start] < least:
                continue
            # Une branche : on suit toujours la plus grosse suite.
            chain, i = [p, start], start
            while heavy[i] >= 0 and R[heavy[i]] >= least:
                i = heavy[i]
                chain.append(i)
            keep = chain[:1] + chain[1:-1][::jump] + chain[-1:]
            sides = sides_of(R[start])
            ref = np.array([1.0, 0, 0])
            rings = []
            run = 0
            for j, q in enumerate(keep):
                a, b = P[keep[max(j - 1, 0)]], P[keep[min(j + 1, len(keep) - 1)]]
                t = unit(b - a)
                ref = unit(ref - t * ref.dot(t))
                bi = np.cross(t, ref)
                r = min(R[q], R[start] * 1.25) if j == 0 and start > 1 else R[q]
                if j:
                    run += np.linalg.norm(P[q] - P[keep[j - 1]])
                ring = []
                for s in range(sides + 1):
                    an = 2 * np.pi * s / sides
                    d = ref * np.cos(an) + bi * np.sin(an)
                    flare = 1 + (.85 * np.exp(-P[q][1] * 2.6) * (1 + .45 * np.sin(an * 5 + seed)) if start == 1 else 0)
                    ring.append((P[q] + d * r * flare - ([0, .15, 0] if q == 0 else 0), d, (s / sides * max(1, round(r * 6)), run * .5), [.50 + .38 * min(1, P[q][1] / 1.5) - .15 * np.clip((P[q][1] - clear) / 3, 0, 1)] * 3, (min(1, .03 / max(r, .03)) * .6, 0)))
                rings.append(ring)
            for A, B in zip(rings[:-1], rings[1:]):
                for s in range(sides):
                    for v in (A[s], B[s + 1], A[s + 1], A[s], B[s], B[s + 1]):
                        for arr, x in zip((V, N, T, C, W), v):
                            arr.append(x)
        return [np.array(a, float) for a in (V, N, T, C, W)]

    save(OUT + f"nature/{name}.glb", [(leaf, *leaves(spots, 1.0)), (bark, *wood(.030, lambda r: 12 if r > .2 else (7 if r > .09 else (5 if r > .045 else 3)), 2))])
    far = rng.choice(spots, int(len(spots) * .32), replace=False)
    save(OUT + f"nature/{name}_loin.glb", [(leaf, *leaves(far, 1.6)), (bark, *wood(.10, lambda r: 6 if r > .2 else 3, 4))])
    print("   nœuds", n, "bouquets", len(spots), "hauteur", round(P[:, 1].max(), 1), "largeur", round(np.ptp(P[:, 0]), 1))


if __name__ == "__main__":
    what = sys.argv[1:] or ["feuilles", "arbres"]
    if "feuilles" in what:
        sheet("rameau_chene_a", 3, True, 190, .125, np.array([30, 41, 20.]), np.array([92, 104, 48.]))
        sheet("rameau_chene_b", 6, False, 230, .10, np.array([34, 46, 22.]), np.array([104, 118, 54.]))
    if "arbres" in what:
        oak("chene_a", "rameau_chene_a", "ecorce_chene_a2", 5, 2.6, (0, 7.2, 0), (5.2, 4.0, 5.2), 7, 2200, .46, .66, 760)
        oak("chene_b", "rameau_chene_b", "ecorce_chene_b", 12, 3.4, (0, 9.2, 0), (3.9, 5.2, 3.9), 6, 1900, .36, .60, 640)
