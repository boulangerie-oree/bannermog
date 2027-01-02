"""Construit assets/characters/*.glb. Usage : python tools/build_characters.py [nom ...]"""
import sys
from charkit import *
from scipy.ndimage import gaussian_filter
import heroique as H

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "characters", "")
M = "macrodetails/"
U = np.array([0, 1.0, 0]); X = np.array([1.0, 0, 0]); Z = np.array([0, 0, 1.0])
rig = Rig()

BODIES = {
    "human": (1.80, {M + "caucasian-male-young": 1, M + "universal-male-young-averagemuscle-averageweight": .35, M + "universal-male-young-maxmuscle-averageweight": .65,
                     "torso/torso-vshape-incr": .3, "chin/chin-width-incr": .4, "chin/chin-prominent-incr": .3, "forehead/forehead-nubian-decr": .3,
                     "nose/nose-hump-incr": .5, "nose/nose-scale-vert-incr": .2, "head/head-age-incr": .5}),
    "orc": (1.93, {M + "caucasian-male-young": .4, M + "african-male-young": .6, M + "universal-male-young-maxmuscle-averageweight": .45,
                   M + "universal-male-young-maxmuscle-maxweight": .55, "torso/torso-vshape-incr": .6, "torso/torso-scale-horiz-incr": .5, "neck/neck-scale-horiz-incr": .9,
                   "neck/neck-scale-depth-incr": .7, "head/head-square": .8, "head/head-age-incr": .8, "chin/chin-prognathism-incr": 1, "chin/chin-width-incr": 1,
                   "chin/chin-bones-incr": 1, "chin/chin-height-incr": .5, "nose/nose-compression-compress": 1, "nose/nose-width1-incr": .8, "nose/nose-width2-incr": 1,
                   "nose/nose-width3-incr": 1, "nose/nose-nostrils-width-incr": .8, "forehead/forehead-trans-forward": .9, "forehead/forehead-scale-vert-decr": .5,
                   "mouth/mouth-scale-horiz-incr": .9, "mouth/mouth-lowerlip-volume-incr": .8, "mouth/mouth-angles-down": .8, "ears/l-ear-shape-pointed": 1, "ears/r-ear-shape-pointed": 1,
                   "ears/l-ear-scale-incr": .6, "ears/r-ear-scale-incr": .6}),
    "woman": (1.68, {M + "caucasian-female-young": 1, M + "universal-female-young-averagemuscle-averageweight": 1, "head/head-oval": .5, "chin/chin-width-decr": .7, "chin/chin-height-decr": .25, "chin/chin-triangle": .25,
                      "eyes/l-eye-scale-incr": .55, "eyes/r-eye-scale-incr": .55, "nose/nose-scale-horiz-decr": .45, "nose/nose-scale-depth-decr": .25, "nose/nose-point-up": .3, "nose/nose-hump-decr": .3,
                      "mouth/mouth-upperlip-volume-incr": .6, "mouth/mouth-lowerlip-volume-incr": .4, "mouth/mouth-scale-horiz-decr": .2, "mouth/mouth-angles-up": .25,
                      "cheek/l-cheek-bones-incr": .4, "cheek/r-cheek-bones-incr": .4, "neck/neck-scale-horiz-decr": .6, "neck/neck-scale-depth-decr": .4}),
    "woman_old": (1.60, {M + "caucasian-female-old": 1, M + "universal-female-old-averagemuscle-averageweight": 1, "head/head-age-incr": .8}),
    "man_old": (1.72, {M + "caucasian-male-old": 1, M + "universal-male-old-averagemuscle-averageweight": 1, "nose/nose-hump-incr": .6}),
    "man_strong": (1.84, {M + "caucasian-male-young": .75, M + "caucasian-male-old": .25, M + "universal-male-young-maxmuscle-averageweight": .45, M + "universal-male-young-maxmuscle-maxweight": .55,
                          "chin/chin-width-incr": .8, "neck/neck-scale-horiz-incr": .5, "nose/nose-width2-incr": .5}),
}


def _kin(base, grow=1.0, **more):
    """Un frère du corps `base` : mêmes muscles, autre visage."""
    h, t = BODIES[base]
    t = {k: v for k, v in t.items() if base == "orc" or not k.startswith(("nose", "chin", "forehead", "head"))}
    both = lambda k: [k.replace("lr-", s + "-") for s in "lr"] if "lr-" in k else [k]
    return (h * grow, t | {q: v for k, v in more.pop("t").items() for q in both(k)})


BODIES |= {
    # La brune : visage plus long, pommettes, nez droit.
    "woman_b": _kin("woman", 1.02, t={"head/head-oval": .2, "head/head-age-incr": .2, "chin/chin-width-decr": .4, "chin/chin-triangle": .5, "nose/nose-scale-horiz-decr": .35, "nose/nose-greek-incr": .4,
                                      "cheek/lr-cheek-bones-incr": .8, "cheek/lr-cheek-volume-decr": .3, "eyes/lr-eye-corner2-up": .4, "eyebrows/eyebrows-angle-up": .3}),
    # Brune la sergente : mâchoire carrée, nez cassé, la quarantaine.
    "woman_c": _kin("woman", 1.05, t={"head/head-age-incr": .9, "head/head-square": .5, "head/head-rectangular": .2, "chin/chin-width-incr": .5, "chin/chin-height-incr": .2, "nose/nose-hump-incr": .7, "nose/nose-width2-incr": .5,
                                      "cheek/lr-cheek-bones-incr": .6, "eyes/lr-eye-eyefold-down": .4, "eyebrows/eyebrows-trans-down": .4, "mouth/mouth-scale-horiz-incr": .35}),
    # Odile la rebouteuse : visage fin, grands yeux cernés.
    "woman_d": _kin("woman", .98, t={"head/head-age-incr": .5, "head/head-rectangular": .4, "head/head-fat-decr": .6, "nose/nose-scale-vert-incr": .4, "nose/nose-scale-horiz-decr": .5, "nose/nose-point-down": .2, "cheek/lr-cheek-inner-decr": .6,
                                      "cheek/lr-cheek-bones-incr": .6, "eyes/lr-eye-bag-incr": .5, "eyes/lr-eye-scale-incr": .3, "chin/chin-width-decr": .5, "chin/chin-height-incr": .2}),
    "boy": (1.24, {M + "caucasian-male-child": 1, M + "universal-male-child-averagemuscle-averageweight": 1}),
    "girl": (1.17, {M + "caucasian-female-child": 1, M + "universal-female-child-averagemuscle-averageweight": 1}),
    # Le sec : long visage, nez busqué, joues creuses.
    "human_b": _kin("human", 1.01, t={"head/head-age-incr": .8, "head/head-rectangular": .7, "head/head-fat-decr": .8, "nose/nose-hump-incr": .9, "nose/nose-scale-vert-incr": .5, "nose/nose-point-down": .5,
                                "cheek/lr-cheek-inner-decr": .9, "cheek/lr-cheek-bones-incr": .7, "eyes/lr-eye-bag-incr": .7, "eyes/lr-eye-eyefold-down": .5, "mouth/mouth-scale-horiz-incr": .3, "chin/chin-height-incr": .4}),
    # Le costaud : face carrée, nez cassé, arcades lourdes.
    "human_c": _kin("human", .99, t={"head/head-age-incr": .6, "head/head-square": .8, "head/head-fat-incr": .4, "nose/nose-compression-compress": .4, "nose/nose-width2-incr": .8, "nose/nose-width3-incr": .6, "nose/nose-trans-in": .5,
                                "chin/chin-width-incr": .9, "chin/chin-cleft-incr": .7, "eyebrows/eyebrows-trans-down": .8, "eyebrows/eyebrows-trans-forward": .6, "forehead/forehead-nubian-decr": .5, "mouth/mouth-angles-down": .5, "eyes/lr-eye-scale-decr": .4}),
    # Le jeune : visage rond, nez court, lèvres pleines.
    "human_d": _kin("human", .98, t={"head/head-age-decr": .3, "head/head-oval": .7, "nose/nose-hump-decr": .5, "nose/nose-point-up": .6, "nose/nose-scale-vert-decr": .4, "mouth/mouth-lowerlip-volume-incr": .5, "mouth/mouth-upperlip-volume-incr": .4,
                                "cheek/lr-cheek-volume-incr": .5, "eyes/lr-eye-scale-incr": .2, "chin/chin-width-decr": .3, "chin/chin-prominent-incr": .2}),
    "orc_f": _kin("orc", .90, t={"torso/torso-vshape-incr": .1, "torso/torso-scale-horiz-incr": .1, "neck/neck-scale-horiz-incr": .1, "neck/neck-scale-depth-incr": .1, "head/head-square": .2, "head/head-age-incr": .2,
                                 "chin/chin-width-incr": .3, "chin/chin-prognathism-incr": .6, "chin/chin-bones-incr": .3, "chin/chin-height-incr": .1, "nose/nose-width1-incr": .3, "nose/nose-width3-incr": .5, "forehead/forehead-trans-forward": .2, "mouth/mouth-angles-down": .1,
                                 M + "caucasian-male-young": 0, M + "african-male-young": 0, M + "universal-male-young-maxmuscle-averageweight": 0, M + "universal-male-young-maxmuscle-maxweight": 0,
                                 M + "caucasian-female-young": .4, M + "african-female-young": .6, M + "universal-female-young-maxmuscle-averageweight": .8, M + "universal-female-young-averagemuscle-averageweight": .2}),
    "orc_old": _kin("orc", .95, t={"head/head-age-incr": 1.0, "cheek/lr-cheek-inner-decr": .9, "eyes/lr-eye-bag-incr": .9, "nose/nose-hump-incr": .8}),
    "orc_kid": _kin("orc", 1.22 / 1.93, t={M + "caucasian-male-young": 0, M + "african-male-young": 0, M + "universal-male-young-maxmuscle-averageweight": 0, M + "universal-male-young-maxmuscle-maxweight": 0,
                                 M + "caucasian-male-child": .5, M + "african-male-child": .5, M + "universal-male-child-averagemuscle-averageweight": 1, "head/head-age-incr": 0, "neck/neck-scale-horiz-incr": .1, "neck/neck-scale-depth-incr": .1, "torso/torso-scale-horiz-incr": .1, "chin/chin-bones-incr": .2, "chin/chin-width-incr": .4}),
    "orc_b": _kin("orc", .99, t={"head/head-invertedtriangular": .5, "head/head-fat-incr": .6, "nose/nose-hump-incr": .9, "nose/nose-compression-compress": .3, "cheek/lr-cheek-bones-incr": 1, "eyes/lr-eye-bag-incr": 1, "mouth/mouth-scale-vert-incr": .6}),
}


