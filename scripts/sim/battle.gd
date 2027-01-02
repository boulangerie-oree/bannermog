class_name Battle
extends RefCounted
## Arbitre d'une bataille rangée : coups, tirs, moral, ordres, étendards. Aucun affichage (serveur possible).

const CELL: float = 2.0
const GRAVITY: float = 9.8

var balance: Dictionary
var rules: Dictionary
var units: Array[Unit] = []
var teams: Array[Team] = []
var arrows: Array[Dictionary] = []
var events: Array[Dictionary] = []
var time: float = 0.0
var tick: int = 0
var rng := RandomNumberGenerator.new()
var pressure: PackedInt32Array = []   ## nombre d'ennemis en train de frapper chaque unité
var _grid: Dictionary = {}
var _arrow_id: int = 0
var grove: Grove = null               ## obstacles du champ, ou nul
var named: Array[int] = []           ## les compagnons de campagne qui se battent ici
var fort: Fort = null                 ## nul en rase campagne
var puppet: bool = false              ## copie chez un invité : l'état vient de l'hôte


## Armée de chaque peuple, et étendard de chaque armée.
const FOLK_ARMIES: Dictionary = {"humain": "valbrume", "elfe": "ramelune", "nain": "sonnebraise", "gnome": "tournecoque", "orc": "fer_serment", "mort": "mille_veilles", "taureau": "hautes_jarres", "troll": "pont_goulu"}
const EMBLEMS: Dictionary = {"valbrume": "couronne", "fer_serment": "anneau", "ramelune": "feuille", "sonnebraise": "cloche", "tournecoque": "spirale", "mille_veilles": "crane", "hautes_jarres": "taureau", "pont_goulu": "pont"}


static func load_rules() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/units.json"))


## `setups` : deux dictionnaires {army, count, boon?, color?, human?: bool, captains?: int, ranged?: int, loadouts?: Array, tiers?: Array, heroes?: Array, morale?: float}.
var duel: bool = false          ## deux joueurs face à face, sans troupe ni étendard

const FENCE: float = 8.6        ## clôture des badauds, de chaque côté
const RAIL: float = 24.0        ## demi-longueur de la barrière de la lice
const LANE: float = 1.15        ## chaque jouteur longe son côté de la barrière
var nerve: float = 0.17         ## joute : hésitation de l'ordinateur, en secondes
var joust: bool = false         ## duel à cheval et à la lance : le premier désarçonné a perdu


func _init(setups: Array, seed_value: int = 1, rules_data: Dictionary = {}) -> void:
	rng.seed = seed_value
	duel = setups[0].get("duel", false)
	joust = setups[0].get("joust", false)
	nerve = setups[1].get("nerve", 0.17)
	balance = Duel.load_balance()
	rules = rules_data if not rules_data.is_empty() else load_rules()
	for key: String in rules["units"]:
		var merged: Dictionary = (balance["fighters"][rules["units"][key]["base"]] as Dictionary).duplicate()
		merged.merge(rules["units"][key], true)
		balance["fighters"][key] = merged
	(balance["ai"] as Dictionary).merge(rules["ai"])
	if setups[0].get("site", {}).get("place", "") == "fort":
		fort = Fort.new(rules["fort"])
		if setups[0]["site"].get("held", false):
			fort.foe = 1
			fort.gate_max = float(rules["fort"]["held_gate"])    # nos charpentiers sont passés par là
			fort.gate = fort.gate_max
			fort.cover = float(rules["fort"]["held_cover"])
			fort.stone = float(rules["fort"]["held_stone"])
	elif not joust and (setups[0].get("site", {}).get("place", "") == "camp" or Grove.PLACES.has(setups[0].get("site", {}).get("place", ""))):
		grove = Grove.new(seed_value, rules["battle"]["radius"], setups[0]["site"]["place"])
	for i in setups.size():
		_deploy(i, setups[i])
	if fort != null:
		_garrison(teams[1 - fort.foe])
	pressure.resize(units.size())
	_rank()


