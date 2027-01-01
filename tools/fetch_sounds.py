"""Sons CC0 d'OpenGameArt (miroir GitHub zuujis-cc0) vers assets/sounds. Usage : python tools/fetch_sounds.py"""
import os, re, subprocess
T = os.path.expanduser("~/tex/")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sounds", "")
REPOS = ["opengameart-sound-effect"] + [f"opengameart-sound-effect-{i}" for i in range(2, 13)]

# nom dans le jeu : fins de chemin recherchées dans les manifestes du miroir.
SOUNDS = {
    "clang": [f"sword-clash-0{i}.wav" for i in (1, 2, 3)],
    "parry": ["sword-clash-04.wav"],
    "shield": [f"impact_-_starninjas/impact.{i}.ogg" for i in (1, 2, 3, 4)],
    "wood": [f"100-CC0-wood-metal-SFX/wood_hit_0{i}.ogg" for i in (1, 2, 3)],
    "thud": ["qubodupImpactMeat01.ogg", "qubodupImpactMeat02.ogg"],
    "whoosh": [f"swishes/swishes/swish-{i}.wav" for i in (1, 3, 5, 7)],
    "step": ["Footsteps/grassy-footstep2.wav", "Footsteps/grassy-footstep3.wav"],
    "cry": [f"enemy_dead/enemy_dead_0{i}.wav" for i in (0, 1, 2)],
    "orc": [f"ORC GRUNT {i}.wav" for i in (1, 2, 3)],
    "horn": ["their-coming-generic-horn-sound/theircoming_0.ogg"],
    "bow": ["battle_sound_effects/Bow.wav"],
    "cheer": ["cheers-0/cheers_1.ogg"],
    "birds": ["ambient-bird-sounds/birds-isaiah658_0.ogg"],
}


def manifest(repo):
    if not os.path.isdir(T + repo):
        subprocess.run(["git", "clone", "-q", "--depth", "1", "--filter=blob:none", "--no-checkout", "https://github.com/zuujis-cc0/" + repo, T + repo], check=True)
    text = subprocess.run(["git", "-C", T + repo, "show", "HEAD:MANIFEST.tsv"], check=True, capture_output=True, text=True).stdout
    return [line.split("\t")[0] for line in text.splitlines()[1:]]


def convert(src, dst, loop, extra=""):
    """Mono, silence de tête retiré, crête ramenée à -1 dB : tous les sons au même niveau."""
    trim = "anull" if loop else "silenceremove=start_periods=1:start_threshold=-45dB"
    probe = subprocess.run(["ffmpeg", "-i", src, "-af", trim + ",aformat=channel_layouts=mono,volumedetect", "-f", "null", "-"], capture_output=True, text=True).stderr
    peak = float(re.search(r"max_volume: (-?[\d.]+) dB", probe).group(1))
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", src, "-af", f"{trim},aformat=channel_layouts=mono,volume={-1.0 - peak}dB{extra}", "-c:a", "libvorbis", "-q:a", "5", dst], check=True)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    lists = {r: manifest(r) for r in REPOS}
    wanted, plan = {}, []
    for name, ends in SOUNDS.items():
        for i, end in enumerate(ends):
            hit = next(((r, p) for r, ps in lists.items() for p in ps if p.endswith(end)), None)
            if hit is None:
                raise SystemExit(f"introuvable : {end}")
            wanted.setdefault(hit[0], []).append(hit[1])
            plan.append((f"{name}_{i + 1}", *hit))
    for repo, paths in wanted.items():
        spec = ["/" + p.replace("[", "\\[") for p in paths]
        subprocess.run(["git", "-C", T + repo, "sparse-checkout", "set", "--no-cone", *spec], check=True)
        subprocess.run(["git", "-C", T + repo, "checkout", "-q"], check=True)
    for name, repo, path in plan:
        convert(T + repo + "/" + path, OUT + name + ".ogg", name.startswith("birds"), ",atrim=0:3.2,afade=t=out:st=2.2:d=1.0" if name.startswith("horn") else "")
        print(name, "<-", path.split("/")[0])
