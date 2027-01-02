extends SceneTree
## Équilibre de l'assaut, joué par l'ordinateur. Lancer : godot --headless -s tests/sim_siege.gd [-- <abri> <poussée> <porte>]
func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var wins: int = 0
	var left: int = 0
	for s in 5:
		for n: Array in [[20, 15], [26, 20]]:
			var b := Battle.new([{"army": "valbrume", "count": n[0], "site": {"place": "fort"}}, {"army": "bandits", "count": n[1]}], s + 1)
			if a.size() > 2:
				b.rules["fort"]["cover"] = float(a[0])
				b.fort.plan["push"] = float(a[1])
				b.fort.gate = float(a[2])
				b.fort.gate_max = b.fort.gate
			var down: String = ""
			while b.winner() < 0 and b.time < 240:
				b.step({}, 1 / 60.0)
				if down == "" and not b.fort.shut():
					down = "porte %.0f s (%d/%d)" % [b.time, b.active_count(0), b.active_count(1)]
			wins += int(b.winner() == 0)
			left += b.active_count(0)
			if a.size() < 3:
				print("%s gagnant %d en %.0f s, %s, reste %d/%d" % [n, b.winner(), b.time, down, b.active_count(0), b.active_count(1)])
	print("%s : %d victoires sur 10, reste %.1f" % [a, wins, left / 10.0])
	quit()