func _deploy(i: int, setup: Dictionary) -> void:
	var army: Dictionary = rules["armies"][setup["army"]]
	var t := Team.new()
	t.index = i
	t.army = setup["army"]
	t.name = setup.get("band", army["name"])
	var colours: String = setup.get("colours", t.army)    # la troupe d'un elfe porte la feuille de Ramelune
	t.color = Color(str(setup.get("color", rules["armies"][colours]["color"])))
	t.emblem = setup.get("emblem", EMBLEMS.get(colours, "piece"))
	t.boon = setup.get("boon", "fer")
	t.banner_health = rules["banner"]["health"]
	t.aura_radius = float(rules["banner"]["radius"]) + float(rules["boons"][t.boon].get("radius", 0.0))
	teams.append(t)
	var facing: float = 0.0 if i == (fort.foe if fort != null else 0) else PI
	var forward := Vector2(sin(facing), cos(facing))
	var start: Vector2 = -forward * (float(balance["horse"]["joust_distance"]) if joust else 7.0 if duel else float(rules["battle"]["start_distance"]))
	if joust:
		start.x = -LANE if i == 0 else LANE
	t.leader = units.size()
	var captains: int = setup.get("captains", 0)
	var sheets: Array = setup.get("heroes", [])
	for n in 1 + captains:
		t.heroes.append(units.size())
		# Les capitaines se rangent de part et d'autre du chef.
		var aside: float = 0.0 if n == 0 else (2.2 if n % 2 == 1 else -2.2)
		# Chaque joueur a sa race.
		var people: String = str(sheets[n].get("folk", "")) if n < sheets.size() else ""
		_spawn(rules["armies"][FOLK_ARMIES[people]]["captain"] if FOLK_ARMIES.has(people) else army["captain"], i, start + forward * 2.0 + Vector2(-forward.y, forward.x) * aside, facing)
	# Les chefs se battent à cheval, sauf à l'assaut d'un fort et en duel.
	if setup.get("horses", true) and (not duel or joust) and fort == null:
		for h in t.heroes:
			units[h].climb(balance)
			units[h].pos += Vector2(-forward.y, forward.x) * (units[h].pos - start).dot(Vector2(-forward.y, forward.x)) * 0.4
	t.bearer = t.leader
	t.guides = {"melee": t.leader, "ranged": t.leader, "riders": t.leader}
	var count: int = setup["count"]
	var ranged: int = setup.get("ranged", roundi(count * float(rules["battle"]["ranged_share"])))
	# Les cavaliers ferment la marche de la liste ; devant un fort, ils se battent à pied.
	var riders: int = mini(int(setup.get("riders", 0)), count)
	# Compagnons de campagne : un nom, un visage, un rang dans la ligne.
	for who: Dictionary in setup.get("named", []):
		_spawn(who["unit"], i, start, facing)
		var mate: Unit = units[-1]
		mate.id_named = who["id"]
		mate.revives = 1
		named.append(mate.index)
		mate.disguise({mate.melee_stats["look"]["model"]: {"": who["model"]}}, "")
		mate.melee_stats["name"] = who["name"]
		mate.melee_stats["health"] = float(mate.melee_stats["health"]) * 1.6
		mate.health = mate.melee_stats["health"]
		mate.promote(int(who["tier"]))
	# Elfes, nains et gnomes servent dans la troupe commune : les premiers de chaque groupe.
	var kin: Dictionary = setup.get("kin", {})
	for n in count:
		var kind: String = "riders" if n >= count - riders else ("ranged" if n < ranged else "melee")
		var rank: int = n - (count - riders if kind == "riders" else (0 if kind == "ranged" else ranged))
		var side: Dictionary = army
		for folk: String in kin:
			if rank < int(kin[folk].get(kind, 0)):
				side = rules["armies"][Campaign.FOLKS[folk]["army"]]
				break
			rank -= int(kin[folk].get(kind, 0))
		_spawn(side[kind], i, start, facing)
		if n >= count - riders and fort == null:
			units[-1].climb(balance)
	t.start_count = count + 1 + captains + (setup.get("named", []) as Array).size()
	var loadouts: Array = setup.get("loadouts", [])
	if joust:
		t.champion = t.heroes[int(setup.get("champion", 0)) % t.heroes.size()]
		# Chacun garde son visage, mais le champion prend la lance et l'écu.
		var figure: PackedStringArray = str(loadouts[t.champion - t.leader] if loadouts.size() > t.champion - t.leader else "").split(":")
		loadouts = loadouts.duplicate()
		loadouts.resize(t.heroes.size())
		loadouts[t.champion - t.leader] = "lance" + (":" + figure[1] if figure.size() > 1 else "")
		for h in t.heroes:
			if h != t.champion:
				# Les amis regardent, devant la clôture de leur camp.
				units[h].steed = Fighter.Steed.NONE
				units[h].pos = Vector2(-6.4 if i == 0 else 6.4, -5.0 + 3.0 * (h - t.leader))
				units[h].yaw = PI / 2.0 if i == 0 else -PI / 2.0
			else:
				units[h].pos.x = start.x
	for n in t.heroes.size():
		if n >= loadouts.size():
			break
		# « arme:tête » : l'arme change les chiffres, la tête seulement l'apparence.
		var chosen: PackedStringArray = str(loadouts[n]).split(":")
		if rules["loadouts"].has(chosen[0]):
			units[t.heroes[n]].equip(rules["loadouts"][chosen[0]])
		if chosen.size() > 1:
			units[t.heroes[n]].disguise(rules["figures"], chosen[1])
	# Un chef connu : son nom, sa tête, son arme.
	var known: Dictionary = setup.get("chief", {})
	if not known.is_empty():
		var chief: Unit = units[t.leader]
		if known.has("loadout"):
			chief.equip(rules["loadouts"][known["loadout"]])
		chief.melee_stats = chief.melee_stats.duplicate()
		chief.melee_stats["name"] = known["name"]
		(chief.brain as SoldierAi).fencing.cunning = float(setup.get("cunning", 0.0))
		chief.melee_stats["look"] = (chief.melee_stats["look"] as Dictionary).duplicate()
		chief.melee_stats["look"]["model"] = known["model"]
		if chief.melee_stats["look"]["shield"] != "" and not (known["model"] as String).begins_with("centurion"):
			chief.melee_stats["look"]["shield"] = "rondache"
		chief.stats = chief.melee_stats
	# Ce qui a été gagné en campagne : fiches des joueurs, grades des soldats.
	for n in mini(sheets.size(), t.heroes.size()):
		units[t.heroes[n]].develop(sheets[n])
	var spirit: float = float(setup.get("morale", 0.0))
	if spirit != 0.0:
		for n in range(units.size() - count, units.size()):
			units[n].morale += spirit
	var tiers: Array = setup.get("tiers", [])
	for n in mini(tiers.size(), count):
		units[units.size() - count + n].promote(int(tiers[n]))
	var edge: float = float(setup.get("edge", 1.0))
	if edge != 1.0:
		# Lames affûtées au camp.
		for u in units:
			if u.team == i:
				var same: bool = u.stats == u.melee_stats
				u.melee_stats = u.melee_stats.duplicate()
				u.melee_stats["damage"] = float(u.melee_stats["damage"]) * edge
				if same:
					u.stats = u.melee_stats
	for g: String in t.orders:
		t.anchors[g] = start
		t.facings[g] = facing
	if not setup.get("human", false) and not duel:
		t.commander = CommanderAi.new()
	_rank()
	for u in units:
		if u.team == i and u.group != "hero":
			u.pos = slot_of(u)


## La garnison : les tireurs sur le chemin de ronde, les autres en rang derrière la porte.
func _garrison(t: Team) -> void:
	var n: int = 0
	t.anchors = {"melee": fort.at + Vector2(0, 11), "ranged": fort.at + Vector2(0, 10), "riders": fort.at + Vector2(0, 8)}
	for g: String in t.orders:
		t.orders[g] = Team.Order.HOLD
	var guards: int = 0
	var most: int = mini(8 if fort.foe == 1 else 2, int(t.counts["melee"]) / 3)
	for u in units:
		if u.team != t.index:
			continue
		if u.group == "ranged":
			u.post = fort.post(n)
			n += 1
		elif u.group == "melee" and guards < most:
			u.post = fort.guard(guards)     # deux lames à chaque créneau qu'une échelle peut prendre
			guards += 1
		if u.group == "hero":
			u.pos = fort.at + Vector2((u.index - t.leader) * 2.0, 10.0)
		else:
			u.pos = slot_of(u)
	for u in units:
		u.was = u.pos
		u.within = fort.inside(u.pos)
		u.lofty = fort.above(u.pos)


