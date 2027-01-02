# À faire
L'ordre compte : prendre la première ligne non cochée. Les retours de Paul passent avant tout.

## Beauté (Paul, 2027-01-01 : « je trouve le jeu pas beau ») : avant tout nouvel ajout
Méthode : une image cible (docs/cible/village.png), une seule scène, défauts corrigés un par un, avant / après du même point de vue (`village,-1,0.5`), puis généraliser.
Paul : « je veux que tu génères tout toi même » : maisons, objets, armes, personnages modelés ici (Blender) ; libres de droits seulement pour photos de matières, végétation, ciels, sons, musiques. Pas de Meshy.
- [x] v0.19 : place du village (maisons, objets, sol, lumière, habitants), champ de bataille, trois modèles par troupe, carte en relief, interface allégée
- [x] v0.20 : menu sur la place, cour du duel en ruines, six villages (trois plans, `scripts/view/village_plans.gd`), poules et moutons (`tools/build_animals.py`), batailles en forêt, landes ou champs à quatre heures (`Battlefield.build(radius, site)`), usure, boue et sang (`Mats.WORN_CODE`), visages variés (`BODIES`), nuages et oiseaux sur la carte
- [x] v0.21 : sons d'ambiance, pluie au sol, fort du Percepteur grandeur nature (`rempart`, lieu `fort`), sept chutes (`scripts/view/falls.gd`, planche `tests/view_falls.gd`), cinq gardes, arbres lointains, fumées
- [x] v0.22 en cours : drap de laine (`tools/build_cloth.py`), cheveux en mèches, peau adoucie, tabliers et collets coupés net (`Part.clip`)
- [x] Marche au pas en formation (`ArmyView._cadence`) ; bandes invisibles sous les arbres (`Campaign.seen`)
- [x] Bataille au gué (lieu `gue`, choisi près de la rivière)
- [x] Assaut du fort (`scripts/sim/fort.gd` : plan, hauteurs, chemins ; `Battle.hits_gate`, `SoldierAi._ram` ; équilibre : `tests/sim_siege.gd` ; vues : `OEIL=x,y,z,x,y,z`)
- [x] Épicéas refaits entièrement (`tools/build_firs.py`)
- [x] Fort : bélier couvert (`Battle._step_ram`), archers aux créneaux ; pains, choux, aboiement
- [x] Chênes, hêtres et buissons refaits (`tools/build_oaks.py` : ramure qui pousse vers la lumière, feuilles dessinées une à une)
- [x] Village : chien, enfants, conversation vue de près ; carte : lumière selon l'heure (`Campaign.light_hour`)
- [x] v0.24 (bélier, futaie) et v0.25 (visages, poussée du bélier, étendards), v0.26 (landes, murets, fourreaux), v0.27 (gué, duel, villages, carte), v0.28 (fort, conversations, fin de bataille) livrées ; à annoncer ensemble à Paul le 3 janvier, pas avant (v0.23 annoncée le 2)
- [x] Forêt : futaie (`scripts/sim/grove.gd`, `tools/build_forest.py`), sous-bois, troncs qui gênent et arrêtent les flèches
- [x] Bélier : geste de poussée, armes rangées (`FighterView._free`)
- [x] Étendards : plis, galon brodé, frange (`BannerView.cloth`)
- [x] Visages : capuches ovales, sourcils modelés, iris (`Mats._eye`), cheveux affinés
- [x] Fourreaux à la ceinture : la lame rangée y entre ; écus dans le dos hors combat (marche, village)
- [x] Paupières et clignement, tête qui suit celui qui parle
- [x] Landes : ruines et bruyère au niveau de la forêt ; pierres levées qui arrêtent les flèches comme les troncs
- [x] Champs : haies, meules et muret qui servent d'abri (même règle que `Grove`)
- [x] Gué : roseaux, galets et berges au niveau des landes ; eau qui reflète et s'écume autour des jambes
- [x] Duel : cour en ruines avec les nouvelles plantes, lumière et visages
- [x] Villages autres qu'Orée : vérifier chaque place, une capture par village
- [x] Carte : arbres et reliefs avec les nouveaux modèles, troupe lisible de plus près
- [x] Fort : lierre, herbes et paille au pied des remparts ; corps et débris après l'assaut
- [x] Sang et entailles sur les armures au fil du combat, boue sur les jambes au gué et sous la pluie
- [x] Moutons et herbe de Haute-Borne trop clairs ; coiffures des enfants à varier
- [x] Menu : décor et lumière au niveau des nouvelles scènes, une capture par onglet
- [x] Rencontres sur la route (marchand, déserteurs, pèlerins) : petite scène à pied avec le nouveau panneau de conversation
- [x] Choisir son personnage (visage, cheveux, teinte du tabard), seul et à plusieurs
- [x] Ombres des combattants : silhouette allégée (scripts/view/shade.gd), 13,4 M -> 9,6 M de triangles à 74 contre 74, 5000 -> 2800 appels de dessin
- [x] v0.31 : casques et coiffes variés dans les rangs (trois par troupe au moins), une capture de près de chaque armée
- [x] v0.31 : chemin qui s'use là où l'armée passe
- [x] v0.31 : duel entre amis (salon À plusieurs)
- [x] v0.32 : cheval fait par Claude (modèle, pas, trot, galop), d'abord au village et sur la carte
- [x] v0.32 : six autres rencontres, dont deux qui se terminent en bataille
- [x] v0.33 : monter à cheval en bataille, puis cavaliers dans la troupe
- [x] v0.34 : lance de cavalerie (arme, charge lance baissée), choisie aussi par les joueurs
- [x] v0.34 : bruit des sabots selon l'allure et hennissement (son libre ou calculé), chevaux qui s'enfuient quand le cavalier tombe
- [x] v0.34 : ombre simplifiée et détail réduit des chevaux lointains, mesure des triangles avec 12 cavaliers
- [x] v0.35 : pas de foule sur la charge : les cavaliers contournent leur propre ligne au lieu de la traverser
- [x] v0.35 : galop vu par le joueur (secousse légère, champ de vision qui s'ouvre, poussière et mottes sous les sabots)
- [x] v0.35 : écurie dans un village (acheter et nommer son cheval, robes au choix, plus rapide ou plus solide)
- [x] v0.35 : joute amicale à cheval (menu À plusieurs et Duel)
- [x] v0.36 : tournoi en campagne : de temps en temps un village dresse la lice, trois joutes de suite, or et renommée
- [x] v0.36 : badauds plus nombreux et plus vivants à la lice (chapeaux, fanions agités, enfants sur la clôture), dame ou seigneur en tribune
- [x] v0.36 : la lance se brise sur un beau coup (éclats, bruit de bois), écuyer qui en tend une neuve au bout de la lice
- [x] v0.36 : cheval acheté visible au village, attaché à l'entrée ; conséquence de sa mort au combat (boiterie, soins)
- [x] v0.37 : soldats de près : comparer un homme d'armes et un brigand à une image cible, reprendre les trois défauts les plus visibles
- [x] v0.37 : bataille au loin : lignes adverses trop régulières, leur donner un front vivant (écarts, regards, armes qui bougent)
- [x] v0.37 : joute : fanfare avant la charge, nom des jouteurs en bannière, salut du vainqueur devant la tribune
- [x] v0.37 : forme de cavalerie à l'aile visible au déploiement, chemin dégagé devant elle
- [x] v0.38 : mêlée vue de près : poids des coups, appuis des pieds, réaction au choc ; reprendre les trois défauts les plus visibles
- [x] v0.39 : alléger la bataille (triangles et ombres) sans différence visible, pour tenir 60 images/s sur la RTX 2060
- [x] v0.41 : homme d'armes et brigand de près (visage, mains, tissu) face à une image cible
- [x] v0.38 : carte de campagne : figurines de la troupe et des bandes, fumées, circulation sur les routes
- [x] v0.38 : cheval (crins, poil, sabots), cotte de mailles, panneaux de la carte
- [x] v0.39 : campagne graine 4 pas finie en 82 jours (30 batailles, 1 perdue, 250 or, niveau 15) : pourquoi l'automate n'attaque-t-il pas le fort ?
- [x] v0.41 : pans de tunique en course : vérifiés sur cinq moments de la foulée (`tests/view_poses.gd`, série 2), corrects
- [x] v0.39 : panneaux du village et de la bataille dans le style de la carte
- [x] v0.40 : visages et silhouettes des femmes (pèlerine, villageoises) : trop masculines, cheveux absents sous la capuche, mains et poignets raides
- [x] v0.40 : bandeaux du bord de route au style des panneaux du village (nom en titre, prix à droite)
- [x] v0.41 : village vu de près au matin : reprendre les trois défauts les plus visibles (sol, façades, accessoires)
- [x] v0.41 : écrans du menu et À plusieurs relus au style des panneaux ; messages d'erreur réseau compréhensibles
- [x] v0.41 : revue de code complète du réseau (déconnexion en bataille, rejoindre en cours, sauvegarde partagée)
- [x] v0.42 : bataille du matin trop blanche : ciel et brume moins brûlés, ombres visibles
- [x] v0.42 : épaules et emmanchures des cuirasses (jour entre manche et plastron bras levés)
- [x] v0.42 : voix et cris de bataille synthétisés moins répétitifs ; bruit de foule à la joute
- [x] v0.42 : tutoriel court au premier lancement (se battre, commander, étendard)
- [x] v0.42 : village : animer les métiers (forgeron qui frappe, marchande qui range, puits)
- [x] v0.43 : capitaines ennemis nommés qui reviennent en campagne (rival récurrent, visage et bannière propres)
- [x] v0.43 : carte de campagne vue de près : comparer à une image cible, trois défauts
- [x] v0.43 : Fer-Serment : village orc propre (huttes, palissade, totems) au lieu du village humain
- [x] v0.43 : objets posés au village qui flottent de quelques centimètres (caisse près de la forge)
- [x] v0.44 : flammes visibles dans les feux (foyer du camp, forge, braseros) : aujourd'hui braises et fumée seulement
- [x] v0.44 : orcs recrutables au Camp des Parjures (quelques porteurs de pavois dans la troupe), avec un effet sur la bataille
- [x] v0.45 : menu : scène qui change selon les visites (village, camp orc, champ de bataille)
- [x] v0.44 : chefs de bande : réplique quand ils tombent ou s'enfuient, duel proposé avant la bataille
- [x] v0.44 : carte : arbres qui cachent la troupe à rendre transparents, prés encore un peu lisses de près
- [x] v0.45 : le fort du Percepteur vu de la cour : trois défauts de beauté
- [x] v0.45 : bataille au matin et au soleil couchant : premier plan (herbe, chemin) et ciel comparés à une image cible
- [x] v0.45 : prés de la carte encore lisses de près ; feux du camp et des villages visibles la nuit
- [x] v0.45 : réputation auprès des villages (prix, recrues, accueil) selon les quêtes et les batailles gagnées à côté
- [x] v0.45 : défi au chef : IA de duel plus rusée (feintes, distance) pour les chefs endurcis
- [x] v0.46 : villages : gens qui saluent, réagissent à l'estime (répliques par rang), enfants qui suivent la troupe
- [x] v0.46 : campement de la troupe : s'arrêter la nuit, tentes, feu, parler aux hommes, soigner les blessés
- [x] v0.46 : blessés à part des morts : ils reviennent après quelques jours, plus vite au village ou au camp
- [x] v0.46 : butin d'équipement après bataille : armes et armures prises aux chefs, avec un nom et une apparence
- [x] v0.46 : image cible de la bataille au contact : poussière, mêlée lisible, armures salies par la boue et le sang
- [x] v0.46 : zip allégé (306 à 282 Mo, textures inutiles retirées de l'export) : textures et modèles les plus lourds, sans perte visible ; stockage du projet presque plein, grouper le travail par zip
- [x] v0.46 : fin de campagne : victoire dans la cour du fort, jugement du Percepteur, suite libre contre la Cohorte
- [x] v0.46 : camp attaqué la nuit (première bataille de nuit, flambeaux, sentinelles)
- [x] v0.46 : compagnons nommés dans la troupe (sergente, rebouteuse) : une histoire courte, un bonus
- [x] v0.46 : arbres de près : feuillage et troncs comparés à une image cible
- [x] v0.34 : difficulté de la campagne : automate 2 à 3 victoires sur 4 en 30 batailles (Patrouille et fort trop durs depuis les cavaliers)
- [x] Herbe des champs trop jaune et trop vive au soleil couchant
- [x] Rencontres : accessoires (âne mort, ballots, bâton de pèlerin), capture en forêt
- [x] Villageois qui tournent la tête vers le joueur, gestes pendant la conversation
- [x] Écran de fin de bataille : scène avec la troupe victorieuse plutôt qu'un texte
- [ ] Mesure : triangles et appels de dessin par scène (environ 5,5 M et 2200 en bataille), baisse si Paul est sous 60 images/s (F3)

## Étape 1 : duel (fait, v0.4)
- [x] Règles, IA, entraînement à la parade, sons, menu, export Windows

## Étape 2 : bataille de 20 contre 20 et étendard (règles faites)
- [x] Trois armées, ordres, formations, moral, étendard et éclats de mog, IA de soldat et de chef
- [x] v0.6 : rendu réaliste (personnages, animations, pré, cour de duel, ciel, lune brisée), qualité automatique
- [ ] Vérifier la v0.10 sous Windows : démarrage, clavier-souris, 60 images/s (jamais testée sur un vrai PC)
- [x] v0.7 : vrais sons CC0
- [x] v0.8 : musique (menu, bataille)
- [x] v0.7 : interface à la hauteur du rendu : police, barres, indicateur de direction discret, écran d'accueil avec l'armée en scène
- [x] v0.7 : flèches plantées, sang au sol, poussière
- [x] Impacts aussi en duel
- [x] Sang et entailles sur les armures
- [x] v0.7 : mêlée plus aérée
- [x] v0.8 : réactions (acclamations, fuite, recul)
- [x] v0.8 : esquive et coup chargé lisibles, variété des teints et tenues, fumée, étendard porté moins encombrant
- [x] Variété : casques et visages différents (modèles à reconstruire)
- [x] Herbe couchée sous les pas (après la v0.8)
- [x] Chemin qui s'use
- [ ] Objectif 150 combattants à 60 images/s : attendre la mesure F3 de Paul. Mesuré ici (74 contre 74) : 7,6 M de triangles, dont 4,2 M d'ombres ; le processeur tient (3 à 4 ms). Des maillages lointains décimés n'apportaient que 5 % (les niveaux de détail de Godot font déjà le travail) : essayer plutôt les ombres.

## Étape 3 : coopération à 2 ou 3 en réseau
- [x] v0.9 : hôte et invités (3 joueurs au plus), règles chez l'hôte, affichage interpolé et prédiction, code d'invitation, salon, revanche
- [ ] Essai réel entre deux maisons (UPnP, pare-feu Windows) : jamais fait, demande à Paul et un ami
- [x] v0.10 : relever un ami à terre ; couleur de son capitaine à plusieurs
- [x] Choisir son personnage à plusieurs
- [x] Duel entre amis

## Campagne (demande de Paul, 2027-01-01 : priorité)
Une seule troupe sur une carte, chacun son personnage dans la troupe ; chacun peut diriger (dernier clic).
- [x] v0.11 : carte, villages, recrutement, solde, bandes errantes, fort, sauvegarde, carte partagée
- [x] v0.12 : expérience par joueur (niveaux : vie et dégâts)
- [x] v0.13 : choix d'arme par joueur (épée longue, épée et bouclier, hache)
- [x] v0.14 : à la Bannerlord : points de personnage, adresse à l'arme, grades des soldats, vivres, arme et armure au village
- [x] v0.15 : prisonniers, renommée, moral de troupe
- [x] v0.12 : la troupe devient vétérane, les recrues diluent
- [x] v0.16 : villages à pied (recruteur, marchande, forgeron)
- [x] v0.17 : quêtes des villages (bande à vaincre, vivres, prisonniers)
- [x] v0.18 : sept lieux, carte illustrée, bandes qui se reforment
- [x] Rencontres sur la route (marchands, déserteurs)

## Plus tard
- Autres régions ; Marée Blême et dragons
- [x] v0.47 : vue d'ensemble du siège et du champ contre image cible (herbe, lisières, ciel) ; fougères de près trop plastiques
- [x] v0.47 : défendre le fort contre la Cohorte : bataille depuis les remparts, porte à tenir
- [x] v0.47 : villages de nuit (fenêtres éclairées, lanternes, guet)
- [x] v0.47 : le joueur reconnaît ses compagnons en bataille (nom au-dessus, réplique, relève d'un ami)
- [x] v0.48 : troisième acte pour les compagnons et rencontres de nuit sur la route
- [x] v0.47 : budget d'image : triangles et appels de dessin par scène, niveaux de détail des personnages lointains
- [x] v0.48 : champ de bataille contre image cible : lisières, ciel, lumière du soir, poussière
- [x] v0.48 : au fort tenu, se promener dans la cour au lieu du camp de tentes
- [ ] v0.56 : noms qui se chevauchent au loin ; ombres des combattants proches encore lourdes (fort : 2,7 M de triangles d'ombre)
- [ ] v0.56 : chevaux et cavaliers de près contre image cible

## Sons (Paul, 2027-01-02, appel vocal : « les sons buggaient encore beaucoup quand j'avais testé », en bataille, sous Windows)
- [x] v0.49 : un son sur dix était coupé net (18 voix tournantes), claquements (232 sauts brusques par minute, 4 après), volumes inégaux : voix réservées par famille, fondu, niveaux mesurés (`tools/level_sounds.py`, `data/sounds.json`), gauche et droite, mémoire tampon audio de 40 ms
- [ ] Vérifier avec lui à l'oreille : ce qu'il entendait exactement (coupures, grésillements, répétitions) n'est pas connu, ni la version essayée

## v0.49 et suite : les peuples et leurs décors (Paul, 2027-01-02, appel vocal)
« Il faut pas que tu hésites à aller vers la fantaisie. » (Paul, 2027-01-02)
Demande de Paul, mot pour mot : « J'aimerais que les architectures et les décors correspondent à ces races. » Détail et prudences : GDD.md, « Peuples et camps ».
Les deux camps sont confirmés par Paul. Bleus : humains, elfes, nains, gnomes, nommés « Droite ». Rouges, nommés « Gauche » : orcs, morts-vivants, hommes-taureaux, trolls. Humains et orcs sont ennemis.
- [x] v0.49 : humains (Valbrume) : image cible d'architecture, puis relire Orée, Pont-aux-Saules et le fort avec elle
- [x] v0.49 : orcs : image cible d'architecture, puis camp, avant-postes et machines de siège de la Cohorte dans ce style
- [x] v0.49 : histoire et règles : plus d'orcs alliés (Camp des Parjures, pavois orcs, « L'orc sans marque »), camps nommés « Gauche » (rouges) et « Droite » (bleus), noms écrits à un seul endroit des données ; les parties sauvegardées avec des orcs dans la troupe doivent encore s'ouvrir
- [x] v0.49 : chaque champ de bataille porte la marque du peuple qui tient la région (clôtures, ruines, bornes, étendards)
- [x] v0.50 : elfes : fiche (silhouette, matières, toits, lumière), bâtiments dans `tools/build_elves.py`, Ramelune sur la carte, habitants et combattants (`tools/build_elf_folk.py`), montures à bois d'argent, enrôlement
- [ ] v0.56 : portails et tentes de la troupe dans le style humain (campement, lanternes à éclat)
- [x] v0.51 : nains : fiche, bâtiments (`tools/build_dwarves.py`), Sonnebraise sur la carte, habitants et combattants (`tools/build_dwarf_folk.py`), poneys de mine, enrôlement
- [x] v0.52 : gnomes : fiche, bâtiments (`tools/build_gnomes.py`), Tournecoque sur la carte, habitants et combattants (`tools/build_gnome_folk.py`), chevaux à cornes de bélier, enrôlement
- [x] v0.53 : camp, race et ville de départ au choix, campagne côté Gauche
- [x] v0.55 : hommes-taureaux (Gauche) : fiche, bâtiments, lieu à eux, habitants et combattants, départ jouable
- [ ] v0.56 : PROMIS À PAUL (2027-01-02 18:05) : détail des personnages comme dans les studios, modèle très fin sculpté par programme puis relief cuit (normal map) sur le modèle léger ; avant / après sur le chevalier, pour qu'il juge. Il compare aux mods de Bannerlord du Workshop : « bien plus beaux ». Captures cibles demandées
- [ ] v0.56 : alléger le zip (510 millions d'octets sur 524 possibles) avant d'ajouter quoi que ce soit de lourd
- [x] v0.57 : trolls (Pont-Goulu, 16 personnages, départ jouable), style héroïque des sept autres peuples
- [ ] v0.57 : PALIERS (Paul, 2027-01-02 21:04, sur le chevalier héroïque : « C’est un peu trop chargé donc ça se serait les armures de endgame ») : tenue de départ et intermédiaire plus sobres ; le code choisit « nom_p0 », « nom_p1 » puis « nom » selon le niveau d armure ou le grade (FighterView.worn) ; style des paliers choisi par Paul dans le fil « Choisir la direction artistique du jeu »
- [x] v0.54 : morts-vivants (Gauche) : fiche, bâtiments, lieu à eux, habitants et combattants, armée jouable
- [ ] v0.56 : campagne gagnée en 9 à 28 jours par l'automate : allonger le milieu de partie (plus de bandes, prise de villages ?)
- [x] v0.55 : elfes renforcés (11 sur 20 contre les gnomes)
- [ ] Ensuite, un peuple à la fois : morts-vivants, hommes-taureaux, trolls. Pour chacun une fiche (silhouette, matières, couleurs, toits, portes, lumière), une image cible, un lieu, puis les combattants. Noms et apparences à nous.
