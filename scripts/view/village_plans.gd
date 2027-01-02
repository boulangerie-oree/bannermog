class_name VillagePlans
## Plans des villages : qui habite où, ce qui traîne, par où l'on passe. Sol de chaque plan : tools/build_ground.py.
## Repère : on arrive par le sud (z négatif) et l'on regarde vers +z ; la gauche de l'écran est du côté des x positifs.

## Village de la carte : plan, miroir, lumière (Arena.HOURS, "or" pour le couchant d'Orée), modèles échangés, essences.
const VILLAGES: Dictionary = {
	"Orée": {"plan": "place", "mirror": 1.0, "hour": "or", "trees_of": ["chene_a", "chene_b"]},
	"Pont-aux-Saules": {"plan": "gue", "mirror": 1.0, "hour": "jour", "trees_of": ["chene_a", "chene_b", "chene_b"]},
	"Clairval": {"plan": "place", "mirror": -1.0, "hour": "matin", "swap": {"maison_d": "maison_e", "maison_e": "maison_d"}, "trees_of": ["sapin_a", "chene_a"]},
	"Haute-Borne": {"plan": "hauts", "mirror": 1.0, "hour": "pluie", "trees_of": ["sapin_a", "sapin_b"], "heath": 0.10},
	"Les Granges": {"plan": "gue", "mirror": -1.0, "hour": "or", "swap": {"maison_b": "grange", "maison_d": "maison_a"}, "trees_of": ["chene_a"], "heath": 0.12},
	"Saint-Aubin": {"plan": "hauts", "mirror": -1.0, "hour": "soir", "swap": {"maison_b": "maison_a"}, "trees_of": ["sapin_b", "chene_b"], "heath": 0.05},
	"Camp de la Trêve": {"plan": "camp", "mirror": 1.0, "hour": "soir", "trees_of": ["sapin_a", "sapin_b"], "heath": 0.10, "folk": "orc"},
	"Ramelune": {"plan": "clairiere", "mirror": 1.0, "hour": "soir", "trees_of": ["arbre_argent", "arbre_argent", "chene_b"], "folk": "elfe"},
	"Sonnebraise": {"plan": "orgues", "mirror": 1.0, "hour": "jour", "trees_of": ["sapin_a", "sapin_b"], "folk": "nain"},
	"Tournecoque": {"plan": "spirale", "mirror": 1.0, "hour": "matin", "trees_of": ["chene_a", "chene_b"], "folk": "gnome"},
	"Mille-Veilles": {"plan": "veillee", "mirror": 1.0, "hour": "veille", "trees_of": ["arbre_bougies", "arbre_bougies", "sapin_b"], "heath": 0.12, "folk": "mort"},
	"Hautes-Jarres": {"plan": "potiers", "mirror": 1.0, "hour": "jour", "trees_of": ["chene_b", "sapin_b"], "heath": 0.16, "folk": "taureau"},
	"Pont-Goulu": {"plan": "peage", "mirror": 1.0, "hour": "matin", "trees_of": ["bosquet_champi", "chene_b", "bosquet_champi", "sapin_b"], "folk": "troll"},
	"Fort": {"plan": "cour", "mirror": 1.0, "hour": "soir", "trees_of": ["chene_a"], "folk": "troupe", "heart": Vector2(4.9, 28.0)},
	"Campement": {"plan": "bivouac", "mirror": 1.0, "hour": "soir", "trees_of": ["chene_a", "sapin_a"], "folk": "troupe"},
}
## Demi-largeur et demi-profondeur des bâtiments.
const HALF: Dictionary = {
	"maison_a": Vector2(4.7, 3.3), "maison_b": Vector2(6.4, 2.8), "maison_c": Vector2(3.0, 2.7), "maison_d": Vector2(3.8, 3.3), "maison_e": Vector2(4.4, 3.6), "grange": Vector2(5.2, 3.5), "hutte_cornue": Vector2(2.5, 2.5), "salle_echine": Vector2(5.6, 3.5), "clocher": Vector2(3.1, 3.1), "tour_fourneau": Vector2(3.6, 3.6),
	"maison_bourgeon": Vector2(3.0, 3.0), "halle_feuille": Vector2(5.0, 3.4), "arbre_coeur": Vector2(3.9, 3.9), "maison_cloche": Vector2(3.5, 3.5), "halle_orgue": Vector2(4.9, 3.6), "grand_bourdon": Vector2(7.5, 4.3),
	"maison_volute": Vector2(2.5, 3.5), "maison_volute_b": Vector2(2.6, 3.8), "maison_volute_c": Vector2(2.3, 3.2), "maison_toupie": Vector2(3.1, 2.9), "grand_nautile": Vector2(7.0, 2.6), "tour_vis": Vector2(2.7, 2.8),
	"maison_cierge": Vector2(3.0, 3.0), "maison_cierge_b": Vector2(2.7, 2.7), "maison_torse": Vector2(2.6, 2.6), "maison_eteinte": Vector2(2.9, 2.9), "mere_veille": Vector2(6.2, 6.0), "tour_cierge": Vector2(2.1, 2.1),
	"maison_jarre": Vector2(3.3, 3.3), "maison_jarre_b": Vector2(2.9, 2.9), "maison_couchee": Vector2(2.7, 4.2), "maison_pile": Vector2(3.0, 3.0), "maison_bol": Vector2(3.3, 3.3), "grand_four": Vector2(5.2, 7.6), "tour_pots": Vector2(1.9, 1.9),
	"maison_coque": Vector2(4.8, 2.8), "maison_debout": Vector2(2.4, 2.3), "maison_double": Vector2(4.8, 3.3), "maison_champi": Vector2(2.3, 2.1), "grand_pont": Vector2(13.4, 3.4), "tour_vigie": Vector2(2.3, 2.3),
}
## "people" suit l'ordre de VillageVisit.PEOPLE : recruteur, marchande, ancienne, forgeron. "life" suit VillageVisit.LIFE :
## la villageoise et le vieux ne bougent pas (place, puis ce qu'ils regardent), le paysan et le voyageur se promènent.
const PLANS: Dictionary = {
	"place": {
		"houses": [
			["maison_d", Vector2(11.3, 1.6), -84.0], ["maison_b", Vector2(7.6, 15.5), 186.0], ["clocher", Vector2(-1.2, 24.5), 176.0], ["maison_a", Vector2(-9.6, 13.2), 152.0],
			["maison_e", Vector2(-14.2, 4.0), 98.0], ["grange", Vector2(12.5, -12.0), -62.0], ["maison_c", Vector2(-11.5, -11.5), 55.0], ["maison_b", Vector2(-10.0, -21.0), 12.0],
		],
		"forge": [Vector2(-7.6, 1.6), 138.0],
		"props": [
			["puits", Vector2(.5, 4.2), 8.0, 1.5], ["reverbere", Vector2(4.4, 4.4), 250.0, 0.3], ["reverbere", Vector2(-5.0, 4.6), 110.0, 0.3], ["reverbere", Vector2(2.9, -5.4), 200.0, 0.3], ["reverbere", Vector2(1.6, 10.4), 180.0, 0.3], ["etal", Vector2(6.3, -1.9), -142.0, 1.2], ["charrette", Vector2(7.0, 7.6), 150.0, 1.1],
			["banniere", Vector2(4.6, 11.2), 200.0, 0.3], ["cible", Vector2(2.6, 12.6), 170.0, 0.4], ["cible", Vector2(1.3, 13.0), 190.0, 0.4],
			["tonneau", Vector2(4.5, -4.0), 10.0, 0.45], ["tonneau_ouvert", Vector2(5.1, -4.5), 70.0, 0.45], ["caisse_choux", Vector2(3.9, -3.4), 24.0, 0.4],
			["caisse", Vector2(7.9, -3.8), 64.0, 0.4], ["panier_pommes", Vector2(4.35, -2.75), 0.0, 0.35], ["panier", Vector2(-3.4, 10.4), 0.0, 0.3],
			["tonneau", Vector2(8.1, .4), 0.0, 0.45], ["tonneau", Vector2(8.3, 1.2), 50.0, 0.45], ["bois", Vector2(-5.4, 9.4), 60.0, 0.9], ["bois", Vector2(-10.4, 3.9), 98.0, 0.9],
			["banc", Vector2(-3.9, 11.2), 164.0, 0.6], ["foin", Vector2(1.2, 17.6), 0.0, 1.5], ["foin", Vector2(8.8, -7.0), 0.0, 1.5], ["echelle", Vector2(-7.2, 9.7), 152.0, 0.0],
			["sac", Vector2(8.0, 9.6), 20.0, 0.3], ["sac", Vector2(8.45, 9.9), 90.0, 0.3], ["seau", Vector2(-.9, 3.5), 0.0, 0.3], ["caisse", Vector2(-4.9, -.3), 30.0, 0.4],
			["tonneau_ouvert", Vector2(-10.3, -.6), 30.0, 0.45], ["charrette_vide", Vector2(-9.2, -7.4), 40.0, 1.1],
		],
		"fences": [
			[Vector2(3.2, 14.6), Vector2(0.9, 15.2)], [Vector2(-3.6, 8.9), Vector2(-5.6, 6.1)], [Vector2(-5.6, 6.1), Vector2(-9.6, 5.9)],
			[Vector2(7.9, 5.6), Vector2(7.7, 9.0)], [Vector2(-3.2, 17.0), Vector2(-5.6, 16.6)], [Vector2(7.4, -8.6), Vector2(4.2, -11.5)],
			[Vector2(-7.4, -8.9), Vector2(-4.6, -11.6)], [Vector2(-12.0, -3.2), Vector2(-12.5, -7.4)],
		],
		"trees": [
			["chene_a", Vector2(15.5, 9.5), 1.25], ["chene_b", Vector2(19.5, 3.5), .95], ["chene_a", Vector2(-16.5, 12.0), 1.35], ["chene_b", Vector2(-20.5, 5.5), 1.0],
			["chene_b", Vector2(14.5, 22.0), .9], ["chene_a", Vector2(-13.0, 24.5), 1.0], ["chene_a", Vector2(5.0, 26.5), .9], ["chene_b", Vector2(-17.0, -6.0), .9],
			["chene_a", Vector2(18.5, -4.5), 1.1], ["sapin_a", Vector2(-15.0, 20.5), 1.0], ["sapin_b", Vector2(21.5, 15.5), 1.1], ["chene_a", Vector2(4.0, -23.0), 1.0],
		],
		"bushes": [
			["buisson_a", Vector2(6.3, -7.6), 1.0], ["buisson_b", Vector2(5.2, -8.9), 1.0], ["buisson_a", Vector2(-6.6, -5.9), .9], ["buisson_b", Vector2(-5.6, -7.6), 1.1],
			["buisson_a", Vector2(-7.7, -6.6), 1.2], ["buisson_b", Vector2(2.2, 15.9), 1.0], ["buisson_a", Vector2(-6.7, 7.0), .8], ["buisson_b", Vector2(-8.3, 6.9), 1.0],
			["buisson_a", Vector2(13.3, 7.3), 1.3], ["buisson_a", Vector2(-4.6, 18.3), 1.2], ["buisson_b", Vector2(10.2, -3.0), 1.1], ["buisson_a", Vector2(-13.5, 10.2), 1.3],
			["buisson_b", Vector2(12.1, 11.4), 1.2], ["buisson_a", Vector2(2.9, 20.3), 1.2],
		],
		"people": [Vector2(4.0, 10.2), Vector2(5.2, -0.6), Vector2(-3.3, 9.6), Vector2(-5.6, 0.9)],
		"life": [
			[Vector2(-1.3, 5.4), Vector2(.5, 4.2)], [Vector2(5.0, 6.8), Vector2(2.6, 2.4), Vector2(3.0, -2.0), Vector2(2.6, 2.4)],
			[Vector2(-4.35, 10.4), Vector2(-3.3, 9.6)], [Vector2(-2.4, 12.5), Vector2(-3.2, 5.5), Vector2(-4.4, -2.6), Vector2(-3.2, 5.5)],
		],
		"hens": [Vector2(3.4, -5.6), Vector2(-7.0, 7.6)],
		"sheep": [],
	},
	## Campement orc : un portail, une palissade en rond, des huttes autour du grand feu, la longue hutte au fond.
	"bivouac": {
		"houses": [],
		"forge": [Vector2(-8.3, 1.4), 105.0], "forge_model": "forge_camp",
		"fires": [Vector2(0, 4.6)],
		"props": [
			["foyer", Vector2(0, 4.6), 0.0, 1.45], ["pavillon", Vector2(.8, 15.2), 180.0, 2.7],
			["tente", Vector2(7.4, 10.8), 228.0, 1.5], ["tente", Vector2(10.4, 5.6), 264.0, 1.5], ["tente", Vector2(9.4, -.4), 298.0, 1.5], ["tente", Vector2(-7.0, 11.6), 135.0, 1.5], ["tente", Vector2(-10.6, 7.0), 103.0, 1.5],
			["tente", Vector2(6.6, 16.6), 204.0, 1.5], ["tente", Vector2(-5.4, 16.8), 157.0, 1.5], ["tente", Vector2(11.4, 13.2), 232.0, 1.5], ["tente", Vector2(-11.6, 13.0), 126.0, 1.5], ["tente", Vector2(-8.6, -6.2), 38.0, 1.5], ["tente", Vector2(9.2, -6.8), 322.0, 1.5],
			["banniere", Vector2(3.9, 12.4), 190.0, 0.3], ["banniere", Vector2(-2.5, 12.4), 170.0, 0.3], ["charrette", Vector2(6.6, -10.6), 120.0, 1.1], ["charrette_vide", Vector2(-6.6, -10.4), 250.0, 1.1],
			["bois", Vector2(-4.1, 1.0), 40.0, 0.9], ["tonneau", Vector2(5.9, 2.4), 10.0, 0.45], ["tonneau_ouvert", Vector2(6.2, 1.5), 70.0, 0.45], ["caisse", Vector2(5.5, .7), 24.0, 0.4], ["caisse_choux", Vector2(6.6, .5), 60.0, 0.4],
			["sac", Vector2(4.9, .2), 20.0, 0.3], ["sac", Vector2(5.3, -.2), 80.0, 0.3], ["panier", Vector2(-2.9, 10.6), 0.0, 0.3], ["banc", Vector2(1.9, 6.4), 42.0, 0.6], ["banc", Vector2(-2.0, 6.2), -38.0, 0.6],
			["cible", Vector2(4.6, -4.6), 200.0, 0.4], ["cible", Vector2(3.2, -5.0), 184.0, 0.4], ["seau", Vector2(1.5, 3.2), 0.0, 0.3], ["foin", Vector2(-12.6, .6), 0.0, 1.5],
		],
		"fences": [], "trees": [], "bushes": [],
		"people": [Vector2(2.6, 11.2), Vector2(-5.6, 9.4), Vector2(1.9, 2.5), Vector2(-6.1, .9)],
		"life": [
			[Vector2(-1.3, 7.3), Vector2(0, 4.6)], [Vector2(.9, -6.2), Vector2(3.4, .2), Vector2(3.9, 5.4), Vector2(3.4, .2)],
			[Vector2(2.7, 5.9), Vector2(0, 4.6)], [Vector2(-1.2, -7.6), Vector2(-2.4, 1.2), Vector2(-4.9, 4.6), Vector2(-4.4, 8.6)],
		],
		"hens": [],
		"sheep": [],
	},
	## La cour du fort une fois qu'il est à nous : le donjon à droite, le logis à gauche, le décor vient du champ de bataille.
	"cour": {
		"houses": [],
		"forge": [Vector2(-14.6, -2.6), 128.0], "forge_model": "forge_camp",
		"fires": [Vector2(5.6, 0.6)],
		"props": [
			["foyer", Vector2(5.6, 0.6), 0.0, 1.45], ["banc", Vector2(7.6, 2.1), 42.0, 0.6], ["banc", Vector2(3.5, 2.4), -38.0, 0.6], ["bois", Vector2(8.7, -1.9), 120.0, 0.9],
			["tonneau", Vector2(10.6, 1.4), 10.0, 0.45], ["tonneau_ouvert", Vector2(10.9, 0.5), 70.0, 0.45], ["caisse_choux", Vector2(10.3, -0.4), 60.0, 0.4], ["caisse", Vector2(11.2, -0.9), 24.0, 0.4],
			["cible", Vector2(-5.4, 2.0), 180.0, 0.4], ["cible", Vector2(-7.0, 2.1), 176.0, 0.4], ["banniere", Vector2(2.9, 7.0), 190.0, 0.3], ["banniere", Vector2(10.4, 5.6), 170.0, 0.3],
			["charrette", Vector2(13.4, -4.6), 75.0, 1.1], ["sac", Vector2(11.4, -3.6), 20.0, 0.3], ["sac", Vector2(11.0, -4.2), 80.0, 0.3], ["tente", Vector2(6.4, 20.5), 182.0, 1.5], ["tente", Vector2(10.4, 19.6), 200.0, 1.5],
			["panier", Vector2(9.6, 3.0), 0.0, 0.3], ["seau", Vector2(4.0, -0.6), 0.0, 0.3],
		],
		"masonry": [
			[Vector2(-8.85, 13.0), Vector2(8.7, 8.7)], [Vector2(-1.5, 5.5), Vector2(2.9, 2.9)], [Vector2(22.0, 9.0), Vector2(9.6, 5.6)],
			[Vector2(0.0, -11.3), Vector2(46.0, 1.6)], [Vector2(-7.5, -6.0), 0.5], [Vector2(7.5, -6.0), 0.5], [Vector2(-12.0, 3.0), 0.5],
		],
		"fences": [], "trees": [], "bushes": [],
		"people": [Vector2(4.5, 4.7), Vector2(9.4, 4.3), Vector2(7.5, -0.9), Vector2(-11.9, -3.4)],
		"life": [
			[Vector2(4.6, 3.1), Vector2(5.6, .6)], [Vector2(-2.0, -5.0), Vector2(-9.5, -2.0), Vector2(-4.5, -1.0), Vector2(-9.5, -2.0)],
			[Vector2(6.6, 3.1), Vector2(5.6, .6)], [Vector2(2.2, -4.5), Vector2(2.2, 4.2), Vector2(5.6, 8.0), Vector2(7.2, 15.0), Vector2(5.6, 8.0), Vector2(2.2, 4.2)],
		],
		"hens": [],
		"sheep": [],
	},
	"camp": {
		"houses": [
			["tour_fourneau", Vector2(1.6, 27.0), 180.0], ["salle_echine", Vector2(.6, 14.5), 90.0], ["hutte_cornue", Vector2(8.0, 11.8), 228.0], ["hutte_cornue", Vector2(10.4, 5.4), 265.0], ["hutte_cornue", Vector2(-7.4, 12.4), 136.0], ["hutte_cornue", Vector2(-10.6, 7.2), 100.0],
			["hutte_cornue", Vector2(-13.5, -10.5), 50.0], ["hutte_cornue", Vector2(14.2, -8.8), -50.0],
		],
		"forge": [Vector2(-8.3, 1.4), 105.0], "forge_model": "forge_orc",
		"fires": [Vector2(0, 4.6)],
		"props": [
			["porte_gueule", Vector2(0, -5.3), 180.0, 0.0], ["foyer", Vector2(0, 4.6), 0.0, 1.45], ["mat_crane", Vector2(3.7, -7.0), 190.0, 0.6], ["mat_crane", Vector2(-3.7, -7.0), 170.0, 0.6], ["mat_crane", Vector2(-3.7, 9.9), 165.0, 0.6],
			["etal_peaux", Vector2(6.9, 1.1), -72.0, 1.3], ["sechoir", Vector2(5.3, 7.9), 215.0, 0.8], ["sechoir", Vector2(-6.2, 8.6), 130.0, 0.8], ["sechoir", Vector2(-7.4, -8.2), 150.0, 0.8],
			["bois", Vector2(-4.1, 1.0), 40.0, 0.9], ["tonneau", Vector2(7.6, 8.5), 10.0, 0.45], ["tonneau_ouvert", Vector2(6.9, 8.9), 70.0, 0.45], ["caisse", Vector2(8.4, -1.3), 24.0, 0.4],
			["sac", Vector2(7.7, -1.5), 20.0, 0.3], ["sac", Vector2(-8.4, 9.6), 80.0, 0.3], ["panier", Vector2(-2.9, 11.6), 0.0, 0.3], ["banc", Vector2(1.9, 6.4), 42.0, 0.6], ["banc", Vector2(-2.0, 6.2), -38.0, 0.6],
			["cible", Vector2(5.0, -2.9), 200.0, 0.4], ["charrette_vide", Vector2(7.8, -10.4), 120.0, 1.1],
		],
		"walls": [
			[Vector2(4.6, -5.1), Vector2(7.6, -4.3)], [Vector2(7.6, -4.3), Vector2(11.8, -.8)], [Vector2(11.8, -.8), Vector2(14.3, 4.4)], [Vector2(14.3, 4.4), Vector2(13.6, 10.4)], [Vector2(13.6, 10.4), Vector2(10.4, 15.8)], [Vector2(10.4, 15.8), Vector2(5.6, 20.6)],
			[Vector2(5.6, 20.6), Vector2(-4.4, 20.6)], [Vector2(-4.4, 20.6), Vector2(-9.8, 16.4)], [Vector2(-9.8, 16.4), Vector2(-13.9, 11.2)], [Vector2(-13.9, 11.2), Vector2(-14.3, 4.6)], [Vector2(-14.3, 4.6), Vector2(-11.8, -1.2)], [Vector2(-11.8, -1.2), Vector2(-7.6, -4.3)], [Vector2(-7.6, -4.3), Vector2(-4.6, -5.1)],
		],
		"posts": [[Vector2(2.85, -5.3), 0.6], [Vector2(-2.85, -5.3), 0.6]],
		"fences": [], "trees": [], "bushes": [],
		"people": [Vector2(3.3, 7.6), Vector2(5.0, 1.9), Vector2(-2.9, 4.0), Vector2(-6.1, .9)],
		"life": [
			[Vector2(4.5, 6.6), Vector2(5.3, 7.9)], [Vector2(.9, -3.2), Vector2(3.1, 1.0), Vector2(3.3, 4.4), Vector2(3.1, 1.0)],
			[Vector2(-3.5, 7.6), Vector2(0, 4.6)], [Vector2(-1.2, -2.6), Vector2(-2.4, 1.2), Vector2(-4.9, 4.6), Vector2(-4.9, 9.4)],
		],
		"hens": [Vector2(-4.2, -10.6)],
		"sheep": [Vector2(5.6, -12.4)],
	},
	## Ramelune, chez les elfes : une clairière ronde, la source au milieu, l'arbre-cœur au fond, des maisons qui ont poussé.
	"clairiere": {
		"houses": [
			["arbre_coeur", Vector2(0, 21.5), 180.0], ["halle_feuille", Vector2(11.4, 9.6), 154.0], ["maison_bourgeon", Vector2(-9.4, 11.8), 129.0],
			["maison_bourgeon", Vector2(-13.8, 4.6), 92.0], ["maison_bourgeon", Vector2(11.6, -1.2), -76.0], ["maison_bourgeon", Vector2(-12.4, -9.6), 50.0], ["maison_bourgeon", Vector2(13.6, -11.0), -50.0],
			["maison_bourgeon", Vector2(-11.0, 20.5), 148.0],
		],
		"forge": [Vector2(-8.3, 1.4), 105.0], "forge_model": "forge_elfe",
		"props": [
			["portail_tresse", Vector2(0, -5.6), 180.0, 0.0], ["source_elfe", Vector2(0, 4.2), 10.0, 1.45], ["etal_elfe", Vector2(6.0, 1.7), -96.0, 1.4],
			["lampe_fleur", Vector2(2.6, -2.6), -60.0, 0.25], ["lampe_fleur", Vector2(-4.2, -1.2), 60.0, 0.25], ["lampe_fleur", Vector2(4.6, 5.6), -100.0, 0.25], ["lampe_fleur", Vector2(-4.5, 7.2), 110.0, 0.25],
			["lampe_fleur", Vector2(2.3, 13.8), -150.0, 0.25], ["lampe_fleur", Vector2(-2.3, 13.8), 150.0, 0.25], ["lampe_fleur", Vector2(1.9, -11.0), -40.0, 0.25],
			["borne_elfe", Vector2(-2.6, -9.4), 0.0, 0.5], ["borne_elfe", Vector2(3.5, 11.2), 40.0, 0.5], ["banc_elfe", Vector2(-3.7, 10.3), 130.0, 0.6], ["banc_elfe", Vector2(2.9, 8.0), 215.0, 0.6],
			["cible", Vector2(6.3, 12.9), 205.0, 0.4], ["cible", Vector2(5.1, 13.6), 192.0, 0.4], ["banniere", Vector2(4.7, 10.2), 205.0, 0.3],
			["panier", Vector2(5.5, 3.9), 0.0, 0.3], ["panier_pommes", Vector2(5.3, -.4), 0.0, 0.35], ["sac", Vector2(-6.3, 3.6), 20.0, 0.3], ["panier", Vector2(-6.6, 8.8), 0.0, 0.3], ["tonneau_ouvert", Vector2(-6.4, -.9), 30.0, 0.45],
		],
		"posts": [[Vector2(2.85, -5.6), 0.75], [Vector2(-2.85, -5.6), 0.75]],
		"fence_model": "haie_tressee",
		"fences": [
			[Vector2(3.9, -5.5), Vector2(8.9, -4.6)], [Vector2(-3.9, -5.5), Vector2(-8.9, -4.6)], [Vector2(-6.2, 15.4), Vector2(-3.6, 16.6)], [Vector2(6.2, 15.6), Vector2(3.6, 16.6)], [Vector2(-10.4, 7.6), Vector2(-7.9, 7.7)],
		],
		"trees": [], "bushes": [],
		"people": [Vector2(3.9, 9.3), Vector2(4.3, 1.5), Vector2(-2.6, 9.2), Vector2(-6.1, .9)],
		"life": [
			[Vector2(-1.3, 6.0), Vector2(0, 4.2)], [Vector2(.3, -3.4), Vector2(3.0, .8), Vector2(3.1, 4.6), Vector2(3.0, .8)],
			[Vector2(-3.9, 8.6), Vector2(-2.6, 9.2)], [Vector2(-1.2, -3.0), Vector2(-2.9, 1.2), Vector2(-3.0, 6.0), Vector2(-1.2, 11.6), Vector2(-3.1, 6.0), Vector2(-2.9, 1.2)],
		],
		"hens": [],
		"sheep": [],
	},
	## Tournecoque, chez les gnomes : les deux ammonites, la fontaine-bénitier, la tour-vis, puis le Grand Nautile au fond.
	"spirale": {
		"houses": [
			["grand_nautile", Vector2(.9, 20.6), 180.0], ["tour_vis", Vector2(10.4, 12.0), 215.0], ["maison_volute", Vector2(-9.6, 12.2), 128.0],
			["maison_toupie", Vector2(-14.4, 4.4), 95.0], ["maison_volute_b", Vector2(12.8, 2.4), -72.0], ["maison_volute_c", Vector2(-11.4, -8.4), 62.0], ["maison_volute", Vector2(12.9, -9.6), -58.0],
		],
		"forge": [Vector2(-8.3, 1.4), 105.0], "forge_model": "forge_gnome",
		"props": [
			["porte_cornes", Vector2(0, -5.6), 180.0, 0.0], ["source_gnome", Vector2(0, 4.6), 10.0, 1.5], ["etal_gnome", Vector2(6.9, 2.0), -96.0, 1.5],
			["lampe_bocal", Vector2(2.7, -2.9), -60.0, 0.3], ["lampe_bocal", Vector2(-4.4, -1.6), 60.0, 0.3], ["lampe_bocal", Vector2(6.0, 5.4), -100.0, 0.3], ["lampe_bocal", Vector2(-4.9, 6.4), 100.0, 0.3],
			["lampe_bocal", Vector2(4.4, 13.0), -150.0, 0.3], ["lampe_bocal", Vector2(-2.9, 13.2), 150.0, 0.3], ["lampe_bocal", Vector2(2.2, -11.0), -40.0, 0.3],
			["mat_moulinet", Vector2(-5.2, -8.3), 165.0, 0.3], ["mat_moulinet", Vector2(5.4, -7.9), 195.0, 0.3], ["mat_moulinet", Vector2(-5.9, 9.9), 150.0, 0.3], ["mat_moulinet", Vector2(6.9, 10.2), 205.0, 0.3], ["mat_moulinet", Vector2(-8.4, -3.4), 140.0, 0.3],
			["borne_gnome", Vector2(-3.0, -11.6), 170.0, 0.6], ["borne_gnome", Vector2(-4.5, 11.9), 200.0, 0.6], ["banc_gnome", Vector2(-3.2, 9.9), 150.0, 0.7], ["banc_gnome", Vector2(2.9, 9.4), 205.0, 0.7],
			["coquille_vide", Vector2(8.4, -3.3), 40.0, 1.4], ["coquille_vide", Vector2(-7.2, 17.6), 250.0, 1.4],
			["cible", Vector2(7.2, 14.9), 205.0, 0.4], ["cible", Vector2(6.0, 15.6), 192.0, 0.4], ["banniere", Vector2(5.3, 10.9), 205.0, 0.3],
			["tonneau", Vector2(6.3, 4.1), 0.0, 0.45], ["panier_pommes", Vector2(5.6, .2), 40.0, 0.35], ["tonneau_ouvert", Vector2(-6.4, -1.1), 30.0, 0.45], ["sac", Vector2(-6.2, 3.9), 20.0, 0.3], ["caisse_choux", Vector2(6.1, -.3), 24.0, 0.4], ["charrette_vide", Vector2(-5.6, -3.4), 65.0, 1.1],
		],
		"posts": [[Vector2(3.4, -5.0), 0.45], [Vector2(-3.4, -5.0), 0.45], [Vector2(4.4, -5.6), 1.3], [Vector2(-4.4, -5.6), 1.3]],
		"fence_model": "muret_peigne",
		"fences": [
			[Vector2(6.0, -5.7), Vector2(9.6, -5.5)], [Vector2(-6.0, -5.7), Vector2(-9.0, -5.9)], [Vector2(-10.8, 7.8), Vector2(-8.2, 7.9)], [Vector2(8.6, 5.9), Vector2(9.4, 8.4)],
		],
		"trees": [], "bushes": [],
		"people": [Vector2(4.6, 9.2), Vector2(5.0, 1.7), Vector2(-2.2, 8.9), Vector2(-6.1, .9)],
		"life": [
			[Vector2(-1.9, 6.4), Vector2(0, 4.6)], [Vector2(.3, -3.4), Vector2(3.1, .6), Vector2(3.4, 4.6), Vector2(3.1, .6)],
			[Vector2(-3.1, 8.4), Vector2(-2.2, 8.9)], [Vector2(-1.2, -3.0), Vector2(-2.9, 1.2), Vector2(-3.1, 6.0), Vector2(-1.2, 12.2), Vector2(-3.1, 6.0), Vector2(-2.9, 1.2)],
		],
		"hens": [Vector2(-3.4, -4.6)],
		"sheep": [],
	},
	## Mille-Veilles, chez les morts-vivants : les deux mains de cire, la vasque aux bougies, le long cierge, puis la Mère-Veille au fond.
	"peage": {
		"houses": [
			["grand_pont", Vector2(0, 20.5), 180.0], ["tour_vigie", Vector2(9.0, 7.9), 218.0], ["maison_coque", Vector2(-10.8, 11.4), 136.0],
			["maison_debout", Vector2(-13.2, 3.4), 96.0], ["maison_champi", Vector2(13.4, 2.6), -84.0], ["maison_double", Vector2(-11.6, -8.4), 52.0], ["maison_coque", Vector2(12.4, -7.6), -62.0],
			["maison_champi", Vector2(-17.6, 17.6), 140.0], ["maison_debout", Vector2(18.0, 20.4), 215.0],
		],
		"forge": [Vector2(-8.3, .6), 105.0], "forge_model": "forge_epave",
		"brook": [Vector2(.2, 17.5), Vector2(8.0, 12.8)],
		"props": [
			["porte_goulue", Vector2(0, -6.4), 180.0, 0.0], ["vivier_troll", Vector2(0, 4.6), 180.0, 2.2], ["etal_barque", Vector2(7.1, 2.0), -96.0, 1.7],
			["lampe_champi", Vector2(3.0, -2.5), 200.0, 0.3], ["lampe_champi", Vector2(-4.6, -1.8), -30.0, 0.3], ["lampe_champi", Vector2(5.4, 6.6), 190.0, 0.3], ["lampe_champi", Vector2(-5.1, 6.4), 0.0, 0.3], ["lampe_champi", Vector2(2.6, -12.0), 180.0, 0.3],
			["lampe_champi", Vector2(-2.9, 15.6), 180.0, 0.3], ["borne_ancre", Vector2(-3.2, -12.4), 180.0, 0.6], ["borne_ancre", Vector2(3.4, 10.0), 190.0, 0.6],
			["sechoir_poisson", Vector2(-6.2, 14.9), 30.0, 1.5], ["sechoir_poisson", Vector2(8.3, -2.6), -66.0, 1.5], ["banc_epave", Vector2(-4.4, 10.4), 150.0, 0.8], ["banc_epave", Vector2(2.4, 8.9), 200.0, 0.8],
			["butin_peage", Vector2(5.9, -7.6), 200.0, 1.3], ["butin_peage", Vector2(-6.6, -4.2), 150.0, 1.3], ["bosquet_champi", Vector2(-15.2, -2.6), 60.0, 1.9], ["bosquet_champi", Vector2(6.3, 16.6), 200.0, 1.9], ["bosquet_champi", Vector2(13.8, 8.6), 120.0, 1.9],
			["tonneau", Vector2(-7.0, 7.0), 0.0, 0.45], ["tonneau_ouvert", Vector2(-7.7, 7.5), 30.0, 0.45], ["cible", Vector2(6.6, 10.0), 205.0, 0.4], ["banniere_troll", Vector2(4.6, 8.4), 200.0, 0.3], ["banniere_troll", Vector2(-6.0, -7.4), 190.0, 0.3], ["banniere_troll", Vector2(-3.8, 13.0), 180.0, 0.3],
			["sac", Vector2(-6.2, 3.9), 20.0, 0.3], ["sac", Vector2(6.3, 4.6), 60.0, 0.3], ["caisse", Vector2(6.1, -.5), 24.0, 0.4],
		],
		"posts": [[Vector2(3.35, -6.4), 1.1], [Vector2(-3.35, -6.4), 1.1], [Vector2(5.1, -6.9), 0.5], [Vector2(-5.1, -6.9), 0.5], [Vector2(1.6, 15.3), 2.0], [Vector2(5.0, 13.2), 1.8], [Vector2(8.6, 12.7), 1.8], [Vector2(12.0, 12.9), 1.8], [Vector2(-.1, 17.4), 1.9]],
		"fence_model": "muret_galets",
		"fences": [
			[Vector2(5.6, -6.0), Vector2(9.6, -5.2)], [Vector2(-5.6, -6.0), Vector2(-8.8, -5.6)], [Vector2(-10.6, 6.2), Vector2(-9.0, 8.0)], [Vector2(10.6, 10.2), Vector2(4.6, 10.6)],
		],
		"trees": [["chene_b", Vector2(-19.5, 9.5), 0.8], ["chene_b", Vector2(19.0, -2.0), 0.85]], "bushes": [],
		"people": [Vector2(4.0, 7.4), Vector2(5.1, 1.7), Vector2(-3.4, 9.6), Vector2(-6.1, .1)],
		"life": [
			[Vector2(-2.9, 6.8), Vector2(0, 4.6)], [Vector2(.3, -3.4), Vector2(3.3, .6), Vector2(3.9, 4.6), Vector2(3.3, .6)],
			[Vector2(-4.3, 9.1), Vector2(-3.4, 9.6)], [Vector2(-1.2, -3.0), Vector2(-3.2, 1.2), Vector2(-3.5, 5.4), Vector2(-1.8, 12.0), Vector2(-3.5, 5.4), Vector2(-3.2, 1.2)],
		],
		"hens": [Vector2(3.6, -4.6), Vector2(-6.6, 9.0)],
		"sheep": [],
	},
	"potiers": {
		"houses": [
			["grand_four", Vector2(0, 21.0), 180.0], ["tour_pots", Vector2(9.8, 13.6), 218.0], ["maison_jarre", Vector2(-10.8, 12.0), 130.0],
			["maison_bol", Vector2(-14.0, 3.0), 96.0], ["maison_jarre_b", Vector2(12.0, 4.6), -84.0], ["maison_couchee", Vector2(-11.0, -8.8), 52.0], ["maison_pile", Vector2(12.4, -7.6), -60.0],
			["maison_jarre_b", Vector2(-15.6, 20.0), 140.0], ["maison_jarre", Vector2(15.8, 20.6), 215.0],
		],
		"forge": [Vector2(-8.3, 1.4), 105.0], "forge_model": "forge_jarre",
		"props": [
			["porte_taureau", Vector2(0, -6.4), 180.0, 0.0], ["bassin_jarre", Vector2(0, 4.6), 10.0, 2.1], ["etal_jarre", Vector2(7.1, 2.0), -96.0, 1.6],
			["lampe_percee", Vector2(3.0, -2.5), 200.0, 0.3], ["lampe_percee", Vector2(-4.6, -1.8), -30.0, 0.3], ["lampe_percee", Vector2(6.2, 6.2), 190.0, 0.3], ["lampe_percee", Vector2(-5.1, 6.4), 0.0, 0.3],
			["lampe_percee", Vector2(2.6, -12.0), 180.0, 0.3], ["borne_corne", Vector2(-3.0, -12.4), 170.0, 0.6], ["borne_corne", Vector2(4.2, 12.6), 190.0, 0.6], ["borne_corne", Vector2(-4.2, 12.6), 170.0, 0.6],
			["tour_potier", Vector2(-4.9, 10.2), 130.0, 1.1], ["sechoir_jarres", Vector2(-7.4, 15.2), 125.0, 1.5], ["sechoir_jarres", Vector2(8.3, -2.6), -66.0, 1.5], ["banc_jarre", Vector2(-3.4, 8.9), 150.0, 0.7], ["banc_jarre", Vector2(3.1, 9.7), 205.0, 0.7],
			["pile_pots", Vector2(-7.1, -4.0), 30.0, 1.3], ["pile_pots", Vector2(6.9, 11.0), 90.0, 1.3], ["pile_pots", Vector2(6.0, -9.4), 0.0, 1.3], ["foin", Vector2(-7.5, 7.2), 0.0, 1.5], ["bois", Vector2(5.6, 15.4), 60.0, 0.9],
			["cible", Vector2(7.6, 15.9), 205.0, 0.4], ["cible", Vector2(6.6, 16.6), 192.0, 0.4], ["banniere_taureau", Vector2(5.4, 9.2), 205.0, 0.3], ["banniere_taureau", Vector2(-6.6, -7.6), 190.0, 0.3],
			["sac", Vector2(-6.2, 3.9), 20.0, 0.3], ["sac", Vector2(6.3, 4.3), 60.0, 0.3], ["caisse", Vector2(6.1, -.5), 24.0, 0.4],
		],
		"posts": [[Vector2(3.3, -6.4), 1.3], [Vector2(-3.3, -6.4), 1.3], [Vector2(4.4, -7.3), 0.7], [Vector2(-4.4, -7.3), 0.7]],
		"fence_model": "muret_tessons",
		"fences": [
			[Vector2(4.9, -6.0), Vector2(9.2, -5.2)], [Vector2(-4.9, -6.0), Vector2(-8.6, -5.6)], [Vector2(-11.6, 7.4), Vector2(-9.4, 8.0)], [Vector2(8.9, 7.9), Vector2(9.4, 10.6)], [Vector2(-9.4, 17.0), Vector2(-7.0, 19.4)],
		],
		"trees": [["chene_b", Vector2(-17.5, 9.5), 0.8], ["chene_b", Vector2(17.6, 10.5), 0.85], ["chene_b", Vector2(17.5, -2.0), 0.8]], "bushes": [],
		"people": [Vector2(4.4, 8.0), Vector2(5.1, 1.7), Vector2(-2.3, 8.3), Vector2(-6.1, .9)],
		"life": [
			[Vector2(-2.5, 6.6), Vector2(0, 4.6)], [Vector2(.3, -3.4), Vector2(3.3, .6), Vector2(3.9, 4.6), Vector2(3.3, .6)],
			[Vector2(-3.2, 7.5), Vector2(-2.3, 8.3)], [Vector2(-1.2, -3.0), Vector2(-3.0, 1.2), Vector2(-3.4, 5.4), Vector2(-.6, 12.0), Vector2(-3.4, 5.4), Vector2(-3.0, 1.2)],
		],
		"hens": [Vector2(3.6, -4.6), Vector2(-6.6, 9.0)],
		"sheep": [],
	},
	"veillee": {
		"houses": [
			["mere_veille", Vector2(0, 22.6), 180.0], ["tour_cierge", Vector2(10.6, 13.0), 218.0], ["maison_torse", Vector2(-10.2, 12.4), 134.0],
			["maison_cierge", Vector2(-14.2, 4.2), 96.0], ["maison_eteinte", Vector2(12.0, 3.2), -80.0], ["maison_cierge_b", Vector2(-11.2, -8.6), 58.0], ["maison_cierge", Vector2(12.4, -9.4), -56.0],
			["maison_cierge_b", Vector2(-15.4, 20.0), 140.0], ["maison_torse", Vector2(15.8, 21.0), 215.0],
		],
		"forge": [Vector2(-8.3, 1.4), 105.0], "forge_model": "forge_veille",
		"props": [
			["porte_mains", Vector2(0, -5.6), 180.0, 0.0], ["bassin_veille", Vector2(0, 4.6), 10.0, 1.7], ["etal_veille", Vector2(6.9, 2.0), -96.0, 1.5],
			["lampe_veille", Vector2(2.8, -2.7), -60.0, 0.3], ["lampe_veille", Vector2(-4.4, -1.6), 60.0, 0.3], ["lampe_veille", Vector2(6.0, 5.6), -100.0, 0.3], ["lampe_veille", Vector2(-4.9, 6.4), 100.0, 0.3],
			["lampe_veille", Vector2(3.4, 13.0), -150.0, 0.3], ["lampe_veille", Vector2(-3.4, 13.0), 150.0, 0.3], ["lampe_veille", Vector2(2.4, -11.0), -40.0, 0.3],
			["arbre_bougies", Vector2(-7.9, -5.4), 20.0, 0.5], ["arbre_bougies", Vector2(7.6, -6.6), 190.0, 0.5], ["arbre_bougies", Vector2(-6.9, 15.4), 110.0, 0.5],
			["borne_veille", Vector2(-3.0, -11.6), 170.0, 0.6], ["borne_veille", Vector2(-4.5, 11.3), 200.0, 0.6], ["borne_veille", Vector2(4.4, 11.0), 165.0, 0.6], ["banc_veille", Vector2(-3.3, 9.7), 150.0, 0.7], ["banc_veille", Vector2(2.9, 9.4), 205.0, 0.7],
			["cercueil", Vector2(9.1, -.9), -75.0, 0.8], ["cercueil", Vector2(-7.9, 6.9), 118.0, 0.8], ["cercueil", Vector2(7.6, 10.7), 210.0, 0.8],
			["tas_bougies", Vector2(-6.1, -4.1), 30.0, 0.9], ["tas_bougies", Vector2(5.9, 16.2), 90.0, 0.9], ["tas_bougies", Vector2(-5.6, 17.4), 200.0, 0.9], ["tas_bougies", Vector2(4.9, -8.9), 0.0, 0.9],
			["cible", Vector2(7.2, 14.9), 205.0, 0.4], ["cible", Vector2(6.0, 15.4), 192.0, 0.4], ["banniere_veille", Vector2(5.3, 9.9), 205.0, 0.3],
			["tonneau", Vector2(6.3, 4.1), 0.0, 0.45], ["tonneau_ouvert", Vector2(-6.4, -1.1), 30.0, 0.45], ["sac", Vector2(-6.2, 3.9), 20.0, 0.3], ["caisse", Vector2(6.1, -.3), 24.0, 0.4],
		],
		"posts": [[Vector2(4.1, -5.6), 1.2], [Vector2(-4.1, -5.6), 1.2], [Vector2(5.6, -6.3), 0.7], [Vector2(-5.6, -6.3), 0.7]],
		"fence_model": "grille_veille",
		"fences": [
			[Vector2(6.4, -5.3), Vector2(10.2, -5.0)], [Vector2(-6.3, -5.9), Vector2(-9.0, -6.2)], [Vector2(-11.4, 8.0), Vector2(-8.9, 8.1)], [Vector2(8.6, 6.6), Vector2(9.2, 9.2)], [Vector2(-8.9, 17.0), Vector2(-7.0, 20.0)],
		],
		"trees": [], "bushes": [],
		"people": [Vector2(4.6, 8.6), Vector2(5.0, 1.7), Vector2(-2.2, 8.7), Vector2(-6.1, .9)],
		"life": [
			[Vector2(-2.1, 6.4), Vector2(0, 4.6)], [Vector2(.3, -3.4), Vector2(3.1, .6), Vector2(3.5, 4.6), Vector2(3.1, .6)],
			[Vector2(-3.1, 8.2), Vector2(-2.2, 8.7)], [Vector2(-1.2, -3.0), Vector2(-2.9, 1.2), Vector2(-3.1, 6.0), Vector2(-1.2, 12.0), Vector2(-3.1, 6.0), Vector2(-2.9, 1.2)],
		],
		"hens": [],
		"sheep": [],
	},
	## Sonnebraise, chez les nains : le torque de bronze, la fontaine chaude, puis le Grand Bourdon au bout du parvis.
	"orgues": {
		"houses": [
			["grand_bourdon", Vector2(0, 22.5), 180.0], ["halle_orgue", Vector2(11.6, 10.0), 152.0], ["maison_cloche", Vector2(-9.9, 12.6), 132.0],
			["maison_cloche", Vector2(-14.6, 4.8), 92.0], ["maison_cloche", Vector2(12.2, -.8), -78.0], ["maison_cloche", Vector2(-12.6, -9.6), 50.0], ["maison_cloche", Vector2(13.8, -11.4), -50.0],
		],
		"forge": [Vector2(-8.3, 1.4), 105.0], "forge_model": "forge_nain",
		"props": [
			["porte_torque", Vector2(0, -5.6), 180.0, 0.0], ["source_nain", Vector2(0, 4.2), 10.0, 1.3], ["etal_nain", Vector2(6.0, 1.9), -96.0, 1.4],
			["lampe_creuset", Vector2(2.9, -2.4), -60.0, 0.3], ["lampe_creuset", Vector2(-4.3, -1.4), 60.0, 0.3], ["lampe_creuset", Vector2(4.6, 5.6), -100.0, 0.3], ["lampe_creuset", Vector2(-4.5, 7.2), 110.0, 0.3],
			["lampe_creuset", Vector2(2.6, 12.6), -150.0, 0.3], ["lampe_creuset", Vector2(-2.6, 12.6), 150.0, 0.3], ["lampe_creuset", Vector2(2.0, -11.0), -40.0, 0.3],
			["borne_nain", Vector2(-2.6, -9.4), 0.0, 0.6], ["borne_nain", Vector2(3.9, 10.9), 40.0, 0.6], ["banc_nain", Vector2(-3.9, 10.1), 130.0, 0.7], ["banc_nain", Vector2(3.1, 7.9), 215.0, 0.7],
			["rigole", Vector2(-1.35, 15.6), 0.0, 0.0], ["rigole", Vector2(1.35, 15.6), 0.0, 0.0], ["orgues", Vector2(7.6, 17.6), 30.0, 1.9], ["orgues", Vector2(-9.0, 18.6), 170.0, 1.9], ["orgues", Vector2(-7.9, -6.4), 60.0, 1.9],
			["cible", Vector2(6.1, 13.7), 205.0, 0.4], ["cible", Vector2(4.9, 14.2), 192.0, 0.4], ["banniere", Vector2(4.9, 11.0), 205.0, 0.3],
			["tonneau", Vector2(5.4, 4.0), 0.0, 0.45], ["tonneau", Vector2(6.1, 4.3), 40.0, 0.45], ["tonneau_ouvert", Vector2(-6.4, -1.1), 30.0, 0.45], ["sac", Vector2(-6.2, 3.9), 20.0, 0.3], ["caisse", Vector2(5.3, -.4), 24.0, 0.4], ["charrette", Vector2(-5.3, -3.0), 65.0, 1.1],
		],
		"posts": [[Vector2(3.0, -5.6), 0.55], [Vector2(-3.0, -5.6), 0.55], [Vector2(4.5, -5.5), 1.3], [Vector2(-4.5, -5.5), 1.3]],
		"fence_model": "muret_orgue",
		"fences": [
			[Vector2(6.0, -5.5), Vector2(10.0, -4.7)], [Vector2(-6.0, -5.5), Vector2(-10.0, -4.7)], [Vector2(-10.8, 7.8), Vector2(-8.2, 7.9)],
		],
		"trees": [], "bushes": [],
		"people": [Vector2(3.9, 9.3), Vector2(4.3, 1.6), Vector2(-2.6, 9.0), Vector2(-6.1, .9)],
		"life": [
			[Vector2(-1.6, 6.3), Vector2(0, 4.2)], [Vector2(.3, -3.4), Vector2(3.0, .8), Vector2(3.1, 4.6), Vector2(3.0, .8)],
			[Vector2(-3.9, 8.4), Vector2(-2.6, 9.0)], [Vector2(-1.2, -3.0), Vector2(-2.9, 1.2), Vector2(-3.0, 6.0), Vector2(-1.2, 11.6), Vector2(-3.1, 6.0), Vector2(-2.9, 1.2)],
		],
		"hens": [Vector2(-3.4, -4.6)],
		"sheep": [],
	},
	## Une rue, un ruisseau qu'on passe à gué, un vieux pont de pierre.
	"gue": {
		"houses": [
			["maison_e", Vector2(10.4, -4.0), -86.0], ["maison_c", Vector2(8.4, -14.6), -76.0], ["maison_b", Vector2(-9.6, -7.2), 88.0], ["maison_d", Vector2(-7.2, 13.4), 158.0],
			["maison_a", Vector2(5.8, 19.2), 184.0], ["maison_c", Vector2(14.0, 15.8), 220.0], ["maison_c", Vector2(-15.5, 12.0), 140.0], ["grange", Vector2(-9.5, -20.0), 50.0],
		],
		"forge": [Vector2(-8.4, 2.0), 100.0],
		"bridge": [Vector2(6.0, 6.0), 90.0],
		"props": [
			["puits", Vector2(-4.2, -2.6), 20.0, 1.5], ["reverbere", Vector2(-2.6, -6.2), 120.0, 0.3], ["reverbere", Vector2(3.4, 10.2), 240.0, 0.3], ["reverbere", Vector2(2.4, -.2), 200.0, 0.3], ["etal", Vector2(4.7, -7.9), -90.0, 1.2], ["charrette_vide", Vector2(-4.9, -9.6), 86.0, 1.1],
			["banniere", Vector2(2.7, 11.9), 190.0, 0.3], ["cible", Vector2(2.9, 13.6), 185.0, 0.4], ["cible", Vector2(1.6, 13.9), 175.0, 0.4],
			["tonneau", Vector2(6.0, -5.6), 10.0, 0.45], ["tonneau", Vector2(6.1, -4.8), 50.0, 0.45], ["caisse_choux", Vector2(3.6, -9.4), 24.0, 0.4], ["panier_pommes", Vector2(3.2, -8.5), 0.0, 0.35],
			["caisse", Vector2(5.2, -10.0), 15.0, 0.4], ["sac", Vector2(5.9, -9.2), 20.0, 0.3], ["bois", Vector2(-6.2, -4.3), 90.0, 0.9], ["banc", Vector2(-5.0, 9.7), 158.0, 0.6],
			["panier", Vector2(-3.9, 10.1), 0.0, 0.3], ["seau", Vector2(-2.4, -2.9), 0.0, 0.3], ["seau", Vector2(-3.0, 8.3), 40.0, 0.3], ["foin", Vector2(9.0, 11.6), 0.0, 1.5],
			["foin", Vector2(-3.8, -15.4), 0.0, 1.5], ["tonneau_ouvert", Vector2(-6.0, .0), 30.0, 0.45], ["echelle", Vector2(-6.3, -9.0), 88.0, 0.0], ["caisse", Vector2(7.0, .1), 64.0, 0.4],
		],
		"stones": [[Vector2(-3.9, 4.4), .28], [Vector2(-4.4, 7.4), .34], [Vector2(2.3, 4.6), .30], [Vector2(2.9, 7.7), .25], [Vector2(-7.6, 5.0), .4], [Vector2(-9.0, 8.6), .5], [Vector2(10.5, 7.5), .45], [Vector2(11.4, 3.6), .35], [Vector2(-.2, 4.1), .12], [Vector2(.6, 7.9), .13]],
		"fences": [
			[Vector2(-5.4, 8.9), Vector2(-9.4, 9.6)], [Vector2(1.2, 15.0), Vector2(-.1, 18.0)], [Vector2(8.3, 8.9), Vector2(12.6, 8.2)], [Vector2(3.0, -12.0), Vector2(4.6, -12.8)],
			[Vector2(2.2, -17.0), Vector2(5.0, -17.4)], [Vector2(-6.2, -14.6), Vector2(-3.0, -13.2)],
		],
		"trees": [], "bushes": [],
		"people": [Vector2(1.5, 10.8), Vector2(5.05, -6.2), Vector2(-4.1, 9.2), Vector2(-6.4, 2.7)],
		"life": [
			[Vector2(-2.6, -3.7), Vector2(-4.2, -2.6)], [Vector2(.4, 9.6), Vector2(-.9, 3.0), Vector2(-.6, -5.0), Vector2(-.9, 3.0)],
			[Vector2(-3.4, 10.6), Vector2(-4.1, 9.2)], [Vector2(1.4, -12.0), Vector2(1.6, -5.0), Vector2(3.8, -2.6), Vector2(1.6, -5.0)],
		],
		"hens": [Vector2(3.0, -11.0), Vector2(-6.0, -12.2)],
		"sheep": [Vector2(9.8, 10.2)],
	},
	## Un hameau de landes autour d'une pierre levée, avec un enclos à moutons et une tour en ruine.
	"hauts": {
		"houses": [
			["maison_b", Vector2(10.4, -2.2), -82.0], ["maison_c", Vector2(6.2, 10.4), 205.0], ["maison_a", Vector2(-4.9, 16.0), 168.0], ["maison_c", Vector2(-12.0, 7.4), 110.0],
			["grange", Vector2(-13.2, -4.0), 84.0], ["maison_c", Vector2(9.6, -14.8), -50.0],
		],
		"forge": [Vector2(-6.8, -11.2), 60.0],
		"props": [
			["puits", Vector2(5.0, -5.6), 40.0, 1.5], ["reverbere", Vector2(2.8, -3.2), 220.0, 0.3], ["reverbere", Vector2(-5.4, 6.4), 130.0, 0.3], ["reverbere", Vector2(4.4, 5.2), 230.0, 0.3], ["etal", Vector2(5.2, 1.2), -120.0, 1.2], ["banniere", Vector2(3.5, 7.2), 205.0, 0.3], ["cible", Vector2(-2.3, 11.6), 172.0, 0.4],
			["cible", Vector2(-3.6, 11.9), 180.0, 0.4], ["tonneau", Vector2(7.1, -.6), 0.0, 0.45], ["tonneau_ouvert", Vector2(7.1, .4), 50.0, 0.45], ["caisse_choux", Vector2(3.6, .0), 24.0, 0.4],
			["panier_pommes", Vector2(3.3, .9), 0.0, 0.35], ["bois", Vector2(7.0, -3.4), -82.0, 0.9], ["bois", Vector2(-8.2, 8.6), 20.0, 0.9], ["banc", Vector2(-8.3, 5.6), 110.0, 0.6],
			["foin", Vector2(-8.4, -6.9), 0.0, 1.5], ["charrette", Vector2(3.9, -11.0), 250.0, 1.1], ["seau", Vector2(3.4, -5.0), 0.0, 0.3], ["sac", Vector2(-9.3, -2.8), 20.0, 0.3],
			["ruine_d", Vector2(12.6, 14.6), 150.0, 1.6], ["ruine_a", Vector2(16.6, 14.0), 220.0, 1.6], ["ruine_c", Vector2(10.9, 18.2), 75.0, 1.6], ["eboulis", Vector2(11.2, 12.6), 40.0, 0.0], ["eboulis", Vector2(14.4, 12.0), 130.0, 0.0],
		],
		"stones": [[Vector2(.9, 3.4), 2.0], [Vector2(-.9, 4.6), .5], [Vector2(2.6, 4.9), .4], [Vector2(-9.0, 12.6), 1.1], [Vector2(3.4, -15.5), 1.2], [Vector2(-3.6, -15.0), .9], [Vector2(15.0, 5.0), 1.5], [Vector2(-16.0, 13.0), 1.6], [Vector2(1.5, 19.0), 1.1]],
		"fences": [[Vector2(-8.9, -1.7), Vector2(-4.4, -1.4)], [Vector2(-4.4, -1.4), Vector2(-4.7, 2.5)], [Vector2(-4.7, 2.5), Vector2(-9.2, 2.9)], [Vector2(-9.2, 2.9), Vector2(-8.9, -1.7)], [Vector2(2.3, 14.0), Vector2(5.4, 15.2)]],
		"trees": [], "bushes": [],
		"people": [Vector2(2.5, 6.9), Vector2(4.7, 2.8), Vector2(-7.1, 4.6), Vector2(-5.7, -9.4)],
		"life": [
			[Vector2(3.6, -6.9), Vector2(5.0, -5.6)], [Vector2(-3.6, 3.0), Vector2(-3.3, -3.0), Vector2(-.8, -6.5), Vector2(-3.3, -3.0)],
			[Vector2(-7.9, 4.3), Vector2(-7.1, 4.6)], [Vector2(1.0, 12.0), Vector2(-1.9, 7.0), Vector2(-2.3, .5), Vector2(-1.9, 7.0)],
		],
		"hens": [Vector2(-3.6, 9.4), Vector2(6.2, -9.2)],
		"sheep": [Vector2(-6.9, .7)],
	},
}


