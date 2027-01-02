# Règles de travail autonome
Paul (2027-01-01) : développement entièrement autonome, tous les jours, environ 90 % de son utilisation ; il teste de temps en temps.
Reprise planifiée toutes les heures (à :17), pour qu'un arrêt ne dure jamais des heures. Ne pas attendre ce passage : après chaque version livrée ou chaque réponse à Paul, enchaîner sur la tâche suivante dans le même tour.
Garder à Paul ses 10 % d'utilisation pour Orée ; si une limite est atteinte, le passage suivant reprend.

Paul (2027-01-01) : « travaille sur ce projet sans arrêt, sauf pour raison de token ». Avant de finir un tour, programmer avec send_later un rappel à 2 minutes (un seul en attente) pour reprendre la première tâche ouverte de TODO.md. Livrer une version n'est pas une fin de tour. TODO.md doit toujours avoir plusieurs heures de tâches. Arrêter les rappels seulement si Paul le demande.

## Cap (accepté par Paul le 2027-01-01)
Un petit jeu complet et amusant à 2-3 : Valbrume, batailles à 20 contre 20, étendard. Autres régions et dragons seulement si ce noyau plaît.
Retour de Paul sur la v0.4 : « très rudimentaire », « pas du tout comme Bannerlord, on dirait juste Minecraft ».
Donc : apparence et animations d'abord. Bannerlord sert de référence de ressenti ; jamais de code, ressources, designs ou interface repris.

## À chaque passage
1. `git pull`, lire TODO.md, lire les retours de Paul (ils passent avant tout).
2. Prendre la première tâche non cochée. Petites étapes. `git commit` puis `git push` après chacune : le quota peut couper à tout moment.
3. Tests : `tests/run.sh` (parallèle, environ 15 s). Réseau : `tests/net.sh 24 3 60 0.05` (3 joueurs, 60 ms, 5 % de pertes) et `tests/net_life.sh` (salon), `tests/net_map.sh` (campagne), 25 s chacun, pas en même temps (même port). Images : voir « Captures ».
4. Toujours une version jouable sur `main`. Une refonte longue se fait sur une branche.
5. Deux échecs sur le même bug : le noter dans TODO.md, passer à la suite.
6. Écrire à Paul seulement pour une version qui vaut un essai (une fois par jour au plus), un blocage, une vraie question.
7. Plus besoin d'attendre sa validation entre les étapes, mais pas de nouvel ajout tant que l'étape en cours n'est pas bonne.

## Outils (à réinstaller si la machine est neuve)
- Godot 4.8 : zip Linux et modèles d'export depuis github.com/godotengine/godot/releases, dans `~/godot/godot` et `~/.local/share/godot/export_templates/4.8.stable/`.
- Blender sans interface : `pip install bpy` dans un environnement Python 3.13 (construction des personnages, `tools/`).
- Export : `godot --headless --export-release Windows build/BannerMog.exe`, zip livré dans `/mnt/project-files/bannermog/`.

## Modèles de Claude (accord de Paul, 2027-01-01)
Opus pour le nouveau rendu et le réseau ; Sonnet pour tout le reste.

## Personnages et décors
- `tools/build_characters.py [nom…]` fabrique les personnages et les armes (`assets/characters`, `assets/weapons`). `tools/charkit.py` : squelette, corps, tissus, export.
  Il lui faut MakeHuman (`~/makehumancommunity/makehuman`) et la Universal Animation Library (`~/j-ponzo/gltf-universal-animation-library`), clonés depuis GitHub.
- `tools/build_camp.py` : campement orc. `tools/make_emblems.py` : étendards des chefs de bande. Captures : `CHEF=0..6` (bataille contre cette bande), `LIEU=x,y` (carte), `TOUR=205` (modèles de face).
- `tools/fetch_assets.py` : photos CC0 (miroir GitHub zuujis-cc0, les sites d'origine sont bloqués ici). `tools/make_textures.py` : mailles, peau, feuillages, emblèmes, lune.
- `scripts/view/mats.gd` : matières par nom. `nature.gd` : arbres, herbe, roches. Après tout changement d'image ou de modèle : `godot --headless --import`.

## Captures (Vulkan logiciel, lent : 15 à 60 s par image)
- `tests/shot.sh tests/view_char.gd chevalier /tmp/a.png Idle 0.3` : studio. Aussi `view_poses.gd` (toutes les poses de combat) et `view_field.gd` (décors).
- `tests/game_shot.sh valbrume,fer_serment,14,/tmp/b.png` : vraie partie au bout de 14 s. `duel,knight,8,/tmp/d.png` pour le duel, `menu,0,0,/tmp/m.png` pour l'accueil.
  Avec l'effectif et un angle en plus (`…,20,2.6`) : caméra dans la mêlée, sans interface.
- Lancer deux ou trois captures en parallèle au plus.
