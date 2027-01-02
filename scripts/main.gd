extends Node
## Menu, boucle de jeu et lien entre les règles, les commandes et l'affichage.

var balance: Dictionary
var duel: Duel
var views: Array[FighterView] = []
var player: PlayerInput
var ai: AiInput
var demo_ai: AiInput          ## IA qui remplace le joueur (captures automatiques)
var camera: Camera3D
var hud: Hud
var sfx: Sfx
var world: Node3D
var ui: CanvasLayer
var menu: Control
var pause_label: Label
var chosen: String = "knight"
var level: String = "normal"
var score: Array[int] = [0, 0]
var _freeze: float = 0.0
var _slow: float = 0.0
var _shake: float = 0.0
var _step_timer: float = 0.0
var _ended: bool = false
var _playing: bool = false
var _previous: Array[int] = [0, 0]
var training: bool = false
var _parries: int = 0
var _tries: int = 0
var fps_label: Label
var arena: Arena
var battle_game: BattleGame
var army: String = "valbrume"
var enemy: String = "bandits"
var terrain: String = ""           ## bataille rapide : lieu choisi, vide pour le hasard
var army_size: int = 20
var boon: String = "fer"
var army_color: String = ""
var quality: Quality
var showcase: Showcase
var last_stop: String = "Orée"  ## où la troupe s'est arrêtée en dernier : décor de l'écran d'accueil
var net: Net
const WEAPONS: Array = [["longue", "Épée longue"], ["bouclier", "Épée et bouclier"], ["hache", "Hache lourde"], ["lance", "Lance à cheval"]]
const HEADS: Array = [["", "Heaume"], ["camail", "Camail"], ["nu", "Tête nue"], ["dame", "Chevaleresse"]]
var learned: bool = false       ## les conseils de la première bataille ont été suivis ou rangés
var _weapon_rows: Array[HBoxContainer] = []
var _head_rows: Array[HBoxContainer] = []
var _folk_rows: Array[HBoxContainer] = []
var _sides: HBoxContainer
var _folk_text: Label
var _last_folk: Dictionary = {"droite": "humain", "gauche": "orc"}   ## la dernière race prise dans chaque camp
var campaign: Campaign          ## nul hors campagne
var map_view: MapView
var village: VillageVisit
var roadside: Roadside
var triumph: Triumph
var _map_wait: float = 0.0
var net_demo: bool = false      ## tests : l'ordinateur joue à la place des joueurs
var _duel_marks: Impacts
var _music_level: float = 0.6


const PAUSE_TEXT: String = "PAUSE\n\nÉchap : reprendre\nR : recommencer\nM : menu\nF11 : plein écran\nF3 : images par seconde\n\nZQSD bouger · Maj courir · Espace esquiver · F cheval\nClic gauche frapper · Clic droit parer · Tab verrouiller · E relever"


func _ready() -> void:
	get_tree().auto_accept_quit = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	balance = Duel.load_balance()
	world = Node3D.new()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	camera = Camera3D.new()
	camera.fov = 68.0
	add_child(camera)
	camera.position = Vector3(5, 3.2, -8)
	camera.look_at(Vector3(0, 1.2, 0))
	sfx = Sfx.new()
	add_child(sfx)
	player = PlayerInput.new()
	add_child(player)
	UiStyle.setup(get_window())
	ui = CanvasLayer.new()
	add_child(ui)
	hud = Hud.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.input = player
	hud.camera = camera
	ui.add_child(hud)
	pause_label = Label.new()
	pause_label.add_theme_font_size_override("font_size", 30)
	pause_label.add_theme_color_override("font_outline_color", Color.BLACK)
	pause_label.add_theme_constant_override("outline_size", 10)
	pause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pause_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	pause_label.visible = false
	ui.add_child(pause_label)
	fps_label = _label("", 16, Color.WHITE)
	fps_label.position = Vector2(12, 8)
	fps_label.visible = false
	ui.add_child(fps_label)
	quality = Quality.new()
	add_child(quality)
	net = Net.new()
	net.name = "Net"
	add_child(net)
	net.started.connect(_open_battle_net)
	net.stopped.connect(show_menu)
	net.lost.connect(func(_reason: String) -> void:
		if battle_game != null and battle_game.net != null:
			show_menu())
	net.map_state.connect(_on_map_state)
	net.map_closed.connect(show_menu)
	net.map_wished.connect(_on_map_wish)
	net.lost.connect(func(_reason: String) -> void:
		if map_view != null and campaign != null and not net.hosting and battle_game == null:
			show_menu())
	_load_settings()
	quality.refresh()
	_build_menu()
	_frame_menu()
	sfx.ambience()
	sfx.set_music_level(_music_level)
	sfx.music("menu")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--battle-view"):
			add_child(load("res://tests/view_battle.gd").new())
		elif a.begins_with("--sound-test"):
			add_child(load("res://tests/sound_battle.gd").new())
		elif a.begins_with("--net-test"):
			add_child(load("res://tests/net_player.gd").new())
		elif a.begins_with("--net-life"):
			add_child(load("res://tests/net_life.gd").new())
		elif a.begins_with("--net-map"):
			add_child(load("res://tests/net_map.gd").new())


func _build_menu() -> void:
	menu = MarginContainer.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.theme = UiStyle.theme
	for side: String in ["margin_left", "margin_top", "margin_bottom"]:
		menu.add_theme_constant_override(side, 28)
	ui.add_child(menu)
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.custom_minimum_size.x = 735
	panel.add_child(box)
	var name_ := _label("BANNERMOG", 60, UiStyle.PALE)
	name_.add_theme_font_override("font", UiStyle.title)
	box.add_child(name_)
	box.add_child(_label("Batailles sous la lune brisée", 22, UiStyle.GOLD))
	var tabs := TabContainer.new()
	tabs.tab_alignment = TabBar.ALIGNMENT_CENTER
	tabs.add_theme_font_size_override("font_size", 19)
	tabs.clip_tabs = false
	box.add_child(tabs)
	tabs.add_child(_campaign_tab())
	tabs.add_child(_battle_tab())
	tabs.add_child(_duel_tab())
	var lobby := Lobby.new()
	lobby.build(self)
	tabs.add_child(lobby)
	tabs.add_child(_settings_tab())
	var quit := Button.new()
	quit.text = "Quitter"
	quit.pressed.connect(leave_game)
	box.add_child(quit)


