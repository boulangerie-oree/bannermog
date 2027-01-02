class_name VillageVisit
extends Node3D
## Un village visité à pied : on marche jusqu'au recruteur, au marchand ou au forgeron
## et on leur parle. Chacun visite de son côté ; les achats sont ceux de la carte.

const WALK: float = 3.2
const RUN: float = 5.6
const LIMIT: float = 17.0
const TALK: float = 2.4
## Qui, ce qu'il dit, ce qu'on peut faire avec lui.
const PEOPLE: Array = [
	{"name": "Le recruteur", "model": "", "tint": "2450a2", "line": "Des bras, j'en ai. Des vétérans, ça se forme.", "ids": ["melee", "ranged", "riders", "enlist", "up_melee", "up_ranged", "up_riders"]},
	{"name": "La marchande", "model": "marchande", "tint": "7d3b26", "line": "Du pain pour la route ? Je rachète aussi la liberté de vos prisonniers.", "ids": ["food", "ransom"]},
	{"name": "L'ancienne", "model": "ancienne", "tint": "4c4a55", "line": "La vallée a la mémoire longue. Aidez-nous et on s'en souviendra.", "ids": ["take_quest", "finish_quest"]},
	{"name": "Le forgeron", "model": "forgeron", "tint": "5a4632", "line": "Une bonne lame et des mailles serrées, voilà ce qui ramène un homme.", "ids": ["weapon", "armor"]},
	{"name": "Le palefrenier", "model": "voyageur", "tint": "6a4a2c", "line": "Regardez les dents, regardez les pieds. Ici, pas de carne.", "ids": ["care", "horse0", "horse1", "horse2"]},
]

