# Choix techniques
- Godot 4.8 stable, GDScript typé, rendu « Forward+ » depuis la v0.6 (Vulkan) : occlusion ambiante, ombres douces, feuillages. Testable côté Claude avec un Vulkan logiciel.
- Règles (`scripts/sim`) séparées des commandes (`scripts/input`) et de l'affichage (`scripts/view`) dès l'étape 1, pour le réseau de l'étape 3.
- Pas de moteur physique pour les coups : distance + angle au milieu du geste. Fiable, testable, rejouable sur serveur.
- Depuis la v0.6, rendu réaliste : corps MakeHuman, marche et course Quaternius, textures Poly Haven et ambientCG, tous en CC0 (voir CREDITS.md). Armures, armes, emblèmes, arbres et herbe fabriqués par nos programmes. Sons synthétisés.
- Personnages : jambes et chutes jouées par des animations capturées ; buste et bras calculés d'après l'état des règles (`FighterView._pose`). Un coup affiché est donc toujours exactement le coup des règles.
- Soldats lointains : pose recalculée moins souvent, sans ombre, maillage allégé par Godot.
- Qualité graphique automatique : part de « Haute », descend d'un cran sous 50 images par seconde (`quality.gd`).
- Verrouillage de cible par défaut (la souris ne sert qu'à la direction) ; Tab pour la caméra libre.
- Clavier lu par touches physiques : ZQSD en AZERTY sans réglage.
- Ralenti et recul réglables dans `data/balance.json` (`big_hit`, `knockback`).
- Code et compilation côté Claude ; Paul reçoit un .exe, rien à installer.

## Réseau (v0.9)
- Un joueur héberge : sa machine calcule tout, les invités envoient leurs intentions (`Command`) 60 fois par seconde et reçoivent l'état 20 fois par seconde. Personne ne peut tricher ni se désynchroniser.
- Tout le monde construit la même bataille (mêmes réglages, même graine), puis l'invité n'affiche que ce que dit l'hôte, avec 0,1 s de retard. Son propre personnage bouge tout de suite, puis est recalé en douceur.
- Liaison directe ENet, port UDP 24565, sans serveur ni service payant. Le code de 7 caractères est l'adresse de l'hôte. Le jeu demande à la box d'ouvrir le port (UPnP) ; sinon port à ouvrir à la main ou réseau privé (Tailscale).
- Les amis sont des capitaines de la même armée : chacun peut crier un ordre, « suivez-moi » fait suivre celui qui l'a crié, et un ami peut reprendre l'étendard planté.
- Pas de pause, de ralenti ni d'arrêt sur image à plusieurs.
- Moral : la mort du chef (-15) et la chute de l'étendard (-20) ne font plus fuir toute l'armée d'un coup. Avant (-22 et -30), mourir en portant l'étendard perdait la bataille à l'instant.

## Campagne (v0.11)
- Paul : « contrairement à Bannerlord, je préférerais qu'on joue tous la même troupe qui se déplace sur une map avec chacun notre personnage de cette troupe ». Puis, sur la direction : « Chacun peut diriger ».
- Une seule bourse, une seule troupe. Le temps ne passe que quand la troupe marche. Les personnages des joueurs ne meurent pas définitivement.
- La carte est tenue par l'hôte ; les invités envoient leurs clics.
- Village à pied : chaque joueur visite de son côté (les amis ne s'y voient pas encore) ; la visite se ferme si la troupe repart.
- Paul : « Calque toi sur bannerlord pour ce genre de mécaniques ». On imite les mécaniques (progression par usage, points d'attribut, grades de troupe, vivres et solde, commandement qui fixe la taille), jamais les noms, textes ni l'interface.

## Siège et budget d'image (v0.47)
- Le fort se prend et se tient avec les mêmes règles : mêmes échelles, mêmes pierres, seules les valeurs changent (data/units.json, « fort »).
- Les murs du fort cachent ce qui est derrière (volumes OccluderInstance3D dans battlefield.gd). Le moteur n'écarte les objets qu'après une dizaine d'images dessinées : en tenir compte en mesurant.
- Herbe : brins fins jusqu'à 13 m, touffes plus simples ensuite ; même semis pour les deux.
- tests/net.sh : la perte est une fraction (0.02 pour 2 %).

## v0.48
- Dernier acte des compagnons : après la prise du fort, chacun choisit avec nous de rester (aide plus forte) ou de s'installer (récompense immédiate, il quitte la troupe). Règles : « act », « vow », « settle », « esteem », « dues » dans data/campaign.json.
- Rencontres de nuit : « night », « with » (objets de la scène) et « staff » sont dans les données, plus dans roadside.gd.
- La cour du fort est un plan de village (« cour ») posé dans le décor du siège : `heart` donne le centre du lieu dans ce décor.

## v0.49
- architecture des peuples dessinée directement dans les programmes de `tools/` (fantasykit, build_peoples), sans image cible générée. Les bâtiments existants (chaumières, murs du fort) restent, leurs toits et leurs marques changent.
- une nouvelle campagne commence toujours avec Valbrume (les orcs sont ennemis des villages). Les parties sauvegardées avec une troupe orc s'ouvrent encore ; les orcs restent jouables en bataille et en duel. Une campagne côté Gauche viendra avec ses propres lieux.
- le rempart du fort est découpé en `rempart_0…` : le nettoyage de `build_village.py` ne vise que ces numéros (il effaçait `rempart_os`).

## v0.51
- Les peuples alliés sont comptés ensemble dans `Campaign.kin` (peuple, groupe, combien) ; `Campaign.FOLKS` dit quelle armée et quels mots. Ajouter un peuple : une entrée là, un lieu dans campaign.json, une armée dans units.json. Les parties de la v0.50 (clé « elves ») s'ouvrent encore.
- Nains tassés par une déformation du corps avant la pose du squelette : mêmes animations que les hommes.
- Métal fondu : un seul shader (`Nature.molten`), la couleur des sommets donne la chaleur.
- Monture naine : le même cheval, réduit (`HorseView.PONY`), pour garder les allures.

## v0.50
- Les elfes servent dans la troupe commune : `elves` (par groupe) dans la partie sauvegardée, `elves` dans la mise en place d'une bataille (les premiers de chaque groupe prennent les fiches de l'armée « ramelune »). Même prix et mêmes grades que les humains.
- Humains renforcés (homme d'armes : vie 65, dégâts 14,5, armure 0,17) : ils perdaient sept batailles sur huit contre la Cohorte.
- Vêtements presque cachés sous des plates taillés sans subdivision (`coarse`), plates du torse sans revers : un combattant elfe tient en 64 000 triangles.

## v0.52
- Ce qui tourne au vent (moulinets, girouettes) passe par `Vane.hang` (scripts/view/vane.gd), appelé à côté de `Shard.hang` partout où l'on pose un bâtiment.
- Rayures des coquilles cuites dans des textures (`coquille_0..5.png`) : peintes aux sommets, elles étaient floues.
- Gnomes : même déformation du corps que les nains (`squat`), réglée par le dictionnaire `SHAPE` de build_dwarf_folk.py.
- Toute nouvelle image `village_sol_*` doit être importée sans compression (compress/mode=0), sinon l'herbe et les ornières disparaissent ; `tests/run.sh` l'attrape.
- Fusion sur main : Paul a accepté le 2027-01-02 que Claude valide lui-même chaque version livrée.

## v0.55
- Hommes-taureaux : on les reconnaît d'abord à la tête (leçon des bougies) ; la fantaisie est dans la vaisselle. Têtes sculptées par surfaces implicites (`carved`), poils en mèches fines, peinture des jarres réutilisée sur les armures.
- Les frises portées sont plus sombres que celles des murs : près du corps, le blanc brûlait au soleil.
- Forts et lents, réglés sur 20 batailles contre chaque armée de Droite : humains 11, elfes 14, gnomes 11, nains 6. Puis elfes renforcés (vie 61, armure 15 %) : gnomes 11 sur 20, humains 8, hommes-taureaux 10, orcs 14.
- « Épée longue » donne un maillet à un homme-taureau : mêmes coups, autre objet.

## v0.54.1
- Un peuple doit se reconnaître d'abord à ses gens, au premier coup d'œil : si l'idée originale masque le peuple (des bougies au lieu de morts), c'est le peuple qui gagne.
- `troue()` taille les trous d'un tissu au travers des mailles (isoligne), au lieu d'ôter des faces carrées ; `carved()` sculpte un os par champ de distance.
- Hautes-Jarres (v0.55) : modèles, plan et sol sont dans le dépôt, le lieu n'est pas encore dans campaign.json (`[1450, 460]`, chemins vers 7 et 3).

## v0.54
- Identifiant du peuple : `mort` (armée `mille_veilles`, modèles `mort_*`, bâtiments `*_veille`, `tools/build_veilles.py` et `tools/build_undead_folk.py`).
- Matière « cire » (`Nature.wax`) : uv.x porte la part de lumière de la flamme ; « flamme » (`Nature.cold_flame`) : uv.x la taille, uv.y la hauteur. Les personnages utilisent les mêmes, teintées, sans grain (il flotterait avec la peau).
- Heure « veille » dans `Arena.HOURS`, placée avant « nuit » : le tirage au sort des batailles ne prend que les quatre premières.
- Une race de la Gauche peut remplacer par son `patch` (campaign.json) tout ce que dit gauche.json : noms des grades, `kinds`, quêtes, accueil du Percepteur.
- Carte : jusqu'à 16 lieux et 24 chemins dans le shader du terrain.
- Les jupes longues (`tatter`) suivent le tibia sous le genou, sinon elles filent devant le cheval.
- Équilibre sur 20 batailles : humains 15, elfes 12, gnomes 9, nains 7.

## v0.53
- La race de celui qui fonde la troupe (`Campaign.origin`) fixe le camp, la ville, l'étendard et le voisinage ; celle de chaque joueur (`hero(...)["folk"]`, `enroll`) ne change plus ensuite.
- Règles de la Gauche : data/gauche.json, fusionné sur campaign.json (`Campaign._patch` ; une clé chiffrée vise un élément d'une liste). Voisinage de chaque départ : « patch » dans « folks » de campaign.json.
- Ajouter un peuple jouable : une entrée dans « folks », `Battle.FOLK_ARMIES`, `Battle.EMBLEMS`, `Unit.WEAR`, `VillageVisit.DOUBLES`, et le retirer de « soon ».
- Les deux camps font tomber le même Percepteur : il rançonne tout le monde. C'est ensuite l'autre camp qui vient reprendre le fort.
