"""Prépare les textures et modèles CC0 (miroir GitHub zuujis-cc0 de Poly Haven et ambientCG) dans assets/.
Les dépôts sont clonés partiellement dans ~/tex. Usage : python tools/fetch_assets.py"""
import glob, os, shutil, subprocess
import numpy as np
from PIL import Image
T = os.path.expanduser("~/tex/")
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures", "")
os.makedirs(OUT, exist_ok=True)


def need(repo, *paths):
    if not os.path.isdir(T + repo):
        subprocess.run(["git", "clone", "-q", "--depth", "1", "--filter=blob:none", "--no-checkout", "https://github.com/zuujis-cc0/" + repo, T + repo], check=True)
        subprocess.run(["git", "-C", T + repo, "sparse-checkout", "set", "--no-cone", *paths], check=True)
    else:
        sparse = os.path.exists(T + repo + "/.git/info/sparse-checkout")
        subprocess.run(["git", "-C", T + repo, "sparse-checkout", *(["add"] if sparse else ["set", "--no-cone"]), *paths], check=True)
    subprocess.run(["git", "-C", T + repo, "checkout", "-q"], check=True)


def crop_loop(path, top=.09, blend=.12):
    a = np.array(Image.open(path).convert("RGB")).astype(float)
    a = a[int(len(a) * top):]
    k = int(len(a) * blend)
    w = np.linspace(0, 1, k)[:, None, None]
    a[:k] = a[:k] * w + a[-k:] * (1 - w)
    Image.fromarray(a[:-k].astype(np.uint8)).resize((1024, 1024), Image.LANCZOS).save(path, quality=90)


AMBIENT = {"acier": ("ambientcg-materials-metal-2", "Metal055A"), "fer": ("ambientcg-materials-metal-2", "Metal046B"),
           "laiton": ("ambientcg-materials-metal-2", "Metal048C"), "cuir": ("ambientcg-materials-leather", "Leather001")}
HAVEN = {"lin": ("polyhaven-textures-textiles-and-leather-2", "rough_linen", 1), "toile": ("polyhaven-textures-textiles-and-leather-2", "hessian_230", 1),
         "bois": ("polyhaven-textures-wood", "brown_planks_03", 1), "herbe": ("polyhaven-textures-ground-and-terrain-3", "leafy_grass", 2), "chemin": ("polyhaven-textures-ground-and-terrain-4", "muddy_tracks", 2),
         "pre": ("polyhaven-textures-ground-and-terrain-5", "sparse_grass", 2), "terre": ("polyhaven-textures-ground-and-terrain-5", "stony_dirt_path", 2),
         "ecorce": ("polyhaven-textures-wood", "bark_brown_02", 1), "chaume": ("polyhaven-textures-organic", "thatch_roof_angled", 1),
         "rempart": ("polyhaven-textures-stone", "castle_wall_varriation", 2), "roche": ("polyhaven-textures-stone", "cliff_side", 1),
         "granit": ("polyhaven-textures-stone-3", "rock_boulder_dry", 1),
         "dalles": ("polyhaven-textures-stone", "cobblestone_floor_08", 2),
         "torchis": ("polyhaven-textures-concrete-3", "plastered_wall", 2), "moellon": ("polyhaven-textures-stone-4", "stone_wall", 2),
         "roseau": ("polyhaven-textures-organic", "reed_roof_04", 2), "boue": ("polyhaven-textures-ground-and-terrain", "brown_mud", 2),
         "chene": ("polyhaven-textures-wood-2", "oak_veneer_01", 1), "planche": ("polyhaven-textures-wood-3", "weathered_planks", 1)}

if __name__ == "__main__":
    for name, (repo, a) in AMBIENT.items():
        need(repo, f"/{a}/1K-JPG/*.jpg")
        b = f"{T}{repo}/{a}/1K-JPG/{a}_1K-JPG_"
        shutil.copy(b + "Color.jpg", OUT + name + "_couleur.jpg")
        shutil.copy(b + "NormalGL.jpg", OUT + name + "_relief.jpg")
        g = lambda k, d: np.array(Image.open(b + k + ".jpg").convert("L")) if os.path.exists(b + k + ".jpg") else np.full((1024, 1024), d, np.uint8)
        Image.fromarray(np.stack([g("AmbientOcclusion", 255), g("Roughness", 128), g("Metalness", 0)], 2)).save(OUT + name + "_orm.jpg", quality=90)
    for name, (repo, a, k) in HAVEN.items():
        need(repo, f"/{a}/{k}k/*")
        for src, dst in [("diff", "couleur"), ("nor_gl", "relief"), ("arm", "orm")]:
            shutil.copy(f"{T}{repo}/{a}/{k}k/{a}_{src}_{k}k.jpg", OUT + f"{name}_{dst}.jpg")
    # La photo du chaume a une bande de mousse en haut : on la coupe, puis on raccorde haut et bas.
    for dst in ["couleur", "relief", "orm"]:
        crop_loop(OUT + f"roseau_{dst}.jpg")
    # Ciels : voir CREDITS.md. matin = kloofendal_misty_morning_puresky, couvert = overcast_soil_puresky (2k), copiés tels quels dans assets/sky.