## Distance à parcourir entre deux combattants, murs compris.
func apart(a: Unit, b: Unit) -> float:
	return a.pos.distance_to(b.pos) if fort == null else fort.gap(a.pos, b.pos)


## Prochain pas vers un but, portes et escaliers compris.
func way(from: Vector2, goal: Vector2) -> Vector2:
	return goal if fort == null else fort.way(from, goal)


func _spawn(unit_id: String, team: int, at: Vector2, facing: float) -> void:
	var u := Unit.new(unit_id, balance)
	u.index = units.size()
	u.team = team
	u.pos = at
	u.yaw = facing
	u.morale = rules["morale"]["start"]
	u.brain = SoldierAi.new(balance["ai"][u.stats["ai"]], 1 + rng.randi() % 1000000)
	units.append(u)


# --- Ordres -----------------------------------------------------------------

## `by` : qui donne l'ordre (le chef par défaut). « Suivez-moi » fait suivre celui qui l'a crié.
func give_order(team: int, groups: Array, order: Team.Order, by: int = -1) -> void:
	var t: Team = teams[team]
	var chief: Unit = units[by if by >= 0 else t.leader]
	for g: String in groups:
		t.orders[g] = order
		t.guides[g] = chief.index
		if order == Team.Order.HOLD:
			t.anchors[g] = chief.pos
			t.facings[g] = chief.yaw
	_emit("order", chief.index)


## Celui que suit un groupe ; s'il est mort, un autre chef encore debout.
func guide_of(t: Team, g: String) -> Unit:
	var u: Unit = units[t.guides[g]]
	if u.present():
		return u
	for i in t.heroes:
		if units[i].present():
			return units[i]
	return u


## Place attribuée à une unité dans sa formation.
func slot_of(u: Unit) -> Vector2:
	if u.post != Vector2.INF:
		return u.post
	var t: Team = teams[u.team]
	var f: Dictionary = rules["formations"][t.formation]
	var anchor: Vector2 = t.anchors[u.group]
	var facing: float = t.facings[u.group]
	var back: float = 1.8 if u.group == "melee" else 6.5
	if t.orders[u.group] == Team.Order.FOLLOW:
		anchor = guide_of(t, u.group).pos
	var columns: int = f["columns"]
	var spacing: float = f["spacing"]
	var row: int = floori(float(u.slot) / columns)
	var in_row: int = mini(columns, int(t.counts[u.group]) - row * columns)
	var col: float = u.slot % columns - (in_row - 1) * 0.5
	var forward := Vector2(sin(facing), cos(facing))
	var right := Vector2(-forward.y, forward.x)
	if u.group == "riders":
		# À l'aile, sur deux rangs, avec la place qu'il faut à un cheval.
		columns = 4
		spacing = 2.6
		row = floori(float(u.slot) / columns)
		in_row = mini(columns, int(t.counts["riders"]) - row * columns)
		col = u.slot % columns - (in_row - 1) * 0.5 + 4.9
		back = -6.0    # un peu en avant : leur chef les voit
	var spot: Vector2 = anchor + right * col * spacing - forward * (back + row * spacing * 1.15)
	# Personne n'est au cordeau, et les bandes encore moins que les soldats.
	var loose: float = (0.42 if t.army == "bandits" else 0.11) * (0.35 if t.formation == "wall" else 1.0)
	spot += Vector2(sin(u.index * 12.9898), sin(u.index * 78.233)) * loose
	return spot if grove == null else grove.skirt(spot)


## Redistribue les places : les morts et les fuyards libèrent la leur.
func _rank() -> void:
	for t in teams:
		t.counts = {"melee": 0, "ranged": 0, "riders": 0}
	for u in units:
		if u.group != "hero" and u.active():
			u.slot = teams[u.team].counts[u.group]
			teams[u.team].counts[u.group] += 1


# --- Étendard ---------------------------------------------------------------

## Planter si porté, reprendre si planté et proche. Renvoie faux si impossible.
func use_banner(team: int, by: int = -1) -> bool:
	var t: Team = teams[team]
	var chief: Unit = units[by if by >= 0 else t.leader]
	if not chief.active():
		return false
	if t.banner == Team.Banner.CARRIED and t.planting <= 0.0 and t.bearer == chief.index:
		t.planting = rules["banner"]["plant_time"]
		return true
	if t.banner == Team.Banner.PLANTED and chief.pos.distance_to(t.banner_pos) <= float(rules["banner"]["pickup_range"]):
		t.banner = Team.Banner.CARRIED
		t.bearer = chief.index
		_emit("banner_up", chief.index)
		return true
	return false


func in_aura(u: Unit) -> bool:
	var t: Team = teams[u.team]
	return t.banner == Team.Banner.PLANTED and u.pos.distance_to(t.banner_pos) <= t.aura_radius


# --- Relever un ami ----------------------------------------------------------

## Le capitaine à terre le plus proche que `by` peut relever, ou nul.
func fallen_near(by: int) -> Unit:
	var helper: Unit = units[by]
	var best: Unit = null
	var reach: float = rules["battle"]["revive"]["range"]
	for i: int in teams[helper.team].heroes + named:
		var u: Unit = units[i]
		if u.team == helper.team and not u.alive() and u.revives > 0 and u.pos.distance_to(helper.pos) <= reach:
			reach = u.pos.distance_to(helper.pos)
			best = u
	return best


func use_revive(by: int) -> bool:
	var helper: Unit = units[by]
	var t: Team = teams[helper.team]
	var victim: Unit = fallen_near(by)
	if victim == null or not helper.active() or not t.revive.is_empty():
		return false
	t.revive = [victim.index, by, float(rules["battle"]["revive"]["time"])]
	return true


