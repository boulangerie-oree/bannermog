"""Textures calculées (pas de photo) : mailles rivetées, peau, emblèmes des armées. Usage : python tools/make_textures.py"""
import math, os
import numpy as np
from PIL import Image, ImageDraw
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "")


def noise(n, beta, seed, lo=0.0):
    """Bruit en 1/f^beta, raccordable, entre 0 et 1."""
    r = np.random.default_rng(seed)
    f = np.hypot(*np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n))
    f[0, 0] = 1
    a = np.fft.ifft2(np.fft.fft2(r.normal(size=(n, n))) * np.where(f > lo, f ** (-beta), 0)).real
    return np.clip((a - a.mean()) / a.std() / 5 + .5, 0, 1)


def save(name, kind, a):
    Image.fromarray(np.clip(a * 255, 0, 255).astype(np.uint8)).save(OUT + f"{name}_{kind}.jpg", quality=92)


def normal(h, k):
    dx, dy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k, (np.roll(h, 1, 0) - np.roll(h, -1, 0)) * k
    n = np.stack([-dx, -dy, np.ones_like(h)], 2)
    return n / np.linalg.norm(n, axis=2, keepdims=True) * .5 + .5


def mail(n=1024, cols=12):
    p = n / cols
    rows = cols * 2
    q = n / rows
    y, x = np.mgrid[0:n, 0:n].astype(np.float64)
    H = np.full((n, n), -1.0)
    r, w = p * .46, p * .090
    for s in range(rows):
        cy = (s + .5) * q
        off = .5 * p * (s % 2)
        dy = (y - cy + n / 2) % n - n / 2
        for o in (0.0,):
            dx = (x - off + p / 2) % p - p / 2
            # Anneau penché, une rangée sur deux dans l'autre sens.
            d = np.abs(np.hypot(dx, dy * 1.02) - r)
            z = np.sqrt(np.clip(1 - (d / w) ** 2, 0, 1)) * w + dy * .34 * (1 if s % 2 else -1) * .0 + dx * .24 * (1 if s % 2 else -1)
            H = np.where(d < w, np.maximum(H, z), H)
    gap = H <= -1.0 + 1e-6
    H = np.where(gap, -p * .22, H)
    t = np.clip((H + p * .12) / (p * .32), 0, 1)
    # Chaque anneau garde sa teinte sur tout son tour ; l'ombre n'est que dans les trous et aux croisements.
    near = sum(np.roll(np.roll(gap.astype(float), i, 0), j, 1) for i in (-6, 0, 6) for j in (-6, 0, 6)) / 9
    ring = np.where(gap, .10, .40 + .24 * t - .10 * near)
    wear = noise(n, 1.3, 3)
    save("mailles", "couleur", np.stack([ring * (.8 + .4 * wear) * c for c in (.98, 1.0, 1.04)], 2))
    save("mailles", "relief", normal(H, .55))
    save("mailles", "orm", np.stack([.25 + .75 * t, .35 + .25 * wear, np.where(gap, .1, .85)], 2))


def skin(n=1024):
    big, mid, pore = noise(n, 1.8, 7), noise(n, 1.1, 8, 6), noise(n, .35, 9, 60)
    red = noise(n, 1.6, 10, 2)
    v = .80 + .22 * (big - .5) + .22 * (mid - .5) + .12 * (pore - .5)
    save("peau", "couleur", np.stack([v * (1 + .10 * (red - .5)), v * (1 - .22 * (red - .5)), v * (1 - .22 * (red - .5))], 2))
    save("peau", "relief", normal(pore * .5 + mid * 1.6, 2.2))
    save("peau", "orm", np.stack([np.ones((n, n)), .48 + .3 * (pore - .5) + .3 * (mid - .5), np.zeros((n, n))], 2))


