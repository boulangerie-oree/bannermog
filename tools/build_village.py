"""Maisons et objets du village, entièrement modelés ici. Usage : ~/bl/bin/python tools/build_village.py [nom…]"""
import glob, os, sys
import numpy as np
from villagekit import Model, V3, unit
from build_trees import save

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "nature", "")
LIME = (1.10, 1.03, .90)
DARK = .42          # chêne noirci par les ans


def frame_wall(m, L, h, y0=0.0, bays=4, openings={}, tint=LIME, brace=(0,), rail=True, tone=DARK, side=0):
    """Pan de bois dans le plan z = 0, de x = -L/2 à L/2, tourné vers +z. openings : travée -> porte | fenetre | porte_double."""
    w = .17
    xs = np.linspace(-L / 2 + w / 2, L / 2 - w / 2, bays + 1)
    xs[1:-1] += m.rng.uniform(-.08, .08, bays - 1)
    m.wall("torchis", (-L / 2, y0, 0), (L, 0, 0), (0, h, 0), tint=tint, tone=1.0, dirt=.45 if y0 < 1.2 else .1, frame=0)
    m.beam((-L / 2 - .05, y0 + .08, .03), (L / 2 + .05, y0 + .08, .03), .16, .17, tone=tone)
    m.beam((-L / 2 - .05, y0 + h - .08, .03), (L / 2 + .05, y0 + h - .08, .03), .16, .18, tone=tone)
    mid = y0 + h * .52
    for i, x in enumerate(xs):
        m.beam((x, y0 + .1, .035), (x + m.rng.uniform(-.02, .02), y0 + h - .1, .035), .15 if 0 < i < bays else .2, .15, tone=tone, up=(0, 0, 1))
    for i in range(bays):
        a, b = xs[i], xs[i + 1]
        c, width = (a + b) / 2, b - a
        kind = openings.get(i)
        if kind == "fenetre":
            window(m, c, mid + .16, min(.78, width - .3), .82, tone)
            m.beam((a, mid - .32, .03), (b, mid - .32, .03), .11, .13, tone=tone)
        elif kind == "porte":
            door(m, c, y0 + .08, min(1.0, width - .2), 1.95, tone)
        elif kind == "porte_double":
            door(m, c, y0 + .05, width - .2, 2.15, tone, double=True)
        else:
            if rail:
                m.beam((a, mid, .03), (b, mid, .03), .11, .12, tone=tone)
            if i in brace or i - bays in brace:
                lo, hi = (a, b) if i < bays / 2 else (b, a)
                m.beam((lo + .05 * np.sign(hi - lo), y0 + .18, .028), (hi - .05 * np.sign(hi - lo), y0 + h - .18, .028), .12, .13, tone=tone, up=(0, 0, 1), bend=.03)


def window(m, x, y, w, h, tone):
    """Petite fenêtre à croisillons, volets ouverts, lueur derrière."""
    m.wall("vitre" if m.rng.random() < .35 else "carreau", (x - w / 2, y - h / 2, .045), (w, 0, 0), (0, h, 0), bulge=0, frame=.5, dirt=0, step=.2)
    for s in (-1, 1):
        m.beam((x + s * w / 2, y - h / 2 - .04, .07), (x + s * w / 2, y + h / 2 + .04, .07), .09, .12, tone=tone, up=(0, 0, 1))
        m.beam((x - w / 2 - .09, y + s * h / 2, .075), (x + w / 2 + .09, y + s * h / 2, .075), .13 if s < 0 else .09, .09, tone=tone * 1.1)
        with m.at((x + s * (w / 2 + .05), y, .10), yaw=-s * m.rng.uniform(.1, .5)):
            m.planks((0 if s > 0 else -w / 2, -h / 2, 0), (w / 2, 0, 0), (0, h, 0), 2, thick=.03, tone=.72, tint=(1.0, .97, .9))
            for yy in (-h * .3, h * .3):
                m.beam((s * .01, yy, .03), (s * (w / 2 - .02), yy, .03), .06, .025, tone=.6, segs=1)
    m.beam((x, y - h / 2, .07), (x, y + h / 2, .07), .035, tone=tone, segs=1, bend=0)
    for k in (-.17, .17):
        m.beam((x - w / 2, y + k * h / .5, .07), (x + w / 2, y + k * h / .5, .07), .03, tone=tone, segs=1, bend=0)


def door(m, x, y, w, h, tone, double=False):
    for s in (-1, 1):
        m.beam((x + s * w / 2, y, .06), (x + s * w / 2, y + h + .1, .06), .14, .15, tone=tone, up=(0, 0, 1))
    m.beam((x - w / 2 - .12, y + h + .05, .07), (x + w / 2 + .12, y + h + .05, .07), .17, .16, tone=tone)
    m.planks((x - w / 2 + .06, y + .02, .05), (w - .12, 0, 0), (0, h - .04, 0), 8 if double else 5, thick=.045, tone=.6, ragged=.006)
    for yy in (.35, h - .4):
        for s in ((-1, 1) if double else (-1,)):
            m.beam((x + s * (w / 2 - .07), y + yy, .08), (x + s * .08, y + yy, .08), .05, .012, "fer", tone=.55, segs=1, bend=0)
    m.lathe("fer", [(.045, -.008), (.06, 0), (.045, .008)], (x + w * .28, y + h * .5, .1), 10, .5)
    m.block((x, .06, .42), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), w + .35, .16, .55, "moellon", .8)


def gable(m, D, y, rise, tone, tint=LIME, hip=0.0, win=True):
    """Pignon triangulaire dans le plan z = 0 : remplissage, arbalétriers, poinçon, potelets. `hip` : hauteur rognée par la croupe."""
    top = rise - hip
    n = 9
    half = lambda f: D / 2 * (1 - f * top / rise)
    f = np.linspace(0, 1, n)
    P = np.array([[[(2 * u - 1) * half(k), y + k * top, 0] for u in np.linspace(0, 1, n)] for k in f])
    m.grid("torchis", P, P[..., :2] * [1, -1], np.array(tint)[None, None] * (.97 - .1 * f[:, None, None]) * np.ones((n, n, 1)), N=np.broadcast_to(V3(0, 0, 1), P.shape))
    for s in (-1, 1):
        m.beam((s * D / 2, y, .04), (s * half(1), y + top, .04), .17, .16, tone=tone, up=(0, 0, 1))
    m.beam((0, y, .04), (0, y + top, .04), .16, .15, tone=tone, up=(0, 0, 1))
    c = .46
    m.beam((-half(c), y + c * top, .035), (half(c), y + c * top, .035), .14, .14, tone=tone)
    for s in (-1, 1):
        for q in (.36, .68):
            x = s * D / 2 * q
            m.beam((x, y, .03), (x, y + min(c, 1 - q) * top, .03), .12, .13, tone=tone, up=(0, 0, 1))
        m.beam((s * .1, y + c * top + .05, .03), (s * half(c) * .62, y + .1, .03), .10, .12, tone=tone, up=(0, 0, 1), bend=.02)
    if win:
        window(m, .0, y + top * .70, .5, .5, tone)


def house(m, L, D, h, slope=1.05, hip=None, hip_y=0.0, base=.45, front={}, back={}, left={}, right={}, bays=4, side_bays=3, jetty=0.0, upper=0.0, chimney=None, moss=.5, tint=LIME, tone=DARK, upper_front={}, thick=.34, sag=.10):
    """Maison : soubassement de moellons, pan de bois, étage en encorbellement éventuel, toit de chaume."""
    LL, DD, y = L, D, base
    with m.at((0, 0, 0)):
        for yaw, w, d in [(0, L, D), (np.pi, L, D), (np.pi / 2, D, L), (-np.pi / 2, D, L)]:
            with m.at((0, 0, 0), yaw):
                m.wall("moellon", (-w / 2 - .06, -.25, d / 2 + .07), (w + .12, 0, 0), (0, base + .25, 0), bulge=.03, frame=0, dirt=.55, tone=.85)
                m.wall("moellon", (-w / 2 - .06, base, d / 2 + .07), (w + .12, 0, 0), (0, .02, -.14), bulge=0, frame=0, dirt=0, step=1)
    levels = [(h, L, D, front)]
    if upper:
        levels.append((upper, L + 2 * jetty, D + 2 * jetty, upper_front))
    for k, (hh, l, d, f) in enumerate(levels):
        for yaw, w, dep, op, n in [(0, l, d, f, bays), (np.pi, l, d, back if k == 0 else {1: "fenetre"}, bays), (np.pi / 2, d, l, right if k == 0 else {}, side_bays), (-np.pi / 2, d, l, left if k == 0 else {1: "fenetre"}, side_bays)]:
            with m.at((0, 0, 0), yaw):
                with m.at((0, 0, dep / 2)):
                    frame_wall(m, w, hh, y, n, op, tint, brace=(0, -1), tone=tone)
                    if k == 1:
                        # Abouts de solives sous l'encorbellement.
                        for x in np.arange(-w / 2 + .2, w / 2, .45):
                            m.beam((x, y - .07, .07), (x, y - .07, -jetty - .1), .12, .14, tone=tone * 1.1, segs=1)
        y += hh + (.02 if k == 0 else 0)
        LL, DD = l, d
    rise = DD / 2 * slope
    if hip is None or hip_y > .3:
        for yaw in (np.pi / 2, -np.pi / 2):
            with m.at((0, 0, 0), yaw):
                with m.at((0, 0, LL / 2)):
                    gable(m, DD, y, rise, tone, tint, max(0.0, rise - hip_y + .1) if hip is not None else 0.0, win=rise > 2.2)
    m.thatch(LL, DD, y, slope, hip, hip_y + (.5 * slope if hip is not None and hip_y > .3 else 0), moss=moss, thick=thick, sag=sag)
    if chimney is not None:
        x, z, top = chimney
        yy, k = 0.0, 0
        while yy < top:
            q = .17 + m.rng.uniform(-.02, .03)
            w = .95 if yy < top * .55 else .74
            for sx in (-1, 1):
                for sz in (-1, 1):
                    a = .5 + (.12 if (k + (sx > 0) + (sz > 0)) % 2 else -.12)
                    m.block((x + sx * w * .25 + (a - .5) * .4, yy + q / 2, z + sz * w * .25), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), w * .52, q - .01, w * .52, "moellon", m.rng.uniform(.6, 1.0) * (1 - .35 * (yy / top) ** 3))
            yy += q
            k += 1
        m.lathe("noir", [(.001, yy + .01), (.26, yy + .01)], (x, 0, z), 10, 1.0)


def maison_a(m):
    """Grande maison, pignon sur la place, demi-croupe."""
    house(m, 9.0, 6.2, 2.5, 1.12, hip=1.3, hip_y=1.9, front={0: "fenetre", 1: "porte", 3: "fenetre"}, back={1: "fenetre"}, right={0: "fenetre", 1: "porte"}, left={1: "fenetre"}, chimney=(-2.0, -.9, 7.0), moss=.7)


def maison_b(m):
    """Longère basse à croupes."""
    house(m, 12.5, 5.2, 2.05, 1.0, hip=1.15, hip_y=0.0, bays=7, side_bays=3, front={1: "fenetre", 2: "porte", 4: "fenetre", 6: "fenetre"}, back={2: "fenetre"}, left={}, right={1: "fenetre"}, chimney=(1.6, .2, 5.7), moss=.95, sag=.2)


def maison_c(m):
    """Petite chaumière carrée, toit presque en pyramide."""
    house(m, 5.6, 5.0, 2.0, 1.15, hip=1.45, hip_y=0.0, bays=3, side_bays=3, front={0: "fenetre", 1: "porte"}, back={}, left={1: "fenetre"}, right={1: "fenetre"}, chimney=(1.9, -2.3, 5.4), moss=.8, tint=(1.10, .96, .74))


def maison_d(m):
    """Maison à étage en encorbellement."""
    house(m, 6.6, 5.6, 2.35, 1.2, hip=None, bays=4, side_bays=3, front={0: "porte", 2: "fenetre", 3: "fenetre"}, upper_front={0: "fenetre", 2: "fenetre"}, back={1: "fenetre"}, left={1: "fenetre"}, right={0: "fenetre", 2: "porte"}, jetty=.38, upper=2.15, chimney=(-1.2, -2.0, 8.9), moss=.45, tint=(1.12, 1.06, .95), tone=.36)