class Maker:
    def __init__(self, kind, hero=None):
        height, targets = BODIES[kind]
        targets = {k: v for k, v in targets.items() if os.path.exists(MH + "targets/" + k + ".target")}
        self.kind, self.b = kind.split("_")[0] if kind.startswith(("human", "orc")) else kind, Body(rig, targets, height)
        self.k = height / 1.8
        b = self.b; self.hero = hero
        if hero is not None:      # style héroïque : extrémités plus fortes (tools/heroique.py)
            H.enfler(b, **hero)
        self.torso = b.region(lambda n: n.startswith(("hips", "spine", "neck", "shoulder")))
        self.trunk = b.region(lambda n: n.startswith(("hips", "spine", "thigh")))
        self.leg = {s: b.region(lambda n, s=s: n in (f"thigh.{s}", f"shin.{s}", f"foot.{s}", f"toe.{s}")) for s in "LR"}
        self.arm = {s: b.region(lambda n, s=s: n in (f"upper_arm.{s}", f"forearm.{s}", f"hand.{s}")) for s in "LR"}
        self.parts = []

    def add(self, *parts, W=None, **bones):
        for p in parts:
            p.tag = sys._getframe(1).f_code.co_name      # quelle pièce : la ciselure s'en sert
            if bones:
                p.rigid(rig, **bones)
            elif p.W is None:
                p.W = self.b.weights_at(p.V, W)
            bad = [n for n, a in (("V", p.V), ("W", p.W), ("ao", p.ao), ("UV", np.array([c for f in p.UV for c in f]))) if not np.isfinite(a).all()]
            if bad:
                print("NaN", bad, p.mat, sys._getframe(1).f_code.co_name, sys._getframe(1).f_lineno)
            self.parts.append(p)
        return parts[0]

    def flesh(self, test, mat="skin", grow=0.0):
        """Peau visible (ou gant, si on la décolle)."""
        b = self.b
        keep = np.array([test(n[4:]) for n in b.dom])
        F, UV = [], []
        for f in b.faces["body"]:
            ids = [c[0] for c in f]
            if any(keep[i] for i in ids):
                F.append(ids)
                UV.append([tuple(b.vt[c[1]]) for c in f])
        used = sorted({i for f in F for i in f})
        back = {i: k for k, i in enumerate(used)}
        p = Part(b.V[used], [[back[i] for i in f] for f in F], UV, mat, b.W[used], angle=180)
        if grow:
            p.V = p.V + p.vertex_normals() * grow
        self.parts.append(p)
        return p

    def eyes(self, mat="eye"):
        b = self.b
        for s in "lr":
            fs = b.faces[f"helper-{s}-eye"]
            used = sorted({c[0] for f in fs for c in f})
            V = b.V[used]
            c, R = (V.min(0) + V.max(0)) / 2, np.ptp(V, axis=0)[0] / 2
            # Globe maison, pôle vers l'avant : UV = position vue de face (1 = bord), pour dessiner iris et pupille.
            P, F, UV = [], [], []
            for i in range(9):
                a = math.pi * .5 * i / 8
                for j in range(16):
                    t = 2 * math.pi * j / 16
                    P.append(c + R * np.array([math.sin(a) * math.cos(t), math.sin(a) * math.sin(t), math.cos(a) * 1.0]))
            at = lambda q: tuple((P[q] - c)[:2] / R * .5 + .5)
            for i in range(8):
                for j in range(16):
                    k = (j + 1) % 16
                    f = [i * 16 + j, (i + 1) * 16 + j, (i + 1) * 16 + k, i * 16 + k]
                    F.append(f); UV.append([at(q) for q in f])
            p = Part(P, F, UV, mat, angle=180)
            p.ao = .95 - .50 * np.clip((p.V[:, 1] - c[1]) / (.45 * R), 0, 1)
            self.add(p, head=1)

    def line(self, a, b, n, t0=0.0, t1=1.0):
        a, b = self.b.p(a) if isinstance(a, str) else np.array(a), self.b.p(b) if isinstance(b, str) else np.array(b)
        return [a + (b - a) * t for t in np.linspace(t0, t1, n)]

    # --- pièces communes -------------------------------------------------
    def sleeve(self, s, t0, t1, grow, mat, n=12, src=("upper_arm", "forearm"), **kw):
        return loft(self.line(f"{src[0]}.{s}", f"{src[1]}.{s}", n, t0, t1), U, Z, self.arm[s][0], grow=grow, mat=mat, rmax=.2 * self.k, **kw)

    def legging(self, s, a, c, t0, t1, grow, mat, n=12, **kw):
        return loft(self.line(f"{a}.{s}", f"{c}.{s}", n, t0, t1), Z, X, self.leg[s][0], grow=grow, mat=mat, rmax=.24 * self.k, **kw)

    def boots(self, s, mat="leather_dark", plates=None, tall=.45):
        b, k = self.b, self.k
        x = b.p(f"foot.{s}")[0]
        foot = b.V[[i for i, d in enumerate(b.dom) if d in (f"DEF-foot.{s}", f"DEF-toe.{s}") and i < 13380]]
        z0, z1 = foot[:, 2].min() - .008, foot[:, 2].max() + .012
        xc = foot[:, 0].mean()
        rings = []
        for t in np.linspace(0, 1, 15):
            z = z0 + (z1 - z0) * t
            near = foot[np.abs(foot[:, 2] - z) < .03]
            w = (np.ptp(near[:, 0]) / 2 + .010) * (min(1, math.sqrt(max(0, 1 - max(0, (t - .72) / .28) ** 2.2))) * .94 + .06) * min(1, .72 + t * 2)
            h = min(near[:, 1].max() + .008, .13 * k) * (1 - max(0, (t - .8) / .2) ** 2 * .55)
            xm = near[:, 0].mean() * .6 + xc * .4
            rings.append([(xm + w * math.copysign(abs(math.cos(a)) ** .8, math.cos(a)), max(0.0, h * .46 + h * .54 * math.copysign(abs(math.sin(a)) ** .75, math.sin(a))), z) for a in np.arange(16) * math.pi / 8])
        V, F, UV = np.array(rings).reshape(-1, 3), [], []
        for i in range(14):
            for j in range(16):
                j2 = (j + 1) % 16
                F.append([i * 16 + j, i * 16 + j2, (i + 1) * 16 + j2, (i + 1) * 16 + j])
                UV.append([(j * .02, i * .02), (j * .02 + .02, i * .02), (j * .02 + .02, i * .02 + .02), (j * .02, i * .02 + .02)])
        for i, r in ((0, range(15, -1, -1)), (14, range(16))):
            F.append([i * 16 + j for j in r]); UV.append([(0, 0)] * 16)
        p = Part(V, F, UV, plates or mat, angle=60)
        if p.face_normals()[16 * 7 + 4] @ U < 0:
            p.F = [f[::-1] for f in F]; p.UV = [u[::-1] for u in UV]
        p.ao = .45 + .55 * np.clip(V[:, 1] / .1, 0, 1)
        self.add(p, W=self.leg[s])
        # Tige de la botte.
        if not plates:
            self.add(self.legging(s, "shin", "foot", tall, .99, lambda t, a: .026 - .010 * t, mat, n=8, soft=(1.5, 1)).solid(.004), W=self.leg[s])
        else:
            # Soleret : lames articulées, marquées par leurs arêtes.
            for i in range(4, 14, 2):
                arc = np.array([rings[i][j] for j in range(0, 9)])
                self.add(cord(list(arc + [0, .0015, 0]), .0042, plates), W=self.leg[s])
            self.add(self.legging(s, "shin", "foot", .80, 1.0, .010, "mail", n=5, soft=(1.5, 1)), W=self.leg[s])

    def knee(self, s, mat="steel", trim="brass"):
        p, k = self.b.p(f"shin.{s}"), self.k
        cop = ball(p + [0, .0, .012], np.array([.071, .082, .078]) * k, mat, n=8, m=20, top=0, bottom=math.pi)
        keep = [i for i, f in enumerate(cop.F) if cop.V[f].mean(0)[2] > p[2] + .022]
        cop.F = [cop.F[i] for i in keep]; cop.UV = [cop.UV[i] for i in keep]
        # Arête médiane.
        cop.V[:, 2] += .012 * np.exp(-((cop.V[:, 0] - p[0]) / .014) ** 2) * (cop.V[:, 2] > p[2] + .03)
        w = {f"shin__{s}": .55, f"thigh__{s}": .45}
        self.add(cop.solid(.003), **w)
        sgn = 1 if s == "L" else -1
        disc = ball(p + [sgn * .074 * k, 0, .005], np.array([.012, .046, .046]) * k, mat, n=6, m=14)
        self.add(disc, **w)
        self.add(ball(p + [sgn * .087 * k, 0, .005], np.array([.008, .011, .011]) * k, trim, n=4, m=8), **w)

    def elbow(self, s, mat="steel", trim="brass"):
        p, k = self.b.p(f"forearm.{s}"), self.k
        cop = ball(p + [0, .0, -.008], np.array([.066, .058, .062]) * k, mat, n=8, m=20)
        keep = [i for i, f in enumerate(cop.F) if cop.V[f].mean(0)[2] < p[2] + .006]
        cop.F = [cop.F[i] for i in keep]; cop.UV = [cop.UV[i] for i in keep]
        w = {f"forearm__{s}": .5, f"upper_arm__{s}": .5}
        self.add(cop.solid(.003), **w)
        self.add(ball(p + [0, 0, -.071 * k], np.array([.011, .011, .009]) * k, trim, n=4, m=8), **w)

    def pauldron(self, s, lames=4, mat="steel", trim="brass", r=.098, wide=1.0):
        """Spallière : lames qui se recouvrent, de l'épaule au haut du bras."""
        if self.hero is not None:
            return H.epauliere(self, s, mat, trim or "iron", R=.112 + .012 * lames, tiers=1 if lames < 4 else 2, rim=.0092, rivets=7)
        b, k, sg = self.b, self.k, 1 if s == "L" else -1
        o = b.p(f"upper_arm.{s}") + [0, -.012, -.004]
        for i in range(lames):
            a, c = -.085 * wide + .05 * i, -.085 * wide + .05 * i + .066
            R = (r - .0035 * i) * k
            cen = [o + [sg * k * x, 0, 0] for x in np.linspace(a, c, 5)]
            bulge = lambda t, th, i=i, R=R: R * (1 + (.03 * math.sin(t * math.pi))) * (1 - (.34 * (1 - t) ** 2 if i == 0 else 0)) * (1.0 + .05 * math.cos(th))
            lam = loft(cen, U, Z, None, M=23, arc=(-1.75, 1.75), mat=mat, radius=bulge, grow=0)
            q = min(1, i / 2)
            w = {f"shoulder__{s}": 1 - .8 * q - .15, f"upper_arm__{s}": .8 * q + .15}
            self.add(lam.solid(.003), **w)
            # Filet de laiton et rivets sur le bord visible.
            edge = Part(lam.V[-46:], [[j, j + 1, j + 24, j + 23] for j in range(22)], [[(0, 0)] * 4] * 22, trim)
            line = [lam.V[4 * 23 + j] for j in range(23)]
            if trim:
                self.add(cord(line, .0032 * k, trim), **w)
                for j in (3, 11, 19):
                    self.add(ball(lam.V[3 * 23 + j], [.0055 * k] * 3, trim, n=4, m=6), **w)

    def belt(self, y, grow, mat="leather", h=.045, buckle="brass", bones=None):
        if self.hero is not None:
            return H.ceinturon(self, y, mat, buckle, h=h * 1.55, grow=grow + .003, boss=.050, device="iron")
        b = self.b
        c = [(0, y + h * (t - .5), b.p("hips")[2] - .005) for t in (0, .33, .67, 1)]
        p = loft(c, Z, X, self.trunk[0], M=40, grow=lambda t, a: grow + .004 * math.sin(t * math.pi), mat=mat, soft=(3, 1))
        w = bones or {"hips": .7, "spine__001": .3}
        self.add(p.solid(.004), **w)
        front = p.V[40]
        self.add(box(front + [0, h * .2, .004], (.05, h * 1.25, .008), buckle), **w)
        self.add(box(front + [0, h * .2, .008], (.03, h * .8, .008), "dark"), **w)
        self.add(box(front + [.034, -.09, .006], (.03, .2, .006), mat, rot=[[1, .08, 0], [-.08, 1, 0], [0, 0, 1]]), **{"hips": .6, "thigh__L": .4})
        side = p.V[40 + 10]
        self.add(box(side + [.022, -.03, .01], (.05, .09, .1), mat, bevel=.25), **{"hips": 1})
        self.add(box(side + [.049, -.005, .01], (.006, .05, .104), mat, bevel=.25), **{"hips": 1})

    def skirt(self, y0, y1, grow, mat, folds=7, depth=.018, flare=.10, slits=True, trim=None, n=16, M_=72):
        """Jupe plissée, fendue devant et derrière pour laisser passer les jambes."""
        b = self.b
        zc = b.p("hips")[2]
        c = [(0, y0 + (y1 - y0) * t, zc) for t in np.linspace(0, 1, n)]
        waist = loft([c[0], c[0] - U * .001], Z, X, self.trunk[0], M=M_, grow=0, soft=(3, 0))
        r0 = np.linalg.norm(waist.V[:M_] - np.array(c[0]), axis=1)
        hip = loft([(0, b.p("thigh.L")[1] - .02, zc), (0, b.p("thigh.L")[1] - .021, zc)], Z, X, self.trunk[0], M=M_, grow=0, soft=(4, 0))
        r1 = np.linalg.norm(hip.V[:M_] - np.array([0, b.p("thigh.L")[1] - .02, zc]), axis=1)
        drop = max(.05, y0 - b.p("thigh.L")[1])
        rng = np.random.default_rng(4)
        ph = rng.uniform(0, 6, 3)

        def rad(t, a):
            j = int(round(a / (2 * math.pi) * M_)) % M_
            d = (y0 - y1) * t
            base = max(r0[j], r0[j] + (r1[j] - r0[j]) * min(1, d / drop))
            wave = math.sin(a * folds + ph[0]) * .6 + math.sin(a * (folds * 2 - 3) + ph[1]) * .3 + math.sin(a * 3 + ph[2] + t * 2) * .25
            gap = math.exp(-((math.sin(a)) / .13) ** 2) * .35 if slits else 0
            return base + grow + flare * t ** 1.2 + depth * wave * t - gap * .05 * t
        p = loft(c, Z, X, None, M=M_, radius=rad, grow=0, mat=mat, angle=75)
        if slits:
            # Fente devant et derrière, sous l'entrejambe.
            cut = [i for i, f in enumerate(p.F) if p.V[f].mean(0)[1] < b.p("thigh.L")[1] - .10 and abs(p.V[f].mean(0)[0]) < .012]
            p.F = [f for i, f in enumerate(p.F) if i not in set(cut)]
            p.UV = [f for i, f in enumerate(p.UV) if i not in set(cut)]
        # Le tissu suit les cuisses, puis un peu les genoux.
        y_h, W = b.p("thigh.L")[1], np.zeros((len(p.V), len(rig.names)))
        for i, v in enumerate(p.V):
            t = np.clip((y_h + .07 - v[1]) / .26, 0, 1) * (.97 if slits else .55)
            lr = np.clip(.5 + v[0] / .16, 0, 1)
            W[i, rig.index["DEF-hips"]] = 1 - t
            W[i, rig.index["DEF-thigh.L"]] = t * lr
            W[i, rig.index["DEF-thigh.R"]] = t * (1 - lr)
        p.W = W
        depth_ = np.linalg.norm(p.V[:, [0, 2]] - np.array([0, zc]), axis=1).reshape(n, M_)
        rel = depth_ - (np.roll(depth_, 2, 1) + np.roll(depth_, -2, 1)) / 2
        p.ao = np.clip(.9 + rel.reshape(-1) * 22, .45, 1.0) * np.repeat(np.linspace(1, .78, n), M_)
        p.tag = "skirt"
        self.parts.append(p)
        if trim:
            for q in p.edge_trim(.005, trim, pick=lambda v: v[:, 1].min() < y1 + .03):
                self.parts.append(q)
        return p

    def write(self, name, fine=None):
        if fine:      # relief fin cuit dans une image (voir ciselure.py)
            import ciselure
            ciselure.ciseler(self.parts, fine, ciselure.RECIPES[fine], body=self.b)
        export_glb(OUT + name + ".glb", self.b, self.parts)


def cord(points, r, mat, sides=6):
    """Cordon le long d'une ligne ouverte."""
    P = np.array(points)
    tan = norm(np.gradient(P, axis=0))
    ref = np.where(np.abs(tan[:, 1:2]) > .9, X, U)
    a = norm(np.cross(tan, ref)); b = np.cross(tan, a)
    V = np.concatenate([P[:, None] + r * (math.cos(t) * a[:, None] + math.sin(t) * b[:, None]) for t in np.arange(sides) * 2 * math.pi / sides], 1).reshape(-1, 3)
    F, UV = [], []
    for i in range(len(P) - 1):
        for j in range(sides):
            k = (j + 1) % sides
            F.append([i * sides + j, i * sides + k, (i + 1) * sides + k, (i + 1) * sides + j]); UV.append([(j * r, i * .01), (j * r + r, i * .01), (j * r + r, i * .01 + .01), (j * r, i * .01 + .01)])
    F += [list(range(sides))[::-1], [(len(P) - 1) * sides + j for j in range(sides)]]; UV += [[(0, 0)] * sides] * 2
    return Part(V, F, UV, mat, angle=80)


def great_helm(m, trim="brass"):
    """Heaume fermé : cylindre à l'avant en étrave, vue fendue, croix de laiton, trous d'aération."""
    b, k = m.b, m.k
    hd = b.V[[i for i, d in enumerate(b.dom) if d == "DEF-head" and i < 13380]]
    top, zc = hd[:, 1].max(), (hd[:, 2].min() + hd[:, 2].max()) / 2 - .008
    chin = top - .235 * k
    eye = (b.V[[c[0] for f in b.faces["helper-l-eye"] for c in f]]).mean(0)[1]
    ys = [chin - .035, chin - .01, chin + .03, chin + .07, eye - .014, eye + .005, eye + .035, top - .035, top + .002, top + .014]
    wide = [1.10, 1.06, 1.03, 1.02, 1.01, 1.0, .99, .95, .86, .60]

    def rad(t, a):
        i = int(round(t * 9))
        rx, rz = .104 * k, .128 * k
        r = 1 / math.sqrt((math.sin(a) / rx) ** 2 + (math.cos(a) / rz) ** 2)
        ridge = .016 * k * math.exp(-(a if a < math.pi else a - 2 * math.pi) ** 2 / .05) if i < 9 else 0
        return r * wide[i] + ridge * min(1, wide[i])
    shell_ = loft([(0, y, zc) for y in ys], Z, X, None, M=40, radius=rad, grow=0, mat="steel", angle=30)
    # Fentes de visée : deux, séparées par l'arête.
    gone = {4 * 40 + j for j in list(range(1, 7)) + list(range(33, 39))}
    shell_.F = [f for i, f in enumerate(shell_.F) if i not in gone]; shell_.UV = [f for i, f in enumerate(shell_.UV) if i not in gone]
    cap = [9 * 40 + j for j in range(40)]
    if (np.cross(shell_.V[cap[1]] - shell_.V[cap[0]], shell_.V[cap[10]] - shell_.V[cap[0]]))[1] < 0:
        cap = cap[::-1]
    shell_.F.append(cap); shell_.UV.append([(shell_.V[i][0], shell_.V[i][2]) for i in cap])
    m.add(shell_.solid(.0045), head=1)
    R = lambda y, a, g=0.0: np.array([0, y, zc]) + (np.interp(y, ys, [rad(i / 9, a) for i in range(10)]) + g) * np.array([math.sin(a), 0, math.cos(a)])
    m.add(cord([R(y, 0, .002) for y in np.linspace(chin - .034, top - .01, 14)], .0062 * k, trim), head=1)
    for e in (-.019, .010):
        m.add(cord([R(eye + e, a, .002) for a in np.linspace(-1.25, 1.25, 26)], .0042 * k, trim), head=1)
    for y, r in ((chin - .035, .0045), (top + .001, .004)):
        ring = [R(y, a, .001) for a in np.linspace(0, 2 * math.pi, 41)]
        m.add(cord(ring, r * k, "steel"), head=1)
    for sgn in (1, -1):
        for iy in range(4):
            for ia in range(4):
                if (ia + iy) % 2 == 0:
                    m.add(ball(R(eye - .045 - .019 * iy, sgn * (.28 + .15 * ia), -.0005), [.0042 * k] * 3, "dark", n=4, m=6), head=1)
        for y in (chin + .0, top - .03):
            for a in (.7, 1.5, 2.3):
                m.add(ball(R(y, sgn * a), [.005 * k] * 3, trim, n=4, m=6), head=1)
    m.add(ball((0, (top + chin) / 2, zc), np.array([.088, .12, .108]) * k, "dark", n=8, m=12), head=1)


def coif(m, mat="mail", low=-.085, grow=.016, high=.05):
    """Camail : col de mailles du menton aux épaules."""
    b, k = m.b, m.k
    n = b.p("neck"); y0 = b.p("head")[1] + high * k; y1 = n[1] + low * k
    src = b.region(lambda q: q.startswith(("neck", "head", "spine", "shoulder")))[0]
    c = [(0, y, n[2] + .012 + .02 * max(0, (y - n[1]) / .1)) for y in np.linspace(y0, y1, 14)]
    p = loft(c, Z, X, src, M=44, grow=lambda t, a: grow + .012 * t, mat=mat, soft=(2.5, 1.2), rmax=.34 * k, angle=80)
    r = np.linalg.norm(p.V - np.repeat(np.array(c), 44, 0), axis=1)
    lim = np.interp(np.repeat(np.linspace(0, 1, 14), 44), [0, .35, 1], [.10, .125, .235]) * k
    p.V = np.repeat(np.array(c), 44, 0) + (p.V - np.repeat(np.array(c), 44, 0)) * np.minimum(1, lim / r)[:, None]
    # Le col repose sur les épaules : il ne passe jamais à travers le vêtement du dessous.
    for i, v in enumerate(p.V):
        co, no, _, far = b.bvh.find_nearest(Vector(v), .15)
        if co is not None and i >= 44 * 6:
            gap = (Vector(v) - co).dot(no)
            if gap < grow + .011:
                p.V[i] = np.array(co + no * (grow + .011))
    # Bord régulier : les creux et les pointes du cou ne se voient pas dans l'étoffe.
    q = p.V - np.repeat(np.array(c), 44, 0)
    r = np.linalg.norm(q, axis=1)
    even = gaussian_filter(r.reshape(14, 44), (.6, 2.2), mode=("nearest", "wrap")).ravel()
    p.V = p.V + q * (np.maximum(even, r * (.97 if high > -.08 else .90)) / r - 1)[:, None]
    p.ao = np.repeat(np.linspace(.55, 1, 14), 44)
    m.add(p.solid(.005))