## Ceux qui vivent là sans rien vendre : modèle, teinte, immobile ou non. Promenades : VillagePlans, "life".
const LIFE: Array = [
	{"model": "villageoise", "tint": "6b7a4a", "still": true},
	{"model": "paysan", "tint": "8a6a34"},
	{"model": "vieux", "tint": "5d5348", "still": true},
	{"model": "voyageur", "tint": "3f5260"},
	{"model": "garcon", "tint": "7a5a2c", "run": true},
	{"model": "fillette", "tint": "7a4038", "run": true},
]
## Au camp orc de la trêve : on y troque sous la même règle pour tous, sans changer de camp.
const ORCS: Array = [
	{"name": "Dagra l'éclaireuse", "model": "orc_chasseur", "tint": "5b3a2a", "line": "Ici, les lames dorment. Entraîne les tiens si tu veux. Passé le dernier crâne, on redevient ennemis."},
	{"name": "Oshka", "model": "orc_marchande", "tint": "6e3a2c", "line": "Viande fumée, sel, racines. Vos prisonniers, je les rends à leurs mères, contre pièces."},
	{"name": "Le vieux Murgh", "model": "orc_chaman", "tint": "3d4a4c", "line": "Trois crânes, trois règles : pas de sang, pas de dette, pas de bannière plantée. La trêve est plus vieille que ta Couronne."},
	{"name": "Brok le forgeron", "model": "orc_forgeron", "tint": "5a4632", "line": "L'acier des hommes plie. Le mien mord. Montre ce que tu portes."},
	{"name": "Le dresseur", "model": "orc_chasseur", "tint": "4a4a30", "line": "Elle m'a porté deux jours sans boire. Parle-lui doucement."},
]
const ORC_LIFE: Array = [
	{"model": "orc_marchande", "tint": "55603c", "still": true},
	{"model": "orc_chasseur", "tint": "6a4a2c"},
	{"model": "orc_chasseur", "tint": "4a3a34", "still": true},
	{"model": "orc_marchande", "tint": "4e5a62"},
	{"model": "orc_petit", "tint": "7a5a2c", "run": true},
	{"model": "orc_petit", "tint": "5a4038", "run": true},
]
## À Ramelune, chez les elfes.
const ELVES: Array = [
	{"name": "Ysolin, lame de la Veille", "model": "elfe_lame_c", "tint": "2a5f78", "line": "La forêt ne se défend pas avec des murs. Ceux qui vous suivront marchent sans bruit. Tâchez d'en faire autant."},
	{"name": "Aëlwe", "model": "elfe_dame", "tint": "7a4a6a", "line": "Pain de faîne, miel de tilleul, noix confites. Vos prisonniers, je leur rends la route, contre pièces."},
	{"name": "Le vieux Saëdren", "model": "elfe_sage", "tint": "5a5f8a", "line": "J'ai planté l'arbre-cœur avec ma mère. La lune était encore entière. Ceux qui brûlent le bois vert me doivent des comptes."},
	{"name": "Torvael le forgeron", "model": "elfe_forgeron", "tint": "4a5a42", "line": "Ce métal se plie comme une branche et revient comme elle. Posez votre fer, qu'on rie un peu."},
	{"name": "La gardienne des hardes", "model": "elfe_cueilleuse", "tint": "4a6a5a", "line": "Il a choisi de venir vous voir. C'est déjà beaucoup. Ne tirez pas sur les rênes."},
]
const ELF_LIFE: Array = [
	{"model": "elfe_dame", "tint": "4f6f8a", "still": true},
	{"model": "elfe_cueilleur", "tint": "6a5a3a"},
	{"model": "elfe_cueilleuse", "tint": "7a5a6a", "still": true},
	{"model": "elfe_lame_b", "tint": "2a5f78"},
	{"model": "elfe_garcon", "tint": "5a7a5a", "run": true},
	{"model": "elfe_fillette", "tint": "8a6a7a", "run": true},
]
## À Tournecoque, chez les gnomes.
const GNOMES: Array = [
	{"name": "Pirouelle, cheffe des crocheteurs", "model": "gnome_crochet_b", "tint": "6a4488", "line": "On vise les genoux. Personne ne protège jamais ses genoux. Vous non plus, d'ailleurs."},
	{"name": "Dame Cabriotte", "model": "gnome_marchande", "tint": "3f7a6c", "line": "Confiture de mûres, confiture de coings, confiture de quelque chose. Vos prisonniers ? Je les prends, ils sont grands, ils attrapent les choses en haut."},
	{"name": "Le vieux Farfelin", "model": "gnome_ancien", "tint": "7a5a2a", "line": "Les escargots sont partis un mardi. Ils ont dit qu'ils revenaient. J'entretiens les maisons en attendant."},
	{"name": "Boutefer le forgeron", "model": "gnome_forgeron", "tint": "8a4630", "line": "J'ai mis un ressort dedans. Dans quoi ? Dans tout. Reculez un peu quand même."},
	{"name": "La palefrenière aux cornes", "model": "gnome_meuniere", "tint": "4a6a8a", "line": "Il est petit, il est têtu, il saute les haies. Ne regardez pas ses cornes, il croit que c'est un duel."},
]
const GNOME_LIFE: Array = [
	{"model": "gnome_marchande", "tint": "a0563a", "still": true},
	{"model": "gnome_meunier", "tint": "b0842e"},
	{"model": "gnome_meuniere", "tint": "6a4488", "still": true},
	{"model": "gnome_crochet_d", "tint": "6a4488"},
	{"model": "gnome_garcon", "tint": "3f7a6c", "run": true},
	{"model": "gnome_fillette", "tint": "b0602e", "run": true},
]
const GNOME_TALK: Array = ["Le vent vient du nord. Les moulinets disent qu'il va changer d'avis.", "Ne secouez pas les bocaux, elles dorment le jour.", "Vous êtes grand. Ça doit être pénible.", "J'ai réparé votre selle. Elle n'était pas cassée, maintenant elle plie."]
const GNOME_KIDS: Array = ["Je tourne plus vite que toi !", "Tu veux voir mon escargot ? C'est un caillou.", "Attrape-moi ! Non, pas avec tes grandes jambes !", "Il y a une luciole qui s'appelle comme moi."]
## À Mille-Veilles, chez les morts-vivants.
const DEAD: Array = [
	{"name": "Sœur Cendrine, qui réveille", "model": "mort_veilleur_b", "tint": "5a2440", "line": "Je frappe trois coups sur la dalle, et je demande : encore un peu ? La plupart disent oui. Ça m'étonne toujours."},
	{"name": "Dame Suiffe", "model": "mort_marchande", "tint": "6a3048", "line": "Miel, suif, lard fumé. Nous, on n'y touche pas : ça passe au travers. Vos prisonniers ? On les nourrit bien. On les engraisse, même. Je plaisante."},
	{"name": "Le doyen Sansnez", "model": "mort_ancien", "tint": "3d3550", "line": "Je suis mort un jeudi. Il pleuvait. Depuis, on m'a recollé quarante fois, et il pleut toujours le jeudi."},
	{"name": "Gaspard le forgeron", "model": "mort_forgeron", "tint": "4a2c2c", "line": "Je ne crains plus les brûlures. Le marteau, si : une fois, j'ai forgé deux de mes doigts. Ils sont dans une épée, maintenant. Une bonne épée."},
	{"name": "La gardienne des chevaux d'os", "model": "mort_porteuse", "tint": "4f4460", "line": "Il ne mange pas, il ne dort pas, il ne mord pas. Les chiens l'adorent. Gardez-le loin des chiens."},
]
const DEAD_LIFE: Array = [
	{"model": "mort_porteuse", "tint": "6a3048", "still": true},
	{"model": "mort_porteur", "tint": "4a3a5a"},
	{"model": "mort_marchande", "tint": "3f4a60", "still": true},
	{"model": "mort_veilleur_d", "tint": "5a2440"},
	{"model": "mort_bougeon", "tint": "6a5a3a", "run": true},
	{"model": "mort_bougeon_b", "tint": "5a2c44", "run": true},
]
const DEAD_TALK: Array = ["Ne me serrez pas la main. Vous repartiriez avec.", "Vous respirez fort. C'est charmant.", "J'avais un métier. Je ne sais plus lequel. Ça revient les soirs de lune.", "Dormir ? J'ai donné."]
const DEAD_KIDS: Array = ["Je peux enlever ma tête, regarde !", "Toi, t'as encore ta peau ? Chanceux.", "Quand je serai grand, j'aurai un nez !", "On joue à cache-cache ! C'est moi qui ai le meilleur trou !"]
## À Hautes-Jarres, chez les hommes-taureaux.
const BULLS: Array = [
	{"name": "Bramelle, qui porte le maillet", "model": "taureau_massier_d", "tint": "a8642a", "line": "Chez nous, on charge une fois. La deuxième, c'est qu'on a mal visé."},
	{"name": "Mère Garance", "model": "taureau_marchande", "tint": "8a3a24", "line": "Chou, lentilles, fromage en jarre. Rendez la jarre. Vos prisonniers, je les mets à pétrir l'argile : ils ressortent plus calmes."},
	{"name": "Le vieux Ombral", "model": "taureau_ancien", "tint": "3f5f66", "line": "On ne bâtit pas une maison, on la tourne. Ensuite on la cuit, et on croise les sabots."},
	{"name": "Ocran du Grand Four", "model": "taureau_forgeron", "tint": "6a3420", "line": "Mes armures sont en terre, oui. Cuites trois fois. La tienne, tu l'as cuite combien de fois ?"},
	{"name": "La meneuse aux longues cornes", "model": "taureau_porteuse", "tint": "4f6a5a", "line": "C'est un cheval. Les cornes sont peintes et vissées. Ne lui dites pas, il y tient."},
]
const BULL_LIFE: Array = [
	{"model": "taureau_porteuse", "tint": "8a3a24", "still": true},
	{"model": "taureau_porteur", "tint": "3f5f66"},
	{"model": "taureau_marchande", "tint": "b07a30", "still": true},
	{"model": "taureau_massier_c", "tint": "a8642a"},
	{"model": "taureau_veau", "tint": "7a4a2c", "run": true},
	{"model": "taureau_veau_b", "tint": "3f6a66", "run": true},
]
const TROLLS: Array = [
	{"name": "Gorbane, qui tient la barrière", "model": "troll_peager_d", "tint": "9c2a1e", "line": "On passe, on paie. On ne passe pas, on paie aussi, mais moins. Mes péagers s'ennuient : emmène-les."},
	{"name": "La mère Limande", "model": "troll_marchande", "tint": "4f6a6a", "line": "Anguille fumée, brème séchée, champignon. Le bleu, non, c'est la lampe. Tes prisonniers, je les mets à gratter la mousse du pont."},
	{"name": "Le vieux Tréfonds", "model": "troll_ancien", "tint": "4a4636", "line": "Le pont est plus vieux que la rivière. Il a attendu qu'elle passe. Puis il lui a demandé trois pièces."},
	{"name": "Cabestan le forgeron", "model": "troll_forgeron", "tint": "5a3422", "line": "Une ancre, ça ne se perd pas. Ça tombe. Je les remonte, je mets un manche, et voilà une arme."},
	{"name": "Le passeur aux algues", "model": "troll_marin", "tint": "4f6a5a", "line": "Il sort de l'eau, il y retourne. Entre les deux, il veut bien qu'on monte dessus."},
]
const TROLL_LIFE: Array = [
	{"model": "troll_marine", "tint": "8a3a24", "still": true},
	{"model": "troll_marin", "tint": "3f5f66"},
	{"model": "troll_marchande", "tint": "a07a30", "still": true},
	{"model": "troll_peager_c", "tint": "9c2a1e"},
	{"model": "troll_petit", "tint": "7a4a2c", "run": true},
	{"model": "troll_petite", "tint": "3f6a66", "run": true},
]
const TROLL_TALK: Array = ["Tu as payé, toi ? Tu as une tête à ne pas avoir payé.", "Ne t'appuie pas sur le pont. Il n'aime pas.", "Ma maison flottait, avant. Le capitaine n'avait pas de monnaie.", "Le Percepteur a volé notre métier. Il n'a même pas de pont."]
const TROLL_KIDS: Array = ["Mot de passe ! Non. Encore non. Trois pièces !", "J'ai un champignon qui pousse ! Là ! Touche pas !", "On joue au pont ! Toi, tu fais la rivière.", "Ton nez est cassé ? Il est tout petit."]
const BULL_TALK: Array = ["Attention au mur. Il résonne, et le voisin dort.", "Non, le rouge ne nous énerve pas. Les questions, si.", "J'habite le grand pot, là-bas. Celui avec la fenêtre.", "Baissez la voix, il y a une fournée en cours."]
const BULL_KIDS: Array = ["Mes cornes ont poussé d'un doigt !", "On joue à charger ! Toi, tu fais la barrière !", "J'ai fait un pot ! Il est raté, mais il est à moi.", "Tu n'as pas de queue ? Comment tu chasses les mouches ?"]
## À Sonnebraise, chez les nains.
const DWARVES: Array = [
	{"name": "Hroda, première au marteau", "model": "nain_battant_b", "tint": "8a5a1e", "line": "Mes battants ne courent pas. Ils n'ont jamais eu besoin : on ne leur a pas appris à reculer non plus."},
	{"name": "Mère Bertilde", "model": "nain_marchande", "tint": "6e3a2c", "line": "Pain noir, lard, bière épaisse. Vos prisonniers, je les échange contre pièces. À la balance, pas à la louche."},
	{"name": "Le vieux Odrun", "model": "nain_ancien", "tint": "4a4a52", "line": "Le Grand Bourdon a sonné deux fois. Quand la lune s'est brisée, et quand ma femme a dit oui. Je ne sais pas ce qui a fait le plus de bruit."},
	{"name": "Tolgar le forgeron", "model": "nain_forgeron", "tint": "5a3a22", "line": "Une lame, ça se bat. Une cloche, ça se coule. Donnez-moi votre fer, je vous dirai s'il chante juste."},
	{"name": "La meneuse de poneys", "model": "nain_mineuse", "tint": "4f5a3a", "line": "Il descend à trois cents pieds sans broncher. Votre petite guerre ne lui fera pas peur."},
]
const DWARF_LIFE: Array = [
	{"model": "nain_marchande", "tint": "4f5f6a", "still": true},
	{"model": "nain_mineur", "tint": "6a5434"},
	{"model": "nain_mineuse", "tint": "7a4a32", "still": true},
	{"model": "nain_battant_d", "tint": "8a5a1e"},
	{"model": "nain_garcon", "tint": "6a5a2c", "run": true},
	{"model": "nain_fillette", "tint": "7a3f38", "run": true},
]
## Au campement de la troupe.
const TROOP: Array = [
	{"name": "Le doyen de la troupe", "mate": "brune", "model": "", "tint": "2450a2", "home": "Les gardes sont montées au rempart, la porte est barrée. Ceux qui ont tenu ce mur méritent mieux que des hardes de recrue.", "line": "Les tentes sont droites, les gardes sont prises. Ceux qui ont assez vu le feu méritent mieux que des hardes de recrue.", "ids": ["up_melee", "up_ranged", "up_riders"]},
	{"name": "L'infirmière", "mate": "odile", "model": "marchande", "tint": "5a5f4a", "line": "Je recouds ce que les haches défont. Donnez-moi du linge propre et de quoi payer les herbes.", "ids": ["tend"]},
	{"name": "Le cuistot", "model": "vieux", "work": "mains", "tint": "7a4a2c", "line": "Un homme qui a le ventre plein oublie la moitié de ses raisons de partir.", "ids": ["feast"]},
	{"name": "Le maître d'armes", "model": "forgeron", "tint": "4a4238", "line": "Une lame ébréchée, c'est un coup de plus à donner. Et le coup de plus, c'est toujours l'autre qui le place.", "ids": ["hone"]},
	{"name": "Le palefrenier", "model": "voyageur", "tint": "6a4a2c", "line": "Ils ont marché dur. Laissez-les souffler une nuit, ils vous le rendront.", "ids": ["care"]},
]
const TROOP_LIFE: Array = [
	{"model": "arbaletrier", "tint": "2450a2", "still": true},
	{"model": "homme_armes", "tint": "2450a2"},
	{"model": "paysan", "tint": "3d4f78", "still": true},
	{"model": "arbaletrier", "tint": "2450a2"},
]
## Ce que lancent les passants quand on les croise, selon l'estime du village (0 à 3). Les enfants ont les leurs.
const HAILS: Array = [
	["Encore des soldats…", "Gardez vos mains loin du puits.", "Bonjour. Et au revoir, j'espère.", "C'est la couronne fendue, ça ? Jamais vue par ici."],
	["Bonjour, capitaine.", "On dit que vous payez ce que vous prenez.", "Les loups se tiennent tranquilles depuis votre passage.", "Belle bannière. Un peu de boue, mais belle."],
	["Content de vous revoir, vous autres !", "Ma porte est ouverte, et la marmite aussi.", "Mon fils veut s'engager. Dites-lui non.", "On a bu à votre santé, hier."],
	["Voilà les nôtres qui rentrent !", "Cette nuit, on dort tranquilles.", "Le banc devant chez moi, c'est le vôtre.", "Sans vous, il n'y aurait plus de toit ici."],
]
const WARM: Array = ["", "", "Pour vous, je fais un effort sur le prix. ", "Vous êtes chez vous : prenez, on s'arrangera. "]
const KIDS: Array = ["C'est une vraie épée ?", "Moi aussi, je serai chevalier !", "Le cheval, il mord ?", "On joue au Percepteur ! C'est toi qui perds."]
const CAMP_TALK: Array = ["Capitaine.", "La soupe est claire, mais elle est chaude.", "On repart quand ?", "J'ai rêvé du fort. On gagnait."]
const HOME_TALK: Array = ["D'ici, on voit arriver l'orage. Et les autres.", "J'ai dormi sous un toit, capitaine. Un vrai.", "Le Percepteur avait douze cheminées. Douze !", "Qu'ils viennent. On a de la pierre à revendre."]
const ORC_TALK: Array = ["Marche devant, l'étranger. Je préfère te voir.", "Ici, pas de chaînes.", "Ta bannière sent la pluie.", "Troque, et repars avant la neige."]
const ELF_TALK: Array = ["Vos bottes parlent plus fort que vous.", "L'arbre-cœur vous a vu venir hier.", "Marchez à côté des fleurs, pas dessus.", "Un été, chez vous, c'est long ? Ici, c'est un battement de cils."]
const ELF_KIDS: Array = ["Tu as de toutes petites oreilles !", "C'est lourd, tout ce fer ?", "L'arbre m'a dit bonjour. À toi aussi ?", "Attrape-moi ! Non, pas avec l'épée !"]
const DWARF_TALK: Array = ["Baissez la tête. Non ? Vous verrez bien.", "On vous a entendu au son des bottes. Semelle gauche usée.", "Ne touchez pas au bassin. Le dernier a perdu sa cuillère.", "Chez nous, une maison se coule en un jour. Et refroidit en dix ans."]
const DWARF_KIDS: Array = ["Vous avez oublié votre barbe ?", "Il fait froid, là-haut ?", "J'ai tapé sur la cloche ! Juste un peu !", "Mon marteau est plus gros que le tien."]
const STROLL: float = 1.05

