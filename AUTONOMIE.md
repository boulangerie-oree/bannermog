# Règles de travail autonome
Paul (2027-01-01) : développement entièrement autonome, tous les jours, environ 90 % de son utilisation ; il teste de temps en temps.
Reprise planifiée toutes les heures (à :17), pour qu'un arrêt ne dure jamais des heures. Ne pas attendre ce passage : après chaque version livrée ou chaque réponse à Paul, enchaîner sur la tâche suivante dans le même tour.
Garder à Paul ses 10 % d'utilisation pour Orée ; si une limite est atteinte, le passage suivant reprend.

Paul (2027-01-01) : « je veux que tu travailles sur ce projet sans arrêt, sauf pour raison de token ». Avant de finir un tour, programmer avec send_later un rappel à 2 minutes (un seul en attente) pour reprendre la première tâche ouverte de TODO.md. Livrer une version n'est pas une fin de tour. TODO.md doit toujours avoir plusieurs heures de tâches. Arrêter les rappels seulement si Paul le demande.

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
- Réglages d'import : les sols de village doivent rester sans compression (`compress/mode=0`) et les arbres `_loin` sans niveaux de détail ; leurs fichiers `.import` sont donc dans git, les autres se recréent seuls. Signe d'un oubli : « Can't get_pixel() on compressed image » et ornières en escalier.
- Export : `godot --headless --export-release Windows build/BannerMog.exe`, zip livré dans `/mnt/project-files/bannermog/`.

## Modèles de Claude (accord de Paul, 2027-01-01)
Opus pour le nouveau rendu et le réseau ; Sonnet pour tout le reste.

## Personnages et décors
- `tools/build_characters.py [nom…]` fabrique les personnages et les armes (`assets/characters`, `assets/weapons`). `tools/charkit.py` : squelette, corps, tissus, export.
  Il lui faut MakeHuman (`~/makehumancommunity/makehuman`) et la Universal Animation Library (`~/j-ponzo/gltf-universal-animation-library`), clonés depuis GitHub (`git clone --depth 1`, après `add_repo` sur makehumancommunity/makehuman et j-ponzo/gltf-universal-animation-library).
