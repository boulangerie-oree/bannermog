extends SceneTree
## Tests de bataille, une partie par processus :
## godot --headless -s tests/test_battle.gd -- regles | stats <armée> <armée> [n] | perf

const DT: float = 1.0 / 60.0
var failures: int = 0


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	match args[0] if args.size() > 0 else "regles":
		"stats":
			_stats(args[1], args[2], int(args[3]) if args.size() > 3 else 8)
		"perf":
			_perf()
		_:
			_rules()
	print("ECHECS: %d" % failures)
	quit(1 if failures > 0 else 0)


## Camp et race au départ : la ville, les premiers hommes, les couleurs, les ennemis.
func _origins() -> void:
	for folk: String in Battle.FOLK_ARMIES:
		var c := Campaign.new("", 5, folk)
		check(c.place_here().get("name", "") == c.home() and c.folk_of("Joueur") == folk, "départ à %s" % c.home())
		check(c.bands.all(func(b: Dictionary) -> bool: return b["beaten"] or (b["at"] as Vector2).distance_to(c.pos) > 110.0), "%s : pas de bande devant la porte" % folk)
		check(not c.foreign() and not c.quest_here() < 0 and int(c.rules["quests"][c.quest_here()].get("target", -1)) == 0, "%s : une première quête, à sa portée" % folk)
		c.gold = 500
		c.recruit("melee")
		check(c.count_of("melee") > 12, "%s : on recrute chez soi" % folk)
		c.meet = 3
		var b := Battle.new(c.setups(), 3)
		var chief: Unit = b.units[b.teams[0].leader]
		check(chief.id == b.rules["armies"][Battle.FOLK_ARMIES[folk]]["captain"] and b.teams[0].emblem == Battle.EMBLEMS[Battle.FOLK_ARMIES[folk]], "%s : son capitaine et son étendard" % folk)
		check(b.units.filter(func(u: Unit) -> bool: return u.team == 0 and u.id == b.rules["armies"][Battle.FOLK_ARMIES[folk]]["melee"]).size() == c.count_of("melee"), "%s : une troupe de son peuple" % folk)
		check(b.teams[1].army == ("valbrume" if c.is_left() else "fer_serment"), "%s : l'ennemi est en face" % folk)
		# Chaque renvoi des règles tombe juste.
		var names: Array = c.rules["places"].map(func(p: Dictionary) -> String: return p["name"])
		check(c.rules["quests"].all(func(q: Dictionary) -> bool: return q["village"] in names and (q["kind"] == "band" and q.has("target") or q["kind"] != "band" and q.has("amount"))), "%s : quêtes" % folk)
		check(c.rules["companions"].values().all(func(m: Dictionary) -> bool: return m["at"] in names and ResourceLoader.exists("res://assets/characters/%s.glb" % m["model"])), "%s : compagnons" % folk)
		check(c.rules["encounters"].all(func(e: Dictionary) -> bool: return e["cast"].all(func(m: String) -> bool: return ResourceLoader.exists("res://assets/characters/%s.glb" % m)) and e["choices"].all(func(o: Dictionary) -> bool: return o.has("said") and o.has("text"))), "%s : rencontres" % folk)
		c.settle(false, {"melee": [0, 0, 0], "ranged": [0, 0, 0], "riders": [0, 0, 0]})
		check(c.place_here().get("name", "") == c.home(), "%s : repli chez soi" % folk)
		# Un ami entre avec sa race, mais jamais dans l'autre camp.
		c.enroll("Ami", "nain")
		c.enroll("Ami", "gnome")
		c.enroll("Autre", "elfe" if c.is_left() else "orc")
		check(c.folk_of("Ami") == (folk if c.is_left() else "nain") and c.folk_of("Autre") == folk, "%s : la race des amis" % folk)
		var copy := Campaign.new("valbrume", 1)
		copy.from_dict(c.to_dict())
		check(copy.home() == c.home() and copy.is_left() == c.is_left() and copy.rules["quests"] == c.rules["quests"], "%s : la partie s'en souvient" % folk)
	var orc := Campaign.new("", 5, "orc")
	orc.pos = Vector2(210, 690)
	orc.gold = 500
	check(orc.foreign() and not orc.can_recruit("melee") and orc.can_buy_food() and orc.quest_here() < 0, "à Orée, un orc achète son pain et s'en va")


func check(ok: bool, label: String) -> void:
	print(("ok   " if ok else "ECHEC ") + label)
	if not ok:
		failures += 1


func make(count: int = 20, a: String = "valbrume", b: String = "bandits", seed_value: int = 1, human: bool = false) -> Battle:
	return Battle.new([{"army": a, "count": count, "human": human}, {"army": b, "count": count}], seed_value)