## Un des leurs rentre au pays : ce que dit le recruteur, ce que lancent les passants.
const HOMECOMING: Dictionary = {
	"elfe": ["La Veille connaît ton pas. Dis un nom, ils se lèveront.", ["L'arbre-cœur a laissé tomber une feuille pour toi.", "Tu marches déjà comme eux, lourdement. Ça passera.", "Reviens avant la neige. Ou après. On sera là.", "On a gardé ton arc au sec."]],
	"nain": ["Ceux-là te connaissent depuis le berceau. Ils viennent quand même.", ["Tu as maigri. C'est l'air d'en haut.", "Ta place est gardée, près du bassin.", "Le Bourdon a bougé, cette nuit. Il savait.", "Essuie tes bottes. Oui, même toi."]],
	"gnome": ["Ah, c'est toi ! On a parié sur ton retour. J'ai perdu. Combien tu en veux ?", ["Ta maison a tourné d'un demi-tour. C'est le vent.", "J'ai nourri ta luciole. Elle a pris du ventre.", "Raconte encore le coup du genou !", "Tu n'as pas grandi. Bien. Continue."]],
	"mort": ["Ils t'ont vu partir, ils t'ont vu revenir. Ici, c'est déjà beaucoup. Je t'en réveille quelques-uns ?", ["Tu as raccourci d'un pouce. Ménage-toi.", "On a gardé ta place au chaud. Enfin, au tiède.", "Les petits ont trouvé ton tibia. Ils te le rendront.", "Reviens entier. Ou reviens en morceaux, on a de la ficelle."]],
	"taureau": ["Tu as laissé ton tour en plan. On te l'a fini. Prends qui tu veux, mais ramène-les sans fêlure.", ["Ta jarre est libre. On a mis des oignons dedans, mais elle est libre.", "Tes cornes ont pris la pluie. Passe me voir, je les vernis.", "Le Grand Four a demandé après toi. Enfin, il a fumé.", "Tu as mangé, au moins ?"]],
	"troll": ["Te revoilà. Le pont a froncé un sourcil, c'est sa façon d'être content. Prends ceux que tu veux, ils sont à jour de péage.", ["Tu paies quand même, hein. C'est le principe.", "Ta barque est sèche. J'ai dormi dedans pour vérifier.", "La rivière a rapporté une de tes bottes.", "Tes champignons ont bonne mine."]],
	"orc": ["Ceux-là ont faim, froid, et de bonnes épaules. Ils marchent si tu marches devant.", ["Chef.", "Ici, pas de chaînes. Là-bas, casses-en.", "Ta bannière sent la pluie. C'est bon signe.", "Rapporte du sel. Et ta tête."]],
}
## Un orc chez ceux de la Droite : on vend, on surveille ses mains, et personne ne s'engage.
const UNWELCOME: Dictionary = {
	"humain": ["Personne ici ne marchera derrière un orc. Achète ce qu'il te faut, et laisse ta lame au fourreau.", ["Rentrez les enfants.", "Il paie, au moins ?", "Ne le regarde pas dans les yeux.", "Le dernier comme toi est resté au bout d'une corde."]],
	"elfe": ["Tu sens la forge et le bois mort. Aucune lame d'ici ne te suivra.", ["Les arbres se sont tus. C'est toi.", "Marche sur le chemin. Seulement sur le chemin.", "On te laisse entrer. On ne te laisse pas rester."]],
	"nain": ["On vend à tout le monde, on ne se bat pas pour tout le monde.", ["Pose ça. Et ça aussi.", "Mon grand-père t'aurait coulé dans le bronze.", "Le prix est le même pour tous. L'accueil, non."]],
	"gnome": ["Mes gars ? Derrière toi ? Ils ne verraient plus rien.", ["Il est énorme. Il est énorme, non ?", "Ne t'assois sur rien. Sur rien !", "Si tu éternues, préviens."]],
}
## Les mêmes, devant une troupe de morts-vivants.
const UNWELCOME_DEAD: Dictionary = {
	"humain": ["On enterre les nôtres, ici. On ne les suit pas à la guerre. Prends ce qu'il te faut, et marche loin du cimetière.", ["Ma grand-mère avait le même manteau. Elle l'a toujours, d'ailleurs.", "Il n'a pas cligné des yeux.", "Couvrez le puits.", "Il sourit tout le temps. C'est ça, le pire."]],
	"elfe": ["Vous avez eu votre saison. Nous ne marcherons pas avec ce qui refuse de tomber.", ["Une feuille morte tombe. Pourquoi pas toi ?", "Tes os étaient mieux sous nos racines.", "L'arbre-cœur retient son souffle. Toi, tu n'en as plus."]],
	"nain": ["Chez nous, un mort, on le descend. On ne remonte pas avec.", ["Belle charpente. Il manque deux chevilles.", "Essuie tes pieds. Enfin, tes os.", "J'ai connu un type comme toi. C'était toi."]],
	"gnome": ["Mes gars ont une règle : on ne suit pas quelqu'un qui perd des morceaux.", ["Je peux taper dessus ? Ça doit faire xylophone.", "Il cliquette ! Il cliquette !", "Ne le mets pas près du chien."]],
}
const UNWELCOME_DEAD_KIDS: Array = ["T'as froid aux côtes ?", "Tu la manges par où, la soupe ?", "Maman, on voit dedans !"]
## Les mêmes, devant une troupe d'hommes-taureaux.
const UNWELCOME_BULL: Dictionary = {
	"humain": ["Mes gars ont déjà peur de mes vaches. Achète, paie, et ne t'appuie pas sur la clôture.", ["Ne cours pas. Surtout, ne cours pas.", "Cachez le linge rouge.", "Il a regardé mon foin.", "Bonjour… monsieur ?"]],
	"elfe": ["Tes pas réveillent les racines. Nos lames resteront sous leurs branches.", ["Tu broutes ? Ne broute pas.", "Les fleurs, non. Les fleurs, jamais.", "Il y a de la douceur dans ses yeux. C'est dommage."]],
	"nain": ["De la terre cuite. Contre des marteaux. Non, on ne te suivra pas, on tient à nos oreilles.", ["Les cornes ne passeront pas la porte.", "C'est du beau travail, cet émail. Je ne l'ai pas dit.", "Une armure en vaisselle. J'aurai tout vu."]],
	"gnome": ["Derrière toi, on ne voit rien. Devant toi, on se fait marcher dessus. C'est non.", ["Une vache debout ! Elle est debout !", "Attention à la coquille. Attention à la… trop tard.", "Je peux suspendre ma lanterne à ta corne ?"]],
}
## Les mêmes, devant une troupe de trolls.
const UNWELCOME_TROLL: Dictionary = {
	"humain": ["Le dernier troll du coin nous a pris la passerelle. Entière. Personne d'ici ne marchera derrière toi.", ["Comptez les ponts avant qu'il parte.", "Il y a quelque chose qui pousse sur lui.", "Donne-lui une pièce et souris.", "C'est lui, l'odeur de rivière ?"]],
	"elfe": ["La mousse te va bien. C'est la seule chose ici qui te fasse confiance.", ["Il a plus de plantes que mon jardin.", "L'arbre-cœur le trouve… intéressant. Nous, non.", "Il marche comme une berge qui s'effondre."]],
	"nain": ["Une ancre. Au bout d'un bâton. Du bon fer, gâché. Non, personne ne te suit.", ["Nos ponts n'ont pas de bouche, et c'est très bien.", "Il va rouiller, non ?", "Cent pièces que ce galet est porteur. N'y touche pas."]],
	"gnome": ["Mes gars tiennent dans ta narine. C'est un motif de refus.", ["Il a des champignons ! Je peux habiter dedans ?", "Ne passe pas dessous. Ne passe pas dessus non plus.", "Il m'a demandé trois pièces. Chez moi !"]],
}
const UNWELCOME_TROLL_KIDS: Array = ["Ton nez, il touche par terre ?", "C'est toi qui habites sous le pont ?", "Je peux cueillir celui-là ?"]
const UNWELCOME_BY: Dictionary = {"mort": UNWELCOME_DEAD, "taureau": UNWELCOME_BULL, "troll": UNWELCOME_TROLL}
const UNWELCOME_BULL_KIDS: Array = ["Meuh ?", "Je peux monter sur ton dos ?", "Il a un anneau dans le nez, comme tonton !"]
const UNWELCOME_KIDS: Array = ["C'est des vraies dents ?", "Maman a dit que tu n'existais pas.", "Tu manges quoi ? Pas nous ?"]
## Les mêmes métiers chez chaque peuple : qui remplace qui, au camp de la troupe comme à la fête du fort.
const DOUBLES: Dictionary = {
	"elfe": {"homme_armes": "elfe_lame", "arbaletrier": "elfe_archer", "paysan": "elfe_cueilleur", "marchande": "elfe_dame", "vieux": "elfe_sage", "forgeron": "elfe_forgeron", "voyageur": "elfe_cueilleuse"},
	"nain": {"homme_armes": "nain_battant", "arbaletrier": "nain_tireur", "paysan": "nain_mineur", "marchande": "nain_marchande", "vieux": "nain_ancien", "forgeron": "nain_forgeron", "voyageur": "nain_mineuse"},
	"gnome": {"homme_armes": "gnome_crochet", "arbaletrier": "gnome_tireur", "paysan": "gnome_meunier", "marchande": "gnome_marchande", "vieux": "gnome_ancien", "forgeron": "gnome_forgeron", "voyageur": "gnome_meuniere"},
	"mort": {"homme_armes": "mort_veilleur", "arbaletrier": "mort_archer", "paysan": "mort_porteur", "marchande": "mort_marchande", "vieux": "mort_ancien", "ancienne": "mort_ancien", "forgeron": "mort_forgeron", "voyageur": "mort_porteuse", "villageoise": "mort_porteuse", "garcon": "mort_bougeon", "fillette": "mort_bougeon_b"},
	"taureau": {"homme_armes": "taureau_massier", "arbaletrier": "taureau_archer", "paysan": "taureau_porteur", "marchande": "taureau_marchande", "vieux": "taureau_ancien", "ancienne": "taureau_ancien", "forgeron": "taureau_forgeron", "voyageur": "taureau_porteuse", "villageoise": "taureau_porteuse", "garcon": "taureau_veau", "fillette": "taureau_veau_b"},
	"troll": {"homme_armes": "troll_peager", "arbaletrier": "troll_haleur", "paysan": "troll_marin", "marchande": "troll_marchande", "vieux": "troll_ancien", "ancienne": "troll_ancien", "forgeron": "troll_forgeron", "voyageur": "troll_marine", "villageoise": "troll_marine", "garcon": "troll_petit", "fillette": "troll_petite"},
	"orc": {"homme_armes": "legionnaire", "arbaletrier": "lanceur", "paysan": "orc_chasseur", "marchande": "orc_marchande", "vieux": "orc_chaman", "ancienne": "orc_chaman", "forgeron": "orc_forgeron", "voyageur": "orc_chasseur", "villageoise": "orc_marchande", "garcon": "orc_petit", "fillette": "orc_petit"},
}


