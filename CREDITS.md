# Ressources utilisées

Tout est sous licence CC0 (domaine public) : utilisation libre, sans obligation de citation. Nous citons quand même.

| Ressource | Auteur | Usage dans le jeu |
|---|---|---|
| MakeHuman (corps de base et morphologies) | communauté MakeHuman | corps des humains et des orcs |
| Universal Animation Library | Quaternius | squelette, marche, course, chutes |
| Lin, toile, bois, herbe, terre, ciel « table_mountain_2_puresky » | Poly Haven | textures et éclairage |
| Torchis, moellon, roseau, boue, chêne, planche, ciel « evening_road_01_puresky » | Poly Haven | village et carte |
| Granit, ciels « kloofendal_misty_morning_puresky » et « overcast_soil_puresky » | Poly Haven | rochers, batailles |
| island_tree_01, jacaranda_tree, fir_tree_01 (ancienne base, plus aucune écorce visible : `tools/make_bark.py` ; formes et feuillages faits par `tools/build_oaks.py`, `tools/build_forest.py` et `tools/build_firs.py`) | Poly Haven | arbres et buissons |
| Acier, fer, laiton, cuir | ambientCG | armures et harnachement |

Textures et modèles Poly Haven et ambientCG récupérés via le miroir github.com/zuujis-cc0.

Maisons, moulin, fort, pont, puits, étal, forge, charrette, tonneaux et autres objets, sols et terrains : modelés pour BannerMog par `tools/build_village.py`, `tools/build_camp.py` et `tools/build_ground.py`.
Armures, vêtements, armes, boucliers, emblèmes, mailles et peau : fabriqués pour BannerMog par les programmes du dossier `tools/`.
Sons : OpenGameArt, licence CC0, via le miroir github.com/zuujis-cc0 (liste exacte des fichiers dans `tools/fetch_sounds.py`) : Vehicle (épées), StarNinjas (boucliers), Tim Rockk (orcs), mieki256 (cris), StumpyStrust (cor), isaiah658 (oiseaux), artisticdude (sifflements), qubodup (impacts), et les auteurs des paquets « 100 CC0 metal and wood SFX », « Sound effects pack » (Owlish Media), « Battle sound effects » et « Cheers ». Ambiances (pluie, ruisseau, vent, feu, enclume, moutons) : paquets « amb-rain-loop-2 », « sfx_loops », « windy_ambiance », « fireplace-sound-loop », « hammer-on-anvil », « sheep-baa » et « baby-animals ». Cheval : « horse-trotting » et hennissement du paquet « baby-animals », OpenGameArt, CC0. Cris supplémentaires, foule de la joute et rumeur de mêlée : mélanges de ces mêmes sons par `tools/make_crowd.py`. Caquètements des poules et aboiements : synthétisés par `tools/fetch_sounds.py`.

## Polices (licence SIL OFL, textes dans `assets/fonts`)
Cinzel (Natanael Gama) pour les titres, EB Garamond (Octavio Pardo) pour le texte.

## Musique (CC0, OpenGameArt, miroir zuujis-cc0)
- `assets/music/menu.ogg` : « Fantasy Orchestral Theme » (fiche `fantasy-orchestral-theme-emotional-piano-loop-joth-vs-extenz`)
- `assets/music/battle.ogg` : « Raiders March » (fiche `raiders-march`)
- `fanfare_1.ogg`, `triumph_1.ogg` : synthétisées par tools/make_fanfare.py, création du projet.
