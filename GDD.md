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

**À confirmer par Paul** (paroles enregistrées pendant l'appel, non vérifiées) :

| Camp | Peuples |
|---|---|
| Bleu | humains, elfes, nains, gnomes |
| Rouge | orcs, morts-vivants, hommes-taureaux, trolls |

Ce que cela changerait : dans le brief, humains et orcs peuvent s'allier, et les morts-vivants (Marée Blême) sont une menace à part. Tant que ce n'est pas confirmé, l'histoire et les alliances actuelles restent.

Prudences (brief : ne reprendre ni nom ni design d'un jeu existant) :
- « Tauren » (entendu « taurennes ») est un nom propre à Warcraft : notre peuple d'hommes-taureaux aura un nom et une apparence à nous.
- Même règle pour tous : architecture, armes, couleurs et silhouettes partent de sources historiques ou de nos idées, jamais d'une image d'un autre jeu.
- Chaque peuple doit se reconnaître à sa seule silhouette de bâtiment, de loin et à contre-jour.