func _settings_tab() -> VBoxContainer:
	var box: VBoxContainer = _tab("Réglages")
	box.add_theme_constant_override("separation", 14)
	box.add_child(_slider("Sensibilité de la souris", 0.3, 2.5, player.sensitivity_scale, func(v: float) -> void:
		player.sensitivity_scale = v
		_save_settings()))
	box.add_child(_slider("Musique", 0.0, 1.0, _music_level, func(v: float) -> void:
		_music_level = v
		if sfx != null:
			sfx.set_music_level(v)
			_save_settings()))
	box.add_child(_slider("Volume", 0.0, 1.0, db_to_linear(AudioServer.get_bus_volume_db(0)), func(v: float) -> void:
		_set_volume(v)
		_save_settings()))
	box.add_child(field("Qualité graphique", _choice([[-1, "Auto"], [0, "Basse"], [1, "Moyenne"], [2, "Haute"]], quality.choice, func(v: int) -> void:
		quality.pick(v)
		_save_settings())))
	var again := Button.new()
	again.text = "Revoir les conseils à la prochaine bataille"
	again.pressed.connect(func() -> void:
		learned = false
		_save_settings()
		again.text = "Ils t'attendent à la prochaine bataille")
	box.add_child(again)
	box.add_child(_label("F11 : plein écran    F3 : images par seconde\nEn automatique, la qualité baisse toute seule si le jeu rame.", 15, Color("9fb4d8")))
	return box


