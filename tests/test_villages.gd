extends SceneTree
## Dans chaque village : personne n'est dans un mur, les promenades sont libres, et l'on peut rejoindre chacun à pied.

func _init() -> void:
	var bad: int = 0
	for village: String in VillagePlans.VILLAGES:
		var s := VillageScene.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(village)
		s.build(rng, village)
		var spots: Array = s.plan["people"].duplicate()
		if s.groom == Vector2.INF:
			print("%s : pas de palefrenier" % village)
			bad += 1
		else:
			spots.append(s.groom)
		for walk: Array in s.plan["life"]:
			spots.append(walk[0])
			if walk.size() > 2:
				for i in walk.size():
					for k in 20:
						var at: Vector2 = (walk[i] as Vector2).lerp(walk[(i + 1) % walk.size()], k / 20.0)
						if s.slide(at, 0.3).distance_to(at) > 0.05:
							print("%s : promenade coupée en %s" % [village, at])
							bad += 1
							break
		# Inondation d'une grille de 40 cm depuis l'entrée.
		var seen: Dictionary = {}
		var todo: Array[Vector2i] = [Vector2i(0, roundi(-9.0 / 0.4))]
		while not todo.is_empty():
			var c: Vector2i = todo.pop_back()
			var at: Vector2 = s.heart + Vector2(c) * 0.4
			if seen.has(c) or at.distance_to(s.heart) > (13.5 if s.heart == Vector2.ZERO else 17.0) or s.slide(at) != at:
				continue
			seen[c] = true
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				todo.append(c + d)
		for p: Vector2 in spots:
			if s.slide(p, 0.25) != p:
				print("%s : quelqu'un dans un mur en %s" % [village, p])
				bad += 1
		for p: Vector2 in s.plan["people"] + ([s.groom] if s.groom != Vector2.INF else []):
			var near: bool = false
			for c: Vector2i in seen:
				near = near or (s.heart + Vector2(c) * 0.4).distance_to(p) < 2.0
			if not near:
				print("%s : impossible de rejoindre %s" % [village, p])
				bad += 1
		print("%s : %d cases libres" % [village, seen.size()])
		s.free()
	print("villages : ", "ok" if bad == 0 else "%d défauts" % bad)
	quit(1 if bad else 0)