def maison_e(m):
    """Maison d'angle : grand pignon, étage bas sous le toit, enduit ocre."""
    house(m, 8.0, 6.4, 2.3, 1.22, hip=1.5, hip_y=2.6, bays=5, side_bays=4, front={0: "fenetre", 2: "porte", 4: "fenetre"}, upper_front={1: "fenetre", 3: "fenetre"}, back={1: "fenetre"}, left={1: "fenetre", 2: "fenetre"}, right={1: "porte", 3: "fenetre"}, jetty=.28, upper=1.5, chimney=(1.5, -1.2, 8.8), moss=.8, tint=(1.08, .95, .76), tone=.38)


def grange(m):
    """Grange de planches à grandes portes."""
    L, D, h = 10.0, 6.6, 3.0
    for yaw, w, d in [(0, L, D), (np.pi, L, D), (np.pi / 2, D, L), (-np.pi / 2, D, L)]:
        with m.at((0, 0, 0), yaw):
            m.wall("moellon", (-w / 2 - .06, -.25, d / 2 + .05), (w + .12, 0, 0), (0, .7, 0), frame=0, dirt=.5, tone=.8)
            m.planks((-w / 2, .4, d / 2), (w, 0, 0), (0, h - .4, 0), int(w / .24), thick=.035, tone=.62)
            for x in np.linspace(-w / 2, w / 2, 5):
                m.beam((x, .3, d / 2 + .05), (x, h, d / 2 + .05), .2, .18, tone=.5, up=(0, 0, 1))
            m.beam((-w / 2, h - .05, d / 2 + .05), (w / 2, h - .05, d / 2 + .05), .2, .2, tone=.5)
            if yaw == 0:
                with m.at((0, 0, d / 2 + .05)):
                    door(m, 0, .05, 2.6, 2.5, .5, double=True)
            if abs(yaw) == np.pi / 2:
                rise = D / 2 * 1.05
                for i in range(int(D / .24)):
                    x = -D / 2 + (i + .5) * .24
                    m.beam((x, h, d / 2), (x, h + max(.05, rise - abs(x) * 1.05), d / 2), .23, .035, tone=.6, up=(0, 0, 1), segs=1, bend=0)
                m.beam((-D / 2, h, d / 2 + .05), (0, h + rise, d / 2 + .05), .18, tone=.5, up=(0, 0, 1))
                m.beam((D / 2, h, d / 2 + .05), (0, h + rise, d / 2 + .05), .18, tone=.5, up=(0, 0, 1))
    m.thatch(L, D, h, 1.05, None, moss=.6, sag=.22)


def puits(m):
    for k in range(4):
        m.stones((0, 0, 0), 1.02 - .01 * k, .23, 15, y0=-.06 + k * .23, thick=.34, mat="moellon", tone=.9)
    for i in range(15):
        a = 2 * np.pi * (i + .5) / 15
        d = V3(np.cos(a), 0, np.sin(a))
        m.block(d * 1.03 + V3(0, .90, 0), V3(-d[2], 0, d[0]), V3(0, 1, 0), d, .43, .11, .46, "moellon", m.rng.uniform(.85, 1.1))
    m.lathe("noir", [(.001, .42), (.9, .42)], sides=18)
    for s in (-1, 1):
        m.beam((s * 1.02, .9, 0), (s * 1.02, 2.35, 0), .19, tone=.62)
        m.beam((s * 1.02, 1.75, 0), (s * .55, 2.32, 0), .11, tone=.6, up=(0, 0, 1))
        m.beam((s * 1.02, 2.38, -.95), (s * 1.02, 2.38, .95), .15, tone=.6)
        for q in (-1, 1):
            m.beam((s * 1.02, 2.40, q * .95), (s * 1.02, 3.22, 0), .12, tone=.6)
    m.beam((-1.45, 3.22, 0), (1.45, 3.22, 0), .14, tone=.6)
    m.shingles(2.9, 1.38, .71, 3.32, rows=7, tone=1.05)
    m.log((-1.15, 1.62, 0), (1.35, 1.62, 0), .085, tone=.6)
    m.beam((1.35, 1.62, 0), (1.35, 1.28, .12), .05, tone=.55)
    m.log((1.35, 1.28, .12), (1.62, 1.28, .12), .028, tone=.6)
    for i in range(7):
        m.lathe("toile", [(.088, -.022), (.108, 0), (.088, .022)], (0, 0, 0), 10, .7) if False else None
    with m.at((0, 1.62, 0), roll=np.pi / 2):
        for i in range(8):
            m.lathe("toile", [(.085, -.02), (.107, 0), (.085, .02)], (0, -.16 + i * .04, 0), 10, .75, tint=(1, .85, .6))
    m.log((.1, 1.55, .09), (.1, 1.22, .09), .014, "toile", .8, 6, (1, .85, .6), bend=0)
    with m.at((.1, .90, .09)):
        seau(m)


def seau(m, r=.16, h=.30):
    n = 12
    for i in range(n):
        a = 2 * np.pi * i / n
        d = V3(np.cos(a), 0, np.sin(a))
        m.beam(d * r * .84, d * r + V3(0, h + m.rng.uniform(0, .008), 0), 2 * np.pi * r / n * 1.02, .018, tone=.75, up=d, segs=1, bend=0)
    for y, k in [(.06, .88), (.23, .98)]:
        m.lathe("fer", [(r * k + .011, y - .014), (r * k + .016, y), (r * k + .013, y + .014)], sides=18, tone=.55)
    m.lathe("noir", [(.001, .03), (r * .84, .03)], sides=10)
    th = np.linspace(0, np.pi, 9)
    for a, b in zip(th[:-1], th[1:]):
        m.log((np.cos(a) * r, h + np.sin(a) * .17 - .03, 0), (np.cos(b) * r, h + np.sin(b) * .17 - .03, 0), .008, "fer", .5, 5, bend=0, ends=.5)


def tonneau(m, r=.33, h=.86, open_=False):
    """Douelles cintrées une à une, cercles de fer."""
    n = 16
    f = np.linspace(0, 1, 7)
    rad = r * (.80 + .20 * np.sin(np.pi * f))
    for i in range(n):
        a = 2 * np.pi * i / n
        w = np.pi / n * .96
        t = m.rng.uniform(.62, .95)
        top = m.rng.uniform(-.006, .006)
        th = np.array([-w, -w * .8, w * .8, w]) + a
        k = np.array([.975, 1, 1, .975])
        P = np.stack([np.cos(th)[None] * rad[:, None] * k, np.repeat((f * (h + top))[:, None], 4, 1), np.sin(th)[None] * rad[:, None] * k], 2)
        uv = np.stack([np.repeat((th * r)[None], 7, 0) + m.rng.random(), np.repeat((f * h)[:, None], 4, 1) + m.rng.random()], 2)
        N = np.stack([np.repeat(np.cos(th)[None], 7, 0), np.zeros((7, 4)), np.repeat(np.sin(th)[None], 7, 0)], 2)
        m.grid("chene", P, uv, np.array([1.2, .95, .95, 1.2]) * t * (.72 + .28 * f[:, None]), N=N)
    for y in (.05, .22, .78, .95):
        rr = r * (.80 + .20 * np.sin(np.pi * y)) + .008
        m.lathe("fer", [(rr - .006, y * h - .024), (rr + .004, y * h - .02), (rr + .004, y * h + .02), (rr - .006, y * h + .024)], sides=24, tone=.6)
    m.lathe("chene", [(r * .80, h + .002), (r * .745, h + .002), (r * .74, h - .035)], sides=20, tone=.9)
    if not open_:
        for i in range(5):
            z = (i - 2) * .11
            q = np.sqrt(max(.01, (r * .745) ** 2 - z * z))
            m.beam((-q, h - .04, z), (q, h - .04, z), .107, .02, tone=.8, up=(0, 1, 0), segs=1, bend=0)
    else:
        m.lathe("noir", [(.001, h * .8), (r * .8, h * .8)], sides=14)


def panier(m, r=.24, h=.2, oval=1.0, fill=None):
    """Osier tressé : brins horizontaux qui passent devant et derrière les montants."""
    f = np.linspace(0, 1, 15)
    prof = [(r * (.74 + .26 * k ** .7), k * h) for k in f]
    m.lathe("chene", prof, sides=36, tone=.95, tint=(1.05, .92, .72), fn=lambda t, y: (.009 * np.sign(np.sin(t * 9)) * np.sign(np.sin(y / h * np.pi * 7)), .68 + .32 * (np.sin(t * 9) * np.sin(y / h * np.pi * 7) > 0)))
    m.lathe("chene", [(r * .97, h - .012), (r * 1.04, h + .008), (r * .97, h + .02), (r * .9, h - .01), (r * .74, .02), (.001, .02)], sides=30, tone=.75, fn=lambda t, y: (.005 * np.sin(t * 22 + y * 60), .85 + .25 * np.sin(t * 22)), tint=(1.05, .92, .72))
    if fill:
        what, n = fill
        for i in range(n):
            a, q = m.rng.uniform(0, 6.28), r * .68 * np.sqrt(m.rng.random())
            what(m, (np.cos(a) * q, h * .82 + .05 * (1 - q / r) + m.rng.uniform(0, .03), np.sin(a) * q))


def pomme(m, p):
    m.blob("lisse", p, .042, 1.0, [(.40, .065, .04), (.43, .20, .05), (.26, .28, .06)][m.rng.integers(3)], .86, .05, 14)
    p = V3(*p)
    m.beam(p + V3(0, .030, 0), p + V3(m.rng.uniform(-.012, .012), .052, m.rng.uniform(-.012, .012)), .005, .005, "chene", tone=.35, segs=1, bend=0)


def oignon(m, p):
    m.blob("lisse", p, .045, 1.0, (.40, .20, .075), .9, .05, 14)


def navet(m, p):
    m.blob("lisse", p, .055, 1.0, (.46, .37, .34), .86, .05, 14)


def vrai(c):
    """Couleur réelle (linéaire) vers la teinte attendue par la matière « bete »."""
    return np.clip(c / 2.3, 0, 1) ** (1 / 1.7)


def chou(m, p, r=.12):
    """Chou pommé : un coeur serré et des feuilles cloquées qui s'ouvrent, nervures claires."""
    rng = m.rng
    a, v = np.meshgrid(np.linspace(0, 2 * np.pi, 15), np.linspace(-.9, np.pi / 2, 8), indexing="ij")
    R = r * .74 * (1 + .03 * np.sin(a * 5 + v * 4))
    P = np.stack([np.cos(a) * np.cos(v) * R, r * .72 + np.sin(v) * R * .92, np.sin(a) * np.cos(v) * R], 2)
    swirl = np.clip(np.sin(a * 2 + v * 2.2) * 3, 0, 1)[..., None]
    m.grid("bete", P + np.array(p), np.stack([a, v], 2) * r, vrai(np.array([.30, .38, .17]) * (1 - .25 * swirl)), flip=True)
    turn = rng.uniform(0, 6)
    for k in range(9):
        ring = k // 5                       # cinq feuilles serrées, quatre étalées
        f, w = np.meshgrid(np.linspace(0, 1, 9), np.linspace(-1, 1, 11), indexing="ij")
        wide = np.sin(np.pi * np.clip(f * .60 + .12, 0, 1)) ** .7 * (.62 + .10 * ring)
        ang = turn + k * 2 * np.pi / (5 if ring == 0 else 4) + ring * .5
        # La feuille épouse le coeur, puis s'en écarte vers le bord.
        el = -1.15 + f * [2.05, 1.45][ring] + rng.normal(0, .05)
        away = [.80, .90][ring] + .012 * (k % 5) + f ** 3 * [.10, .42][ring] + (np.abs(w) ** 3) * .07
        bump = .022 * np.sin(w * 15 + k) * np.sin(f * 17) + .035 * np.sin(w * 12 + k * 2) * np.abs(w) ** 4 + .05 * f ** 5 * np.sin(w * 9 + k)
        rad = r * (away + bump)
        th = ang + w * wide * 1.5
        P = np.stack([np.cos(th) * np.cos(el) * rad, r * .74 + np.sin(el) * rad * .92, np.sin(th) * np.cos(el) * rad], 2)
        vein = np.exp(-(w / .07) ** 2) * (1 - f * .6) + .55 * np.exp(-((((f * 6 - np.abs(w) * 2.2) % 1) - .5) / .12) ** 2) * (np.abs(w) < .85)
        C = np.array([.055, .105, .045]) * (.80 + .25 * f)[..., None] + np.array([.16, .19, .10]) * np.clip(vein, 0, 1)[..., None] + np.array([.03, .035, .015]) * (np.abs(w) ** 4)[..., None]
        for flip in (False, True):
            m.grid("bete", P + np.array(p), np.stack([w, f], 2) * r, vrai(C * (.9 if flip else .75)), flip=flip)