static func double(model: String, folk: String) -> String:
	return DOUBLES.get(folk, {}).get(model, model)

const NIGHT_TALK: Array = ["Il est tard pour marcher en armes, capitaine.", "Tout est calme. Pourvu que ça dure.", "Parlez bas, les petits dorment.", "J'ai cru voir des feux, du côté du fort."]

var dark: bool = false        ## visite de nuit
var _brand: Array = []        ## flambeau du veilleur
var people: Array = PEOPLE
var life: Array = LIFE
var _camp: bool = false       ## au camp de la troupe ou dans la cour du fort
var _words: Array = []        ## accueil particulier : [phrase du recruteur, paroles des passants]
var host: Node                ## main.gd : caméra, clavier, ordres de campagne
var scene: VillageScene
var me: Unit
var campaign: Campaign
var player_name: String
var _glow: OmniLight3D
var talking: int = -1         ## personne à qui l'on parle, -1 sinon
var _views: Array[FighterView] = []
var _sole: Dictionary = {}    ## hauteur du sol sous chacun
var _folk: Array[Unit] = []
var _folk_all: Array[Unit] = []    ## avec les passants
var _passers: Array[Dictionary] = []
var _title: Label
var _prompt: Label
var _panel: PanelContainer
var _line: Label
var _hail: Label
var _hailed: Dictionary = {}     ## passants qui ont déjà parlé
var _hail_for: float = -1.0
var _who: Label
var _state: Label
var _prices: Dictionary = {}     ## offre -> étiquette du prix
var _buttons: Dictionary = {}
var _ui: Control
var _fov: float = 70.0
var _anvil: Vector2