def hauberk(m, mat="mail", sleeve_to=.95, grow=.013):
    """Chemise de mailles : tronc et manches d'une seule pièce, taillée dans la surface du corps."""
    b, k = m.b, m.k
    ok = lambda q: q.startswith(("hips", "spine", "neck", "shoulder", "upper_arm", "forearm", "thigh"))
    polys = b.region(ok, ("helper-tights",))[1]
    ex = b.p("upper_arm.L")[0] + (b.p("forearm.L")[0] - b.p("upper_arm.L")[0]) * sleeve_to
    planes = [((ex, 0, 0), (-1, 0, 0)), ((-ex, 0, 0), (1, 0, 0)), ((0, b.p("thigh.L")[1] - .03, 0), (0, 1, 0)), ((0, b.p("neck")[1] + .02, 0), (0, -1, 0))]
    p = shell(b, polys, mat, grow, planes, level=1, smooth=10)
    p.W = None
    m.add(p)
    return p


def panel(m, polys, mat, grow, half, y0, y1, neck, front=True, smooth=14, level=1):
    """Pan de tissu ou plastron taillé devant ou derrière le tronc."""
    b = m.b
    zc = b.p("spine.003")[2]
    s = 1 if front else -1
    planes = [((half, 0, 0), (-1, 0, 0)), ((-half, 0, 0), (1, 0, 0)), ((0, y0, 0), (0, 1, 0)), ((0, y1, 0), (0, -1, 0)), ((0, 0, zc + s * .0), (0, 0, s))]
    return shell(b, polys, mat, grow, planes, level=level, smooth=smooth)


