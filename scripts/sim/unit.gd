class_name Unit
extends Fighter
## Un combattant au sein d'une armée : équipe, moral, place dans la formation.

var index: int = 0
var team: int = 0
var group: String = "melee"   ## hero, melee ou ranged
var morale: float = 70.0
var routed: bool = false
var fled: bool = false
var slot: int = 0
var target: int = -1
var was: Vector2 = Vector2.INF    ## position au pas précédent (retenue par les murs)
var within: bool = false           ## dans le fort (tenu à jour par la bataille)
var lofty: bool = false            ## sur le rempart ou ses escaliers
var haul: int = -1                 ## place au bélier, ou -1
var post: Vector2 = Vector2.INF   ## poste fixe sur un rempart
var rock: float = 0.0             ## quand il pourra jeter une autre pierre du rempart
var shooting: bool = false     ## le geste en cours est un tir
var kills: int = 0
var trampled: float = 0.0          ## jusqu'à quand un cheval ne peut plus le bousculer
var skill_damage: float = 1.0  ## expérience (campagne)
var skill_armor: float = 0.0
var tier: int = 0              ## grade d'un soldat de campagne
var revives: int = 2          ## fois où un ami peut encore le relever
var brain: SoldierAi
var cmd := Command.new()
var melee_stats: Dictionary
var ranged_stats: Dictionary = {}


func _init(unit_id: String, balance: Dictionary) -> void:
	super(unit_id, balance)
	melee_stats = stats
	group = stats["group"]
	if stats.has("ranged"):
		ranged_stats = stats.duplicate()
		ranged_stats.merge(stats["ranged"], true)


## En état de se battre.
func active() -> bool:
	return state != State.DEAD and not fled and not routed


## Présent sur le terrain (même en fuite).
func present() -> bool:
	return state != State.DEAD and not fled


## Grade d'un soldat (0 à 2) : plus solide et plus dangereux à chaque grade.
var id_named: String = ""         ## compagnon de campagne : ni compté ni perdu avec la troupe


func promote(grade: int) -> void:
	tier = grade
	skill_damage = 1.0 + 0.10 * grade
	skill_armor = 0.04 * grade
	wear("wear", grade)
	wear("steel", grade)
	damage_bonus = skill_damage
	armor_bonus = skill_armor


## Fiche d'un personnage de campagne : vigueur, endurance, matériel et adresse à son arme.
func develop(sheet: Dictionary) -> void:
	var skill: int = int(sheet.get("one" if melee_stats["shield"] else "two", 0))
	skill_damage = 1.0 + 0.06 * int(sheet.get("vig", 0)) + 0.10 * int(sheet.get("weapon", 0)) + 0.004 * skill
	skill_armor = 0.05 * int(sheet.get("armor", 0))
	wear("wear", int(sheet.get("armor", 0)))
	wear("steel", int(sheet.get("weapon", 0)))
	# Trophées pris aux chefs.
	var gains: Dictionary = sheet.get("gains", {})
	skill_damage += float(gains.get("damage", 0.0))
	skill_armor += float(gains.get("armor", 0.0))
	damage_bonus = skill_damage
	armor_bonus = skill_armor
	melee_stats = melee_stats.duplicate()
	for key: String in ["health", "stamina"]:
		melee_stats[key] = float(melee_stats[key]) * (1.0 + 0.10 * int(sheet.get("end", 0))) + float(gains.get(key, 0.0))
	for key: String in ["walk_speed", "sprint_speed"]:
		melee_stats[key] = float(melee_stats[key]) * (1.0 + float(gains.get("speed", 0.0)))
	stats = melee_stats
	health = melee_stats["health"]
	stamina = melee_stats["stamina"]
	var own: Dictionary = sheet.get("steed", {})
	if not own.is_empty():
		breed = own["breed"]
		coat = own["coat"]
		steed_max *= float(breed.get("health", 1.0))
		steed_health *= float(breed.get("health", 1.0))


const WEAR: Dictionary = {
	"centurion": {"ecu": "pavois", "epee": "fendoir"},
	"percepteur": {"ecu": "pavois"},
	"elfe_": {"ecu": "ecu_feuille", "epee": "lame_elfe", "epee_longue": "lame_elfe"},
	"nain_": {"ecu": "pavois_nain", "hache": "grand_marteau"},
	"mort_": {"ecu": "couvercle", "epee": "eteignoir", "hache": "faux_mort", "lance": "lance_cierge"},
	"taureau_": {"ecu": "plat", "epee": "maillet", "epee_longue": "maillet", "hache": "hache_croissant", "lance": "lance_taureau"},
	"troll_": {"ecu": "ecu_proue", "epee": "ancre", "epee_longue": "ancre", "hache": "grande_ancre", "lance": "gaffe"},
	"gnome_": {"ecu": "rondache_gnome", "epee": "crochet_gnome", "hache": "perche_moulinet", "lance": "lance_gnome"},
}


## Arme choisie par un joueur : multiplie dégâts, allonge et durées, change ce qu'on voit.
func equip(loadout: Dictionary) -> void:
	melee_stats = melee_stats.duplicate()
	for key: String in ["damage", "reach", "windup", "recovery"]:
		melee_stats[key] = float(melee_stats[key]) * float(loadout.get(key, 1.0))
	melee_stats["shield"] = loadout["shield"]
	var look: Dictionary = (melee_stats["look"] as Dictionary).duplicate()
	look.merge(loadout["look"], true)
	# Chaque peuple a ses formes : un elfe ne porte pas l'écu de Valbrume.
	for people: String in WEAR:
		if (look["model"] as String).begins_with(people):
			look["item"] = WEAR[people].get(look["item"], look["item"])
			look["shield"] = WEAR[people].get(look["shield"], look["shield"])
	melee_stats["look"] = look
	stats = melee_stats


## Palier de tenue (« wear ») ou d'arme (« steel »), 0 à 2 : la vue choisit le modèle qui va avec.
func wear(what: String, level: int) -> void:
	melee_stats = melee_stats.duplicate()
	melee_stats["look"] = (melee_stats["look"] as Dictionary).duplicate()
	melee_stats["look"][what] = level
	if not shooting:
		stats = melee_stats


## Prénom d'un compagnon, ou nom de troupe.
func called() -> String:
	return str(melee_stats["name"]).get_slice(" ", 0) if id_named != "" else str(melee_stats["name"])


## Autre tête pour le même personnage (rien ne change au combat).
func disguise(figures: Dictionary, head: String) -> void:
	var look: Dictionary = (melee_stats["look"] as Dictionary).duplicate()
	look["model"] = figures.get(look["model"], {}).get(head, look["model"])
	melee_stats = melee_stats.duplicate()
	melee_stats["look"] = look
	stats = melee_stats


func use_ranged(on: bool) -> void:
	if ranged_stats.is_empty() or state in [State.WINDUP, State.RELEASE, State.RECOVERY]:
		return
	shooting = on
	stats = ranged_stats if on else melee_stats
