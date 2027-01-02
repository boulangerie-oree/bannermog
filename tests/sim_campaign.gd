extends SceneTree
## Campagnes entières jouées par un automate (les deux camps par l'IA).
## [RACE=elfe|nain|gnome|orc] godot --headless -s tests/sim_campaign.gd -- <graine>

const DT: float = 1.0 / 60.0


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var seed_value: int = int(args[0]) if args.size() > 0 else 1
	var c := Campaign.new("", seed_value, OS.get_environment("RACE"))
	var battles: int = 0
	var lost: int = 0
	var turns: int = 0
	# SUITE=1 : on joue aussi l'après, jusqu'à deux assauts de la Cohorte.
	var after: bool = OS.has_environment("SUITE")
	var freed_on: int = -1
	while (not c.freed or after and c.bands[-1].get("raids", 0) < 3) and battles < (60 if after else 30) and c.day < 200.0 and turns < 600:
		if c.won:
			freed_on = int(c.day)
			c.judge(seed_value % 3)
			c.onward()
			print("  la vallée est libre : ", c.news)
		turns += 1
		if turns == 400:
			print("  ! l'automate tourne en rond : jour %d pos %s but %s, troupe %d/%d, or %d, vivres %d, bandes %s" % [int(c.day), c.pos, c.goal, c.soldiers(), c.max_soldiers(), c.gold, int(c.food), c.bands.map(func(b: Dictionary) -> String: return "x" if b["beaten"] else str(c.band_size(b["id"])))])
		_shop(c)
		if c.met >= 0:
			c.choose(_sensible(c))
			c.choose(-1)
		if c.meet < 0:
			_march(c)
		if c.meet >= 0:
			battles += 1
			var r: Dictionary = c.band_rules(c.meet)
			var before: int = c.soldiers()
			var size: int = c.band_size(c.meet)
			var out: Array = _fight(c, seed_value * 100 + battles)
			if not out[0]:
				lost += 1
			print("j%3d %-26s %2d contre %2d -> %s, reste %2d, or %d, vivres %d, moral %d (%.0f s)" % [int(c.day), r["name"], before, size + 1, "victoire" if out[0] else "DEFAITE", c.soldiers(), c.gold, int(c.food), int(c.morale), out[1]])
	print("  compagnons : ", c.company)
	print("FIN graine %d : %s en %d jours, %d batailles dont %d perdues, troupe %d, or %d, niveau %d" % [seed_value, "GAGNEE" if c.freed else "pas finie", int(c.day), battles, lost, c.soldiers(), c.gold, c.level_of("Joueur")])
	quit()


## Le choix le plus avantageux, comme un joueur : des vivres seulement s'il en manque, des hommes s'il reste de la place.
func _sensible(c: Campaign) -> int:
	var best: int = -1
	var top: float = -INF
	var choices: Array = c.rules["encounters"][c.met]["choices"]
	for i in choices.size():
		var o: Dictionary = choices[i]
		if not c.can_choose(i):
			continue
		var food_worth: float = 1.0 if c.food < 30.0 else 0.2
		var score: float = o.get("gold", 0) + o.get("food", 0) * food_worth + o.get("morale", 0) * 1.5 + o.get("renown", 0) * 3.0 - o.get("days", 0.0) * 20.0 + o.get("melee", 0) * 9.0 + o.get("veteran", 0) * 18.0 + o.get("prisoners", 0) * 6.0 + o.get("drill", 0) * 0.5
		if o.has("recruit"):
			score += 300.0
		if o.has("vow"):
			score += 60.0
		if o.has("bonded"):
			score += 60.0
		if o.has("fight"):
			# On ne cherche la bagarre qu'avec une troupe remplie.
			score += float(c.rules["bands"][int(o["fight"])]["gold"]) * 0.6 if c.soldiers() >= 24 and c.morale > 45.0 else -200.0
		if score > top:
			top = score
			best = i
	return best


