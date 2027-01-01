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
