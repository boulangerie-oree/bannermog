class_name BattleGame
extends Node3D
## Une bataille jouable : relie les règles (Battle), le joueur, la caméra et l'affichage.

const ORDER_TEXT: Array[String] = ["SUIVEZ-MOI !", "TENEZ LA POSITION !", "CHARGEZ !"]
const GROUPS: Array = [["Toute la troupe", ["melee", "ranged", "riders"]], ["Mêlée", ["melee"]], ["Tireurs", ["ranged"]], ["Cavaliers", ["riders"]]]

var host: Node                ## main.gd : caméra, sons, effets, menu
var battle: Battle
var me: Unit
var foe: Unit                 ## cible verrouillée
var hud: BattleHud
var _rival: String = ""    # chef ennemi connu, en campagne
var group_choice: int = 0
var ended: bool = false
var demo: bool = false
var net: Net                  ## nul en solo
var puppet: Puppet            ## chez un invité : copie pilotée par l'hôte
var names: Dictionary = {}    ## index d'unité -> nom du joueur
var away: bool = false        ## menu ouvert pendant une partie à plusieurs : le personnage attend
var _army: ArmyView
var _impacts: Impacts
var _trample: Trample
var _heroes: Dictionary = {}
var _banners: Array[BannerView] = []
var _arrows: Dictionary = {}
var _freeze: float = 0.0
var _slow: float = 0.0
var _shake: float = 0.0
var _previous: int = 0
var field: Battlefield
var _lists: Lists            ## décor de la joute, nul autrement
var _step_timer: float = 0.0
var _end_timer: float = 0.0
var _riders: Array[String] = []  ## joute : le nom de chaque cavalier
var _shot: int = -2              ## joute : plan de la présentation
var _hailed: bool = false
var _heard: int = 0
var _coach: Coach             ## conseils de la première bataille


## `mine` : unité du joueur de cet ordinateur. `session` : réseau, nul en solo.
func start(setups: Array, demo_mode: bool = false, seed_value: int = 0, mine: int = -1, session: Net = null, players: Dictionary = {}) -> void:
	demo = demo_mode
	net = session
	names = players
	var battle_seed: int = seed_value if seed_value != 0 else randi()
	if not setups[0].has("site"):
		setups[0]["site"] = Battlefield.any_site(battle_seed)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--site="):    # captures et essais
			setups[0]["site"] = {"place": a.trim_prefix("--site=").split(",")[0], "hour": a.split(",")[1], "held": OS.has_environment("TENU")}
	if not setups[0]["site"].has("folk"):
		# Hors campagne, un combat contre ou avec les orcs se livre une fois sur deux sur leurs terres.
		var orcs: bool = setups.any(func(s: Dictionary) -> bool: return s["army"] == "fer_serment")
		var folk: String = "humain"
		for s: Dictionary in setups:
			folk = {"ramelune": "elfe", "sonnebraise": "nain", "tournecoque": "gnome", "mille_veilles": "mort", "hautes_jarres": "taureau", "pont_goulu": "troll"}.get(s["army"], folk)
		setups[0]["site"]["folk"] = OS.get_environment("PEUPLE") if OS.has_environment("PEUPLE") else ("orc" if orcs and absi(battle_seed / 3) % 2 == 0 else folk)
	setups[0]["site"]["lists"] = setups[0].get("joust", false)
	battle = Battle.new(setups, battle_seed)
	me = battle.units[mine if mine >= 0 else battle.teams[0].leader]
	if net != null:
		if net.hosting:
			net.wished.connect(_on_wish)
		else:
			puppet = Puppet.new(battle, me)
			puppet.me_peer = multiplayer.get_unique_id()
			net.puppet = puppet
			net.finished.connect(_finish)
	Battlefield.woods = battle.grove
	field = Battlefield.new()
	add_child(field)
	Battlefield.keeper = [] if battle.fort == null or battle.teams[1 - battle.fort.foe].army == "bandits" else [battle.teams[1 - battle.fort.foe].color, battle.teams[1 - battle.fort.foe].emblem]
	Battlefield.rammers = "" if battle.fort == null else battle.teams[battle.fort.foe].army
	field.build(battle.rules["battle"]["radius"], setups[0]["site"])
	Battlefield.walls = battle.fort
	if battle.joust:
		_lists = Lists.new()
		add_child(_lists)
		_lists.build(field, [battle.teams[0].color, battle.teams[1].color])
	if battle.fort != null:
		field.crashed.connect(func(at: Vector2) -> void:
			_sound("thud", at, 0.6, 4.0)
			_sound("wood", at, 0.5, 4.0)
			for n in 4:
				_impacts.dust(at + Vector2(0, n * 2.2 - 4.0)))
	host.sfx.weather(field.hour, field.place == "landes")
	var leaders: Array = []
	for t in battle.teams:
		for i in t.heroes:
			leaders.append(i)
			var v := FighterView.new()
			add_child(v)
			var tints: Dictionary = setups[t.index].get("tints", {})
			v.setup(battle.units[i], Color(str(tints[i])) if tints.has(i) else t.color)
			_heroes[i] = v
		var b := BannerView.new()
		add_child(b)
		b.setup(t)
		b.visible = not battle.duel
		_banners.append(b)
	if setups[0].get("challenge", false):
		_witnesses(setups)
	_army = ArmyView.new()
	add_child(_army)
	_army.build(battle, leaders)
	_impacts = Impacts.new()
	add_child(_impacts)
	_trample = Trample.new()
	if field.hour == "nuit":
		_torches()
	for kind: String in ["crossbow", "bow", "spear", "stone"]:
		_arrows[kind] = _arrow_pool(kind)
	hud = BattleHud.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.input = host.player
	hud.camera = host.camera
	hud.game = self
	host.ui.add_child(hud)
	host.ui.move_child(hud, 0)
	hud.say(setups[0].get("title", "Lance au galop, clic relâché au bon moment !") if battle.joust else "En garde !" if battle.duel else "Alerte ! Ils sont dans le camp !" if field.place == "camp" else "Aux armes !" if battle.fort == null else "Tenez le fort ! Un homme au créneau repousse une échelle" if battle.fort.foe == 1 else "[3] Charger : tes hommes poussent le bélier", 2.0 if battle.fort == null else 4.0)
	for who: Dictionary in setups[0].get("named", []):
		_cries[who["id"]] = who.get("cries", {})
	for i in battle.named:
		_hush = 0.0
		_cry(battle.units[i], "held" if battle.fort != null and battle.fort.foe == 1 else "night" if field.hour == "nuit" else "start")
	# Le chef d'en face se présente (campagne).
	if setups.size() > 1 and setups[1].get("line", "") != "":
		_rival = battle.units[battle.teams[1].leader].stats["name"]
		_rival = _rival.left(1).to_upper() + _rival.substr(1)
		hud.say("%s : « %s »" % [_rival, setups[1]["line"]], 6.0)
	if not host.learned and (not demo or OS.has_environment("CONSEILS")) and not battle.duel and battle.fort == null:
		_coach = Coach.new()
		host.ui.add_child(_coach)
		_coach.setup(self)
	host.player.cam_yaw = me.yaw
	host.player.lock_on = battle.duel and not battle.joust
	if battle.joust:
		host.player.cam_pitch = -0.10
		host.player.cam_yaw = me.yaw
		hud.message_time = 0.0
		for t in battle.teams:
			_riders.append(names.get(t.champion, setups[t.index].get("rider", "")))
	host.sfx.play("fanfare" if battle.joust else "horn", 1.0, -3.0)
	_move_camera(1.0)
	if puppet != null:
		net.say_loaded()


