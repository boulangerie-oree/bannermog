class_name Campaign
extends RefCounted
## La troupe sur la carte : déplacement, solde, recrues, rencontres. Aucun affichage.

var rules: Dictionary
var army: String = "valbrume"
var pos: Vector2
var goal: Vector2
var melee: int = 0
var ranged: int = 0
var gold: int = 0
var day: float = 1.0
var bands: Array[Dictionary] = []   ## {id, at: Vector2, to: Vector2, beaten}
var meet: int = -1                  ## bande rencontrée : voyage suspendu
var away_from: int = -1             ## bande qu'on vient de fuir : pas de nouvelle rencontre tant qu'on reste près
var news: String = ""
var won: bool = false
var veterancy: float = 0.0          ## expérience moyenne de la troupe, 0 à 4
var heroes: Dictionary = {}         ## nom du joueur -> points d'expérience
var party: Array = ["Joueur"]       ## joueurs présents, dans l'ordre des capitaines
var rng := RandomNumberGenerator.new()


static func load_rules() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign.json"))


func _init(army_id: String = "valbrume", seed_value: int = 1) -> void:
	rules = load_rules()
	army = army_id
	rng.seed = seed_value
	var s: Dictionary = rules["start"]
	pos = _point(s["at"])
	goal = pos
	melee = s["melee"]
	ranged = s["ranged"]
	gold = s["gold"]
	for i in rules["bands"].size():
		var at: Vector2 = _point(rules["bands"][i]["at"])
		bands.append({"id": i, "at": at, "to": at, "beaten": false})
	news = "Le Percepteur rançonne la vallée. Rassemble des hommes, puis prends son fort."


