class_name Campaign
extends RefCounted
## La troupe sur la carte : déplacement, solde, recrues, rencontres. Aucun affichage.

var rules: Dictionary
var army: String = "valbrume"
var origin: String = "humain"   ## race de celui qui a fondé la troupe : sa ville de départ, ses premiers hommes, ses couleurs
var pos: Vector2
var goal: Vector2
var troops: Dictionary = {"melee": [0, 0, 0], "ranged": [0, 0, 0], "riders": [0, 0, 0]}   ## effectifs par grade
const KINDS: Dictionary = {"melee": "fantassins", "ranged": "tireurs", "riders": "cavaliers"}
const ORC_KINDS: Dictionary = {"melee": "cogneurs", "ranged": "lanceurs", "riders": "cavaliers"}
## Peuples alliés qui s'engagent chez eux : leur armée dans units.json, et comment on les nomme.
const FOLKS: Dictionary = {
	"elfe": {"army": "ramelune", "melee": "lames elfes", "ranged": "archers elfes", "riders": "cavaliers elfes", "one": "elfe", "many": "elfes", "join": "%d elfes de Ramelune prennent place à côté des vôtres."},
	"mort": {"army": "mille_veilles", "melee": "veilleurs", "ranged": "archers d'os", "riders": "cavaliers d'os", "one": "mort-vivant", "many": "morts-vivants", "join": "%d morts de Mille-Veilles secouent la terre et prennent le rang. Ils ne demandent pas quand on rentre."},
	"taureau": {"army": "hautes_jarres", "melee": "maillets", "ranged": "archers de corne", "riders": "cavaliers cornus", "one": "homme-taureau", "many": "hommes-taureaux", "join": "%d gaillards de Hautes-Jarres posent leur tour et prennent leur maillet. Prévoyez plus de soupe."},
	"troll": {"army": "pont_goulu", "melee": "péagers", "ranged": "haleurs", "riders": "cavaliers de rivière", "one": "troll", "many": "trolls", "join": "%d trolls de Pont-Goulu lèvent la barrière et vous suivent. Ils ont compté les ponts en chemin."},
	"nain": {"army": "sonnebraise", "melee": "battants nains", "ranged": "tireurs nains", "riders": "cavaliers nains", "one": "nain", "many": "nains", "join": "%d nains de Sonnebraise posent leur marteau près de votre feu."},
	"gnome": {"army": "tournecoque", "melee": "crocheteurs gnomes", "ranged": "tireurs gnomes", "riders": "cavaliers gnomes", "one": "gnome", "many": "gnomes", "join": "%d gnomes de Tournecoque se glissent dans la troupe. Comptez vos cuillères."},
}
var kin: Dictionary = no_kin()   ## parmi la troupe, ceux de chaque peuple : peuple -> groupe -> combien
var hurt: Array = []           ## blessés au chariot : [troupe, grade, jours de repos qu'il leur faut encore]
var spoils: Array = []         ## trophées pris aux chefs, que personne ne porte encore (numéros de bandes)
var company: Dictionary = {}        ## compagnons : nom court -> {since, bond, hurt, told}
var guard: bool = false            ## des sentinelles veillent sur le camp
var raid: bool = false             ## la bande tombe sur le camp en pleine nuit
var honed: bool = false        ## lames affûtées au camp : la prochaine bataille seulement
var tended: float = 0.0        ## jour à partir duquel la rebouteuse peut recommencer
var feasted: float = 0.0       ## jour à partir duquel on peut refaire bombance
var camping: bool = false      ## la troupe a monté ses tentes : le temps passe sans qu'elle marche
var troop_xp: Dictionary = {"melee": 0, "ranged": 0, "riders": 0}    ## expérience à dépenser en promotions
var gold: int = 0
var food: float = 0.0
var day: float = 1.0
var morale: float = 60.0            ## 0 à 100 : solde, vivres et victoires
var standing: Dictionary = {}       ## village -> estime, de 0 à rules.standing.max
var gifts: Dictionary = {}          ## village -> jour du prochain cadeau
var renown: int = 0                 ## grandit à chaque victoire, attire plus d'hommes
var prisoners: int = 0
var quest: int = -1                 ## quête en cours (indice dans les règles), -1 sinon
var quests_done: Array = []
var bands: Array[Dictionary] = []   ## {id, at: Vector2, to: Vector2, beaten}
var meet: int = -1                  ## bande rencontrée : voyage suspendu
var away_from: int = -1             ## bande qu'on vient de fuir : pas de nouvelle rencontre tant qu'on reste près
var met: int = -1                   ## gens croisés sur la route (indice dans les règles), -1 sinon
var fight: int = -1                 ## bande à affronter en quittant la rencontre, -1 sinon
var reply: String = ""              ## leur réponse, une fois le choix fait
var next_met: float = 4.0           ## jour à partir duquel on peut croiser quelqu'un
var last_met: Array = []            ## dernières rencontres : on ne recroise pas les mêmes tout de suite
var news: String = ""
var tilt: int = -1                  ## tournoi en cours : joute à venir (0 à 2), -1 sinon
var tilted: String = ""             ## dernier tournoi couru : on ne s'inscrit qu'une fois
var won: bool = false              ## le fort vient de tomber : la scène de victoire attend le jugement
var freed: bool = false            ## la vallée est libre, la campagne continue
var dues: int = 0                  ## versé chaque jour par un compagnon installé
var verdict: int = -1              ## sort du Percepteur (rules["free"]["verdicts"])
const WALLS: float = 50.0          ## à cette distance du fort, la troupe est dans ses murs
var lost_fort: bool = false        ## la Cohorte l'a repris : plus de part de la vallée
var heroes: Dictionary = {}         ## nom du joueur -> fiche du personnage
var party: Array = ["Joueur"]       ## joueurs présents, dans l'ordre des capitaines
var rng := RandomNumberGenerator.new()

## Les règles, telles que les vit une troupe : la Gauche a ses ennemis, ses quêtes et ses compagnons, et chaque ville de départ son voisinage.
static func load_rules(folk: String = "humain") -> Dictionary:
	var out: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign.json"))
	if out["folks"][folk]["side"] == "gauche":
		_patch(out, JSON.parse_string(FileAccess.get_file_as_string("res://data/gauche.json")))
	_patch(out, (out["folks"][folk] as Dictionary).get("patch", {}))
	return out


## Fusionne en profondeur ; « "3": {…} » vise le quatrième élément d'une liste.
static func _patch(base: Variant, over: Dictionary) -> void:
	for key: String in over:
		var at: Variant = int(key) if base is Array else key
		if over[key] is Dictionary and (base is Array or (base as Dictionary).has(key)):
			_patch(base[at], over[key])
		else:
			base[at] = over[key]


## Une nouvelle troupe, fondée par quelqu'un de cette race. Sans race : celle de l'armée.
func _init(army_id: String = "valbrume", seed_value: int = 1, folk: String = "") -> void:
	origin = folk if folk != "" else "orc" if army_id == "fer_serment" else "humain"
	rules = load_rules(origin)
	army = "fer_serment" if is_left() else "valbrume"
	rng.seed = seed_value
	var s: Dictionary = rules["start"]
	pos = home_at()
	goal = pos
	troops = {"melee": [int(s["melee"]), 0, 0], "ranged": [int(s["ranged"]), 0, 0], "riders": [int(s.get("riders", 0)), 0, 0]}
	if kin.has(origin):
		for kind: String in KINDS:
			kin[origin][kind] = count_of(kind)    # les premiers compagnons viennent de la même ville
	gold = s["gold"]
	food = s["food"]
	for i in rules["bands"].size():
		var at: Vector2 = _point(rules["bands"][i]["at"])
		bands.append({"id": i, "at": at, "to": at, "beaten": rules["bands"][i].get("road", false) or rules["bands"][i].get("late", false), "back": 0.0, "more": 0})
	news = rules.get("intro", "Le Percepteur rançonne la vallée. Rassemble des hommes, puis prends son fort.")


# --- Camp et race ---------------------------------------------------------------

## La troupe est-elle de la Gauche ?
func is_left() -> bool:
	return rules["folks"][origin]["side"] == "gauche"


## Ville de départ : on y commence, et on s'y replie après une défaite.
func home() -> String:
	return rules["folks"][origin]["home"]


func home_at() -> Vector2:
	for p: Dictionary in rules["places"]:
		if p["name"] == home():
			return _point(p["at"]) + Vector2(15, -18)
	return _point(rules["start"]["at"])