func _rules() -> void:
	var b := make(20, "valbrume", "bandits", 1, true)
	check(b.units.size() == 42, "20 contre 20 plus deux chefs")
	b.teams[1].commander = null
	b.give_order(1, ["melee", "ranged"], Team.Order.HOLD)
	var idle := Command.new()
	b.give_order(0, ["melee"], Team.Order.HOLD)
	var anchor: Vector2 = b.teams[0].anchors["melee"]
	b.units[0].pos += Vector2(12, 0)
	for i in 240:
		b.step({0: idle}, DT)
	var worst_hold: float = 0.0
	var worst_follow: float = 0.0
	for u in b.units:
		if u.team == 0 and u.group == "melee" and u.active():
			worst_hold = maxf(worst_hold, u.pos.distance_to(anchor))
		if u.team == 0 and u.group == "ranged" and u.active():
			worst_follow = maxf(worst_follow, u.pos.distance_to(b.slot_of(u)))
	check(worst_hold < 9.0, "TENIR : la mêlée reste sur place (%.1f m)" % worst_hold)
	check(worst_follow < 6.0, "SUIVRE : les tireurs rejoignent leur chef (%.1f m)" % worst_follow)
	check(b.use_banner(0), "planter l'étendard")
	for i in 80:
		b.step({0: idle}, DT)
	check(b.teams[0].banner == Team.Banner.PLANTED, "étendard planté après une seconde")
	check(b.in_aura(b.units[0]) and b.units[0].damage_bonus > 1.0, "l'aura renforce les troupes proches")
	var before: float = b.units[5].morale
	b._drop_banner(b.teams[0])
	check(b.units[5].morale < before - 15.0, "sa chute fait tomber le moral")
	b.units[6].morale = 5.0
	for i in 12:
		b.step({0: idle}, DT)
	check(b.units[6].routed, "moral trop bas = fuite")
	var c := make(1, "fer_serment", "bandits", 1, true)
	var chief: Unit = c.units[0]
	var shooter: int = c.units.size() - 1
	chief.set_state(Fighter.State.BLOCK)
	c._arrow_hit({"id": 0, "vel": Vector3(0, 0, -30), "damage": 30.0, "from": shooter}, chief)
	check(chief.health == 120.0, "un bouclier levé arrête la flèche")
	chief.set_state(Fighter.State.IDLE)
	c._arrow_hit({"id": 0, "vel": Vector3(0, 0, 30), "damage": 30.0, "from": shooter}, chief)
	check(chief.health < 120.0, "une flèche dans le dos blesse")
	# À plusieurs : des capitaines aux côtés du chef.
	var m := Battle.new([{"army": "valbrume", "count": 20, "captains": 2, "human": true}, {"army": "fer_serment", "count": 20}], 3)
	m.teams[1].commander = null
	check(m.teams[0].heroes == [0, 1, 2] and m.units[2].group == "hero" and m.teams[0].start_count == 23, "deux capitaines déployés")
	m.give_order(0, ["ranged"], Team.Order.FOLLOW, 2)
	check(m.guide_of(m.teams[0], "ranged") == m.units[2] and m.guide_of(m.teams[0], "melee") == m.units[0], "un groupe suit celui qui l'appelle")
	check(not m.use_banner(0, 1), "seul le porteur plante l'étendard")
	m.teams[0].banner = Team.Banner.PLANTED
	m.teams[0].banner_pos = m.units[1].pos
	check(m.use_banner(0, 1) and m.teams[0].bearer == 1, "un ami peut reprendre l'étendard")
	m.units[0].set_state(Fighter.State.DEAD)
	m._on_death(m.units[0], m.units[30])
	for i in 30:
		m.step({1: idle, 2: idle}, DT)
	check(m.guide_of(m.teams[0], "melee") == m.units[1], "le chef mort, la troupe suit un capitaine")
	check(m.active_count(0) == 22, "la mort du chef ne fait pas fuir toute l'armée")
	# Relever un ami.
	m.units[0].pos = m.units[1].pos + Vector2(1.0, 0)
	check(m.fallen_near(1) == m.units[0] and m.use_revive(1), "un capitaine voisin peut relever le chef")
	for i in 240:
		m.units[0].pos = m.units[1].pos + Vector2(1.0, 0)
		m.step({1: idle, 2: idle}, DT)
		if m.units[0].alive():
			break
	check(m.units[0].alive() and m.units[0].health > 0.0 and m.units[0].revives == 1, "relevé après trois secondes")
	m.units[0].set_state(Fighter.State.DEAD)
	m.use_revive(1)
	m.units[1].set_state(Fighter.State.STAGGER, 0.5)
	m.step({}, DT)
	check(m.teams[0].revive.is_empty() and not m.units[0].alive(), "un coup reçu interrompt le relevage")
	for ip: String in ["192.168.1.24", "0.0.0.1", "255.255.255.255", "82.64.10.7"]:
		check(Wire.address_of(Wire.code_of(ip).to_lower()) == ip and Wire.code_of(ip).length() == 7, "code d'invitation " + ip)
	check(Wire.address_of("bonjour") == "" and Wire.address_of("ZZZZZZZ") == "", "mauvais code refusé")
	# Gens croisés sur la route : chaque choix possible s'applique et rend la route.
	var road := Campaign.new("valbrume", 5)
	for i in road.rules["encounters"].size():
		for j in road.rules["encounters"][i]["choices"].size():
			road.met = i
			road.reply = ""
			road.gold = 100
			road.food = 30.0
			check(road.can_choose(j), "rencontre %d, choix %d permis" % [i, j])
			road.choose(j)
			check(road.reply != "" and not road.moving(), "rencontre %d, choix %d : réponse" % [i, j])
			road.choose(-1)
			check(road.met < 0 and road.gold >= 0 and road.food >= 0.0, "rencontre %d, choix %d : on repart" % [i, j])
			if road.rules["encounters"][i]["choices"][j].has("fight"):
				check(road.meet >= 5 and not road.bands[road.meet]["beaten"] and road.setups()[1]["count"] >= 12, "rencontre %d : bataille" % i)
				var copy := Campaign.new("valbrume", 6)
				copy.from_dict(road.to_dict())
				check(copy.meet == road.meet, "bataille de passage relue")
				if j == 0 and i == 6:
					road.settle(true, {"melee": [9, 9, 9], "ranged": [9, 9, 9]})
				else:
					road.flee()
				check(road.meet < 0 and road.bands[5]["beaten"] and road.bands[6]["beaten"], "bande de passage partie")
	# La troupe sur la carte.
	var k := Campaign.new("valbrume", 5)
	check(k.soldiers() == 20 and k.place_here().get("name", "") == "Orée", "départ à Orée avec vingt hommes")
	k.recruit("melee")
	check(k.soldiers() == 25 and k.gold == 80, "recrutement au village")
	k.travel(Vector2(520, 720))
	for i in 1200:
		k.step(1.0 / 60.0)
		if k.meet >= 0:
			break
	check(k.meet == 0 and k.day > 1.3, "la marche prend du temps et mène à une rencontre")
	var purse: int = k.gold
	var meals: float = k.food
	k._pay()
	check(k.gold == purse - ceili(25 * 0.6) and k.food < meals, "solde et vivres chaque jour")
	k.food = 0.0
	k.gold = 500
	k._pay()
	check(k.soldiers() == 23, "sans vivres, des hommes s'en vont")
	var fight := Battle.new(k.setups(), 2)
	var shooters: int = 0
	for u in fight.units:
		if u.team == 0 and u.group == "ranged":
			shooters += 1
	check(shooters == k.count_of("ranged") and fight.units.size() == k.soldiers() + 1 + k.band_size(0) + 1, "la bataille reprend la troupe telle quelle")
	k.reward([12], ["two"], true)
	check(k.level_of("Joueur") == 2 and k.free_points("Joueur") == 1 and k.hero("Joueur")["two"] == 12, "expérience et adresse du joueur")
	var before_gold: int = k.gold
	var k2 := Campaign.new("valbrume", 5)
	k2.meet = 0
	k2.settle(false, {"melee": [3, 0, 0], "ranged": [2, 0, 0]}, 2)
	check(k2.soldiers() == int(k2.rules["after_defeat"]["soldiers"]) and k2.gold >= int(k2.rules["after_defeat"]["gold"]) and k2.band_size(0) < 14, "défaite : de quoi repartir, et la bande affaiblie")
	k2.meet = 0
	# Un chef nommé : enfui il revient plus dur, pris il laisse la place un temps.
	var k3 := Campaign.new("valbrume", 3)
	k3.meet = 0
	k3.settle(true, {"melee": [9, 0, 0], "ranged": [5, 0, 0]}, 0, false)
	k3.meet = 0
	check(k3.bands[0]["grudge"] == 1 and k3.greeting(0) == k3.chief_of(0)["scar"] and Battle.new(k3.setups(), 3).units.any(func(u: Unit) -> bool: return u.stats["name"] == "Maheut la Pie"), "le chef enfui garde rancune")
	var saved: Dictionary = k3.to_dict()
	k3 = Campaign.new("valbrume", 3)
	k3.from_dict(saved)
	check(k3.bands[0]["grudge"] == 1, "la rancune est sauvegardée")
	k3.meet = 0
	k3.settle(true, {"melee": [9, 0, 0], "ranged": [5, 0, 0]}, 0, true)
	check(k3.chief_of(0).is_empty() and "prise" in k3.news, "le chef pris disparaît")
	var k4 := Campaign.new("valbrume", 3)
	k4.meet = 1
	var fair := Battle.new(k4.challenge_setups(), 3)
	check(k4.can_challenge() and fair.units.size() == 2 and fair.units[1].stats["name"] == "Gaspard le Borgne" and fair.units[1].steed == Fighter.Steed.NONE, "le défi : deux chefs, à pied")
	var men: int = k4.soldiers()
	var hoard: int = k4.gold
	k4.settle_challenge(true)
	check(k4.bands[1]["beaten"] and k4.meet < 0 and k4.soldiers() == men and k4.gold > hoard and k4.chief_of(1).is_empty(), "défi gagné : la bande se disperse sans pertes")
	k4.meet = 0
	k4.settle_challenge(false)
	check(not k4.bands[0]["beaten"] and k4.away_from == 0 and k4.greeting(0) == k4.chief_of(0)["again"], "défi perdu : il s'en vante")
	k4.meet = 4
	check(not k4.can_challenge(), "le Percepteur ne se bat pas en duel")
	k4.meet = -1
	# Le fort tombe : jugement, suite libre, puis la Cohorte vient le reprendre.
	var kf := Campaign.new("valbrume", 3)
	check(kf.bands[-1]["beaten"] and kf.tribute() == 0, "la Cohorte n'est pas là au départ")
	kf.meet = 4
	kf.settle(true, {"melee": [9, 0, 0], "ranged": [5, 0, 0]}, 0, true)
	kf.onward()
	check(kf.won and kf.freed, "pas de suite sans jugement")
	kf.judge(1)
	kf.judge(2)
	kf.from_dict(kf.to_dict())
	kf.onward()
	check(not kf.won and kf.verdict == 1 and kf.tribute() == 45, "la suite commence, avec la part de la vallée")
	kf.pos = Vector2(210, 690)
	kf.goal = kf.pos
	kf.day += 20.0
	for i in 4000:
		kf.goal = kf.pos + Vector2(0, 30 if i % 2 == 0 else -30)
		kf.food = 90.0
		kf.gold = 900
		kf.meet = -1
		kf.met = -1
		kf.step(0.05)
		kf.pos = Vector2(210, 690)
		if kf.lost_fort:
			break
	check(kf.lost_fort and kf.tribute() == 0, "sans personne pour le défendre, le fort est repris")
	kf.meet = kf.bands.size() - 1
	check(Battle.new(kf.setups(), 2).fort == null and not kf.can_challenge(), "loin du fort, la Cohorte se bat en rase campagne")
	kf.pos = kf.fort_at()
	check(kf.siege() == "assault" and Battle.new(kf.setups(), 2).fort.foe == 0, "le fort perdu se reprend d'assaut")
	kf.lost_fort = false
	kf.meet = -1
	kf.bands[-1]["beaten"] = false
	kf.bands[-1]["at"] = kf.fort_at() + Vector2(60, 120)
	kf.camping = false
	kf.camp()
	check(kf.camping, "la troupe prend ses quartiers au fort")
	for i in 3000:
		kf.step(0.05)
		if kf.meet >= 0:
			break
	check(kf.meet == kf.bands.size() - 1 and kf.holds_fort(), "la Cohorte nous y trouve")
	var wall := Battle.new(kf.setups(), 2)
	check(kf.siege() == "held" and wall.fort.foe == 1 and wall.fort.inside(wall.units[0].pos) and not wall.fort.inside(wall.units[wall.teams[1].leader].pos), "au fort, on attend la Cohorte derrière les murs")
	# Échelles : dressées, montées, repoussées.
	wall.fort.up[1] = 1.0
	var mate: Unit = wall.units.filter(func(u: Unit) -> bool: return u.team == 1 and u.group == "melee")[0]
	var rung: Vector2 = wall.fort.foot(1)
	var tries: int = 0
	while wall.fort.area(rung - wall.fort.at) != Fort.Area.WALK and tries < 900:
		rung = wall.fort.confine(rung, rung.move_toward(wall.fort.way(rung, wall.fort.at + Vector2(Fort.LADDERS[1], 1.4)) if tries > 20 else wall.fort.foot(1) + Vector2(0, 3), 0.05))
		tries += 1
	check(tries < 900 and wall.fort.above(rung), "on monte au rempart par l'échelle (%.1f s)" % (tries / 60.0))
	wall.fort.up[1] = 0.0
	check(wall.fort.confine(wall.fort.foot(1), wall.fort.foot(1) + Vector2(0, 1.5)).y < wall.fort.at.y - 4.2, "une échelle couchée ne mène nulle part")
	mate.pos = wall.fort.at + Vector2(Fort.LADDERS[1], -1.5)
	mate.was = mate.pos
	wall.fort.up[1] = 1.0
	wall.fort.shove[1] = 0.999
	var sound: float = mate.health
	wall._step_ladders(0.1)
	check(wall.fort.up[1] < 0.0 and mate.health < sound, "l'échelle repoussée, celui qui montait tombe")
	kf.settle(true, {"melee": [9, 0, 0], "ranged": [5, 0, 0]}, 0, true)
	check(kf.holds_fort() and not kf.won and kf.bands[-1]["beaten"], "le fort est de nouveau à nous")
	# Une compagne : on l'écoute au village, elle se bat sous son nom, tombe, revient, et raconte son histoire.
	var kc := Campaign.new("valbrume", 3)
	kc.pos = Vector2(620, 520)
	kc.goal = kc.pos
	check(kc.waiting() == "", "sans renommée, personne n'attend")
	kc.renown = 12
	kc.hear()
	kc.choose(0)
	kc.choose(-1)
	check(kc.company.has("brune") and kc.gold == 60 and kc.met < 0 and kc.waiting() == "", "Brune Talvard rejoint la troupe")
	kc.meet = 0
	var band := Battle.new(kc.setups(), 2)
	check(band.units.filter(func(u: Unit) -> bool: return u.stats["name"] == "Brune Talvard").size() == 1 and band.teams[0].start_count == kc.soldiers() + 2, "elle est dans la ligne")
	kc.reward([0], ["one"], true)
	check(kc.troop_xp["melee"] == roundi(kc.count_of("melee") * 2.5), "la troupe apprend plus vite")
	var kb := Battle.new(kc.setups(), 2)
	var brune: Unit = kb.units[kb.named[0]] if not kb.named.is_empty() else null
	check(brune != null and brune.stats["name"] == "Brune Talvard", "Brune est dans la ligne, sous son nom")
	brune.health = 0.0
	brune.set_state(Fighter.State.DEAD)
	kb.units[0].pos = brune.pos + Vector2(0.8, 0)
	check(kb.fallen_near(0) == brune and kb.use_revive(0), "on peut relever un compagnon tombé")
	for i in 200:
		kb._step_revive(kb.teams[0], DT)
	check(brune.alive() and brune.revives == 0, "elle se relève, une fois par bataille")
	kc.settle(true, {"melee": [20, 0, 0], "ranged": [20, 0, 0], "riders": [20, 0, 0], "named": ["brune"]}, 0)
	check(not kc.fit("brune") and kc.soldiers() == 20, "blessée, elle n'est pas comptée avec les morts (%s, %d)" % [kc.company, kc.soldiers()])
	kc.day += 12.0
	check(kc.rules["encounters"][kc._due()]["bond"] == "brune", "son histoire attend la route")
	kc.met = kc._due()
	kc.choose(0)
	kc.choose(-1)
	kc.from_dict(kc.to_dict())
	check(kc.company["brune"]["bond"] and kc._due() < 0 and kc.aid("brune", "drill", 1.0) == 1.5, "le lien est noué, et gardé")
	# Dernier acte : seulement une fois la vallée libre, puis il reste ou il s'installe.
	kc.day += 30.0
	check(kc._due() < 0, "le dernier acte attend la prise du fort")
	kc.freed = true
	kc.verdict = 0
	for stays in [true, false]:
		var end := Campaign.new("valbrume", 9)
		end.from_dict(kc.to_dict())
		end.met = end._due()
		check(end.met >= 0 and end.rules["encounters"][end.met]["act"] == 2, "dernier acte de Brune")
		end.choose(0 if stays else 1)
		end.choose(-1)
		end.from_dict(end.to_dict())
		check(end._due() < 0 and end.fit("brune") == stays and end.aid("brune", "drill", 1.0) == (1.8 if stays else 1.0), "elle reste ou s'installe (%s)" % stays)
		check(end.waiting() != "brune" and (stays or int(end.standing.get("Pont-aux-Saules", 0)) > 0), "son village s'en souvient")
	var dusk := Campaign.new("valbrume", 4)
	dusk.pos = Vector2(820, 560)
	for night in [true, false]:
		dusk.day = 3.6 if night else 1.0
		for turn_ in 12:
			dusk._cross()
			check(dusk.dark() == night and dusk.rules["encounters"][dusk.met].get("night", false) == night, "rencontre de %s" % ("nuit" if night else "jour"))
	# Une nuit au camp : la bande voisine attaque, avec ou sans sentinelles.
	var kn := Campaign.new("valbrume", 3)
	kn.pos = Vector2(430, 560)
	kn.goal = kn.pos
	kn.troops["riders"] = [3, 0, 0]
	kn.camp()
	check(kn.camping, "le camp est monté")
	for i in 20000:
		kn.food = 60.0
		kn.gold = 500
		kn.step(0.05)
		if kn.met >= 0:
			kn.met = -1
		if kn.meet >= 0 and not kn.raid:
			kn.meet = -1
		kn.camping = true
		if kn.raid:
			break
	check(kn.raid and kn.site() == {"place": "camp", "hour": "nuit"} and kn.setups()[0]["horses"] == false, "surpris en pleine nuit, sans chevaux")
	kn.flee()
	check(kn.meet >= 0 and not kn.can_challenge(), "on ne fuit pas son propre camp")
	kn.guard = true
	check(not kn.setups()[0].has("horses"), "les sentinelles ont donné l'alarme")
	kn.from_dict(kn.to_dict())
	check(kn.raid and kn.guard, "l'alerte est sauvegardée")
	var night := Battle.new(kn.setups(), 4)
	var clock: float = 0.0
	while night.winner() < 0 and clock < 300.0:
		night.step({}, 1.0 / 60.0)
		clock += 1.0 / 60.0
	check(night.winner() >= 0, "la bataille entre les tentes se termine (%d s)" % int(clock))
	kn.settle(true, {"melee": [9, 0, 0], "ranged": [5, 0, 0], "riders": [3, 0, 0]}, 0)
	check(not kn.raid, "la nuit est finie")
	# Le camp de la trêve : on y troque, on n'y engage personne. Les vieilles parties s'ouvrent encore.
	var k5 := Campaign.new("valbrume", 3)
	k5.gold = 500
	k5.pos = Vector2(1060, 545)
	k5.meet = -1
	check(k5.foreign() and not k5.can_recruit("melee") and k5.can_buy_food(), "au camp de la trêve, des vivres mais pas de recrues")
	var old: Dictionary = k5.to_dict().duplicate(true)
	old["orcs"] = 3
	old["standing"] = {"Camp des Parjures": 5}
	old["gifts"] = {"Camp des Parjures": 2.0}
	var ranks: int = k5.soldiers()
	var reopened := Campaign.new("valbrume", 4)
	reopened.from_dict(old)
	check(reopened.soldiers() == ranks and reopened.standing == {"Camp de la Trêve": 5}, "une partie d'avant la trêve s'ouvre, estime comprise")
	check(reopened.pos == k5.pos and reopened.foreign(), "et la troupe est toujours au même endroit")
	# À Ramelune, des elfes s'engagent : ils se battent avec leurs armes, se comptent à part, et la partie s'en souvient.
	var k8 := Campaign.new("valbrume", 3)
	k8.gold = 500
	k8.pos = Vector2(900, 135)
	k8.meet = -1
	var folks: int = k8.soldiers()
	k8.recruit("melee")
	k8.recruit("ranged")
	check(k8.folk_here() == "elfe" and k8.kin["elfe"] == {"melee": 5, "ranged": 3, "riders": 0} and k8.soldiers() == folks + 8, "cinq lames et trois archers elfes")
	check(k8.folk_at(k8.pos) == "elfe" and not k8.quest_here() < 0, "Ramelune tient sa forêt et confie une quête")
	k8.meet = 0
	var mixed := Battle.new(k8.setups(), 3)
	var ours: Array = mixed.units.filter(func(u: Unit) -> bool: return u.team == 0)
	check(ours.filter(func(u: Unit) -> bool: return u.id == "elf_blade").size() == 5 and ours.filter(func(u: Unit) -> bool: return u.id == "elf_archer").size() == 3 and ours.size() == k8.soldiers() + 1, "huit elfes en bataille")
	var woods_ := Campaign.new("valbrume", 4)
	woods_.from_dict(k8.to_dict())
	check(woods_.kin == k8.kin, "la partie se souvient des elfes")
	k8.settle(true, {"melee": [12, 0, 0], "ranged": [6, 0, 0], "riders": [2, 0, 0], "kin": {"elfe": {"melee": 1, "ranged": 3, "riders": 0}}}, 0)
	check(k8.kin["elfe"]["ranged"] == 3 and k8.kin["elfe"]["melee"] >= 1 and k8.kin["elfe"]["melee"] <= 5, "les elfes tombés se comptent")
	k8._lose(200)
	check(k8.kin["elfe"] == {"melee": 0, "ranged": 0, "riders": 0}, "plus de troupe, plus d'elfes")
	var grey: Dictionary = k8.to_dict()
	grey.erase("kin")
	woods_.from_dict(grey)
	check(woods_.kin["elfe"]["melee"] == 0, "une partie d'avant les elfes s'ouvre")
	grey["elves"] = {"melee": 4, "ranged": 2, "riders": 0}
	woods_.from_dict(grey)
	check(woods_.kin["elfe"]["melee"] == 4 and woods_.kin["nain"]["melee"] == 0, "une partie de la v0.50 garde ses elfes")
	# À Sonnebraise, des nains rejoignent la même troupe, à côté des elfes.
	var k9 := Campaign.new("valbrume", 3)
	k9.gold = 500
	k9.meet = -1
	k9.renown = 400
	k9.pos = Vector2(900, 135)
	k9.recruit("melee")
	k9.pos = Vector2(1130, 330)
	k9.recruit("melee")
	check(k9.folk_here() == "nain" and k9.recruits("melee") == "battants nains" and k9.kin["nain"]["melee"] == 5 and k9.kin["elfe"]["melee"] == 5, "cinq nains à côté de cinq elfes")
	check(not k9.quest_here() < 0, "Sonnebraise confie une quête")
	k9.meet = 0
	var trio: Array = Battle.new(k9.setups(), 3).units.filter(func(u: Unit) -> bool: return u.team == 0)
	check(trio.filter(func(u: Unit) -> bool: return u.id == "elf_blade").size() == 5 and trio.filter(func(u: Unit) -> bool: return u.id == "dwarf_hammer").size() == 5 and trio.size() == k9.soldiers() + 1, "elfes, nains et humains en bataille")
	var anvil := Campaign.new("valbrume", 4)
	anvil.from_dict(k9.to_dict())
	check(int(anvil.kin["nain"]["melee"]) == 5, "la partie se souvient des nains")
	# À Tournecoque, des gnomes ; une partie de la v0.51, qui ne les connaît pas, s'ouvre encore.
	k9.pos = Vector2(505, 790)
	k9.meet = -1
	k9.gold = 500
	k9.recruit("ranged")
	check(k9.folk_here() == "gnome" and k9.kin["gnome"]["ranged"] == 3 and k9.recruits("ranged") == "tireurs gnomes", "trois tireurs gnomes à côté des autres")
	var old51: Dictionary = k9.to_dict().duplicate(true)
	(old51["kin"] as Dictionary).erase("gnome")
	anvil.from_dict(old51)
	check(int(anvil.kin["gnome"]["ranged"]) == 0 and int(anvil.kin["nain"]["melee"]) == 5, "une partie de la v0.51 garde ses nains")
	# À Mille-Veilles, des morts-vivants : pour la Gauche seulement ; une partie de la v0.53 s'ouvre encore.
	k9.pos = Vector2(345, 385)
	k9.meet = -1
	check(k9.foreign() and not k9.can_recruit("melee"), "les morts ne s'engagent pas à Droite")
	var vigil := Campaign.new("fer_serment", 4, "orc")
	vigil.pos = Vector2(345, 385)
	vigil.gold = 500
	vigil.recruit("melee")
	check(vigil.folk_here() == "mort" and vigil.kin["mort"]["melee"] == 6 and vigil.recruits("ranged") == "archers d'os", "six veilleurs à côté des orcs")
	var old53: Dictionary = vigil.to_dict().duplicate(true)
	(old53["kin"] as Dictionary).erase("mort")
	vigil.from_dict(old53)
	check(int(vigil.kin["mort"]["melee"]) == 0, "une partie de la v0.53 s'ouvre sans morts-vivants")
	# À Hautes-Jarres, des hommes-taureaux ; une partie de la v0.54 s'ouvre encore.
	vigil = Campaign.new("fer_serment", 4, "orc")
	vigil.pos = Vector2(1470, 400)
	vigil.gold = 500
	vigil.recruit("melee")
	check(vigil.folk_here() == "taureau" and vigil.kin["taureau"]["melee"] > 0 and vigil.recruits("ranged") == "archers de corne", "des maillets à côté des orcs")
	var old54: Dictionary = vigil.to_dict().duplicate(true)
	(old54["kin"] as Dictionary).erase("taureau")
	vigil.from_dict(old54)
	check(int(vigil.kin["taureau"]["melee"]) == 0, "une partie de la v0.54 s'ouvre sans hommes-taureaux")
	# À Pont-Goulu, des trolls ; une partie de la v0.56 s'ouvre encore.
	vigil = Campaign.new("fer_serment", 4, "orc")
	vigil.pos = Vector2(1040, 790)
	vigil.gold = 500
	vigil.recruit("melee")
	check(vigil.folk_here() == "troll" and vigil.kin["troll"]["melee"] > 0 and vigil.recruits("ranged") == "haleurs", "des péagers à côté des orcs")
	var old56: Dictionary = vigil.to_dict().duplicate(true)
	(old56["kin"] as Dictionary).erase("troll")
	vigil.from_dict(old56)
	check(int(vigil.kin["troll"]["melee"]) == 0, "une partie de la v0.56 s'ouvre sans trolls")
	_origins()
	check(VillageVisit.toward("Le forgeron") == "au forgeron" and VillageVisit.toward("La marchande") == "à la marchande" and VillageVisit.toward("Oshka") == "à Oshka", "à qui l'on parle")
	# L'estime d'un village fait baisser ses prix et finit par un cadeau.
	var k6 := Campaign.new("valbrume", 3)
	k6.pos = Vector2(225, 672)
	k6.goal = k6.pos
	var full: int = k6.fare(100)
	k6._esteem("Orée", 7)
	k6._welcome()
	check(full == 100 and k6.fare(100) == 80 and k6.gifts.has("Orée") and k6.fare(k6.rules["food"]["price"]) < int(k6.rules["food"]["price"]), "un village ami vend moins cher et offre des vivres")
	var larder: float = k6.food
	k6._welcome()
	var copy := Campaign.new("valbrume", 3)
	copy.from_dict(k6.to_dict())
	# Le camp : le temps passe sur place, les blessés reviennent, plus vite qu'en marche.
	var k7 := Campaign.new("valbrume", 3)
	k7.pos = Vector2(60, 560)
	k7.goal = k7.pos
	k7.hurt = [["melee", 1, 3.0], ["ranged", 0, 9.0]]
	k7.morale = 50.0
	var whole: int = k7.soldiers()
	k7.camp()
	var pitched: bool = k7.camping
	for i in 60 * 3:
		k7.step(1.0 / 60.0)
	# Trophée : pris une fois, porté par qui le réclame, utile en bataille.
	k7.meet = 1
	k7.challenge_setups()
	k7.settle_challenge(true)
	var bare: float = Battle.new([{"army": "valbrume", "count": 1, "heroes": [k7.sheet_of("Joueur")]}, {"army": "bandits", "count": 1}], 2).units[0].damage_bonus
	k7.claim("Joueur")
	var armed: float = Battle.new([{"army": "valbrume", "count": 1, "heroes": [k7.sheet_of("Joueur")]}, {"army": "bandits", "count": 1}], 2).units[0].damage_bonus
	check(k7.spoils.is_empty() and k7.hero("Joueur")["trophies"] == [1] and is_equal_approx(armed - bare, 0.06) and k7._seize(1) == "", "le trophée du Borgne se porte et ne se prend qu'une fois")
	check(pitched and k7.soldiers() == whole + 1 and k7.hurt.size() == 1 and int(k7.troops["melee"][1]) == 1 and k7.morale > 55.0 and k7.pos == Vector2(60, 560), "au camp, les blessés se remettent")
	k7.travel(Vector2(60, 640))
	check(not k7.camping and k7.moving(), "repartir lève le camp")
	check(k6.food == larder and copy.fare(100) == 80, "un seul cadeau à la fois, estime sauvegardée")
	k3.day += 30.0
	check(not k3.chief_of(0).is_empty(), "puis il revient")
	k2.settle(true, {"melee": [0, 0, 0], "ranged": [0, 0, 0]})
	check(k2.soldiers() == 6 and k2.hurt.size() == 3 + 7, "sur vingt hommes à terre : six se relèvent, sept suivent au chariot")
	k.rules = k.rules.duplicate(true)
	k.rules["wounded"] = {"victory": 0.0, "defeat": 0.0}
	var spirits: float = k.morale
	check(spirits < 60.0, "la faim pèse sur le moral")
	k.settle(true, {"melee": [12, 0, 0], "ranged": [5, 0, 0]})
	check(k.soldiers() == 17 and k.gold == before_gold + 60 and k.bands[0]["beaten"] and k.meet < 0, "victoire : pertes et butin")
	check(k.prisoners == 2 and k.renown == 14 and k.morale > spirits, "prisonniers, renommée et moral après la victoire")
	var coins: int = k.gold
	k.pos = Vector2(225, 672)
	k.ransom()
	check(k.gold == coins + 16 and k.prisoners == 0, "rançon au village")
	k.upgrade("melee")
	check(k.troops["melee"] == [7, 5, 0], "promotion payée avec l'expérience")
	var beaten: Dictionary = k.bands[0]
	k.day = float(beaten["back"]) + 1.0
	k.pos = Vector2(1400, 200)
	k.quest = 0
	k._come_back(beaten, k.band_rules(0))
	check(beaten["beaten"], "la bande visée par une quête ne revient pas")
	k.quest = -1
	k._come_back(beaten, k.band_rules(0))
	check(not beaten["beaten"], "une bande vaincue revient après quelques jours")
	beaten["beaten"] = true
	k.pos = Vector2(225, 672)
	k.meet = -1
	check(k.quest_here() == 0 and k.can_take_quest(), "une quête au village")
	k.take_quest()
	check(k.quest == 0 and k.quest_line() != "" and k.can_finish_quest(), "Maraudeurs déjà vaincus : quête à rendre")
	var wealth: int = k.gold
	var fame: int = k.renown
	k.finish_quest()
	check(k.gold == wealth + 60 and k.renown == fame + 6 and k.quest < 0 and k.quest_here() == 1, "récompense puis quête suivante")
	k.renown = fame
	k.spend("Joueur", "cmd")
	k.spend("Joueur", "vig")
	check(k.max_soldiers() == 39 and k.free_points("Joueur") == 0, "le commandement agrandit la troupe")
	k.pos = Vector2(225, 672)
	k.buy_gear("Joueur", "weapon")
	check(k.hero("Joueur")["weapon"] == 1, "meilleure arme achetée au village")
	k.gold = 500
	k.buy_horse("Joueur", 1)
	check(k.steed_of("Joueur").get("kind", -1) == 1 and k.gold == 500 - k.fare(160) and k.horse_price("Joueur", 1) == -1 and k.horse_price("Joueur", 0) == k.fare(140) - 80, "cheval acheté, l'ancien repris à moitié prix")
	k.hurt_horse("Joueur")
	var limp: float = Battle.new([k.sheet_of("Joueur")].map(func(s: Dictionary) -> Dictionary: return {"army": "valbrume", "count": 1, "heroes": [s]}) + [{"army": "bandits", "count": 1}], 2).units[0].steed_max
	k.pos = Vector2(225, 672)
	var purse_: int = k.gold
	k.care("Joueur")
	check(k.gold == purse_ - k.fare(30) and not k.lame("Joueur") and limp < 130.0, "cheval boiteux, puis soigné au village")
	var tilt := Battle.new([{"army": "valbrume", "count": 0, "duel": true, "joust": true}, {"army": "valbrume", "count": 0}], 3)
	while tilt.winner() < 0 and tilt.time < 240.0:
		tilt.step({}, 1.0 / 60.0)
	var fallen: Unit = tilt.units[tilt.teams[1 - tilt.winner()].leader] if tilt.winner() >= 0 else null
	check(fallen != null and fallen.alive() and not fallen.mounted(), "joute : le perdant est désarçonné, pas tué")
	k.meet = 1
	var plain := Battle.new([{"army": "valbrume", "count": 17}, {"army": "bandits", "count": 14}], 2)
	var trained := Battle.new(k.setups(), 2)
	check(trained.units[0].damage_bonus > 1.1 and trained.units[trained.teams[0].heroes[0] + 6 + 7].damage_bonus > plain.units[0].damage_bonus, "arme et grades se sentent au combat")
	check(trained.units[0].steed_max > plain.units[0].steed_max * 1.3 and trained.units[0].coat >= 0, "le destrier acheté se retrouve en bataille")
	for i in 12:
		trained.step({}, DT)
	check(trained.units[0].damage_bonus > 1.1, "l'aura ne l'efface pas")
	k.meet = -1
	k.save("user://essai.sav")
	var back: Campaign = Campaign.restore("user://essai.sav")
	check(back != null and back.soldiers() == 17 and back.bands[0]["beaten"] and back.hero("Joueur")["weapon"] == 1, "sauvegarde relue")
	DirAccess.remove_absolute("user://essai.sav")
	k.meet = 4
	k.settle(true, {"melee": [99, 99, 99], "ranged": [99, 99, 99]})
	check(k.won and k.soldiers() == 17, "le fort pris, la campagne est gagnée")
	# Assaut du fort : la porte retient tout le monde, puis cède ; personne ne traverse les murs.
	var siege := Battle.new([{"army": "valbrume", "count": 24, "site": {"place": "fort"}}, {"army": "bandits", "count": 14}], 2)
	check(siege.units.filter(func(u: Unit) -> bool: return siege.fort.above(u.pos)).size() == 7, "tireurs et gardes du fort sont sur le rempart")
	var held: bool = true
	var ladders: bool = false
	var lost: int = 0
	while siege.winner() < 0 and siege.time < 200.0:
		siege.step({}, DT)
		for u in siege.units:
			if u.present():
				ladders = ladders or siege.fort.up.any(func(k: float) -> bool: return k >= 1.0)
				held = held and (not siege.fort.shut() or siege.fort.inside(u.pos) == (u.team == 1) or u.team == 0 and u.routed or ladders)
				lost += int(Fort.area(u.pos - siege.fort.at) == Fort.Area.NONE)
	check(held and not siege.fort.shut(), "la porte tient, puis cède (%.0f s)" % siege.time)
	check(lost == 0 and siege.winner() >= 0, "personne dans les murs (%d), le siège se termine" % lost)
	var maze: int = 0
	for from: Vector2 in [Vector2(20, -20), Vector2(0, 12), Vector2(-15, 1.2), Vector2(0, 41), Vector2(40, 30)]:
		for goal: Vector2 in [Vector2(-20, -20), Vector2(30, 40), Vector2(15, 1.2), Vector2(-30, 12)]:
			siege.fort.gate = 0.0
			var p: Vector2 = siege.fort.at + from
			for i in 2400:
				p = siege.fort.confine(p, p.move_toward(siege.fort.way(p, siege.fort.at + goal), 0.08))
			if p.distance_to(siege.fort.at + goal) > 0.5:
				maze += 1
				print("  bloqué : ", from, " vers ", goal, " en ", p - siege.fort.at)
	check(maze == 0, "on va partout dans le fort, escaliers compris")
	var arms := Battle.new([{"army": "valbrume", "count": 2, "captains": 2, "loadouts": ["longue", "bouclier", "hache"]}, {"army": "bandits", "count": 2}], 2)
	check(not arms.units[0].stats["shield"] and arms.units[1].stats["shield"] and arms.units[2].stats["look"]["item"] == "hache", "chacun son arme")
	check(float(arms.units[2].stats["damage"]) > float(arms.units[0].stats["damage"]) and float(arms.units[1].stats["damage"]) < float(arms.units[0].stats["damage"]), "la hache frappe fort, le bouclier moins")
	# Reproductible : utile pour rejouer un bug et pour le réseau.
	var x := make(10)
	var y := make(10)
	for i in 1200:
		x.step({}, DT)
		y.step({}, DT)
	check(x.units[4].pos == y.units[4].pos and x.active_count(0) == y.active_count(0), "même graine = même bataille")