func _tab(title: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = title
	box.add_theme_constant_override("separation", 7)
	box.add_child(Control.new())   # un souffle sous les onglets
	return box


func _campaign_tab() -> VBoxContainer:
	var box: VBoxContainer = _tab("Campagne")
	box.add_child(_label("Une troupe, une carte. Marche, recrute, paie la solde,\net prends le fort du Percepteur.", 17, Color.WHITE))
	var resume: Button = main_button("CONTINUER", func() -> void: open_campaign(Campaign.restore()))
	resume.visible = Campaign.has_save()
	box.add_child(resume)
	box.visibility_changed.connect(func() -> void: resume.visible = Campaign.has_save())
	box.add_child(HSeparator.new())
	box.add_child(field("Ton camp", _side_choice()))
	box.add_child(field("Ta race", folk_choice(true)))
	_folk_text = _label("", 16, UiStyle.PALE)
	_folk_text.custom_minimum_size.y = 46
	box.add_child(_folk_text)
	box.add_child(field("Ton allure", head_choice()))
	box.add_child(field("Ton arme", weapon_choice()))
	box.add_child(main_button("NOUVELLE CAMPAGNE", func() -> void: open_campaign(Campaign.new("", randi(), net.my_folk))))
	box.add_child(_label("À plusieurs : héberge d'abord, puis reviens ici. La troupe part de ta ville.", 15, Color("9fb4d8")))
	_sync_folk()
	return box


# --- Campagne ----------------------------------------------------------------

## Affiche la carte. Chez un invité, `c` est la copie reçue de l'hôte.
func open_campaign(c: Campaign) -> void:
	if c == null:
		return
	campaign = c
	if not _guest():
		_update_party()
	_close_battle()
	_show_map()


func _show_map() -> void:
	_close_map()
	sfx.music("menu")
	_playing = false
	menu.visible = false
	hud.duel = null
	get_tree().paused = false
	pause_label.visible = false
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_decor("")
	MapScene.loadout = net.my_loadout()
	map_view = MapView.new()
	map_view.campaign = campaign
	map_view.me = net.names.get(multiplayer.get_unique_id(), net.my_name) if net.active else net.my_name
	map_view.shared = net.active
	MapScene.coat = int(campaign.steed_of(map_view.me).get("coat", -1))
	MapScene.rider = map_view.me
	map_view.go_to.connect(func(at: Vector2) -> void: _steer("goto", roundi(at.x), roundi(at.y)))
	map_view.action.connect(_on_map_button)
	ui.add_child(map_view)


func _close_map() -> void:
	_end_visit()
	if map_view != null:
		ui.remove_child(map_view)
		map_view.queue_free()
		map_view = null


## Visite à pied du village où se trouve la troupe. La carte reste en place, cachée.
func visit_village() -> void:
	if village != null or campaign == null or campaign.meet >= 0 or (campaign.place_here().get("kind", "") != "village" and not campaign.camping):
		return
	map_view.visible = false
	VillagePlans.camp_hour = campaign.site()["hour"] if campaign.light_hour() < 0.80 else "nuit"
	VillagePlans.night = campaign.light_hour() >= 0.80
	_remember("Campement" if campaign.camping else str(campaign.place_here()["name"]))
	village = VillageVisit.new()
	village.host = self
	world.add_child(village)
	village.start(campaign, map_view.me)
	camera.fov = 68.0
	quality.refresh()


func leave_village() -> void:
	_end_visit()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if map_view != null:
		map_view.visible = true


## Gens croisés sur la route : une petite scène, la même chez tous les joueurs.
func _open_roadside() -> void:
	_end_visit()
	map_view.visible = false
	roadside = Roadside.new()
	roadside.host = self
	world.add_child(roadside)
	roadside.start(campaign)
	quality.refresh()


## Le fort est tombé : la cour, le jugement du Percepteur, puis la route reprend.
func _open_triumph() -> void:
	_end_visit()
	map_view.visible = false
	triumph = Triumph.new()
	triumph.host = self
	world.add_child(triumph)
	triumph.start(campaign)
	quality.refresh()


func _end_visit() -> void:
	if triumph != null:
		world.remove_child(triumph)
		triumph.queue_free()
		triumph = null
		sfx.weather("jour")
	if roadside != null:
		world.remove_child(roadside)
		roadside.queue_free()
		roadside = null
		sfx.weather("jour")
	if village == null:
		return
	world.remove_child(village)
	village.queue_free()
	village = null
	sfx.weather("jour")


func _guest() -> bool:
	return net.active and not net.hosting


## Un ordre du joueur de cet ordinateur : appliqué ici, ou demandé à l'hôte.
func _steer(kind: String, a: int = 0, b: int = 0) -> void:
	if _guest():
		net.wish_map(kind, a, b)
	else:
		_on_map_wish(net.my_name, kind, a, b)


func _on_map_button(id: String) -> void:
	if id == "visit":
		visit_village()
	elif id == "leave":
		if net.hosting:
			net.close_map()
		elif net.active:
			net.close()
			net.changed.emit()
		show_menu()
	else:
		_steer(id)


func _on_map_wish(player: String, kind: String, a: int, b: int) -> void:
	if campaign == null or battle_game != null:
		return
	match kind:
		"goto":
			campaign.travel(Vector2(a, b))
		"melee", "ranged", "riders":
			campaign.recruit(kind)
			campaign.save()
		"food":
			campaign.buy_food()
			campaign.save()
		"up_melee", "up_ranged", "up_riders":
			campaign.upgrade(kind.trim_prefix("up_"))
			campaign.save()
		"ransom":
			campaign.ransom()
			campaign.save()
		"enlist":
			campaign.enlist()
			campaign.save()
		"take_quest":
			campaign.take_quest()
			campaign.save()
		"finish_quest":
			campaign.finish_quest()
			campaign.save()
		"vig", "end", "cmd":
			campaign.spend(player, kind)
			campaign.save()
		"weapon", "armor":
			campaign.buy_gear(player, kind)
			campaign.save()
		"care":
			campaign.care(player)
			campaign.save()
		"horse0", "horse1", "horse2":
			campaign.buy_horse(player, int(kind.right(1)))
			campaign.save()
		"choose":
			campaign.choose(a)
			campaign.save()
		"judge":
			campaign.judge(a)
			campaign.save()
		"onward":
			campaign.onward()
			campaign.save()
		"flee":
			campaign.flee()
			campaign.save()
		"tilt":
			_tilt()
		"fight":
			if campaign.meet >= 0:
				_fight()
		"claim":
			campaign.claim(player)
			campaign.save()
		"tend":
			campaign.tend()
			campaign.save()
		"feast":
			campaign.feast_camp()
			campaign.save()
		"hone":
			campaign.hone()
			campaign.save()
		"camp":
			campaign.camp()
			campaign.save()
		"hear":
			campaign.hear()
		"guard":
			campaign.post_guard()
			campaign.save()
		"challenge":
			_update_party()
			if campaign.can_challenge():
				_fight(true)


## Une joute du tournoi : la lice pour décor, les amis devant la clôture.
func _tilt() -> void:
	_update_party()
	if not campaign.start_tilt():
		return
	campaign.save()
	var setups: Array = campaign.tilt_setups()
	setups[0]["loadouts"] = [net.my_loadout()]
	var friends: int = net.guests().size() if net.hosting else 0
	_close_map()
	if friends > 0:
		setups[0]["captains"] = friends
		net.launch(setups, randi())
	else:
		_open_battle(setups, net_demo, 0)


func _fight(challenge: bool = false) -> void:
	_update_party()
	campaign.save()
	var setups: Array = campaign.challenge_setups() if challenge else campaign.setups()
	setups[0]["loadouts"] = [net.my_loadout()]
	var friends: int = net.guests().size() if net.hosting else 0
	_close_map()
	if friends > 0:
		setups[0]["captains"] = friends
		net.launch(setups, randi())
	else:
		_open_battle(setups, net_demo, 0)


## Les joueurs présents : l'hôte puis ses amis, dans l'ordre des capitaines.
func _update_party() -> void:
	var list: Array = [net.my_name]
	if net.hosting:
		for id: int in net.guests():
			list.append(net.names[id])
	campaign.party = list
	campaign.enroll(net.my_name, net.my_folk)
	if net.hosting:
		for id: int in net.guests():
			campaign.enroll(net.names[id], net.folks.get(id, ""))


## Fin d'une bataille de campagne : pertes et butin, puis retour à la carte.
func end_campaign_battle() -> void:
	if campaign == null or battle_game == null or _guest():
		return
	var b: Battle = battle_game.battle
	if b.joust:
		campaign.settle_tilt(b.winner() == 0)
		campaign.save()
		if net.hosting:
			net.back_to_lobby()
		_close_battle()
		_show_map()
		return
	if b.duel:
		campaign.settle_challenge(b.winner() == 0)
		for who: String in campaign.party:
			campaign.hero(who)["xp"] += 4 if b.winner() == 0 else 1
		campaign.save()
		if net.hosting:
			net.back_to_lobby()
		_close_battle()
		_show_map()
		return
	var left: Dictionary = {"melee": [0, 0, 0], "ranged": [0, 0, 0], "riders": [0, 0, 0], "kin": Campaign.no_kin()}
	for u in b.units:
		if u.team == 0 and u.id_named != "":
			if not u.alive():
				left["named"] = left.get("named", []) + [u.id_named]
			continue
		if u.team == 0 and u.alive() and u.group != "hero":
			left[u.group][u.tier] += 1
			for folk: String in Campaign.FOLKS:
				if b.rules["armies"][Campaign.FOLKS[folk]["army"]][u.group] == u.id:
					left["kin"][folk][u.group] += 1
	var kills: Array = []
	var skills: Array = []
	for i in b.teams[0].heroes:
		kills.append(b.units[i].kills)
		skills.append("one" if b.units[i].melee_stats["shield"] else "two")
	campaign.reward(kills, skills, b.winner() == 0)
	campaign.settle(b.winner() == 0, left, b.units.filter(func(u: Unit) -> bool: return u.team == 1 and u.alive() and u.group != "hero").size(), not b.units[b.teams[1].leader].alive())
	for n in mini(b.teams[0].heroes.size(), campaign.party.size()):
		if b.units[b.teams[0].heroes[n]].steed == Fighter.Steed.DEAD:
			campaign.hurt_horse(campaign.party[n])
	campaign.save()
	if net.hosting:
		net.back_to_lobby()
	_close_battle()
	_show_map()


func _on_map_state(data: Dictionary) -> void:
	if not _guest() or battle_game != null:
		return
	if campaign == null or map_view == null:
		campaign = Campaign.new(data["army"], 1, data.get("origin", ""))
		campaign.from_dict(data)
		_show_map()
	else:
		campaign.from_dict(data)


func _process_map(delta: float) -> void:
	sfx.fray(battle_game.fray() if battle_game != null else 0.0, delta)
	# La troupe repart (un ami la dirige) : la visite se termine.
	if village != null and (campaign.meet >= 0 or (campaign.place_here().get("kind", "") != "village" and not campaign.camping)):
		leave_village()
	if campaign != null and map_view != null and battle_game == null and (campaign.met >= 0) != (roadside != null):
		if campaign.met >= 0:
			_open_roadside()
		else:
			_end_visit()
			map_view.visible = true
	if campaign != null and map_view != null and battle_game == null and campaign.won != (triumph != null):
		if campaign.won:
			_open_triumph()
		else:
			_end_visit()
			map_view.visible = true
	if campaign == null or battle_game != null or _guest():
		return
	if map_view != null:
		campaign.step(delta)
		_update_party()
		_map_wait -= delta
		if net.hosting and _map_wait <= 0.0:
			_map_wait = 0.15
			net.send_map(campaign.to_dict())


## Une armée au menu, précédée de son camp : « Droite : Valbrume, épées et arbalètes ».
func _side(id: String) -> Array:
	var known: Dictionary = Battle.load_rules()
	var a: Dictionary = known["armies"][id]
	return [id, "%s : %s" % [known["camps"][a["camp"]]["name"], a["pitch"]]]


func _battle_tab() -> VBoxContainer:
	var box: VBoxContainer = _tab("Bataille")
	box.add_child(field("Ton armée", _choice(["valbrume", "ramelune", "sonnebraise", "tournecoque", "fer_serment", "mille_veilles", "hautes_jarres"].map(_side), army, func(v: String) -> void: army = v)))
	box.add_child(field("Adversaire", _choice([["bandits", "Bandits du Percepteur"], ["rival", "Le camp d'en face"]], enemy, func(v: String) -> void: enemy = v)))
	box.add_child(field("Champ de bataille", _choice([["", "Au hasard"], ["champs", "Champs"], ["landes", "Landes"], ["foret", "Forêt"], ["gue", "Gué"], ["fort", "Fort à prendre"], ["tenu", "Fort à tenir"], ["camp", "Camp, la nuit"]], terrain, func(v: String) -> void: terrain = v)))
	box.add_child(field("Éclat de ton étendard", _choice([["fer", "Fer : encaisser"], ["braise", "Braise : frapper"], ["vigie", "Vigie : tenir le moral"]], boon, func(v: String) -> void: boon = v)))
	box.add_child(field("Ton arme", weapon_choice()))
	box.add_child(field("Couleurs", _choice([["", "D'origine"], ["6b2f6e", "Pourpre"], ["2f6b4a", "Émeraude"], ["b8862d", "Or"], ["c9c4b4", "Ivoire"]], army_color, func(v: String) -> void: army_color = v)))
	box.add_child(field("Soldats par camp", _choice([[20, "20"], [40, "40"], [74, "74"]], army_size, func(v: int) -> void: army_size = v)))
	box.add_child(field("Difficulté", _choice([["facile", "Facile"], ["normal", "Normal"], ["difficile", "Difficile"]], level, func(v: String) -> void: level = v)))
	box.add_child(main_button("EN BATAILLE", func() -> void: start_battle()))
	box.add_child(_label("Plante ton étendard près du combat (G) : tes hommes y sont plus forts.\nS'il tombe, leur moral s'effondre.", 15, Color("9fb4d8")))
	return box


## Droite ou Gauche : on garde la dernière race choisie dans chaque camp.
func _side_choice() -> HBoxContainer:
	var known: Dictionary = Battle.load_rules()["camps"]
	_sides = _choice([["droite", known["droite"]["name"]], ["gauche", known["gauche"]["name"]]], "", func(v: String) -> void: pick_folk(_last_folk[v]))
	var i: int = 0
	for side: String in ["droite", "gauche"]:
		_sides.get_child(i).set_meta("side", side)
		(_sides.get_child(i) as Button).tooltip_text = ", ".join(known[side]["peoples"])
		i += 1
	return _sides


## Les races. Au menu Campagne, celles du camp choisi seulement, et celles qui arrivent en grisé.
func folk_choice(by_side: bool) -> HBoxContainer:
	var rules: Dictionary = Campaign.load_rules()
	var folks: Dictionary = rules["folks"]
	var row: HBoxContainer = _choice(folks.keys().map(func(id: String) -> Array: return [id, folks[id]["name"]]), net.my_folk, pick_folk)
	for i in folks.size():
		row.get_child(i).set_meta("folk", folks.keys()[i])
		if by_side:
			row.get_child(i).set_meta("side", folks[folks.keys()[i]]["side"])
	if by_side:
		for side: String in rules["soon"]:
			for who: String in rules["soon"][side]:
				var b := Button.new()
				b.text = who
				b.disabled = true
				b.tooltip_text = "Bientôt, avec sa propre ville"
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.set_meta("side", side)
				row.add_child(b)
	_folk_rows.append(row)
	return row


## Changer de race : le capitaine du menu se montre aussitôt, dans sa ville de départ.
func pick_folk(folk: String) -> void:
	net.my_folk = folk
	if folk != "humain" and net.my_head in ["camail", "dame"]:
		net.my_head = "nu"    # seuls les humains ont quatre allures
	_sync_folk()
	last_stop = Campaign.load_rules()["folks"][folk]["home"]
	_save_settings()
	if showcase != null and menu != null and menu.visible:
		_decor("menu")
		showcase.dress(net.my_loadout(), net.my_folk)


func _sync_folk() -> void:
	var me: Dictionary = Campaign.load_rules()["folks"][net.my_folk]
	_last_folk[me["side"]] = net.my_folk
	for row: HBoxContainer in _folk_rows:
		for b: Button in row.get_children():
			b.visible = b.get_meta("side", me["side"]) == me["side"]
			if b.toggle_mode:
				b.set_pressed_no_signal(b.get_meta("folk") == net.my_folk)
	if _sides != null:
		for b: Button in _sides.get_children():
			b.set_pressed_no_signal(b.get_meta("side") == me["side"])
	for row in _head_rows:
		for i in HEADS.size():
			var b: Button = row.get_child(i)
			b.visible = net.my_folk == "humain" or HEADS[i][0] in ["", "nu"]
			b.set_pressed_no_signal(HEADS[i][0] == net.my_head)
			if i == 0:
				b.text = "Heaume" if net.my_folk == "humain" else "Casque"
	if _folk_text != null:
		_folk_text.text = me["say"]


## Arme et apparence du joueur : la même rangée dans plusieurs onglets, toutes gardées d'accord entre elles.
func weapon_choice() -> HBoxContainer:
	return _shared(WEAPONS, net.my_weapon, _weapon_rows, func(v: String) -> void: net.my_weapon = v)


func head_choice() -> HBoxContainer:
	return _shared(HEADS, net.my_head, _head_rows, func(v: String) -> void: net.my_head = v)


func _shared(options: Array, current: String, rows: Array[HBoxContainer], store: Callable) -> HBoxContainer:
	var row: HBoxContainer = _choice(options, current, func(v: String) -> void:
		store.call(v)
		_save_settings()
		if showcase != null:
			showcase.dress(net.my_loadout(), net.my_folk)
		for other in rows:
			for i in options.size():
				(other.get_child(i) as Button).set_pressed_no_signal(options[i][0] == v))
	rows.append(row)
	return row


func _duel_tab() -> VBoxContainer:
	var box: VBoxContainer = _tab("Duel")
	box.add_child(field("Ton combattant", _choice([["knight", "Chevalier : rapide, épée longue"], ["orc", "Orc : lourd, bouclier"]], chosen, func(v: String) -> void: chosen = v)))
	box.add_child(field("Adversaire", _choice([["facile", "Facile"], ["normal", "Normal"], ["difficile", "Difficile"]], level, func(v: String) -> void: level = v)))
	var mode := CheckBox.new()
	mode.text = "Entraînement à la parade (personne ne meurt, l'adversaire attaque sans cesse)"
	mode.button_pressed = training
	mode.toggled.connect(func(on: bool) -> void: training = on)
	box.add_child(mode)
	box.add_child(main_button("COMBATTRE", func() -> void:
		score = [0, 0]
		start_duel()))
	var tilt := Button.new()
	tilt.text = "JOUTE À CHEVAL : le premier désarçonné a perdu"
	tilt.add_theme_font_size_override("font_size", 20)
	tilt.pressed.connect(func() -> void: start_joust())
	box.add_child(tilt)
	box.add_child(_label("La flèche rouge au-dessus de l'ennemi montre où parer.\nParer au dernier moment l'étourdit.", 15, Color("9fb4d8")))
	return box


## Lance une bataille, seul ou avec les joueurs du salon. La difficulté change le nombre d'ennemis.
func start_battle(demo: bool = false, seed_value: int = 0) -> void:
	var foe: String = enemy
	if foe == "rival":
		var left: Array = ["fer_serment", "mille_veilles", "hautes_jarres"]
		foe = (["valbrume", "ramelune", "sonnebraise", "tournecoque"] if army in left else left).pick_random()
	var mine: Dictionary = {"army": army, "count": army_size, "riders": army_size / 7, "boon": boon, "human": not demo, "loadouts": [net.my_loadout()]}
	if army_color != "":
		mine["color"] = army_color
	var theirs: int = roundi(army_size * {"facile": 0.75, "normal": 1.0, "difficile": 1.3}[level])
	var friends: int = net.guests().size() if net.hosting else 0
	if friends > 0:
		# Chaque ami vaut quelques hommes de plus en face.
		mine["captains"] = friends
		theirs += friends * 3
	var setups: Array = [mine, {"army": foe, "count": theirs, "riders": theirs / 7, "boon": ["fer", "braise", "vigie"].pick_random()}]
	if terrain != "":
		mine["site"] = {"place": terrain, "hour": ["soir", "matin", "jour", "pluie"].pick_random()}
	if terrain == "camp":
		mine["site"]["hour"] = "nuit"
	if terrain == "tenu":
		mine["site"]["place"] = "fort"
		mine["site"]["held"] = true
	if terrain == "fort":
		setups[1]["count"] = roundi(theirs * 0.75)    # les murs comptent pour des hommes
	if friends > 0:
		net.launch(setups, seed_value if seed_value != 0 else randi())
	else:
		_open_battle(setups, demo, seed_value)


## Duel entre deux joueurs : une bataille sans troupe, chacun chef de son camp.
func start_friend_duel(seed_value: int = 0, joust: bool = false) -> void:
	if not net.hosting or net.guests().size() != 1:
		return
	var mine: Dictionary = {"army": army, "count": 0, "human": true, "duel": true}
	if army_color != "":
		mine["color"] = army_color
	mine["site"] = {"place": ["champs", "landes"].pick_random() if terrain in ["", "fort", "tenu", "foret", "gue", "camp"] else terrain, "hour": ["soir", "matin", "jour"].pick_random()}
	if joust:
		mine["joust"] = true
		mine["site"] = {"place": "champs", "hour": ["soir", "matin", "jour"].pick_random(), "lists": true}
	net.launch([mine, {"army": army, "count": 0, "human": true, "color": "8a2f26"}], seed_value if seed_value != 0 else randi())


## Joute contre l'ordinateur : deux lances, deux chevaux, une barrière. La difficulté pèse sur sa lance.
func start_joust(demo: bool = false, seed_value: int = 0) -> void:
	var site: Dictionary = {"place": "champs", "hour": ["soir", "matin", "jour"].pick_random(), "lists": true}
	var mine: Dictionary = {"army": "valbrume" if chosen == "knight" else "fer_serment", "count": 0, "human": not demo, "duel": true, "joust": true, "site": site, "color": "2c437c", "rider": net.my_name if net.my_name != "Joueur" else "Toi", "loadouts": [net.my_loadout()]}
	# Les jouteurs du tournoi, du plus tendre au plus rude.
	var foe: Dictionary = Campaign.new().rules["tourney"]["foes"][["facile", "normal", "difficile"].find(level)]
	_open_battle([mine, {"army": "valbrume", "count": 0, "rider": foe["name"], "color": foe["color"], "loadouts": ["lance:" + foe["head"] if foe.has("head") else "lance"], "nerve": {"facile": 0.3, "normal": 0.17, "difficile": 0.08}[level], "heroes": [{"vig": {"facile": -2, "normal": 0, "difficile": 2}[level]}]}], demo, seed_value)


func _open_battle_net(setups: Array, seed_value: int, mine: int, names: Dictionary) -> void:
	_open_battle(setups, net_demo, seed_value, mine, net, names)


func _open_battle(setups: Array, demo: bool, seed_value: int, mine: int = -1, session: Net = null, names: Dictionary = {}) -> void:
	_close_map()
	sfx.music("battle")
	_decor("")
	camera.fov = 68.0
	_close_battle()
	_playing = false
	hud.duel = null
	for v in views:
		v.queue_free()
	views.clear()
	battle_game = BattleGame.new()
	battle_game.host = self
	world.add_child(battle_game)
	battle_game.start(setups, demo, seed_value, mine, session, names)
	if setups[0].has("site") and not setups[0].get("site", {}).get("lists", false):
		_remember("%s,%s" % [battle_game.field.place, battle_game.field.hour])
	net.set_busy(true)
	menu.visible = false
	quality.refresh()
	quality.watching = true
	_set_paused(false)


func _close_battle() -> void:
	if _duel_marks != null:
		_duel_marks.queue_free()
		_duel_marks = null
	Trample.reset()
	if battle_game == null:
		return
	world.remove_child(battle_game)
	battle_game.queue_free()
	battle_game = null
	net.set_busy(false)
	sfx.weather("jour")
	player.free_look = false
	quality.watching = false


## Un seul décor à la fois, construit à la première demande : "menu", "duel", ou aucun (carte, village, bataille).
func _decor(which: String) -> void:
	if which == "menu" and showcase != null and showcase.where != last_stop:
		showcase.queue_free()
		showcase = null
	if which == "menu" and showcase == null:
		showcase = Showcase.new()
		world.add_child(showcase)
		showcase.build(last_stop)
		last_stop = showcase.where
		showcase.dress(net.my_loadout(), net.my_folk)
	if which == "duel" and arena == null:
		arena = Arena.new()
		world.add_child(arena)
		arena.build(balance["arena_radius"])
	for pair: Array in [[showcase, "menu"], [arena, "duel"]]:
		var node: Node3D = pair[0]
		if node == null:
			continue
		if pair[1] == which and node.get_parent() == null:
			world.add_child(node)
		elif pair[1] != which and node.get_parent() != null:
			world.remove_child(node)
	if which == "menu":
		showcase.settle()
	quality.refresh()


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


## Une ligne de réglage : le nom à gauche, toujours à la même place, et ce qu'on règle à droite.
func field(text: String, control: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := _label(text, 18, Color(UiStyle.INK, 0.8))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size.x = 172
	row.add_child(l)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	return row


## Le bouton qui lance la partie : doré, pour qu'on le voie tout de suite.
func main_button(text: String, pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", UiStyle.title)
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color", UiStyle.PALE)
	b.add_theme_stylebox_override("normal", UiStyle.box(Color(0.30, 0.22, 0.09, 0.95), UiStyle.GOLD, 2))
	b.add_theme_stylebox_override("hover", UiStyle.box(Color(0.42, 0.32, 0.14, 0.95), UiStyle.PALE, 2))
	b.pressed.connect(pressed)
	return b


func _choice(options: Array, current: Variant, picked: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var group := ButtonGroup.new()
	for o: Array in options:
		var b := Button.new()
		b.text = o[1]
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = o[0] == current
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(picked.bind(o[0]))
		row.add_child(b)
	return row


func _slider(text: String, low: float, high: float, value: float, changed: Callable) -> HBoxContainer:
	var s := HSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = 0.05
	s.value = value
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(changed)
	return field(text, s)


func _set_volume(v: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001)))


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load("user://reglages.cfg") != OK:
		return
	player.sensitivity_scale = config.get_value("jeu", "sensibilite", 1.0)
	_set_volume(config.get_value("jeu", "volume", 1.0))
	net.my_name = Net.clean_name(str(config.get_value("jeu", "nom", "Joueur")))
	net.my_weapon = str(config.get_value("jeu", "arme", "longue"))
	net.my_head = str(config.get_value("jeu", "tete", ""))
	net.my_folk = str(config.get_value("jeu", "race", "humain"))
	if not Battle.FOLK_ARMIES.has(net.my_folk):
		net.my_folk = "humain"
	net.my_color = str(config.get_value("jeu", "couleur_capitaine", ""))
	_music_level = config.get_value("jeu", "musique", 0.6)
	learned = config.get_value("jeu", "appris", false)
	last_stop = str(config.get_value("jeu", "halte", "Orée"))
	quality.choice = config.get_value("jeu", "qualite", -1)
	quality.level = 2 if quality.choice < 0 else quality.choice


func _remember(stop: String) -> void:
	if stop != last_stop:
		last_stop = stop
		_save_settings()


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("jeu", "sensibilite", player.sensitivity_scale)
	config.set_value("jeu", "nom", net.my_name)
	config.set_value("jeu", "couleur_capitaine", net.my_color)
	config.set_value("jeu", "arme", net.my_weapon)
	config.set_value("jeu", "tete", net.my_head)
	config.set_value("jeu", "race", net.my_folk)
	config.set_value("jeu", "musique", _music_level)
	config.set_value("jeu", "volume", db_to_linear(AudioServer.get_bus_volume_db(0)))
	config.set_value("jeu", "qualite", quality.choice)
	config.set_value("jeu", "appris", learned)
	config.set_value("jeu", "halte", last_stop)
	config.save("user://reglages.cfg")


func start_duel() -> void:
	sfx.music("battle")
	_decor("duel")
	camera.fov = 68.0
	_close_battle()
	for v in views:
		v.queue_free()
	views.clear()
	_duel_marks = Impacts.new()
	world.add_child(_duel_marks)
	duel = Duel.new(chosen, "orc" if chosen == "knight" else "knight", balance)
	if net.my_head != "":
		# Le joueur garde l'apparence choisie.
		var mine: Fighter = duel.fighters[0]
		mine.stats = mine.stats.duplicate()
		var look: Dictionary = (FighterView.LOOKS[mine.id] as Dictionary).duplicate()
		look["model"] = Battle.load_rules()["figures"].get(look["model"], {}).get(net.my_head, look["model"])
		mine.stats["look"] = look
	for f in duel.fighters:
		var v := FighterView.new()
		world.add_child(v)
		v.setup(f)
		v.update_view(1.0)
		views.append(v)
	var ai_level: Dictionary = balance["ai"][level].duplicate()
	if training:
		# Attaques fréquentes, aucune défense : on travaille la parade.
		ai_level.merge({"attack_every": 1.0, "block_chance": 0.0, "dodge_chance": 0.0}, true)
	ai = AiInput.new(ai_level)
	_parries = 0
	_tries = 0
	hud.duel = duel
	hud.training_text = "Entraînement : pare les coups" if training else ""
	hud.say("En garde !", 1.4)
	player.cam_yaw = 0.0
	player.lock_on = true
	_ended = false
	_freeze = 0.0
	_slow = 0.0
	_playing = true
	menu.visible = false
	_set_paused(false)


## Caméra de l'écran d'accueil : la troupe à droite du panneau.
func _frame_menu() -> void:
	_decor("menu")
	camera.fov = 45.0
	camera.position = Vector3(1.1, 1.55, -13.2)
	camera.look_at(Vector3(0.9, 1.45, 0))
	camera.h_offset = 0.0
	camera.v_offset = 0.0


func show_menu() -> void:
	# Quitter en pleine bataille de campagne : la troupe sera retrouvée comme avant le combat.
	if campaign != null and not _guest():
		campaign.save()
	campaign = null
	_close_map()
	sfx.music("menu")
	_playing = false
	_close_battle()
	menu.visible = true
	for v in views:
		v.queue_free()
	views.clear()
	_frame_menu()
	hud.duel = null
	get_tree().paused = false
	pause_label.visible = false
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Fermer le jeu : on prévient les autres joueurs et on range, puis le processus s'arrête net.
## (Le nettoyage de Godot peut attendre sans fin une tâche du moteur graphique, et le jeu resterait ouvert en arrière-plan.)
func leave_game() -> void:
	net.close()
	get_window().hide()
	await get_tree().create_timer(0.15, true, false, true).timeout
	OS.kill(OS.get_process_id())


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		leave_game()
	# Pause automatique si on change de fenêtre.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and ((_playing and not _ended) or (battle_game != null and not battle_game.ended)):
		_set_paused(true)


func _set_paused(paused: bool) -> void:
	# Une touche pressée pendant la pause ne doit pas déclencher d'esquive à la reprise.
	player.clear()
	# À plusieurs, la bataille ne s'arrête pas pour un seul joueur.
	var shared: bool = battle_game != null and battle_game.net != null
	get_tree().paused = paused and not shared
	if shared:
		battle_game.away = paused
	pause_label.text = "LA BATAILLE CONTINUE\n\nÉchap : reprendre\nM : quitter la bataille\nF11 : plein écran" if shared else PAUSE_TEXT
	pause_label.visible = paused
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_F3:
			fps_label.visible = not fps_label.visible
		KEY_F11:
			var full: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		KEY_ENTER, KEY_KP_ENTER:
			if battle_game != null and campaign != null and battle_game.ended:
				end_campaign_battle()
		KEY_ESCAPE:
			if _playing or battle_game != null:
				_set_paused(not pause_label.visible)
		KEY_R:
			if _playing:
				start_duel()
			elif battle_game != null and battle_game.puppet == null:
				# À plusieurs, seul l'hôte relance, et seulement une fois la bataille finie.
				if campaign != null:
					if battle_game.ended:
						end_campaign_battle()
				elif battle_game.battle.duel:
					if battle_game.ended:
						if battle_game.net == null:
							start_joust()
						else:
							start_friend_duel(0, battle_game.battle.joust)
				elif battle_game.net == null or battle_game.ended:
					start_battle()
		_:
			if (_playing or battle_game != null) and pause_label.visible and event.keycode == KEY_M:
				if battle_game != null and battle_game.net != null:
					if net.hosting:
						net.back_to_lobby()
					else:
						net.close()
						net.changed.emit()
				show_menu()


func _physics_process(delta: float) -> void:
	_process_map(delta)
	if not _playing or get_tree().paused or _freeze > 0.0:
		return
	var first: Fighter = duel.fighters[0]
	var second: Fighter = duel.fighters[1]
	var mine: Command = demo_ai.command(first, second, delta) if demo_ai != null else player.command(first, second, delta)
	var commands: Array[Command] = [mine, ai.command(second, first, delta)]
	duel.step(commands, delta)
	if training:
		_train_tick()
	for i in 2:
		var f: Fighter = duel.fighters[i]
		if f.state == Fighter.State.RELEASE and _previous[i] != Fighter.State.RELEASE:
			sfx.play("whoosh", 0.8 if f.id == "orc" else 1.1)
		_previous[i] = f.state
	for e in duel.events:
		_on_event(e)


## En entraînement, la vie et l'endurance remontent et les parades sont comptées.
func _train_tick() -> void:
	for f in duel.fighters:
		f.stamina = float(f.stats["stamina"])
		f.health = float(f.stats["health"])
	for e in duel.events:
		if e["target"] == 0 and e["kind"] in ["hit", "glance", "block", "parry"]:
			_tries += 1
			if e["kind"] in ["block", "parry"]:
				_parries += 1
			hud.training_text = "Entraînement : %d parades sur %d coups" % [_parries, _tries]


func _on_event(e: Dictionary) -> void:
	var target: Fighter = duel.fighters[e["target"]]
	var attacker: Fighter = duel.fighters[e["attacker"]]
	var between: Vector2 = target.pos.lerp(attacker.pos, 0.3)
	var at := Vector3(between.x, 1.35, between.y)
	var on_me: bool = e["target"] == 0
	match e["kind"]:
		"hit", "kill", "glance":
			sfx.play("thud")
			if e["kind"] == "glance":
				sfx.play("clang", 0.7, -6.0)
			if target.id == "orc":
				sfx.play("orc", 0.9 if e["kind"] != "kill" else 0.75, -4.0)
			elif e["kind"] == "kill":
				sfx.play("cry", 1.0, -3.0)
			views[e["target"]].flash()
			if e["kind"] == "kill":
				_duel_marks.stain(target.pos, 1.6)
				_duel_marks.dust(target.pos)
			elif e["kind"] == "hit":
				_duel_marks.stain(target.pos, randf_range(0.5, 0.9))
			_burst(at, Color("c0271f") if e["kind"] != "glance" else Color("ffd27a"), 18)
			_freeze = 0.07
			_shake = 0.22 if on_me else 0.12
			_damage_number(at, int(e["damage"]), on_me)
			# Bref ralenti sur les gros coups (chargés, avec élan, à la tête ou dans le dos).
			if int(e["damage"]) >= int(balance["big_hit"]):
				_slow = maxf(_slow, 0.28)
				_shake += 0.08
			if on_me:
				hud.hurt()
		"block":
			sfx.play("shield" if target.id == "orc" else "clang")
			_burst(at, Color("ffd27a"), 12)
			_freeze = 0.05
			_shake = 0.08
		"parry":
			sfx.play("parry")
			_burst(at, Color("9fe8ff"), 28)
			_freeze = 0.1
			hud.say("Parade parfaite !" if on_me else "Il a paré !")
		"guard_break":
			sfx.play("clang", 0.7)
			sfx.play("wood", 0.7)
			_burst(at, Color("ffb050"), 30)
			_shake = 0.25
			hud.say("Garde brisée !")
		"dodged":
			hud.say("Esquive !", 0.6)
	if e["kind"] == "kill":
		_ended = true
		_slow = 1.4
		score[e["attacker"]] += 1
		var result: String = "VICTOIRE" if e["attacker"] == 0 else "DÉFAITE"
		hud.say("%s  %d - %d   ·   R : revanche" % [result, score[0], score[1]], 9999.0)


func _burst(at: Vector3, color: Color, amount: int) -> void:
	# Rouge : gouttes de sang sombres et lourdes. Sinon : étincelles vives et brèves.
	var blood: bool = color.r > 0.5 and color.g < 0.3
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = amount * 2
	p.lifetime = 0.55 if blood else 0.32
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.4 if blood else 5.5
	p.scale_amount_min = 0.35
	p.scale_amount_max = 1.2
	p.particle_flag_align_y = true
	var mesh: PrimitiveMesh
	if blood:
		mesh = SphereMesh.new()
		mesh.radius = 0.010
		mesh.height = 0.045
		mesh.radial_segments = 6
		mesh.rings = 3
		p.material_override = MeshKit.mat(Color("480806"), 0.0, 0.45)
	else:
		mesh = BoxMesh.new()
		mesh.size = Vector3(0.007, 0.07, 0.007)
		p.material_override = MeshKit.mat(color, 0.0, 0.5, 4.0)
	p.mesh = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(p)
	p.position = at
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


func _damage_number(at: Vector3, value: int, on_me: bool) -> void:
	var l := Label3D.new()
	l.text = str(value)
	l.font = UiStyle.title
	l.font_size = 64
	l.outline_size = 6
	l.outline_modulate = Color(0, 0, 0, 0.35)
	l.pixel_size = 0.0021
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = Color("ff6a55") if on_me else Color("ffe9b0")
	world.add_child(l)
	l.position = at + Vector3(0, 0.45, 0)
	var tween: Tween = l.create_tween()
	tween.tween_property(l, "position:y", l.position.y + 0.45, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.45)
	tween.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.35).set_delay(0.45)
	tween.tween_callback(l.queue_free)


func _process(delta: float) -> void:
	if fps_label.visible:
		fps_label.text = "%d images/s" % Engine.get_frames_per_second()
	if not _playing or get_tree().paused:
		return
	var real: float = delta / maxf(Engine.time_scale, 0.05)
	_freeze -= real
	_slow -= real
	Engine.time_scale = 0.35 if _slow > 0.0 else 1.0
	var visual: float = 0.0 if _freeze > 0.0 else delta
	for v in views:
		v.update_view(visual)
	_footsteps(visual)
	_move_camera(real)


func _footsteps(delta: float) -> void:
	var f: Fighter = duel.fighters[0]
	_step_timer -= delta * f.velocity.length()
	if _step_timer <= 0.0 and f.velocity.length() > 1.0:
		sfx.play("step", 1.0, -10.0)
		_step_timer = 1.25


func _move_camera(delta: float) -> void:
	var f: Fighter = duel.fighters[0]
	var forward := Vector3(sin(player.cam_yaw), 0, cos(player.cam_yaw))
	var right := Vector3(-forward.z, 0, forward.x)
	var pivot := Vector3(f.pos.x, 2.05, f.pos.y) + right * 1.15
	var wanted: Vector3 = pivot - forward * 3.1 * cos(player.cam_pitch) + Vector3(0, -sin(player.cam_pitch) * 3.1 + 0.25, 0)
	camera.position = camera.position.lerp(wanted, 1.0 - exp(-18.0 * delta))
	camera.look_at(pivot + forward * 2.0 + Vector3(0, sin(player.cam_pitch) * 2.0, 0))
	_shake = maxf(0.0, _shake - delta * 0.9)
	camera.h_offset = randf_range(-1, 1) * _shake * 0.25
	camera.v_offset = randf_range(-1, 1) * _shake * 0.25