func _point(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


func soldiers() -> int:
	return melee + ranged


func band_rules(i: int) -> Dictionary:
	return rules["bands"][i]


func place_here() -> Dictionary:
	for p: Dictionary in rules["places"]:
		if pos.distance_to(_point(p["at"])) < 34.0:
			return p
	return {}


func travel(to: Vector2) -> void:
	if meet >= 0 or won:
		return
	var size: Vector2 = _point(rules["map"])
	goal = to.clamp(Vector2(20, 20), size - Vector2(20, 20))


func moving() -> bool:
	return meet < 0 and pos.distance_to(goal) > 1.0


## Le temps ne passe que lorsque la troupe marche.
func step(dt: float) -> void:
	if not moving() or won:
		return
	var before: int = int(day)
	pos = pos.move_toward(goal, float(rules["speed"]) * dt)
	day += dt / float(rules["day_seconds"])
	if int(day) > before:
		_pay()
	if away_from >= 0 and pos.distance_to(bands[away_from]["at"]) > 70.0:
		away_from = -1
	for b in bands:
		if b["beaten"]:
			continue
		var r: Dictionary = band_rules(b["id"])
		var home: Vector2 = _point(r["at"])
		var roam: float = r["roam"]
		if roam > 0.0:
			# Une bande assez forte prend la troupe en chasse, sans trop quitter son coin.
			if b["at"].distance_to(pos) < 140.0 and int(r["count"]) * 10 >= soldiers() * 7 and home.distance_to(pos) < roam * 2.2 and b["id"] != away_from:
				b["to"] = pos
			elif b["at"].distance_to(b["to"]) < 2.0:
				b["to"] = home + Vector2.from_angle(rng.randf() * TAU) * roam * sqrt(rng.randf())
			b["at"] = (b["at"] as Vector2).move_toward(b["to"], float(rules["speed"]) * 0.6 * dt)
		if b["id"] != away_from and (b["at"] as Vector2).distance_to(pos) < 30.0:
			meet = b["id"]
			goal = pos
			news = "%s : %d hommes vous barrent la route." % [r["name"], r["count"] + 1]
			return


func _pay() -> void:
	var due: int = ceili(soldiers() * float(rules["wage_per_soldier"]))
	if gold >= due:
		gold -= due
		return
	gold = 0
	var gone: int = maxi(1, soldiers() / 10)
	var from_melee: int = mini(gone, melee)
	melee -= from_melee
	ranged = maxi(0, ranged - (gone - from_melee))
	news = "La solde manque : %d hommes s'en vont." % gone


func can_recruit(kind: String) -> bool:
	var r: Dictionary = rules["recruit"][kind]
	return meet < 0 and place_here().get("kind", "") == "village" and gold >= int(r["price"]) and soldiers() + int(r["count"]) <= int(rules["max_soldiers"])


func recruit(kind: String) -> void:
	if not can_recruit(kind):
		return
	var r: Dictionary = rules["recruit"][kind]
	gold -= int(r["price"])
	# Les nouveaux diluent l'expérience.
	veterancy *= float(soldiers()) / float(soldiers() + int(r["count"]))
	if kind == "melee":
		melee += int(r["count"])
	else:
		ranged += int(r["count"])
	news = "%s : %d recrues rejoignent la bannière." % [place_here()["name"], r["count"]]


## Rompre le combat coûte de l'or ; impossible face à la garde du fort une fois au pied des murs.
func flee() -> void:
	if meet < 0:
		return
	var lost: int = mini(gold, 25)
	gold -= lost
	away_from = meet
	meet = -1
	news = "Vous rompez le combat en abandonnant %d pièces." % lost


const XP_PER_LEVEL: int = 10
const MAX_LEVEL: int = 5


func level_of(player: String) -> int:
	return mini(MAX_LEVEL, int(heroes.get(player, 0)) / XP_PER_LEVEL)


## Après une bataille : chaque joueur gagne ses ennemis abattus, plus un bonus de victoire.
func reward(kills: Array, victory: bool) -> void:
	for n in party.size():
		var gained: int = (int(kills[n]) if n < kills.size() else 0) + (4 if victory else 1)
		heroes[party[n]] = int(heroes.get(party[n], 0)) + gained
	if victory:
		veterancy = minf(4.0, veterancy + 1.0)


## Réglages des deux camps pour la bataille en cours.
func setups() -> Array:
	var r: Dictionary = band_rules(meet)
	var foe: String = r["army"]
	if foe == army:
		foe = "bandits"
	return [{"army": army, "count": soldiers(), "ranged": ranged, "boon": "fer", "human": true, "skill": veterancy, "hero_levels": party.map(level_of)},
		{"army": foe, "count": int(r["count"]), "boon": ["fer", "braise", "vigie"][meet % 3]}]


## `alive_melee`, `alive_ranged` : soldats encore debout ou en fuite après la bataille.
func settle(victory: bool, alive_melee: int, alive_ranged: int) -> void:
	if meet < 0:
		return
	var r: Dictionary = band_rules(meet)
	var before: int = soldiers()
	melee = mini(melee, alive_melee)
	ranged = mini(ranged, alive_ranged)
	var dead: int = before - soldiers()
	if victory:
		bands[meet]["beaten"] = true
		gold += int(r["gold"])
		won = r.get("boss", false)
		news = "Le Percepteur est tombé. La vallée est libre !" if won else "%s : vaincus. Butin %d pièces, %d morts dans vos rangs." % [r["name"], r["gold"], dead]
	else:
		gold /= 2
		# Défaite : la troupe se replie au village de départ avec les rescapés.
		pos = _point(rules["start"]["at"])
		goal = pos
		if soldiers() < 8:
			melee = 8
			ranged = 0
		news = "Défaite. Vous vous repliez à Orée avec %d hommes." % soldiers()
	meet = -1
	away_from = -1


# --- Sauvegarde et réseau ----------------------------------------------------

func to_dict() -> Dictionary:
	return {"army": army, "pos": pos, "goal": goal, "melee": melee, "ranged": ranged, "gold": gold, "day": day, "bands": bands, "meet": meet, "away": away_from, "news": news, "won": won, "veterancy": veterancy, "heroes": heroes, "party": party}


func from_dict(d: Dictionary) -> void:
	army = d["army"]
	pos = d["pos"]
	goal = d["goal"]
	melee = d["melee"]
	ranged = d["ranged"]
	gold = d["gold"]
	day = d["day"]
	bands.assign(d["bands"])
	meet = d["meet"]
	away_from = d["away"]
	news = d["news"]
	won = d["won"]
	veterancy = d.get("veterancy", 0.0)
	heroes = d.get("heroes", {})
	party = d.get("party", ["Joueur"])


const SAVE: String = "user://campagne.sav"


func save(path: String = SAVE) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_var(to_dict())


static func has_save(path: String = SAVE) -> bool:
	return FileAccess.file_exists(path)


static func restore(path: String = SAVE) -> Campaign:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var d: Variant = f.get_var()
	if not d is Dictionary or not (d as Dictionary).has("bands"):
		return null
	var c := Campaign.new(d["army"])
	c.from_dict(d)
	return c