func _shop(c: Campaign) -> void:
	for a: String in ["cmd", "vig", "end"]:
		c.spend("Joueur", a)
	if c.place_here().get("kind", "") != "village" or c.meet >= 0:
		return
	c.ransom()
	if c.waiting() != "" and c.gold > 110:
		c.hear()
		return
	if c.can_finish_quest():
		c.finish_quest()
	c.take_quest()
	while c.food < c.soldiers() * 0.05 * 12.0 and c.can_buy_food():
		c.buy_food()
	var reserve: int = c.soldiers() * 4
	while c.gold > reserve and (c.can_recruit("melee") or c.can_recruit("ranged")):
		var want: String = "melee" if c.count_of("melee") < c.count_of("ranged") * 2 else "ranged"
		if c.can_recruit("riders") and c.soldiers() > 34 and c.count_of("riders") * 7 < c.soldiers():
			want = "riders"
		c.recruit(want if c.can_recruit(want) else ("ranged" if want == "melee" else "melee"))
	for kind: String in ["melee", "ranged", "riders"]:
		while c.gold > reserve and c.can_upgrade(kind):
			c.upgrade(kind)
	for slot: String in ["weapon", "armor"]:
		if c.gold > reserve + 150:
			c.buy_gear("Joueur", slot)


## Vers la bande la plus faible encore debout, ou vers un village quand la troupe est trop maigre.
func _march(c: Campaign) -> void:
	var best: int = -1
	for b in c.bands:
		if not b["beaten"] and (best < 0 or c.band_size(b["id"]) < c.band_size(best)):
			best = b["id"]
	# Assez d'hommes pour le fort : il y va, comme un joueur, au lieu de courir après les bandes qui se reforment.
	var bold: bool = c.ready_for_fort() or c.day > 45.0 and c.soldiers() > 42 and c.morale > 60.0
	if bold:
		for b in c.bands:
			if not b["beaten"] and c.band_rules(b["id"]).get("boss", false):
				best = b["id"]
	if c.freed:
		# Tenir le fort : on attend la Cohorte troupe pleine, puis on va à elle.
		var late: Dictionary = c.bands[-1]
		if not late["beaten"]:
			best = late["id"]
			bold = c.soldiers() >= c.max_soldiers() * 0.85
		if not late["beaten"] and c.holds_fort() and c.pos.distance_to(c.fort_at()) < 50.0:
			if not c.camping:
				c.camp()
			for i in 400:
				c.step(0.05)
				if c.meet >= 0:
					return
			return
	var need_men: bool = not bold and best < 0 or not bold and c.soldiers() < c.band_size(best) * 1.2
	var to: Vector2 = c.bands[best]["at"] if best >= 0 else c.pos
	if (need_men and c.gold >= 40 and c.soldiers() < c.max_soldiers()) or c.food < 3.0 and c.gold >= 25:
		var near: float = INF
		for p: Dictionary in c.rules["places"]:
			var at := Vector2(p["at"][0], p["at"][1])
			# Pour recruter, seulement là où l'on veut bien nous suivre.
			if need_men and c.food >= 3.0 and c.rules["folks"][p.get("folk", "humain")]["side"] != c.rules["folks"][c.origin]["side"]:
				continue
			if p["kind"] == "village" and at.distance_to(c.pos) < near:
				near = at.distance_to(c.pos)
				to = at
		if near < 30.0:
			_shop(c)
			to = c.bands[best]["at"] if best >= 0 else c.pos
	if best < 0 and c.freed and to == c.pos:
		to = Vector2(1250, 700) if c.pos.distance_to(Vector2(1250, 700)) > 60.0 else Vector2(1060, 540)
	if c.holds_fort() and best == c.bands[-1]["id"] and to == c.bands[best]["at"]:
		to = c.fort_at()
	c.travel(to)
	for i in 120:
		c.step(1.0 / 10.0 / 2.0)
		if c.meet >= 0:
			return


func _fight(c: Campaign, seed_value: int) -> Array:
	var setups: Array = c.setups()
	setups[0]["human"] = false
	var b := Battle.new(setups, seed_value)
	var t: float = 0.0
	while b.winner() < 0 and t < 400.0:
		b.step({}, DT)
		t += DT
	if b.winner() < 0:
		print("  ! bataille sans fin : %d contre %d encore debout" % [b.active_count(0), b.active_count(1)])
	var left: Dictionary = {"melee": [0, 0, 0], "ranged": [0, 0, 0], "riders": [0, 0, 0]}
	for u in b.units:
		if u.team == 0 and u.id_named != "":
			if not u.alive():
				left["named"] = left.get("named", []) + [u.id_named]
			continue
		if u.team == 0 and u.alive() and u.group != "hero":
			left[u.group][u.tier] += 1
	var hero: Unit = b.units[b.teams[0].heroes[0]]
	var victory: bool = b.winner() == 0
	c.reward([hero.kills], ["one" if hero.melee_stats["shield"] else "two"], victory)
	c.settle(victory, left, b.units.filter(func(u: Unit) -> bool: return u.team == 1 and u.alive() and u.group != "hero").size(), not b.units[b.teams[1].leader].alive())
	return [victory, t]
