"""Sons CC0 d'OpenGameArt (miroir GitHub zuujis-cc0) vers assets/sounds. Usage : python tools/fetch_sounds.py"""
import os, re, subprocess, sys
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
    "rain": ["amb-rain-loop-2/amb_rain2.ogg"],
    "stream": ["sfx_loops/water_flowing.ogg"],
    "gusts": ["windy_ambiance_0.ogg"],
    "fire": ["fireplace-sound-loop/fire.wav"],
    "anvil": ["hammer-on-anvil/forger_0.ogg"],
    "sheep": ["sheep-baa/sheep_baa.flac", "baby-animals_0/Baa.ogg", "baby-animals_0/Bleat.ogg"],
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


LOOPS = {"birds": 0, "rain": 20, "stream": 14, "gusts": 30, "fire": 14}     # durée gardée en secondes (0 : entière)


def seamless(path, length):
    """Boucle sans raccord : la fin se fond dans le début (2 s)."""
    import numpy as np
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", "44100", "-"], capture_output=True, check=True).stdout
    a = np.frombuffer(raw, np.float32)[:int((length + 2) * 44100)].copy()
    if len(a) < length * 22050:
        # Échantillon trop court : grains tirés au hasard, à des hauteurs un peu différentes, fondus les uns dans les autres.
        rng, g = np.random.default_rng(1), int(.5 * 44100)
        out = np.zeros(int((length + 2) * 44100) + 2 * g)
        for at in range(0, int((length + 2) * 44100), g // 4):
            x = rng.uniform(0, len(a) - g * 1.3 - 1) + np.arange(g) * rng.uniform(.8, 1.25)
            out[at:at + g] += np.interp(x, np.arange(len(a)), a) * np.hanning(g) * rng.uniform(.5, 1)
        a = out[g:int((length + 2) * 44100)].astype(np.float32)
    k = min(88200, len(a) // 4)
    w = np.sqrt(np.linspace(0, 1, k))
    a[:k] = a[:k] * w + a[-k:] * w[::-1]
    a = a[:-k]
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ac", "1", "-ar", "44100", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", path], input=(a / max(1, abs(a).max() * 1.1)).astype(np.float32).tobytes(), check=True)


def hen():
    """Gloussements de poule, synthétisés : trois voix, hauteur qui retombe, souffle au début."""
    import numpy as np
    rng = np.random.default_rng(4)
    for v, notes in enumerate([[(0, .10), (.22, .09), (.40, .11)], [(0, .09), (.17, .08), (.33, .09), (.50, .26)], [(0, .12)]]):
        a = np.zeros(44100)
        for k, (at, l) in enumerate(notes):
            t = np.arange(int(l * 44100)) / 44100
            f = (520 + 60 * k) * (1 + .45 * np.exp(-t * 45) - .25 * t / l) * (1.35 if l > .2 else 1)
            ph = 2 * np.pi * np.cumsum(f) / 44100
            tone = sum(np.sin(ph * h + .3 * np.sin(2 * np.pi * 38 * t)) / h ** .9 * g for h, g in [(1, .5), (2, 1), (3, .8), (4, .45), (5, .3), (7, .15)])
            tone = tone * np.sin(np.pi * np.clip(t / l, 0, 1)) ** .6 * np.exp(-t / l * 1.2) + rng.normal(size=len(t)) * .25 * np.exp(-t * 160)
            i = int(at * 44100); a[i:i + len(t)] += tone
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ac", "1", "-ar", "44100", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", OUT + f"hen_{v + 1}.ogg"], input=(a / abs(a).max() * .85).astype(np.float32).tobytes(), check=True)


