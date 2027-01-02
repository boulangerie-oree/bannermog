extends Node
## Un joueur de test : --net-test=host|join,<secondes>,<joueurs>. L'ordinateur joue à sa place ; écrit un bilan.

var main: Node
var role: String
var seconds: float = 20.0
var players: int = 2
var _t: float = 0.0
var _played: float = 0.0
var _launched: bool = false
var _asked: bool = false
var _mark: float = 2.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--net-test="):
			var p: PackedStringArray = a.trim_prefix("--net-test=").split(",")
			role = p[0]
			seconds = float(p[1])
			players = int(p[2])
	_go.call_deferred()


func _go() -> void:
	main.net_demo = true
	main.net.my_name = role
	main.net.lost.connect(func(r: String) -> void: print("BILAN ", role, " perdu : ", r))
	if role == "host":
		main.net.host()
	else:
		await get_tree().create_timer(1.0).timeout
		main.net.join("127.0.0.1")


func _physics_process(dt: float) -> void:
	_t += dt
	if role == "host" and not _launched and main.net.names.size() == players:
		_launched = true
		main.enemy = "rival"
		if OS.has_environment("DUEL"):
			main.start_friend_duel(5, OS.get_environment("DUEL") == "joute")
		else:
			main.start_battle(false, 5)
	var g: BattleGame = main.battle_game
	if g == null:
		if _t > 60.0:
			print("BILAN ", role, " jamais commencé")
			get_tree().quit(1)
		return
	_played += dt
	if g.battle.time >= _mark:
		# Photo des positions à heure fixe : tests/net.sh compare celles de l'hôte et des invités.
		for u in g.battle.units:
			print("POS %d %d %.2f %.2f %d %d" % [int(_mark), u.index, u.pos.x, u.pos.y, u.state, roundi(u.health)])
		_mark += 2.0
	if g.puppet == null and not _asked and g.battle.time > 0.5:
		_asked = true
		g._ask("banner")
	if g.puppet == null and g.battle.time > 3.0 and g.battle.teams[0].orders["melee"] != Team.Order.CHARGE:
		g._ask("order", 1, 2)
	if g.puppet != null and not _asked and g.battle.time > 5.0:
		_asked = true
		g._ask("order", 2, 1)
	if _played < seconds and not g.ended:
		return
	var b: Battle = g.battle
	var line: String = "t=%.2f debout=%d/%d vie=%.0f etat=%d pos=(%.2f, %.2f) etendard=%d ordre_tireurs=%d" % [b.time, b.active_count(0), b.active_count(1), g.me.health, g.me.state, g.me.pos.x, g.me.pos.y, b.teams[0].banner, b.teams[0].orders["ranged"]]
	if g.puppet != null:
		line += " | recus=%d ecart_max=%.2f" % [g.puppet.received, g.puppet.corrections]
	if b.duel:
		line += " gagne=%s fini=%s" % [g.hud.result.get("won", "?"), g.ended]
	print("BILAN ", role, " ", line)
	# Ce que chacun voit des autres chefs, pour comparer.
	for i in b.teams[0].heroes:
		print("BILAN ", role, " chef ", i, " ", b.units[i].pos.snapped(Vector2(0.01, 0.01)), " vie ", roundi(b.units[i].health))
	set_physics_process(false)
	await get_tree().create_timer(1.5 if role == "host" else 0.5).timeout
	get_tree().quit()
