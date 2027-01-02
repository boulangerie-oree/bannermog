extends SceneTree
## Équilibre de l'assaut, joué par l'ordinateur. Lancer : godot --headless -s tests/sim_siege.gd [-- tenu] : nos hommes défendent.
func _init() -> void:
	var held: bool = "tenu" in OS.get_cmdline_user_args()
	var wins: int = 0
	for s in 4:
		for n: Array in ([[24, 36], [40, 56]] if held else [[20, 15], [26, 20]]):
			var b := Battle.new([{"army": "valbrume", "count": n[0], "site": {"place": "fort", "held": held}, "tiers": range(n[0]).map(func(k: int) -> int: return k % 3)}, {"army": "fer_serment" if held else "bandits", "count": n[1]}], s + 1)
			var notes: Dictionary = {}
			while b.winner() < 0 and b.time < 300:
				b.step({}, 1 / 60.0)
				for e in b.events:
					if e["kind"] in ["ladder_up", "ladder_down", "gate_down"]:
						notes[e["kind"]] = notes.get(e["kind"], []) + ["%d (%d/%d)" % [b.time, b.active_count(0), b.active_count(1)]]
				b.events.clear()
				if not notes.has("rempart") and b.units.any(func(u: Unit) -> bool: return u.team == b.fort.foe and u.within and u.lofty and u.active()):
					notes["rempart"] = int(b.time)
			wins += int(b.winner() == 0)
			print("%s gagnant %d en %.0f s, reste %d/%d, %s" % [n, b.winner(), b.time, b.active_count(0), b.active_count(1), notes])
	print("%d victoires sur 8" % wins)
	quit()