def miche(m, p, r=.13, long=None):
    """Pain au levain : croûte brune, farine du banneton, grigne ouverte."""
    rng = m.rng
    long = rng.random() < .4 if long is None else long
    ax, az, h = (r * 1.42, r * .78, r * .80) if long else (r, r, r * .80)
    a, v = np.meshgrid(np.linspace(0, 2 * np.pi, 41), np.linspace(-.62, np.pi / 2, 26), indexing="ij")
    flat = np.cos(v) ** .72
    X, Z, Y = np.cos(a) * flat * ax, np.sin(a) * flat * az, np.maximum(np.sin(v), -.30) * h
    s1, s2 = rng.uniform(0, 6, 2)
    lump = 1 + .020 * np.sin(a * 3 + s1) + .012 * np.sin(a * 7 + v * 5 + s2)
    X, Z = X * lump, Z * lump
    grain = .5 + .25 * np.sin(X * 61 + s1) * np.sin(Z * 53 + s2) + .25 * np.sin(X * 131 + Z * 97)
    top = np.clip(np.sin(v), 0, 1)
    crust = np.array([.29, .165, .080]) + (np.array([.11, .056, .030]) - np.array([.29, .165, .080])) * np.clip(.25 + .55 * top + .35 * (grain - .5), 0, 1)[..., None]
    crust = crust * (1 - .45 * np.clip(-np.sin(v) * 3, 0, 1))[..., None]
    # Traces de farine en spirale, laissées par le panier.
    rho = np.hypot(X / ax, Z / az)
    flour = np.clip(np.sin(rho * 26 + a) * 1.6 - .1, 0, 1) * np.clip(top * 1.5, 0, 1) * (.35 + .55 * grain)
    C = crust + (np.array([.50, .42, .32]) - crust) * (.50 * flour)[..., None]
    # Grigne : une lame le long du pain, l'oreille se soulève d'un côté.
    off = Z - .10 * r * np.sin(X / ax * 2.2) - .05 * r
    along = np.clip(1.25 - (np.abs(X) / ax) ** 4 * 1.9, 0, 1) * (top > .15)
    gap = np.exp(-(off / (.15 * r)) ** 2) * along
    ear = np.exp(-((off - .19 * r) / (.075 * r)) ** 2) * along
    Y = Y - gap * .075 * r + ear * .085 * r
    C = C + (np.array([.46, .28, .12]) * (.85 + .3 * grain)[..., None] - C) * np.clip(gap * 1.25, 0, 1)[..., None]
    C = C + (np.array([.045, .020, .010]) - C) * np.clip(ear * .9, 0, 1)[..., None]
    with m.at(p, yaw=rng.uniform(0, 3)):
        P = np.stack([X, Y + .24 * h, Z], 2)
        wrap = np.concatenate([P[-2:-1], P, P[1:2]])          # normales continues au raccord
        N = -unit(np.cross(np.gradient(wrap, axis=0), np.gradient(wrap, axis=1)))[1:-1]
        N[:, -1] = [0, 1, 0]
        m.grid("bete", P, np.stack([a, v], 2) * r, vrai(C * .75), N=N)


def caisse(m, w=.62, h=.34, d=.42, fill=None):
    for s in (-1, 1):
        for k in range(3):
            y = .05 + k * h / 3
            m.beam((-w / 2, y, s * d / 2), (w / 2, y, s * d / 2), .02, h / 3 - .015, tone=.8, segs=1, bend=0)
            m.beam((s * w / 2, y, -d / 2), (s * w / 2, y, d / 2), .02, h / 3 - .015, tone=.8, segs=1, bend=0)
        for q in (-1, 1):
            m.beam((s * (w / 2 - .025), 0, q * (d / 2 - .025)), (s * (w / 2 - .025), h + .01, q * (d / 2 - .025)), .045, tone=.65, segs=1)
    m.planks((-w / 2, .03, d / 2), (w, 0, 0), (0, 0, -d), 4, thick=.02, tone=.7)
    if fill:
        what, n = fill
        for i in range(n):
            what(m, (m.rng.uniform(-w / 2 + .1, w / 2 - .1), h * .8 + m.rng.uniform(0, .05), m.rng.uniform(-d / 2 + .09, d / 2 - .09)))


def sac(m, r=.24):
    m.lathe("toile", [(.001, 0), (r * .9, .01), (r * 1.08, r * .5), (r, r * 1.3), (r * .7, r * 1.9), (r * .28, r * 2.2), (r * .22, r * 2.3), (r * .42, r * 2.55), (r * .3, r * 2.6)], sides=20, tone=1.25, tint=(1.05, .92, .70),
            fn=lambda t, h: (.018 * np.sin(t * 5 + h * 9) * (h > .02) + .012 * np.sin(t * 11) * (h > r * 1.6), .8 + .2 * np.sin(t * 5 + h * 9 + 1)))


