"""Campement du Fer-Serment : huttes de peaux, longue hutte, palissade, totems. Usage : ~/bl/bin/python tools/build_camp.py [nom…]
Face avant vers +z, comme les maisons de build_village.py."""
import sys
import numpy as np
from villagekit import Model, V3, unit
from build_trees import save
from build_village import OUT, forge, tonneau, sac

HIDES = [(.95, 1.02, .86), (.66, .70, .60), (1.15, 1.30, 1.10), (.52, .55, .50), (.84, .98, .90)]
BONE = (1.25, 1.12, .88)
RED = (.40, .10, .07)


class Camp(Model):
    """Bois gris et fumé : plus sombre que celui des maisons."""
    def log(self, a, b, r, mat="chene", tone=.6, sides=8, tint=(1, 1, 1), **k):
        if mat == "chene" and tuple(tint) == (1, 1, 1):
            tone, tint = tone * .80, (.96, .95, .97)
        super().log(a, b, r, mat, tone, sides, tint, **k)


def back(P):
    """Envers d'une nappe, un centimètre derrière l'endroit."""
    n = unit(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1)))
    return (P - n * .012)[::-1]


def tusk(m, a, b, r, bow=V3(0, 1, 0), amount=.25, n=7):
    """Défense courbe, de la racine `a` à la pointe `b`."""
    a, b = np.array(a, float), np.array(b, float)
    t = np.linspace(0, 1, n + 1)
    P = a + (b - a) * t[:, None] + np.array(bow, float) * (np.linalg.norm(b - a) * amount * np.sin(t * np.pi * .9))[:, None]
    tube(m, P, r * (1 - .92 * t ** 1.3), "chene", (.80 + .35 * t)[:, None] * np.array(BONE), 11)


def tube(m, P, r, mat, c, sides=10):
    """Boudin lisse le long des points P, rayon et couleur par point."""
    P, r = np.array(P, float), np.broadcast_to(np.asarray(r, float), (len(P),))
    d = unit(np.gradient(P, axis=0))
    u = unit(np.cross(d, V3(.31, .17, .93)))
    w = np.cross(d, u)
    th = np.linspace(0, 2 * np.pi, sides + 1)
    N = u[:, None] * np.cos(th)[None, :, None] + w[:, None] * np.sin(th)[None, :, None]
    Q = P[:, None] + N * r[:, None, None]
    run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    uv = np.stack([np.repeat(run[:, None], sides + 1, 1), np.repeat(th[None] * r.max(), len(P), 0)], 2)
    m.grid(mat, Q, uv, np.repeat(np.broadcast_to(np.asarray(c, float), (len(P), 3))[:, None], sides + 1, 1), N=N, flip=False)


def rock(m, c, r, tone, sub=2, facets=9, moss=.4):
    m.boulder(np.array(c, float), np.array([r, r * .8, r]) * 1.0, tone, sub, facets, moss)


def hide(m, P, uv, seed=0, tint=None):
    """Nappe de peaux cousues : chaque pièce a sa teinte, les coutures sont sombres."""
    u, v = uv[..., 0], uv[..., 1]
    wob = .16 * np.sin(v * 3.1 + seed) + .10 * np.sin(u * 4.3 + seed * 2)
    iu, iv = (u + wob) / 1.15 + .5 * np.floor((v + wob) / .95), (v + wob) / .95
    k = (np.floor(iu) * 3 + np.floor(iv) * 5 + seed).astype(int) % len(HIDES)
    c = np.array(HIDES)[k] if tint is None else np.broadcast_to(np.array(tint), k.shape + (3,))
    edge = np.minimum(np.abs(iu - np.round(iu)), np.abs(iv - np.round(iv)))
    shade = (.55 + .45 * np.clip(edge / .07, 0, 1)) * (.86 + .22 * np.sin(u * 2.3 + seed) * np.sin(v * 1.9))
    m.grid("cuir", P, uv, c * shade[..., None])


