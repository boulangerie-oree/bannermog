extends Node
## Vie d'un salon : --net-life=host|reste|part|ancien. Refus d'une autre version, départ en pleine bataille, revanche, fin.

var main: Node
var role: String
var starts: int = 0
var reasons: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--net-life="):
			role = a.trim_prefix("--net-life=")
	_go.call_deferred()


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func check(ok: bool, what: String) -> void:
	print("%s %s : %s" % ["ok   " if ok else "ECHEC", role, what])


func _go() -> void:
	var net: Net = main.net
	main.net_demo = true
	net.my_name = role
	net.started.connect(func(_a: Array, _b: int, _c: int, _d: Dictionary) -> void: starts += 1)
	net.lost.connect(func(r: String) -> void: reasons.append(r))
	if role == "host":
		net.host()
		await wait(5.0)
		check(net.names.size() == 3 and "reste" in net.names.values() and "part" in net.names.values(), "deux invités admis, l'ancienne version refusée")
		main.start_battle(false, 4)
		await wait(6.0)
		var g: BattleGame = main.battle_game
		check(g.battle.time > 1.0, "la bataille a commencé (%.1f s)" % g.battle.time)
		check(net.names.size() == 2 and net.take().size() == 1, "le départ d'un invité est pris en compte")
		net.back_to_lobby()
		main.show_menu()
		await wait(1.5)
		main.start_battle(false, 6)
		await wait(4.0)
		check(main.battle_game.battle.teams[0].heroes.size() == 2 and main.battle_game.battle.time > 1.0, "revanche à deux")
		net.close()
		main.show_menu()
		await wait(1.0)
	else:
		await wait(1.0)
		if role == "ancien":
			net.version = "0.1"
			await wait(1.0)
		net.join("127.0.0.1")
		if role == "ancien":
			await wait(3.0)
			check(starts == 0 and not reasons.is_empty() and "version" in reasons[0], "refusé avec une explication")
		elif role == "part":
			await wait(6.5)
			check(starts == 1 and main.battle_game.puppet.received > 5, "en bataille avant de partir")
			net.close()
			main.show_menu()
			check(main.battle_game == null, "retour au menu")
			await wait(0.5)
		else:
			await wait(11.0)
			check(starts == 1 and main.battle_game == null and net.active, "ramené au salon par l'hôte")
			await wait(3.5)
			check(starts == 2 and main.battle_game != null and main.battle_game.puppet.received > 5, "revanche reçue")
			await wait(3.5)
			check(main.battle_game == null and not net.active and reasons.size() == 1, "fin de partie annoncée : %s" % str(reasons))
	get_tree().quit()