def etal(m):
    """Étal : tréteaux, plateau, auvent de toile rayée qui pend, légumes et pains."""
    W, D = 2.9, 1.15
    for sx in (-1, 1):
        m.beam((sx * W / 2, -.1, .95), (sx * W / 2, 2.15, .95), .10, tone=.62)
        m.beam((sx * W / 2, -.1, -.75), (sx * W / 2, 2.75, -.75), .10, tone=.62)
        m.beam((sx * W / 2, 2.13, 1.05), (sx * W / 2, 2.76, -.85), .08, tone=.6)
        m.beam((sx * W / 2, 1.55, .93), (sx * (W / 2 - .5), 2.12, .93), .07, tone=.6, up=(0, 0, 1))
        for q in (-1, 1):
            m.beam((sx * 1.05, 0, q * .42), (sx * 1.0, .82, q * .12), .08, tone=.6)
    m.beam((-W / 2 - .15, 2.14, 1.0), (W / 2 + .15, 2.14, 1.0), .09, tone=.6)
    m.beam((-W / 2 - .15, 2.76, -.8), (W / 2 + .15, 2.76, -.8), .09, tone=.6)
    m.planks((-W / 2 + .12, .86, D / 2), (0, 0, -D), (W - .24, 0, 0), 5, thick=.05, tone=.8)
    nx, nz = 41, 14
    u, v = np.meshgrid(np.linspace(0, 1, nx), np.linspace(0, 1, nz), indexing="ij")
    X = (u - .5) * (W + .3)
    Z = 1.05 - v * 1.95
    bag = np.abs(np.sin(u * np.pi * 2))
    Y = 2.20 + v * .63 - .13 * np.sin(v * np.pi) * bag + .012 * np.sin(u * 40)
    stripe = (np.floor(u * 10 + 1e-6).astype(int) % 2)[..., None]
    col = np.where(stripe, np.array([1.25, 1.12, .88]), np.array([.66, .20, .12])) * (.85 + .15 * np.sin(v * 9 + u * 5))[..., None]
    P = np.stack([X, Y, Z], 2)
    uv = np.stack([X, Z], 2)
    m.grid("toile", P, uv, col, N=unit(np.cross(np.gradient(P, axis=1), np.gradient(P, axis=0))))
    vv = np.linspace(0, 1, 5)
    drop = .26 + .05 * np.abs(np.sin(np.linspace(0, 1, nx) * np.pi * 10))
    Q = np.stack([np.repeat(X[:, :1], 5, 1), Y[:, :1] - vv[None] * drop[:, None], 1.06 + .03 * np.sin(np.linspace(0, 44, nx))[:, None] * vv[None]], 2)
    m.grid("toile", Q, np.stack([Q[..., 0], Q[..., 1]], 2), np.repeat(col[:, :1], 5, 1) * .95, N=np.broadcast_to(V3(0, .2, 1), Q.shape))
    for x, z, what in [(-1.05, .2, ("p", pomme, 26, .24)), (-.5, .22, ("p", oignon, 20, .21)), (-1.0, -.3, ("p", navet, 16, .2))]:
        with m.at((x, .89, z)):
            panier(m, what[3], .15, fill=(what[1], what[2]))
    for i in range(9):
        chou(m, (.02 + (i % 3) * .24 + m.rng.uniform(-.02, .02), .98 + (.12 if i > 6 else 0), .36 - (i // 3) * .25), .12)
    for i in range(10):
        miche(m, (.82 + (i % 4) * .19 + m.rng.uniform(-.02, .02), .93 + (.10 if i > 7 else 0), .33 - (i // 4) * .27), .115)
    with m.at((-.45, .89, -.32), yaw=.3):
        m.lathe("terre_cuite", [(.001, 0), (.07, 0), (.11, .09), (.10, .17), (.055, .22), (.07, .26), (.06, .265)], sides=16, tone=1.0)
    for x in (-.9, .7):
        with m.at((x, 0, -.95)):
            sac(m, .22)


def roue(m, r=.55, spokes=10):
    """Roue dans le plan xy, moyeu suivant z."""
    n = 20
    for i in range(n):
        a, b = 2 * np.pi * i / n, 2 * np.pi * (i + 1.02) / n
        m.beam((np.cos(a) * r, np.sin(a) * r, 0), (np.cos(b) * r, np.sin(b) * r, 0), .07, .085, tone=.72, up=(np.cos(a), np.sin(a), 0), segs=1, bend=0)
        m.beam((np.cos(a) * (r + .045), np.sin(a) * (r + .045), 0), (np.cos(b) * (r + .045), np.sin(b) * (r + .045), 0), .072, .012, "fer", tone=.6, up=(np.cos(a), np.sin(a), 0), segs=1, bend=0)
    for i in range(spokes):
        a = 2 * np.pi * (i + .5) / spokes
        m.beam((np.cos(a) * .07, np.sin(a) * .07, 0), (np.cos(a) * (r - .02), np.sin(a) * (r - .02), 0), .05, .035, tone=.78, up=(0, 0, 1), segs=1, taper=.75)
    with m.at((0, 0, 0), pitch=np.pi / 2):
        m.lathe("chene", [(.001, -.17), (.055, -.17), (.075, -.12), (.10, -.05), (.10, .05), (.075, .12), (.055, .17), (.001, .17)], sides=14, tone=.7)
        for y in (-.12, .12):
            m.lathe("fer", [(.075, y - .016), (.085, y), (.075, y + .016)], sides=14, tone=.5)


def charrette(m, load=True):
    """Charrette à bras posée sur ses brancards."""
    with m.at((0, .60, 0), pitch=.0, roll=-.13):
        L, W = 1.75, .95
        for s in (-1, 1):
            m.beam((-L / 2, 0, s * W * .42), (L / 2 + 1.25, .02, s * W * .36), .085, .10, tone=.68)
            for k in range(2):
                m.beam((-L / 2, .15 + k * .17, s * (W / 2 + .05 + k * .03)), (L / 2, .15 + k * .17, s * (W / 2 + .05 + k * .03)), .03, .15, tone=.78, segs=2)
            for x in (-.75, 0, .75):
                m.beam((x, -.04, s * (W / 2 + .05)), (x, .44, s * (W / 2 + .14)), .06, .045, tone=.62, up=(0, 0, 1), segs=1)
            for k in range(2):
                m.beam((s * L / 2, .15 + k * .17, -W / 2 - .05), (s * L / 2, .15 + k * .17, W / 2 + .05), .03, .15, tone=.74, segs=1)
            with m.at((-.05, -.02, s * (W / 2 + .26))):
                roue(m)
        m.planks((-L / 2, .065, W / 2), (L, 0, 0), (0, 0, -W), 8, thick=.03, tone=.72)
        m.log((-.05, -.02, -W / 2 - .42), (-.05, -.02, W / 2 + .42), .042, tone=.55)
        m.log((L / 2 + 1.05, .03, -.45), (L / 2 + 1.05, .03, .45), .03, tone=.75)
        if load:
            a = np.linspace(0, 1, 7)
            for i in range(3):
                with m.at((-.5 + i * .5, .08, m.rng.uniform(-.12, .12)), yaw=m.rng.uniform(0, 3)):
                    sac(m, .21)


def forge(m, shelter=True):
    """Appentis ouvert : poteaux, bardeaux moussus, foyer de pierre, enclume, auge."""
    W, D = 3.8, 3.0
    if shelter:
        for sx in (-1, 1):
            m.beam((sx * W / 2, -.1, D / 2), (sx * W / 2, 2.35, D / 2), .17, tone=.6)
            m.beam((sx * W / 2, -.1, -D / 2), (sx * W / 2, 2.35, -D / 2), .17, tone=.6)
            m.beam((sx * W / 2, 2.38, -D / 2 - .2), (sx * W / 2, 2.38, D / 2 + .2), .15, tone=.6)
            for q in (-1, 1):
                m.beam((sx * W / 2, 2.4, q * (D / 2 + .2)), (sx * W / 2, 3.55, 0), .13, tone=.58)
            m.beam((sx * W / 2, 1.7, D / 2), (sx * (W / 2 - .6), 2.35, D / 2), .11, tone=.58, up=(0, 0, 1))
        for z in (-D / 2, D / 2):
            m.beam((-W / 2 - .3, 2.36, z), (W / 2 + .3, 2.36, z), .16, tone=.6)
        m.beam((-W / 2 - .3, 3.56, 0), (W / 2 + .3, 3.56, 0), .14, tone=.6)
        m.shingles(W + .7, 2.25, .66, 3.68, rows=9, tone=1.0, moss=.8)
        m.planks((-W / 2, 0, -D / 2 - .05), (W, 0, 0), (0, 2.3, 0), 16, thick=.035, tone=.55)
    # Foyer : massif de pierre, niche rougeoyante, hotte.
    for k in range(4):
        for i in range(5):
            m.block((-.75 + i * .36 + (k % 2) * .09, .1 + k * .2, -.45), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), .36, .2, .9, "moellon", m.rng.uniform(.6, .95))
    for k in range(7):
        for sx in (-1, 1):
            m.block((.0 + sx * .78, .9 + k * .19, -.62), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), .30, .18, .62, "moellon", m.rng.uniform(.5, .85))
        if k > 2:
            for i in range(3):
                m.block((-.42 + i * .42, .9 + k * .19, -.55), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), .42, .18, .6, "moellon", m.rng.uniform(.4, .75))
        m.block((0, .9 + k * .19, -.88), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 1.3, .18, .2, "moellon", .32)
    for k in range(10):
        w = .62 - .02 * k
        m.block((0, 2.25 + k * .19, -.68), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), w * 1.5, .185, w * 1.2, "moellon", m.rng.uniform(.5, .8))
    for i in range(40):
        a, q = m.rng.uniform(0, 6.28), np.sqrt(m.rng.random())
        m.blob("braise" if i % 3 else "noir", (np.cos(a) * q * .5, .86 + .10 * (1 - q), -.42 + np.sin(a) * q * .26), m.rng.uniform(.045, .075), 1.0, (1, 1, 1), .8, .3, 6)
    # Enclume sur son billot, marteau, auge.
    with m.at((.95, 0, .75)):
        m.log((0, -.05, 0), (0, .52, 0), .26, tone=.55, sides=14, taper=.95)
        m.beam((-.12, .56, 0), (.12, .56, 0), .22, .09, "fer", tone=.55, segs=1)
        m.beam((-.07, .66, 0), (.07, .66, 0), .13, .13, "fer", tone=.5, segs=1)
        m.beam((-.20, .775, 0), (.20, .775, 0), .15, .12, "fer", tone=.85, wear=1.6, segs=1, bend=0)
        m.log((.20, .785, 0), (.46, .815, 0), .065, "fer", .8, 10, taper=.15, bend=0, ends=1)
        m.log((-.10, .855, .03), (.22, .865, -.05), .014, tone=.9, sides=6, bend=0)
        m.beam((-.11, .865, -.05), (-.09, .865, .12), .05, .045, "fer", tone=.7, segs=1, bend=0)
    with m.at((-1.25, 0, .75), yaw=.15):
        # Auge de planches, l'eau à deux doigts du bord.
        for x in (-.21, .21):
            m.beam((x, .27, -.55), (x, .27, .55), .045, .36, tone=.6, segs=2, bend=.004)
        for z in (-.50, .50):
            m.beam((-.20, .27, z), (.20, .27, z), .36, .045, tone=.55, segs=1, bend=0)
            m.beam((-.24, .05, z * .8), (.24, .05, z * .8), .10, .09, tone=.5, segs=1, bend=0)
        m.beam((0, .11, -.50), (0, .11, .50), .40, .04, tone=.4, segs=1, bend=0)
        m.wall("eau", (-.19, .39, .48), (.38, 0, 0), (0, 0, -.96), bulge=0, frame=0, dirt=0)
    with m.at((-1.45, 0, -.75)):
        tonneau(m, .28, .7, True)
    for i in range(4 if shelter else 0):
        m.log((-1.1 + i * .25, 1.9, -D / 2 + .02), (-1.12 + i * .25, 1.35, -D / 2 + .05), .012, "fer", .6, 5, bend=0)


def cloture(m, L=2.6):
    """Plessis : gaulettes tressées entre des pieux."""
    n = int(L / .42) + 1
    xs = np.linspace(-L / 2, L / 2, n)
    for x in xs:
        m.log((x, -.2, 0), (x + m.rng.uniform(-.03, .03), .98 + m.rng.uniform(-.08, .12), m.rng.uniform(-.03, .03)), .026, tone=.6, sides=6)
    for k in range(13):
        y = .05 + k * .065
        sg = 1 if k % 2 else -1
        t = np.linspace(-L / 2 - .08, L / 2 + .08, n * 2 + 1)
        z = sg * .035 * np.cos((t + L / 2) / (L / (n - 1)) * np.pi)
        yy = y + m.rng.normal(size=len(t)) * .008
        tone = m.rng.uniform(.5, .85)
        for a in range(len(t) - 1):
            m.beam((t[a], yy[a], z[a]), (t[a + 1], yy[a + 1], z[a + 1]), .024, .03, tone=tone / .95, segs=1, bend=0)


def bois(m):
    """Tas de bûches fendues entre deux piquets."""
    for s in (-1, 1):
        m.log((s * 1.0, -.1, 0), (s * 1.02, 1.1, 0), .04, tone=.55)
    for r in range(8):
        for i in range(14):
            x = -.90 + i * .137 + (r % 2) * .06
            if abs(x) < .95:
                q = m.rng.uniform(.055, .07)
                m.log((x, .07 + r * .118, -.24 + m.rng.uniform(-.03, .03)), (x, .07 + r * .118, .24 + m.rng.uniform(-.03, .03)), q, tone=m.rng.uniform(.5, .75), sides=6, taper=1, bend=0, ends=2.0, tint=(1, .93, .82))


def foin(m):
    """Meule de foin autour de sa perche."""
    m.log((0, 0, 0), (0, 2.9, 0), .05, tone=.55)
    ph = m.rng.random(3) * 9
    m.lathe("roseau", [(1.25, -.05), (1.42, .35), (1.36, .9), (1.05, 1.5), (.62, 2.0), (.22, 2.4), (.06, 2.55)], sides=26, tone=.74, tint=(1.08, 1.0, .72),
            fn=lambda t, h: (.07 * np.sin(t * 4 + h * 3 + ph[0]) + .04 * np.sin(t * 9 - h * 5 + ph[1]), .78 + .2 * np.sin(t * 9 + h * 4) + .1 * (h > 1)))


def banc(m):
    m.beam((-.7, .44, 0), (.7, .44, 0), .30, .06, tone=.85, segs=2)
    for s in (-1, 1):
        for q in (-1, 1):
            m.log((s * .5, .42, q * .08), (s * .6, 0, q * .15), .03, tone=.7, sides=7)


def echelle(m):
    for s in (-1, 1):
        m.log((s * .22, 0, 0), (s * .19, 3.1, 0), .032, tone=.8, sides=7)
    for i in range(9):
        m.log((-.24, .3 + i * .32, 0), (.24, .3 + i * .32, 0), .018, tone=.85, sides=6)


def echelle_siege(m):
    """Échelle d'assaut, dix mètres : deux perches brutes, barreaux liés, crochets de fer en haut."""
    for s in (-1, 1):
        m.log((s * .36, -.15, 0), (s * .33, 5.1, .02), .058, tone=.72, sides=8)
        m.log((s * .335, 4.7, .05), (s * .29, 9.95, 0), .050, tone=.80, sides=8)
        for y in (4.78, 5.0):
            m.log((s * .335, y - .05, .025), (s * .335, y + .05, .025), .085, tone=1.3, sides=8)
        m.beam((s * .30, 9.1, -.05), (s * .30, 9.25, -.55), .05, .03, "fer", tone=.6, bend=0, segs=1)
        m.beam((s * .30, 9.25, -.55), (s * .30, 8.95, -.60), .05, .03, "fer", tone=.6, bend=0, segs=1)
    for i in range(29):
        y = .35 + i * .335
        m.log((-.42, y, .03), (.42, y + .012 * (-1) ** i, .03), .027, tone=.85 + .1 * (i % 3), sides=7)
        for s in (-1, 1):
            m.log((s * .345, y - .035, .03), (s * .345, y + .035, .03), .07, tone=1.35, sides=7)


def lanterne(m):
    """Lanterne de fer à quatre vitres, anneau en haut. L'origine est l'anneau."""
    for s in (-1, 1):
        for q in (-1, 1):
            m.beam((s * .075, -.34, q * .075), (s * .06, -.10, q * .06), .014, .014, "fer", tone=.6, bend=0, segs=1)
    m.lathe("fer", [(.001, -.02), (.02, -.025), (.05, -.06), (.10, -.10), (.10, -.115), (.001, -.115)], sides=8, tone=.55)
    m.lathe("fer", [(.001, -.335), (.10, -.335), (.10, -.36), (.03, -.38), (.001, -.385)], sides=8, tone=.55)
    m.lathe("vitre", [(.072, -.33), (.062, -.118)], sides=4, tone=1)
    m.log((0, -.03, 0), (0, .02, 0), .008, "fer", tone=.6, sides=6)


def lanterne_mat(m):
    """Mât de chêne à potence : la lanterne pend à 2 m, côté +z."""
    m.log((0, -.3, 0), (.02, 2.45, 0), .055, tone=.62, sides=9)
    m.beam((.02, 2.28, -.08), (.02, 2.32, .52), .06, .07, tone=.6)
    m.beam((.02, 1.9, .03), (.02, 2.27, .34), .045, .05, tone=.6)
    with m.at((.02, 2.26, .46)):
        lanterne(m)
    for k in range(5):
        a = k * 1.3
        m.boulder((np.cos(a) * .15, .02, np.sin(a) * .15), (.10, .08, .09), sub=1)


def pierre(m):
    m.boulder((0, 0, 0), (.17, .15, .16), sub=2)


def banniere(m):
    """Mât du recruteur, drap aux couleurs, bouclier au pied."""
    m.log((0, -.2, 0), (0, 4.2, 0), .055, tone=.65, sides=9)
    m.log((-.08, 3.95, 0), (.95, 3.95, 0), .025, tone=.7, sides=7)
    u, v = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, 1, 15), indexing="ij")
    tail = np.where(v > .8, np.abs(u - .5) * .6 * (v - .8) / .2, 0)
    P = np.stack([.06 + u * .82, 3.92 - v * 1.9 + tail * .8, .07 * np.sin(v * 5 + u * 3) * v], 2)
    c = np.where((np.abs(u - .5) > .42)[..., None], np.array([1.2, .85, .3]), np.array([.16, .26, .56])) * (1 + .25 * np.sin(v * 5 + u * 3 + 1.2))[..., None]
    m.grid("toile", P, np.stack([P[..., 0], P[..., 1]], 2), c, N=np.broadcast_to(V3(0, 0, 1), P.shape))