func _exit_tree() -> void:
	if hud != null:
		hud.queue_free()
	if is_instance_valid(_coach):
		_coach.queue_free()
	Engine.time_scale = 1.0


func _arrow_pool(kind: String) -> MultiMesh:
	if kind == "stone":
		return _pool(Nature.model("pierre"))
	var model := Node3D.new()
	var thick: float = 1.0 if kind == "spear" else 0.5
	var length: float = {"crossbow": 0.5, "bow": 0.75, "spear": 1.5}[kind]
	MeshKit.cyl(model, 0.012 * thick, 0.012 * thick, length, MeshKit.mat(Color("6a4a30")), Vector3.ZERO, Vector3(PI / 2.0, 0, 0), 6)
	MeshKit.cyl(model, 0.0, 0.026 * thick, 0.14 * thick, MeshKit.mat(Color("8a8f96"), 0.8, 0.4), Vector3(0, 0, length * 0.5), Vector3(PI / 2.0, 0, 0), 4)
	if kind != "spear":
		for turn: float in [0.0, PI / 2.0]:
			MeshKit.box(model, Vector3(0.05, 0.004, 0.12), MeshKit.mat(Color("cfc6ae")), Vector3(0, 0, -length * 0.42), Vector3(0, 0, turn))
	var mm: MultiMesh = _pool(MeshKit.bake(model))
	model.free()
	return mm


func _pool(mesh: Mesh) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = 200
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.custom_aabb = AABB(Vector3(-80, -2, -80), Vector3(160, 40, 160))
	add_child(node)
	return mm


# --- Commandes du joueur ----------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo) or not me.alive() or ended or battle.duel:
		return
	match event.physical_keycode:
		KEY_1, KEY_2, KEY_3:
			var order: int = event.physical_keycode - KEY_1
			_ask("order", group_choice, order)
			hud.say("%s : %s" % [GROUPS[group_choice][0], ORDER_TEXT[order]] if group_choice > 0 else ORDER_TEXT[order], 1.1)
			host.sfx.play("horn", [1.15, 0.85, 1.35][order], -8.0)
		KEY_4:
			_ask("formation")
			host.sfx.play("horn", 1.0, -12.0)
		KEY_5:
			group_choice = (group_choice + 1) % GROUPS.size()
			if group_choice == 3 and battle.teams[0].counts["riders"] == 0:
				group_choice = 0
		KEY_G:
			_ask("banner")
		KEY_E:
			_ask("revive")
		KEY_F:
			_ask("horse")
			if me.mounted() and me.velocity.length() > 3.0:
				hud.say("Trop vite pour descendre", 1.0)
			elif not me.mounted() and me.steed == Fighter.Steed.WAITING and me.pos.distance_to(me.steed_pos) > float(battle.balance["horse"]["near"]):
				hud.say("Ton cheval est trop loin", 1.0)


## Ordre du joueur : appliqué ici, ou demandé à l'hôte.
func _ask(kind: String, a: int = 0, b: int = 0) -> void:
	if puppet != null:
		net.wish(kind, a, b)
		if kind == "banner":
			_banner_hint(me)
	else:
		_on_wish(me.index, kind, a, b)


func _banner_hint(u: Unit) -> void:
	var t: Team = battle.teams[0]
	if t.banner == Team.Banner.PLANTED and u.pos.distance_to(t.banner_pos) > float(battle.rules["banner"]["pickup_range"]):
		hud.say("Approche-toi de l'étendard pour le reprendre", 1.2)
	elif t.banner == Team.Banner.CARRIED and t.bearer != u.index:
		hud.say("C'est %s qui porte l'étendard" % names.get(t.bearer, "un autre"), 1.2)