## Il faut rester près de lui sans être bousculé.
func _step_revive(t: Team, dt: float) -> void:
	if t.revive.is_empty():
		return
	var victim: Unit = units[t.revive[0]]
	var helper: Unit = units[t.revive[1]]
	if not helper.active() or helper.state in [Fighter.State.STAGGER, Fighter.State.DODGE] or helper.pos.distance_to(victim.pos) > float(rules["battle"]["revive"]["range"]) + 0.3:
		t.revive = []
		return
	t.revive[2] -= dt
	if t.revive[2] > 0.0:
		return
	t.revive = []
	victim.revives -= 1
	victim.routed = false
	victim.morale = maxf(victim.morale, 60.0)
	victim.health = float(victim.stats["health"]) * float(rules["battle"]["revive"]["health"])
	victim.stamina = victim.stats["stamina"]
	victim.invulnerable = 1.5
	victim.velocity = Vector2.ZERO
	victim.set_state(Fighter.State.IDLE)
	_emit("revived", helper.index, victim.index)


func _step_banner(t: Team, dt: float) -> void:
	var b: Dictionary = rules["banner"]
	var chief: Unit = units[t.bearer]
	if t.banner == Team.Banner.CARRIED:
		t.banner_pos = chief.pos
		if not chief.present():
			_drop_banner(t)
		elif t.planting > 0.0:
			if chief.state in [Fighter.State.STAGGER, Fighter.State.DODGE]:
				t.planting = 0.0
				_emit("banner_cancel", t.bearer)
				return
			t.planting -= dt
			if t.planting <= 0.0:
				t.banner = Team.Banner.PLANTED
				t.banner_pos = chief.pos + chief.forward() * 0.9
				_emit("banner_planted", t.bearer)
	elif t.banner == Team.Banner.PLANTED:
		# L'étendard cède quand les ennemis sont plus nombreux que les défenseurs autour de lui.
		var surplus: int = 0
		for u in units:
			if u.active() and u.pos.distance_to(t.banner_pos) <= float(b["drain_range"]):
				surplus += -1 if u.team == t.index else 1
		if surplus > 0:
			t.banner_health -= float(b["drain"]) * surplus * dt
			if t.banner_health <= 0.0:
				_drop_banner(t)


func _drop_banner(t: Team) -> void:
	t.banner = Team.Banner.FALLEN
	t.planting = 0.0
	for u in units:
		if u.team == t.index:
			u.morale += float(rules["morale"]["banner_fall"])
	_emit("banner_fallen", t.leader)


func _auras(dt: float) -> void:
	var b: Dictionary = rules["banner"]
	var m: Dictionary = rules["morale"]
	for u in units:
		if not u.present():
			continue
		var t: Team = teams[u.team]
		u.damage_bonus = u.skill_damage
		u.armor_bonus = u.skill_armor
		if in_aura(u):
			var boon: Dictionary = rules["boons"][t.boon]
			u.damage_bonus *= float(b["damage"]) * float(boon.get("damage", 1.0))
			u.armor_bonus += float(b["armor"]) + float(boon.get("armor", 0.0))
			u.morale += float(b["morale"]) * float(boon.get("morale", 1.0)) * dt
			u.stamina = minf(u.stats["stamina"], u.stamina + float(b["stamina"]) * dt)
		elif u.morale < float(m["start"]) and not u.routed:
			u.morale += float(m["recover"]) * dt
		if t.formation == "wall" and u.stats["shield"] and t.orders.get(u.group, Team.Order.CHARGE) != Team.Order.CHARGE:
			u.armor_bonus += float(rules["battle"]["wall_armor"])
		u.morale = clampf(u.morale, 0.0, 100.0)
		if u.group == "hero":
			continue
		if not u.routed and u.morale < float(m["rout_below"]):
			u.routed = true
			_emit("rout", u.index)
		elif u.routed and u.morale > float(m["rally_above"]):
			u.routed = false
			_emit("rally", u.index)


# --- Boucle -----------------------------------------------------------------

## `player_cmds` : index d'unité -> Command, pour les unités jouées par un humain.
func step(player_cmds: Dictionary, dt: float) -> void:
	events.clear()
	time += dt
	tick += 1
	if tick % 30 == 0:
		_rank()
	_count_pressure()
	for t in teams:
		for g: String in t.orders:
			if t.orders[g] == Team.Order.FOLLOW:
				# La formation pivote doucement derrière son chef.
				t.facings[g] = rotate_toward(t.facings[g], guide_of(t, g).yaw, 1.2 * dt)
		if t.commander != null:
			t.commander.step(self, t, dt)
	for u in units:
		if u.fled:
			continue
		if not u.alive():
			u.state_time += dt
			continue
		if player_cmds.has(u.index):
			u.cmd = player_cmds[u.index]
		elif (tick + u.index) % 3 == 0:
			# Les soldats réfléchissent 20 fois par seconde, à tour de rôle.
			u.cmd = u.brain.think(u, self, dt * 3.0)
		if joust and u.index == teams[u.team].champion and (calling() or winner() == u.team):
			u.cmd = (u.brain as SoldierAi).salute(u, self)
		u.step(u.cmd, dt, balance)
	_separate()
	for u in units:
		if u.mounted() and u.alive():
			_trample(u)
	if grove != null:
		for u in units:
			if u.present():
				u.pos = grove.detour(u)
	if fort != null:
		_step_ram(dt)
		_step_ladders(dt)
		if tick % 12 == 0:
			_stones()
		_walls()
	for u in units:
		if u.state == Fighter.State.RELEASE and not u.has_hit and u.progress() >= 0.5:
			u.has_hit = true
			if u.shooting:
				_shoot(u)
			else:
				_swing(u)
	_step_arrows(dt)
	for t in teams:
		_step_banner(t, dt)
		_step_revive(t, dt)
	if tick % 6 == 0:
		_auras(dt * 6.0)


## Joute : on ne traverse ni la barrière, ni la clôture des badauds.
static func lane(at: Vector2) -> Vector2:
	var x: float = absf(at.x)
	if absf(at.y) < RAIL + 0.6 and x < 0.8:
		x = 0.8
	elif absf(at.y) < 15.0 and x > FENCE - 1.2 and x < FENCE + 2.2:
		x = FENCE - 1.2 if x < FENCE + 0.4 else FENCE + 2.2
	return Vector2(x * (-1.0 if at.x < 0.0 else 1.0), at.y)