def cible(m):
    """Mannequin d'entraînement en paille."""
    m.log((0, -.2, 0), (0, 1.9, 0), .05, tone=.6)
    m.log((-.6, 1.38, 0), (.6, 1.38, 0), .035, tone=.65)
    m.lathe("toile", [(.001, .72), (.16, .75), (.22, 1.05), (.25, 1.35), (.12, 1.5), (.001, 1.5)], sides=14, tone=1.15, tint=(1.05, .9, .6), fn=lambda t, h: (.015 * np.sin(t * 5 + h * 20), .85 + .15 * np.sin(h * 50)))
    m.blob("toile", (0, 1.68, 0), .14, 1.15, (1.05, .9, .6), 1.15)


def moulin(m):
    """Tour de moellons qui s'affine, toit conique de bardeaux, porte et lucarnes. Les ailes sont à part."""
    rows = 30
    f = np.linspace(0, 1, 16)
    m.lathe("moellon", [(2.62 - .98 * k - .10 * np.sin(k * np.pi), k * 8.1) for k in f], sides=28, tone=.85,
            fn=lambda t, h: (.03 * np.sin(t * 7 + h * 2), .70 + .30 * np.clip(h / 1.4, 0, 1) + .08 * np.sin(t * 3 + h)))
    with m.at((0, 0, 2.30)):
        door(m, 0, .05, 1.05, 2.0, .5)
    for y, a in [(4.2, .0), (5.9, 2.2), (4.9, -2.1)]:
        r = 2.55 - .95 * y / 8.1
        with m.at((np.sin(a) * (r + .02), y, np.cos(a) * (r + .02)), yaw=a):
            window(m, 0, 0, .5, .6, .5)
    top = rows * .27
    m.lathe("chene", [(1.75, top - .05), (1.95, top + .05), (1.9, top + .18)], sides=24, tone=.5)
    _cone(m, V3(0, top + .12, 0), 2.0, 2.3, w=.22, row=.25)
    m.log((0, top + .55, 1.2), (0, top + .55, 2.75), .16, tone=.5, bend=0)


def moulin_ailes(m):
    """Quatre ailes de toile, dans le plan xy, autour de l'origine."""
    with m.at((0, 0, 0), pitch=np.pi / 2):
        m.lathe("fer", [(.001, -.2), (.2, -.2), (.24, 0), (.2, .2), (.001, .2)], sides=12, tone=.5)
    for q in range(4):
        with m.at((0, 0, 0), roll=q * np.pi / 2):
            m.beam((0, 0, 0), (0, 5.2, 0), .15, .15, tone=.55, up=(0, 0, 1), taper=.6)
            for i in range(13):
                y = 1.0 + i * .34
                m.beam((-.28, y, .02), (1.15, y, .10), .05, .035, tone=.6, segs=1, bend=0)
            for x in (-.28, .45, 1.15):
                m.beam((x, .95, .02 + .05 * (x + .28)), (x, 5.15, .02 + .05 * (x + .28)), .05, .035, tone=.6, segs=2, bend=0)
            u, v = np.meshgrid(np.linspace(0, 1, 7), np.linspace(0, 1, 13), indexing="ij")
            P = np.stack([.03 + u * 1.1, 1.0 + v * 4.1, .05 + .06 * u - .07 * np.sin(u * np.pi) * (.6 + .4 * np.sin(v * 12) ** 2)], 2)
            m.grid("toile", P, P[..., :2], (1.15 - .15 * np.sin(v * 12) ** 2)[..., None] * np.array([1.0, .93, .78]), N=np.broadcast_to(V3(0, 0, 1), P.shape))


def rocher(m):
    """Rocher moussu, à demi enterré."""
    m.boulder((0, .22, 0), (1.0, .75, .85), sub=3)
    m.boulder((.85, .04, .35), (.45, .34, .5), sub=2)
    m.boulder((-.7, .0, .6), (.36, .28, .3), sub=2)


def rocher_b(m):
    """Dalle dressée et sa voisine couchée."""
    with m.at((0, 0, 0), roll=.22):
        m.boulder((0, .55, 0), (.62, 1.25, .48), sub=3, facets=11)
    m.boulder((.95, .1, -.1), (.8, .36, .62), sub=3)
    m.boulder((-.55, .0, .55), (.3, .26, .34), sub=2)


def menhir(m):
    """Pierre levée, usée par le vent."""
    with m.at((0, 0, 0), roll=.06, pitch=.05):
        m.boulder((0, 1.10, 0), (.60, 1.62, .42), sub=4, facets=12, moss=.35)
    m.boulder((.62, .0, .30), (.30, .22, .26), sub=2)
    m.boulder((-.55, .0, -.28), (.34, .20, .30), sub=2)


def bloc(m):
    """Gros bloc bas, moussu."""
    m.boulder((0, .25, 0), (.98, .62, .80), sub=4)
    m.boulder((.9, .0, .2), (.32, .24, .3), sub=2)


def muret(m):
    """Mur de pierres sèches, écroulé aux deux bouts."""
    r = m.rng
    for k in range(5):
        x = -2.45 + k * .12 + r.uniform(0, .2)
        end = 2.45 - k * .14 - r.uniform(0, .2)
        while x < end:
            w = r.uniform(.16, .36) if r.random() < .4 else r.uniform(.34, .72)
            h = (.20 if k < 4 else .14) * r.uniform(.82, 1.12)
            m.block((x + w / 2, .08 + k * .20 + (0 if k < 4 else -.03), r.uniform(-.05, .05)), V3(1, r.uniform(-.07, .07), r.uniform(-.10, .10)), V3(r.uniform(-.10, .10), 1, r.uniform(-.09, .09)), V3(0, 0, 1),
                    w - .012, h - .006, .50 - k * .035 + (.06 if k == 4 else 0), "granit", r.uniform(.55, 1.25))
            x += w
    for s in (-1, 1):
        for i in range(4):
            m.boulder((s * r.uniform(2.2, 3.0), .03, r.uniform(-.45, .45)), (r.uniform(.12, .22), r.uniform(.09, .15), r.uniform(.12, .2)), sub=2)


def crenels(m, x0, x1, y, z, tone=.9):
    n = max(1, int((x1 - x0) / 1.5))
    for i in range(n):
        x = x0 + (i + .5) * (x1 - x0) / n
        m.block((x, y + .45, z), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), .8, .9, .45, "moellon", tone * m.rng.uniform(.85, 1.05))


def fort(m):
    """Petit château : enceinte carrée, quatre tours rondes, châtelet et donjon."""
    R, H = 13.0, 6.5
    for q in range(4):
        with m.at((0, 0, 0), yaw=q * np.pi / 2):
            if q == 0:
                for s in (-1, 1):
                    a, b = (2.0, R) if s > 0 else (-R, -2.0)
                    m.wall("moellon", (a, -1, R), (b - a, 0, 0), (0, H + 1, 0), bulge=.06, frame=0, dirt=.3, step=1.2, tone=.9)
                m.planks((-2, 0, R - .5), (4, 0, 0), (0, 4.4, 0), 9, thick=.15, tone=.5)
                m.wall("moellon", (-2, 4.4, R), (4, 0, 0), (0, H - 4.4, 0), frame=0, dirt=0, step=1.2, tone=.9)
            else:
                m.wall("moellon", (-R, -1, R), (2 * R, 0, 0), (0, H + 1, 0), bulge=.06, frame=0, dirt=.3, step=1.5, tone=.9)
            m.wall("moellon", (R, -1, R - 1.3), (-2 * R, 0, 0), (0, H + 1, 0), frame=0, dirt=0, step=3, tone=.7)
            m.wall("dalles", (-R, H, R), (2 * R, 0, 0), (0, 0, -1.3), bulge=0, frame=0, dirt=0, step=3)
            crenels(m, -R, R, H, R - .25)
            m.lathe("moellon", [(2.9, -1), (2.6, .8), (2.5, 8.4), (2.9, 8.8), (2.9, 9.6), (2.45, 9.6), (2.45, 9.0), (.01, 9.0)], (R, 0, R), 22, .92)
            for i in range(9):
                a = 2 * np.pi * i / 9
                d = V3(np.cos(a), 0, np.sin(a))
                m.block(V3(R, 9.95, R) + d * 2.67, V3(-d[2], 0, d[0]), V3(0, 1, 0), d, .95, .8, .4, "moellon", m.rng.uniform(.8, 1))
    for s in (-1, 1):
        m.lathe("moellon", [(1.8, -1), (1.6, 8), (1.85, 8.3), (1.85, 9.2), (.01, 9.2)], (s * 3.3, 0, R + .4), 18, .88)
        _cone(m, V3(s * 3.3, 9.2, R + .4), 2.2, 3.6, w=.55, row=.5)
    for yaw, in [(0,), (np.pi / 2,), (np.pi,), (-np.pi / 2,)]:
        with m.at((0, 0, -3.0), yaw):
            m.wall("moellon", (-4, 0, 4), (8, 0, 0), (0, 14, 0), bulge=.06, frame=0, dirt=.2, step=1.2, tone=.95)
            crenels(m, -4, 4, 14, 3.8, .95)
            for x, y in [(-1.8, 5), (1.8, 5), (0, 9.5)]:
                m.wall("noir", (x - .25, y, 4.08), (.5, 0, 0), (0, 1.4, 0), bulge=0, frame=0, dirt=0)
    m.wall("dalles", (-4, 14, 1), (8, 0, 0), (0, 0, -8), bulge=0, frame=0, dirt=0, step=3)
    m.log((0, 14, -3), (0, 20, -3), .1, tone=.5)
    u, v = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, 1, 6), indexing="ij")
    P = np.stack([.1 + u * 3.4, 19.8 - v * 1.8 - u * .3, -3 + .3 * np.sin(u * 6)], 2)
    m.grid("toile", P, P[..., :2], np.array([.62, .16, .10]) * (1 + .3 * np.cos(u * 6))[..., None], N=np.broadcast_to(V3(0, 0, 1), P.shape))
    with m.at((-8, 0, 4), yaw=.0):
        for z in (0,):
            m.planks((-2.5, 0, 2), (5, 0, 0), (0, 3, 0), 12, tone=.5)
            m.thatch(5, 4, 3, 1.0, 1.2, moss=.5)


def _creneaux(m, a, b, y, tone=.9):
    """Parapet crénelé de `a` à `b` (x, z), à la hauteur y : merlons percés d'une fente."""
    a, b = np.array(a, float), np.array(b, float)
    L = np.linalg.norm(b - a)
    d = (b - a) / L
    X, Z = V3(d[0], 0, d[1]), V3(-d[1], 0, d[0])
    n = max(1, round(L / 2.1))
    m.beam(V3(a[0], y + .32, a[1]), V3(b[0], y + .32, b[1]), .64, .42, "moellon", tone=tone * .9, bend=0, segs=1)
    for i in range(n):
        q = a + d * L * (i + .5) / n
        m.block((q[0], y + 1.25, q[1]), X, V3(0, 1, 0), Z, 1.25, 1.25, .42, "moellon", tone * m.rng.uniform(.85, 1.05))
        m.block((q[0], y + 1.92, q[1]), X, V3(0, 1, 0), Z, 1.36, .14, .54, "dalles", tone * .85)