def split_crown(x, y):
    """La Couronne Fendue : une couronne à trois pointes, brisée en deux moitiés décalées."""
    crack = .07 * np.where((y * 3.1) % 1 < .5, (y * 3.1) % 1, 1 - (y * 3.1) % 1) * 4 - .07
    y2 = y - np.where(x > crack, .09, -.07)
    ax = np.abs(x)
    base = (y2 > -.66) & (y2 < -.44) & (ax < .78)
    edge = .80 + .10 * np.clip(y2 + .36, 0, 1)
    top = np.maximum(.72 - 2.1 * np.abs(ax - .82 + .04), .86 - 2.3 * ax)
    body = (y2 > -.36) & (ax < edge) & (y2 < np.maximum(top, -.12))
    beads = (np.hypot(ax - .78, y2 - .80) < .10) | (np.hypot(ax, y2 - .93) < .10)
    return (base | body | beads) & (np.abs(x - crack) > .045)


def oath_ring(x, y):
    """Le Fer-Serment : un anneau de chaîne fermé par deux chevrons."""
    r = np.hypot(x, y)
    chev = [(np.abs(y - c + np.abs(x) * .8) < .12) & (np.abs(x) < .46) for c in (.55, .18, -.19)]
    return ((r > .74) & (r < .95)) | chev[0] | chev[1] | chev[2]


def purse(x, y):
    """Les bandits du Percepteur : une pièce percée, entaillée."""
    r = np.hypot(x, y)
    return (r < .85) & ~((np.abs(x) < .2) & (np.abs(y) < .2)) & ~((r > .60) & (r < .68)) & ~((np.abs(x - y * .5) < .05) & (y > .2))


def oak_cluster(n=1024, seed=5):
    """Rameau de chêne : feuilles superposées, des plus sombres (dessous) aux plus claires."""
    r = np.random.default_rng(seed)
    im = Image.new("RGBA", (n, n), (44, 54, 24, 0))
    d = ImageDraw.Draw(im)
    tips = []
    for a in np.linspace(-1.25, 1.25, 9):
        L = n * r.uniform(.60, .86) * (1 - abs(a) * .18)
        p = [(n / 2 + math.sin(a * t) * L * t, n * .97 - math.cos(a * t * .9) * L * t) for t in np.linspace(0, 1, 9)]
        d.line(p, fill=(70, 54, 36, 255), width=5)
        tips += [(x, y, a) for x, y in p[2:]]
    leaves = []
    for x, y, a in tips:
        for _ in range(16):
            leaves.append((x + r.normal(0, n * .050), y + r.normal(0, n * .050), a + r.normal(0, .9), r.uniform(.028, .050) * n))
    r.shuffle(leaves)
    for i, (x, y, a, L) in enumerate(leaves):
        t = i / len(leaves)
        base = np.array([62, 78, 30]) * (1 - t) + np.array([118, 134, 56]) * t
        if r.random() < .10:
            base = np.array([150, 128, 52])
        base = base * r.uniform(.85, 1.15)
        u, v = np.array([math.sin(a), -math.cos(a)]), np.array([math.cos(a), math.sin(a)])
        # Contour lobé d'une feuille de chêne.
        side = lambda s: [np.array([x, y]) + u * L * q + v * s * L * .30 * math.sin(q * math.pi) ** .7 * (1 + .24 * math.sin(q * 20)) for q in np.linspace(0, 1, 14)]
        A, B = side(1), side(-1)
        d.polygon([tuple(q) for q in A + B[::-1]], fill=tuple(int(c) for c in base) + (255,))
        mid = [tuple(np.array([x, y]) + u * L * q) for q in (0, 1)]
        d.polygon([tuple(q) for q in A] + [mid[1], mid[0]], fill=tuple(int(c * .86) for c in base) + (255,))
        d.line(mid, fill=tuple(int(min(255, c * 1.25)) for c in base) + (255,), width=2)
    save_cut(im, "feuillage_chene")


def fir_branch(n=1024, seed=6):
    r = np.random.default_rng(seed)
    im = Image.new("RGBA", (n, n), (26, 38, 22, 0))
    d = ImageDraw.Draw(im)

    def twig(x, y, a, L, k):
        steps = int(L / 7)
        for i in range(steps):
            t = i / steps
            px, py = x + math.sin(a) * L * t, y - math.cos(a) * L * t
            for s in (-1, 1):
                b = a + s * r.uniform(.6, 1.1)
                l = n * .038 * (1 - .5 * t) * r.uniform(.8, 1.2)
                g = r.uniform(.75, 1.25) * (.8 + .5 * t)
                d.line([(px, py), (px + math.sin(b) * l, py - math.cos(b) * l)], fill=(int(40 * g), int(62 * g), int(34 * g), 255), width=4)
        d.line([(x, y), (x + math.sin(a) * L, y - math.cos(a) * L)], fill=(66, 48, 32, 255), width=5)
    for i, t in enumerate(np.linspace(.04, .86, 15)):
        for s in (-1, 1):
            twig(n / 2, n * (.98 - .92 * t), s * r.uniform(.75, .95), n * .46 * (1 - t) ** .7 + n * .05, 1)
    twig(n / 2, n * .98, 0, n * .94, 1)
    save_cut(im, "feuillage_sapin")


