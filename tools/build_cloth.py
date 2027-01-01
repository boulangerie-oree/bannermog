"""Drap de laine neutre, tiré de la photo de lin (CC0) : la trame seule, sans sa couleur. Usage : python tools/build_cloth.py"""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
T = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "")
a = np.asarray(Image.open(T + "lin_couleur.jpg").convert("L")).astype(float) / 255
low = gaussian_filter(a, 24, mode="wrap")
fine = (a - low) / (a - low).std()
soft = gaussian_filter(fine, .8, mode="wrap")
v = np.clip(.60 + .075 * soft + .25 * (low - low.mean()), .2, .95)
Image.fromarray((np.stack([v * 1.0, v * .985, v * .96], 2) * 255).astype(np.uint8)).save(T + "drap_couleur.jpg", quality=90)