def hutte(m, R=2.5, H=2.7):
    """Dôme de peaux sur des perches ployées ; les perches dépassent au sommet, des pierres tiennent le bas."""
    n, k = 72, 26
    a0 = .36                                  # demi-ouverture, côté +z
    th = np.linspace(np.pi / 2 + a0, np.pi / 2 + 2 * np.pi - a0, n)
    s = np.linspace(0, 1, k)
    poles = 11
    def point(t, q, out=0.0):
        # Profil : mur presque droit puis voûte ; entre deux perches la peau se creuse.
        r = R * np.cos(np.clip(q, 0, 1) * np.pi / 2) ** .62
        y = H * np.sin(np.clip(q, 0, 1) * np.pi / 2) ** .92
        dip = .085 * np.sin(np.clip(q, 0, 1) * np.pi) ** .6 * (.5 - .5 * np.cos(t * poles * 2))
        r = np.maximum(r - dip * 1.0 + out, .16)
        return np.stack([np.cos(t) * r, y, np.sin(t) * r], -1)
    T, Q = np.meshgrid(th, s * .93, indexing="ij")
    P = point(T, Q)
    P[:, 0, 1] -= .1
    uv = np.stack([T * R, Q * H * 1.5], 2)
    hide(m, P[::-1], uv[::-1], 2)
    # Dessus de la porte : la peau passe par-dessus le linteau.
    T2, Q2 = np.meshgrid(np.linspace(np.pi / 2 - a0, np.pi / 2 + a0, 9), np.linspace(.60, .93, 10), indexing="ij")
    hide(m, point(T2, Q2)[::-1], np.stack([T2 * R, Q2 * H * 1.5], 2)[::-1], 2)
    # Perches par-dessus, croisées au faîte.
    for i in range(poles):
        t = np.pi * (i + .0) / poles * 2 + .05
        if abs((t - np.pi / 2 + np.pi) % (2 * np.pi) - np.pi) < a0 * .9:
            continue
        q = np.linspace(0, .93, 9)
        C = point(np.full(9, t), q, .035)
        C[0, 1] = -.15
        for j in range(8):
            m.log(C[j], C[j + 1], .042 - .002 * j, tone=.5, sides=7, taper=.96, bend=0)
        d = unit(C[-1] - C[-2])
        m.log(C[-1], C[-1] + V3(-C[-1][0] * 2.4, .55 + .2 * m.rng.random(), -C[-1][2] * 2.4), .026, tone=.55, sides=6, taper=.5)
    # Liens qui ceinturent la hutte.
    for q in (.30, .58):
        t = np.linspace(np.pi / 2 + a0 * (1 if q < .5 else 0), np.pi / 2 + 2 * np.pi - a0 * (1 if q < .5 else 0), 50)
        C = point(t, np.full(50, q), .055)
        for j in range(49):
            m.log(C[j], C[j + 1], .016, tone=.8, sides=5, tint=(1, .85, .6), bend=0, taper=1)
    # Porte : montants, linteau de défenses, fond noir et rabat relevé.
    z = R * .93
    for sx in (-1, 1):
        m.log((sx * .86, -.2, z), (sx * .74, 2.0, z * .86), .085, tone=.5, sides=9)
        tusk(m, (sx * .80, 1.75, z * .92), (sx * .16, 2.62, z * .88), .085, bow=V3(sx, .2, .3), amount=.22)
    m.log((-1.0, 1.93, z * .88), (1.0, 1.97, z * .88), .075, tone=.5, sides=9)
    g = np.stack(np.meshgrid(np.linspace(-.84, .84, 5), np.linspace(-.05, 1.96, 5), indexing="ij"), -1)
    m.grid("cuir", np.stack([g[..., 0], g[..., 1], np.full((5, 5), z * .74)], 2), g, np.array((.10, .08, .07)) * (1.3 - .5 * g[..., 1:] / 2))
    u, v = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, 1, 12), indexing="ij")
    F = np.stack([-.80 + u * (.55 + .25 * (1 - v)), 1.92 - v * 1.85, z * .95 + .10 * np.sin(u * 7 + v * 2) * v + .12 * v], 2)
    for flip in (False, True):
        m.grid("cuir", back(F) if flip else F, np.stack([u * .8, v * 1.9], 2)[::-1] if flip else np.stack([u * .8, v * 1.9], 2), np.array(RED) * (1.0 + .25 * np.sin(u * 7 + v * 2))[..., None])
    for i in range(26):
        t = np.pi / 2 + a0 + .12 + (2 * np.pi - 2 * a0 - .24) * (i + .3 * m.rng.random()) / 25
        r = R + .12
        rock(m, (np.cos(t) * r, .06, np.sin(t) * r), m.rng.uniform(.13, .22), m.rng.uniform(.7, 1.0), 2, 9, .4)


