"""Bêtes du village, modelées en volumes fondus (surface implicite puis maillage par tétraèdres).
Sortie : assets/nature/{poule,poule_b,coq,mouton,mouton_b}.glb. Repère : la bête regarde vers +z, pattes à y = 0."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_trees import save
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets/nature/")


def rot(pitch=0., yaw=0., roll=0.):
    c, s = np.cos, np.sin
    X = np.array([[1, 0, 0], [0, c(pitch), -s(pitch)], [0, s(pitch), c(pitch)]])
    Y = np.array([[c(yaw), 0, s(yaw)], [0, 1, 0], [-s(yaw), 0, c(yaw)]])
    Z = np.array([[c(roll), -s(roll), 0], [s(roll), c(roll), 0], [0, 0, 1]])
    return Y @ X @ Z


def ell(c, r, R=np.eye(3)):
    c, r = np.array(c, float), np.array(r, float)
    def f(p):
        q = (p - c) @ R
        k = np.linalg.norm(q / r, axis=-1)
        return k * (k - 1) / np.maximum(np.linalg.norm(q / r ** 2, axis=-1), 1e-6)
    return f


def cap(a, b, ra, rb):
    a, b = np.array(a, float), np.array(b, float)
    def f(p):
        t = np.clip(((p - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
        return np.linalg.norm(p - a - t[..., None] * (b - a), axis=-1) - (ra + (rb - ra) * t)
    return f


def noise(p, s, k=0.):
    x, y, z = p[..., 0] * s, p[..., 1] * s, p[..., 2] * s
    return np.sin(x + 1.7 * np.sin(y * .9 + k) + k) * np.sin(y * 1.1 + 1.3 * np.sin(z * .8 + k * 2)) * np.cos(z + 1.1 * np.sin(x * .7 - k))


def mesh(parts, step, lo, hi, disp=None, paint=None, raw=False):
    """parts : [(fonction, couleur, fondu)]. Renvoie les triangles par coin."""
    axes = [np.arange(a, b + step, step) for a, b in zip(lo, hi)]
    G = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
    def field(p):
        d = None
        for f, _, k in parts:
            e = f(p)
            if d is None:
                d = e
            else:
                h = np.clip(.5 + .5 * (d - e) / k, 0, 1)
                d = d * (1 - h) + e * h - k * h * (1 - h)
        return d + (disp(p) if disp else 0)
    V = field(G)
    n = V.shape
    idx = np.arange(V.size).reshape(n)
    P, F = G.reshape(-1, 3), V.reshape(-1)
    c = [idx[i:n[0] - 1 + i, j:n[1] - 1 + j, k:n[2] - 1 + k].reshape(-1) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    near = np.min([F[q] for q in c], 0) * np.max([F[q] for q in c], 0) < 0
    c = [q[near] for q in c]
    tri = []
    for t in [(0, 1, 3, 7), (0, 3, 2, 7), (0, 2, 6, 7), (0, 6, 4, 7), (0, 4, 5, 7), (0, 5, 1, 7)]:
        T = np.stack([c[q] for q in t], 1)
        ins = F[T] < 0
        cnt = ins.sum(1)
        o = np.argsort(~ins, axis=1, kind="stable")
        T = np.take_along_axis(T, o, 1)
        a = T[cnt == 1]
        tri.append(np.stack([a[:, [0, 1]], a[:, [0, 2]], a[:, [0, 3]]], 1))
        a = T[cnt == 3]
        tri.append(np.stack([a[:, [0, 3]], a[:, [1, 3]], a[:, [2, 3]]], 1))
        a = T[cnt == 2]
        q = [a[:, [0, 2]], a[:, [0, 3]], a[:, [1, 3]], a[:, [1, 2]]]
        tri += [np.stack([q[0], q[1], q[2]], 1), np.stack([q[0], q[2], q[3]], 1)]
    E = np.sort(np.concatenate(tri).reshape(-1, 2), 1)
    u, inv = np.unique(E, axis=0, return_inverse=True)
    w = F[u[:, 0]] / (F[u[:, 0]] - F[u[:, 1]])
    X = P[u[:, 0]] + (P[u[:, 1]] - P[u[:, 0]]) * w[:, None]
    I = inv.reshape(-1, 3)
    # Un peu de relâchement : triangles plus réguliers, puis retour sur la surface.
    def grad(x, e=step * .35):
        g = np.stack([field(x + d) - field(x - d) for d in np.eye(3) * e], -1)
        return g / np.maximum(np.linalg.norm(g, axis=-1, keepdims=True), 1e-9)
    for _ in range(3):
        acc, num = np.zeros_like(X), np.zeros(len(X))
        for a, b in [(0, 1), (1, 2), (2, 0)]:
            np.add.at(acc, I[:, a], X[I[:, b]]); np.add.at(num, I[:, a], 1)
            np.add.at(acc, I[:, b], X[I[:, a]]); np.add.at(num, I[:, b], 1)
        X = acc / num[:, None]
        X -= grad(X) * np.clip(field(X), -step, step)[:, None]
    N = grad(X)
    T = X[I]
    area = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1)
    I = I[area > step * step * .002]
    T = X[I]
    flip = (np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]) * N[I].sum(1)).sum(1) < 0
    I[flip] = I[flip][:, ::-1]
    D = np.stack([f(X) for f, _, _ in parts], 1)
    W = np.exp(-(D - D.min(1, keepdims=True)) / (step * .7))
    C = (W / W.sum(1, keepdims=True)) @ np.array([c for _, c, _ in parts], float)
    C = C * (.72 + .28 * np.clip(N[:, 1:2] * .7 + .6, 0, 1))
    if paint:
        C = paint(X, N, C, D.argmin(1))
    print("   ", len(I), "triangles")
    if raw:
        return X, N, I, np.clip(C, 0, 1), D
    return X[I].reshape(-1, 3), N[I].reshape(-1, 3), np.clip(C, 0, 1)[I].reshape(-1, 3)


def write(name, parts):
    out = []
    p, n, c = [np.concatenate(x) for x in zip(*parts)]
    save(OUT + name + ".glb", [("bete", p, n, p[:, [0, 1]] * 3, np.clip(c ** 2.2 / 2, 0, 1), np.zeros((len(p), 2)))])


def hen(name, body, neck, tail, cock=False, spots=.25):
    red, horn = (.72, .09, .06), (.80, .62, .28)
    k = 1.18 if cock else 1.0
    s = [(ell((0, .205, -.005), (.082, .088, .135), rot(.28)), body, .01), (ell((0, .195, .07), (.070, .075, .075)), body, .05),
         (ell((0, .265, -.125), (.030, .055, .085), rot(.75)), tail, .04), (cap((0, .235, .085), (0, .345 * k, .135), .050, .027), neck, .05),
         (ell((0, .368 * k, .143), (.025, .026, .034)), neck, .02)]
    for q in (-1, 1):
        s.append((ell((q * .070, .215, -.02), (.022, .055, .105), rot(.22, q * .10)), tuple(.82 * np.array(body)), .012))
        s.append((ell((q * .035, .125, .0), (.030, .045, .036)), body, .03))
    for i, (w, L) in enumerate([(.0, .10), (.012, .085), (-.012, .085)]):     # plumes de la queue
        s.append((ell((w, .31 + .01 * i, -.165), (.009, .030, L), rot(.95 + .12 * i, w * 9)), tail, .012))
    if cock:
        for i in range(7):
            a = i / 6
            s.append((ell(((i % 3 - 1) * .018, .36 - .10 * a, -.17 - .055 * np.sin(a * 2.4)), (.008, .018, .075), rot(.9 - 1.9 * a, (i % 3 - 1) * .2)), tail, .012))
    fine = [(cap((0, .366 * k, .170), (0, .358 * k, .200), .010, .002), horn, .004)]
    h = .030 if cock else .018
    for i in range(4):
        fine.append((ell((0, .392 * k + h * .35, .120 + .016 * i), (.0045, h * (1 - .16 * abs(i - 1.3)), .011), rot(-.25)), red, .006))
    for q in (-1, 1):
        fine.append((ell((q * .009, .340 * k, .168), (.006, .020 if cock else .013, .009)), red, .004))
        fine.append((ell((q * .0245, .372 * k, .153), (.0035, .0055, .0055)), (.05, .03, .02), .001))
        fine.append((cap((q * .035, .11, .0), (q * .035, .010, .008), .0085, .0065), horn, .004))
        for a in (-.5, 0, .5, np.pi):
            L = .05 if a < 3 else .022
            fine.append((cap((q * .035, .008, .008), (q * .035 + np.sin(a) * L, .005, .008 + np.cos(a) * L), .0065, .0035), horn, .004))
    def paint(X, N, C, who):
        f = noise(X, 150, .4) * noise(X, 95, 2.)
        scale = np.sin(X[:, 2] * 230 + 2.2 * np.sin(X[:, 1] * 170)) * .5 + .5
        return C * (1 + spots * f[:, None]) * (.80 + .25 * scale[:, None])
    soft = lambda p: .0022 * noise(p, 120, 1.)
    write(name, [mesh(s, .0135, (-.13, .05, -.33), (.13, .48, .23), soft, paint), mesh(fine, .0068, (-.10, -.006, -.05), (.10, .49, .22))])


def sheep(name, grazing):
    wool, face = (.56, .53, .47), (.15, .145, .14)
    s = [(ell((0, .56, -.02), (.205, .225, .41)), wool, .01), (ell((0, .57, -.26), (.20, .215, .20)), wool, .08), (ell((0, .56, .24), (.185, .215, .20)), wool, .08),
         (ell((0, .52, -.44), (.045, .11, .045)), wool, .05)]
    if grazing:
        s.append((cap((0, .58, .34), (0, .42, .56), .135, .085), wool, .07))
        a, b, R = np.array((0, .40, .58)), np.array((0, .13, .69)), rot(1.15)
    else:
        s.append((cap((0, .66, .32), (0, .84, .47), .135, .088), wool, .07))
        a, b, R = np.array((0, .88, .49)), np.array((0, .79, .72)), rot(.38)
    s.append((ell(a + R @ V(0, .05, -.01), (.070, .045, .065)), wool, .03))
    for q in (-1, 1):
        for z in (-.30, .27):
            s.append((cap((q * .115, .44, z), (q * .115, .30, z), .075, .050), wool, .05))
    legs = [(cap(a, b, .072, .046), face, .01), (ell(b, (.045, .042, .05)), tuple(1.3 * np.array(face)), .02)]
    for q in (-1, 1):
        legs.append((ell(a + R @ V(q * .105, .01, -.01), (.058, .017, .030), rot(0, 0, -q * .35)), face, .012))
        legs.append((ell(a + R @ V(q * .058, .018, .065), (.009, .011, .013)), (.03, .02, .01), .002))
        for z in (-.30, .27):
            legs.append((cap((q * .115, .34, z), (q * .115, .19, z + (.0 if z > 0 else -.02)), .034, .024), face, .01))
            legs.append((cap((q * .115, .19, z + (.0 if z > 0 else -.02)), (q * .115, .03, z), .024, .020), face, .012))
            legs.append((ell((q * .115, .022, z + .012), (.029, .026, .036)), (.06, .05, .045), .006))
    curl = lambda p: -.010 * np.abs(noise(p, 34, .3)) - .005 * np.abs(noise(p, 70, 1.7)) + .008
    def paint(X, N, C, who):
        deep = np.clip(-curl(X) / .030 + .92, .74, 1.06)[:, None]
        dirt = np.clip((.50 - X[:, 1]) * 2.2, 0, .55)[:, None]
        return C * deep * (1 - dirt * np.array([.5, .6, .75]))
    write(name, [mesh(s, .022, (-.32, .20, -.62), (.32, 1.06, .78), curl, paint), mesh(legs, .018, (-.24, -.01, -.42), (.24, 1.02, .82))])


def dog():
    """Chien de berger : corps d'un bloc, pattes à part pour pouvoir trotter (chien.glb, chien_patte.glb)."""
    fawn, dark, pale = (.50, .40, .29), (.20, .17, .15), (.74, .68, .58)
    s = [(ell((0, .46, .13), (.095, .125, .17)), fawn, .01), (ell((0, .475, -.10), (.078, .095, .20)), fawn, .06), (ell((0, .46, -.25), (.080, .105, .11)), fawn, .05),
         (ell((0, .40, .17), (.070, .085, .11)), pale, .05), (cap((0, .52, .22), (0, .66, .33), .082, .058), fawn, .05), (ell((0, .69, .355), (.060, .060, .075)), fawn, .025)]
    for q in (-1, 1):
        s.append((ell((q * .075, .40, .14), (.040, .095, .060)), fawn, .03))
        s.append((ell((q * .070, .40, -.27), (.045, .105, .070), rot(-.25)), fawn, .03))
    for i in range(5):        # queue en panache
        t = i / 4
        s.append((ell((0, .50 + .10 * np.sin(t * 2.0), -.35 - .22 * t), (.022 + .016 * np.sin(t * 3), .030 + .022 * np.sin(t * 3), .060)), fawn if i < 3 else pale, .03))
    a = np.array((0, .675, .40))
    h = [(cap(a, a + V(0, -.022, .105), .036, .023), fawn, .01), (ell(a + V(0, -.012, .128), (.015, .012, .012)), (.03, .025, .025), .003)]
    for q in (-1, 1):
        h.append((ell((q * .047, .752, .325), (.021, .040, .011), rot(-.15, q * .5, -q * .25)), dark, .010))
        h.append((ell((q * .060, .775, .340), (.016, .016, .009), rot(.9, q * .5)), dark, .008))      # pointe cassée
        h.append((ell((q * .032, .708, .417), (.0085, .0085, .007)), (.025, .015, .008), .002))
    fur = lambda p: .0025 * noise(p * np.array([1, 1, .45]), 75, .6) + .0018 * noise(p * np.array([1, 1, .4]), 160, 2.)
    def paint(X, N, C, who):
        # Manteau sombre sur le dos, poitrail clair.
        back = .85 * np.clip((X[:, 1] - .50 + .03 * noise(X, 22, 1.)) * 9, 0, 1) * np.clip((.30 - X[:, 2]) * 9, 0, 1)
        C = C * (1 - back[:, None]) + np.array(dark) * back[:, None]
        return C * (1 + .22 * noise(X * np.array([1, 1, .4]), 140, .4))[:, None]
    write("chien", [mesh(s, .0165, (-.17, .22, -.66), (.17, .80, .47), fur, paint), mesh(h, .0085, (-.10, .60, .28), (.10, .82, .56), None, None)])
    # Patte : épaule à l'origine.
    leg = [(cap((0, 0, 0), (0, -.14, -.012), .040, .026), fawn, .01), (cap((0, -.14, -.012), (0, -.335, .0), .023, .017), fawn, .012), (ell((0, -.352, .014), (.023, .019, .034)), pale, .01)]
    write("chien_patte", [mesh(leg, .0095, (-.06, -.38, -.07), (.06, .06, .08), None, None)])


V = lambda *a: np.array(a, float)
if __name__ == "__main__":
    hen("poule", (.48, .27, .14), (.58, .36, .17), (.17, .11, .08))
    hen("poule_b", (.70, .67, .61), (.64, .59, .51), (.34, .31, .29), spots=.5)
    hen("coq", (.26, .12, .08), (.70, .42, .15), (.05, .10, .09), cock=True)
    dog()
    sheep("mouton", False)
    sheep("mouton_b", True)
