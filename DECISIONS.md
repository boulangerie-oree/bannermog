# Choix techniques
- Godot 4.8 stable, GDScript typé, rendu « Compatibility » (marche sur tout PC, testable côté Claude).
- Règles (`scripts/sim`) séparées des commandes (`scripts/input`) et de l'affichage (`scripts/view`) dès l'étape 1, pour le réseau de l'étape 3.
- Pas de moteur physique pour les coups : distance + angle au milieu du geste. Fiable, testable, rejouable sur serveur.
- Modèles, animations et sons générés par le code : 100 % originaux, aucune licence externe.
- Verrouillage de cible par défaut (la souris ne sert qu'à la direction) ; Tab pour la caméra libre.
- Clavier lu par touches physiques : ZQSD en AZERTY sans réglage.
- Code et compilation côté Claude ; Paul reçoit un .exe, rien à installer.