def longue(m, L=9.6, D=5.6, H=4.3):
    """Salle du clan : deux pans jusqu'à terre, pignon de rondins, faîtage croisé et défenses géantes."""
    n, k = 61, 21
    x = np.linspace(-L / 2, L / 2, n)
    sag = .26 * np.cos(x / L * np.pi)
    for side in (-1, 1):
        X, Q = np.meshgrid(x, np.linspace(0, 1, k), indexing="ij")
        belly = .22 * np.sin(Q * np.pi)
        rib = .045 * np.cos(X / L * 2 * np.pi * 8)
        Y = Q * (H - sag[:, None]) + belly * .5 + rib * .6 - .12 * (1 - Q)
        Z = side * ((1 - Q) * D / 2 + belly + rib + .06)
        P = np.stack([X, Y, Z], 2)
        uv = np.stack([X, Q * 5.0 + side * 3], 2)
        if side < 0:
            P, uv = P[::-1], uv[::-1]
        hide(m, P, uv, 3 + side)
        # Chevrons apparents.
        for i in range(9):
            xx = -L / 2 + L * i / 8
            top = H - .26 * np.cos(xx / L * np.pi)
            m.log((xx, -.2, side * (D / 2 + .15)), (xx, top * .52, side * (D / 4 + .36)), .075, tone=.45, sides=8, bend=.03)
            m.log((xx, top * .52, side * (D / 4 + .36)), (xx, top + .55, -side * .30), .070, tone=.45, sides=8, taper=.7, bend=.02)
        for q in (.28, .62):
            for i in range(8):
                x0, x1 = -L / 2 + L * i / 8, -L / 2 + L * (i + 1) / 8
                h = lambda xx: q * (H - .26 * np.cos(xx / L * np.pi)) + .15
                m.log((x0, h(x0), side * ((1 - q) * D / 2 + .33)), (x1, h(x1), side * ((1 - q) * D / 2 + .33)), .05, tone=.5, sides=7, taper=1)
    m.log((-L / 2 - .5, H - .12, 0), (0, H - .28, 0), .10, tone=.45, sides=9, taper=1)
    m.log((0, H - .28, 0), (L / 2 + .5, H - .12, 0), .10, tone=.45, sides=9, taper=1)
    for sx in (-1, 1):
        # Pignons : rondins debout, taillés sous la pente ; porte dans celui de l'entrée.
        w = .24
        for i in range(int(D / w)):
            z = -D / 2 + w * (i + .5)
            top = (1 - abs(z) / (D / 2)) * H - .15
            if top < .25:
                continue
            low = 2.25 if (sx > 0 and abs(z) < .85) else -.1
            if top - low > .15:
                m.log((sx * (L / 2 - .25), low, z), (sx * (L / 2 - .25), top, z), w * .52, tone=m.rng.uniform(.38, .55), sides=8, taper=1, bend=.005)
        tusk(m, (sx * (L / 2 - .1), H - .5, .25), (sx * (L / 2 + .9), H + 1.5, 1.5), .15, bow=V3(sx * .5, -.3, .9), amount=.28, n=9)
        tusk(m, (sx * (L / 2 - .1), H - .5, -.25), (sx * (L / 2 + .9), H + 1.5, -1.5), .15, bow=V3(sx * .5, -.3, -.9), amount=.28, n=9)
    e = L / 2 - .15
    for s in (-1, 1):
        m.log((e, -.2, s * .95), (e, 2.35, s * .90), .13, tone=.42, sides=9)
        # Boucliers des anciens, de part et d'autre de la porte.
        with m.at((e + .12, 1.35, s * 1.62), roll=-np.pi / 2):
            m.lathe("fer", [(.001, .12), (.09, .10), (.12, .03), (.40, .02), (.43, .045), (.44, .0)][::-1], sides=22, tone=.55, tint=(1.0, .55, .42))
    m.log((e, 2.3, -1.15), (e, 2.34, 1.15), .12, tone=.42, sides=9)
    g = np.stack(np.meshgrid(np.linspace(-.9, .9, 4), np.linspace(-.05, 2.25, 4), indexing="ij"), -1)
    m.grid("cuir", np.stack([np.full((4, 4), L / 2 - .5), g[..., 1], -g[..., 0]], 2), g, np.broadcast_to(np.array((.13, .09, .07)), (4, 4, 3)))


