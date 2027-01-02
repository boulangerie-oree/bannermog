"""Emblèmes des chefs de bande : plume (Maheut la Pie), œil barré (Gaspard le Borgne), fer à cheval (le Grand Ferrant)."""
import math, os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
from make_textures import noise, OUT


def feather(x, y):
    # Repère couché : t le long de la hampe, s en travers.
    a = math.radians(62)
    t, s = x * math.cos(a) + y * math.sin(a), -x * math.sin(a) + y * math.cos(a)
    s = s - .10 * np.sin(t * 2.0)
    w = np.where((t > -.45) & (t < .9), .27 * np.sqrt(np.clip((t + .47) / .5, 0, 1)) * np.sqrt(np.clip((.9 - t) / .75, 0, 1)), 0)
    vane = (np.abs(s) < w) & (np.abs(s) > .022)
    # Deux barbes fendues.
    for t0, side in ((-.12, 1), (.28, -1), (.45, 1)):
        vane &= ~((s * side > .03) & (np.abs(t - t0 - s * side * .9) < .018 + .06 * s * side))
    return vane | ((np.abs(s) < .024 * np.clip((1.0 - t), .3, 1)) & (t > -.88) & (t < .8))


def eye(x, y):
    r = np.hypot(x, y)
    up, low = np.hypot(x, y + .58), np.hypot(x, y - .58)
    lid = (up < 1.0) & (low < 1.0)
    rim = lid & ~((up < .89) & (low < .89))
    ball = (r < .27) & ~(r < .11)
    d = x * math.cos(.95) + y * math.sin(.95)
    along = -x * math.sin(.95) + y * math.cos(.95)
    slash = (np.abs(along) < .070 * np.clip(1.15 - np.abs(d), .1, 1)) & (np.abs(d) < .92)
    gap = (np.abs(along) < .125) & (np.abs(d) < .95)
    return ((rim | ball) & ~gap) | slash


def horseshoe(x, y):
    y = y + .05
    out = (np.abs(x / .68) ** 2.3 + np.abs(y / .80) ** 2.3) < 1
    hole = (np.abs(x / .40) ** 2.2 + np.abs((y + .07) / .58) ** 2.2) < 1
    shoe = out & ~hole & ~((np.abs(x) < .24) & (y < 0))
    for s in (-1, 1):
        for a in (.35, .85, 1.35):
            cx, cy = s * .545 * math.sin(a + .45), .05 + .62 * math.cos(a + .45) * 1.0
            shoe &= ~((np.abs(x - cx) < .035) & (np.abs(y - cy) < .050))
        shoe |= (np.abs(x - s * .47) < .15) & (np.abs(y + .66) < .07)
    return shoe


if __name__ == "__main__":
    n = 1024
    y, x = np.mgrid[0:n, 0:n]
    wear = noise(n, .9, 21, 8)
    for name, f in {"plume": feather, "oeil": eye, "fer": horseshoe}.items():
        a = f((x + .5) / n * 2 - 1, 1 - (y + .5) / n * 2).astype(float) * (wear > .22)
        im = Image.fromarray((a * 255).astype(np.uint8)).resize((256, 256), Image.LANCZOS)
        Image.merge("LA", (Image.new("L", im.size, 255), im)).convert("RGBA").save(OUT + f"embleme_{name}.png")
