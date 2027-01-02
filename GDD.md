# BannerMog : design
Le brief complet de Paul (2027-01-01) fait foi : RPG sandbox de chef de guerre, coop 2-3, univers original
(lune brisée, mogs ; Couronne Fendue contre Ligue des Cimes), 7 étapes validées une à une.

## Étape 1 : le duel
- Quatre directions : haut (tête, dégâts forts), gauche, droite (larges), estoc (long, étroit).
- Maintenir le clic charge le coup (+30 %). Avancer en frappant ajoute de l'élan ; reculer en retire.
- Parade dans la bonne direction = aucun dégât. Levée au dernier moment = parade parfaite (ennemi étourdi).
- Feinte : clic droit pendant l'armé. Esquive : Espace (courte invulnérabilité).
- Endurance : frapper, parer, esquiver et courir la consomment. À zéro en parade = garde brisée.
- Chevalier : plus rapide, plus de portée. Orc : plus résistant, bouclier qui amortit les parades voisines.
- Recul à chaque coup net ; bref ralenti sur les gros coups (22 dégâts ou plus).
- Entraînement à la parade : personne ne meurt, parades comptées.
- Rythme visé : 4 à 6 coups nets pour gagner, 1 à 2 minutes.
Tous les chiffres sont dans `data/balance.json`.