## Un chef (joueur local ou invité) demande quelque chose. Seul l'hôte passe ici.
func _on_wish(unit: int, kind: String, a: int, b: int) -> void:
	var u: Unit = battle.units[unit]
	if not u.alive() or ended or battle.duel:
		return
	var t: Team = battle.teams[0]
	match kind:
		"order":
			if a in range(GROUPS.size()) and b in range(3):
				battle.give_order(0, GROUPS[a][1], b as Team.Order, unit)
				if u != me:
					hud.feed("%s : %s" % [names.get(unit, "Capitaine"), ORDER_TEXT[b]], Color("ffe9b0"))
		"formation":
			var keys: Array = battle.rules["formations"].keys()
			t.formation = keys[(keys.find(t.formation) + 1) % keys.size()]
			hud.say("Formation : %s" % battle.rules["formations"][t.formation]["name"], 1.1)
		"revive":
			battle.use_revive(unit)
		"horse":
			battle.use_horse(unit)
		"banner":
			if not battle.use_banner(0, unit) and u == me:
				_banner_hint(u)


## Ennemi le plus proche du centre de l'écran, à portée de regard.
func _pick_foe() -> Unit:
	var best: Unit = null
	var best_score: float = INF
	var look := Vector2(sin(host.player.cam_yaw), cos(host.player.cam_yaw))
	for u in battle.units:
		if u.team == me.team or not u.present():
			continue
		var way: Vector2 = u.pos - me.pos
		var distance: float = way.length()
		if distance > 14.0:
			continue
		var score: float = distance + absf(look.angle_to(way)) * 5.0 + (8.0 if u.routed else 0.0)
		if score < best_score:
			best_score = score
			best = u
	return best


func _physics_process(delta: float) -> void:
	if net == null and _freeze > 0.0:
		return
	if net != null and net.hosting and not net.everyone_ready(delta):
		hud.say("En attente des autres joueurs…", 0.3)
		return
	var mine: Command = _my_command(delta) if me.alive() else null
	if puppet != null:
		var seq: int = puppet.step(mine, delta)
		if mine != null and seq > 0:
			net.send_input(seq, mine)
	else:
		var cmds: Dictionary = net.take() if net != null else {}
		if mine != null:
			cmds[me.index] = mine
		for i: int in cmds:
			var busy: bool = not battle.teams[0].revive.is_empty() and battle.teams[0].revive[1] == i
			if busy or (battle.teams[0].planting > 0.0 and battle.teams[0].bearer == i):
				cmds[i].move *= 0.15
				cmds[i].attack_held = false
		battle.step(cmds, delta)
		_replace_chief()
		if net != null:
			net.broadcast(battle)
	if me.mounted() and me.velocity.length() > 8.0 and not _galloped:
		# Première mise au galop : il s'annonce.
		_galloped = true
		host.sfx.play("neigh", 0.9, -12.0)
	if me.state == Fighter.State.RELEASE and _previous != Fighter.State.RELEASE:
		host.sfx.play("whoosh", 1.0)
	_previous = me.state
	# Poussière au départ d'une esquive.
	for u in battle.units:
		if u.state == Fighter.State.DODGE and u.state_time <= delta * 1.5:
			_impacts.dust(u.pos)
	_impacts.haze(battle.units)
	_heard = 0
	for e in battle.events:
		_on_event(e)
	if puppet == null and not ended and battle.winner() >= 0:
		_finish(battle.winner())


## Commande du joueur de cet ordinateur (nulle : l'ordinateur joue à sa place).
func _my_command(delta: float) -> Command:
	if battle.joust and me.index == battle.teams[me.team].champion and (battle.calling() or ended and _winner == me.team):
		return (me.brain as SoldierAi).salute(me, battle)
	if demo:
		return me.brain.think(me, battle, delta) if puppet != null else null
	if away or ended:
		var idle := Command.new()
		idle.face = me.yaw
		return idle
	if host.player.lock_on:
		if foe == null or not foe.present() or foe.pos.distance_to(me.pos) > 16.0:
			foe = _pick_foe()
	else:
		foe = null
	host.player.free_look = foe == null
	return host.player.command(me, foe, delta)


## Quand plus aucun joueur n'est debout, l'ordinateur mène la troupe.
func _replace_chief() -> void:
	if demo or battle.duel or battle.teams[0].commander != null:
		return
	for i in battle.teams[0].heroes:
		if battle.units[i].alive():
			return
	battle.teams[0].commander = CommanderAi.new()


## Combien d'hommes se battent hors de portée d'oreille : les coups proches ont déjà leurs propres sons.
func fray() -> float:
	if ended or battle.duel:
		return 0.0
	var n: int = 0
	for u in battle.units:
		if u.alive() and not u.shooting and u.state in [Fighter.State.WINDUP, Fighter.State.RELEASE, Fighter.State.BLOCK, Fighter.State.STAGGER] and u.pos.distance_squared_to(me.pos) > 36.0:
			n += 1
	return clampf(n / 24.0, 0.0, 1.0)


## Les hommes debout d'un camp brandissent leurs armes.
func _cheer(team: int, seconds: float) -> void:
	for u in battle.units:
		if u.team == team and u.active() and (u != me or ended):
			var view: FighterView = _heroes[u.index] if _heroes.has(u.index) else _army.views[u.index]
			view.cheer = seconds + randf() * 0.5


var _winner: int = -1
var _after: float = 0.0     ## secondes depuis la fin


