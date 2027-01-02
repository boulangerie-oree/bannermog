extends SceneTree
## Bataille en forêt : combien de temps, combien d'hommes coincés. Lancer : godot --headless -s tests/sim_grove.gd
func _init():
	for s in 4:
		var b := Battle.new([{"army": "valbrume", "count": 40, "site": {"place": OS.get_environment("SITE") if OS.get_environment("SITE") != "" else "foret"}}, {"army": "fer_serment", "count": 40}], s + 1)
		var wood: int = 0
		var t0: int = Time.get_ticks_msec()
		while b.winner() < 0 and b.time < 200:
			b.step({}, 1 / 60.0)
		for a in b.arrows:
			wood += int(a["stuck"] >= 0 and a["pos"].y > 0.3)
		print("graine %d : %d arbres, gagnant %d en %.0f s, %d traits fichés dans les troncs, %.2f ms par pas" % [s, b.grove.trees.size(), b.winner(), b.time, wood, (Time.get_ticks_msec() - t0) / (b.time * 60)])
	quit()