func _stats(a: String, b: String, n: int) -> void:
	var wins: Array[int] = [0, 0]
	var total: float = 0.0
	var left: float = 0.0
	var kills: Dictionary = {"melee": 0, "ranged": 0, "hero": 0, "riders": 0}
	var routs: int = 0
	var unfinished: int = 0
	for s in n:
		var battle := make(20, a, b, s + 1)
		while battle.winner() < 0 and battle.time < 300.0:
			battle.step({}, DT)
			for e in battle.events:
				if e["kind"] == "rout":
					routs += 1
		total += battle.time
		var w: int = battle.winner()
		if w < 0:
			unfinished += 1
		else:
			wins[w] += 1
			left += battle.active_count(w)
		for u in battle.units:
			kills[u.group] += u.kills
	print("%s / %s : victoires %s, durée %.0f s, survivants du vainqueur %.1f, fuites %.1f, tués par %s, inachevées %d" % [a, b, wins, total / n, left / n, float(routs) / n, kills, unfinished])
	check(unfinished == 0, "les batailles se terminent")


func _perf() -> void:
	for count: int in [20, 75]:
		var b := make(count)
		var worst: int = 0
		var sum: int = 0
		for i in 1500:
			var t: int = Time.get_ticks_usec()
			b.step({}, DT)
			t = Time.get_ticks_usec() - t
			worst = maxi(worst, t)
			sum += t
		print("%d contre %d : règles %.2f ms par tick en moyenne, pire %.2f ms" % [count, count, sum / 1500000.0, worst / 1000.0])