## Image de fin : la caméra passe devant les vainqueurs et tourne lentement autour de leur chef.
## Présentation de la joute : l'adversaire, puis soi, de face ; et la vue repasse derrière le cavalier.
func _present() -> bool:
	if not battle.calling():
		if _shot >= 0:
			_shot = -1
			hud.card = []
			hud.say("Allez !", 1.4)
			_lists.cheer(2.0)
		return false
	var call_: float = float(battle.balance["horse"]["joust_call"])
	var half: float = (call_ - 0.9) * 0.5
	var shot: int = mini(int(battle.time / half), 2)
	if shot == 2:
		if _shot != 2:
			_shot = 2
			hud.card = []
			_lists.cheer(1.5)
		return false
	var mine: int = battle.units[battle.teams[1].champion].team if me.team == 0 else 0
	var side: int = mine if shot == 0 else 1 - mine
	var u: Unit = battle.units[battle.teams[side].champion]
	var t: float = battle.time - half * shot
	if _shot != shot:
		_shot = shot
		hud.card = [_riders[side], battle.teams[side].color]
		_lists.cheer(1.2)
	var ahead := Vector3(sin(u.yaw), 0, cos(u.yaw))
	var right := Vector3(-ahead.z, 0, ahead.x)
	var turn: float = 2.3 + t * (0.35 if shot == 0 else -0.35)
	var base := Vector3(u.pos.x, 0, u.pos.y)
	var camera: Camera3D = host.camera
	camera.position = base + ahead * (3.9 - t * 0.2) + right * turn + Vector3(0, 1.5, 0)
	camera.look_at(base + Vector3(0, 1.95, 0) + ahead * 0.3)
	camera.fov = 56.0
	camera.h_offset = 0.0
	camera.v_offset = 0.0
	return true


## La joute gagnée : le vainqueur au pas devant la tribune, vu de la lice.
func _honour(delta: float) -> void:
	_after += delta
	var u: Unit = battle.units[battle.teams[_winner].champion]
	var camera: Camera3D = host.camera
	var wanted := Vector3(minf(u.pos.x + 5.0, Lists.SIDE - 0.7), 2.3, u.pos.y * 0.8 + 3.6 - minf(_after * 0.12, 1.4))
	camera.position = camera.position.lerp(wanted, 1.0 - exp(-2.0 * delta))
	var aim: Transform3D = camera.global_transform.looking_at(Vector3(u.pos.x - 0.8, 2.0, u.pos.y * 0.9))
	camera.quaternion = camera.quaternion.slerp(aim.basis.get_rotation_quaternion(), 1.0 - exp(-4.0 * delta))
	camera.fov = lerpf(camera.fov, 62.0, 1.0 - exp(-2.0 * delta))
	camera.h_offset = 0.0
	camera.v_offset = 0.0
	if absf(u.pos.y) < 3.5 and u.velocity.length() < 2.5:
		var v: FighterView = _heroes[u.index]
		v.cheer = 1.0
		if not _hailed:
			_hailed = true
			_lists.cheer(8.0)
			host.sfx.play("cheer", 1.0, -3.0)


func _parade(delta: float) -> void:
	if battle.joust:
		_honour(delta)
		return
	_after += delta
	var chief: Unit = me
	if _winner != me.team or not me.alive():
		chief = battle.units[battle.teams[_winner].bearer]
		for u in battle.units:
			if u.team == _winner and u.active() and not chief.active():
				chief = u
	var low: float = battle.fort.height(chief.pos) if battle.fort != null else 0.0
	var head := Vector3(chief.pos.x, 1.55 + low, chief.pos.y)
	var a: float = chief.yaw + 0.25 + 0.55 * sin(_after * 0.22)
	var wanted: Vector3 = head + Vector3(sin(a), 0.0, cos(a)) * (5.2 + minf(_after * 0.06, 1.2)) + Vector3(0, 0.15, 0)
	for k in 12:
		var p: Vector3 = head.lerp(wanted, (k + 1) / 12.0)
		if battle.fort != null and battle.fort.blind(p) or battle.grove != null and battle.grove.near(Vector2(p.x, p.z), 0.25) > p.y:
			wanted = head.lerp(wanted, maxf(k, 3.0) / 12.0)
			break
	var camera: Camera3D = host.camera
	camera.position = camera.position.lerp(wanted, 1.0 - exp(-2.2 * delta))
	var aim: Transform3D = camera.global_transform.looking_at(head + Vector3(0, 0.45, 0))
	camera.quaternion = camera.quaternion.slerp(aim.basis.get_rotation_quaternion(), 1.0 - exp(-5.0 * delta))
	camera.h_offset = 0.0
	camera.v_offset = 0.0


func _finish(w: int) -> void:
	if ended:
		return
	ended = true
	if net != null and net.hosting:
		net.announce_end(w)
	_winner = w
	if w == 0 and puppet == null and not battle.duel:
		# La troupe se rassemble derrière son chef pour l'image de fin.
		battle.give_order(0, ["melee", "ranged", "riders"], Team.Order.FOLLOW, me.index if me.alive() else -1)
	_cheer(w, 60.0)
	_slow = 1.2
	var won: bool = w == me.team
	if battle.joust:
		host.sfx.play("triumph", 1.0 if won else 0.84, -2.0)
	else:
		host.sfx.play("horn", 1.1 if won else 0.7)
	if won:
		host.sfx.play("cheer", 1.0, -2.0)
	var lost: int = 0
	for u in battle.units:
		if u.team == 0 and not u.alive():
			lost += 1
	hud.result = {"won": won, "kills": me.kills, "lost": lost, "total": battle.teams[0].start_count, "time": battle.time}