def dog():
    """Aboiements d'un chien de ferme, synthétisés : voix rauque qui monte puis tombe, gueule qui s'ouvre et se ferme."""
    import numpy as np
    from scipy.signal import lfilter
    rng = np.random.default_rng(7)
    for v, notes in enumerate([[(0, .17)], [(0, .15), (.29, .18)], [(0, .14), (.24, .14), (.52, .19)]]):
        a = np.zeros(int(.95 * 44100))
        for at, l in notes:
            n = int(l * 44100)
            x = np.arange(n) / n
            f = (290 + 190 * np.sin(np.pi * x ** .6)) * (1 + .03 * lfilter([.02], [1, -.98], rng.normal(size=n)) * 5) * rng.uniform(.95, 1.05)
            ph = np.cumsum(f) / 44100
            src = 2 * (ph % 1) - 1 + .55 * (2 * ((ph * .5) % 1) - 1) + rng.normal(size=n) * (.35 + .5 * np.exp(-x * 14))
            out = np.zeros(n)
            open_ = np.sin(np.pi * np.clip(x * 1.15, 0, 1))
            for c0, c1, bw, g in ((480, 820, 160, 1.0), (1150, 1650, 260, .75), (2500, 2900, 420, .35)):
                # Deux résonances fixes que l'on fond de l'une à l'autre : la gueule s'ouvre.
                for c, mix in ((c0, 1 - open_), (c1, open_)):
                    r = np.exp(-np.pi * bw / 44100)
                    y = lfilter([1 - r], [1, -2 * r * np.cos(2 * np.pi * c / 44100), r * r], src)
                    out += g * mix * y / (abs(y).max() + 1e-9)
            out *= np.clip(x * 22, 0, 1) * np.clip((1 - x) * 5, 0, 1) ** 1.3
            i = int(at * 44100)
            a[i:i + n] += out * rng.uniform(.85, 1)
        room = np.concatenate([np.zeros(1900), a])[:len(a)] * .12
        a = a + room
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ac", "1", "-ar", "44100", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", OUT + f"dog_{v + 1}.ogg"], input=(a / abs(a).max() * .85).astype(np.float32).tobytes(), check=True)


def horse():
    """Cinq battues isolées d'un vrai trot, adoucies pour l'herbe, et un hennissement (OpenGameArt, CC0)."""
    import numpy as np
    from scipy.signal import butter, sosfilt
    def read(repo, path):
        data = subprocess.run(["git", "-C", T + repo, "show", "HEAD:" + path], check=True, capture_output=True).stdout
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", "-", "-f", "f32le", "-ac", "1", "-ar", "44100", "-"], input=data, capture_output=True, check=True).stdout
        return np.frombuffer(raw, np.float32).astype(float)
    def write(name, a, peak):
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ac", "1", "-ar", "44100", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", OUT + name], input=(a / abs(a).max() * peak).astype(np.float32).tobytes(), check=True)
    a = read("opengameart-sound-effect-10", "horse-trotting/Trot.ogg")
    for v, at in enumerate((.065, .485, 1.10, 1.335, 1.675)):
        n = int(.15 * 44100)
        x = a[int(at * 44100):][:n].copy()
        t = np.arange(n) / 44100
        x = sosfilt(butter(2, 2600, fs=44100, output="sos"), x) / abs(x).max()
        x += .55 * np.sin(2 * np.pi * (74 - 130 * t) * t) * np.exp(-t * 34)      # le poids dans la terre
        write(f"hoof_{v + 1}.ogg", x * np.clip(t * 900, 0, 1) * np.clip((.15 - t) * 18, 0, 1), .85)
    write("neigh_1.ogg", read("opengameart-sound-effect-8", "baby-animals-sounds-pack/baby-animals_0/Whinny.ogg"), .85)


if __name__ == "__main__":
    if sys.argv[1:] == ["horse"]:
        horse()
        sys.exit()
    horse()
    if sys.argv[1:] == ["dog"]:
        dog()
        sys.exit()
    dog()
    if sys.argv[1:]:
        SOUNDS = {k: v for k, v in SOUNDS.items() if k in sys.argv[1:]}
    hen()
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
        convert(T + repo + "/" + path, OUT + name + ".ogg", name.split("_")[0] in LOOPS, ",atrim=0:3.2,afade=t=out:st=2.2:d=1.0" if name.startswith("horn") else "")
        if LOOPS.get(name.split("_")[0]):
            seamless(OUT + name + ".ogg", LOOPS[name.split("_")[0]])
        print(name, "<-", path.split("/")[0])