## Race d'un joueur ; tant qu'il n'a rien choisi, celle du fondateur.
func folk_of(player: String) -> String:
	return hero(player).get("folk", origin)


## Un joueur entre dans la troupe avec sa race. Ce choix ne change plus, et il reste dans le camp de la troupe.
func enroll(player: String, folk: String) -> void:
	if hero(player).has("folk"):
		return
	var known: Dictionary = rules["folks"]
	hero(player)["folk"] = folk if known.has(folk) and known[folk]["side"] == known[origin]["side"] else origin


## Ces gens-là sont-ils du camp d'en face ? Ils vendent, mais ne s'engagent pas.
func foreign() -> bool:
	return place_here().get("kind", "") == "village" and rules["folks"][place_here().get("folk", "humain")]["side"] != rules["folks"][origin]["side"]


## Noms des groupes de la troupe.
func kinds() -> Dictionary:
	return rules.get("kinds", ORC_KINDS if is_left() else KINDS)


## Armée dont la troupe porte les couleurs et l'étendard.
func colours() -> String:
	return rules["folks"][origin]["army"]


func _point(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


func count_of(kind: String) -> int:
	var t: Array = troops[kind]
	return int(t[0]) + int(t[1]) + int(t[2])


func soldiers() -> int:
	return count_of("melee") + count_of("ranged") + count_of("riders")


## Le commandement des joueurs fixe la taille de la troupe.
func max_soldiers() -> int:
	var total: int = int(rules["base_soldiers"]) + renown / int(rules["renown_per_place"])
	for player: String in party:
		total += int(hero(player)["cmd"]) * int(rules["per_command"])
	if holds_fort():
		total += int(rules["free"]["room"])
	return mini(total, int(rules["max_soldiers"]))


func band_rules(i: int) -> Dictionary:
	return rules["bands"][i]


func place_here() -> Dictionary:
	for p: Dictionary in rules["places"]:
		if pos.distance_to(_point(p["at"])) < 34.0:
			return p
	return {}


func travel(to: Vector2) -> void:
	if meet >= 0 or met >= 0 or won:
		return
	var size: Vector2 = _point(rules["map"])
	if tilt >= 0:
		tilt = -1
		news = "La troupe quitte le tournoi avant la fin."
	goal = to.clamp(Vector2(20, 20), size - Vector2(20, 20))
	camping = false


func moving() -> bool:
	return meet < 0 and met < 0 and pos.distance_to(goal) > 1.0


## Le temps ne passe que lorsque la troupe marche.
func step(dt: float) -> void:
	if meet >= 0 or met >= 0:
		camping = false
	if not (moving() or camping) or won:
		return
	var before: int = int(day)
	pos = pos.move_toward(goal, float(rules["speed"]) * dt)
	var span: float = dt / float(rules["day_seconds"]) * (float(rules["camp"]["pace"]) if camping else 1.0)
	var dusk: bool = light_hour() < 0.88
	day += span
	if camping and dusk and light_hour() >= 0.88 and _ambush():
		return
	_heal(span * (float(rules["camp"]["heal"]) * (float(rules["camp"]["guard"]["heal"]) if guard else 1.0) if camping else 1.0) * aid("odile", "heal", 1.0))
	if camping:
		morale = maxf(morale, minf(float(rules["camp"]["morale_max"]), morale + span * float(rules["camp"]["morale"])))
	if int(day) > before:
		_pay()
	if away_from >= 0 and pos.distance_to(bands[away_from]["at"]) > 70.0:
		away_from = -1
	for b in bands:
		var r: Dictionary = band_rules(b["id"])
		if b["beaten"]:
			_come_back(b, r)
			continue
		var home: Vector2 = _point(r["at"])
		var roam: float = r["roam"]
		if roam > 0.0:
			# Une bande assez forte prend la troupe en chasse, sans trop quitter son coin.
			if b["at"].distance_to(pos) < 140.0 and band_size(b["id"]) * 10 >= soldiers() * 7 and home.distance_to(pos) < roam * 2.2 and b["id"] != away_from:
				b["to"] = pos
			elif b["at"].distance_to(b["to"]) < 2.0:
				b["to"] = home + Vector2.from_angle(rng.randf() * TAU) * roam * sqrt(rng.randf())
			b["at"] = (b["at"] as Vector2).move_toward(b["to"], float(rules["speed"]) * 0.6 * dt)
		if r.get("late", false):
			_besiege(b, dt)
		if b["id"] != away_from and (b["at"] as Vector2).distance_to(pos) < 30.0:
			_met(b)
			return


	_welcome()
	# La nuit rapproche les gens : on se croise plus vite autour d'une lanterne.
	if day >= next_met - (2.0 if dark() else 0.0) and quiet():
		_cross()


## Nez à nez avec une bande. La Cohorte peut aussi nous trouver derrière nos murs, ou derrière ceux qu'elle a pris.
func _met(b: Dictionary) -> void:
	meet = b["id"]
	goal = pos
	var who: Array = [band_rules(meet)["name"], band_size(meet) + 1]
	news = "%s est sous vos murs : %d hommes, un bélier et des échelles." % who if siege() == "held" else "%s tient votre fort : %d hommes sur les remparts." % who if siege() == "assault" else "%s : %d hommes vous barrent la route." % who


## La rencontre en cours se joue-t-elle au fort ? « held » : nous le tenons ; « assault » : il est à prendre.
func siege() -> String:
	if meet < 0 or raid:
		return ""
	if band_rules(meet).get("boss", false):
		return "assault"
	if not band_rules(meet).get("late", false) or pos.distance_to(fort_at()) > WALLS + 20.0:
		return ""
	return "assault" if lost_fort else "held"


## Le fort change de nom avec ses maîtres.
func name_of(p: Dictionary) -> String:
	return rules.get("fort", "Fort de la Couronne") if p["kind"] == "fort" and holds_fort() else str(p["name"])


func holds_fort() -> bool:
	return freed and not lost_fort


func fort_at() -> Vector2:
	for p: Dictionary in rules["places"]:
		if p["kind"] == "fort":
			return _point(p["at"])
	return Vector2.ZERO


## Part de la vallée versée chaque jour à ceux qui tiennent le fort.
func tribute() -> int:
	if not holds_fort():
		return 0
	return int(rules["free"]["tribute"]) + (int(rules["free"]["verdicts"][verdict].get("tribute", 0)) if verdict >= 0 else 0)


## La Cohorte marche droit sur le fort, sans se soucier du reste.
func _besiege(b: Dictionary, dt: float) -> void:
	var fort: Vector2 = fort_at() + Vector2(0, 40)
	b["to"] = fort
	b["at"] = (b["at"] as Vector2).move_toward(fort, float(rules["speed"]) * float(rules["free"]["pace"]) * dt)
	if freed and not lost_fort and (b["at"] as Vector2).distance_to(fort) < 2.0:
		if pos.distance_to(fort_at()) < WALLS and b["id"] != away_from:
			_met(b)
			return
		lost_fort = true
		news = "%s a repris le fort. La vallée ne vous verse plus rien tant qu'elle s'y tient." % band_rules(b["id"])["name"]


## Le sort du Percepteur, choisi une seule fois.
func judge(k: int) -> void:
	if not won or verdict >= 0 or k < 0 or k >= rules["free"]["verdicts"].size():
		return
	verdict = k
	var v: Dictionary = rules["free"]["verdicts"][k]
	gold += int(v.get("gold", 0))
	renown += int(v.get("renown", 0))
	for p: Dictionary in rules["places"]:
		if p["kind"] == "village":
			_esteem(p["name"], int(v.get("standing", 0)))


## La scène est finie : la route reprend, et la Cohorte se met en marche dans quelques jours.
func onward() -> void:
	if not won or verdict < 0:
		return
	won = false
	goal = pos
	for b in bands:
		if band_rules(b["id"]).get("late", false):
			b["back"] = day + float(rules["free"]["host_days"])
	news = "Le fort est à vous : %d pièces par jour, et de la place pour %d hommes de plus." % [tribute(), int(rules["free"]["room"])]


## Peut-on monter les tentes ici ? Pas au village, ni sous le nez d'une bande.
func at_home() -> bool:
	return holds_fort() and pos.distance_to(fort_at()) < WALLS


func can_camp() -> bool:
	if at_home():
		return meet < 0 and met < 0 and not won and tilt < 0
	if meet >= 0 or met >= 0 or won or tilt >= 0 or not place_here().is_empty() or absf(pos.y - river(pos.x)) < 42.0:
		return false
	return bands.all(func(b: Dictionary) -> bool: return b["beaten"] or pos.distance_to(b["at"]) > float(rules["camp"]["away"]))


## Monter ou lever le camp.
func camp() -> void:
	if camping:
		camping = false
		news = "La troupe quitte le fort." if at_home() else "On plie les toiles. En route."
	elif can_camp():
		goal = pos
		camping = true
		news = "La troupe prend ses quartiers au fort. Derrière ces murs, personne ne vous surprendra." if at_home() else "Les tentes sont montées. Les hommes soufflent, les blessés se remettent."


## En pleine nuit, la bande la plus proche tente sa chance, si elle se croit assez nombreuse.
func _ambush() -> bool:
	if at_home():
		return false
	var rule: Dictionary = rules["camp"]["ambush"]
	var near: Dictionary = {}
	for b in bands:
		var r: Dictionary = band_rules(b["id"])
		if b["beaten"] or r.get("boss", false) or r.get("late", false) or b["id"] == away_from or band_size(b["id"]) * 10 < soldiers() * int(rule["bold"]):
			continue
		if (b["at"] as Vector2).distance_to(pos) < float(rule["reach"]) and (near.is_empty() or (b["at"] as Vector2).distance_to(pos) < (near["at"] as Vector2).distance_to(pos)):
			near = b
	if near.is_empty() or rng.randf() > float(rule["chance"]):
		return false
	near["at"] = pos + Vector2(26, -8)
	near["to"] = near["at"]
	meet = near["id"]
	raid = true
	goal = pos
	news = "%s attaque le camp en pleine nuit ! %s" % [band_rules(meet)["name"], "Les sentinelles ont donné l'alarme à temps." if guard else "Anselme les avait flairés : tout le monde est debout." if alert() else "Les hommes sortent des tentes à moitié équipés, les chevaux sont dessellés."]
	return true


func alert() -> bool:
	return guard or fit("anselme") and company["anselme"].get("bond", false)


## Des sentinelles : on n'est plus surpris, mais on se repose moins.
func post_guard() -> void:
	if camping:
		guard = not guard
		news = "Des hommes veillent autour des feux." if guard else "Tout le monde dort. Les blessés guérissent plus vite."


func can_tend() -> bool:
	return camping and not hurt.is_empty() and day >= tended and gold >= hurt.size() * int(rules["camp"]["tend"]["price"])


## Onguents et bandages : les blessés gagnent quelques jours.
func tend() -> void:
	if can_tend():
		gold -= hurt.size() * int(rules["camp"]["tend"]["price"])
		tended = day + 1.0
		news = "Les plaies sont propres. Ils se lèveront plus tôt."
		_heal(float(rules["camp"]["tend"]["days"]))


func can_feast() -> bool:
	return camping and day >= feasted and food >= float(rules["camp"]["feast"]["food"]) and morale < 100.0


func feast_camp() -> void:
	if can_feast():
		food -= float(rules["camp"]["feast"]["food"])
		morale = minf(100.0, morale + float(rules["camp"]["feast"]["morale"]))
		feasted = day + float(rules["camp"]["feast"]["every"])
		news = "On mange chaud, on chante faux. Le moral remonte."


func can_hone() -> bool:
	return camping and not honed and gold >= int(rules["camp"]["hone"]["price"])


func hone() -> void:
	if can_hone():
		gold -= int(rules["camp"]["hone"]["price"])
		honed = true
		news = "Toutes les lames sont passées à la meule. Elles mordront à la prochaine bataille."


## Le temps et le repos rendent les blessés à leur rang.
func _heal(days: float) -> void:
	var up: int = 0
	for h: Array in hurt:
		h[2] = float(h[2]) - days
		if float(h[2]) <= 0.0:
			troops[h[0]][int(h[1])] += 1
			up += 1
	if up > 0:
		hurt = hurt.filter(func(h: Array) -> bool: return float(h[2]) > 0.0)
		news = "Un blessé reprend sa place dans le rang." if up == 1 else "%d blessés reprennent leur place dans le rang." % up


## Ni village ni bande à portée de vue : la route est à ceux qui marchent.
func quiet() -> bool:
	for p: Dictionary in rules["places"]:
		if pos.distance_to(_point(p["at"])) < 90.0:
			return false
	for b in bands:
		if not b["beaten"] and pos.distance_to(b["at"]) < 120.0:
			return false
	return absf(pos.y - river(pos.x)) > 45.0


func _cross() -> void:
	met = _due()
	if met < 0:
		var open: Array = range(rules["encounters"].size()).filter(func(i: int) -> bool: return i not in last_met and not rules["encounters"][i].has("join") and not rules["encounters"][i].has("bond") and rules["encounters"][i].get("night", false) == dark())
		met = open[rng.randi() % open.size()]
	last_met.append(met)
	if last_met.size() > 4:
		last_met.pop_front()
	reply = ""
	goal = pos
	next_met = day + rng.randf_range(float(rules["encounter_days"][0]), float(rules["encounter_days"][1]))


## Un compagnon a quelque chose à régler, une fois qu'il a marché assez longtemps avec nous.
func _due() -> int:
	for i in rules["encounters"].size():
		var id: String = rules["encounters"][i].get("bond", "")
		if id == "" or not fit(id):
			continue
		if int(rules["encounters"][i].get("act", 1)) == 2:
			# Le dernier acte attend que la vallée soit libre.
			if freed and verdict >= 0 and company[id].get("told", false) and not company[id].get("settled", false) and day >= float(company[id].get("told_at", 0.0)) + float(rules["bond_days"]) * 0.6:
				return i
		elif not company[id].get("told", false) and day >= float(company[id]["since"]) + float(rules["bond_days"]):
			return i
	return -1


## Celui ou celle qui attend la troupe dans ce village, ou rien.
func waiting() -> String:
	if meet >= 0 or met >= 0 or won or tilt >= 0:
		return ""
	for id: String in rules["companions"]:
		if not company.has(id) and place_here().get("name", "") == rules["companions"][id]["at"] and renown >= int(rules["companions"][id]["renown"]):
			return id
	return ""


func hear() -> void:
	var id: String = waiting()
	for i in rules["encounters"].size():
		if id != "" and rules["encounters"][i].get("join", "") == id:
			met = i
			reply = ""
			goal = pos


## Le compagnon est là, et debout.
func fit(id: String) -> bool:
	return company.has(id) and not company[id].get("gone", false) and day >= float(company[id].get("hurt", 0.0))


## Ce qu'apporte un compagnon valide : la valeur de sa règle, plus forte une fois le lien noué.
func aid(id: String, key: String, without: float) -> float:
	return float(rules["companions"][id][key][bond(id)]) if fit(id) else without


## Force du lien : 0 au début, 1 une fois son affaire réglée, 2 quand il a choisi de rester.
func bond(id: String) -> int:
	return 2 if company[id].get("vow", false) else 1 if company[id].get("bond", false) else 0


## A-t-on de quoi choisir cela ?
func can_choose(k: int) -> bool:
	if met < 0 or reply != "" or k < 0 or k >= rules["encounters"][met]["choices"].size():
		return false
	var o: Dictionary = rules["encounters"][met]["choices"][k]
	var room: int = int(o.get("melee", 0)) + int(o.get("veteran", 0))
	return gold + int(o.get("gold", 0)) >= 0 and food + float(o.get("food", 0)) >= 0.0 and soldiers() >= int(o.get("men", 0)) and (room == 0 or soldiers() + room <= max_soldiers())


## Un choix, puis -1 pour reprendre la route.
func choose(k: int) -> void:
	if met >= 0 and k < 0 and reply != "":
		met = -1
		reply = ""
		if fight >= 0:
			_spring(fight)
			fight = -1
		return
	if not can_choose(k):
		return
	var o: Dictionary = rules["encounters"][met]["choices"][k]
	gold += int(o.get("gold", 0))
	food += float(o.get("food", 0))
	renown += int(o.get("renown", 0))
	morale = clampf(morale + float(o.get("morale", 0)), 0.0, 100.0)
	prisoners += int(o.get("prisoners", 0))
	troops["melee"][0] += int(o.get("melee", 0))
	troops["melee"][1] += int(o.get("veteran", 0))
	dues += int(o.get("dues", 0))
	for village: String in o.get("esteem", {}):
		_esteem(village, int(o["esteem"][village]))
	troop_xp["melee"] += int(o.get("drill", 0))
	fight = int(o.get("fight", -1))
	if o.has("recruit"):
		company[o["recruit"]] = {"since": day, "bond": false, "hurt": 0.0}
	var tied: String = rules["encounters"][met].get("bond", "")
	if company.has(tied) and int(rules["encounters"][met].get("act", 1)) == 2:
		company[tied]["settled"] = true
		company[tied]["vow"] = o.has("vow")
		company[tied]["gone"] = o.has("settle")
	elif company.has(tied):
		company[tied]["told"] = true
		company[tied]["told_at"] = day
		company[tied]["bond"] = o.has("bonded")
	reply = o["said"]
	news = "%s : « %s »" % [rules["encounters"][met]["who"], reply]
	# Le détour coûte des jours, donc de la solde et des vivres.
	var before: int = int(day)
	day += float(o.get("days", 0.0))
	for i in int(day) - before:
		_pay()


## La rencontre tourne mal : ceux du chemin barrent la route, d'autant plus nombreux que la troupe est grosse.
func _spring(i: int) -> void:
	var b: Dictionary = bands[i]
	b["beaten"] = false
	b["more"] = maxi(0, soldiers() * 6 / 10 - int(rules["bands"][i]["count"]))
	b["at"] = pos + Vector2(26, -8)
	b["to"] = b["at"]
	meet = i
	goal = pos
	news = "%s : %d hommes en armes." % [rules["bands"][i]["name"], band_size(i) + 1]


## Une bande sous les arbres ne se voit que de près, sauf celle qu'une quête désigne.
func seen(b: Dictionary) -> bool:
	if band_rules(b["id"]).get("boss", false) or meet == b["id"] or woods(b["at"]) < 0.10 or (b["at"] as Vector2).distance_to(pos) < (330.0 if fit("anselme") else 170.0):
		return true
	return quest >= 0 and rules["quests"][quest]["kind"] == "band" and int(rules["quests"][quest]["target"]) == int(b["id"])


## Effectif d'une bande : elle grossit à chaque fois qu'elle se reforme.
## Butin : une bande qui s'est reformée plus nombreuse a aussi pillé davantage.
func loot_of(i: int) -> int:
	return roundi(float(rules["bands"][i]["gold"]) * (1.0 + float(rules["loot_growth"]) * maxi(0, int(bands[i].get("more", 0)))))


## La troupe vaut-elle la garde du Percepteur ? Un vétéran compte pour une fois et demie une recrue, un mur en vaut un peu aussi.
func ready_for_fort() -> bool:
	for b in bands:
		if band_rules(b["id"]).get("boss", false):
			var ours: float = 0.0
			for kind: String in troops:
				for tier in 3:
					ours += int(troops[kind][tier]) * (1.0 + 0.25 * tier)
			var theirs: float = band_size(b["id"]) * (1.0 + 0.25 * int(band_rules(b["id"]).get("tier", 0)))
			return not b["beaten"] and ours >= theirs * 0.92 and morale >= 60.0
	return false


func band_size(i: int) -> int:
	return int(rules["bands"][i]["count"]) + int(bands[i].get("more", 0))


## Une bande vaincue se reforme loin de la troupe, sauf la garde du fort
## et celle qu'une quête en cours demande de vaincre.
func _come_back(b: Dictionary, r: Dictionary) -> void:
	if r.get("boss", false) or r.get("road", false) or (r.get("late", false) and not freed) or day < float(b.get("back", 0.0)) or pos.distance_to(_point(r["at"])) < 220.0:
		return
	if quest >= 0 and rules["quests"][quest]["kind"] == "band" and int(rules["quests"][quest]["target"]) == b["id"]:
		return
	b["beaten"] = false
	b["more"] = mini(8, int(b.get("more", 0)) + 2)
	b["at"] = _point(r["at"])
	b["to"] = b["at"]
	var c: Dictionary = chief_of(b["id"])
	if r.get("late", false):
		b["more"] = mini(int(rules["free"]["host_max"]) - int(r["count"]), int(b.get("raids", 0)) * int(rules["free"]["host_grows"]))
		b["raids"] = int(b.get("raids", 0)) + 1
		news = "%s est entrée dans la vallée : %d hommes marchent sur votre fort." % [r["name"], band_size(b["id"]) + 1]
		return
	news = "%s : on les signale de nouveau%s." % [r["name"], ", menés par %s" % c["name"] if not c.is_empty() else ", sous un chef sans nom"]


## Chaque jour : la solde puis les vivres. Les impayés et les affamés s'en vont.
func _pay() -> void:
	var due: int = ceili((soldiers() + hurt.size()) * float(rules["wage_per_soldier"]))
	var missing: String = ""
	gold += tribute() + dues
	food += aid("anselme", "hunt", 0.0)
	if gold >= due:
		gold -= due
	else:
		gold = 0
		missing = "La solde manque"
	var eaten: float = (soldiers() + hurt.size()) * float(rules["food"]["per_man_day"])
	if food >= eaten:
		food -= eaten
	else:
		food = 0.0
		missing = "Les vivres manquent"
	# Sans rien de particulier, le moral revient doucement vers la normale.
	morale = clampf(morale + (-12.0 if missing != "" else signf(60.0 - morale) * 2.0), 0.0, 100.0)
	if (missing != "" or morale < 25.0) and soldiers() > 0:
		var gone: int = _lose(maxi(1, soldiers() / 10))
		news = "%s : %d hommes s'en vont." % [missing if missing != "" else "Le moral est au plus bas", gone]


## Retire des hommes, les moins gradés d'abord.
func _lose(count: int) -> int:
	var gone: int = 0
	for tier in 3:
		for kind: String in ["melee", "ranged", "riders"]:
			var n: int = mini(count - gone, int(troops[kind][tier]))
			troops[kind][tier] -= n
			gone += n
	_tally()
	return gone


func _at_village() -> bool:
	return meet < 0 and place_here().get("kind", "") == "village"


# --- Estime des villages -------------------------------------------------------

## Rang de la troupe dans ce village, de 0 (de passage) à 3 (chez elle).
func rank_in(village: String) -> int:
	var rank: int = 0
	var all: Array = rules["standing"]["ranks"]
	for i in all.size():
		if int(standing.get(village, 0)) >= int(all[i]["from"]):
			rank = i
	return rank


## « amis du village (prix -20 %) ».
func rank_text(village: String) -> String:
	var r: Dictionary = rules["standing"]["ranks"][rank_in(village)]
	return str(r["name"]) + (" (prix -%d %%)" % roundi(float(r["off"]) * 100.0) if float(r["off"]) > 0.0 else "")


## Prix demandé ici : un village qui estime la troupe vend moins cher.
func fare(price: float) -> int:
	return roundi(price * (1.0 - float(rules["standing"]["ranks"][rank_in(place_here().get("name", ""))]["off"])))


func _esteem(village: String, points: int) -> void:
	if village != "":
		standing[village] = clampi(int(standing.get(village, 0)) + points, 0, int(rules["standing"]["max"]))


## Une bataille se sait dans les villages alentour.
func _word_spreads(points: int) -> void:
	for p: Dictionary in rules["places"]:
		if p["kind"] == "village" and pos.distance_to(_point(p["at"])) < float(rules["standing"]["near"]):
			_esteem(p["name"], points)


## Un village ami remplit les sacoches de la troupe, pas plus d'une fois tous les quelques jours.
func _welcome() -> void:
	var g: Dictionary = rules["standing"]["gift"]
	var village: String = place_here().get("name", "")
	if not _at_village() or rank_in(village) < int(g["rank"]) or day < float(gifts.get(village, 0.0)):
		return
	gifts[village] = day + float(g["days"])
	food += int(g["food"])
	news = "%s fête votre retour : %d vivres, sans rien demander." % [village, g["food"]]


static func no_kin() -> Dictionary:
	var out: Dictionary = {}
	for folk: String in FOLKS:
		out[folk] = {"melee": 0, "ranged": 0, "riders": 0}
	return out


## Le peuple qui s'engage ici : à Ramelune des elfes, à Sonnebraise des nains ; vide chez les humains.
func folk_here() -> String:
	var folk: String = place_here().get("folk", "")
	return folk if FOLKS.has(folk) else ""


## Comment s'appellent les recrues d'un groupe, ici.
func recruits(kind: String) -> String:
	return FOLKS[folk_here()][kind] if folk_here() != "" else kinds()[kind]


## Il n'y a jamais plus d'alliés que de soldats dans un groupe : les partants emmènent d'abord les humains.
func _tally() -> void:
	for kind: String in KINDS:
		var room: int = count_of(kind)
		for folk: String in kin:
			kin[folk][kind] = mini(int(kin[folk][kind]), room)
			room -= int(kin[folk][kind])


func can_recruit(kind: String) -> bool:
	var r: Dictionary = rules["recruit"][kind]
	if foreign():
		return false
	return _at_village() and gold >= fare(r["price"]) and soldiers() + hurt.size() + int(r["count"]) <= max_soldiers()


func recruit(kind: String) -> void:
	if not can_recruit(kind):
		return
	var r: Dictionary = rules["recruit"][kind]
	gold -= fare(r["price"])
	troops[kind][0] += int(r["count"])
	news = "%s : %d recrues rejoignent la bannière." % [place_here()["name"], r["count"]]
	if folk_here() != "":
		kin[folk_here()][kind] += int(r["count"])
		news = FOLKS[folk_here()]["join"] % r["count"]


func can_buy_food() -> bool:
	return _at_village() and gold >= fare(rules["food"]["price"])


func buy_food() -> void:
	if can_buy_food():
		gold -= fare(rules["food"]["price"])
		food += int(rules["food"]["count"])


func ransom() -> void:
	if _at_village() and prisoners > 0:
		gold += prisoners * int(rules["prisoners"]["ransom"])
		news = "%d prisonniers rendus contre rançon." % prisoners
		prisoners = 0


func can_enlist() -> bool:
	return _at_village() and prisoners > 0 and soldiers() + hurt.size() < max_soldiers()


## Les prisonniers enrôlés rejoignent comme recrues ; les anciens apprécient peu.
func enlist() -> void:
	if not can_enlist():
		return
	var n: int = mini(prisoners, max_soldiers() - soldiers() - hurt.size())
	prisoners -= n
	troops["melee"][0] += n
	morale = maxf(0.0, morale - 5.0)
	news = "%d prisonniers jurent fidélité à la bannière." % n


# --- Quêtes -------------------------------------------------------------------

## Quête que propose le village où l'on se trouve, ou -1.
func quest_here() -> int:
	if not _at_village():
		return -1
	var all: Array = rules["quests"]
	for i in all.size():
		if all[i]["village"] == place_here()["name"] and not i in quests_done:
			return i
	return -1


func can_take_quest() -> bool:
	return quest < 0 and quest_here() >= 0


func take_quest() -> void:
	if can_take_quest():
		quest = quest_here()
		news = "Parole donnée à %s." % rules["quests"][quest]["village"]


## La quête en cours peut être rendue ici et maintenant.
func can_finish_quest() -> bool:
	if quest < 0 or not _at_village():
		return false
	var q: Dictionary = rules["quests"][quest]
	if q["village"] != place_here()["name"]:
		return false
	match q["kind"]:
		"band":
			return bands[int(q["target"])]["beaten"]
		"food":
			return food >= float(q["amount"])
		"prisoners":
			return prisoners >= int(q["amount"])
	return false


func finish_quest() -> void:
	if not can_finish_quest():
		return
	var q: Dictionary = rules["quests"][quest]
	if q["kind"] == "food":
		food -= float(q["amount"])
	elif q["kind"] == "prisoners":
		prisoners -= int(q["amount"])
	gold += int(q["gold"])
	renown += int(q["renown"])
	morale = minf(100.0, morale + 5.0)
	quests_done.append(quest)
	quest = -1
	_esteem(q["village"], int(rules["standing"]["quest"]))
	news = "%s vous remercie : %d pièces, renommée +%d." % [q["village"], q["gold"], q["renown"]]


## Rappel de la quête en cours, pour la carte.
func quest_line() -> String:
	if quest < 0:
		return ""
	var q: Dictionary = rules["quests"][quest]
	var goal_text: String = ""
	match q["kind"]:
		"band":
			var who: String = rules["bands"][int(q["target"])]["name"]
			goal_text = "%s vaincus, revenir à %s" % [who, q["village"]] if bands[int(q["target"])]["beaten"] else "vaincre : %s" % who
		"food":
			goal_text = "apporter %d vivres à %s" % [q["amount"], q["village"]]
		"prisoners":
			goal_text = "amener %d prisonniers à %s" % [q["amount"], q["village"]]
	return "Quête : " + goal_text


## Grade le plus bas qui peut monter (0 ou 1), ou -1.
func promotable(kind: String) -> int:
	for tier in 2:
		if int(troops[kind][tier]) > 0:
			return tier
	return -1


func can_upgrade(kind: String) -> bool:
	var tier: int = promotable(kind)
	var u: Dictionary = rules["upgrade"]
	return meet < 0 and tier >= 0 and gold >= int(u["price"]) and int(troop_xp[kind]) >= int(u["xp"]) * mini(int(u["count"]), int(troops[kind][tier]))


func upgrade(kind: String) -> void:
	if not can_upgrade(kind):
		return
	var tier: int = promotable(kind)
	var n: int = mini(int(rules["upgrade"]["count"]), int(troops[kind][tier]))
	gold -= int(rules["upgrade"]["price"])
	troop_xp[kind] -= int(rules["upgrade"]["xp"]) * n
	troops[kind][tier] -= n
	troops[kind][tier + 1] += n
	news = "%d hommes passent %s." % [n, rules["tiers"][kind][tier + 1]]


# --- Personnages -------------------------------------------------------------

const XP_PER_LEVEL: int = 10
const ATTRIBUTE_MAX: int = 5


## Fiche d'un joueur : expérience, points placés, matériel et adresse aux armes.
func hero(player: String) -> Dictionary:
	if not heroes.has(player):
		heroes[player] = {"xp": 0, "vig": 0, "end": 0, "cmd": 0, "weapon": 0, "armor": 0, "one": 0, "two": 0}
	return heroes[player]


func level_of(player: String) -> int:
	return 1 + int(hero(player)["xp"]) / XP_PER_LEVEL


func free_points(player: String) -> int:
	var h: Dictionary = hero(player)
	return level_of(player) - 1 - int(h["vig"]) - int(h["end"]) - int(h["cmd"])


func spend(player: String, attribute: String) -> void:
	var h: Dictionary = hero(player)
	if free_points(player) > 0 and int(h[attribute]) < ATTRIBUTE_MAX:
		h[attribute] += 1


## Prix du matériel suivant, ou -1 s'il n'y a rien de mieux.
func gear_price(player: String, slot: String) -> int:
	var next: int = int(hero(player)[slot]) + 1
	var prices: Array = rules["gear"][slot]
	return fare(prices[next]) if next < prices.size() else -1


func can_buy_gear(player: String, slot: String) -> bool:
	var price: int = gear_price(player, slot)
	return _at_village() and price >= 0 and gold >= price


func buy_gear(player: String, slot: String) -> void:
	if not can_buy_gear(player, slot):
		return
	gold -= gear_price(player, slot)
	hero(player)[slot] += 1
	news = "%s s'équipe : %s de qualité %d." % [player, "arme" if slot == "weapon" else "armure", int(hero(player)[slot]) + 1]


## Les trois chevaux à vendre dans ce village : {name, kind, coat, price}. D'autres arrivent au bout de quelques jours.
func horses_here() -> Array:
	if not _at_village():
		return []
	var r: Dictionary = rules["stable"]
	var rng_ := RandomNumberGenerator.new()
	rng_.seed = hash("%s %d" % [place_here()["name"], int(day / float(r["stay"]))])
	var first: int = rng_.randi() % (r["names"] as Array).size()
	var out: Array = []
	for i in 3:
		var kind: int = i % (r["kinds"] as Array).size()
		out.append({"name": r["names"][(first + i * 5) % (r["names"] as Array).size()], "kind": kind, "coat": (first + i * 2) % (r["coats"] as Array).size(), "price": int(r["kinds"][kind]["price"])})
	return out


## Cheval du joueur, vide tant qu'il monte celui de la troupe.
func steed_of(player: String) -> Dictionary:
	return hero(player).get("steed", {})


## « Bruyère, coursier alezan ».
func steed_name(steed: Dictionary) -> String:
	return "%s, %s %s" % [steed["name"], rules["stable"]["kinds"][int(steed["kind"])]["name"], rules["stable"]["coats"][int(steed["coat"])]]


## Un cheval abattu au combat s'en relève, mais boite quelque temps.
func hurt_horse(player: String) -> void:
	if not steed_of(player).is_empty():
		hero(player)["steed"]["lame"] = day + float(rules["stable"]["lame_days"])
		news += " %s boite : un palefrenier saurait le soigner." % steed_of(player)["name"]


func lame(player: String) -> bool:
	return float(steed_of(player).get("lame", 0.0)) > day


func can_care(player: String) -> bool:
	return (_at_village() or camping) and lame(player) and gold >= fare(rules["stable"]["care"])


func care(player: String) -> void:
	if can_care(player):
		gold -= fare(rules["stable"]["care"])
		hero(player)["steed"].erase("lame")
		news = "%s est remis sur pied." % steed_of(player)["name"]


## Ce qu'il reste à payer : le palefrenier reprend l'ancien cheval. -1 : il n'est pas à vendre.
func horse_price(player: String, i: int) -> int:
	var all: Array = horses_here()
	if i < 0 or i >= all.size():
		return -1
	for h: Dictionary in heroes.values():
		if h.get("steed", {}).get("name", "") == all[i]["name"]:
			return -1
	var old: int = int(float(steed_of(player).get("price", 0)) * float(rules["stable"]["resale"]))
	return maxi(0, fare(all[i]["price"]) - old)


func can_buy_horse(player: String, i: int) -> bool:
	var price: int = horse_price(player, i)
	return price >= 0 and gold >= price


func buy_horse(player: String, i: int) -> void:
	if not can_buy_horse(player, i):
		return
	gold -= horse_price(player, i)
	var h: Dictionary = horses_here()[i]
	hero(player)["steed"] = h
	news = "%s monte désormais %s." % [player, steed_name(h)]


## Nom du tournoi qui se tient ici en ce moment, vide sinon. Chaque village tire au sort ses fêtes.
func tourney_here() -> String:
	return feast(place_here()["name"]) if _at_village() and not place_here().has("folk") else ""


func feast(village: String) -> String:
	if is_left():
		return ""    # pas d'orc dans la lice
	var r: Dictionary = rules["tourney"]
	var spell: int = int(day / float(r["every"]))
	var key: String = "%s %d" % [village, spell]
	return key if int(rand_from_seed(hash(key))[0]) % int(r["odds"]) == 0 else ""


func can_tilt() -> bool:
	return tilt >= 0 or (tourney_here() != "" and tourney_here() != tilted)


## S'avancer dans la lice : la première joute, ou la suivante.
func start_tilt() -> bool:
	if not can_tilt():
		return false
	if tilt < 0:
		tilt = 0
		tilted = tourney_here()
	return true


## Les deux camps de la joute à venir. À plusieurs, chacun court à son tour ; l'adversaire a le niveau de celui qui court.
func tilt_setups() -> Array:
	var foe: Dictionary = rules["tourney"]["foes"][tilt]
	var turn: int = tilt % party.size()
	var sheet: Dictionary = sheet_of(party[turn])
	var theirs: Dictionary = sheet.duplicate(true)
	theirs["vig"] = int(theirs["vig"]) + int(foe["vig"])
	theirs["steed"] = {"coat": [1, 3, 2][tilt], "breed": {}}
	var lists: Dictionary = {"place": "champs", "hour": site()["hour"] if site()["hour"] != "pluie" else "jour", "lists": true}
	return [{"army": army, "count": 0, "human": true, "duel": true, "joust": true, "rider": party[turn], "champion": turn, "site": lists, "heroes": party.map(func(p: String) -> Dictionary: return sheet_of(p)), "title": "Joute %d sur %d : %s contre %s" % [tilt + 1, rules["tourney"]["foes"].size(), party[turn], foe["name"]]},
		{"army": "valbrume", "count": 0, "rider": foe["name"], "color": foe["color"], "nerve": foe["nerve"], "heroes": [theirs], "loadouts": ["lance:" + foe["head"] if foe.has("head") else "lance"]}]


func settle_tilt(victory: bool) -> void:
	var all: Array = rules["tourney"]["foes"]
	var foe: Dictionary = all[tilt]
	var who: String = party[tilt % party.size()]
	if not victory:
		news = "%s vide les étriers face à %s. Le tournoi s'arrête là." % [who, foe["name"]]
		tilt = -1
		return
	gold += int(foe["gold"])
	renown += int(foe["renown"])
	hero(who)["xp"] += 3
	tilt += 1
	if tilt >= all.size():
		tilt = -1
		morale = minf(100.0, morale + 8.0)
		_esteem(place_here().get("name", ""), int(rules["standing"]["tourney"]))
		news = "%s remporte le tournoi ! %d pièces, et toute la vallée en parle." % [who, foe["gold"]]
	else:
		news = "%s désarçonne %s : %d pièces. Au suivant : %s." % [who, foe["name"], foe["gold"], all[tilt]["name"]]


## Après une bataille : chaque joueur gagne ses ennemis abattus (et de l'adresse avec son arme),
## les soldats gagnent de quoi monter en grade.
func reward(kills: Array, skills: Array, victory: bool) -> void:
	for n in party.size():
		var h: Dictionary = hero(party[n])
		var k: int = int(kills[n]) if n < kills.size() else 0
		h["xp"] += k + (4 if victory else 1)
		var skill: String = skills[n] if n < skills.size() else "two"
		h[skill] = mini(50, int(h[skill]) + k)
	for kind: String in troop_xp:
		troop_xp[kind] += roundi(count_of(kind) * (2 if victory else 1) * aid("brune", "drill", 1.0))


## Rompre le combat coûte de l'or ; impossible face à la garde du fort une fois au pied des murs.
func flee() -> void:
	if meet < 0 or raid:
		return
	var lost: int = mini(gold, 25)
	gold -= lost
	away_from = meet
	if band_rules(meet).get("road", false):
		# Une bande de passage ne reste pas sur la carte.
		bands[meet]["beaten"] = true
		away_from = -1
	meet = -1
	news = "Vous rompez le combat en abandonnant %d pièces." % lost


## Réglages des deux camps pour la bataille en cours.
func setups() -> Array:
	var r: Dictionary = band_rules(meet)
	var foe: String = r["army"]
	if foe == army:
		foe = "bandits"
	var ours: Dictionary = muster().merged({"site": site()})
	if raid and not alert():
		ours["horses"] = false
		ours["morale"] = float(ours["morale"]) - float(rules["camp"]["ambush"]["fright"])
	# Les compagnons qui se battent marchent avec la troupe, sous leur nom.
	ours["named"] = rules["companions"].keys().filter(func(id: String) -> bool: return fit(id) and rules["companions"][id].has("unit")).map(func(id: String) -> Dictionary: return (rules["companions"][id] as Dictionary).merged({"id": id}))
	return [ours,
		{"army": foe, "count": band_size(meet), "riders": mini(int(r.get("riders", 0)), band_size(meet) / 6), "boon": ["fer", "braise", "vigie"][meet % 3], "tiers": _foe_tiers(band_size(meet), int(r.get("tier", 0))), "band": r["name"]}.merged(_chief_setup(meet))]


## Notre côté de la bataille.
func muster() -> Dictionary:
	# Les grades, dans l'ordre où la bataille déploie : tireurs puis mêlée.
	var tiers: Array = []
	for kind: String in ["ranged", "melee", "riders"]:
		for tier in 3:
			for i in int(troops[kind][tier]):
				tiers.append(tier)
	var sheets: Array = party.map(func(player: String) -> Dictionary: return sheet_of(player))
	return {"army": army, "count": soldiers(), "ranged": count_of("ranged"), "riders": count_of("riders"), "boon": "fer", "human": true, "colours": colours(), "tiers": tiers, "kin": kin.duplicate(true), "edge": float(rules["camp"]["hone"]["damage"]) if honed else 1.0, "heroes": sheets, "morale": (morale - 60.0) * 0.4}


## Le chef d'une bande, s'il est encore libre : vide sinon (un lieutenant sans nom la mène).
func chief_of(i: int) -> Dictionary:
	return {} if day < float(bands[i].get("jailed", 0.0)) else band_rules(i).get("chief", {})


## Ce qu'il dit en nous voyant : tout dépend de la dernière fois.
func greeting(i: int) -> String:
	var c: Dictionary = chief_of(i)
	if c.is_empty():
		return ""
	return c[{"won": "again", "fled": "scar"}.get(bands[i].get("last", ""), "hello")]


func _chief_setup(i: int) -> Dictionary:
	var c: Dictionary = chief_of(i)
	if c.is_empty():
		return {}
	# Chaque fuite l'endurcit.
	var grudge: int = int(bands[i].get("grudge", 0))
	var sheet: Dictionary = {"vig": grudge, "end": grudge}
	if c.has("coat"):
		sheet["steed"] = {"coat": int(c["coat"]), "breed": {}}
	var out: Dictionary = {"chief": c, "line": greeting(i), "heroes": [sheet]}
	for key: String in ["color", "emblem"]:
		if c.has(key):
			out[key] = c[key]
	return out


## Le trophée d'un chef, pris une seule fois.
func _seize(i: int) -> String:
	var t: Dictionary = trophy(i)
	if t.is_empty() or i in spoils or heroes.values().any(func(h: Dictionary) -> bool: return i in h.get("trophies", [])):
		return ""
	spoils.append(i)
	return " Trophée : %s." % t["name"]


func trophy(i: int) -> Dictionary:
	return rules["bands"][i].get("chief", {}).get("trophy", {})


## Un joueur prend le premier trophée qui attend.
func claim(player: String) -> void:
	if spoils.is_empty():
		return
	var h: Dictionary = hero(player)
	var all: Array = h.get("trophies", []).duplicate()
	var i: int = int(spoils.pop_front())
	all.append(i)
	h["trophies"] = all
	news = "%s porte désormais : %s (%s)." % [player, trophy(i)["name"], trophy(i)["say"]]


## Après la bataille : pris, enfui avec sa rancune, ou vainqueur.
func _chief_fate(victory: bool, down: bool) -> String:
	var b: Dictionary = bands[meet]
	var c: Dictionary = chief_of(meet)
	var r: Dictionary = band_rules(meet)
	if c.is_empty() or r.get("boss", false):
		return ""
	var name_: String = str(c["name"])
	name_ = name_.left(1).to_upper() + name_.substr(1)
	if not victory:
		b["last"] = "won"
		return ""
	if not down:
		b["last"] = "fled"
		b["grudge"] = mini(int(rules["chief"]["grudge_max"]), int(b.get("grudge", 0)) + 1)
		return " %s s'est %s, et s'en souviendra." % [name_, "enfuie" if c.get("she", false) else "enfui"]
	var price: int = int(rules["chief"]["ransom"]) * (1 + int(r.get("tier", 0)))
	gold += price
	renown += int(rules["chief"]["renown"])
	b["last"] = "fled"
	b["grudge"] = 0
	b["jailed"] = day + float(rules["chief"]["jail_days"])
	return " %s est %s : %d pièces de prime." % [name_, "prise" if c.get("she", false) else "pris", price] + _seize(meet)


## Défier le chef : les personnages des joueurs contre lui et autant de ses lieutenants, sans la troupe.
func can_challenge() -> bool:
	var r: Dictionary = band_rules(meet) if meet >= 0 else {}
	return meet >= 0 and not raid and not r.get("boss", false) and not r.get("road", false) and not r.get("late", false) and not chief_of(meet).is_empty()


func challenge_setups() -> Array:
	var both: Array = setups()
	for s: Dictionary in both:
		s.merge({"count": 0, "ranged": 0, "riders": 0, "tiers": [], "duel": true}, true)
	both[0]["champion"] = 0
	both[0]["challenge"] = true
	both[0]["title"] = both[1]["line"]
	both[1]["captains"] = party.size() - 1
	# Un chef de métier, ou qui a déjà fui devant la troupe, se bat plus finement.
	both[1]["cunning"] = clampf(0.25 * int(bands[meet].get("grudge", 0)) + 0.2 * int(band_rules(meet).get("tier", 0)), 0.0, 1.0)
	return both


## Gagné : le chef est pris et sa bande se disperse, sans une perte. Perdu : on paie, et on s'en va la tête basse.
func settle_challenge(victory: bool) -> void:
	if meet < 0:
		return
	var b: Dictionary = bands[meet]
	var r: Dictionary = band_rules(meet)
	var name_: String = chief_of(meet)["name"]
	if victory:
		var fate: String = _chief_fate(true, true)
		var loot: int = int(r["gold"]) / 2
		gold += loot
		morale = minf(100.0, morale + 6.0)
		b["beaten"] = true
		b["back"] = day + float(rules["band_back_days"])
		news = "%s se dispersent sans combattre, en laissant %d pièces.%s" % [r["name"], loot, fate]
	else:
		var lost: int = mini(gold, int(rules["chief"]["stake"]))
		gold -= lost
		renown = maxi(0, renown - int(rules["chief"]["renown"]))
		morale = maxf(0.0, morale - 8.0)
		b["last"] = "won"
		away_from = meet
		news = "Défi perdu contre %s : %d pièces, et la troupe s'écarte en silence." % [name_, lost]
	meet = -1


func sheet_of(player: String) -> Dictionary:
	var s: Dictionary = hero(player).duplicate(true)
	s["folk"] = folk_of(player)
	if s.has("steed"):
		var breed: Dictionary = (rules["stable"]["kinds"][int(s["steed"]["kind"])] as Dictionary).duplicate()
		if lame(player):
			for key: String in rules["stable"]["lame"]:
				breed[key] = float(breed.get(key, 1.0)) * float(rules["stable"]["lame"][key])
		s["steed"]["breed"] = breed
	var gains: Dictionary = {}
	for i: int in s.get("trophies", []):
		gains[trophy(i)["gain"]] = float(gains.get(trophy(i)["gain"], 0.0)) + float(trophy(i)["by"])
	s["gains"] = gains
	return s


## Décor de la bataille : ce qui entoure la troupe sur la carte, à l'heure qu'il est.
func site() -> Dictionary:
	var place_: String = "foret" if woods(pos) > 0.10 else "landes"
	for p: Dictionary in rules["places"]:
		if pos.distance_to(Vector2(p["at"][0], p["at"][1])) < 190.0:
			place_ = "champs"
	if absf(pos.y - river(pos.x)) < 75.0:
		place_ = "gue"
	if siege() != "":
		place_ = "fort"
	var hour_: String = ["matin", "jour", "jour", "soir"][mini(3, int(light_hour() * 4.0))]
	if hash(int(day)) % 4 == 0:
		hour_ = "pluie"
	if meet >= 0 and band_rules(meet).get("boss", false):
		hour_ = "soir"    # le dernier combat se joue au couchant
	if raid and meet >= 0:
		return {"place": "camp", "hour": "nuit"}
	return {"place": place_, "hour": hour_, "held": siege() == "held", "folk": folk_at(pos)}


## Le peuple qui tient ces terres : celui du lieu le plus proche. Ses bornes et ses clôtures marquent le champ de bataille.
func folk_at(at: Vector2) -> String:
	var best: float = INF
	var who: String = "humain"
	for p: Dictionary in rules["places"]:
		var d: float = at.distance_to(Vector2(p["at"][0], p["at"][1]))
		if d < best:
			best = d
			who = p.get("folk", "humain")
	return who


## Heure du ciel, de 0 (aube) à 1. Un jour de solde passe en cinq secondes : la lumière, elle, met six jours à faire le tour,
## sinon la carte clignoterait. La même heure sert au champ de bataille.
func light_hour() -> float:
	return fposmod(day / 6.0 + 0.3, 1.0)


## Nuit noire : d'autres gens sur la route.
func dark() -> bool:
	return light_hour() >= 0.84 and light_hour() < 0.985


## Tracé de la rivière sur la carte.
static func river(x: float) -> float:
	return 420.0 + sin(x * 0.006) * 130.0 + sin(x * 0.017) * 30.0


static var _woods: FastNoiseLite


## Densité de la forêt sur la carte : sert au dessin et au choix du champ de bataille.
static func woods(at: Vector2) -> float:
	if _woods == null:
		_woods = FastNoiseLite.new()
		_woods.seed = 8
		_woods.frequency = 0.0035
	return _woods.get_noise_2d(at.x, at.y)


## Les bandes aguerries : tous leurs hommes ont un grade.
func _foe_tiers(count: int, tier: int) -> Array:
	var out: Array = []
	out.resize(count)
	out.fill(tier)
	return out


## `left` : soldats encore debout ou en fuite, par troupe et par grade.
func settle(victory: bool, left: Dictionary, foes_left: int = -1, chief_down: bool = false) -> void:
	if meet < 0:
		return
	var r: Dictionary = band_rules(meet)
	var fate: String = _chief_fate(victory, chief_down)
	honed = false
	raid = false
	# Un compagnon tombé n'est jamais perdu : il garde le chariot quelques jours.
	for id: String in left.get("named", []):
		if company.has(id):
			company[id]["hurt"] = day + 6.0
			fate += " %s est au chariot pour quelques jours." % rules["companions"][id]["name"]
	var before: int = soldiers()
	var fallen: Array = []   ## [troupe, grade] de chaque soldat tombé, les plus gradés d'abord
	for tier: int in [2, 1, 0]:
		for kind: String in troops:
			var kept: int = mini(int(troops[kind][tier]), int(left.get(kind, [0, 0, 0])[tier]))
			for i in int(troops[kind][tier]) - kept:
				fallen.append([kind, tier])
			troops[kind][tier] = kept
	# Tous les hommes à terre ne sont pas morts : une partie n'est que blessée et revient.
	var healed: int = int(fallen.size() * (float(rules["wounded"]["victory" if victory else "defeat"]) + aid("odile", "spared", 0.0)))
	for i in healed:
		troops[fallen[i][0]][fallen[i][1]] += 1
	# D'autres suivent au chariot, et reviendront après quelques jours.
	var care_: Dictionary = rules["wounded"].get("hurt", {"victory": 0.0, "defeat": 0.0, "days": [3, 7]})
	var carried: int = int(fallen.size() * float(care_["victory" if victory else "defeat"]))
	for i in range(healed, mini(fallen.size(), healed + carried)):
		hurt.append([fallen[i][0], fallen[i][1], rng.randf_range(float(care_["days"][0]), float(care_["days"][1]))])
	# Les alliés tombés se relèvent dans la même proportion que les autres.
	for folk: String in kin:
		for kind: String in KINDS:
			var had: int = int(kin[folk][kind])
			var upright: int = mini(had, int(left.get("kin", kin).get(folk, {}).get(kind, 0)))
			kin[folk][kind] = upright + roundi((had - upright) * float(healed + carried) / maxf(1.0, fallen.size()))
	_tally()
	var dead: int = before - soldiers() - mini(carried, maxi(0, fallen.size() - healed))
	if victory:
		bands[meet]["beaten"] = true
		bands[meet]["back"] = day + float(rules["band_back_days"])
		var loot: int = loot_of(meet)
		gold += loot
		food += band_size(meet) / 2 + int(r.get("food", 0))
		morale = minf(100.0, morale + 10.0)
		renown += band_size(meet)
		_word_spreads(int(rules["standing"]["win"]))
		prisoners += maxi(2, band_size(meet) / int(rules["prisoners"]["one_in"]))
		won = r.get("boss", false)
		freed = freed or won
		if r.get("late", false):
			bands[meet]["back"] = day + float(rules["free"]["host_back"])
			fate += " Votre bannière flotte de nouveau sur le fort." if lost_fort else " Le fort reste à vous."
			lost_fort = false
		news = "Le Percepteur est tombé. La vallée est libre !" if won else "%s : vaincus. Butin %d pièces, %d morts et %d blessés dans vos rangs." % [r["name"], loot, dead, hurt.size()] + fate
	else:
		# La bande aussi a souffert : la revanche est plus abordable.
		var foes: int = band_size(meet)
		if foes_left >= 0:
			var lost_by_them: int = (foes - foes_left) / 2
			bands[meet]["more"] = int(bands[meet].get("more", 0)) - mini(lost_by_them, foes / 3)
		# Un revers coûte cher, mais laisse de quoi repartir.
		var floor_: Dictionary = rules["after_defeat"]
		gold = maxi(gold / 2, int(floor_["gold"]))
		morale = maxf(float(floor_["morale"]), morale - 20.0)
		prisoners = 0
		_word_spreads(-int(rules["standing"]["loss"]))
		# Défaite : la troupe se replie au village de départ avec les rescapés.
		pos = home_at()
		goal = pos
		if soldiers() < int(floor_["soldiers"]):
			troops["melee"][0] += int(floor_["soldiers"]) - soldiers()
		food = maxf(food, float(floor_["food"]))
		news = rules.get("retreat", "Défaite. Vous vous repliez à " + home() + " avec %d hommes.") % soldiers()
		if r.get("road", false):
			bands[meet]["beaten"] = true
	meet = -1
	away_from = -1


# --- Sauvegarde et réseau ----------------------------------------------------

func to_dict() -> Dictionary:
	return {"v": 2, "army": army, "origin": origin, "pos": pos, "goal": goal, "troops": troops, "kin": kin, "troop_xp": troop_xp, "gold": gold, "food": food, "day": day, "morale": morale, "renown": renown, "prisoners": prisoners, "quest": quest, "quests_done": quests_done, "bands": bands, "meet": meet, "away": away_from, "news": news, "met": met, "reply": reply, "fight": fight, "next_met": next_met, "last_met": last_met, "won": won, "freed": freed, "verdict": verdict, "lost_fort": lost_fort, "tilt": tilt, "tilted": tilted, "heroes": heroes, "party": party, "standing": standing, "gifts": gifts, "hurt": hurt, "camping": camping, "honed": honed, "guard": guard, "company": company, "raid": raid, "spoils": spoils, "tended": tended, "feasted": feasted, "dues": dues}


func from_dict(d: Dictionary) -> void:
	# Avant la v0.49, le Camp de la Trêve s'appelait autrement et prêtait des orcs (« orcs ») :
	# ces hommes-là restent dans la troupe, comptés comme les autres fantassins.
	if str(d).contains("Camp des Parjures"):
		d = str_to_var(var_to_str(d).replace("Camp des Parjures", "Camp de la Trêve"))
	army = d["army"]
	var from: String = d.get("origin", "orc" if army == "fer_serment" else "humain")
	if from != origin:
		origin = from
		rules = load_rules(origin)
	pos = d["pos"]
	goal = d["goal"]
	troops = d["troops"].duplicate(true)
	troop_xp = d["troop_xp"].duplicate()
	# Les parties d'avant la v0.51 ne comptaient que les elfes.
	kin = no_kin()
	kin.merge((d.get("kin", {"elfe": d["elves"]} if d.has("elves") else {}) as Dictionary).duplicate(true), true)
	# Les parties d'avant la cavalerie.
	if not troops.has("riders"):
		troops["riders"] = [0, 0, 0]
		troop_xp["riders"] = 0
	gold = d["gold"]
	food = d["food"]
	day = d["day"]
	morale = d.get("morale", 60.0)
	renown = d.get("renown", 0)
	prisoners = d.get("prisoners", 0)
	tilt = d.get("tilt", -1)
	tilted = d.get("tilted", "")
	quest = d.get("quest", -1)
	if quest >= (rules["quests"] as Array).size():
		quest = -1
	quests_done = d.get("quests_done", []).duplicate()
	# Une partie d'une version plus ancienne ne connaît pas les dernières bandes : on garde celles du départ.
	var known: int = (d["bands"] as Array).size()
	var fresh: Array = bands.slice(known)
	bands.assign(d["bands"] + fresh)
	meet = d["meet"]
	away_from = d["away"]
	news = d["news"]
	met = d.get("met", -1)
	reply = d.get("reply", "")
	fight = d.get("fight", -1)
	next_met = d.get("next_met", day + 3.0)
	dues = int(d.get("dues", 0))
	last_met = d.get("last_met", []).duplicate()
	won = d["won"]
	freed = d.get("freed", won)
	verdict = d.get("verdict", -1)
	lost_fort = d.get("lost_fort", false)
	heroes = d["heroes"].duplicate(true)
	if not d.has("origin"):
		for player: String in heroes:
			heroes[player]["folk"] = origin    # avant la v0.53, on ne choisissait pas
	party = d["party"]
	standing = d.get("standing", {}).duplicate()
	gifts = d.get("gifts", {}).duplicate()
	hurt = d.get("hurt", []).duplicate(true)
	camping = d.get("camping", false)
	honed = d.get("honed", false)
	guard = d.get("guard", false)
	company = d.get("company", {}).duplicate(true)
	raid = d.get("raid", false)
	spoils = d.get("spoils", []).duplicate()
	tended = d.get("tended", 0.0)
	feasted = d.get("feasted", 0.0)


const SAVE: String = "user://campagne.sav"


func save(path: String = SAVE) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_var(to_dict())


static func has_save(path: String = SAVE) -> bool:
	return FileAccess.file_exists(path) and restore(path) != null


static func restore(path: String = SAVE) -> Campaign:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var d: Variant = f.get_var()
	if not d is Dictionary or (d as Dictionary).get("v", 0) != 2:
		return null
	var c := Campaign.new(d["army"], 1, d.get("origin", ""))
	c.from_dict(d)
	return c