def palissade(m, L=2.6):
    """Pieux épointés, liens et lisse intérieure."""
    n = 11
    for i in range(n):
        x = -L / 2 + L * (i + .5) / n
        h = 2.5 + m.rng.uniform(-.28, .30)
        r = L / n * .53
        lean = m.rng.uniform(-.05, .05)
        t = m.rng.uniform(.38, .58)
        m.log((x, -.25, m.rng.uniform(-.03, .03)), (x + lean, h, 0), r, tone=t, sides=9, taper=.94, ends=.8, bend=.01)
        m.log((x + lean, h - .01, 0), (x + lean * 1.1, h + .34, 0), r * .94, tone=t * 1.5, sides=9, taper=.08, bend=0)
    for y in (.75, 1.85):
        m.log((-L / 2 - .05, y, -.17), (L / 2 + .05, y + .02, -.17), .055, tone=.5, sides=7, taper=1)
        for i in range(0, n, 2):
            x = -L / 2 + L * (i + .5) / n
            m.log((x - .1, y - .06, .11), (x + .1, y + .07, .11), .014, tone=.9, sides=5, tint=(1, .85, .6), bend=0)


def portail(m, W=4.6):
    """Entrée du camp : deux mâts, linteau, défenses croisées et anneau brisé."""
    for s in (-1, 1):
        m.log((s * W / 2, -.3, 0), (s * W / 2, 4.9, 0), .20, tone=.45, sides=11, taper=.85)
        m.log((s * (W / 2 + .5), -.3, .5), (s * W / 2, 3.1, 0), .10, tone=.45, sides=8)
        for y in (1.3, 2.5, 3.6):
            m.lathe("chene", [(.19, -.10), (.215, -.06), (.215, .06), (.19, .10)], (s * W / 2, y, 0), 12, .9, tint=(.50, .14, .09))
        tusk(m, (s * (W / 2 + .05), 4.0, .12), (s * (W / 2 - .2), 5.9, .2), .15, bow=V3(s, .0, .1), amount=.34, n=9)
        u, v = np.meshgrid(np.linspace(0, 1, 7), np.linspace(0, 1, 14), indexing="ij")
        for flip in (0, 1):
            cut = np.where(v > .8, np.abs(u - .5) * .9 * (v - .8) / .2, 0)
            F = np.stack([s * (W / 2 - .95) - .32 + u * .64, 3.95 - v * 1.9 + cut * .7, .05 + .07 * np.sin(v * 5 + u * 2 + s) * v], 2)
            uv = np.stack([u * .64, v * 1.9], 2)
            c = np.array(RED) * (1 + .25 * np.sin(v * 5 + u * 2 + s))[..., None]
            m.grid("toile", back(F) if flip else F, uv[::-1] if flip else uv, c)
    m.log((-W / 2 - .7, 4.05, 0), (W / 2 + .7, 4.1, 0), .16, tone=.45, sides=11, taper=.95)
    anneau(m, (0, 3.25, .05), .52)
    for s in (-1, 1):
        m.log((s * .2, 3.72, .05), (s * .22, 4.05, .03), .014, "fer", .6, 5, bend=0)