func start(c: Campaign, who: String) -> void:
	campaign = c
	player_name = who
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c.place_here().get("name", "Orée"))
	var village: String = c.place_here().get("name", "Orée")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--village="):
			village = a.trim_prefix("--village=")
	if c.camping:
		village = "Fort" if c.at_home() else "Campement"
	scene = VillageScene.new()
	add_child(scene)
	scene.build(rng, village)
	scene.listen()
	if scene.plan.get("folk", "") == "orc":
		life = ORC_LIFE
		people = []
		for i in PEOPLE.size():
			people.append((PEOPLE[i] as Dictionary).merged(ORCS[i], true))
	elif scene.plan.get("folk", "") == "elfe":
		life = ELF_LIFE
		people = []
		for i in PEOPLE.size():
			people.append((PEOPLE[i] as Dictionary).merged(ELVES[i], true))
	elif scene.plan.get("folk", "") == "gnome":
		life = GNOME_LIFE
		people = []
		for i in PEOPLE.size():
			people.append((PEOPLE[i] as Dictionary).merged(GNOMES[i], true))
	elif scene.plan.get("folk", "") == "mort":
		life = DEAD_LIFE
		people = []
		for i in PEOPLE.size():
			people.append((PEOPLE[i] as Dictionary).merged(DEAD[i], true))
	elif scene.plan.get("folk", "") == "taureau":
		life = BULL_LIFE
		people = []
		for i in PEOPLE.size():
			people.append((PEOPLE[i] as Dictionary).merged(BULLS[i], true))
	elif scene.plan.get("folk", "") == "troll":
		life = TROLL_LIFE
		people = []
		for i in PEOPLE.size():
			people.append((PEOPLE[i] as Dictionary).merged(TROLLS[i], true))
	elif scene.plan.get("folk", "") == "nain":
		life = DWARF_LIFE
		people = []
		for i in PEOPLE.size():
			people.append((PEOPLE[i] as Dictionary).merged(DWARVES[i], true))
	elif scene.plan.get("folk", "") == "troupe":
		# Les compagnons tiennent leur rôle au camp, sous leur vrai visage.
		people = TROOP.duplicate(true)
		for p: Dictionary in people:
			if p.has("mate") and c.fit(p["mate"]):
				p["name"] = c.rules["companions"][p["mate"]]["name"]
				p["model"] = c.rules["companions"][p["mate"]]["model"]
		life = TROOP_LIFE.duplicate(true)
		for p: Dictionary in people + life:
			p["model"] = double(p["model"], c.origin)
			if p["tint"] == "2450a2":
				p["tint"] = Battle.load_rules()["armies"][c.colours()]["color"]
	var folk: String = scene.plan.get("folk", "humain")
	_camp = folk == "troupe"
	if folk == c.folk_of(who) and HOMECOMING.has(folk):
		_words = HOMECOMING[folk]
	elif not _camp and c.foreign() and UNWELCOME.has(folk):
		_words = (UNWELCOME_BY.get(c.origin, UNWELCOME) as Dictionary)[folk]
	if not _words.is_empty():
		people = people.duplicate(true)
		people[0]["line"] = _words[0]
	dark = scene.plan["hour"] == "nuit" and not _camp
	if dark:
		# Les enfants dorment ; un veilleur fait la ronde, flambeau au poing.
		life = life.slice(0, 4).duplicate(true)
		life[1] = {"model": "orc_chasseur" if life[0]["model"].begins_with("orc") else "elfe_lame" if life[0]["model"].begins_with("elfe") else "nain_battant" if life[0]["model"].begins_with("nain") else "gnome_crochet" if life[0]["model"].begins_with("gnome") else "mort_veilleur" if life[0]["model"].begins_with("mort") else "taureau_massier_b" if life[0]["model"].begins_with("taureau") else "troll_peager_b" if life[0]["model"].begins_with("troll") else "homme_armes", "tint": "3a4658"}
	host.sfx.weather(scene.plan["hour"], scene.plan["plan"] == "hauts")

	# Les personnages viennent des règles de bataille : mêmes corps, mêmes tenues.
	var crowd := Battle.new([{"horses": false, "army": c.army, "colours": c.colours(), "count": 0, "heroes": [c.sheet_of(who)], "loadouts": [host.net.my_loadout()]}, {"horses": false, "army": "bandits", "count": 2}], 7)
	me = crowd.units[crowd.teams[0].heroes[0]]
	me.pos = scene.heart + Vector2(0, -9)
	me.yaw = 0.0
	_add_view(me, crowd.teams[0].color)
	var cast: Array[Unit] = []
	# Le recruteur porte les couleurs du lieu, pas celles de la troupe.
	var locals := Battle.new([{"horses": false, "army": Battle.FOLK_ARMIES[c.origin] if _camp else "fer_serment" if folk in ["orc", "mort", "taureau", "troll"] else "valbrume", "count": 3, "ranged": 1}, {"horses": false, "army": "bandits", "count": 2}], 7)
	for u in locals.units:
		if u.group != "hero":
			cast.append(u)
	for i in people.size():
		var u: Unit
		if i < 4:
			u = cast[[1, 3, 0, 2][i] % cast.size()]
			u.pos = scene.plan["people"][i]
		else:
			if scene.groom == Vector2.INF:
				continue
			u = Battle.new([{"horses": false, "army": "bandits", "count": 1}, {"horses": false, "army": "bandits", "count": 1}], 31).units[0]
			u.pos = scene.groom
			_show_horse(0)
		u.yaw = atan2(scene.heart.x - u.pos.x, scene.heart.y - 4.0 - u.pos.y)
		if i == 3:
			var post: Array = scene.smith_spot()
			u.pos = post[0]
			_anvil = post[1]
			u.yaw = atan2(_anvil.x - u.pos.x, _anvil.y - u.pos.y)
		_folk.append(u)
		_folk_all.append(u)
		if people[i]["model"] != "":
			_dress(u, people[i]["model"], [1, 0, 3, 2, 1][i])
		_add_view(u, Color(people[i]["tint"]))
		_views[-1].work(people[i].get("work", ["garde", "mains", "canne", "forge", ""][i]))
	for i in life.size():
		var spare := Battle.new([{"horses": false, "army": "bandits", "count": 2}, {"horses": false, "army": "bandits", "count": 2}], 11 + i)
		var u: Unit = spare.units[0]
		_dress(u, life[i]["model"], [2, 0, 3, 1, 2, 0][i])
		# Les enfants partent de l'autre bout du chemin.
		u.pos = _route(i)[0 if i < 4 else 2]
		if life[i].has("still"):
			var way: Vector2 = scene.plan["life"][i][1] - u.pos
			u.yaw = atan2(way.x, way.y)
		_passers.append({"unit": u, "next": 0 if i < 4 else 3, "wait": 1.5 * i if i < 4 else 0.45 * (i - 3)})
		_folk_all.append(u)
		_add_view(u, Color(life[i]["tint"]))
		_views[-1].work(["panier", "", "mains", "", "", ""][i])
		if dark and i == 1:
			_brand = Flames.brand() + [_views[-1]]
			add_child(_brand[0])
	var own: Dictionary = c.steed_of(player_name)
	if not own.is_empty():
		scene.tether(own["coat"], crowd.teams[0].color)
	_build_ui()
	_fov = host.camera.fov
	host.player.cam_yaw = 0.0
	host.player.cam_pitch = 0.07    # le regard un peu haut : on arrive en voyant les toits et les tours
	host.player.lock_on = false
	_capture(true)
	_camera(1.0)