## Son placé dans l'espace : plus faible au loin, et jamais plus de quatre par image.
func _sound(name_: String, at: Vector2, pitch: float = 1.0, volume: float = 0.0) -> void:
	var distance: float = at.distance_to(me.pos)
	if _heard >= 4 or distance > 45.0:
		return
	_heard += 1
	host.sfx.play(name_, pitch, volume - distance * 0.55, Vector3(at.x, 1.3, at.y) if distance > 1.5 else Vector3.INF)


func _on_event(e: Dictionary) -> void:
	var from: Unit = battle.units[e["attacker"]]
	var to: Unit = battle.units[e["target"]] if e["target"] >= 0 else from
	var mine: bool = from == me
	var on_me: bool = to == me and e["target"] >= 0
	var at2: Vector2 = to.pos.lerp(from.pos, 0.3) if from.pos.distance_to(to.pos) < 4.0 else to.pos
	var low: float = battle.fort.height(to.pos) if battle.fort != null else 0.0
	var at := Vector3(at2.x, 1.35 + low, at2.y)
	var close: bool = at2.distance_to(me.pos) < 25.0
	match e["kind"]:
		"hit", "glance", "block", "parry", "guard_break" when battle.joust and from.mounted() and from.velocity.length() > 5.5:
			# Un beau coup : la lance vole en éclats.
			_sound("wood", at2, 1.25, 4.0)
			_sound("wood", at2, 0.8, 2.0)
			_sound("thud" if e["kind"] == "hit" else "shield", at2)
			at.y = 1.95
			_impacts.shatter(at, from.velocity)
			(_heroes[from.index] as FighterView).snap_lance(true)
			(_heroes[to.index] as FighterView).flash()
			hud.feed("Lance brisée" if e["kind"] == "hit" else "Lance brisée sur l'écu", Color("ffe9b0"))
			if mine or on_me:
				_shake = 0.3
				_freeze = 0.05
			_lists.cheer(2.5)
		"hit", "kill", "glance", "arrow_hit":
			_sound("thud", at2)
			if e["kind"] == "glance":
				_sound("clang", at2, 1.2, -8.0)
			elif to.stats["look"]["model"] in ["centurion", "legionnaire", "lanceur"] and randf() < 0.35:
				_sound("orc", at2, randf_range(0.85, 1.1), -6.0)
			if close:
				host._burst(at, Color("c0271f") if e["kind"] != "glance" else Color("ffd27a"), 14 if mine or on_me else 7)
			var view: FighterView = _heroes[to.index] if _heroes.has(to.index) else _army.views[to.index]
			view.flash()
			# Un coup venu de loin est un projectile.
			if e["kind"] == "arrow_hit" or (e["kind"] == "kill" and int(e.get("arrow", 0)) > 0):
				_stick(view, from, to, false)
			if low < 0.1 and e["kind"] != "glance" and randf() < (1.0 if e["kind"] == "kill" else 0.4):
				_impacts.stain(to.pos, randf_range(1.2, 1.9) if e["kind"] == "kill" else randf_range(0.5, 0.9))
			if low < 0.1 and e["kind"] == "kill":
				_impacts.dust(to.pos)
			if mine or on_me:
				host._damage_number(at, int(e["damage"]), on_me)
				_freeze = 0.05
				_shake = 0.2 if on_me else 0.1
			if on_me:
				hud.hurt()
			if e["kind"] == "kill":
				var orc: bool = to.stats["look"]["model"] in ["centurion", "legionnaire", "lanceur"]
				_sound("orc" if orc else "cry", at2, randf_range(0.75, 0.9) if orc else randf_range(0.9, 1.15), -3.0)
				if from.id_named != "" and from != to:
					_cry(from, "kill", 0.34)
				if to.id_named != "":
					hud.say("%s est à terre ! [E] relever" % to.called(), 2.2)
					_cry(to, "down")
				if mine:
					hud.feed("%s abattu" % to.stats["name"], Color("ffe9b0"))
					_slow = maxf(_slow, 0.16)
				if on_me:
					_fallen()
		"block", "arrow_block":
			if e["kind"] == "arrow_block":
				_stick(_heroes[to.index] if _heroes.has(to.index) else _army.views[to.index], from, to, true)
			if to.stats["look"]["shield"] != "":
				_sound("shield" if e["kind"] == "block" else "wood", at2, randf_range(0.9, 1.1), -2.0)
			else:
				_sound("clang", at2, 1.0, -3.0 if e["kind"] == "block" else -8.0)
			if close:
				host._burst(at, Color("ffd27a"), 8)
			if mine or on_me:
				_shake = maxf(_shake, 0.07)
		"gate":
			var hit: Vector2 = Vector2(from.pos.x, battle.fort.at.y + Fort.DOOR - 0.2)
			_sound("wood", hit, randf_range(0.5, 0.7), 2.0)
			field.gate_hit()
			if close:
				host._burst(Vector3(hit.x, 1.4, hit.y), Color("8a6a44"), 7)
			if mine:
				host._damage_number(Vector3(hit.x, 1.6, hit.y), int(e["damage"]), false)
				_shake = maxf(_shake, 0.12)
		"ram":
			var front: Vector2 = battle.fort.at + Vector2(0, Fort.DOOR - 0.2)
			_sound("thud", front, 0.5, 5.0)
			_sound("wood", front, 0.42, 5.0)
			field.gate_hit(2.0)
			if front.distance_to(me.pos) < 25.0:
				host._burst(Vector3(front.x, 1.1, front.y), Color("8a6a44"), 26)
				_shake = maxf(_shake, 0.16)
				_impacts.dust(front)
		"ladder_up":
			var head: Vector2 = battle.fort.at + Vector2(Fort.LADDERS[e["attacker"]], 0.0)
			_sound("wood", head, 0.6, 3.0)
			if battle.fort.foe == 1:
				hud.say("Une échelle %s de la porte !" % ("à droite" if Fort.LADDERS[e["attacker"]] < 0.0 else "à gauche"), 1.8)
		"ladder_down":
			_sound("wood", battle.fort.at + Vector2(Fort.LADDERS[e["attacker"]], 0.0), 0.8, 3.0)
			hud.say("L'échelle est repoussée !" if battle.fort.foe == 1 else "Ils ont repoussé l'échelle !", 1.8)
		"fall":
			_sound("thud", at2, 0.7)
		"gate_down":
			field.gate_fall()
			hud.say("La porte cède ! À l'assaut !" if battle.fort.foe == 0 else "La porte cède ! Tenez la cour !", 2.5)
			_cheer(battle.fort.foe, 1.0)
			_shake = 0.3
			host.sfx.play("thud", 0.45, 2.0)
			host.sfx.play("horn", 1.1, -4.0)
			for k in 5:
				_impacts.dust(battle.fort.at + Vector2((k - 2) * 0.9, randf_range(0.5, 4.0)))
		"trample":
			_sound("thud", at2, 0.7)
			_impacts.dust(to.pos)
			if close:
				(_heroes[to.index] if _heroes.has(to.index) else _army.views[to.index]).flash()
			if mine or on_me:
				host._damage_number(at, int(e["damage"]), on_me)
				_shake = maxf(_shake, 0.12)
			if on_me:
				hud.hurt()
		"arrow_horse":
			_sound("thud", at2, 0.85, -3.0)
			if on_me:
				_shake = maxf(_shake, 0.08)
		"brace":
			_sound("wood", at2, 0.6)
			if to == me:
				hud.say("Arrêté par une lance !", 1.2)
				_shake = 0.25
		"unhorsed":
			_sound("thud", at2, 0.5, 3.0)
			_sound("neigh", at2, 1.05, -8.0)
			_impacts.dust(to.pos)
			(_heroes[to.index] as FighterView).thrown = true
			hud.say("Désarçonné !" if on_me else "Il vide les étriers !", 2.5)
			_shake = 0.35
			if _lists != null:
				_lists.cheer(6.0)
				host.sfx.play("cheer", 1.05, -4.0)
		"horse_down":
			_sound("neigh", at2, randf_range(0.8, 0.95), -5.0)
			_sound("thud", at2, 0.45, 2.0)
			_impacts.dust(to.pos)
			_impacts.stain(to.steed_pos, 1.4)
			if on_me:
				hud.say("Ton cheval est abattu !", 2.0)
				hud.hurt()
				_shake = 0.3
		"parry":
			_sound("parry", at2)
			if close:
				host._burst(at, Color("9fe8ff"), 18)
			if on_me:
				hud.say("Parade parfaite !")
				_freeze = 0.08
		"guard_break":
			_sound("clang", at2, 0.55)
			if on_me or mine:
				hud.say("Garde brisée !")
				_shake = 0.22
		"shot":
			if not from.ranged_stats.is_empty():
				_sound("bow", from.pos, 0.75 if from.stats["look"]["weapon"] == "spear" else 1.0, -4.0)
		"banner_planted":
			host.sfx.play("parry", 0.5)
			host._burst(Vector3(battle.teams[from.team].banner_pos.x, 1.0, battle.teams[from.team].banner_pos.y), BannerView.GLOW[battle.teams[from.team].boon], 40)
			hud.feed("Ton étendard est planté" if from.team == 0 else "L'ennemi plante son étendard", Color("9fe8ff") if from.team == 0 else Color("ff9a80"))
		"banner_cancel":
			if from == me:
				hud.say("Interrompu !")
		"banner_fallen":
			_cheer(1 - from.team, 1.4)
			host.sfx.play("thud", 0.5)
			hud.say("NOTRE ÉTENDARD EST TOMBÉ !" if from.team == 0 else "L'étendard ennemi est tombé !", 2.0)
			hud.feed("Le moral de nos troupes s'effondre" if from.team == 0 else "Leur moral s'effondre", Color("ff9a80") if from.team == 0 else Color("9fe8ff"))
		"rout":
			hud.feed("%s : en fuite" % from.stats["name"], Color("ff9a80") if from.team == 0 else Color("b9e6a0"))
		"rally":
			hud.feed("%s : de retour au combat" % from.stats["name"], Color("b9e6a0") if from.team == 0 else Color("ff9a80"))
		"revived":
			_cry(to, "up")
			host.sfx.play("horn", 1.4, -12.0)
			if to == me:
				hud.say("Debout !", 1.5)
				_slow = 0.0
			else:
				hud.feed("%s est debout de nouveau" % names.get(to.index, to.called()), Color("b9e6a0"))
		"leader_dead":
			if battle.duel:
				pass
			elif from.team == 1:
				hud.say("%s est à terre !" % ("Leur chef" if _rival == "" else _rival), 1.8)
			elif from != me:
				hud.say("%s est à terre !" % names.get(from.index, "Notre chef"), 1.8)
		"order":
			if puppet != null and from != me and from.team == 0:
				host.sfx.play("horn", 1.0, -10.0)
				hud.feed("%s donne un ordre" % names.get(from.index, "Un chef"), Color("ffe9b0"))