## Joute : le héraut présente les cavaliers, personne ne bouge encore.
func calling() -> bool:
	return joust and time < float(balance["horse"]["joust_call"])


## -1 tant que la bataille continue, sinon l'équipe gagnante.
func winner() -> int:
	if joust:
		for t in teams:
			var u: Unit = units[t.champion]
			if not u.alive() or u.steed != Fighter.Steed.RIDDEN:
				return 1 - t.index
		return -1
	if active_count(1) == 0:
		return 0
	if active_count(0) == 0:
		return 1
	return -1


func active_count(team: int) -> int:
	var n: int = 0
	for u in units:
		if u.team == team and u.active():
			n += 1
	return n


func average_morale(team: int) -> float:
	var n: int = 0
	var sum: float = 0.0
	for u in units:
		if u.team == team and u.active():
			n += 1
			sum += u.morale
	return sum / n if n > 0 else 0.0


func nearest_enemy(of_team: int, at: Vector2, limit: float = INF, spread: bool = false, shoot: bool = false) -> Unit:
	var best: Unit = null
	var best_score: float = limit
	var within: bool = fort != null and fort.inside(at)
	var lofty: bool = fort != null and fort.above(at)
	var shut: bool = fort != null and fort.shut()
	for u in units:
		if u.team == of_team or not u.present():
			continue
		var score: float = u.pos.distance_to(at)
		if fort != null:
			# Même règle que Fort.sees et Fort.gap, avec ce que l'on sait déjà de chacun.
			if u.within != within and not (shoot and (lofty or u.lofty)):
				if shoot or shut:
					continue
				if not fort.in_pass(at) and not fort.in_pass(u.pos):
					score += 6.0
			elif u.lofty != lofty and not shoot:
				score += 8.0
		if score >= best_score:
			continue
		if u.routed:
			score += 12.0
		if spread:
			# Évite que toute la ligne se jette sur le même ennemi.
			score += pressure[u.index] * 1.5
		if score < best_score:
			best_score = score
			best = u
	return best


## Un camarade se tient juste devant, sur le chemin de `goal`.
func ally_ahead(me: Unit, goal: Vector2) -> bool:
	var way: Vector2 = (goal - me.pos).normalized()
	var c: Vector2i = _cell(me.pos)
	for x in range(-1, 2):
		for y in range(-1, 2):
			for o: Unit in _grid.get(c + Vector2i(x, y), []):
				if o == me or o.team != me.team or not o.present():
					continue
				var to: Vector2 = o.pos - me.pos
				var along: float = to.dot(way)
				if along > 0.2 and along < 1.6 and absf(to.cross(way)) < 0.7:
					return true
	return false


func _count_pressure() -> void:
	pressure.fill(0)
	for u in units:
		if u.target >= 0 and not u.shooting and (u.state == Fighter.State.WINDUP or u.state == Fighter.State.RELEASE):
			pressure[u.target] += 1


func _cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.y / CELL))


func _separate() -> void:
	_grid.clear()
	for u in units:
		if u.present():
			var c: Vector2i = _cell(u.pos)
			if not _grid.has(c):
				_grid[c] = []
			_grid[c].append(u)
	for c: Vector2i in _grid:
		var here: Array = _grid[c]
		for offset: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
			if not _grid.has(c + offset):
				continue
			var other: Array = _grid[c + offset]
			for i in here.size():
				for j in range(i + 1 if offset == Vector2i.ZERO else 0, other.size()):
					var a: Unit = here[i]
					var b: Unit = other[j]
					var delta: Vector2 = b.pos - a.pos
					var d: float = delta.length()
					# On garde ses distances : plus avec l'ennemi (place pour frapper), moins dans un mur de boucliers.
					var room: float = 1.35
					if a.team == b.team:
						room = 0.85 if teams[a.team].formation == "wall" else 1.15
						if a.haul >= 0 and b.haul >= 0:
							room = 0.6      # épaule contre épaule sous le toit du bélier
					if a.mounted() or b.mounted():
						room = 1.7 if a.mounted() and b.mounted() else 1.3
					if d < room:
						var push: Vector2 = (delta / d if d > 0.001 else Vector2.RIGHT) * (room - d) * 0.35
						# Ceux qui poussent le bélier ne cèdent pas la place aux leurs.
						var firm: bool = a.team == b.team and (a.haul >= 0) != (b.haul >= 0)
						# Un homme à pied s'écarte devant un cheval, pas l'inverse.
						if (not firm or a.haul < 0) and (not a.mounted() or b.mounted()):
							a.pos -= push
						if (not firm or b.haul < 0) and (not b.mounted() or a.mounted()):
							b.pos += push
	var radius: float = rules["battle"]["radius"]
	if joust:
		for u in units:
			u.pos = lane(u.pos)
	for u in units:
		if u.present() and u.pos.length() > radius:
			if u.routed:
				u.fled = true
				_emit("fled", u.index)
			else:
				u.pos = u.pos.limit_length(radius)


## Personne ne traverse un mur ; les fuyards du fort s'échappent par la poterne.
func _walls() -> void:
	fort.crew = 0
	for u in units:
		if not u.present():
			if not u.alive() and u.was != Vector2.INF and fort.climbing(u.pos):
				# Tombé de l'échelle.
				u.pos.y = move_toward(u.pos.y, fort.at.y - 4.6, 0.12)
				u.was = u.pos
			continue
		if u.haul < 0 and (u.group != "hero" or u.pos.y > fort.at.y + fort.ram - 1.0):
			u.pos = fort.skirt(u.pos)
		u.pos = fort.confine(u.was, u.pos)
		u.was = u.pos
		u.within = fort.inside(u.pos)
		u.lofty = fort.above(u.pos)
		if u.team == fort.foe and fort.in_pass(u.pos):
			fort.crew += 1
		if u.routed and u.pos.distance_to(fort.at + Fort.POSTERN) < 2.0:
			u.fled = true
			_emit("fled", u.index)