def save_cut(im, name):
    """Réduit en gardant la couleur des feuilles jusque dans le vide : pas de liseré sombre au loin."""
    a = np.asarray(im.resize((512, 512), Image.LANCZOS)).astype(float)
    rgb, al = a[..., :3], a[..., 3:] / 255
    mean = (rgb * al).sum((0, 1)) / al.sum()
    rgb = rgb * al + mean * (1 - al)
    Image.fromarray(np.dstack([rgb, al[..., 0] * 255]).astype(np.uint8)).save(OUT + name + ".png")


def broken_moon(n=1024):
    """La lune brisée : un globe fendu dont un quartier s'est détaché en éclats."""
    y, x = np.mgrid[0:n, 0:n] / n * 2 - 1
    col, alpha = np.zeros((n, n)), np.zeros((n, n))
    rough, crag = noise(n, 1.7, 31), noise(n, 1.1, 32, 3)
    R = .56
    r = np.hypot(x + .14, y)
    z = np.sqrt(np.clip(1 - (r / R) ** 2, 0, 1))
    light = np.clip(.35 * z + .75 * (-(x + .14) / R * .55 - y / R * .35 + z * .6), .05, 1.2)
    crack = .30 * y + .13 * np.sin(y * 9) * .6 + .10 * (crag - .5) * 2 + .18
    main = (r < R) & (x < crack)
    col, alpha = np.where(main, light, col), np.where(main, 1, alpha)
    for cx, cy, s, dx in [(.46, -.20, .24, .1), (.50, .16, .17, .2), (.72, -.02, .09, .4), (.40, .40, .09, .1), (.66, .30, .055, .3), (.80, -.30, .05, .2), (.60, -.46, .045, 0), (.86, .14, .028, 0), (.52, .54, .03, 0)]:
        a = np.arctan2(y - cy, x - cx)
        rr = np.hypot(x - cx, (y - cy) * (1 + dx))
        # Éclat anguleux : intersection de quelques cassures droites.
        g = np.random.default_rng(int(cx * 1000 + cy * 77 + 500))
        cuts = np.linspace(0, 2 * math.pi, 7)[:-1] + g.uniform(-.35, .35, 6)
        edge = s * np.min([g.uniform(.7, 1.1) / np.maximum(np.cos(a - c), .08) for c in cuts], 0) * (1 + .10 * (crag - .5))
        m = rr < edge
        sh = np.clip(.75 - (x - cx) / s * .35 - (y - cy) / s * .25, .1, 1.1)
        col, alpha = np.where(m, sh, col), np.where(m, 1, alpha)
    v = np.clip(col * (.70 + .55 * (rough - .5) + .45 * (crag - .5)) + .12, 0, 1)
    im = Image.fromarray((np.dstack([v * .96, v * .97, v, alpha]) * 255).clip(0, 255).astype(np.uint8))
    im.resize((512, 512), Image.LANCZOS).save(OUT + "lune_brisee.png")


if __name__ == "__main__":
    mail()
    skin()
    oak_cluster()
    fir_branch()
    broken_moon()
    n = 1024
    y, x = np.mgrid[0:n, 0:n]
    wear = noise(n, .9, 21, 8)
    for name, f in {"couronne": split_crown, "anneau": oath_ring, "piece": purse}.items():
        a = f((x + .5) / n * 2 - 1, 1 - (y + .5) / n * 2).astype(float) * (wear > .22)
        im = Image.fromarray((a * 255).astype(np.uint8)).resize((256, 256), Image.LANCZOS)
        Image.merge("LA", (Image.new("L", im.size, 255), im)).convert("RGBA").save(OUT + f"embleme_{name}.png")