## Tenue de village à la place de l'équipement.
func _dress(u: Unit, model: String, variant: int) -> void:
	u.stats = u.stats.duplicate()
	u.stats["look"] = {"model": model, "weapon": "sword", "item": "epee", "shield": "", "variant": variant}


func _add_view(u: Unit, tint := Color("2450a2")) -> void:
	u.velocity = Vector2.ZERO
	var v := FighterView.new()
	add_child(v)
	v.setup(u, tint, false)
	v.rest(u == me or u.stats["look"]["model"] == "homme_armes")
	v.update_view(0.0)
	_views.append(v)


func _exit_tree() -> void:
	if is_instance_valid(host) and is_instance_valid(host.camera):
		host.camera.fov = _fov
	if _ui != null:
		_ui.queue_free()
		_ui = null


# --- Interface ----------------------------------------------------------------

func _build_ui() -> void:
	_ui = Control.new()
	_ui.theme = UiStyle.theme
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.ui.add_child(_ui)
	_title = _text(21, UiStyle.PALE)
	_title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	# Un bandeau sombre : lisible même devant le soleil.
	var band: StyleBoxFlat = UiStyle.box(Color(UiStyle.NIGHT, 0.62), Color(UiStyle.GOLD, 0.0), 0)
	band.content_margin_top = 8
	band.content_margin_bottom = 8
	_title.add_theme_stylebox_override("normal", band)
	_ui.add_child(_title)
	_prompt = _text(22, Color.WHITE)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_prompt.offset_top = -80
	_ui.add_child(_prompt)
	_hail = _text(20, Color("f2e3bd"))
	_hail.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hail.offset_top = -124
	_hail.modulate.a = 0.0
	_ui.add_child(_hail)
	_panel = PanelContainer.new()
	# À gauche : la personne à qui l'on parle reste visible de la tête aux mains.
	_panel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_panel.grow_horizontal = Control.GROW_DIRECTION_END
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.offset_left = 48
	_panel.visible = false
	_ui.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)
	_who = _text(23, UiStyle.PALE)
	_who.add_theme_font_override("font", UiStyle.title)
	_who.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(_who)
	_line = _text(20, UiStyle.INK)
	_line.custom_minimum_size.x = 430
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(_line)
	_state = _text(17, Color(UiStyle.PALE, 0.65))
	_state.custom_minimum_size.x = 430
	_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(_state)
	for id: String in ["melee", "ranged", "riders", "enlist", "up_melee", "up_ranged", "up_riders", "tend", "feast", "hone", "food", "ransom", "take_quest", "finish_quest", "weapon", "armor", "care", "horse0", "horse1", "horse2"]:
		var b := Button.new()
		if id.begins_with("horse"):
			b.mouse_entered.connect(_show_horse.bind(int(id.right(1))))
		b.add_theme_font_size_override("font_size", 18)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func() -> void: host._steer(id))
		# Le prix, aligné à droite comme sur une ardoise.
		var price := _text(18, Color("ffd98a"))
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		price.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		price.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		price.offset_right = -14
		b.add_child(price)
		_prices[id] = price
		box.add_child(b)
		_buttons[id] = b
	var bye := Button.new()
	bye.text = "Au revoir (E)"
	bye.pressed.connect(func() -> void: talk(-1))
	box.add_child(bye)
	_refresh()


func _text(px: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.35))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _refresh() -> void:
	var c: Campaign = campaign
	_title.text = "%s   ·   %d pièces   ·   vivres %d   ·   %d hommes sur %d" % [("Le fort" if c.at_home() else "Campement") if c.camping else "%s, %s" % [c.place_here().get("name", ""), c.rank_text(c.place_here().get("name", ""))], c.gold, int(c.food), c.soldiers(), c.max_soldiers()]
	var near: int = nearest()
	_prompt.visible = talking < 0
	_prompt.text = "E : parler %s" % toward(people[near]["name"]) if near >= 0 else "ZQSD marcher, Maj courir   ·   Échap : retour à la carte"
	_panel.visible = talking >= 0
	if talking < 0:
		return
	var said: String = people[talking].get("home", people[talking]["line"]) if c.at_home() else people[talking]["line"]
	var last: String = c.news
	if "take_quest" in people[talking]["ids"]:
		var q: int = c.quest if c.quest >= 0 else c.quest_here()
		if q >= 0 and c.rules["quests"][q]["village"] == c.place_here().get("name", ""):
			said = c.rules["quests"][q]["text"]
		elif c.quest >= 0:
			said = "Vous avez déjà donné votre parole ailleurs. Tenez-la d'abord."
		elif c.quest_here() < 0:
			said = "Vous avez fait assez pour nous. Bonne route." if c.rank_in(c.place_here().get("name", "")) < 2 else "Posez vos sacs. On a mis votre bannière au-dessus de la cheminée."
		if c.quest >= 0:
			last = c.quest_line()
	if "horse0" in people[talking]["ids"]:
		var own: Dictionary = c.steed_of(player_name)
		last = ("Votre cheval : %s. Je le reprends à moitié prix." % c.steed_name(own)) if not own.is_empty() else "Vous montez un cheval de la troupe, sans qualité ni défaut."
	var rank: int = c.rank_in(c.place_here().get("name", "")) if not c.camping else 0
	if not c.foreign() and scene.plan.get("folk", "") == "" and ("food" in people[talking]["ids"] or "weapon" in people[talking]["ids"] or "horse0" in people[talking]["ids"]):
		said = WARM[rank] + said
	_who.text = people[talking]["name"]
	_line.text = "« %s »" % said
	_state.text = last
	var ids: Array = people[talking]["ids"]
	for id: String in _buttons:
		var state: Array = offer(c, player_name, id)
		var b: Button = _buttons[id]
		b.visible = id in ids and state[0] != ""
		var text: String = state[0]
		var cut: int = text.rfind(" (")
		var tail: String = text.substr(cut + 2).trim_suffix(")") if cut > 0 and text.ends_with(")") else ""
		b.text = text.left(cut) if tail != "" else text
		b.disabled = not state[1]
		_prices[id].text = tail
		_prices[id].modulate.a = 1.0 if state[1] else 0.45