## Le bélier : quatre hommes le poussent à l'abri de son toit, puis le balancent contre la porte.
func _step_ram(dt: float) -> void:
	if not fort.shut():
		return
	if tick % 15 == 0:
		_man_ram()
	fort.pushers = 0
	var hand: Unit = null
	for u in units:
		if u.team != fort.foe or not u.active():
			continue
		var l: Vector2 = u.pos - fort.at - Vector2(0.0, fort.ram)
		if (u.haul >= 0 and u.pos.distance_to(fort.bar(u.haul)) < 0.9) or (u.group == "hero" and absf(l.x) < 1.1 and l.y < -1.2 and l.y > -4.0):
			fort.pushers += 1
			hand = u
	if fort.pushers == 0:
		return
	var force: float = minf(fort.pushers, 5.0)
	if fort.ram < Fort.RAM_END:
		fort.ram = minf(Fort.RAM_END, fort.ram + force * float(fort.plan["push"]) * dt)
		fort.swing = 0.0
		return
	fort.swing += dt / float(fort.plan["period"])
	if fort.swing >= 1.0:
		fort.swing = 0.0
		_batter(hand, float(fort.plan["damage"]) * force / 4.0, "ram")


## Les échelles : dressées par ceux qui sont au pied, repoussées par ceux qui tiennent le créneau.
func _step_ladders(dt: float) -> void:
	for k in 4:
		if fort.up[k] < 0.0:
			fort.up[k] = minf(0.0, fort.up[k] + dt / float(fort.ropes["again"]))
			continue
		var top: Vector2 = fort.at + Vector2(Fort.LADDERS[k], 1.3)
		var hands: int = 0
		var guard: float = 0.0
		var breach: bool = false
		for u in units:
			if not u.active() or absf(u.pos.x - top.x) > 2.4:
				continue
			if u.team == fort.foe:
				hands += int(u.pos.distance_squared_to(fort.foot(k)) < 5.8)
				breach = breach or (u.within and u.lofty and u.pos.distance_squared_to(top) < 9.0)
			elif u.lofty and absf(u.pos.x - top.x) < 1.3 and not fort.climbing(u.pos):
				guard += float(fort.ropes["hero" if u.group == "hero" else "soldier"])
		if fort.up[k] < 1.0:
			var was: float = fort.up[k]
			fort.up[k] = minf(1.0, was + dt * mini(hands, 4) / float(fort.ropes["raise"])) if hands > 1 else maxf(0.0, was - dt * 0.15)
			if fort.up[k] >= 1.0:
				_emit("ladder_up", k)
			continue
		fort.shove[k] = clampf(fort.shove[k] + (guard if guard > 0.0 and not breach else -0.3) * dt, 0.0, 1.0)
		if fort.shove[k] < 1.0:
			continue
		fort.shove[k] = 0.0
		fort.up[k] = -1.0
		_emit("ladder_down", k)
		for u in units:
			if u.alive() and fort.climbing(u.pos) and Fort.ladder(u.pos - fort.at) == k:
				var damage: float = Combat.wound(u, float(fort.ropes["fall"]) * fort.height(u.pos) / Fort.TOP)
				if u.alive():
					u.set_state(Fighter.State.STAGGER, 1.0)
					_emit("fall", u.index, u.index, damage)
				else:
					_emit("kill", u.index, u.index, damage)
					_on_death(u, u)


## Ceux qui gardent un créneau jettent des pierres sur ce qui s'amasse au pied de l'échelle.
func _stones() -> void:
	for u in units:
		if u.team == fort.foe or u.group != "melee" or not u.lofty or not u.active() or u.rock > time or u.state != Fighter.State.IDLE:
			continue
		if u.pos.y > fort.at.y + 2.2 or fort.climbing(u.pos):
			continue
		var prey: Unit = null
		for o in units:
			if o.team != fort.foe or not o.active():
				continue
			if o.lofty and o.within and o.pos.distance_squared_to(u.pos) < 7.0:
				prey = null
				break
			if absf(o.pos.x - u.pos.x) < 2.6 and o.pos.y > fort.at.y - 8.0 and (prey == null or o.pos.y > prey.pos.y):
				prey = o
		if prey == null:
			continue
		u.rock = time + rng.randf_range(2.6, 3.8)
		var from := Vector3(u.pos.x, Fort.TOP + 1.7, u.pos.y)
		var drop: float = from.y - fort.height(prey.pos) - 1.2
		var flight: float = sqrt(2.0 * maxf(drop, 0.5) / GRAVITY)
		var flat: Vector2 = (prey.pos + prey.velocity * flight * 0.6 - u.pos) / flight
		_arrow_id += 1
		arrows.append({"id": _arrow_id, "pos": from, "vel": Vector3(flat.x, 0.0, flat.y), "team": u.team, "from": u.index, "damage": fort.stone, "kind": "stone", "stuck": -1.0, "high": true, "cover": false})
		_emit("shot", u.index, -1, 0.0, _arrow_id)


## Quatre volontaires, remplacés quand ils tombent.
func _man_ram() -> void:
	var free: Array[int] = [0, 1, 2, 3]
	for u in units:
		if u.haul >= 0:
			if u.active() and teams[fort.foe].orders["melee"] == Team.Order.CHARGE:
				free.erase(u.haul)
			else:
				u.haul = -1
	if teams[fort.foe].orders["melee"] != Team.Order.CHARGE:
		return
	for slot: int in free:
		var best: Unit = null
		for u in units:
			if u.team == fort.foe and u.group == "melee" and u.active() and u.haul < 0 and (best == null or u.pos.distance_squared_to(fort.bar(slot)) < best.pos.distance_squared_to(fort.bar(slot))):
				best = u
		if best != null:
			best.haul = slot
	# Le premier arrivé prend la barre de devant : personne ne double sous le toit.
	var crew: Dictionary = {}
	for u in units:
		if u.haul >= 0:
			crew[u.haul] = u
	for side in 2:
		if crew.has(side) and crew.has(side + 2) and crew[side].pos.y > crew[side + 2].pos.y + 0.1:
			crew[side].haul = side + 2
			crew[side + 2].haul = side


## Un coup donné dans la porte, faute d'ennemi à portée.
func hits_gate(u: Unit) -> bool:
	return fort != null and fort.shut() and u.team == fort.foe and not fort.inside(u.pos) and fort.in_pass(u.pos) and cos(u.yaw) > 0.5


