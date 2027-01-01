# Règles de travail autonome
Paul (2027-01-01) : développement entièrement autonome, tous les jours, environ 90 % de son utilisation ; il teste de temps en temps.
Passages planifiés : 1 h 17, 6 h 17, 15 h 17 et 20 h 17 (heure de Paris).

## Cap (accepté par Paul le 2027-01-01)
Un petit jeu complet et amusant à 2-3 : Valbrume, batailles à 20 contre 20, étendard. Autres régions et dragons seulement si ce noyau plaît.
Retour de Paul sur la v0.4 : « très rudimentaire », « pas du tout comme Bannerlord, on dirait juste Minecraft ».
Donc : apparence et animations d'abord. Bannerlord sert de référence de ressenti ; jamais de code, ressources, designs ou interface repris.

## À chaque passage
1. `git pull`, lire TODO.md, lire les retours de Paul (ils passent avant tout).
2. Prendre la première tâche non cochée. Petites étapes. `git commit` puis `git push` après chacune : le quota peut couper à tout moment.
3. Tests : `tests/run.sh` (parallèle, environ 15 s). Images : voir « Captures ».
4. Toujours une version jouable sur `main`. Une refonte longue se fait sur une branche.
5. Deux échecs sur le même bug : le noter dans TODO.md, passer à la suite.
6. Écrire à Paul seulement pour une version qui vaut un essai (une fois par jour au plus), un blocage, une vraie question.
7. Plus besoin d'attendre sa validation entre les étapes, mais pas de nouvel ajout tant que l'étape en cours n'est pas bonne.

## Outils (à réinstaller si la machine est neuve)
- Godot 4.8 : zip Linux et modèles d'export depuis github.com/godotengine/godot/releases, dans `~/godot/godot` et `~/.local/share/godot/export_templates/4.8.stable/`.
- Blender sans interface : `pip install bpy` dans un environnement Python 3.13 (construction des personnages, `tools/`).
- Export : `godot --headless --export-release Windows build/BannerMog.exe`, zip livré dans `/mnt/project-files/bannermog/`.

## Captures
`xvfb-run -a -s "-screen 0 1600x900x24" godot --fixed-fps 60 --resolution 1600x900 --windowed -- --battle-shots` (ou `--shots` pour le duel).
Images dans `~/.local/share/godot/app_userdata/BannerMog/`. Toujours limiter avec `timeout`.