## « au forgeron », « à la marchande », « à Oshka ».
static func toward(who: String) -> String:
	if who.begins_with("Le "):
		return "au " + who.trim_prefix("Le ")
	return "à " + (who.left(1).to_lower() + who.substr(1) if who.begins_with("La ") or who.begins_with("L'") else who)


## Texte d'une offre et si on peut la prendre ; texte vide : rien à proposer.
static func offer(c: Campaign, who: String, id: String) -> Array:
	match id:
		"melee", "ranged", "riders":
			if c.foreign():
				return ["", false]
			var r: Dictionary = c.rules["recruit"][id]
			return ["Engager %d %s (%d pièces)" % [r["count"], c.recruits(id), c.fare(r["price"])], c.can_recruit(id)]
		"up_melee", "up_ranged", "up_riders":
			var kind: String = id.trim_prefix("up_")
			var tier: int = c.promotable(kind)
			if tier < 0:
				return ["", false]
			var u: Dictionary = c.rules["upgrade"]
			var need: int = int(u["xp"]) * mini(int(u["count"]), int(c.troops[kind][tier]))
			var cost_: String = "%d pièces" % u["price"] if int(c.troop_xp[kind]) >= need else "expérience %d/%d" % [c.troop_xp[kind], need]
			return ["Promouvoir : %s (%s)" % [str(c.rules["tiers"][kind][tier + 1]).to_lower(), cost_], c.can_upgrade(kind)]
		"enlist":
			return ["Enrôler les prisonniers (%d)" % c.prisoners if c.prisoners > 0 else "", c.can_enlist()]
		"ransom":
			return ["Rançonner les prisonniers (%d pièces)" % (c.prisoners * int(c.rules["prisoners"]["ransom"])) if c.prisoners > 0 else "", true]
		"tend":
			return ["Soigner %d blessé%s (%d pièces)" % [c.hurt.size(), "s" if c.hurt.size() > 1 else "", c.hurt.size() * int(c.rules["camp"]["tend"]["price"])] if not c.hurt.is_empty() else "", c.can_tend()]
		"feast":
			return ["Une double ration pour tous (%d vivres)" % c.rules["camp"]["feast"]["food"], c.can_feast()]
		"hone":
			return ["Affûter toutes les lames (%d pièces)" % c.rules["camp"]["hone"]["price"] if not c.honed else "", c.can_hone()]
		"food":
			return ["Acheter %d vivres (%d pièces)" % [c.rules["food"]["count"], c.fare(c.rules["food"]["price"])], c.can_buy_food()]
		"care":
			return ["Soigner %s, qui boite (%d pièces)" % [c.steed_of(who)["name"], c.fare(c.rules["stable"]["care"])] if c.lame(who) else "", c.can_care(who)]
		"horse0", "horse1", "horse2":
			var n: int = int(id.right(1))
			var cost: int = c.horse_price(who, n)
			if cost < 0:
				return ["", false]
			var h: Dictionary = c.horses_here()[n]
			return ["%s\n%s (%d pièces)" % [c.steed_name(h), c.rules["stable"]["kinds"][h["kind"]]["say"], cost], c.can_buy_horse(who, n)]
		"weapon", "armor":
			var price: int = c.gear_price(who, id)
			if price < 0:
				return ["", false]
			return ["%s (%d pièces)" % ["Meilleure arme" if id == "weapon" else "Meilleure armure", price], c.can_buy_gear(who, id)]
		"take_quest":
			var q: int = c.quest_here()
			if c.quest >= 0 or q < 0:
				return ["", false]
			return ["Accepter (%d pièces, renommée +%d)" % [c.rules["quests"][q]["gold"], c.rules["quests"][q]["renown"]], c.can_take_quest()]
		"finish_quest":
			if c.quest < 0 or c.rules["quests"][c.quest]["village"] != c.place_here().get("name", ""):
				return ["", false]
			return ["Réclamer la récompense", c.can_finish_quest()]
	return ["", false]


# --- Jeu ----------------------------------------------------------------------

func nearest() -> int:
	var best: int = -1
	for i in _folk.size():
		if me.pos.distance_to(_folk[i].pos) < (TALK if best < 0 else me.pos.distance_to(_folk[best].pos)):
			best = i
	return best


## Le palefrenier amène le cheval dont on parle.
func _show_horse(i: int) -> void:
	var all: Array = campaign.horses_here()
	if i < all.size() and scene.for_sale != null:
		scene.for_sale.recoat(all[i]["coat"])


func talk(who: int) -> void:
	talking = who
	_capture(who < 0)
	me.velocity = Vector2.ZERO
	_refresh()


