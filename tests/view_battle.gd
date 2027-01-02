extends Node
## Images d'une vraie partie, simulée d'une traite puis dessinée : godot -- --battle-view=<armée 0>,<armée 1>,<secondes>,<sortie.png>[,<effectif>[,<angle>]] (avec un angle : sans affichage, caméra dans la mêlée)
## Le joueur est remplacé par l'IA ; la caméra est celle du jeu.

var main: Node


func _ready() -> void:
	main = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--battle-view="):
			# Rien n'est dessiné avant l'image finale (avec --fixed-fps) : le menu et la mise en place coûtent cher sans carte graphique.
			RenderingServer.render_loop_enabled = false
			_run.call_deferred(a.trim_prefix("--battle-view=").split(","))


func _run(a: PackedStringArray) -> void:
	await get_tree().process_frame
	if OS.has_environment("TETE"):
		main.net.my_head = OS.get_environment("TETE")
		if main.showcase != null:
			main.showcase.dress(main.net.my_loadout())
	if a[0] == "carte":
		var c := Campaign.new("", 3, OS.get_environment("RACE"))
		if OS.has_environment("LIEU"):    # LIEU=x,y : point de la carte
			c.pos = Vector2(float(OS.get_environment("LIEU").split(",")[0]), float(OS.get_environment("LIEU").split(",")[1]))
		c.travel(c.pos if OS.has_environment("LIEU") else Vector2(600, 520))
		for i in int(float(a[2]) * 60.0):
			c.step(1.0 / 60.0)
		if int(a[1]) == 1:
			# Au village, avec de quoi tout montrer.
			c.pos = c.home_at()
			c.goal = c.pos
			c.meet = -1
			c.gold = 400
			c.prisoners = 4
			c.troop_xp = {"melee": 40, "ranged": 40, "riders": 10}
			if OS.has_environment("JOUR"):
				c.day = float(OS.get_environment("JOUR"))
			c.hero(main.net.my_name)["xp"] = 25
		if OS.get_environment("HEURE") != "":
			c.day = 6.0 * (float(OS.get_environment("HEURE")) + 0.7)
		if OS.has_environment("LIBRE"):
			c.won = true
			c.freed = true
			c.bands[4]["beaten"] = true
			c.judge(1)
			c.onward()
		if OS.has_environment("AMIS"):
			c.renown = 40
			c.company = {"brune": {"since": 0.0, "bond": true, "hurt": 0.0}, "odile": {"since": 0.0, "bond": false, "hurt": 90.0}}
		if OS.has_environment("CAMP"):
			c.camping = true
		main.open_campaign(c)
		main.set_physics_process(false)
		if OS.has_environment("ZOOM"):
			main.map_view.scene.zoom = float(OS.get_environment("ZOOM"))
		await _save(a[3])
		return
	if a[0] == "face":
		# Duel entre amis : face,<unité regardée>,<secondes>,<sortie.png>. Les deux sont joués par l'ordinateur.
		main._open_battle([{"army": "valbrume", "count": 0, "human": true, "duel": true, "site": {"place": "landes", "hour": "soir"}, "loadouts": ["longue:nu"]}, {"army": "valbrume", "count": 0, "human": true, "color": "8a2f26", "loadouts": ["bouclier:dame"]}], true, 5, int(a[1]), null, {0: "Hôte", 1: "Ami"})
		var duel: BattleGame = main.battle_game
		duel.set_physics_process(false)
		duel.set_process(false)
		for i in int(float(a[2]) * 60.0):
			duel._physics_process(1.0 / 60.0)
			duel._process(1.0 / 60.0)
		await _save(a[3])
		return
	if a[0] == "route":
		# Gens croisés sur la route : route,<numéro>,<secondes>,<sortie.png>.
		var c := Campaign.new("", 3, OS.get_environment("RACE"))
		c.pos = Vector2(float(OS.get_environment("X")) if OS.has_environment("X") else 820.0, 300 + 90 * int(a[1]))
		c.goal = c.pos
		c.met = int(a[1])
		main.open_campaign(c)
		for i in int(float(a[2]) * 60.0) + 2:
			await get_tree().process_frame
		await _save(a[3])
		return
	if a[0] == "triomphe":
		# La cour du fort après la victoire : triomphe,<jugement ou -1>,<secondes>,<sortie.png>.
		var c := Campaign.new("", 3, OS.get_environment("RACE"))
		c.troops = {"melee": [6, 9, 5], "ranged": [5, 4, 3], "riders": [0, 2, 0]}
		c.day = 41.0
		c.renown = 212
		c.pos = Vector2(1390, 230)
		c.goal = c.pos
		c.won = true
		c.freed = true
		c.judge(int(a[1]))
		main.open_campaign(c)
		for i in int(float(a[2]) * 60.0) + 2:
			await get_tree().process_frame
		await _save(a[3])
		return
	if a[0] == "village":
		# Deuxième valeur : à qui l'on parle (-1 : personne).
		var c := Campaign.new("", 3, OS.get_environment("RACE"))
		c.gold = 400
		c.prisoners = 3
		c.hero(main.net.my_name)["steed"] = {"name": "Givre", "kind": 0, "coat": 3, "price": 140, "lame": 9.0}
		for p: Dictionary in c.rules["places"]:
			if p["name"] == OS.get_environment("VILLAGE"):
				c.pos = Vector2(p["at"][0], p["at"][1])
				c.goal = c.pos
		if OS.get_environment("VILLAGE") == "Campement":
			c.pos = Vector2(60, 560)
			c.goal = c.pos
			c.hurt = [["melee", 0, 4.0], ["melee", 1, 5.0], ["ranged", 0, 3.0]]
			c.camping = true
		if OS.get_environment("VILLAGE") == "Fort":
			c.freed = true
			c.verdict = 0
			c.bands[4]["beaten"] = true
			c.pos = c.fort_at()
			c.goal = c.pos
			c.hurt = [["melee", 0, 4.0]]
			c.camping = true
		if OS.get_environment("HEURE") != "":
			c.day = 6.0 * (float(OS.get_environment("HEURE")) + 0.7)
			c.next_met = c.day + 9.0
		main.open_campaign(c)
		main.visit_village()
		if int(a[1]) >= 0:
			var who: Unit = main.village._folk[int(a[1])]
			main.village.me.pos = who.pos + Vector2.from_angle(PI / 2.0 - who.yaw) * 1.7
		if int(a[1]) == -2:
			# Les enfants et le chien, de près.
			var kid: Vector2 = main.village._passers[4]["unit"].pos
			main.village._passers[5]["unit"].pos = kid + Vector2(1.0, 0.3)
			main.village.me.pos = kid + Vector2(0.4, -2.2)
			for b: Critter in main.village.scene.beasts:
				if b.dog:
					b.position = Vector3(kid.x - 1.1, 0, kid.y - 0.4)
		main.village.talk(maxi(-1, int(a[1])))
		for i in int(float(a[2]) * 60.0):
			await get_tree().process_frame
		if OS.has_environment("OEIL"):
			# Caméra libre au village aussi.
			var o: PackedFloat64Array = OS.get_environment("OEIL").split_floats(",")
			main.village.set_process(false)
			main.village._ui.visible = false
			main.camera.position = Vector3(o[0], o[1], o[2])
			main.camera.look_at(Vector3(o[3], o[4], o[5]))
			main.camera.fov = 50.0
		await _save(a[3])
		return
	if a[0] == "menu":
		# Deuxième valeur : onglet. Le troisième ouvre aussi un salon. ACCUEIL=<village ou lieu,heure> : décor.
		if OS.has_environment("ACCUEIL"):
			main.last_stop = OS.get_environment("ACCUEIL")
			main._decor("menu")
		if OS.has_environment("RACE"):
			main.pick_folk(OS.get_environment("RACE"))
		var tabs: TabContainer = main.menu.find_children("*", "TabContainer", true, false)[0]
		tabs.current_tab = int(a[1])
		if int(a[1]) == 3 and int(a[2]) == 1:
			main.net.my_name = "Hôte"
			main.net.host()
			main.net.names[7] = "Ami"
			main.net.web_code = "2K81G0Q"
			main.net.changed.emit()
		await _save(a[3])
		return
	if a[0] == "duel":
		# Duel contre l'IA, le joueur laissé à une IA lui aussi.
		main.chosen = a[1]
		main.start_duel()
		main.menu.visible = false
		main.demo_ai = AiInput.new(main.balance["ai"]["normal"])
		main.set_physics_process(false)
		main.set_process(false)
		for i in int(float(a[2]) * 60.0):
			main._physics_process(1.0 / 60.0)
			main._process(1.0 / 60.0)
		await _save(a[3])
		return
	if a.size() > 4 and a[4] != "amis":
		main.army_size = int(a[4])
	main.army = a[0]
	main.enemy = a[1]
	if a.size() == 5 and a[4] == "amis":
		# Affichage d'une partie à trois, sans réseau.
		main._open_battle([{"army": a[0], "count": 20, "captains": 2}, {"army": a[1], "count": 26}], true, 5, 1, null, {0: "Hôte", 1: "Moi", 2: "Ami"})
	elif a[1] == "joute":
		# valbrume,joute,<secondes>,<image>,0[,<angle>]
		main.start_joust(true, int(OS.get_environment("GRAINE")) if OS.has_environment("GRAINE") else 2)
	elif OS.has_environment("CHEF"):
		# CHEF=0 à 6 : la bataille de campagne contre cette bande ; l'œil se pose devant son chef.
		var c := Campaign.new("", 3, OS.get_environment("RACE"))
		c.meet = int(OS.get_environment("CHEF"))
		c.bands[c.meet]["last"] = OS.get_environment("DERNIERE")
		if OS.has_environment("AMIS"):
			c.company = {"brune": {"since": 0.0, "bond": true, "hurt": 0.0}, "anselme": {"since": 0.0, "bond": false, "hurt": 0.0}}
		main._open_battle(c.challenge_setups() if OS.has_environment("DEFI") else c.setups(), true, 5)
	else:
		main.start_battle(true, 5)
	var g: BattleGame = main.battle_game
	var us: int = 0
	var n: int = 0
	g.set_physics_process(false)
	g.set_process(false)
	while g.battle.time < float(a[2]) and not g.ended:
		g._physics_process(1.0 / 60.0)
		var t: int = Time.get_ticks_usec()
		g._process(1.0 / 60.0)
		g.field._process(1.0 / 60.0)
		us += Time.get_ticks_usec() - t
		n += 1
	# FIN=8 : poursuit huit secondes après la victoire, pour voir l'image de fin.
	for i in int(float(OS.get_environment("FIN")) * 60.0):
		g._physics_process(1.0 / 60.0)
		g._process(1.0 / 60.0)
		g.field._process(1.0 / 60.0)
	if a.size() > 5:
		_film(g, float(a[5]))
	if OS.has_environment("OEIL"):
		# OEIL=x,y,z,x,y,z : caméra libre, d'où elle regarde et vers quoi.
		_film(g, 0.0)
		var o: PackedFloat64Array = OS.get_environment("OEIL").split_floats(",")
		main.camera.position = Vector3(o[0], o[1], o[2])
		main.camera.look_at(Vector3(o[3], o[4], o[5]))
	if OS.has_environment("CHEF") and a.size() > 5:
		var it: Unit = g.battle.units[g.battle.teams[1].leader]
		var d: Vector2 = it.forward().rotated(0.5) * 2.6
		main.camera.position = Vector3(it.pos.x + d.x, 1.75, it.pos.y + d.y)
		main.camera.look_at(Vector3(it.pos.x, 1.35, it.pos.y))
	if OS.has_environment("ECHELLE"):
		# ECHELLE=4 : on attend qu'un assaillant soit à quatre mètres de haut sur une échelle, et on le filme de côté.
		for i in 1800:
			g._physics_process(1.0 / 60.0)
			g._process(1.0 / 60.0)
			g.field._process(1.0 / 60.0)
			var up: Array = g.battle.units.filter(func(u: Unit) -> bool: return u.active() and g.battle.fort.climbing(u.pos) and g.battle.fort.height(u.pos) > float(OS.get_environment("ECHELLE")))
			if up.is_empty():
				continue
			_film(g, 0.0)
			var h: float = g.battle.fort.height(up[0].pos)
			main.camera.position = Vector3(up[0].pos.x - 2.6, h + 0.6, up[0].pos.y - 3.4)
			main.camera.look_at(Vector3(up[0].pos.x, h + 0.9, up[0].pos.y))
			break
	if OS.has_environment("SUIVRE"):
		# SUIVRE=frappe|abattu|galop : au plus près d'un cavalier dans cet état (on attend qu'il y en ait un).
		var what: String = OS.get_environment("SUIVRE")
		for i in 1500:
			g._physics_process(1.0 / 60.0)
			g._process(1.0 / 60.0)
			var it: Unit = null
			for u in g.battle.units:
				if OS.has_environment("LANCE") and not u.lancer():
					continue
				if (what == "frappe" and u.mounted() and u.state == Fighter.State.RELEASE and u.progress() > 0.35 and u.progress() < 0.6) or (what == "galop" and u.mounted() and u.velocity.length() > 9.0) or (what == "abattu" and u.steed == Fighter.Steed.DEAD and u.pos.distance_to(u.steed_pos) < 3.0 and g.battle.time > 9.0 and i > 60):
					it = u
			if it != null:
				if what == "abattu":
					for k in 50:
						g._physics_process(1.0 / 60.0)
						g._process(1.0 / 60.0)
				_film(g, 0.0)
				var at: Vector2 = it.steed_pos if what == "abattu" else it.pos
				var side: Vector2 = Vector2(cos(it.course), -sin(it.course)) * (3.6 if it.index % 2 else -3.6) + it.forward() * 1.6
				main.camera.position = Vector3(at.x + side.x, 1.7, at.y + side.y)
				main.camera.look_at(Vector3(at.x, 1.0 if what == "abattu" else 1.5, at.y))
				break
	await _save(a[3], false)
	if g.battle.fort != null:
		print("affichage échelles ", g.battle.fort.up, " ", g.battle.time)
	print("affichage côté processeur : %.2f ms par image ; appels de dessin %d ; triangles %d ; restants %d / %d" % [us / 1000.0 / maxi(n, 1),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		g.battle.active_count(0), g.battle.active_count(1)])
	if OS.has_environment("DETAIL"):
		await _detail(g)
	OS.kill(OS.get_process_id())