static var night: bool = false          ## il fait nuit sur la carte
static var camp_hour: String = "soir"   ## lumière du campement de la troupe


## Description complète d'un village : plan, réglages, positions déjà retournées si le village est en miroir.
static func of(village: String) -> Dictionary:
	var v: Dictionary = VILLAGES.get(village, VILLAGES["Orée"])
	var p: Dictionary = PLANS[v["plan"]].duplicate(true)
	p.merge(v.duplicate(true))
	if village == "Campement" or village == "Fort":
		p["hour"] = camp_hour
	elif night:
		p["hour"] = "nuit"
	var swap: Dictionary = v.get("swap", {})
	for h: Array in p["houses"]:
		h[0] = swap.get(h[0], h[0])
	if v["mirror"] < 0.0:
		p = _flip(p)
	if v.has("heart"):
		for k: String in ["forge", "fires", "props", "masonry", "people", "life"]:
			_shift(p[k], v["heart"], k in ["props", "masonry"])
	return p


## Déplace tout un plan. Dans une liste d'objets, seule la première position compte : la suivante est une taille.
static func _shift(list: Array, by: Vector2, once: bool) -> void:
	for i in list.size():
		if list[i] is Array:
			_shift(list[i], by, once)
		elif list[i] is Vector2:
			list[i] += by
			if once:
				return


## Retourne toutes les positions (x devient -x) et les angles.
static func _flip(value: Variant, key := "") -> Variant:
	if value is Vector2:
		return Vector2(-value.x, value.y)
	if value is Dictionary:
		for k: String in value:
			if k != "swap":
				value[k] = _flip(value[k], k)
	elif value is Array:
		for i in value.size():
			if value[i] is float and i == value.find(value[i]) and ((key in ["houses", "props"] and i == 2) or (key in ["forge", "bridge"] and i == 1)):
				value[i] = -value[i]
			else:
				value[i] = _flip(value[i], key)
	return value