## Étape 2 : la bataille
- 20 soldats par camp (jusqu'à 74) menés par un capitaine. Trois armées : Ost de Valbrume, Cohorte de Fer-Serment, Bande du Percepteur.
- Ordres : 1 suivre, 2 tenir, 3 charger ; 4 change la formation (ligne, mur de boucliers, dispersée) ; 5 choisit toute la troupe, la mêlée ou les tireurs.
- Étendard : porté, il suit le chef ; planté (G), il renforce les troupes autour. S'il tombe, le moral s'effondre. Trois éclats de mog : fer (encaisser), braise (frapper), vigie (moral).
- Moral : les pertes et la mort du chef font fuir, les succès et l'étendard rallient.
- Toutes les valeurs sont dans `data/units.json`.

## Direction visuelle
Réaliste et lumineux, fin de journée après l'orage, lune brisée visible en plein ciel. Valbrume : acier, bleu nuit mi-parti de gris, couronne fendue d'or. Fer-Serment : fer noirci, laiton, rouge sombre, anneau aux chevrons. Bandits : cuir et toile, pièce percée.

## Coopération (Paul, 2027-01-01)
Les 2-3 joueurs forment **une seule troupe** sur la carte, chacun avec son personnage dans cette troupe. Chacun peut la diriger.

## Peuples et camps (Paul, 2027-01-02, appel vocal)
Demande de Paul, mot pour mot : « J'aimerais que les architectures et les décors correspondent à ces races. »

Puis : « Il faut pas que tu hésites à aller vers la fantaisie. » (Paul, 2027-01-02). Donc des silhouettes franches et impossibles dans la vraie vie, avec des matières réalistes : tours penchées, éclats de lune qui flottent et éclairent, os de géants. Le fantastique vient des mogs, notre univers.

Confirmé par Paul (« oui c'est ça », 2027-01-02) :

| Camp | Peuples |
|---|---|
| Bleu, nommé « Droite » | humains, elfes, nains, gnomes |
| Rouge, nommé « Gauche » | orcs, morts-vivants, hommes-taureaux, trolls |

Noms : Paul, 2027-01-02, « appelle tout simplement les rouges gauche et les bleus droite » (remplace « Swarm », demandé juste avant). Les écrire à un seul endroit des fichiers de données, pour pouvoir en changer facilement.

Ce que cela change : humains et orcs sont ennemis, et les morts-vivants rejoignent les rouges (le brief les disait alliables pour les premiers, menace à part pour les seconds).
Fait en v0.49 : plus aucun orc ne sert la troupe. Le « Camp des Parjures » est devenu le « Camp de la Trêve » : un camp orc où l'on troque sous une trêve ancienne, sans recrues. Noms des camps : une seule entrée, `camps` dans data/units.json. Architecture : humains, ardoise bleue en chapeau, or, éclats de lune bleus ; orcs, os de géants, fer noir, chaînes, éclats rouges. Chaque champ de bataille porte les bornes et les ruines du peuple le plus proche.

Fait en v0.50 : les elfes, à Ramelune. Fiche : rien n'est taillé ni cloué, des troncs pâles tressés en murs, des toits de feuilles géantes jade et cuivre, la lumière vient de fleurs-lanternes (vert d'eau), un arbre-cœur creux qui dépasse la forêt. Gens : grands, minces, longues oreilles, cheveux clairs jusqu'au milieu du dos. Armes : lame courbe, arc long à volutes, écu en feuille, plates en feuilles de métal vert pâle. Monture : gris de lune, un bois d'argent sur le front. Au combat : humains solides, elfes rapides et bons archers, orcs lourds ; en moyenne les humains battent les elfes, les elfes battent les orcs, les orcs battent les humains (environ deux fois sur trois).

Fait en v0.51 : les nains, à Sonnebraise. Fiche : on ne construit pas, on fond. Les murs sont des orgues de basalte, colonnes à six pans qu'on a laissées de hauteurs inégales ; chaque toit est une cloche de bronze coulée d'une pièce, verdie par la pluie, et toutes sonnent quand on les frappe. Portes rondes et basses, gros cadres de bronze. La lumière vient du métal fondu : creusets suspendus, rigoles rouges entre les dalles. Au cœur du bourg, le Grand Bourdon, une cloche haute comme une maison pendue entre deux falaises d'orgues, au-dessus d'un bassin de fonte. Silhouette : des cloches posées sur des marches d'escalier. Gens : très larges, une tête de moins qu'un homme, barbes et nattes tenues par des bagues de bronze, cheveux roux, bruns ou gris. Armes : marteau-battant, arbalète, pavois à six pans. Monture : poney de mine trapu, chanfrein de bronze et lanterne. Au combat : lents, très solides, frappent fort. Sur 20 batailles de 40 contre 40 : 14 gagnées contre les humains, 7 contre les elfes, 9 contre les orcs.

Fait en v0.52 : les gnomes, à Tournecoque. Fiche : on ne bâtit pas, on emménage. Les maisons sont des coquilles d'escargots géants, disparus depuis mille ans, polies et rayées de corail, de bleu, de miel ou de menthe ; une porte ronde dans la bouche, des hublots de laiton, une cheminée tordue. Partout des moulinets de toile qui tournent au vent. La lumière vient de bocaux de lucioles et des vitraux du Grand Nautile, une coquille fendue en deux dont chaque loge a sa couleur. Silhouette : des spirales et des roues. Gens : hauts comme un enfant de huit ans, grosse tête, grandes oreilles rondes, long nez, cheveux en aigrette de pissenlit (paille, menthe, lilas). Armes : sabre à crochet, arbalète à ressort, rondache en coquille, perche à moulinet, lance. Monture : petit cheval crème aux cornes de bélier enroulées. Au combat : légers, rapides et adroits au tir ; petits, ils tombent vite si on les rattrape. Équilibre mesuré à 20 batailles par adversaire : 7 victoires contre les humains, 9 contre les orcs, 14 contre les elfes, 9 contre les nains.

Fait en v0.54 : les morts-vivants, à Mille-Veilles. Fiche : un mort dure tant que sa bougie brûle. Leur ville est de cire : maisons-cierges à demi fondues, flammes froides (blanches au cœur, bleues puis violettes) en guise de cheminées, portes en couvercles de cercueil scellées de cire rouge, fer noir, éteignoirs posés en toits sur les maisons en deuil, arbres morts pleins de bougies. La porte est faite de deux mains de cire dont chaque doigt brûle ; au fond, la Mère-Veille, le premier cierge, jamais éteint. Il y fait toujours la même heure, « la veille » : soleil couché, brume violette, étoiles. Habitants : corps secs en linceul, masque mortuaire de cire fêlé d'or, regard bleu, bougie allumée sur la tête ou couronne de bougies. Pas d'enfants : des « bougeons », petits bouts de chandelle qui marchent. Ton : doux et drôle, jamais macabre. Combattants : veilleurs (éteignoir de guerre, couvercle de cercueil), archers aux côtes, cavaliers sur chevaux de cire, Grande Veilleuse (masque doré, faux). Lents, endurants. Quand l'un tombe, ses bougies s'éteignent. Leurs ennemis proches : les Moucheurs, qui pincent les mèches et revendent la cire.

Refait en v0.54.1 (Paul, 2027-01-02, sur les morts-vivants : « pas bien réussis on dirait des bougies ») : les gens et les combattants ne sont plus en cire. De vrais morts : crâne aux orbites creuses et regard bleu, dents une à une, côtes à l'air sur un corps desséché, mains d'os, fer rouillé, mailles et linceuls troués ; cheffe couronnée ; cheval au crâne et aux côtes à nu ; étendard au crâne ; les petits sont des squelettes dans des chemises trop grandes. La ville reste de cire et de flammes froides : les bougies veillent les morts, elles ne sont plus les morts.

Fait en v0.57 : les trolls, à Pont-Goulu. Fiche : on passe, on paie. Pont-tête de troll dont l'arche est la bouche, maisons en barques retournées, debout ou empilées, champignons géants, mains de pierre tenant la barrière, rivière. Gens : voûtés, longs bras, nez tombant, crinière de mousse, champignons sur le dos ; armures en bordages, galets, cordages et chaînes ; ancres, gaffes, harpons. Teintes de peau et de mousse : `TROLL_SKINS` et `MOSSES` dans mats.gd (choix de Paul à venir). Les huit peuples sont complets.

Fait en v0.55 : les hommes-taureaux, à Hautes-Jarres. Fiche : on ne bâtit pas, on tourne. Maisons-jarres peintes à anses en cornes, Grand Four en tête de taureau, terre rouge, émail turquoise. Gens : têtes de bœuf à longs poils, cornes coiffées d'émail, sabots, écailles vernissées, épaulières en bols peints ; maillet de grès, arc de cornes, plat peint en bouclier ; cheval roux à chanfrein cornu.

Fait en v0.53 (Paul, 2027-01-02 : « en créant son personnage on puisse choisir droite ou gauche, et aussi qu'on puisse choisir sa race, en fonction de ça on spawn dans une ville de départ différente ») : humain à Orée, elfe à Ramelune, nain à Sonnebraise, gnome à Tournecoque, orc au Camp de la Trêve. Premiers hommes, couleurs et étendard de son peuple ; une bande facile et une première quête près de chaque ville. Côté Gauche : Valbrume est l'ennemi, les villages de la Droite vendent mais n'engagent pas, quêtes, compagnons et rencontres à eux (data/gauche.json). À plusieurs : l'hôte fixe le camp et la ville, chacun prend sa race dans ce camp.

Prudences (brief : ne reprendre ni nom ni design d'un jeu existant) :
- « Tauren » (entendu « taurennes ») est un nom propre à Warcraft : notre peuple d'hommes-taureaux aura un nom et une apparence à nous.
- Même règle pour tous : architecture, armes, couleurs et silhouettes partent de sources historiques ou de nos idées, jamais d'une image d'un autre jeu.
- Chaque peuple doit se reconnaître à sa seule silhouette de bâtiment, de loin et à contre-jour.