## DETAIL=1 : ce que coûte chaque partie de l'image, en la cachant.
func _detail(g: BattleGame) -> void:
	# Le moteur n'écarte ce que les murs cachent qu'au bout de une dizaine d'images dessinées.
	if g.battle.fort != null:
		var vp: Viewport = g.get_viewport()
		var scale: float = vp.scaling_3d_scale
		vp.scaling_3d_scale = 0.1
		vp.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
		for i in 12:
			await get_tree().process_frame
		vp.scaling_3d_scale = scale
		vp.debug_draw = Viewport.DEBUG_DRAW_DISABLED
		for i in 2:
			await get_tree().process_frame
		print("affichage murs compris : appels de dessin %d ; triangles %d" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		g.get_viewport().get_texture().get_image().save_png("/tmp/murs.png")
	var tell := func(label: String, nodes: Array) -> void:
		var before: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var calls: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		for n: Node3D in nodes:
			n.visible = false
		for i in 3:
			await get_tree().process_frame
		print("  %-22s %8d triangles %5d appels" % [label, before - RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), calls - RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		for n: Node3D in nodes:
			n.visible = true
		for i in 3:
			await get_tree().process_frame
	var views: Array = g.find_children("*", "FighterView", true, false)
	await tell.call("combattants", g._army.views.values() + g._heroes.values())
	await tell.call("dont chevaux", g.find_children("*", "HorseView", true, false))
	var big: Dictionary = {}
	for it: Node in g.field.get_children():
		if it is Node3D and it.visible:
			var key: String = it.name if not it.name.begins_with("@") else it.get_class()
			if it is MultiMeshInstance3D and (it as MultiMeshInstance3D).multimesh.mesh != null:
				key += " " + str((it as MultiMeshInstance3D).multimesh.mesh.resource_path.get_file()) + str((it as Node).get_groups())
			if not big.has(key):
				big[key] = []
			big[key].append(it)
	for key: String in big:
		await tell.call(key.left(60), big[key])
	for sun: DirectionalLight3D in get_tree().get_nodes_in_group("sun"):
		sun.shadow_enabled = false
	await tell.call("(sans ombres ensuite)", [])


func _save(path: String, leave: bool = true) -> void:
	# Les particules n'avancent qu'avec les images : ATTENTE=25 leur laisse le temps d'apparaître (sans rien dessiner).
	for i in int(OS.get_environment("ATTENTE")):
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		get_viewport().get_texture().get_image().save_png(path)
	if leave:
		OS.kill(OS.get_process_id())


## Caméra de reportage : au plus près de la mêlée, sans interface ni chiffres.
func _film(g: BattleGame, angle: float) -> void:
	main.ui.visible = false
	for n: Node in main.find_children("*", "Label3D", true, false):
		n.queue_free()
	for p: CPUParticles3D in main.find_children("*", "CPUParticles3D", true, false):
		if p.one_shot:
			p.queue_free()
	var mid := Vector2.ZERO
	var n: int = 0
	for u in g.battle.units:
		if u.active() and u.group == "melee":
			mid += u.pos
			n += 1
	mid /= maxi(n, 1)
	var from: Vector2 = mid + Vector2.from_angle(angle) * 7.5
	main.camera.position = Vector3(from.x, 1.75, from.y)
	main.camera.look_at(Vector3(mid.x, 1.25, mid.y))
	main.camera.h_offset = 0.0
	main.camera.v_offset = 0.0