def anneau(m, c, R):
    """L'anneau du Serment, rompu : ceux d'ici ont quitté la Cohorte."""
    a = np.linspace(.75, 2 * np.pi + .30, 34)
    r = .050 * (.55 + .45 * np.clip(np.minimum(a - .75, 2 * np.pi + .30 - a) / .25, 0, 1))
    tube(m, np.stack([np.cos(a) * R, np.sin(a) * R, a * 0], 1) + np.array(c), r, "fer", (.55, .55, .56), 10)
    for q in (1.9, 3.4, 4.9):
        m.log(V3(np.cos(q - .05) * R, np.sin(q - .05) * R, 0) + np.array(c), V3(np.cos(q + .05) * R, np.sin(q + .05) * R, 0) + np.array(c), .066, "fer", .8, 10, bend=0, taper=1)


def totem(m):
    """Mât sculpté : trois gueules l'une sur l'autre, bandes peintes, défenses et anneau rompu."""
    m.log((0, -.3, 0), (0, 4.6, 0), .24, tone=.42, sides=14, taper=.82, bend=.005)
    for k, (y, r) in enumerate([(.95, .34), (2.05, .31), (3.1, .28)]):
        m.lathe("chene", [(r * .75, -.42), (r * 1.02, -.34), (r * 1.08, -.1), (r, .16), (r * 1.12, .24), (r * 1.1, .34), (r * .8, .42)], (0, y, 0), 18, .55,
                fn=lambda t, h: (.02 * np.sin(t * 8 + h * 9), .8 + .25 * np.sin(h * 26)))
        f = r * 1.0
        for s in (-1, 1):
            m.beam((s * .05, y + .20, f * 1.02), (s * r * .95, y + .31, f * .62), .11, .10, tone=.45, segs=2)        # arcade
            m.blob("chene", (s * r * .42, y + .10, f * .90), .052, .8, (1.0, .42, .12), .8, .05, 10)                # œil
            tusk(m, (s * r * .42, y - .26, f * .92), (s * r * .62, y + .02, f * 1.28), .045, bow=V3(0, 0, 1), amount=.25, n=5)
        m.beam((0, y + .12, f * .98), (0, y - .08, f * 1.20), .13, .12, tone=.5, segs=2)                            # mufle
        m.beam((-r * .62, y - .24, f * .86), (r * .62, y - .24, f * .86), .10, .16, tone=.12, segs=2, bend=0)        # gueule
        m.beam((-r * .66, y - .35, f * .88), (r * .66, y - .35, f * .88), .09, .16, tone=.45, segs=2, bend=0)        # mâchoire
        m.lathe("chene", [(r * .80, -.05), (r * .88, -.02), (r * .88, .06), (r * .80, .09)], (0, y + .48, 0), 16, .9, tint=(.50, .14, .09))
    for s in (-1, 1):
        tusk(m, (s * .12, 4.0, 0), (s * .85, 5.15, .1), .10, bow=V3(s * .7, -.5, 0), amount=.28, n=8)
    anneau(m, (0, 4.95, 0), .30)
    for i in range(9):
        a = i * .7 + m.rng.uniform(-.1, .1)
        rock(m, (np.cos(a) * .48, .05, np.sin(a) * .48), m.rng.uniform(.14, .24), .8, 2, 9, .5)


def foyer(m):
    """Grand feu : cercle de pierres, bûches en faisceau, marmite sur son trépied."""
    for i in range(16):
        a = i * np.pi / 8 + m.rng.uniform(-.06, .06)
        rock(m, (np.cos(a) * 1.05, .08, np.sin(a) * 1.05), m.rng.uniform(.20, .28), m.rng.uniform(.5, .8), 2, 9, .1)
    for i in range(9):
        a = i * 2 * np.pi / 9
        m.log((np.cos(a) * .75, .05, np.sin(a) * .75), (np.cos(a + .4) * .08, .55 + .1 * m.rng.random(), np.sin(a + .4) * .08), .065, tone=.20, sides=8)
    for i in range(70):
        a, q = m.rng.uniform(0, 6.28), np.sqrt(m.rng.random())
        m.blob("braise" if i % 3 else "noir", (np.cos(a) * q * .68, .05 + .14 * (1 - q), np.sin(a) * q * .68), m.rng.uniform(.05, .085), 1.0, (1, 1, 1), .8, .3, 6)
    for i in range(3):
        a = i * 2 * np.pi / 3 + .4
        m.log((np.cos(a) * 1.35, -.1, np.sin(a) * 1.35), (-np.cos(a) * .12, 2.35, -np.sin(a) * .12), .045, tone=.5, sides=8)
    m.log((0, 2.1, 0), (0, 1.38, 0), .012, "fer", .6, 5, bend=0)
    m.lathe("fer", [(.001, .72), (.22, .74), (.38, .90), (.41, 1.08), (.36, 1.24), (.40, 1.29), (.36, 1.29), (.33, 1.2), (.001, 1.17)], sides=24, tone=.42)
    for s in (-1, 1):
        m.log((s * .37, 1.25, 0), (0, 1.5, 0), .010, "fer", .6, 5, bend=0)