func _strike_gate(u: Unit) -> void:
	_batter(u, float(u.stats["damage"]) * u.damage_bonus, "gate")


func _batter(u: Unit, damage: float, kind: String) -> void:
	fort.gate = maxf(0.0, fort.gate - damage)
	_emit(kind, u.index, -1, damage)
	if not fort.shut():
		_emit("gate_down", u.index)
		for o in units:
			o.brain.wake()
			o.haul = -1
			# La porte qui tombe donne du cœur aux uns et glace les autres.
			if fort.foe == 0:
				o.morale += 12.0 if o.team == 0 else -14.0


func _swing(u: Unit) -> void:
	var candidates: Array[Unit] = []
	for other in units:
		if other.team != u.team and other.present() and absf(other.pos.x - u.pos.x) < 3.2 and Combat.in_reach(u, other, balance) and (fort == null or (fort.above(u.pos) == fort.above(other.pos) and apart(u, other) < 50.0)):
			candidates.append(other)
	if joust and (u.index != teams[u.team].champion or candidates.is_empty() or candidates[0].index != teams[candidates[0].team].champion):
		candidates.clear()
	if candidates.is_empty() and hits_gate(u):
		_strike_gate(u)
		return
	if candidates.is_empty():
		_emit("miss", u.index)
		return
	candidates.sort_custom(func(a: Unit, b: Unit) -> bool: return a.pos.distance_squared_to(u.pos) < b.pos.distance_squared_to(u.pos))
	# Les coups larges peuvent toucher une deuxième cible.
	var wide: bool = u.dir == Fighter.Dir.LEFT or u.dir == Fighter.Dir.RIGHT
	for i in mini(2 if wide else 1, candidates.size()):
		var victim: Unit = candidates[i]
		if joust:
			victim.health += 1000.0
		var result: Dictionary = Combat.strike(u, victim, balance, 1.0 if i == 0 else float(rules["battle"]["cleave"]))
		_emit(result["kind"], u.index, victim.index, result["damage"])
		if joust:
			victim.health -= 1000.0
			_tilt(victim, u, result["damage"])
		_check_steed(victim, u)
		if result["kind"] == "kill":
			_on_death(victim, u)
		elif result["kind"] in ["block", "parry", "guard_break"]:
			break


## À la joute, un grand coup de lance vide les étriers ; un cavalier déjà éprouvé tombe plus vite. Personne ne meurt.
func _tilt(u: Unit, by: Unit, damage: float) -> void:
	var h: Dictionary = balance["horse"]
	u.health = maxf(1.0, u.health)
	if not u.mounted() or (damage < float(h["joust_fall"]) and u.health > float(u.stats["health"]) * float(h["joust_tired"])):
		return
	u.unseat()
	# Il roule du côté du pré, pas dans la barrière.
	u.pos.x = u.steed_pos.x + 1.1 * signf(u.steed_pos.x)
	u.velocity = by.velocity * 0.45
	u.set_state(Fighter.State.STAGGER, 1.6)
	_emit("unhorsed", by.index, u.index, damage)


## Le cheval lancé bouscule ceux qu'il rencontre ; une lance tenue face à lui l'arrête.
func _trample(u: Unit) -> void:
	if joust:
		return
	var h: Dictionary = balance["horse"]
	var v: float = u.velocity.length()
	if v < float(h["trample_speed"]):
		return
	var way: Vector2 = u.velocity / v
	var nose: Vector2 = u.pos + way * 1.1
	var c: Vector2i = _cell(nose)
	for x in range(-1, 2):
		for y in range(-1, 2):
			for o: Unit in _grid.get(c + Vector2i(x, y), []):
				if o.team == u.team or not o.present() or o.mounted() or o.trampled > time or o.pos.distance_to(nose) > 1.0:
					continue
				o.trampled = time + 1.2
				if o.stats["look"]["weapon"] in ["spear", "lance"] and not o.routed and o.state in [Fighter.State.IDLE, Fighter.State.BLOCK, Fighter.State.WINDUP] and absf(o.forward().angle_to(-way)) < 0.8:
					Combat.hurt_steed(u, v * float(h["brace_damage"]), balance)
					u.velocity *= 0.25
					_emit("brace", o.index, u.index)
					_check_steed(u, o)
					return
				var damage: float = Combat.wound(o, v * float(h["trample_damage"]))
				var wall: bool = teams[o.team].formation == "wall" and teams[o.team].orders.get(o.group, Team.Order.CHARGE) != Team.Order.CHARGE
				u.velocity *= float(h["wall_loss"] if wall else h["trample_loss"])
				if o.alive():
					var side: float = signf(way.cross(o.pos - u.pos))
					o.velocity = way * v * 0.45 + way.orthogonal() * -side * 2.0
					# Un coup déjà parti part quand même.
					if o.state != Fighter.State.RELEASE:
						o.set_state(Fighter.State.STAGGER, h["trample_stagger"])
					_emit("trample", u.index, o.index, damage)
				else:
					_emit("kill", u.index, o.index, damage)
					_on_death(o, u)


## Le cheval s'abat : son cavalier roule à terre.
func _check_steed(u: Unit, by: Unit) -> void:
	if not u.mounted() or u.steed_health > 0.0:
		return
	u.unseat(true)
	_emit("horse_down", by.index, u.index)
	if u.alive():
		u.health = maxf(1.0, u.health - float(balance["horse"]["fall_damage"]))
		u.set_state(Fighter.State.STAGGER, 1.0)


## Descendre de cheval, ou remonter sur le sien s'il attend tout près.
func use_horse(by: int) -> bool:
	var u: Unit = units[by]
	if not u.active() or u.state != Fighter.State.IDLE:
		return false
	if u.mounted():
		if joust or u.velocity.length() > 3.0:
			return false
		u.unseat()
	elif not joust and u.steed == Fighter.Steed.WAITING and u.pos.distance_to(u.steed_pos) < float(balance["horse"]["near"]):
		u.climb(balance)
	else:
		return false
	_emit("horse", by)
	return true