def _cone(m, c, R, tall, w=.30, row=.34):
    """Toit conique de bardeaux gris posés un à un, bas de pente relevé, épi de fer au sommet."""
    rad = lambda f: R * ((1 - f) * .88 + .12 * (1 - f) ** 4)
    n = int(np.hypot(R, tall) / row)
    m.lathe("noir", [(rad(f) - .07, f * tall - .02) for f in np.linspace(0, .99, 9)] , tuple(c), 24, 1)
    m.lathe("planche", [(R * .55, .02), (R - .05, -.02), (R + .02, .05)], tuple(c), 28, .40)
    for i in range(n):
        f0, f1 = i / n, min(1, (i + 1.6) / n)
        k = max(6, int(2 * np.pi * rad(f0) / w))
        for j in range(k):
            a = 2 * np.pi * (j + .5 * (i % 2) + m.rng.uniform(-.08, .08)) / k
            d = V3(np.cos(a), 0, np.sin(a))
            p, q = c + d * (rad(f0) + .035) + V3(0, f0 * tall - m.rng.uniform(0, .05), 0), c + d * max(.02, rad(f1)) + V3(0, f1 * tall, 0)
            g = max(0, np.sin(a * 3 + i * .4) * .6 + m.rng.uniform(-.3, .4))
            m.beam(p, q, 2 * np.pi * rad(f0) / k * .95, .028, "chene", up=unit(d + V3(0, R / tall, 0)), tone=m.rng.uniform(.34, .58), segs=1, bend=0, tint=(.92 - .12 * g, .95, 1 - .35 * g))
    m.blob("fer", tuple(c + V3(0, tall + .15, 0)), .13, 1.2, (1, 1, 1), 2.2)


def _tour(m, x, z, r, h, roof=False, tone=.88, slits=3):
    """Tour ronde : pied taluté, cordon, encorbellement sur corbeaux, créneaux ou toit conique de bardeaux."""
    m.lathe("moellon", [(r * 1.28, -1.5), (r * 1.20, .2), (r * 1.06, 2.6), (r, 3.4), (r, h - 1.2)], (x, 0, z), 36, tone, fn=lambda t, y: (.05 * np.sin(t * 7 + y * 1.3), .55 + .40 * np.clip((y + .5) / 3.5, 0, 1) + .07 * np.sin(t * 5 + y * .9) - .16 * np.clip(np.sin(t * 9 + 1.3) - .5, 0, 1)))
    m.lathe("dalles", [(r, 3.35), (r + .12, 3.45), (r + .12, 3.65), (r, 3.75)], (x, 0, z), 36, .75)
    n = int(r * 6)
    for i in range(n):
        a = 2 * np.pi * i / n
        d = V3(np.cos(a), 0, np.sin(a)); s = V3(-d[2], 0, d[0])
        for k in range(3):
            m.block(V3(x, h - 1.35 + .32 * k, z) + d * (r + .10 + .16 * k), s, V3(0, 1, 0), d, .30, .34, .40 + .2 * k, "moellon", tone * .8)
    R = r + .62
    m.lathe("moellon", [(r - .1, h - .55), (R, h - .42), (R, h + .55), (R - .45, h + .55), (R - .45, h), (.01, h)], (x, 0, z), 36, tone)
    k = int(R * 3)
    for i in range(k):
        a = 2 * np.pi * i / k
        d = V3(np.cos(a), 0, np.sin(a)); s = V3(-d[2], 0, d[0])
        m.block(V3(x, h + 1.05, z) + d * (R - .22), s, V3(0, 1, 0), d, 2 * np.pi * R / k * .6, 1.05, .42, "moellon", tone * m.rng.uniform(.85, 1.05))
    for i in range(slits):
        a = np.pi / 2 + (i - (slits - 1) / 2) * .8
        d = V3(np.cos(a), 0, np.sin(a)); s = V3(-d[2], 0, d[0])
        y = 5.2 + 2.2 * (i % 2)
        m.block(V3(x, y, z) + d * (r - .05), s, V3(0, 1, 0), d, .16, 1.5, .25, "noir", 1)
        for q in (-1, 1):
            m.block(V3(x, y, z) + d * r + s * q * .24, s, V3(0, 1, 0), d, .30, 1.75, .18, "dalles", .85)
    if roof:
        for q in range(12):
            a = 2 * np.pi * q / 12
            m.beam(V3(x + (R - .3) * np.cos(a), h + .5, z + (R - .3) * np.sin(a)), V3(x + (R - .3) * np.cos(a), h + 2.1, z + (R - .3) * np.sin(a)), .2, tone=.5)
        _cone(m, V3(x, h + 1.62, z), R + .55, r * 2.5)



def battant(m):
    """Un vantail de la porte du fort : charnière en x=0, bas en y=0, ouverture vers +x."""
    m.planks((0, 0, 0), (2.38, 0, 0), (0, 5.3, 0), 8, thick=.16, tone=.24, tint=(.86, .92, 1.0))
    m.planks((2.38, 0, -.02), (-2.38, 0, 0), (0, 5.3, 0), 8, thick=.10, tone=.22, tint=(.86, .92, 1.0))
    for y in (.55, 1.9, 3.25, 4.45):
        m.beam(V3(.02, y, .11), V3(2.3, y, .11), .17, .05, "fer", tone=.55, bend=0, segs=1)
        for x in np.linspace(.2, 1.95, 6):
            m.block((x, y, .16), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), .07, .07, .05, "fer", .8)
    m.beam(V3(.1, .5, -.16), V3(2.05, 4.3, -.16), .20, .12, tone=.45)
    for y in (1.2, 2.9):
        m.beam(V3(0, y, -.18), V3(2.15, y, -.18), .22, .14, tone=.5)


def belier(m):
    """Bélier couvert, avant vers +z : châssis, toit de bardeaux et de peaux. Le tronc et les roues sont à part."""
    L, W = 5.0, .66
    for s in (-1, 1):
        m.beam(V3(s * W, .55, -L / 2), V3(s * W, .55, L / 2), .17, .20, tone=.42)
        for z in (-2.3, -.8, .8, 2.3):
            m.beam(V3(s * W, .5, z), V3(s * W, 1.95, z), .13, tone=.45)
            m.beam(V3(s * (W + .16), 1.86, z), V3(0, 2.72, z), .10, tone=.42)
        m.beam(V3(s * W, 1.93, -L / 2), V3(s * W, 1.93, L / 2), .13, tone=.42)
        m.beam(V3(s * W, .7, -2.3), V3(s * W, 1.8, -.8), .09, tone=.45)
        m.beam(V3(s * W, .7, 2.3), V3(s * W, 1.8, .8), .09, tone=.45)
        # Barres de poussée, une par homme, et le montant qui porte leur bout.
        for z in (-1.38, -.23):
            m.beam(V3(s * .64, 1.06, z), V3(s * .25, 1.06, z), .065, tone=.62)
            m.beam(V3(s * W, .6, z), V3(s * W, 1.9, z), .09, tone=.45)
    for z in (-2.3, 0, 2.3):
        m.beam(V3(-W - .1, .50, z), V3(W + .1, .50, z), .14, tone=.42)
    for z in (-1.5, 1.5):
        m.beam(V3(-W, 2.0, z), V3(W, 2.0, z), .14, tone=.4)
    with m.at((0, 1.72, 0), yaw=0):
        with m.at((0, 0, 0), yaw=np.pi / 2):
            m.shingles(L + .35, .98, 1.02, 1.06, tone=.30, moss=.25)
    m.beam(V3(0, 2.80, -L / 2 - .1), V3(0, 2.80, L / 2 + .1), .12, tone=.35)


def belier_tronc(m):
    """Le tronc du bélier, pendu à ses cordes ; origine au point d'attache."""
    m.log((0, -.95, -2.1), (0, -.95, 2.75), .19, tone=.50, sides=12, bend=.0)
    for z in (-1.9, -.3, 1.3, 2.2, 2.62):
        with m.at((0, -.95, z), pitch=np.pi / 2):
            m.lathe("fer", [(.17, -.05), (.212, -.05), (.216, 0), (.212, .05), (.17, .05)], sides=16, tone=.55)
    with m.at((0, -.95, 2.70), pitch=np.pi / 2):
        m.lathe("fer", [(.19, -.02), (.245, 0), (.255, .10), (.235, .22), (.17, .33), (.08, .40), (.001, .42)], sides=16, tone=.6)
    for z in (-1.5, 1.5):
        for s in (-1, 1):
            m.log((s * .20, -.95, z), (s * .05, 0, z), .022, "chene", tone=.9, sides=5, bend=0)


def belier_roue(m):
    with m.at((0, 0, 0), yaw=np.pi / 2):
        roue(m, .42, 8)