def sechoir(m):
    """Peau tendue sur son cadre."""
    for s in (-1, 1):
        m.log((s * .95, -.2, 0), (s * .9, 2.1, -.25), .05, tone=.5, sides=8)
        m.log((s * .93, 1.6, -.2), (s * 1.0, -.1, -1.0), .04, tone=.5, sides=7)
    m.log((-1.15, 1.98, -.24), (1.15, 2.0, -.24), .045, tone=.5, sides=8)
    m.log((-1.1, .38, -.06), (1.1, .36, -.06), .045, tone=.5, sides=8)
    u, v = np.meshgrid(np.linspace(-1, 1, 21), np.linspace(-1, 1, 21), indexing="ij")
    # Contour de bête : pattes aux coins, flancs rentrés.
    w = .56 + .20 * np.abs(v) ** 2.5
    hgt = .60 + .10 * np.abs(u) ** 3
    X, Y = u * w, 1.18 + v * hgt
    Z = -.15 - (Y - 1.18) * .11 + .03 * np.sin(u * 3) * np.sin(v * 3)
    P, uv = np.stack([X, Y, Z], 2), np.stack([X, Y], 2)
    c = np.array((1.1, 1.15, .95)) * (.8 + .3 * (1 - np.abs(u) ** 3) * (1 - np.abs(v) ** 3))[..., None]
    for flip in (0, 1):
        m.grid("cuir", back(P) if flip else P, uv[::-1] if flip else uv, c)
    for s in (-1, 1):
        for q in np.linspace(-.9, .9, 6):
            e = V3(s * (.56 + .20 * abs(q) ** 2.5), 1.18 + q * .6, -.15 - q * .066)
            m.log(e, (s * .93, 1.18 + q * .68, -.15 - q * .08), .008, tone=1.0, sides=4, tint=(1, .9, .7), bend=0)
            t = V3(q * .6, 1.18 + s * .60, -.15 - s * .066)
            m.log(t, (q * .75, 1.18 + s * .81, -.15 - s * .09), .008, tone=1.0, sides=4, tint=(1, .9, .7), bend=0)