func _shoot(u: Unit) -> void:
	if u.target < 0:
		return
	var t: Unit = units[u.target]
	var r: Dictionary = u.ranged_stats
	var speed: float = r["speed"]
	var aim: Vector2 = t.pos + t.velocity * (u.pos.distance_to(t.pos) / speed) * 0.8
	var flat: Vector2 = aim - u.pos
	var flight: float = maxf(flat.length() / speed, 0.05)
	flat = flat.rotated(rng.randfn(0.0, r["spread"])) / flight
	var low: float = fort.height(u.pos) if fort != null else 0.0
	var from := Vector3(u.pos.x, 1.5 + low, u.pos.y)
	var rise: float = (-0.35 - low + (fort.height(t.pos) if fort != null else 0.0)) / flight + 0.5 * GRAVITY * flight + rng.randfn(0.0, float(r["spread"]) * speed * 0.5)
	_arrow_id += 1
	arrows.append({"id": _arrow_id, "pos": from, "vel": Vector3(flat.x, rise, flat.y), "team": u.team, "from": u.index, "damage": float(r["damage"]) * u.damage_bonus, "kind": u.stats["look"]["weapon"], "stuck": -1.0, "high": low > 1.5, "cover": low < 1.5 and fort != null and rng.randf() < fort.cover})
	_emit("shot", u.index, -1, 0.0, _arrow_id)


func _step_arrows(dt: float) -> void:
	for i in range(arrows.size() - 1, -1, -1):
		var a: Dictionary = arrows[i]
		if a["stuck"] >= 0.0:
			a["stuck"] += dt
			if a["stuck"] > 12.0:
				arrows.remove_at(i)
			continue
		if puppet:
			_fly(a, dt)
			continue
		# Deux sous-étapes : une flèche rapide ne traverse pas sa cible.
		for s in 2:
			a["vel"] += Vector3(0, -GRAVITY * dt * 0.5, 0)
			a["pos"] += a["vel"] * dt * 0.5
			var hit: Unit = _arrow_target(a)
			if hit != null:
				_arrow_hit(a, hit)
				arrows.remove_at(i)
				break
			if _lands(a):
				a["stuck"] = 0.0
				break


## Chez un invité : le trait vole, c'est l'hôte qui dit s'il touche.
func _fly(a: Dictionary, dt: float) -> void:
	a["vel"] += Vector3(0, -GRAVITY * dt, 0)
	a["pos"] += a["vel"] * dt
	if _lands(a):
		a["stuck"] = 0.0


## Le trait se plante : au sol, ou dans un mur.
func _lands(a: Dictionary) -> bool:
	var p: Vector3 = a["pos"]
	if fort == null:
		if grove != null and p.y > 0.0 and p.y < grove.solid(Vector2(p.x, p.z)):
			return true
		if p.y > 0.0:
			return false
		a["pos"] = Vector3(p.x, 0.05, p.z)
		return true
	if a["kind"] == "stone":
		if p.y > 0.1:
			return false      # une pierre rebondit sur le mur et finit dans l'herbe
		a["pos"] = Vector3(p.x, 0.08, p.z)
		return true
	# Un tireur du rempart décoche par-dessus les merlons.
	var flat := Vector2(p.x, p.z)
	return p.y <= (fort.height(flat) if a["high"] and not fort.above(flat) else 0.0 if a["high"] else fort.solid(flat)) + 0.02


func _arrow_target(a: Dictionary) -> Unit:
	var p: Vector3 = a["pos"]
	var team: int = a["team"]
	var low: float = fort.height(Vector2(p.x, p.z)) if fort != null else 0.0
	# Sous le châtelet, on est à l'abri des archers du rempart.
	if fort != null and a["high"] and fort.in_pass(Vector2(p.x, p.z)):
		return null
	if p.y > low + 2.7 or (low > 1.5 and a["cover"]):
		return null
	var flat := Vector2(p.x, p.z)
	var c: Vector2i = _cell(flat)
	for x in range(-1, 2):
		for y in range(-1, 2):
			if not _grid.has(c + Vector2i(x, y)):
				continue
			for u: Unit in _grid[c + Vector2i(x, y)]:
				if u.team != team and u.present() and u.pos.distance_squared_to(flat) < (0.45 if u.mounted() else 0.2) and p.y < low + (2.7 if u.mounted() else 1.9) and (u.haul < 0 or not a.get("high", false)):
					return u
	return null


func _arrow_hit(a: Dictionary, u: Unit) -> void:
	if u.invulnerable > 0.0:
		return
	var incoming := Vector2(a["vel"].x, a["vel"].z)
	if u.stats["shield"] and absf(u.forward().angle_to(-incoming)) < deg_to_rad(70):
		var chance: float = rules["battle"]["shield_arrow_chance"]
		if u.state == Fighter.State.BLOCK:
			chance = 1.0
		elif teams[u.team].formation == "wall":
			chance = rules["battle"]["wall_arrow_chance"]
		if rng.randf() < chance:
			_emit("arrow_block", a["from"], u.index, 0.0, a["id"])
			return
	if u.mounted() and rng.randf() < 0.5:
		Combat.hurt_steed(u, a["damage"], balance)
		_emit("arrow_horse", a["from"], u.index, a["damage"], a["id"])
		_check_steed(u, units[a["from"]])
		return
	var damage: float = Combat.wound(u, a["damage"])
	_emit("arrow_hit" if u.alive() else "kill", a["from"], u.index, damage, a["id"])
	if not u.alive():
		_on_death(u, units[a["from"]])


func _on_death(victim: Unit, killer: Unit) -> void:
	killer.kills += 1
	if victim.mounted():
		victim.unseat()
	var m: Dictionary = rules["morale"]
	var chief: bool = teams[victim.team].leader == victim.index
	for u in units:
		if not u.present():
			continue
		var near: bool = u.pos.distance_to(victim.pos) < float(m["near"])
		if u.team == victim.team:
			u.morale += float(m["team_death"]) + (float(m["ally_death"]) if near else 0.0) + (float(m["leader_death"]) if chief else 0.0)
		elif near:
			u.morale += float(m["enemy_death"])
	if chief:
		_emit("leader_dead", victim.index)


func _emit(kind: String, from: int, to: int = -1, damage: float = 0.0, arrow: int = 0) -> void:
	events.append({"kind": kind, "attacker": from, "target": to, "damage": damage, "arrow": arrow})