func _capture(on: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_E:
			talk(-1 if talking >= 0 else nearest())
		KEY_ESCAPE:
			if talking >= 0:
				talk(-1)
			else:
				host.leave_village.call_deferred()


func _process(delta: float) -> void:
	if talking < 0:
		var cmd: Command = host.player.command(me, null, delta)
		walk(cmd.move, cmd.sprint, delta)
	_stroll(delta)
	_greet(delta)
	# Le forgeron bat le fer, s'arrête quand on lui parle, puis s'y remet.
	scene.smith_works = talking != 3
	_views[4].stroke = scene.hammer()
	if talking != 3:
		_folk[3].yaw = lerp_angle(_folk[3].yaw, atan2(_anvil.x - _folk[3].pos.x, _anvil.y - _folk[3].pos.y), minf(1.0, 4.0 * delta))
	for b in scene.beasts:
		b.scare = me.pos
	for i in _views.size():
		var v: FighterView = _views[i]
		if i > 0:
			# On regarde passer l'étranger ; en conversation, on le regarde dans les yeux.
			var way: Vector2 = me.pos - v.fighter.pos
			if talking == i - 1:
				var eye: Vector3 = host.camera.position + host.camera.basis.x * host.camera.h_offset
				way = Vector2(eye.x, eye.z) - v.fighter.pos
			var turn: float = wrapf(atan2(way.x, way.y) - v.fighter.yaw, -PI, PI)
			v.gaze = turn if way.length() < 5.0 and absf(turn) < 1.9 else 0.0
			v.chat = 1.0 if talking == i - 1 else 0.0
		v.update_view(delta)
		_sole[i] = lerpf(_sole.get(i, 0.0), scene.ground.level(v.fighter.pos.x, v.fighter.pos.y), 1.0 - exp(-10.0 * delta))
		v.position.y = _sole[i]
	if not _brand.is_empty():
		(_brand[0] as Node3D).global_position = (_brand[2] as FighterView).hand_at("L")
	_camera(delta)
	_refresh()


## Chemin d'un passant ; les enfants se poursuivent le long de celui du paysan.
func _route(i: int) -> Array:
	return scene.plan["life"][i if i < 4 else 1]


## Un passant qu'on croise lance un mot, une fois par visite.
func _greet(delta: float) -> void:
	_hail_for -= delta
	_hail.modulate.a = move_toward(_hail.modulate.a, 1.0 if _hail_for > 0.0 and talking < 0 else 0.0, delta * 3.0)
	if _hail_for > -1.5 or talking >= 0:
		return
	for i in _passers.size():
		var u: Unit = _passers[i]["unit"]
		if _hailed.has(i) or me.pos.distance_to(u.pos) > 2.9:
			continue
		_hailed[i] = true
		var words: Array = (HOME_TALK if campaign.at_home() else CAMP_TALK) if _camp else ((UNWELCOME_DEAD_KIDS if campaign.origin == "mort" else UNWELCOME_BULL_KIDS if campaign.origin == "taureau" else UNWELCOME_TROLL_KIDS if campaign.origin == "troll" else UNWELCOME_KIDS) if life[i].has("run") and campaign.foreign() else _words[1]) if not _words.is_empty() and not (life[i].has("run") and not campaign.foreign()) else ORC_TALK if people[0]["model"] == "orc_chasseur" else (ELF_KIDS if life[i].has("run") else ELF_TALK) if people[0]["model"] == "elfe_lame_c" else (DWARF_KIDS if life[i].has("run") else DWARF_TALK) if people[0]["model"] == "nain_battant_b" else (GNOME_KIDS if life[i].has("run") else GNOME_TALK) if people[0]["model"] == "gnome_crochet_b" else (DEAD_KIDS if life[i].has("run") else DEAD_TALK) if people[0]["model"] == "mort_veilleur_b" else (BULL_KIDS if life[i].has("run") else BULL_TALK) if people[0]["model"] == "taureau_massier_d" else (TROLL_KIDS if life[i].has("run") else TROLL_TALK) if people[0]["model"] == "troll_peager_d" else NIGHT_TALK if dark else KIDS if life[i].has("run") else HAILS[campaign.rank_in(campaign.place_here().get("name", ""))]
		_hail.text = "« %s »" % words[(i + int(campaign.day)) % words.size()]
		_hail_for = 3.6
		return


## Les passants vont d'un point à l'autre, s'arrêtent un moment, et laissent passer le joueur.
func _stroll(delta: float) -> void:
	for i in _passers.size():
		var p: Dictionary = _passers[i]
		var u: Unit = p["unit"]
		var route: Array = _route(i)
		var kid: bool = life[i].has("run")
		u.velocity = Vector2.ZERO
		if life[i].has("still") or me.pos.distance_to(u.pos) < 1.3:
			continue
		p["wait"] -= delta
		if p["wait"] > 0.0:
			continue
		var way: Vector2 = route[p["next"]] - u.pos
		if way.length() < 0.15:
			p["next"] = (int(p["next"]) + 1) % route.size()
			p["wait"] = (4.0 if int(p["next"]) % 2 == 1 else 0.0) if not kid else (2.5 if int(p["next"]) == 1 else 0.0)
			continue
		u.velocity = way.normalized() * (2.7 if kid else STROLL)
		u.pos += u.velocity * delta
		u.yaw = lerp_angle(u.yaw, atan2(way.x, way.y), minf(1.0, 5.0 * delta))


## En conversation : on voit la personne de près, à hauteur d'yeux, et elle se tourne vers nous.
func _face(delta: float) -> void:
	var u: Unit = _folk[talking]
	var way: Vector2 = (me.pos - u.pos).normalized()
	u.yaw = lerp_angle(u.yaw, atan2(way.x, way.y), minf(1.0, 6.0 * delta))
	var head: Vector3 = _views[talking + 1].head_at()
	var side := Vector3(way.y, 0, -way.x)
	var wanted: Vector3 = head + Vector3(way.x, 0, way.y) * 1.75 + side * 0.42 + Vector3(0, 0.0, 0)
	var aim: Vector3 = head + Vector3(0, -0.22, 0)
	var wide: float = 42.0
	if talking == 4 and scene.for_sale != null:
		# Chez le palefrenier, c'est le cheval qu'on regarde : vu de trois quarts, l'homme devant.
		var horse: Vector3 = scene.for_sale.position
		var out: Vector2 = (u.pos - Vector2(horse.x, horse.z)).normalized()
		var best: float = INF
		for k: float in [0.5, -0.5, 0.15, -0.15, 0.9, -0.9]:
			var p: Vector2 = u.pos + out.rotated(k) * 2.6
			var off: float = scene.slide(p, 0.5).distance_to(p) * 10.0 + absf(k)
			if off < best:
				best = off
				wanted = Vector3(p.x, head.y + 0.1, p.y)
		aim = head.lerp(horse + Vector3(0, 1.45, 0), 0.55) + Vector3(0, -0.15, 0)
		wide = 52.0
		u.yaw = lerp_angle(u.yaw, atan2(wanted.x - u.pos.x, wanted.z - u.pos.y), minf(1.0, 9.0 * delta))
	var camera: Camera3D = host.camera
	camera.position = camera.position.lerp(wanted, 1.0 - exp(-7.0 * delta))
	camera.look_at(aim)
	camera.fov = lerpf(camera.fov, wide, 1.0 - exp(-7.0 * delta))
	camera.h_offset = -0.36    # la personne au tiers droit de l'image
	camera.v_offset = 0.0


func walk(move: Vector2, sprint: bool, delta: float) -> void:
	me.velocity = move * (RUN if sprint else WALK)
	me.pos = scene.heart + (me.pos + me.velocity * delta - scene.heart).limit_length(LIMIT - 3.5 if scene.heart == Vector2.ZERO else LIMIT)
	for u in _folk_all:
		var away: Vector2 = me.pos - u.pos
		if away.length() < 0.8:
			me.pos = u.pos + away.normalized() * 0.8
	me.pos = scene.slide(me.pos)
	if move.length() > 0.1:
		me.yaw = lerp_angle(me.yaw, atan2(move.x, move.y), minf(1.0, 12.0 * delta))


func _camera(delta: float) -> void:
	_views[0].visible = talking < 0
	# Une lueur douce près de la caméra : le visage de celui qui parle ne reste pas dans l'ombre.
	if _glow == null:
		_glow = OmniLight3D.new()
		_glow.light_color = Color("ffe0c0")
		_glow.omni_range = 3.5
		_glow.light_specular = 0.3
		add_child(_glow)
	_glow.light_energy = move_toward(_glow.light_energy, 2.4 if talking >= 0 else 0.0, delta * 6.0)
	_glow.visible = _glow.light_energy > 0.01
	_glow.position = host.camera.position + Vector3(0, 0.5, 0)
	if talking >= 0:
		_face(delta)
		return
	host.camera.fov = move_toward(host.camera.fov, _fov, 90.0 * delta)
	var yaw: float = host.player.cam_yaw
	var pitch: float = host.player.cam_pitch
	var forward := Vector3(sin(yaw), 0, cos(yaw))
	var pivot := Vector3(me.pos.x, 2.0, me.pos.y)
	var wanted: Vector3 = pivot - forward * 4.0 * cos(pitch) + Vector3(0, -sin(pitch) * 4.0 + 0.4, 0)
	var camera: Camera3D = host.camera
	camera.position = wanted if delta >= 1.0 else camera.position.lerp(wanted, 1.0 - exp(-18.0 * delta))
	camera.look_at(pivot + forward * 2.0 + Vector3(0, sin(pitch) * 2.0, 0))
	camera.h_offset = 0.0
	camera.v_offset = 0.0
