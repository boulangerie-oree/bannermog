extends SceneTree
## Tests des règles : godot --headless -s tests/test_combat.gd

var failures: int = 0
var data: Dictionary


func _init() -> void:
	data = Duel.load_balance()
	# Sans argument : tout. « regles » ou un niveau d'IA : une seule partie (pour lancer en parallèle).
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var part: String = args[0] if args.size() > 0 else ""
	if part in ["", "regles"]:
		_test_hit()
		_test_block_and_parry()
		_test_dodge_and_range()
		_test_controls()
		_test_cunning()
	if part != "regles":
		_test_stats(part)
	print("ECHECS: %d" % failures)
	quit(1 if failures > 0 else 0)


func check(ok: bool, label: String) -> void:
	print(("ok   " if ok else "ECHEC ") + label)
	if not ok:
		failures += 1


## Lance une attaque du combattant 0 et renvoie les évènements produits.
func play(duel: Duel, attack_dir: int, block_dir: int = -1, block_from: float = 0.0, dodge_at: float = -1.0) -> Array[Dictionary]:
	var seen: Array[Dictionary] = []
	var t: float = 0.0
	while t < 1.4:
		var a := Command.new()
		a.dir = attack_dir
		a.attack_held = t < 0.05
		var b := Command.new()
		b.face = PI
		if block_dir >= 0 and t >= block_from:
			b.block_held = true
			b.dir = block_dir
		b.dodge = dodge_at >= 0.0 and absf(t - dodge_at) < 0.008
		duel.step([a, b], 1.0 / 60.0)
		seen.append_array(duel.events)
		t += 1.0 / 60.0
	return seen


func close_duel(distance: float = 1.6) -> Duel:
	var duel := Duel.new("knight", "orc", data)
	duel.fighters[0].pos = Vector2.ZERO
	duel.fighters[1].pos = Vector2(0, distance)
	return duel


func _test_hit() -> void:
	var duel := close_duel()
	var ev := play(duel, Fighter.Dir.RIGHT)
	check(ev.size() == 1 and ev[0]["kind"] == "hit", "un coup sans parade touche")
	check(duel.fighters[1].health == 120 - roundf(20 * 0.82), "dégâts = base x (1 - armure)")


func _test_block_and_parry() -> void:
	for d in 4:
		var duel := close_duel()
		var ev := play(duel, d, Duel.block_needed(d))
		check(ev.size() == 1 and ev[0]["kind"] == "block" and duel.fighters[1].health == 120, "parade correcte, direction %d" % d)
	var late := play(close_duel(), Fighter.Dir.UP, Fighter.Dir.UP, 0.42)
	check(late.size() == 1 and late[0]["kind"] == "parry", "garde levée au dernier moment = parade parfaite")
	var side := play(close_duel(), Fighter.Dir.UP, Fighter.Dir.LEFT)
	check(side.size() == 1 and side[0]["kind"] == "glance", "le bouclier amortit une parade voisine")
	var wrong := play(close_duel(), Fighter.Dir.UP, Fighter.Dir.THRUST)
	check(wrong.size() == 1 and wrong[0]["kind"] == "hit", "parade opposée = touché")


func _test_dodge_and_range() -> void:
	var far := play(close_duel(4.0), Fighter.Dir.RIGHT)
	check(far.size() == 1 and far[0]["kind"] == "miss", "hors de portée = raté")
	var dodged := play(close_duel(), Fighter.Dir.RIGHT, -1, 0.0, 0.45)
	check(dodged.size() == 1 and dodged[0]["kind"] in ["dodged", "miss"], "esquive au bon moment")


func _test_controls() -> void:
	# Frapper en gardant le clic droit enfoncé lance bien le coup (pas de feinte involontaire).
	var duel := close_duel()
	var ev: Array[Dictionary] = []
	for i in 80:
		var a := Command.new()
		a.block_held = true
		a.attack_held = i >= 20 and i < 23
		var b := Command.new()
		b.face = PI
		duel.step([a, b], 1.0 / 60.0)
		ev.append_array(duel.events)
	check(ev.size() == 1 and ev[0]["kind"] == "hit", "attaque depuis la garde")
	check(duel.fighters[1].pos.y > 1.6, "un coup net fait reculer")


## Duels IA contre IA : durée et équilibre.
func _test_cunning() -> void:
	# À niveau égal, le rusé doit gagner nettement plus souvent (chacun prend le chevalier une fois sur deux).
	var won: int = 0
	for n in 120:
		var duel := Duel.new("knight", "knight", data)
		var ais: Array[AiInput] = [AiInput.new(data["ai"]["normal"], n * 2 + 1), AiInput.new(data["ai"]["normal"], n * 2 + 2)]
		ais[n % 2].cunning = 0.8
		while duel.winner() < 0 and duel.time < 240.0:
			duel.step([ais[0].command(duel.fighters[0], duel.fighters[1], 1.0 / 60.0), ais[1].command(duel.fighters[1], duel.fighters[0], 1.0 / 60.0)] as Array[Command], 1.0 / 60.0)
		won += 1 if duel.winner() == n % 2 else 0
	print("ruse 0,8 contre 0 : %d duels sur 120" % won)
	check(won >= 66, "la ruse gagne des duels")


func _test_stats(only: String) -> void:
	for level_name: String in data["ai"]:
		if only != "" and only != level_name:
			continue
		var total_time: float = 0.0
		var total_hits: int = 0
		var wins: Array[int] = [0, 0]
		var unfinished: int = 0
		for n in 200:
			var duel := Duel.new("knight", "orc", data)
			var ais: Array[AiInput] = [AiInput.new(data["ai"][level_name], n * 2 + 1), AiInput.new(data["ai"][level_name], n * 2 + 2)]
			while duel.winner() < 0 and duel.time < 240.0:
				var cmds: Array[Command] = []
				for i in 2:
					cmds.append(ais[i].command(duel.fighters[i], duel.fighters[1 - i], 1.0 / 60.0))
				duel.step(cmds, 1.0 / 60.0)
				for e in duel.events:
					if e["kind"] in ["hit", "kill"]:
						total_hits += 1
			total_time += duel.time
			if duel.winner() >= 0:
				wins[duel.winner()] += 1
			else:
				unfinished += 1
		print("%s : durée moyenne %.0f s, coups nets %.1f, chevalier %d / orc %d, inachevés %d" % [level_name, total_time / 200, total_hits / 200.0, wins[0], wins[1], unfinished])
		check(unfinished == 0, "les duels IA se terminent (%s)" % level_name)