def etal_peaux(m):
    """Étal bas : planche sur deux billots, auvent de peau, jarres et viande séchée."""
    for s in (-1, 1):
        m.log((s * .95, -.05, 0), (s * .95, .68, 0), .24, tone=.5, sides=12)
        m.log((s * 1.3, -.2, -.75), (s * 1.3, 2.0, -.75), .05, tone=.5, sides=8)
        m.log((s * 1.3, -.2, .75), (s * 1.3, 2.35, .75), .05, tone=.5, sides=8)
    m.beam((-1.35, .72, 0), (1.35, .72, 0), .74, .08, tone=.7, segs=4)
    m.log((-1.45, 2.3, .75), (1.45, 2.34, .75), .04, tone=.5, sides=7)
    m.log((-1.45, 1.96, -.75), (1.45, 1.98, -.75), .04, tone=.5, sides=7)
    u, v = np.meshgrid(np.linspace(0, 1, 17), np.linspace(0, 1, 11), indexing="ij")
    P = np.stack([-1.5 + u * 3.0, 2.0 + v * .37 - .14 * np.sin(u * np.pi) * np.sin(v * np.pi), -.95 + v * 1.9], 2)
    uv = np.stack([u * 3, v * 2], 2)
    for flip in (0, 1):
        hide(m, back(P) if flip else P, uv[::-1] if flip else uv, 1)
    for i in range(7):
        x = -1.1 + i * .36
        m.log((x, 2.28, .75), (x, 2.02, .76), .006, tone=.9, sides=4, bend=0)
        m.beam((x, 2.04, .76), (x + m.rng.uniform(-.02, .02), 1.68 - .1 * (i % 2), .77), .10, .035, "cuir", tone=.55, tint=(.95, .35, .25), segs=3, bend=.02)
    for i, (x, r) in enumerate([(-1.0, .14), (-.62, .11), (.95, .15)]):
        m.lathe("torchis", [(r * .6, 0), (r, r * .8), (r * .9, r * 1.6), (r * .5, r * 2.0), (r * .62, r * 2.2), (r * .45, r * 2.2), (r * .4, r * 1.9), (.001, r * 1.8)], (x, .76, .05 - .1 * (i % 2)), 16, .75, tint=(1.05, .62, .42))
    for i in range(3):
        with m.at((-.1 + i * .28, .76, -.05), yaw=i * .4):
            m.log((-.22, .07 + .0 * i, 0), (.22, .07, 0), .07, "cuir", .8, 10, tint=HIDES[i], taper=1, bend=0)
    with m.at((1.55, 0, .35), yaw=.5):
        sac(m)
    with m.at((-1.62, 0, .2)):
        tonneau(m, .27, .7)


def forge_camp(m):
    """Forge de campagne de la troupe : la même sous une bâche."""
    forge_orc(m, tusks=False, tint=(1.5, 1.42, 1.22))


def forge_orc(m, tusks=True, tint=None):
    """Même foyer et même enclume que la forge du village, sous une peau tendue."""
    W, D = 3.8, 3.0
    forge(m, shelter=False)
    for sx in (-1, 1):
        m.log((sx * W / 2, -.2, D / 2), (sx * W / 2 * 1.03, 2.7, D / 2 + .1), .085, tone=.45, sides=9)
        m.log((sx * W / 2, -.2, -D / 2), (sx * W / 2 * 1.03, 2.2, -D / 2), .085, tone=.45, sides=9)
        if tusks:
            tusk(m, (sx * W / 2, 2.5, D / 2 + .12), (sx * (W / 2 + .5), 3.5, D / 2 + .4), .085, bow=V3(sx, -.3, .2), amount=.3)
    m.log((-W / 2 - .3, 2.62, D / 2 + .1), (W / 2 + .3, 2.66, D / 2 + .1), .065, tone=.45, sides=8)
    m.log((-W / 2 - .3, 2.14, -D / 2), (W / 2 + .3, 2.16, -D / 2), .065, tone=.45, sides=8)
    u, v = np.meshgrid(np.linspace(0, 1, 31), np.linspace(0, 1, 25), indexing="ij")
    hole = np.exp(-(((u - .5) * W / .9) ** 2 + ((v - .27) * 3.4 / .8) ** 2) ** 2)          # la hotte pointe dessous
    P = np.stack([-W / 2 - .25 + u * (W + .5), 2.24 + v * .50 - .16 * np.sin(u * np.pi) * np.sin(v * np.pi) * (1 - hole) + hole * 1.15, -D / 2 - .2 + v * (D + .55)], 2)
    uv = np.stack([u * 4.3, v * 3.5], 2)
    for flip in (0, 1):
        hide(m, back(P) if flip else P, uv[::-1] if flip else uv, 4, tint)


NAMES = [hutte, longue, palissade, portail, totem, foyer, sechoir, etal_peaux, forge_orc, forge_camp]
if __name__ == "__main__":
    for i, f in enumerate(NAMES):
        if len(sys.argv) > 1 and f.__name__ not in sys.argv[1:]:
            continue
        m = Camp(71 + i)
        f(m)
        save(OUT + f.__name__ + ".glb", m.surfaces())
