extends Node
## Campagne à deux : --net-map=host|ami. La carte est reçue, l'ami dirige, bataille, retour sur la carte.

var main: Node
var role: String


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--net-map="):
			role = a.trim_prefix("--net-map=")
	_go.call_deferred()


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func check(ok: bool, what: String) -> void:
	print("%s %s : %s" % ["ok   " if ok else "ECHEC", role, what])


func _go() -> void:
	var net: Net = main.net
	main.net_demo = true
	net.my_name = role
	net.my_folk = "gnome" if role == "ami" else "humain"
	if role == "host":
		net.host()
		await wait(3.0)
		main.open_campaign(Campaign.new("valbrume", 7))
		await wait(4.0)
		var c: Campaign = main.campaign
		check(c.goal.distance_to(Vector2(600, 520)) < 2.0 and c.pos.distance_to(Vector2(225, 672)) > 20.0, "l'ami a fait marcher la troupe")
		c.goal = c.pos
		c.met = 2
		await wait(2.5)
		check(c.met < 0 and c.renown == 3 and main.roadside == null, "l'ami a choisi pour la troupe au bord de la route")
		if OS.has_environment("NUIT"):    # NUIT=1 : la bande attaque le camp, une compagne dans la ligne
			c.raid = true
			c.company = {"brune": {"since": 0.0, "bond": false, "hurt": 0.0}}
		c.meet = 0
		main._steer("challenge" if OS.has_environment("DEFI") else "fight")    # DEFI=1 : le défi au chef, à deux
		await wait(5.0)
		var g: BattleGame = main.battle_game
		check(g != null and g.battle.teams[0].heroes.size() == 2 and g.battle.time > 1.0, "bataille de campagne à deux")
		check(g.battle.units[0].id == "captain_valbrume" and g.battle.units[1].id == "captain_gnome", "l'ami se bat en gnome à côté d'un humain")
		if OS.has_environment("NUIT"):
			check(g.field.hour == "nuit" and g.battle.units.any(func(u: Unit) -> bool: return u.id_named == "brune"), "de nuit, entre les tentes, avec Brune")
		# Victoire forcée : l'ennemi tombe.
		for u in g.battle.units:
			if u.team == 1:
				u.set_state(Fighter.State.DEAD)
		await wait(1.5)
		main.end_campaign_battle()
		await wait(2.0)
		check(main.battle_game == null and main.map_view != null and main.campaign.bands[0]["beaten"] and main.campaign.soldiers() == 20 and main.campaign.hero("ami")["xp"] >= 4, "retour à la carte, butin et troupe intacte")
		# Deuxième joute du tournoi : c'est à l'ami de courir, l'hôte regarde.
		main.campaign.tilt = 1
		main._steer("tilt")
		await wait(5.0)
		g = main.battle_game
		check(g != null and g.battle.joust and g.battle.teams[0].champion == 1 and g.battle.units[1].mounted() and not g.battle.units[0].mounted() and g.battle.time > 1.0, "tournoi : l'ami court la lice")
		g.battle.units[g.battle.teams[1].leader].unseat()
		await wait(1.5)
		main.end_campaign_battle()
		await wait(1.5)
		check(main.map_view != null and main.campaign.tilt == 2 and main.campaign.hero("ami")["xp"] >= 7, "tournoi : joute gagnée, la suivante attend")
		# Le fort est tombé : l'ami juge le Percepteur et fait repartir la troupe.
		main.campaign.won = true
		main.campaign.freed = true
		await wait(4.0)
		check(not main.campaign.won and main.campaign.verdict == 1 and main.triumph == null and main.map_view.visible, "l'ami a jugé le Percepteur, la route reprend")
		net.close_map()
		main.show_menu()
		await wait(1.5)
		DirAccess.remove_absolute(Campaign.SAVE)
	else:
		await wait(1.0)
		net.join("127.0.0.1")
		# Un démarrage lent (premier lancement) ne doit pas faire échouer le test.
		for i in 80:
			if main.map_view != null:
				break
			await wait(0.1)
		await wait(1.0)
		check(main.map_view != null and main.campaign != null and main.campaign.soldiers() == 20 and main.map_view.me == "ami", "carte reçue")
		main.visit_village()
		check(main.village != null and not main.map_view.visible, "visite du village à pied")
		main.village.talk(1)
		main.leave_village()
		check(main.village == null and main.map_view.visible, "retour du village à la carte")
		main._steer("goto", 600, 520)
		for i in 60:
			if main.campaign.met >= 0:
				break
			await wait(0.1)
		await wait(0.6)
		check(main.roadside != null and not main.map_view.visible, "rencontre au bord de la route reçue")
		main._steer("choose", 0)
		await wait(0.5)
		main._steer("choose", -1)
		await wait(4.3)
		check(main.battle_game != null and main.battle_game.puppet.received > 5, "bataille reçue")
		if OS.has_environment("NUIT"):
			check(main.battle_game.field.hour == "nuit" and main.battle_game.battle.units.any(func(u: Unit) -> bool: return u.id_named == "brune"), "la même nuit chez l'ami")
		await wait(4.0)
		for i in 40:
			if main.battle_game == null:
				break
			await wait(0.1)
		check(main.battle_game == null and main.map_view != null and main.campaign.bands[0]["beaten"], "ramené sur la carte")
		for i in 60:
			if main.battle_game != null:
				break
			await wait(0.1)
		await wait(3.0)
		var g: BattleGame = main.battle_game
		check(g != null and g.battle.joust and g.me.mounted() and g.me.index == g.battle.teams[0].champion and g.me.pos.y > -31.5, "tournoi : en selle, lance au poing")
		for i in 90:
			if main.battle_game == null and main.map_view != null:
				break
			await wait(0.1)
		for i in 60:
			if main.triumph != null:
				break
			await wait(0.1)
		check(main.triumph != null and not main.map_view.visible, "scène de victoire reçue")
		main._steer("judge", 1)
		await wait(0.5)
		main._steer("onward")
		for i in 70:
			if main.map_view == null:
				break
			await wait(0.1)
		check(main.map_view == null and main.menu.visible, "l'hôte referme la carte")
	get_tree().quit()