def cour(m):
    """Cour du fort, dans le repère du rempart : escaliers du chemin de ronde, mur du fond et sa poterne, appentis."""
    H = 8.5
    for s in (-1, 1):
        # Escalier de pierre contre la courtine.
        n = 32
        w = 9.4 / n
        for i in range(n):
            x, y = 20.4 - w * (i + 1), H * (i + 1) / n
            lo = min(s * x, s * (x + w))
            m.wall("moellon", (lo + w, -.3, -4.38), (-w, 0, 0), (0, y + .3, 0), bulge=0, frame=0, dirt=.25, step=.8, tone=.66)
            m.wall("dalles", (lo, y, -2.1), (w, 0, 0), (0, 0, -2.32), bulge=0, frame=0, dirt=0, step=1, tone=.72 + .06 * (i % 3))
            e = s * (x + w)
            m.wall("dalles", (e, y - H / n, -4.4) if s < 0 else (e, y - H / n, -2.1), (0, 0, 2.3) if s < 0 else (0, 0, -2.3), (0, H / n, 0), bulge=0, frame=0, dirt=0, step=1, tone=.55)
        lo = min(s * 11.0, s * 9.4)
        m.wall("moellon", (lo + 1.6, -.3, -4.38), (-1.6, 0, 0), (0, H + .3, 0), bulge=0, frame=0, dirt=.25, step=.8, tone=.66)
        m.wall("dalles", (lo, H, -2.1), (1.6, 0, 0), (0, 0, -2.32), bulge=0, frame=0, dirt=0, step=1, tone=.8)
        m.wall("moellon", (s * 9.4, -.3, -4.38) if s > 0 else (-9.4, -.3, -2.1), (0, 0, 2.28) if s > 0 else (0, 0, -2.28), (0, H + .3, 0), bulge=0, frame=0, dirt=.25, step=.8, tone=.6)
        # Garde-corps de bois au bord du chemin de ronde.
        for x in np.arange(12.2, 21, 2.1):
            m.beam(V3(s * x, H, -2.1), V3(s * x, H + 1.05, -2.1), .12, tone=.45)
        m.beam(V3(s * 12.2, H + 1.0, -2.1), V3(s * 20.6, H + 1.0, -2.1), .10, tone=.5)
        # Appentis adossés aux côtés.
        for z in (-14, -33):
            with m.at((s * 44.6, 0, z), yaw=-s * np.pi / 2):
                for x in (-4.6, -1.5, 1.5, 4.6):
                    m.beam(V3(x, 0, 3.6), V3(x, 3.1, 3.6), .22, tone=.42)
                    m.beam(V3(x, 3.1, 3.6), V3(x, 4.6, 0), .16, tone=.42)
                m.beam(V3(-4.9, 3.1, 3.6), V3(4.9, 3.1, 3.6), .22, tone=.45)
                m.shingles(10.6, 4.0, .42, 4.75, tone=.30, sides=(1,), moss=.8)
    # Mur du fond, poterne et créneaux.
    for a, b in ((-46, -9.2), (-6.8, 46)):
        m.wall("moellon", (a, -1, -45), (b - a, 0, 0), (0, H + 1, 0), bulge=.06, frame=0, dirt=.35, step=1.5, tone=.6)
    m.wall("moellon", (-9.2, 2.6, -45), (2.4, 0, 0), (0, H - 2.6, 0), bulge=.04, frame=0, dirt=0, step=.8, tone=.6)
    m.wall("noir", (-9.3, -.2, -45.4), (2.6, 0, 0), (0, 3.0, 0), bulge=0, frame=0, dirt=0)
    for x, w in ((-9.3, .5), (-6.7, .5)):
        m.block((x, 1.3, -44.9), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), w, 2.8, .5, "dalles", .9)
    m.block((-8.0, 2.85, -44.9), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 3.2, .55, .5, "dalles", .9)
    _creneaux(m, (46, -45), (-46, -45), H)
    # Revers des côtés (le rempart ne montre que l'extérieur).
    for s in (-1, 1):
        m.wall("moellon", (s * 45.6, -1, -45) if s > 0 else (s * 45.6, -1, 0), (0, 0, 45) if s > 0 else (0, 0, -45), (0, H + 1, 0), bulge=.06, frame=0, dirt=.35, step=1.5, tone=.6)
        m.wall("dalles", (s * 45.6, H, 0) if s > 0 else (-47, H, 0), (1.4, 0, 0), (0, 0, -45), bulge=0, frame=0, dirt=0, step=3)
    # Porte et marches du donjon, face à la cour.
    m.planks((7.9, .36, -18.86), (2.2, 0, 0), (0, 3.2, 0), 9, thick=.1, tone=.25, tint=(.90, .94, 1.0), ragged=.004)
    for y in (.85, 1.75, 2.65):
        m.beam(V3(7.95, y, -18.74), V3(10.05, y, -18.74), .11, .03, "fer", tone=.34, bend=0, segs=1)
        for x in np.linspace(8.05, 9.95, 9):
            m.block((x, y, -18.71), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), .045, .045, .05, "fer", .6)
    m.beam(V3(9.72, 1.95, -18.68), V3(9.72, 2.25, -18.68), .04, .04, "fer", tone=.5, bend=0, segs=1)
    # Piédroits en besace, arc en plein cintre, clé saillante.
    for s in (-1, 1):
        for i in range(5):
            long = .78 if i % 2 else .56
            m.block((9 + s * (1.08 + long / 2), .24 + i * .48, -18.80), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), long, .47, .50, "dalles", .60 + .07 * (i * 7 % 3))
    for i in range(11):
        a = np.pi * (i + .5) / 11
        d = V3(np.cos(a), np.sin(a), 0)
        m.block(V3(9, 2.42, -18.80 + (.06 if i == 5 else 0)) + d * (1.40 if i == 5 else 1.37), V3(-d[1], d[0], 0), d, V3(0, 0, 1), .40, .66 if i == 5 else .58, .50, "dalles", .58 + .08 * (i * 5 % 3))
    # Deux marches usées.
    m.block((9, .09, -17.95), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 3.9, .20, 1.5, "dalles", .62)
    m.block((9, .26, -18.25), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 3.0, .18, .9, "dalles", .68)
    # Logis des hommes d'armes : soubassement, colombages, étage en encorbellement.
    with m.at((-22, 0, -23.4)):
        house(m, 18.0, 8.6, 2.7, .95, hip=1.5, hip_y=2.4, bays=9, side_bays=5, front={0: "fenetre", 2: "porte", 4: "fenetre", 6: "porte", 8: "fenetre"}, upper_front={1: "fenetre", 3: "fenetre", 5: "fenetre", 7: "fenetre"},
              back={2: "fenetre", 6: "fenetre"}, left={2: "fenetre"}, right={2: "porte"}, jetty=.35, upper=2.2, chimney=(4.0, -1.2, 11.2), moss=.8, tint=(1.0, .92, .78), tone=.34, base=.7)
    # Revers du châtelet au-dessus du passage.
    m.wall("moellon", (3.0, 5.0, -2.3), (-6.0, 0, 0), (0, 6.4, 0), bulge=.05, frame=0, dirt=0, step=.8, tone=.62)
    m.wall("noir", (.5, 7.0, -2.42), (-1.0, 0, 0), (0, 1.9, 0), bulge=0, frame=0, dirt=0)
    m.block((0, 9.1, -2.4), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 1.9, .4, .4, "dalles", .9)
    for s in (-1, 1):
        m.block((s * .7, 7.9, -2.4), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), .36, 2.2, .4, "dalles", .8)
        m.wall("moellon", (3.15, -.5, -2) if s > 0 else (-3.15, -.5, -6.1), (0, 0, -4.1) if s > 0 else (0, 0, 4.1), (0, 5.95, 0), bulge=.04, frame=0, dirt=.35, step=1, tone=.62)
        m.wall("moellon", (s * 3.15 if s > 0 else -2.25, -.5, -6.1), (-.9, 0, 0), (0, 5.95, 0), bulge=.03, frame=0, dirt=.35, step=.5, tone=.66)
    for i in range(13):
        a = np.pi * i / 12
        d = V3(np.cos(a), np.sin(a), 0)
        m.block(V3(0, 3.0, -6.1) + d * 2.45, V3(-d[1], d[0], 0), d, V3(0, 0, 1), .66, .55, .42, "dalles", .9)
    for s in (-1, 1):
        for z in (-6.0, 1.45):
            m.block((s * 2.55, 5.0, z), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 1.6, 1.2, .25, "moellon", .7)
    m.wall("moellon", (2.3, 5.2, -6.05), (-4.6, 0, 0), (0, .6, 0), bulge=.02, frame=0, dirt=0, step=.5, tone=.62)

def rempart(m):
    """Front du fort du Percepteur, grandeur nature, tourné vers +z : courtines, sept tours, châtelet à herse, hourds, donjon."""
    H = 8.5
    for s in (-1, 1):
        for a, b in [(7.5, 24), (24, 46)]:
            x0, x1 = (a, b) if s > 0 else (-b, -a)
            # Courtine talutée, rayée par la pluie.
            us, hs = np.linspace(x0, x1, int((b - a) / .5) + 1), np.array([-1.5, 0, .8, 1.8, 3, 4.2, 5.4, 6.6, 7.6, H])
            X, Y = np.meshgrid(us, hs, indexing="ij")
            Z = .9 * np.clip(1 - Y / 3.2, 0, 1.4) + .05 * np.sin(X * 1.7 + Y) * np.sin(Y * 1.3)
            tone = .50 + .40 * np.clip((Y + .5) / 4, 0, 1) + .06 * np.sin(X * .9 + Y * .5) - .20 * np.clip(np.sin(X * 2.3) * np.sin(X * .7 + 1) - .35, 0, 1) * np.clip(Y / H, 0, 1)
            m.grid("moellon", np.stack([X, Y, Z], 2), np.stack([X, -Y], 2), tone, flip=False)
            m.wall("dalles", (x0, H, 0), (x1 - x0, 0, 0), (0, 0, -2.2), bulge=0, frame=0, dirt=0, step=3)
            m.wall("moellon", (x1, -1, -2.2), (x0 - x1, 0, 0), (0, H + 1, 0), frame=0, dirt=0, step=4, tone=.6)
            _creneaux(m, (x0, .0), (x1, .0), H)
        _tour(m, s * 24, -.6, 3.3, 12.0)
        _tour(m, s * 46, -.6, 3.6, 12.5, roof=True)
        # Côtés qui fuient vers l'arrière.
        m.wall("moellon", (s * 47, -1.5, 0) if s > 0 else (s * 47, -1.5, -45), (0, 0, -45) if s > 0 else (0, 0, 45), (0, H + 1.5, 0), bulge=.08, frame=0, dirt=.3, step=1.5, tone=.85)
        _creneaux(m, (s * 46.8, -1), (s * 46.8, -45), H)
        _tour(m, s * 46, -46, 3.6, 12.5)
        _tour(m, s * 5.6, .8, 3.0, 13.5, roof=True)
    # Châtelet : passage, herse, vantaux ouverts au fond, hourd de bois au-dessus.
    m.wall("moellon", (-2.7, 5.2, 1.6), (5.4, 0, 0), (0, 6.3, 0), bulge=.04, frame=0, dirt=0, step=.8, tone=.85)
    for i in range(13):
        a = np.pi * i / 12
        d = V3(np.cos(a), np.sin(a), 0)
        m.block(V3(0, 3.1, 1.7) + d * 2.45, V3(-d[1], d[0], 0), d, V3(0, 0, 1), .66, .55, .42, "dalles", .95)
    for i in range(-2, 3):
        m.beam(V3(i * .85, 2.6 + np.sqrt(max(0, 2.2 ** 2 - (i * .85) ** 2)) * .25, 1.1), V3(i * .85, 5.6, 1.1), .11, .11, "fer", tone=.5, bend=0, segs=1)
    for y in (3.3, 4.0, 4.7):
        m.beam(V3(-2.2, y, 1.12), V3(2.2, y, 1.12), .11, .09, "fer", tone=.5, bend=0, segs=1)
    for s in (-1, 1):
        m.wall("moellon", (s * 2.3, -.2, 1.5) if s < 0 else (s * 2.3, -.2, -6), (0, 0, -7.5) if s < 0 else (0, 0, 7.5), (0, 5.4, 0), frame=0, dirt=.3, step=1.5, tone=.5)
    m.planks((-2.3, 5.3, 1.4), (4.6, 0, 0), (0, 0, -7.4), 14, thick=.10, tone=.34)
    m.planks((-3.0, 9.0, 3.1), (6.0, 0, 0), (0, 2.6, 0), 22, thick=.07, tone=.55)
    m.planks((-3.0, 9.0, 1.4), (6.0, 0, 0), (0, 0, 1.7), 22, thick=.07, tone=.4)
    for x in np.linspace(-2.8, 2.8, 5):
        m.beam(V3(x, 7.7, 1.6), V3(x, 9.0, 3.0), .2, tone=.45)
        m.beam(V3(x, 8.95, 3.12), V3(x, 11.7, 3.12), .18, tone=.5)
    with m.at((0, 11.6, 1.6)):
        m.shingles(6.8, 2.0, .75, 0, tone=.32, sides=(1,), moss=.7)
    m.wall("noir", (-2.0, 10.3, 3.16), (1.0, 0, 0), (0, .45, 0), bulge=0, frame=0, dirt=0)
    m.wall("noir", (1.0, 10.3, 3.16), (1.0, 0, 0), (0, .45, 0), bulge=0, frame=0, dirt=0)
    # Donjon carré à contreforts, et sa tourelle.
    cx, cz, w, h = 9.0, -27.0, 7.5, 25.0
    for q in range(4):
        with m.at((cx, 0, cz), yaw=q * np.pi / 2):
            us, hs = np.linspace(-w, w, 24), np.linspace(-1, h, 26)
            X, Y = np.meshgrid(us, hs, indexing="ij")
            m.grid("moellon", np.stack([X, Y, w + .06 * np.sin(X * 1.3 + Y * .7)], 2), np.stack([X, -Y], 2), .78 + .07 * np.sin(X * .8 + Y * .4) - .2 * np.clip(np.sin(X * 2.1) - .6, 0, 1))
            for x in (-w, -2.5, 2.5, w):
                for o, u in (((x - .75, -1, w + .7), (1.5, 0, 0)), ((x - .75, -1, w - .2), (0, 0, .9)), ((x + .75, -1, w + .7), (0, 0, -.9))):
                    m.wall("moellon", o, u, (0, h - .6, 0), bulge=.03, frame=0, dirt=.2, step=.9, tone=.66)
                m.wall("dalles", (x - .78, h - 1.6, w + .74), (1.56, 0, 0), (0, 1.0, -.7), bulge=0, frame=0, dirt=0, step=.6, tone=.8)
            for x in (-5, 0, 5):
                for y in (9, 15, 20.5):
                    m.wall("noir", (x - .35, y, w + .14), (.7, 0, 0), (0, 1.9, 0), bulge=0, frame=0, dirt=0)
                    m.block((x, y + 2.05, w + .1), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 1.3, .35, .3, "dalles", .9)
                    for s in (-1, 1):
                        m.block((x + s * .5, y + .95, w + .1), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), .28, 1.9, .3, "dalles", .8)
            _creneaux(m, (-w - .3, w + .3), (w + .3, w + .3), h)
    m.wall("dalles", (cx - w, h, cz + w), (2 * w, 0, 0), (0, 0, -2 * w), bulge=0, frame=0, dirt=0, step=3)
    _tour(m, cx - w, cz + w, 2.3, 30.0, roof=True, slits=1)
    for x, z, y in [(cx, cz, h), (-24, -.6, 12), (24, -.6, 12)]:
        m.log((x, y, z), (x, y + 7.5, z), .09, tone=.5)
    # Vieille pierre : grisée, coulures sombres sous les créneaux, mousse au pied.
    for i, (p, n, uv, c) in enumerate(m.parts["moellon"]):
        u = p[:, 0] + p[:, 2] * .8
        run = np.clip(np.sin(u * 1.9) * np.sin(u * .67 + 2) + .4 * np.sin(u * 5.1) - .25, 0, 1) * np.clip((p[:, 1] - 1) / 7, 0, 1)
        patch = np.sin(u * .31 + p[:, 1] * .23) * np.cos(p[:, 1] * .41 - u * .17)
        green = np.clip(1 - p[:, 1] / 2.6, 0, 1) * np.clip(.6 + .6 * np.sin(u * .9), 0, 1)
        m.parts["moellon"][i] = (p, n, uv, c * (.66 * (1 - .38 * run) * (1 + .13 * patch))[:, None] * (1 - green[:, None] * np.array([.35, .18, .55])))