var _ring: Array = []     ## ceux qui regardent le défi : [fighter, vue]


## Un défi se règle devant les deux troupes, rangées en demi-cercle derrière leur chef.
func _witnesses(setups: Array) -> void:
	for side in 2:
		var s: Dictionary = {"horses": false, "army": setups[side]["army"], "count": 11, "ranged": 2}
		var crowd := Battle.new([s, {"horses": false, "army": "valbrume", "count": 0}], 40 + side)
		var k: int = 0
		for u in crowd.units:
			if u.team != 0 or u.group == "hero":
				continue
			var a: float = lerpf(-1.05, 1.05, (k + 0.5) / 11.0) + (PI if side == 0 else 0.0)
			u.pos = Vector2(sin(a), cos(a)) * (11.0 + 0.9 * (k % 3) * 0.5)
			u.yaw = a + PI
			u.velocity = Vector2.ZERO
			var v := FighterView.new()
			add_child(v)
			v.setup(u, battle.teams[side].color, false)
			v.rest(true)
			v.update_view(0.0)
			_ring.append([u, v])
			k += 1


func _stick(view: FighterView, from: Unit, to: Unit, on_shield: bool) -> void:
	var d: Vector2 = to.pos - from.pos
	if from.ranged_stats.is_empty():
		return      # une pierre ne reste pas plantée
	# Le tireur a pu reprendre son épée entre-temps : on regarde son arme de tir.
	var kind: String = (from.ranged_stats if from.ranged_stats.has("look") else from.stats)["look"]["weapon"]
	if not _arrows.has(kind):
		return
	view.stick((_arrows[kind] as MultiMesh).mesh, Vector3(d.x, 0, d.y).normalized(), on_shield)