- `tools/build_peoples.py` (humains, orcs), `tools/build_veilles.py` et `tools/build_undead_folk.py` (bâtiments, gens et armes des morts-vivants), `tools/build_frises.py`, `tools/build_jarres.py` et `tools/build_bull_folk.py` (peintures, bâtiments, gens et armes des hommes-taureaux), `tools/build_elves.py` (bâtiments elfes), `tools/build_elf_folk.py` (gens, armes et bois de monture elfes ; sans argument : tout, environ 1 min à 6 en parallèle). `tools/build_dwarves.py` et `tools/build_dwarf_folk.py` : la même chose pour les nains (le corps trapu est une « cible » calculée, voir `squat`). `tools/build_gnomes.py` et `tools/build_gnome_folk.py` : les gnomes. `RACE=elfe|nain|gnome|orc` fait partir les captures (menu, village, carte, route, triomphe) et `tests/sim_campaign.gd` de ce peuple. `PEUPLE=elfe|nain|gnome|orc|humain` force les décors d'un champ de bataille.
- `tools/build_camp.py` : campement orc. `tools/make_emblems.py` : étendards des chefs de bande. Captures : `CHEF=0..6` (bataille contre cette bande), `LIEU=x,y` (carte), `TOUR=205` (modèles de face).
- `tools/fetch_assets.py` : photos CC0 (miroir GitHub zuujis-cc0, les sites d'origine sont bloqués ici). `tools/make_textures.py` : mailles, peau, feuillages, emblèmes, lune.
- `tools/build_goulu.py` et `tools/build_troll_folk.py` : Pont-Goulu et les trolls. `tools/heroique.py` : pièces d'armure communes du style héroïque.
- `scripts/view/mats.gd` : matières par nom. `nature.gd` : arbres, herbe, roches. Après tout changement d'image ou de modèle : `godot --headless --import`.

## Captures (Vulkan logiciel, lent : 15 à 60 s par image)
- `tests/shot.sh tests/view_char.gd chevalier /tmp/a.png Idle 0.3` : studio. Aussi `view_poses.gd` (toutes les poses de combat) et `view_field.gd` (décors).
- `tests/game_shot.sh valbrume,fer_serment,14,/tmp/b.png` : vraie partie au bout de 14 s. `duel,knight,8,/tmp/d.png` pour le duel, `menu,0,0,/tmp/m.png` pour l'accueil.
  Avec l'effectif et un angle en plus (`…,20,2.6`) : caméra dans la mêlée, sans interface.
- Lancer deux ou trois captures en parallèle au plus.

## Passation (2027-01-02, après la v0.48)
Changement de fil environ une fois par jour, entre deux versions, avec l'accord de Paul. Ce fichier, TODO.md, GDD.md, DECISIONS.md et la note /developpement.md suffisent pour reprendre.

### Demandes de Paul qui tiennent toujours
- « je trouve le jeu pas beau » : la beauté passe avant les ajouts. Méthode : image cible, une scène à la fois, défauts corrigés un par un, avant / après. Il a validé le village : « On progresse continue ». Rester sur Godot, garder le réalisme.
- « je veux que tu génères tout toi meme » et « pas question de payer un autre abonnement » : modèles faits par nos programmes, jamais Meshy ni achat. Libre de droits (CC0) seulement pour photos de matières, ciels, sons, musiques.
- « Calque toi sur bannerlord pour ce genre de mécaniques » : les mécaniques seulement. Une seule troupe commune, chacun son personnage, « Chacun peut diriger ».
- Peuples et décors : GDD.md, « Peuples et camps ». Deux camps confirmés : les rouges « Gauche », les bleus « Droite ».

### Ce que Paul a dit sur les actions et les fichiers
- « Avant toute action irréversible ou visible par d'autres (envoyer un message, supprimer, modifier un fichier existant, payer, publier), résume ce que tu vas faire et demande-moi confirmation. »
- Il a accepté la suppression des zips v0.1 à v0.43 seulement. Pour une version plus récente, lui demander. Le coordinateur veut être prévenu au-delà de 8 Go dans /mnt/project-files (1,6 Go le 2 janvier).
- Le PC DESKTOP-FNJVU6F contient les dossiers de la caisse Kezia : ne pas y mettre le jeu.

### Annonces
v0.45 est la dernière annoncée. v0.46, v0.47 et v0.48 sont livrées sans annonce : les annoncer ensemble le 3 janvier (Paris), une annonce par jour au plus.

### Jamais vérifié
Démarrage sous Windows depuis la v0.7, images par seconde sur une vraie carte graphique (F3, demandé à Paul), partie entre deux maisons, sons à l'oreille, bataille de nuit du menu à deux, `DEFI=1` en réseau depuis la v0.45.

### Outils de ce fil (chemins de la machine : /home/claude, et non ~)
- Dépôt `/home/claude/bannermog`, Python de Blender `~/bl/bin/python`, sources CC0 `~/tex/`.
- `tools/dev/h.py` : `exec(open('tools/dev/h.py').read())` puis `sub(fichier, (ancien, nouveau), …)`, échoue si le texte n'est pas trouvé une seule fois. `tools/dev/stack.py sortie.jpg a.png b.png` empile des images. `tools/dev/b2.sh noms…` refait des personnages. `tools/dev/night.sh "Village1" "Village2"` : deux villages de nuit.
- Préfixer les captures de `XDG_DATA_HOME=$(mktemp -d)`, deux à la fois au plus. Une capture qui reste muette cache souvent une erreur de syntaxe : `godot --headless --check-only -s fichier.gd`.
- Variables de `tests/game_shot.sh` : `SITE=<champs|foret|landes|gue|fort|camp>,<jour|matin|soir|pluie|nuit>`, `TENU=1` (fort à nous), `ECHELLE=<m>`, `VILLAGE=<nom|Campement|Fort>`, `HEURE=0..1` (0.9 : nuit), `JOUR=`, `OEIL=x,y,z,x,y,z`, `ATTENTE=<images>` (laisse vivre les particules), `DETAIL=1` (triangles par catégorie, lent), `CHEF=0..6`, `AMIS=1`, `DEFI=1`, `LANCE=1`, `SUIVRE=frappe|abattu|galop`, `TETE=`, `ZOOM=`, `LIBRE=1`, `CAMP=1`, `CONSEILS=1`, `LIMITE=<s>`, `RES=`.
- Scènes : `village,<à qui l'on parle ou -1>,<s>,image`, `carte,<0|1>,1,image`, `menu,<onglet>,<0|1>,image`, `route,<rencontre 0-25>,<s>,image`, `triomphe,<jugement ou -1>,<s>,image`, `valbrume,<bandits|fer_serment|joute>,<s>,image,<effectif>[,<angle>]`.
- Sons : `godot --headless -- --sound-test=60,/tmp/a.wav,5` joue une bataille et enregistre ce qui sort ; `~/bl/bin/python tests/sound_report.py /tmp/a.wav` compte les claquements (moins de 20 par minute) et les écrasements.
- Autres tests : `TENU=1 SITE=fort,jour LIMIT=80 tests/net.sh 32 2 60 0.02` ; `NUIT=1 tests/net_map.sh` (18 ok, 16 sans NUIT ; jamais en parallèle d'autre chose, sinon de faux échecs) ; `SUITE=1 godot --headless -s tests/sim_campaign.gd -- <graine>` (campagne jouée par l'automate) ; `tests/sim_siege.gd [-- tenu]` ; `tests/test_villages.gd`.
- Livraison : version dans project.godot et build/LISEZMOI.txt (hors git, copie dans docs/LISEZMOI.txt), export, `zip -1q`, copie dans /mnt/project-files/bannermog/BannerMog-vX.zip, attendre 10 s, `cmp`.

- Livraison : `tools/dev/livrer.sh 0.56` importe, exporte et fait le zip. Le dépôt de fichiers du projet refuse plus de 500 Mo par fichier (524 288 000 octets) : la v0.55 en fait 510 millions. Avant d'ajouter un peuple, alléger (textures des sols de village en 2048, poils en `sides=3` et `angle=180`).