def pont(m):
    """Pont de pierre en dos d'âne, deux arches. Long de 12 m suivant x."""
    xs = np.linspace(-7, 7, 57)
    top = lambda x: 1.5 * (1 - (x / 7.5) ** 2) + .15
    for s in (-1, 1):
        lo = []
        for x in xs:
            a = min((abs(x - c) for c in (-2.6, 2.6)))
            lo.append(top(x) - .45 if False else (-1.2 + (1.75 * np.sqrt(max(0, 1 - (a / 2.1) ** 2)) if a < 2.1 else 0)))
        P = np.stack([[(x, l, s * 1.6), (x, top(x) + .55, s * 1.6)] for x, l in zip(xs, lo)])
        Q = P[:, :1] * np.linspace(1, 0, 9)[None, :, None] + P[:, 1:] * np.linspace(0, 1, 9)[None, :, None]
        P, h = Q, Q[..., 1]
        grime = .42 + .30 * np.clip((h + .3) / 1.4, 0, 1) + .07 * np.sin(Q[..., 0] * 2.1 + s) * np.cos(Q[..., 1] * 3.3) - .12 * np.clip(np.sin(Q[..., 0] * 5.3 + 1.7 * s) - .55, 0, 1)
        m.grid("moellon", P, P[..., :2], grime, N=np.broadcast_to(V3(0, 0, s), P.shape))
        P2 = np.stack([[(x, top(x) + .55, s * 1.6), (x, top(x) + .55, s * 1.3)] for x in xs])
        m.grid("moellon", P2, P2[..., [0, 2]], .74 + .10 * np.sin(P2[..., 0] * 3.1), N=np.broadcast_to(V3(0, 1, 0), P2.shape))
        P3 = np.stack([[(x, top(x), s * 1.3), (x, top(x) + .55, s * 1.3)] for x in xs])
        m.grid("moellon", P3, P3[..., :2], np.full(P3.shape[:2], .55), N=np.broadcast_to(V3(0, 0, -s), P3.shape))
    P = np.stack([[(x, top(x), -1.35), (x, top(x), 1.35)] for x in xs])
    m.grid("dalles", P, P[..., [0, 2]], np.full(P.shape[:2], .62), N=np.broadcast_to(V3(0, 1, 0), P.shape))


def _ruine(m, heights, hole=None):
    """Pan de mur écroulé, 4,2 m de long, moellon par moellon ; `heights` : profil du sommet."""
    L = 4.2
    y = 0.0
    k = 0
    while y < max(heights):
        q = m.rng.uniform(.20, .30)
        for face in (-1, 1):
            x = -L / 2 - m.rng.uniform(0, .25)
            while x < L / 2:
                w = m.rng.uniform(.28, .62)
                c = x + w / 2
                top = np.interp(c, np.linspace(-L / 2, L / 2, len(heights)), heights)
                if y + q * .6 < top and not (hole and abs(c) < hole[0] + w * .35 and hole[1] < y + q / 2 < hole[2]):
                    edge = y + q * 2 > top
                    out = m.rng.uniform(-.02, .03)
                    with m.at((c, y + q / 2, face * (.21 + out)), yaw=m.rng.normal() * (.10 if edge else .012), roll=m.rng.normal() * (.09 if edge else .01)):
                        m.block((0, 0, 0), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), w * .985, q * .97, .44, "moellon", m.rng.uniform(.62, 1.05) * (.72 + .28 * min(1, y / .7)))
                x += w
        y += q
        k += 1


def ruine_a(m):
    _ruine(m, [2.9, 3.2, 3.0, 2.5, 2.7, 2.2])


def ruine_b(m):
    _ruine(m, [2.2, 1.7, 1.2, .8, 1.0, 1.5])


def ruine_c(m):
    _ruine(m, [1.5, .9, .35, .3, .7, 1.3, 2.9])


def ruine_d(m):
    """Pan haut percé d'une fenêtre en arc."""
    _ruine(m, [2.9, 3.9, 4.4, 4.3, 3.6, 2.9], (.5, 1.1, 2.85))
    for i in range(9):
        a = np.pi * (i + .5) / 9
        m.block((np.cos(a) * .62, 2.35 + np.sin(a) * .62, 0), V3(-np.sin(a), np.cos(a), 0), V3(np.cos(a), np.sin(a), 0), V3(0, 0, 1), .27, .32, 1.0, "moellon", m.rng.uniform(.9, 1.2))
    for s in (-1, 1):
        for j in range(4):
            m.block((s * .62, 1.3 + j * .28, 0), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), .32, .27, 1.0, "moellon", m.rng.uniform(.9, 1.2))


def colonne(m, h=3.4):
    """Colonne brisée : base moulurée, tambours cannelés, cassure nette."""
    m.block((0, .12, 0), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), 1.15, .30, 1.15, "dalles", .9)
    m.lathe("dalles", [(.54, .26), (.56, .33), (.50, .40), (.46, .44), (.48, .50), (.42, .56)], sides=32, tone=1.0)
    y = .56
    while y < h:
        q = min(.85, h - y + .05)
        flute = lambda t, hh: (-.022 * abs(np.sin(t * 10)) ** .6, .82 + .22 * abs(np.cos(t * 10)))
        r = .40 - .012 * y
        m.lathe("dalles", [(r - .015, y), (r, y + .02), (r - .005, y + q - .02), (r - .02, y + q)], (m.rng.normal() * .008, 0, m.rng.normal() * .008), 40, m.rng.uniform(.88, 1.02), flute)
        y += q
    m.blob("dalles", (.03, y - .05, 0), .36, .45, (1, 1, 1), .8, .22, 14)


def colonne_b(m):
    colonne(m, 1.5)
    with m.at((1.2, .36, .9), yaw=.5, roll=np.pi / 2):
        m.lathe("dalles", [(.01, -.8), (.36, -.8), (.38, 0), (.36, .8), (.01, .8)], sides=32, tone=.9, fn=lambda t, hh: (-.022 * abs(np.sin(t * 10)) ** .6, .82 + .22 * abs(np.cos(t * 10))))


def eboulis(m):
    for i in range(16):
        a, q = m.rng.uniform(0, 6.28), m.rng.uniform(0, 1) ** .6
        with m.at((np.cos(a) * q * 1.1, .10 + .22 * (1 - q) * m.rng.random(), np.sin(a) * q * .8), yaw=m.rng.uniform(0, 3), pitch=m.rng.uniform(-.4, .4), roll=m.rng.uniform(-.4, .4)):
            m.block((0, 0, 0), V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), m.rng.uniform(.25, .55), m.rng.uniform(.18, .28), m.rng.uniform(.22, .42), "moellon", m.rng.uniform(.65, 1.05))


def brasero(m):
    """Vasque de fer sur trois pieds, braises au cœur."""
    for i in range(3):
        a = i * 2 * np.pi / 3
        d = V3(np.cos(a), 0, np.sin(a))
        m.log(d * .34, d * .20 + V3(0, .95, 0), .020, "fer", .6, 6, bend=0)
    m.lathe("fer", [(.20, .42), (.215, .44), (.20, .46)], sides=18, tone=.6)
    m.lathe("fer", [(.05, .82), (.22, .88), (.33, 1.02), (.36, 1.10), (.33, 1.10), (.28, 1.0), (.01, .95)], sides=22, tone=.6)
    for i in range(34):
        a, q = m.rng.uniform(0, 6.28), np.sqrt(m.rng.random())
        m.blob("braise" if i % 4 else "noir", (np.cos(a) * q * .25, 1.03 + .09 * (1 - q), np.sin(a) * q * .25), m.rng.uniform(.035, .06), 1.0, (1, 1, 1), .8, .3, 6)


def baton(m):
    """Bâton de pèlerin : tige noueuse, poignée de cuir, gourde et cordon."""
    m.log((0, 0, 0), (.02, .85, .01), .017, "chene", tone=.38, tint=(.9, .82, .75), bend=.012, taper=1.0)
    m.log((.02, .84, .01), (-.01, 1.62, 0), .018, "chene", tone=.42, tint=(.9, .82, .75), bend=.02, taper=1.15)
    m.blob("chene", (-.01, 1.64, 0), .030, .45, (.9, .82, .75), .8, .25, 8)
    m.lathe("toile", [(.021, 1.14), (.024, 1.15), (.024, 1.28), (.021, 1.29)], sides=10, tone=.45, tint=(.8, .55, .35))
    for y, r in [(1.35, .042), (1.42, .024)]:
        m.blob("toile", (.055, y, .03), r, .6, (.95, .72, .48), .9, .06, 10)
    m.beam((.055, 1.45, .03), (0, 1.53, 0), .005, .005, "chene", segs=1)


def balluchon(m):
    """Couverture roulée et nouée, avec sa besace."""
    for i, (y, z, r) in enumerate([(.13, 0, .13), (.11, .25, .11)]):
        m.log((-.34 + .05 * i, y, z), (.34 - .04 * i, y, z + .03), r, "toile", tone=.9 - .2 * i, sides=18, tint=[(.50, .47, .42), (.40, .46, .58)][i], ends=.6, taper=1.0)
        for x in (-.18, .17):
            m.log((x - .012, y, z), (x + .012, y, z + .001), r * 1.05, "chene", tone=.5, sides=18, ends=.5, taper=1.0, bend=0)


NAMES = [menhir, bloc, muret, brasero, ruine_a, ruine_b, ruine_c, ruine_d, colonne, colonne_b, eboulis, fort, rempart, cour, battant, belier, belier_tronc, belier_roue, pont, moulin, moulin_ailes, rocher, rocher_b, maison_a, maison_b, maison_c, maison_d, maison_e, grange, puits, etal, charrette, forge, tonneau, caisse, sac, seau, cloture, bois, foin, banc, echelle, banniere, cible]
EXTRA = {"panier_pommes": lambda m: panier(m, .25, .22, fill=(pomme, 34)), "panier": lambda m: panier(m, .27, .3), "caisse_choux": lambda m: caisse(m, fill=(chou, 7)),
         "essai_pain": lambda m: [miche(m, (x * .34, 0, 0), .13, x % 2 == 1) for x in range(3)] + [chou(m, (x * .34, 0, .42), .13) for x in range(3)], "tonneau_ouvert": lambda m: tonneau(m, open_=True), "charrette_vide": lambda m: charrette(m, False), "baton": baton, "balluchon": balluchon, "echelle_siege": echelle_siege, "pierre": pierre, "lanterne": lanterne, "lanterne_mat": lanterne_mat}
# Trop grands pour un seul morceau : découpés, ils sortent de l'image et se simplifient par quartiers.
CUT = {"rempart": 24.0, "cour": 24.0}


def cut(name, surfaces):
    """Un fichier par carré de terrain : nom_0, nom_1…"""
    cells = {}
    for mat, *arrays in surfaces:
        mid = arrays[0].reshape(-1, 3, 3).mean(1)
        where = np.floor(mid[:, [0, 2]] / CUT[name] + .5).astype(int)
        for cell in {tuple(c) for c in where}:
            pick = np.repeat((where == cell).all(1), 3)
            cells.setdefault(cell, []).append((mat, *[a[pick] for a in arrays]))
    for old in glob.glob(OUT + name + "_*.glb*") + glob.glob(OUT + name + ".glb*"):
        os.remove(old)
    for k, cell in enumerate(sorted(cells)):
        save(OUT + f"{name}_{k}.glb", cells[cell])


if __name__ == "__main__":
    todo = {f.__name__: f for f in NAMES} | EXTRA
    for i, (name, f) in enumerate(todo.items()):
        if len(sys.argv) > 1 and name not in sys.argv[1:]:
            continue
        m = Model(11 + i)
        f(m)
        if name in CUT:
            cut(name, m.surfaces())
        else:
            save(OUT + name + ".glb", m.surfaces())