## Le joueur est à terre : ses hommes continuent seuls.
func _fallen() -> void:
	if battle.duel:
		return
	var others: bool = false
	for i in battle.teams[0].heroes:
		others = others or battle.units[i].alive()
	hud.say("Tu es à terre. Tes amis continuent !" if others else "Tu es à terre. Tes hommes continuent !", 3.0)
	_slow = 1.0


func _process(delta: float) -> void:
	var real: float = delta / maxf(Engine.time_scale, 0.05)
	_freeze -= real
	_slow -= real
	# À plusieurs, le temps est le même pour tous : ni ralenti ni arrêt sur image.
	Engine.time_scale = 0.35 if _slow > 0.0 and net == null else 1.0
	var visual: float = 0.0 if _freeze > 0.0 and net == null else delta
	for v: FighterView in _heroes.values():
		v.update_view(visual)
	_army.update_army(visual, host.camera.position)
	for w: Array in _ring:
		var v: FighterView = w[1]
		# On crie pour les siens ; à la fin, seul le camp vainqueur lève les armes.
		if v.cheer <= 0.0 and randf() < visual * (0.12 if not ended else (1.5 if _ring.find(w) / 11 == battle.winner() else 0.0)):
			v.cheer = randf_range(0.8, 2.2)
		v.update_view(visual)
	for i in 2:
		_banners[i].update_banner(visual, battle.units[battle.teams[i].bearer])
	_trample.update(visual, battle.units)
	_carry(visual)
	_draw_arrows()
	_step_timer -= visual * me.velocity.length()
	if _step_timer <= 0.0 and not me.mounted() and me.velocity.length() > 1.0:
		host.sfx.play("step", 1.0, -10.0)
		_step_timer = 1.25
	_hooves()
	_move_camera(real)


var _brands: Array[Array] = []   ## [unité, flambeau, feu]


## La nuit, quelques assaillants portent un flambeau : on les voit venir.
func _torches() -> void:
	var line: Array = battle.units.filter(func(u: Unit) -> bool: return u.team == 1 and u.group == "melee" and not u.stats.has("shield_model"))
	for k in mini(6, line.size()):
		var u: Unit = line[k * line.size() / mini(6, line.size())]
		var brand: Array = Flames.brand()
		add_child(brand[0])
		_brands.append([u, brand[0], brand[1]])


func _carry(_delta: float) -> void:
	for b: Array in _brands:
		var u: Unit = b[0]
		var view: FighterView = _heroes[u.index] if _heroes.has(u.index) else _army.views[u.index]
		var node: Node3D = b[1]
		if u.alive():
			node.global_position = view.hand_at("L")
			b[2].light_energy = 3.2 * (0.9 + 0.1 * sin(battle.time * 11.0 + u.index) + 0.07 * sin(battle.time * 23.0 + u.index * 2.0))
		elif node.global_position.y > 0.2:
			# Il tombe, le flambeau aussi, et finit de brûler dans l'herbe.
			node.global_position = view.hand_at("L")
			node.global_position.y = maxf(node.global_position.y, field.level(u.pos.x, u.pos.y) + 0.12)
			b[2].light_energy = 1.6


var _galloped: bool = false
var _beats: Dictionary = {}      ## index d'unité -> battues déjà entendues


## Sabots : chaque pied posé s'entend, le sien d'abord, puis les deux chevaux les plus proches.
func _hooves() -> void:
	if _lists != null:
		for t in battle.teams:
			# Au bout de la lice, l'écuyer tend une lance neuve.
			if absf(battle.units[t.champion].pos.y) > Battle.RAIL + 1.5:
				(_heroes[t.champion] as FighterView).snap_lance(false)
		_lists.watch([battle.units[battle.teams[0].champion], battle.units[battle.teams[1].champion]], get_process_delta_time())
	var near: Array = []
	for u in battle.units:
		if u.steed == Fighter.Steed.NONE or u.steed == Fighter.Steed.DEAD:
			continue
		var view: FighterView = _heroes[u.index] if _heroes.has(u.index) else _army.views[u.index]
		if view.steed == null:
			continue
		var new: bool = view.steed.beats != _beats.get(u.index, 0)
		_beats[u.index] = view.steed.beats
		var d: float = u.pos.distance_to(me.pos) if u.mounted() else 99.0
		if new and d < 30.0:
			near.append([d, view.steed.speed])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for k in mini(near.size(), 2):
		host.sfx.play("hoof", randf_range(0.9, 1.08), -13.0 + minf(near[k][1], 9.0) * 0.6 - near[k][0] * 0.6)