def applique(m, over, name, center, size, front=True, lift=.004, n=14):
    """Emblème posé sur le tissu : une pièce carrée qui épouse la surface, texture `embleme_<name>` découpée."""
    V = np.vstack([p.V for p in over])
    off, F = 0, []
    for p in over:
        F += [[i + off for i in f] for f in p.F]
        off += len(p.V)
    bvh = BVHTree.FromPolygons([Vector(v) for v in V], F)
    s = 1 if front else -1
    pts = []
    for i in range(n + 1):
        for j in range(n + 1):
            x, y = center[0] + s * size * (2 * i / n - 1), center[1] + size * (2 * j / n - 1)
            h = bvh.ray_cast(Vector((x, y, s * .6)), Vector((0, 0, -s)), 1.0)
            pts.append((x, y, (h[0][2] if h[0] is not None else 0) + s * lift))
    faces = [[i * (n + 1) + j, (i + 1) * (n + 1) + j, (i + 1) * (n + 1) + j + 1, i * (n + 1) + j + 1] for i in range(n) for j in range(n)]
    uv = [[(q // (n + 1) / n, 1 - q % (n + 1) / n) for q in f] for f in faces]
    return Part(pts, faces, uv, "emblem_" + name, angle=80)


def halves(part, mat2):
    """Mi-parti : la moitié droite du vêtement change de teinte."""
    right = [i for i, f in enumerate(part.F) if part.V[f].mean(0)[0] < 0]
    o = Part(part.V, [part.F[i] for i in right], [part.UV[i] for i in right], mat2, part.W, part.ao, part.angle); o.tag = getattr(part, "tag", "")
    keep = sorted(set(range(len(part.F))) - set(right))
    part.F, part.UV = [part.F[i] for i in keep], [part.UV[i] for i in keep]
    return o


def surcoat(m, mat="cloth", low=None, trim="brass", second=None, emblem=None, shoulders=-.03, grow=.027, flare=.15):
    b = m.b
    waist = b.p("spine.001")[1] - .01
    polys = b.region(lambda q: q.startswith(("hips", "spine", "shoulder", "neck")), ("helper-tights",))[1]
    sx, ny = b.p("upper_arm.L")[0] + shoulders, b.p("neck")[1]
    planes = [((0, waist - .03, 0), (0, 1, 0)), ((sx, 0, 0), (-1, 0, 0)), ((-sx, 0, 0), (1, 0, 0)), ((0, ny - .02, 0), (0, -1, 0))]
    wr = lambda p, q: grow + .004 * math.sin(p[1] * 62 + p[0] * 21) * max(0, 1 - abs(p[1] - waist - .05) / .16)
    top = shell(b, polys, mat, wr, planes, level=1, smooth=16)
    top.ao = np.clip(.86 + .14 * np.sin(top.V[:, 1] * 62 + top.V[:, 0] * 21), .6, 1)
    m.add(top)
    if trim:
        for q in top.edge_trim(.0045, trim, pick=lambda v: v[:, 1].max() > waist + .1):
            m.add(q)
    if emblem:
        for front in (True, False):
            m.add(applique(m, [top], emblem, (0, b.p("spine.003")[1] + .07 * m.k), .105 * m.k, front))
    sk = m.skirt(waist, low if low is not None else b.p("shin.L")[1] - .02, grow + .001, mat, trim=trim, flare=flare)
    if second:
        m.parts += [halves(top, second), halves(sk, second)]
    return waist


def hands(m, mat="skin", grow=0.0):
    m.flesh(lambda n: n.startswith(("hand", "f_", "thumb")), mat, grow)


def brows(m, e, mat, thick):
    """Sourcils modelés : un arc effilé posé sur l'arcade."""
    k = m.k
    for s in (1, -1):
        pts = []
        for t in np.linspace(0, 1, 9):
            x, y = s * (.0125 + .036 * t) * k, e[1] + (.0150 + .0042 * math.sin(math.pi * t ** 1.3) - .0042 * t) * k
            hit = m.b.bvh.ray_cast(Vector((x, y, .6)), Vector((0, 0, -1)), 1.0)[0]
            if hit is not None:
                pts.append(np.array(hit) + [0, 0, .0002])
        if len(pts) < 5:
            continue
        q = cord(pts, 1.0, mat, sides=6)
        for i in range(len(pts)):
            f = i / (len(pts) - 1)
            r = np.array([1, 1, .42]) * thick * k * (.35 + 1.5 * f ** .5 * (1 - f) ** .7)
            q.V[i * 6:i * 6 + 6] = pts[i] + (q.V[i * 6:i * 6 + 6] - pts[i]) * r
        m.add(q, head=1)


def face(m, mat="skin", beard=.6, brow=.4, lash="hair", scalp=3):
    """Tête nue : sourcils modelés et yeux à part ; poils et lèvres viennent de tools/make_face.py."""
    b = m.b
    p = m.flesh(lambda n: n in ("head", "neck"), mat)
    e = np.array([b.V[[c[0] for f in b.faces[f"helper-{s}-eye"] for c in f]].mean(0) for s in "lr"])
    k = m.k
    if mat == "orc_skin":
        # Arcade lourde, froncée vers le nez : sans elle, l'orc a l'air triste.
        V = p.V.copy()
        x, dy, front = np.abs(V[:, 0]), V[:, 1] - (e[0][1] + .0135 * k), np.clip((V[:, 2] - e[0][2] + .030 * k) / (.030 * k), 0, 1)
        out = np.clip((.062 * k - x) / (.022 * k), 0, 1)
        ridge = np.exp(-(dy / (.0075 * k)) ** 2) * out * front
        V[:, 2] += .0085 * k * ridge
        V[:, 1] -= .0075 * k * np.exp(-(dy / (.0100 * k)) ** 2) * np.exp(-(x / (.021 * k)) ** 2) * front
        V[:, 1] += .0020 * k * ridge * np.clip(x / (.040 * k) - .6, 0, 1)
        p.V = V
    p.mask = np.zeros(len(p.V))
    for i, v in enumerate(p.V):
        d = min(abs(v[0] - e[0][0]), abs(v[0] - e[1][0]))
        if d < .021 * k and .012 * k < v[1] - e[0][1] < .021 * k and v[2] > e[0][2]:
            p.ao[i] = .88
        elif d < .018 * k and abs(v[1] - e[0][1]) < .010 * k and v[2] > e[0][2] - .005:
            p.ao[i] = .85
    # Réglage du visage lu par la matière : partie décimale = barbe (0 à 0,9), entier = cheveux peints (0 à 3, +4 si gris).
    p.mask += .9 * min(1, (1 - beard) * 1.1) + scalp + (4 if "grey" in lash else 0)
    m.eyes("eye_orc" if mat == "orc_skin" else "eye")
    if mat != "orc_skin":
        brows(m, e[0], lash, .0040 - .0020 * brow)
    return e[0]


def head_axes(m):
    b = m.b
    hd = b.V[[i for i, d in enumerate(b.dom) if d == "DEF-head" and i < 13380]]
    eye = b.V[[c[0] for f in b.faces["helper-l-eye"] for c in f]].mean(0)
    up = hd[hd[:, 1] > eye[1] + .03]
    return np.array([0, eye[1], (up[:, 2].min() + up[:, 2].max()) / 2]), np.ptp(up[:, 0]) / 2, np.ptp(up[:, 2]) / 2, hd[:, 1].max()


def kettle_hat(m, mat="steel", trim=None):
    c, rx, rz, top = head_axes(m)
    rx, rz = rx + .012, rz + .014
    k = m.k
    prof = [(.030, 1.72), (.034, 1.70), (.050, 1.32), (.058, 1.12), (.085, 1.09), (.110, 1.0), (.130, .80), (.142, .50), (.147, .16)]
    base = c[1] - .002
    p = loft([(0, base + y * k, c[2]) for y, _ in prof], Z, X, None, M=32, grow=0, mat=mat, angle=45,
             radius=lambda t, a: prof[int(round(t * 8))][1] / math.sqrt((math.sin(a) / (rx + .008)) ** 2 + (math.cos(a) / (rz + .008)) ** 2))
    p.F.append([8 * 32 + j for j in range(32)]); p.UV.append([(0, 0)] * 32)
    if p.face_normals()[-1][1] < 0:
        p.F[-1] = p.F[-1][::-1]
    m.add(p.solid(.0035), head=1)
    for q in [cord([p.V[32 * 4 + j % 32] for j in range(33)], .003, trim or mat)]:
        m.add(q, head=1)
    for j in range(0, 32, 4):
        m.add(ball(p.V[32 * 3 + j] + [0, .012, 0], [.0045] * 3, trim or mat, n=4, m=6), head=1)


def skull(m, prof, mat="steel", grow=.010, M_=32):
    """Calotte de révolution sur la tête : profil (hauteur, rayon relatif), fermée au sommet. Rend la pièce et sa fonction de rayon."""
    c, rx, rz, top = head_axes(m)
    rx, rz, k, n = rx + .012, rz + .014, m.k, len(prof)
    R = lambda i, a: prof[i][1] / math.sqrt((math.sin(a) / (rx + grow)) ** 2 + (math.cos(a) / (rz + grow)) ** 2)
    p = loft([(0, c[1] + y * k, c[2]) for y, _ in prof], Z, X, None, M=M_, grow=0, mat=mat, angle=45, radius=lambda t, a: R(int(round(t * (n - 1))), a))
    p.F.append([(n - 1) * M_ + j for j in range(M_)]); p.UV.append([(0, 0)] * M_)
    if p.face_normals()[-1][1] < 0:
        p.F[-1] = p.F[-1][::-1]
    m.add(p.solid(.0035), head=1)
    ring = lambda y, i, r, mat_: m.add(cord([(0, c[1] + y * k, c[2]) + R(i, a) * np.array([math.sin(a), 0, math.cos(a)]) for a in np.linspace(0, 2 * math.pi, 41)], r, mat_), head=1)
    return p, c, R, ring


def nasal_helm(m, mat="steel", trim="steel", nose=.085):
    """Casque conique à nasal : calotte pointue, cercle riveté, arête au milieu."""
    k = m.k
    prof = [(.018, 1.11), (.045, 1.10), (.075, 1.03), (.105, .89), (.135, .68), (.162, .42), (.182, .17), (.190, .03)]
    p, c, R, ring = skull(m, prof, mat)
    ring(.022, 0, .0055, trim)
    for s in (0, math.pi / 2, math.pi, -math.pi / 2):
        m.add(cord([(0, c[1] + prof[i][0] * k, c[2]) + (R(i, s) + .001) * np.array([math.sin(s), 0, math.cos(s)]) for i in range(8)], .0045, trim), head=1)
    m.add(box((0, c[1] + (.020 - nose / 2) * k, c[2] + R(0, 0) + .003), (.017, nose * k, .006), mat), head=1)
    for a in np.linspace(0, 2 * math.pi, 13)[:-1] + .26:
        m.add(ball((0, c[1] + .036 * k, c[2]) + (R(1, a) + .001) * np.array([math.sin(a), 0, math.cos(a)]), [.0045] * 3, trim, n=4, m=6), head=1)


def skullcap(m, mat="steel", straps=None, low=.022):
    """Cervelière : calotte ronde et basse. `straps` : bandes croisées et rivets (casque rafistolé)."""
    k = m.k
    prof = [(low, 1.08), (low + .022, 1.085), (.075, 1.02), (.100, .90), (.120, .72), (.134, .48), (.142, .20), (.143, .03)]
    p, c, R, ring = skull(m, prof, mat)
    ring(low + .002, 0, .0045, straps or mat)
    if straps:
        for s in (0, math.pi / 2, math.pi, -math.pi / 2):
            m.add(cord([(0, c[1] + prof[i][0] * k, c[2]) + (R(i, s) + .001) * np.array([math.sin(s), 0, math.cos(s)]) for i in range(8)], .008, straps), head=1)
            for i in (1, 3, 5):
                m.add(ball((0, c[1] + prof[i][0] * k, c[2]) + (R(i, s) + .008) * np.array([math.sin(s), 0, math.cos(s)]), [.005] * 3, "iron" if straps != "iron" else "brass", n=4, m=6), head=1)


def spiked_helm(m):
    """Casque d'assaut orque : calotte basse, pointe, garde-nuque de mailles."""
    k = m.k
    prof = [(.012, 1.12), (.040, 1.12), (.072, 1.04), (.100, .90), (.122, .70), (.138, .44), (.148, .20), (.156, .12), (.200, .07), (.245, .01)]
    p, c, R, ring = skull(m, prof, "iron")
    ring(.016, 0, .007, "brass"); ring(.142, 6, .005, "brass")
    nape = loft([(0, c[1] + (.014 - .13 * t) * k, c[2]) for t in np.linspace(0, 1, 7)], Z, X, None, M=23, arc=(math.pi - 1.75, math.pi + 1.75), mat="mail", radius=lambda t, a: R(1, a) + .030 * k * t ** 1.3, grow=0)
    m.add(nape.solid(.004), head=1)


def legion_helm(m, crest=True, high=1.0, trim="brass"):
    """Casque des légions orques : calotte nervurée, couvre-nuque, joues, cimier aux couleurs."""
    c, rx, rz, top = head_axes(m)
    k = m.k
    prof = [(.018, 1.13), (.03, 1.16), (.036, 1.10), (.07, 1.07), (.10, .98), (.125, .80), (.14, .52), (.147, .15)]
    R = lambda i, a: prof[i][1] / math.sqrt((math.sin(a) / (rx + .008)) ** 2 + (math.cos(a) / (rz + .010)) ** 2)
    p = loft([(0, c[1] + y * k, c[2]) for y, _ in prof], Z, X, None, M=32, grow=0, mat="iron", angle=45, radius=lambda t, a: R(int(round(t * 7)), a))
    p.F.append([7 * 32 + j for j in range(32)]); p.UV.append([(0, 0)] * 32)
    if p.face_normals()[-1][1] < 0:
        p.F[-1] = p.F[-1][::-1]
    m.add(p.solid(.004), head=1)
    # Visière, couvre-nuque en éventail, bandeau.
    neck = loft([(0, c[1] + (.02 - .05 * t) * k, c[2]) for t in np.linspace(0, 1, 6)], Z, X, None, M=19, arc=(math.pi - 1.25, math.pi + 1.25), mat="iron",
                radius=lambda t, a: R(1, a) + .055 * k * t ** 1.4, grow=0)
    m.add(neck.solid(.004), head=1)
    m.add(cord([(0, c[1] + .034 * k, c[2]) + R(1, a) * np.array([math.sin(a), 0, math.cos(a)]) for a in np.linspace(0, 2 * math.pi, 41)], .006, trim), head=1)
    for s in (1, -1):
        ch = loft([(0, c[1] + (.02 - .115 * t) * k, c[2]) for t in np.linspace(0, 1, 8)], Z, X, None, M=9, arc=(s * 1.75, s * .80), mat="iron",
                  radius=lambda t, a: R(1, a) + .012 - .010 * t, grow=0)
        mid = s * 1.3
        for i in range(8):
            t = i / 7
            for j in range(9):
                v = ch.V[i * 9 + j]
                zc = ch.V[i * 9 + 4][2]
                v[2] = zc + (v[2] - zc) * (1 - .55 * max(0, t - .45) / .55)
        if ch.face_normals()[20][0] * s < 0:
            ch.F = [f[::-1] for f in ch.F]; ch.UV = [f[::-1] for f in ch.UV]
        m.add(ch.solid(.003), head=1)
        m.add(ball(ch.V[2 * 9 + 2], [.006] * 3, trim, n=4, m=6), head=1)
    if crest:
        pts = [np.array([0, c[1] + .03 * k, c[2]]) + np.array([0, math.sin(a) * (top - c[1] + .012 - .02 * k), math.cos(a) * (rz + .018)]) for a in np.linspace(.55, math.pi - .15, 16)]
        m.add(cord(pts, .010, trim), head=1)
        V, F, UV = [], [], []
        o = np.array([0, c[1] + .03 * k, c[2]])
        for i, q in enumerate(pts):
            d = norm(q - o)
            hgt = .075 * high * k * (1 - abs(i / 15 - .45) ** 2.5 * 1.2)
            for j, (x, h) in enumerate([(-.014, 0), (-.019, .55), (-.008, 1), (.008, 1), (.019, .55), (.014, 0)]):
                V.append(q + d * hgt * h + [x * k, 0, 0])
        for i in range(15):
            for j in range(5):
                F.append([i * 6 + j, i * 6 + j + 1, i * 6 + j + 7, i * 6 + j + 6]); UV.append([(i * .02, j * .02), (i * .02, j * .02 + .02), (i * .02 + .02, j * .02 + .02), (i * .02 + .02, j * .02)])
        for i in (0, 15):
            F.append([i * 6 + j for j in range(6)]); UV.append([(0, 0)] * 6)
        q = Part(V, F, UV, "cloth", angle=50)
        q.ao = np.array([[.55, .85, 1, 1, .85, .55][j % 6] * (1 if (j // 6) % 2 else .82) for j in range(len(V))])
        m.add(q, head=1)


def unit(v):
    v = np.asarray(v, float)
    return v / max(1e-9, np.linalg.norm(v))


def hood(m, mat="cloth", point=True, grow=.012, wide=.74, tall=.088, mid=-.030):
    """Capuche (ou camail de mailles) ouverte sur le visage, et son collet sur les épaules."""
    b, k = m.b, m.k
    c, rx, rz, top = head_axes(m)
    y0, y1 = c[1] - .135 * k, top + grow
    M = 37
    V, F, UV = [], [], []
    # Rangs serrés aux deux bouts de l'ouverture : son bord est un ovale lisse.
    o = c[1] + mid * k
    lo, hi = o - tall * k, o + tall * k
    rows = [y0 + (lo - y0) * t for t in (0, .5)] if y0 < lo - .004 else []
    rows += [o + tall * k * math.sin(a) for a in np.linspace(-math.pi / 2, math.pi / 2, 17)]
    rows += [hi + (y1 - hi) * math.sin(t * math.pi / 2) for t in np.linspace(0, 1, 9)[1:]]
    n = len(rows)
    for i, y in enumerate(rows):
        d = (y - o) / (tall * k)
        gap = wide * math.sqrt(max(0, 1 - d * d)) if abs(d) < .9999 else 0
        up = max(0, (y - c[1] - .02 * k) / (y1 - c[1] - .02 * k))
        f = math.sqrt(max(.0004, 1 - up ** 2.4)) * (1 + .10 * max(0, -(y - c[1]) / (.13 * k)) * 0)
        for j in range(M):
            a = gap + (2 * math.pi - 2 * gap) * j / (M - 1)
            ex, ez = rx + grow + .010, rz + grow + .012
            r = f / math.sqrt((math.sin(a) / ex) ** 2 + (math.cos(a) / ez) ** 2)
            low = max(0, (c[1] - .05 * k - y) / (.085 * k))
            fold = .010 * (.35 + low) if mat != "mail" else .004
            r *= 1 - .16 * low * (1 + math.cos(a)) / 2 + fold * math.sin(a * 9 + y * 38)
            V.append((r * math.sin(a), y, c[2] + .006 + r * math.cos(a) - .020 * k * low * (1 - math.cos(a)) / 2))
            UV.append((a * .11, y))
    for i in range(n - 1):
        for j in range(M - 1):
            F.append([i * M + j, i * M + j + 1, (i + 1) * M + j + 1, (i + 1) * M + j])
    p = Part(V, F, [[UV[q] for q in f] for f in F], mat, angle=80)
    if p.face_normals()[9 * (M - 1) + 9][0] < 0:
        p.F = [f[::-1] for f in p.F]; p.UV = [u[::-1] for u in p.UV]
    op = [i for i in range(n) if lo - 1e-6 <= rows[i] <= hi + 1e-6]
    rim = [p.V[i * M] for i in op] + [p.V[i * M + M - 1] for i in op[-2:0:-1]]
    m.add(p.solid(.005), head=1)
    if len(rim) > 3:
        m.add(cord(rim + [rim[0]], .0042, mat), head=1)
    if point:
        # Pointe qui retombe dans le dos : un cornet de toile aplati, plissé en travers.
        path, L, S = [], 15, 14
        for t in np.linspace(0, 1, L):
            u, v = (1 - t), t
            at = u * u * np.array([top - .065 * k, -rz * .25]) + 2 * u * v * np.array([top - .005 * k, -rz * 1.45]) + v * v * np.array([top - .250 * k, -rz * 1.12])
            path.append(np.array([.012 * k * math.sin(t * 5), at[0], c[2] + at[1]]))
        PV, PF, PU = [], [], []
        for i, q in enumerate(path):
            t = i / (L - 1)
            g = unit(path[min(i + 1, L - 1)] - path[max(i - 1, 0)])
            sx, dp = np.array([1.0, 0, 0]), unit(np.cross(g, [1.0, 0, 0]))
            r = k * (.060 * (1 - t) ** .75 + .009) * (1 + .07 * math.sin(t * 21))
            for j in range(S):
                a = 2 * math.pi * j / S
                PV.append(tuple(q + sx * r * math.cos(a) * 1.05 + dp * r * .62 * math.sin(a) * (1 + .10 * math.sin(a * 3 + t * 6))))
                PU.append((j * .022, t * .2))
        for i in range(L - 1):
            for j in range(S):
                PF.append([i * S + j, i * S + (j + 1) % S, (i + 1) * S + (j + 1) % S, (i + 1) * S + j])
        PF.append([(L - 1) * S + j for j in range(S)])
        q = Part(PV, PF, [[PU[x] for x in f] for f in PF], mat, angle=80)
        if (q.face_normals()[S * 5 + 3] * (np.mean([q.V[x] for x in q.F[S * 5 + 3]], axis=0) - path[5])).sum() < 0:
            q.F = [f[::-1] for f in q.F]; q.UV = [u[::-1] for u in q.UV]
        m.add(q, head=1)
    coif(m, mat, low=-.10 if point else -.085, grow=.030, high=-.062)


def tusks(m, big=1.0):
    """Défenses du bas : elles sortent de la lèvre inférieure, un peu écartées, usées et jaunies."""
    b, k = m.b, m.k
    eye = b.V[[c[0] for f in b.faces["helper-l-eye"] for c in f]].mean(0)
    for s in (1, -1):
        x, y = s * .0185 * k, eye[1] - .0795 * k
        near = b.bvh.ray_cast(Vector((x, y, .6)), Vector((0, 0, -1)), 1.0)
        o = np.array(near[0]) if near[0] is not None else np.array([x, y, eye[2] + .03])
        o[2] -= .006 * k
        long = .030 * k * (1.0 if s > 0 else .88) * big
        pts = [o + np.array([s * (.004 * t + .004 * t * t) * k * big ** 2, long * t, (.013 * math.sin(t * 1.9)) * k * big]) for t in np.linspace(0, 1, 9)]
        q = cord(pts, 1.0, "tusk", sides=10)
        for i, t in enumerate(np.linspace(0, 1, 9)):
            q.V[i * 10:(i + 1) * 10] = pts[i] + (q.V[i * 10:(i + 1) * 10] - pts[i]) * (.0060 * k * big ** .7 * (1 - t ** 1.5) + .0007)
        m.add(q, head=1)


def bands(m, mat="iron", y0=None, n=5, grow=.022, trim=None):
    """Cuirasse à bandes des légions : cerclages qui se recouvrent, rigides et lisibles de loin."""
    b, k = m.b, m.k
    y0 = y0 or b.p("spine.001")[1] - .005
    y1 = b.p("spine.003")[1] + .135 * k
    src = m.torso[0]
    h = (y1 - y0) / n
    for i in range(n):
        lo = y0 + h * i
        c = [(0, y, b.p("spine.002")[2] + .01) for y in np.linspace(lo - .012, lo + h + .006, 5)]
        p = loft(c, Z, X, src, M=48, grow=lambda t, a: grow + .009 * (1 - t) + .003 * math.sin(t * math.pi), mat=mat, soft=(2.5, 1))
        y = lo + h / 2
        order = ["spine.001", "spine.002", "spine.003"]
        w = {"spine__001": max(0, 1 - i / 1.5), "spine__002": max(0, 1 - abs(i - 1.5) / 1.5), "spine__003": min(1, max(0, (i - 1.5) / 1.5))}
        m.add(p.solid(.004), **w)
        m.add(H.jonc([p.V[j % 48] for j in range(49)], .0070 * k, trim, 8, True) if trim else cord([p.V[48 * 0 + j % 48] for j in range(49)], .0028, mat), **w)
        for a in (-2, 2):
            m.add(ball(p.V[48 * 2 + a % 48] + [0, 0, .002], [.006] * 3, "brass", n=4, m=6), **w)
    return y1


def strips(m, y, length, count=18, mat="leather", grow=.03, tip="brass", wide=.028):
    """Lambrequins de cuir cloutés autour des hanches."""
    b = m.b
    zc = b.p("hips")[2]
    ring = loft([(0, y, zc), (0, y - .001, zc)], Z, X, m.trunk[0], M=count * 2, grow=grow, soft=(2, 0)).V[:count * 2]
    low = loft([(0, b.p("thigh.L")[1] - .02, zc), (0, b.p("thigh.L")[1] - .021, zc)], Z, X, m.trunk[0], M=count * 2, grow=grow + .012, soft=(2, 0)).V[:count * 2]
    for i in range(count):
        a, a2 = ring[2 * i], low[2 * i]
        out = norm((a - [0, y, zc]) * [1, 0, 1])
        side = np.cross(U, out)
        w = wide * m.k
        V, F, UV = [], [], []
        L = length * (1.12 if min(i, count - i) < 3 else 1)
        for j, t in enumerate(np.linspace(0, 1, 7)):
            d = L * t
            r = a + (a2 - a) * [1, 0, 1] * min(1, d / max(.05, y - a2[1])) + out * (.02 * t ** 1.5)
            for s_ in (-1, 0, 1):
                V.append([*(r + side * s_ * w * (1 if t < .95 else .55) + out * (.004 if s_ == 0 else 0))] + np.array([0, -d, 0]))
        for j in range(6):
            for q in range(2):
                F.append([j * 3 + q, j * 3 + q + 1, j * 3 + q + 4, j * 3 + q + 3]); UV.append([(q * .03, j * .03), (q * .03 + .03, j * .03), (q * .03 + .03, j * .03 + .03), (q * .03, j * .03 + .03)])
        p = Part(V, F, UV, mat, angle=60)
        if p.face_normals()[0] @ out < 0:
            p.F = [f[::-1] for f in p.F]
        W = np.zeros((len(V), len(rig.names)))
        for q, v in enumerate(p.V):
            t = np.clip((b.p("thigh.L")[1] + .08 - v[1]) / .30, 0, 1) * .85
            lr = np.clip(.5 + v[0] / .16, 0, 1)
            W[q, rig.index["DEF-hips"]] = 1 - t; W[q, rig.index["DEF-thigh.L"]] = t * lr; W[q, rig.index["DEF-thigh.R"]] = t * (1 - lr)
        p.W = W
        p.ao = np.tile([.8, 1, .8], 7)
        pin = [ball(p.V[j * 3 + 1] + out * .003, [.0065 * m.k] * 3, tip, n=4, m=6) for j in (1, 3, 5)]
        for j, q in zip((1, 3, 5), pin):
            q.W = np.tile(W[j * 3 + 1], (len(q.V), 1))
        m.parts += [p.solid(.004)] + pin


def quiver(m, mat="leather"):
    b = m.b
    o = b.p("spine.003") + [-.06, .06, -.19 * m.k]
    rot = align(U, np.array([-.35, 1, -.05]))
    V = [(0, y, 0) for y in np.linspace(-.24, .20, 6)]
    q = loft(V, X, Z, None, M=14, radius=lambda t, a: .045 + .016 * t, grow=0, mat=mat).moved(rot, o)
    w = dict(spine__003=1)
    m.add(q.solid(.004), **w)
    for t in (-.2, .19):
        m.add(cord([rot @ np.array([math.cos(a) * (.062 if t > 0 else .05), t, math.sin(a) * (.062 if t > 0 else .05)]) + o for a in np.linspace(0, 2 * math.pi, 17)], .005, "brass"), **w)
    for i in range(9):
        a = i * 2.4
        c = np.array([math.cos(a) * .012 * math.sqrt(i), .21, math.sin(a) * .012 * math.sqrt(i)])
        m.add(box(rot @ (c + [0, .03, 0]) + o, (.006, .16, .006), "wood", rot=rot), **w)
        m.add(box(rot @ (c + [0, .09, 0]) + o, (.022, .055, .002), "embroidery", rot=rot @ quat_to_mat([0, math.sin(a / 2), 0, math.cos(a / 2)])), **w)


def cape(m, mat="cloth", trim="brass"):
    """Cape : tombe des épaules, évasée, plis verticaux."""
    b, k = m.b, m.k
    y0, y1 = b.p("neck")[1] - .045 * k, b.p("foot.L")[1] + .20
    n, M_ = 16, 31
    V, F, UV, W = [], [], [], []
    src = m.torso[0]
    for i, t in enumerate(np.linspace(0, 1, n)):
        y = y0 + (y1 - y0) * t
        half = (.17 + .16 * min(1, t * 1.6)) * k
        for j, s in enumerate(np.linspace(-1, 1, M_)):
            x = s * half
            h = src.ray_cast(Vector((np.clip(x, -.16 * k, .16 * k), max(y, b.p("hips")[1]), -.8)), Vector((0, 0, 1)), .9)
            back = h[0][2] if h[0] is not None else -.05
            z = min(back, -.10 * k) - .050 - .20 * t - .060 * math.exp(-((t - .72) / .22) ** 2) + .10 * abs(s) ** 3 * (1 - t * .6) + .022 * t * math.sin(s * 13 + 1) + .008 * math.sin(s * 29)
            V.append((x, y + .02 * abs(s) ** 2 * (1 - t), z))
            w = np.zeros(len(rig.names))
            q = np.clip((t - .12) / .4, 0, 1)
            w[rig.index["DEF-spine.003"]] = 1 - q
            w[rig.index["DEF-hips"]] = q * .5 + 1e-3
            lr = .5 + s / 2
            w[rig.index["DEF-thigh.L"]] = q * .5 * lr; w[rig.index["DEF-thigh.R"]] = q * .5 * (1 - lr)
            W.append(w / w.sum())
    for i in range(n - 1):
        for j in range(M_ - 1):
            F.append([i * M_ + j, i * M_ + j + 1, (i + 1) * M_ + j + 1, (i + 1) * M_ + j])
            UV.append([(j * .022, -i * .08), (j * .022 + .022, -i * .08), (j * .022 + .022, -i * .08 - .08), (j * .022, -i * .08 - .08)])
    p = Part(V, F, UV, mat, np.array(W), angle=80)
    if p.face_normals()[100][2] > 0:
        p.F = [f[::-1] for f in F]; p.UV = [u[::-1] for u in UV]
    wave = np.array([math.sin(s * 13 + 1) for s in np.linspace(-1, 1, M_)])
    p.ao = np.clip(.82 - .22 * np.repeat(np.linspace(0, 1, n), M_) * np.tile(wave, n), .45, 1); p.tag = "cape"
    m.parts.append(p)
    for q in p.edge_trim(.005 if trim == "brass" else .0085, trim):
        m.parts.append(q)
    for s in (1, -1):
        m.add(ball((s * .145 * k, y0 + .005, b.p("neck")[2] + .085 * k), np.array([.022, .022, .010]) * k, trim, n=6, m=12), spine__003=1)


def sleeves(m, mat, t1=.98, grow=.014, fore=None):
    for s in "LR":
        p = m.sleeve(s, -.30, 1.05 if t1 > .9 else t1, lambda t, a: grow + .004 * math.sin(t * 24 + a * 2), mat, n=14, soft=(2, 1))
        m.add(p.solid(.004), W=m.arm[s])
        if fore:
            q = m.sleeve(s, -.05, .90, lambda t, a: grow - .002 + .003 * math.sin(t * 30 + a), fore, n=12, src=("forearm", "hand"), soft=(2, 1))
            m.add(q.solid(.004), W=m.arm[s])


def trousers(m, mat, grow=.016, t1=1.05):
    for s in "LR":
        p = m.legging(s, "thigh", "shin", .0, 1.05, lambda t, a: grow + .004 * math.sin(t * 20 + a * 2), mat, n=14, soft=(2, 1))
        m.add(p, W=m.leg[s])
        q = m.legging(s, "shin", "foot", -.05, .75, lambda t, a: grow - .002 + .004 * math.sin(t * 22 + a * 3), mat, n=12, soft=(2, 1))
        m.add(q, W=m.leg[s])


def bracers(m, mat, trim, t0=.18, t1=.9, grow=.010):
    for s in "LR":
        if m.hero is not None:
            H.canon(m, s, mat, trim, "arm", max(.22, t0), min(.87, t1), grow + .002, grow + .020, rim=.0085)
            continue
        v = m.sleeve(s, t0, t1, lambda t, a: grow + .004 * (1 - t), mat, src=("forearm", "hand"), M=22, soft=(2.5, 1.5))
        m.add(v.solid(.003), **{f"forearm__{s}": 1})
        for q in v.edge_trim(.004, trim):
            m.add(q, **{f"forearm__{s}": 1})


def greaves(m, mat, trim):
    for s in "LR":
        if m.hero is not None:
            H.canon(m, s, mat, trim, "leg", .14, .90, .018, .032); H.genouillere(m, s, mat, trim)
            continue
        g = m.legging(s, "shin", "foot", .10, .90, lambda t, a: .018 + .006 * math.exp(-(a if a < math.pi else a - 2 * math.pi) ** 2 / .03), mat, n=14, M=26, soft=(1.6, 1.2))
        m.add(g.solid(.003), **{f"shin__{s}": 1})
        for q in g.edge_trim(.0042, trim):
            m.add(q, **{f"shin__{s}": 1})


# --- les personnages ---------------------------------------------------------

def circlet(m):
    """Cercle de laiton posé sur le camail."""
    c, rx, rz, top = head_axes(m)
    y = c[1] + .070 * m.k
    f = math.sqrt(max(.1, 1 - ((y - c[1] - .02 * m.k) / (top + .012 - c[1] - .02 * m.k)) ** 2.4))
    ring = [(f * (rx + .024) * math.sin(a), y - .006 * math.cos(a), c[2] + .006 + f * (rz + .027) * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 41)]
    for dy, r in ((0, .0062), (.011, .0045), (-.011, .0045)):
        m.add(cord([(q[0], q[1] + dy, q[2]) for q in ring], r, "brass"), head=1)


def helm_crown(m, trim="brass"):
    """La couronne fendue de Valbrume, posée sur le heaume : hautes pointes, une brèche à droite du front, et un panache."""
    b, k = m.b, m.k; hd = b.V[[i for i, d in enumerate(b.dom) if d == "DEF-head" and i < 13380]]; top, zc = hd[:, 1].max(), (hd[:, 2].min() + hd[:, 2].max()) / 2 - .008
    y0 = top - .058 * k; rx, rz = .112 * k, .136 * k; at = lambda a, y, g=0.0: np.array([(rx + g) * math.sin(a), y, zc + (rz + g) * math.cos(a)]); n = 9; gap = .20
    A = np.linspace(gap, 2 * math.pi - .10, 109); tip = lambda a: abs(((a - gap) / (2 * math.pi - .10 - gap) * n) % 1 - .5) * 2
    G = np.array([[at(a, y0 + (.030 + .066 * tip(a) ** 1.3 * (1.25 if math.cos(a) > .2 else 1)) * k * t, (.004 + .018 * t ** 1.5) * k) for a in A] for t in np.linspace(0, 1, 6)])
    m.add(H.coque(G, trim, .0055, out=(0, y0, zc)), head=1)
    for dy, r in ((.000, .0072), (.022, .0042)):
        m.add(H.jonc([at(a, y0 + dy * k, .005 * k) for a in A], r * k, trim), head=1)
    for i in range(n + 1):
        a = gap + (2 * math.pi - .10 - gap) * i / n; q = at(a, y0 + (.030 + .066 * (1.25 if math.cos(a) > .2 else 1) + .006) * k, .024 * k); m.add(ball(q, [.0105 * k] * 3, trim, 6, 9), head=1)
        if i < n:
            a += math.pi / n; m.add(ball(at(a, y0 + .012 * k, .010 * k), np.array([.0095, .0095, .0095]) * k, "email_bleu", 6, 9), head=1)


def knight(name="chevalier", body="human", head="heaume"):
    """Chevalier, style héroïque. Tête : heaume couronné, camail de mailles (visage découvert) ou nue, camail rabattu sur les épaules."""
    lady = body == "woman"; m = Maker(body, hero=dict(hand=1.16, forearm=1.10, foot=1.12, shin=1.06, chest=1.03) if lady else {}); b, k = m.b, m.k
    hauberk(m)
    waist = surcoat(m, second="cloth2", emblem=None if name == "chevalier" else "couronne")      # le chevalier ciselé porte la sienne brodée
    m.skirt(waist - .05, b.p("shin.L")[1] + .10, .014, "mail", depth=.008, flare=.07, folds=5)
    H.ceinturon(m, waist - .004, "leather_dark", boss=.056 if lady else .066, h=.070 if lady else .085)
    if head == "heaume":
        coif(m, grow=.034, high=-.020)
        great_helm(m); helm_crown(m)
    else:
        face(m, beard=1.0 if lady else (.85 if head == "nu" else .5))
        if head == "camail":
            hood(m, "mail", point=False)
            circlet(m)
        else:
            coif(m, "mail", low=-.085, grow=.022, high=-.045)
            hair(m, "hair", low=-.075)
            if lady:
                tresses(m, braid=False)
    cape(m)
    hands(m, "leather_dark", .0035)
    for s in "LR":
        H.epauliere(m, s, R=.150 if lady else .186, guard=.0 if lady else .140 if s == "L" else .105, tiers=2); m.elbow(s); m.boots(s, plates="steel")
        H.canon(m, s, "steel", "brass", "arm", .22, .84, .016, .040); H.canon(m, s, "steel", "brass", "leg", .14, .90, .020, .040); H.genouillere(m, s, r=.88 if lady else 1.0)
        m.add(m.sleeve(s, -.10, .40, .009, "mail", src=("upper_arm", "forearm", "hand"), n=8, soft=(2, 1)).solid(.003), W=m.arm[s])
        h, f = b.p(f"hand.{s}"), b.p(f"f_middle.01.{s}")
        for i in range(3):
            c = h + (f - h) * (.30 + .30 * i)
            lam = loft([c + (f - h) * d for d in (-.19, 0, .19)], U, Z, None, M=11, arc=(-.95, .95), radius=lambda t, a: .046 * k - .003 * t, grow=0, mat="steel")
            lam.V[:, 1] -= .016 * k
            m.add(lam.solid(.0035), **{f"hand__{s}": 1}); m.add(H.jonc(lam.V[-11:], .0034 * k, "brass", 6), **{f"hand__{s}": 1})
        m.add(m.legging(s, "thigh", "shin", .05, 1.1, .010, "mail", n=14, soft=(2, 1)), W=m.leg[s])
        cu = m.legging(s, "thigh", "shin", .55, .93, .020, "steel", n=7, arc=(-1.7, 1.7), M=21, soft=(2, 1.5)); line = cu.V[:21].copy()
        m.add(cu.solid(.004), **{f"thigh__{s}": 1}); m.add(H.jonc(line, .0070 * k, "brass"), **{f"thigh__{s}": 1})
    m.write(name, fine="chevalier" if name == "chevalier" else None)


def man_at_arms(name="homme_armes", hat=True, style=0, helm=None):
    m = Maker("human_d" if helm == "nasal" else "human" if hat else ("human_b" if style == 0 else "human_c"), hero=HOMME); b = m.b
    hauberk(m, sleeve_to=.98)
    waist = surcoat(m, low=b.p("shin.L")[1] + .12, trim=None, second="cloth2", emblem="couronne", grow=.026, flare=.08)
    m.skirt(waist - .05, b.p("shin.L")[1] + .06, .013, "mail", depth=.008, flare=.06, folds=5)
    m.belt(waist - .012, .033)
    face(m, beard=.5 if hat else .85)
    if style == 2:
        # Vétéran tête nue : camail rabattu, cape courte.
        coif(m, "mail", low=-.085, grow=.022, high=-.045)
        hair(m, "hair", low=-.075); shawl(m, "cloth2")
    else:
        hood(m, "mail", point=False)
    if helm == "nasal":
        nasal_helm(m)
    elif helm == "calotte":
        skullcap(m)
    elif hat:
        kettle_hat(m)
    for s in "LR":
        m.add(m.sleeve(s, -.05, .9, .012, "mail", src=("forearm", "hand"), n=12, soft=(2, 1)).solid(.004), W=m.arm[s])
        m.boots(s, tall=.35)
        H.epauliere(m, s, "steel", "brass", R=.158, tiers=1, rim=.0095, rivets=7, guard=.085 if s == "L" and style == 0 else 0)
    bracers(m, "steel", "brass", .24, .86, .014); greaves(m, "steel", "brass")
    hands(m, "leather", .003)
    trousers(m, "cloth2" if style == 0 else "leather_dark")
    m.write(name)


def crossbowman(name="arbaletrier", hat=True, style=0, helm=None):
    m = Maker("human_b" if helm else "human_d" if hat else ("human_c" if style == 0 else "human"), hero=HOMME); b = m.b
    waist = b.p("spine.001")[1] - .01
    polys = b.region(lambda q: q.startswith(("hips", "spine", "shoulder", "neck")), ("helper-tights",))[1]
    sx = b.p("upper_arm.L")[0] + .01
    quilt = lambda p, q: .024 + .006 * abs(math.sin(math.atan2(p[0], p[2]) * 11)) ** .6
    g = shell(b, polys, "padding", quilt, [((0, waist - .03, 0), (0, 1, 0)), ((sx, 0, 0), (-1, 0, 0)), ((-sx, 0, 0), (1, 0, 0)), ((0, b.p("neck")[1] + .01, 0), (0, -1, 0))], level=2, smooth=14)
    m.add(g)
    m.skirt(waist, b.p("shin.L")[1] + .16, .026, "padding", depth=.007, folds=12, flare=.05)
    sleeves(m, "padding", fore="padding", grow=.016)
    m.belt(waist - .012, .032)
    face(m, beard=.75 if hat else .3)
    if style == 2:
        hair(m, "hair", low=-.07); coif(m, "cloth", low=-.10, grow=.030, high=-.03)
    else:
        hood(m, "cloth", point=not hat)
    if helm:
        skullcap(m, "iron")
    elif hat:
        kettle_hat(m, "iron")
    hands(m, "skin"); trousers(m, "cloth"); quiver(m)
    bracers(m, "leather", "leather_dark", .3, .9, .016)
    for s in "LR":
        m.boots(s, "leather", tall=.5); H.genouillere(m, s, "leather_dark", "brass", r=.92)
    H.epauliere(m, "L", "leather", "brass", R=.160, tiers=2, rim=.0095, rivets=8, mat2="leather_dark"); H.epauliere(m, "R", "leather", "brass", R=.136, tiers=1, rim=.0085, rivets=7)
    m.write(name)


def companion(name):
    """Compagnons de la troupe : chacun sa silhouette, reconnaissable de loin."""
    if name == "sergente":
        # Brune Talvard : surcot aux couleurs de la troupe, camail rabattu, natte, une épaule de fer, fourrure au col.
        m = Maker("woman_c", hero=DAME); b = m.b
        hauberk(m, sleeve_to=.98)
        waist = surcoat(m, low=b.p("shin.L")[1] + .16, trim="leather_dark", second="cloth2", emblem="couronne", grow=.026, flare=.08)
        m.skirt(waist - .05, b.p("shin.L")[1] + .09, .013, "mail", depth=.008, flare=.06, folds=5)
        m.belt(waist - .012, .042, "leather_dark")
        face(m, beard=1.0, brow=.5)
        coif(m, "mail", low=-.085, grow=.022, high=-.045)
        hair(m, "hair", grow=.009); tresses(m, over=.060)
        m.pauldron("L", lames=4, mat="iron", trim="brass"); m.pauldron("R", lames=2, mat="leather_dark", trim="iron")
        for s in "LR":
            m.add(m.sleeve(s, -.05, .9, .012, "mail", src=("forearm", "hand"), n=12, soft=(2, 1)).solid(.004), W=m.arm[s])
        bracers(m, "leather_dark", "iron", .22, .92, .018)
        hands(m, "leather", .003); trousers(m, "leather_dark"); greaves(m, "iron", "brass")
        for s in "LR":
            m.boots(s, tall=.5)
    else:
        # Anselme le Maigre : capuche et mantelet, long gambison, carquois.
        m = Maker("human_b", hero=GENS); b = m.b
        waist = b.p("spine.001")[1] - .01
        surcoat(m, "leather", low=b.p("shin.L")[1] + .04, trim="leather_dark", grow=.026, shoulders=-.005, flare=.10)
        sleeves(m, "cloth", fore="padding", grow=.015)
        m.belt(waist - .012, .030, "leather_dark")
        face(m, beard=.15, brow=.3); hair(m, "hair", low=-.085, grow=.012)
        coif(m, "cloth2", low=-.10, grow=.032, high=-.035); shawl(m, "cloth2")
        bracers(m, "leather_dark", "leather", .25, .92, .016)
        trousers(m, "leather_dark"); hands(m, "leather_dark", .003); quiver(m)
        for s in "LR":
            m.boots(s, tall=.75)
    m.write(name)


def bandit(name, captain=False, archer=False, bare=False, style=0, helm=None):
    m = Maker("human_c" if captain else ["human", "human_b", "human_d"][style], hero=HOMME); b = m.b
    waist = b.p("spine.001")[1] - .01
    if captain:
        hauberk(m)
    surcoat(m, ("cloth" if style == 2 else "leather") if not archer else "padding", low=b.p("shin.L")[1] + .10, trim=None, grow=.026, shoulders=-.005, flare=.08)
    sleeves(m, "mail" if captain else "padding", fore="padding", grow=.015)
    m.belt(waist - .012, .034, "leather_dark")
    face(m, beard=.38)
    bracers(m, "leather_dark", "iron", .25, .92, .016)
    trousers(m, ("cloth2" if style == 0 else "leather_dark")); hands(m, "leather_dark", .003)
    if captain:
        cape(m); hood(m, "mail", point=False)
        legion_helm_human(m)
        for i, a in enumerate(np.linspace(-1.0, 1.0, 11)):
            y = b.p("neck")[1] - .10 - .07 * math.cos(a * 1.4)
            h = m.torso[0].ray_cast(Vector((.11 * math.sin(a), y, .6)), Vector((0, 0, -1)), 1.0)
            if h[0] is not None:
                m.add(ball(np.array(h[0]) + [0, 0, .045], (.017, .017, .004), "brass", n=5, m=12), spine__003=1)
        for s in "LR":
            m.pauldron(s, lames=3, mat="iron", trim="brass")
        greaves(m, "iron", "brass")
    else:
        if helm == "rafistole":
            hair(m, "hair", low=-.085, grow=.014); skullcap(m, "leather", "iron", .030)
        elif helm == "nasal":
            hood(m, "cloth2", point=False); nasal_helm(m, "iron", "iron", .07)
        elif style == 2:
            hair(m, "hair", low=-.085, grow=.018); coif(m, "leather_dark", low=-.10, grow=.030, high=-.04)
        elif bare:
            hair(m, "hair", low=-.06); bonnet(m, "cloth2")
        else:
            hood(m)
        if archer:
            quiver(m)
        else:
            m.pauldron("L", lames=3, mat="leather", trim="iron")
    for s in "LR":
        m.boots(s, tall=.86 if captain else .4)
    m.write(name)


def pelt(m, under, rows=9, seed=4, big=1.0, front=True):
    """Fourrure : mèches aplaties couchées vers le bas, semées sur la pièce du dessous."""
    rng = np.random.default_rng(seed)
    V = np.asarray(under.V); c = V.mean(0)
    y0, y1 = V[:, 1].max(), V[:, 1].min()
    out = V[np.linalg.norm((V - c)[:, [0, 2]], axis=1) > .05]
    if not front:      # dégage le plastron
        out = out[~((out[:, 2] > c[2] + .02) & (np.abs(out[:, 0]) < .105 * m.k))]
    P, F, UV, AO = [], [], [], []
    for v in out[rng.permutation(len(out))][:900]:
        t = (y0 - v[1]) / (y0 - y1)
        d = norm((v - [0, v[1], m.b.p("neck")[2]]) * [1, 0, 1])
        d = norm(d + rng.normal(0, .18, 3) * [1, 0, 1])
        side = np.cross(U, d); L = rng.uniform(.035, .062) * m.k * big; w = rng.uniform(.006, .011) * m.k * big
        fall = norm(-U * 1.0 + d * (.25 + .9 * t) + side * rng.normal(0, .35))
        root = v + d * rng.uniform(-.002, .006)
        i = len(P); s = rng.uniform(0, 3)
        P += [root - side * w, root + side * w, root + fall * L * .5 + d * .012 + side * w * .8, root + fall * L * .5 + d * .012 - side * w * .8, root + fall * L + d * .004]
        AO += [.45, .45, .85, .85, 1]
        for q in ([0, 1, 2, 3], [3, 2, 4]):
            F.append([i + e for e in q]); UV.append([(s + [0, .02, .02, 0, .01][e], [0, 0, .05, .05, .1][e]) for e in q])
            F.append([i + e for e in q[::-1]]); UV.append(UV[-1][::-1])
    m.add(Part(np.array(P), F, UV, "hair", ao=np.array(AO)))


def chief(name, body, kind):
    """Chefs de bande : chacun sa tête et sa carrure, qu'on reconnaît d'une bataille à l'autre."""
    m = Maker(body, hero=DAME if kind == "pie" else HOMME); b, k = m.b, m.k
    waist = b.p("spine.001")[1] - .01
    if kind != "pie":
        hauberk(m)
    surcoat(m, "leather_dark" if kind == "pie" else "leather", low=b.p("shin.L")[1] + (.16 if kind == "pie" else .08), trim="leather_dark", grow=.026, shoulders=-.005, flare=.08)
    sleeves(m, "cloth" if kind == "pie" else ("mail" if kind == "ferrant" else "padding"), fore="cloth" if kind == "pie" else "padding", grow=.013)
    m.belt(waist - .012, .040, "leather_dark")
    bracers(m, "leather_dark" if kind != "ferrant" else "iron", "brass", .22, .92, .016)
    trousers(m, "leather_dark"); hands(m, "leather_dark", .003)
    cape(m)
    if kind == "pie":
        # Maheut la Pie : tresse, bandeau, foulard rouge, une seule épaulière.
        face(m, beard=1.0, brow=.8); hair(m, "hair", grow=.009); tresses(m, over=.050)
        coif(m, "cloth", low=-.10, grow=.022, high=-.085)
        c, rx, rz, top = head_axes(m)
        band = [(0, c[1] + .052 * k - .012 * k * math.cos(a), c[2]) + 1.13 / math.sqrt((math.sin(a) / rx) ** 2 + (math.cos(a) / rz) ** 2) * np.array([math.sin(a), 0, math.cos(a)]) for a in np.linspace(0, 2 * math.pi, 49)]
        m.add(cord(band, .0085 * k, "cloth"), head=1)
        m.pauldron("L", lames=4, mat="leather_dark", trim="brass")
    elif kind == "borgne":
        # Gaspard le Borgne : barbe drue, bonnet, bandeau sur l'œil gauche.
        e = face(m, beard=.0, brow=.2); hair(m, "hair", low=-.095, grow=.016); bonnet(m, "cloth")
        c, rx, rz, top = head_axes(m)
        x, y = abs(e[0]), e[1]
        hit = lambda px, py, lift: (lambda h: np.array(h[0]) + np.array(h[1]) * lift)(b.bvh.find_nearest(Vector((px, py, e[2] + .03))))
        patch = hit(x, y, .004)
        m.add(ball(patch + [0, .001, .004], np.array([.023, .019, .007]) * k, "leather_dark", n=7, m=14), head=1)
        strap = []
        for a in np.linspace(0, 2 * math.pi, 49):
            r = 1.10 / math.sqrt((math.sin(a) / rx) ** 2 + (math.cos(a) / rz) ** 2)
            p = np.array([r * math.sin(a), c[1] + (.030 - .050 * math.sin(a - .15)) * k, c[2] + r * math.cos(a)])
            q = b.bvh.find_nearest(Vector(p))
            strap.append(np.array(q[0]) + np.array(q[1]) * .005)
        m.add(cord(strap, .0042 * k, "leather_dark"), head=1)
        for s in "LR":
            m.pauldron(s, lames=2, mat="leather", trim="iron")
    else:
        # Le Grand Ferrant : crâne nu, barbe noire, mantelet de fourrure, épaules de fer.
        face(m, beard=.0, brow=.1, scalp=1)
        for s in "LR":
            m.pauldron(s, lames=5, mat="iron", trim="brass")
        coif(m, "leather_dark", low=-.15, grow=.030, high=-.080)
        pelt(m, m.parts[-1])
        greaves(m, "iron", "brass")
    for s in "LR":
        m.boots(s, tall=.7)
    m.write(name)


def legion_helm_human(m):
    """Casque conique à nasal, cerclé d'une couronne de pièces volées."""
    c, rx, rz, top = head_axes(m)
    rx, rz = rx + .012, rz + .014
    k = m.k
    prof = [(.022, 1.12), (.05, 1.10), (.085, .98), (.115, .78), (.145, .50), (.172, .20), (.182, .05)]
    R = lambda i, a: prof[i][1] / math.sqrt((math.sin(a) / (rx + .008)) ** 2 + (math.cos(a) / (rz + .010)) ** 2)
    p = loft([(0, c[1] + y * k, c[2]) for y, _ in prof], Z, X, None, M=32, grow=0, mat="iron", angle=45, radius=lambda t, a: R(int(round(t * 6)), a))
    m.add(p.solid(.004), head=1)
    m.add(cord([(0, c[1] + .026 * k, c[2]) + R(0, a) * np.array([math.sin(a), 0, math.cos(a)]) for a in np.linspace(0, 2 * math.pi, 41)], .007, "brass"), head=1)
    m.add(box((0, c[1] - .008, c[2] + R(0, 0) + .002), (.020, .075, .007), "iron"), head=1)
    for a in np.linspace(0, 2 * math.pi, 15)[:-1]:
        m.add(ball((0, c[1] + .055 * k, c[2]) + R(1, a) * np.array([math.sin(a), 0, math.cos(a)]), (.015, .015, .015), "brass", n=5, m=8), head=1)


HOMME = dict(hand=1.26, forearm=1.16, foot=1.22, shin=1.10, chest=1.06)      # soldats
DAME = dict(hand=1.16, forearm=1.10, foot=1.13, shin=1.06, chest=1.02)
GENS = dict(hand=1.14, forearm=1.10, foot=1.13, shin=1.05, chest=1.02)       # habitants
ORC = dict(hand=1.44, forearm=1.36, foot=1.30, shin=1.16, chest=1.10)


def orc_shoulder(m, s, big=True, spikes=3):
    """Épaulière orque : fer noir bordé de cuivre, crocs plantés sur l'arête."""
    k, g = m.k, 1 if s == "L" else -1
    o, ax, R, P, W = H.epauliere(m, s, "iron", "cuivre", R=.190 if big else .150, tiers=2 if big else 1, rim=.0115, rivets=7, crest=True)
    for i in range(spikes):
        q = (i - (spikes - 1) / 2) * .62
        d = norm(ax * math.cos(q) + Z * math.sin(q) + U * .25)
        L = (.155 if big else .105) * k * (1 - .22 * abs(q))
        H.pique(m, o + (ax * .78 * math.cos(q) + Z * .88 * math.sin(q)) * R, d, L, .024 * k * (1 if big else .8), W, bend=(-g * .28, .45, 0), base="cuivre")


def boar_tusks(m, L=.15):
    """Deux défenses de sanglier montées aux tempes du casque."""
    c, rx, rz, top = head_axes(m); k = m.k
    for s in (1, -1):
        H.pique(m, (s * (rx + .012), c[1] + .050 * k, c[2] + .030 * k), (s * .9, .05, .45), L * k, .020 * k, {"head": 1}, bend=(-s * .55, .95, .10), base="cuivre")


def orc(name, captain=False, light=False, bare=False, helm=None):
    """Orc, style héroïque : gros poings, épaules à crocs, fer noir, cuivre et rouge."""
    m = Maker("orc_b" if bare or light or helm else "orc", hero=ORC); b, k = m.b, m.k
    waist = b.p("spine.001")[1] - .01
    face(m, "orc_skin", beard=1.0, brow=.45, scalp=1); tusks(m, 1.75)
    m.flesh(lambda n: n.startswith(("upper_arm", "forearm", "hand", "f_", "thumb", "shoulder", "thigh", "shin", "neck")) or (light and n.startswith("spine")), "orc_skin")
    m.skirt(waist, b.p("shin.L")[1] + .09, .022, "cloth", flare=.07, folds=9, trim="cuivre" if captain else None)
    strips(m, waist + .01, .27 * k, count=14, grow=.036, tip="cuivre", wide=.036)
    if light:
        # Baudrier large en travers du torse nu, une seule épaule armée.
        for s, h in ((1, 0.0),):
            V = []
            for t in np.linspace(0, 1, 15):
                y = waist + .02 + (b.p("neck")[1] - .050 * k - waist) * t; x = (-.15 + .30 * t) * k * s; row = []
                for e in np.linspace(-1, 1, 5):
                    px, py = x - e * .030 * k, y + e * .034 * k; f = m.torso[0].ray_cast(Vector((px, py, .8)), Vector((0, 0, -1)), 1.4)[0]; row.append([px, py, (f[2] if f is not None else .1) + .012 + .004 * (1 - e * e)])
                V.append(row)
            G = np.array(V); G[:, :, 2] = (G[:, :, 2] + np.roll(G[:, :, 2], 1, 0) * (np.arange(15) > 0)[:, None] + G[:, :, 2] * (np.arange(15) == 0)[:, None]) / 2
            m.add(H.coque(G, "leather_dark", .006, out=(0, waist, -.5)))
            for e in (0, -1):
                m.add(H.jonc(G[:, e], .006 * k, "cuivre", 7))
            for i in (3, 7, 11):
                m.add(ball(G[i, 2] + [0, 0, .004], [.012 * k] * 3, "iron", 6, 9))
        orc_shoulder(m, "L", False, 2)
        quiver(m, "leather_dark")
        c, rx, rz, top = head_axes(m)
        m.add(H.jonc([(0, c[1] + .045, c[2]) + 1.05 / math.sqrt((math.sin(a) / rx) ** 2 + (math.cos(a) / rz) ** 2) * np.array([math.sin(a), 0, math.cos(a)]) for a in np.linspace(0, 2 * math.pi, 41)], .0125, "cloth", 8, True), head=1)
        if helm:
            skullcap(m, "leather_dark", "cuivre", .050); boar_tusks(m, .11)
        else:
            topknot(m)
    else:
        y1 = bands(m, n=4, trim="cuivre")
        polys = b.region(lambda q: q.startswith(("spine", "shoulder", "neck")), ("helper-tights",))[1]
        sx = b.p("upper_arm.L")[0] - .035
        up = shell(b, polys, "iron", .030, [((0, y1 - .03, 0), (0, 1, 0)), ((sx, 0, 0), (-1, 0, 0)), ((-sx, 0, 0), (1, 0, 0)), ((0, b.p("neck")[1] - .035, 0), (0, -1, 0))], smooth=16)
        m.add(up.solid(.005))
        for q in up.edge_trim(.0095 * k, "cuivre"):
            m.add(q)
        # Plaque de poitrine ronde, cernée, deux crocs croisés dessous.
        y = y1 + .075 * k; f = m.torso[0].ray_cast(Vector((0, y, .8)), Vector((0, 0, -1)), 1.4)[0]; c0 = np.array([0, y, f[2] + .034]); R = (.098 if captain else .078) * k
        D = H.dome(c0, Z, U, R, [(-.20, 1.06), (.06, 1.0), (.20, .80), (.24, .58), (.40, .46), (.52, .26), (.56, .02)], m_=33)
        m.add(H.coque(D, "iron", 0, out=c0 - Z * .1), spine__003=1); m.add(H.jonc(D[1], .0095 * k, "cuivre", 9, True), spine__003=1); m.add(H.jonc(D[3], .0055 * k, "cuivre", 8, True), spine__003=1)
        for a in np.arange(8) * math.pi / 4 + .39:
            m.add(ball(c0 + Z * R * .22 + R * .78 * np.array([math.sin(a), math.cos(a), 0]), [.0088 * k] * 3, "cuivre", 5, 8), spine__003=1)
        orc_shoulder(m, "L", True, 3); orc_shoulder(m, "R", captain, 3 if captain else 2)
        if helm:
            spiked_helm(m); boar_tusks(m, .12)
        elif not bare:
            legion_helm(m, high=1.9 if captain else 1.15, trim="cuivre"); boar_tusks(m, .19 if captain else .13)
        else:
            topknot(m)
        if captain:
            cape(m, trim="cuivre")
            coif(m, "leather_dark", low=-.105, grow=.058, high=-.085); pelt(m, m.parts[-1], seed=7, big=1.8, front=False)
    H.ceinturon(m, waist + .012, "leather_dark", "cuivre", h=.092, grow=.046, boss=.080 if captain else .070, device="iron")
    zf = m.trunk[0].ray_cast(Vector((0, waist, .8)), Vector((0, 0, -1)), 1.4)[0][2]
    for s in (1, -1):
        H.pique(m, (s * .078 * k, waist - .006, zf + .058 * k), (s * .8, -.35, .25), .120 * k, .019 * k, {"hips": .7, "spine__001": .3}, bend=(s * .10, .75, 0), base="cuivre")
    for s in "LR":
        if light:
            H.canon(m, s, "leather_dark", "cuivre", "arm", .24, .86, .014, .026)
            H.canon(m, s, "leather_dark", "cuivre", "leg", .30, .92, .016, .030)
        else:
            H.canon(m, s, "iron", "cuivre", "arm", .22, .86, .016, .040); H.canon(m, s, "iron", "cuivre", "leg", .14, .90, .016, .026); H.genouillere(m, s, "iron", "cuivre", r=1.05)
            g = 1 if s == "L" else -1; e, h = b.p(f"forearm.{s}"), b.p(f"hand.{s}"); d = norm(h - e); out = norm(np.cross(d, Z)) ; out = out if out[1] > 0 else -out
            for t in (.34, .58):
                H.pique(m, e + (h - e) * t + out * (.088 - .030 * t) * k, out - d * .5, .070 * k, .015 * k, {f"forearm__{s}": 1}, bend=-d * .4, base="cuivre")
        m.boots(s, "leather", tall=.5 if light else .86)
    m.write(name)


def topknot(m):
    """Crête nouée : haut toupet serré d'un anneau, mèches qui retombent derrière."""
    c, rx, rz, top = head_axes(m); k = m.k; o = np.array([0, top - .010 * k, c[2] - .030 * k]); rng = np.random.default_rng(5)
    m.add(H.jonc([o + np.array([.026 * math.sin(a), .034 + .004 * math.cos(a), .026 * math.cos(a)]) * k for a in np.linspace(0, 2 * math.pi, 17)], .009 * k, "cuivre", 8, True), head=1)
    for i in range(34):
        a = i * 2.4; r = math.sqrt((i + .5) / 34); q = np.array([math.sin(a), 0, math.cos(a)]) * r * .022 * k; L = rng.uniform(.15, .25) * k; T = np.linspace(0, 1, 8)
        P = [o + q + np.array([q[0] * 3.0 * t + math.sin(a) * .02 * k * t, L * (.95 * t - 1.05 * t * t) + .03 * k * min(1, t * 4), q[2] * 2 * t - L * .62 * t ** 1.3]) for t in T]
        m.add(H.jonc(P, [.0085 * k * (.7 + .8 * t) * (1 - t ** 4) + .0008 for t in T], "hair", 6), head=1)


# --- gens du village ------------------------------------------------------------

def hair(m, mat="hair", grow=.013, low=-.055, bun=False, bald=False):
    """Chevelure courte taillée dans le crâne, mèches marquées ; chignon éventuel."""
    b, k = m.b, m.k
    c, rx, rz, top = head_axes(m)
    polys = b.region(lambda q: q.startswith(("head", "neck")))[1]
    # Les oreilles restent dégagées (repérées sur la tête neutre) : couvertes, elles font deux bosses.
    raw = type(b).src[0]
    eye = raw[[q[0] for f in b.faces["helper-l-eye"] for q in f]].mean(0)
    polys = [f for f in polys if not (abs(raw[f][:, 0].mean()) > .775 and -.70 < raw[f][:, 1].mean() - eye[1] < .17)]
    # L'épaisseur fond vers la nuque et les tempes : pas de bord taillé net.
    thin = lambda p: min(1, .12 + .88 * max(0, min(sum((p[i] - o[i]) * d[i] for i in range(3)) for o, d in planes)) / (.022 * k))
    lock = lambda p, q: thin(p) * grow * (1 + .35 * math.sin(math.atan2(p[0], p[2] - c[2]) * 23 + p[1] * 40)) * (1 if p[1] > c[1] else .7)
    planes = [((0, c[1] + .036 * k, c[2] + .060 * k), (0, .62, -.78)), ((0, c[1] + low * k, 0), (0, 1, .0))]
    if bald:
        planes.append(((0, c[1] + .055 * k, 0), (0, -1, 0)))
    p = shell(b, polys, mat, lock, planes, level=1, smooth=2, angle=80)
    p.ao = np.clip(.8 + .2 * np.sin(np.arctan2(p.V[:, 0], p.V[:, 2] - c[2]) * 23 + p.V[:, 1] * 40), .5, 1)
    m.add(p, head=1)
    if bun:
        m.add(ball((0, c[1] + .03 * k, c[2] - rz - .03 * k), np.array([.042, .04, .036]) * k, mat, n=8, m=14), head=1)


def tresses(m, mat="hair", braid=True, over=.040, veil=False):
    """Cheveux longs : raie au milieu, bandeaux tirés vers la nuque par-dessus les oreilles, natte sur l'épaule."""
    b, k = m.b, m.k
    c, rx, rz, top = head_axes(m)
    nape = np.array([0, c[1] - .050 * k, c[2] - rz - .006 * k])
    near = lambda p, lift: (lambda h: np.array(h[0]) + np.array(h[1]) * lift)(b.bvh.find_nearest(Vector(p)))
    for s in (1, -1):
        for i in range(8):
            f = i / 7
            # De la raie (de plus en plus haut et en arrière) à la nuque, en couvrant la tempe puis l'oreille.
            pts = [(s * .002, c[1] + (.072 + .030 * f) * k, c[2] + rz * (.93 - .55 * f)), (s * rx * .62, c[1] + (.060 + .034 * f) * k, c[2] + rz * (.72 - .50 * f)),
                   (s * rx * 1.0, c[1] + (.012 + .050 * f) * k, c[2] + rz * (.30 - .42 * f)), (s * rx * 1.02, c[1] + (-.030 + .045 * f) * k, c[2] - rz * (.18 + .30 * f)),
                   (s * rx * .62, c[1] + (-.045 + .030 * f) * k, c[2] - rz * (.80 + .08 * f)), tuple(nape)]
            line = [np.array(q) for q in pts]
            fine = []
            for j in range(len(line) - 1):
                for t in np.linspace(0, 1, 5)[:-1 if j < len(line) - 2 else None]:
                    p0, p1, p2, p3 = line[max(j - 1, 0)], line[j], line[j + 1], line[min(j + 2, len(line) - 1)]
                    q = .5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3)
                    fine.append(near(q, (.001 if veil else .009) * k))
            q = cord(fine, (.006 if veil else .0105) * k, mat, sides=6)
            n = len(fine)
            for j in range(n):
                t = j / (n - 1)
                q.V[j * 6:j * 6 + 6] = fine[j] + (q.V[j * 6:j * 6 + 6] - fine[j]) * (.55 + .75 * math.sin(math.pi * t) ** .6)
            q.ao = np.clip(.72 + .28 * np.tile([1, .9, .55, .4, .6, .95], n), 0, 1)[:len(q.V)] if len(q.V) == 6 * n else None
            m.add(q, head=1)
    m.add(ball(nape + [0, -.004 * k, 0], np.array([.030, .026, .024]) * k, mat, n=8, m=12), head=1)
    if not braid:
        return
    # La natte passe sur l'épaule gauche et descend sur la poitrine.
    sh = b.p("neck")[1]
    way = [nape + [.012, -.02 * k, 0], np.array([.055 * k, sh + .030, nape[2] + .015])]
    for y, x in ((sh - .005, .088), (sh - .055, .092), (sh - .115, .088), (sh - .175, .082), (sh - .235, .078)):
        hit = b.bvh.ray_cast(Vector((x * k, y, .8)), Vector((0, 0, -1)), 1.6)[0]
        way.append(np.array([x * k, y, (hit[2] if hit is not None else 0) + over]))
    way[2] = np.array([.092 * k, sh + .020, (way[1][2] + way[3][2]) / 2])
    path = []
    for j in range(len(way) - 1):
        for t in np.linspace(0, 1, 9)[:-1]:
            p0, p1, p2, p3 = way[max(j - 1, 0)], way[j], way[j + 1], way[min(j + 2, len(way) - 1)]
            path.append(.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    path = np.array(path)
    n = len(path)
    for strand in range(3):
        pts = []
        for j, p in enumerate(path):
            t = j / (n - 1)
            tan = unit(path[min(j + 1, n - 1)] - path[max(j - 1, 0)])
            a = unit(np.cross(tan, [.3, .1, 1.0])); d = np.cross(tan, a)
            ph = j * .62 + strand * 2 * math.pi / 3
            pts.append(p + (a * math.sin(ph) * .0125 + d * math.sin(2 * ph) * .0055) * k * (1 - .45 * t))
        q = cord(pts, .0108 * k, mat, sides=7)
        for j in range(n):
            q.V[j * 7:j * 7 + 7] = pts[j] + (q.V[j * 7:j * 7 + 7] - pts[j]) * (1.05 - .45 * j / (n - 1))
        W = np.zeros((len(q.V), len(rig.names)))
        for i in range(len(q.V)):
            t = min(1, (min(i // 7, n - 1) / (n - 1)) * 3.2)
            W[i, rig.index["DEF-head"]] = (1 - t) ; W[i, rig.index["DEF-spine.003"]] = t
        q.W = W
        m.parts.append(q)
    m.add(ball(path[-1] - [0, .020, 0], np.array([.008, .024, .008]) * k, mat, n=7, m=8), spine__003=1)
    m.add(ball(path[-1], np.array([.0095, .006, .0095]) * k, "cloth2", n=6, m=10), spine__003=1)


def apron(m, top, sk, mat, half=.15, bib=.0, lift=.006):
    """Tablier : le devant du corsage et de la jupe, recopié et décollé, avec son cordon."""
    zc = m.b.p("hips")[2]
    for src, high in ((top, bib), (sk, 9)):
        if src is None or high == 0:
            continue
        n = src.vertex_normals()
        pick = []
        for i, f in enumerate(src.F):
            q = src.V[f].mean(0)
            if abs(q[0]) < half + .08 and q[2] > zc + .03 and q[1] < high + .08 and n[f].mean(0)[2] > 0:
                pick.append(i)
        used = sorted({v for i in pick for v in src.F[i]})
        back = {v: k for k, v in enumerate(used)}
        W = src.W if src.W is not None else m.b.weights_at(src.V, None)
        p = Part(src.V[used] + n[used] * lift, [[back[v] for v in src.F[i]] for i in pick], [src.UV[i] for i in pick], mat, W[used], src.ao[used] if src.ao is not None else None, angle=75)
        # Bords coupés droit ; la bavette se resserre vers le haut.
        lean = .22 if src is top else 0
        y0 = m.b.p("spine.001")[1]
        for s in (1, -1):
            p = p.clip((s * half, y0, 0), norm(np.array([-s, -lean, 0.])))
        if high < 5:
            p = p.clip((0, high, 0), (0, -1, 0))
        m.parts.append(p.solid(.003))


def bonnet(m, mat):
    """Bonnet de laine affaissé vers l'arrière."""
    c, rx, rz, top_ = head_axes(m)
    h = m.b.region(lambda q: q.startswith("head"))[1]
    m.add(shell(m.b, h, mat, lambda p, q: .018 + .03 * max(0, (p[1] - c[1] - .05) / .08) * (1 if p[2] < c[2] else .5), [((0, c[1] + .042, c[2]), (0, 1, -.25))], smooth=4).solid(.004), head=1)


def collar(m, top):
    """Encolure ourlée de lin."""
    y = m.b.p("neck")[1] - .05
    for q in top.edge_trim(.0065, "linen", pick=lambda v: v[:, 1].min() > y and abs(v[:, 0]).max() < .14):
        m.parts.append(q)


def shawl(m, mat="cloth"):
    coif(m, mat, low=-.17, grow=.026, high=-.090)


def cuffs(m, mat, grow=.015):
    """Avant-bras de la tunique, et le poignet de la chemise qui dépasse."""
    for s in "LR":
        for t0, t1, g, q in ((-.08, .80, grow, mat), (.70, .97, grow - .007, "linen")):
            p = m.sleeve(s, t0, t1, lambda t, a: g + .003 * math.sin(t * 30 + a), q, n=10, src=("forearm", "hand"), soft=(2, 1))
            m.add(p.solid(.003), W=m.arm[s])


def peasant(name, body="human", mat="cloth", legs="leather_dark", apron_=None, hat=None, grey=False, beard=.5, bald=False, rolled=False, hem=.02):
    m = Maker(body, hero=GENS); b = m.b
    waist = b.p("spine.001")[1] - .01
    main = "linen" if rolled else mat
    top = hauberk(m, main, grow=.017)
    top.ao = np.clip(.86 + .14 * np.sin(top.V[:, 1] * 55 + top.V[:, 0] * 25), .6, 1)
    collar(m, top)
    sk = m.skirt(waist, b.p("shin.L")[1] + hem, .024, mat, trim=None, flare=.07, depth=.014, folds=8)
    if apron_:
        apron(m, top, sk, apron_, .17, b.p("neck")[1] - .10)
    m.belt(waist - .012, .034)
    if rolled:
        for s in "LR":
            m.add(m.sleeve(s, .74, 1.08, lambda t, a: .024 + .006 * math.sin(t * 9 + a), "linen", n=5, soft=(2, 1)).solid(.004), W=m.arm[s])
        m.flesh(lambda n: n.startswith(("forearm", "hand", "f_", "thumb")), "skin")
    else:
        cuffs(m, mat)
        hands(m)
    face(m, beard=beard, lash="hair_grey" if grey else "hair", scalp=1 if bald else 3)
    if hat != "capuche":
        hair(m, "hair_grey" if grey else "hair", bald=bald)
    if hat == "capuche":
        hood(m, "cloth2")
    elif hat == "bonnet":
        bonnet(m, "cloth2")
    trousers(m, legs)
    for s in "LR":
        m.boots(s, "leather", tall=.55)
    m.write(name)


def woman(name, body="woman", mat="cloth", apron_="linen", scarf="linen", grey=False, shawl_=False, bun=True):
    m = Maker(body, hero=GENS); b = m.b
    waist = b.p("spine.002")[1] - .03
    top = hauberk(m, mat, grow=.013)
    collar(m, top)
    sk = m.skirt(waist, b.p("foot.L")[1] - .02, .020, mat, trim=None, flare=.06, depth=.022, folds=11, slits=False, n=22)
    if apron_:
        apron(m, top, sk, apron_, .16, 0)
    c = [(0, waist + d, b.p("hips")[2]) for d in (-.018, 0, .018)]
    m.add(loft(c, Z, X, m.trunk[0], M=40, grow=.030, mat="leather", soft=(3, 1)).solid(.003), hips=.3, spine__001=.7)
    cuffs(m, mat, .012)
    hands(m)
    face(m, beard=1.0, brow=1.0, lash="hair_grey" if grey else "hair")
    hair(m, "hair_grey" if grey else "hair", bun=False, grow=.005 if scarf else .009)
    tresses(m, "hair_grey" if grey else "hair", braid=body != "woman_old" and not scarf, over=.062 if shawl_ else .034, veil=bool(scarf))
    if scarf:
        hood(m, scarf, point=False, grow=.014, wide=.86, tall=.098, mid=-.022)
    if shawl_:
        shawl(m, "cloth2")
    for s in "LR":
        m.boots(s, "leather", tall=.7)
    m.write(name)


def clan(name, body="orc_b", kind="chasseur"):
    """Gens du campement orc : peaux, fourrures et tabliers, sans armure."""
    she = body.startswith("orc_f")
    m = Maker(body, hero=dict(hand=1.16, forearm=1.14, foot=1.14, shin=1.06, chest=1.03) if she or kind in ("petit", "chaman") else ORC); b, k = m.b, m.k
    waist = b.p("spine.001")[1] - .01
    grey = kind == "chaman"
    lash = "hair_grey" if grey else "hair"
    face(m, "orc_skin", beard=1.0, brow=.5, lash=lash, scalp=3 if she or kind == "petit" else 1)
    if kind != "petit":
        tusks(m, 1.15 if she else 1.6)
    bare = ("upper_arm", "forearm", "hand", "f_", "thumb", "shoulder") + (() if grey or she else ("shin", "thigh")) + (("spine", "neck") if kind == "forgeron" else ())
    m.flesh(lambda n: n.startswith(bare), "orc_skin")
    top = None
    if kind != "forgeron":
        # Tunique de peau sans manches.
        polys = b.region(lambda q: q.startswith(("hips", "spine", "shoulder", "neck")), ("helper-tights",))[1]
        sx = b.p("upper_arm.L")[0] - .05 * k
        top = shell(b, polys, "cloth" if she or grey else "leather", .018, [((0, waist - .04, 0), (0, 1, 0)), ((sx, 0, 0), (-1, 0, 0)), ((-sx, 0, 0), (1, 0, 0)), ((0, b.p("neck")[1] - .04, 0), (0, -1, 0))], smooth=12)
        m.add(top.solid(.005))
        for q in top.edge_trim(.007, "leather_dark"):
            m.add(q)
    long = b.p("foot.L")[1] + .10 if grey or she else b.p("shin.L")[1] + .06
    sk = m.skirt(waist, long, .022, "cloth" if she or grey else "leather", trim="leather_dark", flare=.08, folds=9, slits=not (she or grey))
    if kind == "forgeron":
        apron(m, None, sk, "leather_dark", .19 * k, b.p("neck")[1] - .16)
    H.ceinturon(m, waist - .004, "leather_dark", "cuivre", h=.055 if kind == "petit" else .078, grow=.040, boss=.044 if kind == "petit" else .056 if she else .068, device="iron")
    for s in "LR":
        m.boots(s, "leather", tall=.6)
    if kind == "petit":
        bracers(m, "leather_dark", "leather", .35, .88, .012)
    else:
        for s in "LR":
            H.canon(m, s, "leather_dark", "cuivre", "arm", .30, .86, .012, .022, rim=.0075)
    c, rx, rz, top_ = head_axes(m)
    if kind == "chasseur":
        topknot(m); orc_shoulder(m, "L", False, 2)
        coif(m, "leather_dark", low=-.13, grow=.030, high=-.085); pelt(m, m.parts[-1], seed=7)
    elif kind == "chaman":
        hair(m, "hair_grey", low=-.12, grow=.012)
        cape(m); coif(m, "leather_dark", low=-.15, grow=.034, high=-.085); pelt(m, m.parts[-1], seed=9)
    elif kind == "forgeron":
        m.add(cord([(0, c[1] + .045, c[2]) + 1.05 / math.sqrt((math.sin(a) / rx) ** 2 + (math.cos(a) / rz) ** 2) * np.array([math.sin(a), 0, math.cos(a)]) for a in np.linspace(0, 2 * math.pi, 41)], .011, "cloth"), head=1)
    elif she:
        hair(m, "hair", grow=.009); tresses(m, over=.050)
    else:
        hair(m, "hair", grow=.014)
    if kind in ("chaman", "marchande"):
        # Collier d'os.
        y0 = b.p("neck")[1] - .02 * k
        for a in np.linspace(-1.15, 1.15, 13):
            y = y0 - (.10 + .075 * math.cos(a * 1.3)) * k
            h = m.torso[0].ray_cast(Vector((.115 * k * math.sin(a), y, .7)), Vector((0, 0, -1)), 1.2)
            if h[0] is not None:
                m.add(ball(np.array(h[0]) + [0, 0, .050 if kind == "chaman" else .030], np.array((.009, .026, .009)) * k, "linen", n=6, m=8), spine__003=1)
    m.write(name)


# --- armes et boucliers ---------------------------------------------------------

def blade(profile, thick, mat, n=2):
    """Lame : suite de (hauteur, bord avant z1, bord arrière z0), section en losange."""
    V, F, UV = [], [], []
    for y, z0, z1 in profile:
        zm = (z0 + z1) / 2
        for x, z in ((0, z0), (thick, zm - (z1 - z0) * .12), (thick, zm + (z1 - z0) * .12), (0, z1), (-thick, zm + (z1 - z0) * .12), (-thick, zm - (z1 - z0) * .12)):
            V.append((x * min(1, (z1 - z0) / .03), y, z))
    for i in range(len(profile) - 1):
        for j in range(6):
            k = (j + 1) % 6
            F.append([i * 6 + j, i * 6 + k, (i + 1) * 6 + k, (i + 1) * 6 + j])
            a, c = profile[i][0], profile[i + 1][0]
            UV.append([(j * .02, a), (j * .02 + .02, a), (j * .02 + .02, c), (j * .02, c)])
    p = Part(V, F, UV, mat, angle=12)
    if p.face_normals()[1][0] < 0:
        p.F = [f[::-1] for f in F]; p.UV = [f[::-1] for f in UV]
    return p


def pennon(y, half, length, n=16, m=7):
    """Flamme à deux queues, ondulée, des deux côtés."""
    V, F, UV = [], [], []
    for face in (1, -1):
        base = len(V)
        for i in range(n + 1):
            t = i / n
            for j in range(m + 1):
                s = 2 * j / m - 1
                notch = 1 - .38 * max(0, 1 - abs(s) * 1.25)      # échancrure au bout
                z = -.014 - length * t * notch
                h = half * (1 - .45 * t) * s - .035 * t * t
                V.append((.030 * math.sin(t * 7.5 + s * .5) * t ** .6 + face * .0015, y + h, z))
        for i in range(n):
            for j in range(m):
                a = base + i * (m + 1) + j
                q = [a, a + 1, a + m + 2, a + m + 1]
                uv = [(i / n * .5, j / m * .25), (i / n * .5, (j + 1) / m * .25), ((i + 1) / n * .5, (j + 1) / m * .25), ((i + 1) / n * .5, j / m * .25)]
                F.append(q if face > 0 else q[::-1]); UV.append(uv if face > 0 else uv[::-1])
    p = Part(V, F, UV, "cloth", angle=60)
    if p.face_normals()[0][0] < 0:
        p.F = [f[::-1] for f in F]; p.UV = [f[::-1] for f in UV]
    return p


def grip(y0, y1, r, mat="leather_dark"):
    return loft([(0, y, 0) for y in np.linspace(y0, y1, 25)], X, Z, None, M=12, grow=0, mat=mat, angle=80,
                radius=lambda t, a: r * (1 + .10 * math.sin(t * math.pi)) * (1 + .09 * abs(math.sin(t * 38 + a / 2))) * (1 + .18 * abs(math.cos(a + math.pi / 2))))


def bow_arc(r=.55, half=1.0, pull=.0):
    return [np.array([0, r * math.sin(a), -r * (1 - math.cos(a)) * 1.1 + .02]) for a in np.linspace(-half, half, 17)]


def weapons():
    W = {}
    def hilt(y, half, drop, low, r=.0155, mat="brass", gem="email_bleu"):
        """Monture héroïque : quillons épais qui s'évasent, écusson, gros pommeau rond à cabochon."""
        q = [np.array([0, y + drop * (abs(t) ** 2.2), half * t]) for t in np.linspace(-1, 1, 19)]
        out = [H.jonc(q, [.0115 + .0085 * abs(t) ** 2 for t in np.linspace(-1, 1, 19)], mat, 10), ball((0, y + .004, 0), (.026, .036, .046), mat, 8, 14)]
        out += [ball(q[i], (.022, .022, .022), mat, 7, 12) for i in (0, -1)] + [ball((g * .019, y + .004, 0), (.012, .017, .017), gem, 7, 12) for g in (1, -1)]
        out += [grip(low + .01, y - .005, r), H.jonc([(r * 1.25 * math.sin(a), low + .022, r * 1.25 * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 17)], .0055, mat, 8, True)]
        return out + [ball((0, low - .018, 0), (.025, .040, .040), mat, 9, 16)] + [ball((g * .020, low - .018, 0), (.011, .019, .019), gem, 7, 12) for g in (1, -1)]
    W["epee"] = [blade([(.10, -.034, .034), (.16, -.046, .046), (.50, -.040, .040), (.84, -.036, .036), (.94, -.020, .020), (1.0, -.001, .001)], .0085, "blade"), *hilt(.095, .135, .030, -.085)]
    W["epee_longue"] = [blade([(.10, -.036, .036), (.17, -.052, .052), (.24, -.044, .044), (.60, -.043, .043), (.96, -.039, .039), (1.07, -.022, .022), (1.14, -.001, .001)], .0095, "blade"), *hilt(.10, .165, .040, -.215, .0160)]
    W["fendoir"] = [blade([(.09, -.026, .030), (.20, -.036, .050), (.40, -.038, .078), (.58, -.036, .112), (.70, -.024, .124), (.78, .012, .108), (.84, .066, .074)], .0095, "blade_dark"),
                    H.jonc([(0, .11 + .60 * t, -.030 - .012 * math.sin(t * math.pi)) for t in np.linspace(0, 1, 12)], .0095, "cuivre", 8), *[ball((0, y, .012), (.016, .016, .016), "cuivre", 6, 10) for y in (.22, .36, .50)],
                    H.jonc([(0, .085 + .05 * abs(t) ** 2, .10 * t + .01) for t in np.linspace(-1, 1, 13)], [.012 + .006 * abs(t) for t in np.linspace(-1, 1, 13)], "iron", 9), grip(-.10, .08, .0185),
                    ball((0, -.115, 0), (.030, .034, .034), "cuivre", 8, 12)]
    shaft = lambda a, c, r=.014: loft([(0, y, 0) for y in np.linspace(a, c, 8)], X, Z, None, M=10, radius=lambda t, q: r, grow=0, mat="wood")
    W["hache"] = [shaft(-.14, .64, .017), blade([(.38, .02, .125), (.42, .0, .150), (.48, .0, .172), (.55, .0, .180), (.62, .0, .172), (.68, .03, .140)], .014, "blade_dark"), blade([(.50, -.11, .0), (.55, -.075, .0), (.60, -.03, .0)], .012, "blade_dark"),
                  ball((0, .54, 0), (.019, .075, .021), "iron", 6, 10), ball((0, -.14, 0), (.018, .016, .018), "iron", 5, 8)]
    W["javelot"] = [shaft(-.62, .78, .0115), blade([(.76, -.008, .008), (.82, -.022, .022), (.90, -.016, .016), (1.0, -.001, .001)], .006, "blade_dark"), ball((0, .76, 0), (.016, .03, .016), "iron", 6, 8)]
    # Lance de cavalerie : hampe de frêne qui s'affine, rondelle de garde, fer long, flamme aux couleurs du camp.
    flame = [pennon(1.93, .115, .50)]
    W["lance"] = [shaft(-.78, .55, .019), shaft(.50, 1.50, .0165), shaft(1.45, 2.22, .0135), grip(-.12, .10, .022, "leather"),
                  ball((0, .15, 0), (.062, .012, .062), "iron", 8, 14), ball((0, -.78, 0), (.022, .03, .022), "iron", 6, 8), ball((0, 2.22, 0), (.018, .05, .018), "iron", 6, 10),
                  blade([(2.24, -.008, .008), (2.31, -.024, .024), (2.38, -.019, .019), (2.50, -.001, .001)], .009, "blade")] + flame
    # La même, brisée à la joute : tronçon court hérissé d'éclats.
    shard = lambda q, h, r: loft([(.010 * math.cos(q) * (1 + t), .98 + h * t, .010 * math.sin(q) * (1 + t)) for t in np.linspace(0, 1, 6)], X, Z, None, M=5, radius=lambda t, a: r * (1.02 - t), grow=0, mat="wood")
    W["lance_brisee"] = [shaft(-.78, .55, .019), shaft(.50, 1.00, .0165), grip(-.12, .10, .022, "leather"), ball((0, .15, 0), (.062, .012, .062), "iron", 8, 14), ball((0, -.78, 0), (.022, .03, .022), "iron", 6, 8)] \
        + [shard(k * 1.1, [.26, .12, .19, .09, .15, .22][k], .0075) for k in range(6)]
    lath = [np.array([x, .34 - .10 * (abs(x) / .33) ** 1.7, .0]) for x in np.linspace(-.33, .33, 17)]
    W["arbalete"] = [box((0, .05, 0), (.045, .78, .05), "wood", bevel=.25), box((0, -.28, -.03), (.04, .16, .08), "wood", bevel=.3), cord(lath, .011, "blade_dark"),
                     cord([lath[0], np.array([0, .12, .032]), lath[-1]], .0022, "bone"), box((0, .12, .03), (.03, .03, .02), "brass"), box((0, .02, -.05), (.012, .16, .012), "iron"),
                     cord([np.array([-.03, .44, 0]), np.array([-.035, .50, 0]), np.array([0, .53, 0]), np.array([.035, .50, 0]), np.array([.03, .44, 0])], .005, "iron")]
    arc = bow_arc()
    W["arc"] = [cord(arc, .0105, "wood"), grip(-.05, .05, .015, "leather"), cord([arc[0], arc[-1]], .0018, "bone")]

    def board(outline, n, bend, mat, mat2=None, rim="iron"):
        """Bouclier cintré : outline(y) = demi-largeur. Face avant +Z."""
        ys = np.linspace(outline[0][0], outline[-1][0], n)
        hw = np.interp(ys, [o[0] for o in outline], [o[1] for o in outline])
        M_ = 15
        V, F, UV = [], [], []
        for y, h in zip(ys, hw):
            for s in np.linspace(-1, 1, M_):
                V.append((s * h, y, -bend * (s * h) ** 2 - .12 * (y) ** 2 * bend * .2))
        for i in range(n - 1):
            for j in range(M_ - 1):
                F.append([i * M_ + j, i * M_ + j + 1, (i + 1) * M_ + j + 1, (i + 1) * M_ + j])
                UV.append([(V[q][0], V[q][1]) for q in F[-1]])
        p = Part(V, F, UV, mat, angle=70)
        out = [p]
        trim = p.edge_trim(.0175, rim)
        back = Part(p.V - [0, 0, .012], [f[::-1] for f in F], [u[::-1] for u in UV], "wood_dark", angle=70)
        return out + trim + [back], p

    def behind(bend, half, low, high, cy=0.0):
        """Le dos qu'on voit toute la bataille : traverses, coussin, énarmes, guiche, rivets, lisière de cuir."""
        z = lambda x, y: -bend * x * x - .024 * bend * y * y - .013
        w_at = lambda y: float(np.interp(y, [o[0] for o in half], [o[1] for o in half]))

        def band(path, width, lift, thick, mat):
            """Lanière plate qui épouse le dos, `lift` : décollement au milieu."""
            path = [np.array(p, float) for p in path]
            V, F, UV = [], [], []
            n, run = len(path), 0
            for i, p in enumerate(path):
                d = path[min(i + 1, n - 1)] - path[max(i - 1, 0)]
                d /= np.linalg.norm(d)
                side = np.array([-d[1], d[0]]) * width / 2
                up = lift * math.sin(math.pi * i / (n - 1)) ** .6 if lift else 0
                run += np.linalg.norm(p - path[i - 1]) if i else 0
                for q, t in [(p - side, 0), (p - side, thick), (p + side, thick), (p + side, 0)]:
                    V.append((q[0], q[1], z(*q) - up - t))
                if i:
                    a = 4 * (i - 1)
                    for k in range(4):
                        F.append([a + k, a + 4 + k, a + 4 + (k + 1) % 4, a + (k + 1) % 4])
                        c = [(run, k * .03), (run + .03, k * .03), (run + .03, k * .03 + .03), (run, k * .03 + .03)]
                        # Le fil du bois suit la traverse.
                        UV.append([(v, u) for u, v in c] if mat.startswith("wood") else c)
            p = Part(V, F, UV, mat, angle=50)
            mid = np.mean(p.V, axis=0)
            top = [i for i, f in enumerate(F) if i % 4 == 1]
            if np.mean([p.face_normals()[i][2] for i in top]) > 0:
                p.F = [f[::-1] for f in F]; p.UV = [u[::-1] for u in UV]
            return p

        def line(x0, y0, x1, y1, n=13):
            return [(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t) for t in np.linspace(0, 1, n)]
        rivet = lambda x, y, r=.0085: ball((x, y, z(x, y) - .010), (r, r, .006), "iron", 4, 8)
        out = []
        for y in [low * .55 + cy * .2, high * .62 + cy * .2]:
            w = w_at(y) * .92
            out += [band(line(-w, y, w, y), .046, 0, .011, "wood_dark"), rivet(-w * .9, y), rivet(-w * .35, y), rivet(w * .35, y), rivet(w * .9, y)]
        # Coussin d'avant-bras, puis les deux énarmes.
        out.append(ball((0, cy, z(0, cy) - .004), (.095, .070, .020), "leather", 8, 16))
        for x in [-.095, .095]:
            out += [band(line(x, cy - .085, x * .92, cy + .085), .034, .050, .006, "leather_dark"), rivet(x, cy - .088, .010), rivet(x * .92, cy + .088, .010)]
        # La guiche, passée en biais.
        y0, y1 = low * .42, high * .80
        out.append(band(line(-w_at(y1) * .72, y1, w_at(y0) * .74, y0, 17), .026, .020, .004, "leather"))
        out += [rivet(-w_at(y1) * .72, y1, .010), rivet(w_at(y0) * .74, y0, .010)]
        # Lisière cousue.
        ys = np.linspace(low * .95, high * .95, 15)
        for s in [-1, 1]:
            out.append(band([(s * max(.01, w_at(y) - .020), y) for y in ys], .030, 0, .004, "leather_dark"))
        return out

    def finish(parts, face_, emblem, size, cy=0.0, boss=None, second=None, back=()):
        parts = list(parts)
        parts.append(applique(None, [face_], emblem, (0, cy), size))
        if second:
            parts.append(halves(face_, second))
        if boss:
            parts.append(ball((0, cy, .0), (boss, boss, boss * .8), "iron", 8, 16))
        return parts + list(back)
    ecu = [(-.52, .02), (-.40, .13), (-.2, .22), (.05, .275), (.28, .285), (.36, .27), (.40, .22)]
    pts, f = board(ecu, 24, .9, "cloth", rim="brass")
    W["ecu"] = finish(pts, f, "couronne", .19, .12, None, "cloth2", behind(.9, ecu, -.52, .40, .04))
    pts, f = board([(-.50, .29), (-.47, .31), (.47, .31), (.50, .29)], 20, 1.5, "cloth", rim="cuivre")
    W["pavois"] = finish(pts, f, "anneau", .23, .0, .065, None, behind(1.5, [(-.50, .29), (-.47, .31), (.47, .31), (.50, .29)], -.50, .50))
    rond = [(-.33 + .66 * t, .33 * math.sqrt(max(.01, 1 - (2 * t - 1) ** 2))) for t in np.linspace(.01, .99, 23)]
    pts, f = board(rond, 23, .5, "wood")
    W["rondache"] = finish(pts, f, "piece", .20, .0, .06, None, behind(.5, rond, -.33, .33))
    for name, parts in W.items():
        for p in parts:
            p.W = np.zeros((len(p.V), 1)) + 1
        export_static(OUT + "../weapons/" + name + ".glb", parts)


ALL = {"chevalier": knight, "chevalier_camail": lambda: knight("chevalier_camail", head="camail"), "chevalier_nu": lambda: knight("chevalier_nu", "human_b", "nu"), "chevalier_dame": lambda: knight("chevalier_dame", "woman", "nu"),
       "centurion_nu": lambda: orc("centurion_nu", captain=True, bare=True), "homme_armes": man_at_arms, "arbaletrier": crossbowman, "centurion": lambda: orc("centurion", captain=True), "legionnaire": lambda: orc("legionnaire"),
       "lanceur": lambda: orc("lanceur", light=True), "percepteur": lambda: bandit("percepteur", captain=True), "brigand": lambda: bandit("brigand"),
       "braconnier": lambda: bandit("braconnier", archer=True), "armes": weapons,
       "marchande": lambda: woman("marchande"), "villageoise": lambda: woman("villageoise", "woman_b", scarf=None, apron_=None, shawl_=True), "ancienne": lambda: woman("ancienne", "woman_old", grey=True, scarf="cloth2", shawl_=True, apron_=None),
       "forgeron": lambda: peasant("forgeron", "man_strong", "cloth", apron_="leather_dark", beard=.35, rolled=True), "paysan": lambda: peasant("paysan", hat="bonnet"),
       "vieux": lambda: peasant("vieux", "man_old", grey=True, bald=True, beard=.8, hem=-.12), "voyageur": lambda: peasant("voyageur", hat="capuche", beard=.4),
       "garcon": lambda: peasant("garcon", "boy", beard=1.0, hem=-.04), "fillette": lambda: woman("fillette", "girl", apron_="linen", scarf=None, bun=False),
       "chef_pie": lambda: chief("chef_pie", "woman_b", "pie"), "chef_borgne": lambda: chief("chef_borgne", "human_b", "borgne"), "chef_ferrant": lambda: chief("chef_ferrant", "man_strong", "ferrant"),
       "sergente": lambda: companion("sergente"), "pisteur": lambda: companion("pisteur"), "rebouteuse": lambda: woman("rebouteuse", "woman_d", mat="cloth2", apron_="linen", scarf=None, grey=True, shawl_=True),
       "orc_forgeron": lambda: clan("orc_forgeron", "orc", "forgeron"), "orc_chaman": lambda: clan("orc_chaman", "orc_old", "chaman"), "orc_marchande": lambda: clan("orc_marchande", "orc_f", "marchande"),
       "orc_chasseur": lambda: clan("orc_chasseur", "orc_b", "chasseur"), "orc_petit": lambda: clan("orc_petit", "orc_kid", "petit"),
       # Variantes tête différente : un soldat sur deux (voir FighterView.setup).
       "homme_armes_b": lambda: man_at_arms("homme_armes_b", hat=False), "arbaletrier_b": lambda: crossbowman("arbaletrier_b", hat=False),
       "legionnaire_b": lambda: orc("legionnaire_b", bare=True), "brigand_b": lambda: bandit("brigand_b", bare=True, style=1),
       "homme_armes_c": lambda: man_at_arms("homme_armes_c", hat=False, style=2), "arbaletrier_c": lambda: crossbowman("arbaletrier_c", hat=False, style=2),
       "brigand_c": lambda: bandit("brigand_c", bare=True, style=2), "braconnier_b": lambda: bandit("braconnier_b", archer=True, bare=True, style=1),
       "homme_armes_d": lambda: man_at_arms("homme_armes_d", helm="nasal"), "homme_armes_e": lambda: man_at_arms("homme_armes_e", hat=False, helm="calotte"),
       "arbaletrier_d": lambda: crossbowman("arbaletrier_d", hat=False, helm="calotte"), "brigand_d": lambda: bandit("brigand_d", style=1, helm="rafistole"), "brigand_e": lambda: bandit("brigand_e", style=2, helm="nasal"),
       "braconnier_c": lambda: bandit("braconnier_c", archer=True, style=2), "legionnaire_c": lambda: orc("legionnaire_c", helm="pointe"), "lanceur_b": lambda: orc("lanceur_b", light=True, helm="cuir")}
if __name__ == "__main__":
    os.makedirs(OUT + "../weapons", exist_ok=True)
    for n in sys.argv[1:] or ALL:
        ALL[n]()