func _draw_arrows() -> void:
	var used: Dictionary = {"crossbow": 0, "bow": 0, "spear": 0, "stone": 0}
	for a in battle.arrows:
		var n: int = used[a["kind"]]
		if n >= 200:
			continue
		var way: Vector3 = a["vel"]
		(_arrows[a["kind"]] as MultiMesh).set_instance_transform(n, Transform3D(Basis.looking_at(way, Vector3.UP, true), a["pos"]))
		used[a["kind"]] = n + 1
	for kind: String in used:
		(_arrows[kind] as MultiMesh).visible_instance_count = used[kind]


var _rush: float = 0.0
var _ride_t: float = 0.0
var _high: float = 0.0       ## 1 : vue de cavalier


func _move_camera(delta: float) -> void:
	var player: PlayerInput = host.player
	if battle.joust and not ended and _present():
		return
	if ended and _slow <= 0.0:
		_parade(delta)
		return
	var camera: Camera3D = host.camera
	var at: Vector2 = me.pos
	if not me.alive() and me.state_time > 2.5:
		# Spectateur : on suit un des nôtres.
		for u in battle.units:
			if u.team == 0 and u.active():
				# Les chefs sont les premiers de la liste : on suit d'abord un ami.
				at = u.pos
				break
	if demo:
		player.cam_yaw = lerp_angle(player.cam_yaw, me.yaw, minf(1.0, 3.0 * delta))
	var forward := Vector3(sin(player.cam_yaw), 0, cos(player.cam_yaw))
	var right := Vector3(-forward.z, 0, forward.x)
	var low: float = battle.fort.height(at) if battle.fort != null else 0.0
	# À cheval, l'œil monte et recule ; il recule encore un peu au galop.
	_high = move_toward(_high, 1.0 if me.mounted() and me.alive() else 0.0, delta * 2.0)
	var rise: float = smoothstep(0.0, 1.0, _high)
	var pivot := Vector3(at.x, 2.25 + low + 0.85 * rise, at.y) + right * (0.9 + 0.2 * rise)
	if battle.joust:
		pivot.y -= 0.35 * rise    # au ras de la barrière : on voit venir la lance
	var back: float = 4.6 + rise * (0.3 if battle.joust else 1.0) * (1.6 + clampf(me.velocity.length() / 9.5, 0.0, 1.0) * 0.9)
	var wanted: Vector3 = pivot - forward * back * cos(player.cam_pitch) + Vector3(0, -sin(player.cam_pitch) * back + 0.3, 0)
	wanted.y = maxf(wanted.y, 0.4 + low)
	if battle.fort != null:
		# La caméra ne passe pas au travers des murs.
		var chest := Vector3(at.x, 1.9 + low, at.y)
		if battle.fort.blind(pivot):
			pivot = chest
		for k in 12:
			if battle.fort.blind(chest.lerp(wanted, (k + 1) / 12.0)):
				wanted = chest.lerp(wanted, k / 12.0)
				break
	if battle.grove != null:
		# Ni au travers des troncs : elle se rapproche.
		var head := Vector3(at.x, 1.9, at.y)
		for k in 12:
			var p: Vector3 = head.lerp(wanted, (k + 1) / 12.0)
			if battle.grove.near(Vector2(p.x, p.z), 0.25) > p.y:
				wanted = head.lerp(wanted, maxf(k, 2.0) / 12.0)
				break
	camera.position = camera.position.lerp(wanted, 1.0 - exp(-18.0 * delta))
	camera.look_at(pivot + forward * 3.0 + Vector3(0, sin(player.cam_pitch) * 3.0, 0))
	# Au galop, le champ s'ouvre et la vue bat avec la foulée.
	var rush: float = smoothstep(5.0, 9.5, me.velocity.length()) if me.mounted() and me.alive() else 0.0
	_rush = lerpf(_rush, rush, 1.0 - exp(-3.0 * delta))
	camera.fov = 68.0 + 9.0 * _rush
	_ride_t += delta
	camera.position.y += sin(_ride_t * 12.9) * 0.028 * _rush
	_shake = maxf(0.0, _shake - delta * 0.9)
	camera.h_offset = randf_range(-1, 1) * _shake * 0.25
	camera.v_offset = randf_range(-1, 1) * _shake * 0.25


# --- Compagnons -----------------------------------------------------------------

var _cries: Dictionary = {}     ## compagnon -> ses répliques de bataille (data/campaign.json)
var _hush: float = 0.0          ## on ne parle pas deux fois de suite


## Un compagnon lance quelques mots, s'il en a pour ce moment-là.
func _cry(u: Unit, when: String, chance: float = 1.0) -> void:
	var words: Array = (_cries.get(u.id_named, {}) as Dictionary).get(when, [])
	if words.is_empty() or battle.time < _hush or randf() > chance:
		return
	_hush = battle.time + 6.0
	hud.feed("%s : « %s »" % [u.called(), words.pick_random()], UiStyle.GOLD)
