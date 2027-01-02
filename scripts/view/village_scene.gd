class_name VillageScene
extends Node3D
## Un village : maisons, objets, sol boueux, arbres, bêtes et lumière. Plans : VillagePlans. Image cible : docs/cible/village.png.

const FLAT: float = 24.0
var ground: Battlefield
var blocks: Array = []         ## cercles [centre, rayon] et boîtes [centre, demi-taille, angle]
var _fire: OmniLight3D
var _t: float = 0.0
var _anvil: AudioStreamPlayer3D
var _since: float = 9.0
var smith_works: bool = true   ## faux pendant qu'on lui parle
var _strike: float = 4.0       ## secondes avant la prochaine série du forgeron


var plan: Dictionary
var heart := Vector2.ZERO      ## centre du lieu, dans le repère du décor
var _dark: bool = false        ## village de nuit : fenêtres et lanternes éclairent la place
var beasts: Array[Critter] = []


func build(rng: RandomNumberGenerator, village: String = "Orée", light: Dictionary = {}) -> void:
	plan = VillagePlans.of(village)
	heart = plan.get("heart", Vector2.ZERO)
	if plan["plan"] == "cour":
		_courtyard()
	else:
		_land(rng, light)
	for h: Array in plan["houses"]:
		_place(h[0], h[1], h[2])
		blocks.append([h[1], VillagePlans.HALF[h[0]], deg_to_rad(h[2])])
	for p: Array in plan["props"]:
		var prop: MeshInstance3D = _place(p[0], p[1], p[2])
		if (p[0] as String).begins_with("ruine"):
			for k in 4:
				Nature.climb(prop, "lierre_a" if k % 3 == 0 else "lierre_b", rng.randf_range(-1.6, 1.6), k % 2 == 1)
		if p[3] > 0.0:
			blocks.append([p[1], p[3]])
	for s: Array in plan.get("stones", []):
		var big: bool = s[1] > 0.45
		if s[1] >= 2.0:
			_place("menhir", s[0], 20.0).scale = Vector3.ONE * 1.5
		elif s[1] >= 0.9:
			_place("bloc", s[0], rng.randf() * 360.0).scale = Vector3.ONE * float(s[1]) * 0.9
		else:
			_place("rocher_b" if big and rng.randf() < 0.5 else "rocher", s[0], rng.randf() * 360.0).scale = Vector3.ONE * float(s[1])
		if s[1] > 0.2:
			blocks.append([s[0], float(s[1]) * 0.95])
	# La forge : les murs arrêtent, l'avant reste ouvert.
	_place(plan.get("forge_model", "forge"), plan["forge"][0], plan["forge"][1])
	blocks.append([plan["forge"][0], Vector2(2.0, 1.55), deg_to_rad(plan["forge"][1])])
	if plan.has("bridge"):
		_place("pont", plan["bridge"][0], plan["bridge"][1])
		blocks.append([plan["bridge"][0], Vector2(7.0, 1.9), deg_to_rad(plan["bridge"][1])])
	blocks.append_array(plan.get("posts", []))
	for f: Array in plan.get("walls", []):
		var run: Vector2 = f[1] - f[0]
		var n: int = maxi(1, roundi(run.length() / 2.6))
		for i in n:
			# Les plaques de fer sont tournées vers l'extérieur.
			_place("rempart_os", f[0] + run * (i + 0.5) / n, rad_to_deg(-run.angle()) + 180.0).scale = Vector3(run.length() / n / 2.6, rng.randf_range(0.94, 1.06), 1.0)
		blocks.append([(f[0] + f[1]) * 0.5, Vector2(run.length() * 0.5, 0.25), -run.angle()])
	for f: Array in plan["fences"]:
		var run: Vector2 = f[1] - f[0]
		var n: int = maxi(1, roundi(run.length() / 2.6))
		for i in n:
			var node: MeshInstance3D = _place(plan.get("fence_model", "cloture"), f[0] + run * (i + 0.5) / n, rad_to_deg(-run.angle()))
			node.scale.x = run.length() / n / 2.6
		blocks.append([(f[0] + f[1]) * 0.5, Vector2(run.length() * 0.5, 0.15), -run.angle()])
	for t: Array in plan["trees"]:
		_place(t[0], t[1], rng.randf() * 360.0).scale = Vector3.ONE * float(t[2])
	for b: Array in plan["bushes"]:
		_place(b[0], b[1], rng.randf() * 360.0).scale = Vector3.ONE * float(b[2])
	if plan["trees"].is_empty() and plan["plan"] != "cour":
		_plant(rng)
	_dark = plan["hour"] == "nuit"
	(Nature.matter("vitre") as StandardMaterial3D).emission_energy_multiplier = 2.4 if _dark else 0.55
	_beasts(rng)
	_smokes()
	_lights()
	if plan["plan"] == "cour":
		pass    # le champ de bataille a déjà sa pluie et sa brume
	elif plan["hour"] != "pluie":
		_mist()
	else:
		add_child(Rain.new())


## Sol, ciel et lumière du village.
func _land(rng: RandomNumberGenerator, light: Dictionary) -> void:
	ground = Battlefield.new()
	ground.lay = load("res://assets/textures/village_sol%s.png" % {"place": "", "gue": "_gue", "hauts": "_hauts", "camp": "_camp", "bivouac": "_camp", "clairiere": "_elfe", "orgues": "_nain", "spirale": "_gnome", "veillee": "_mort", "potiers": "_taureau", "peage": "_troll"}[plan["plan"]])
	ground.lay_mirror = plan["mirror"]
	ground.hour = plan["hour"]
	ground.folk = plan.get("folk", "")
	ground.heath = plan.get("heath", 0.0) * 5.0
	add_child(ground)
	var mood: Dictionary = (Arena.GOLDEN if plan["hour"] == "or" else Arena.HOURS[plan["hour"]]).duplicate()
	if not light.is_empty():
		mood = light
	elif plan["hour"] == "nuit" and plan["plan"] != "bivouac":
		mood["ambient"] = float(mood["ambient"]) * 1.9
	elif plan["hour"] == "jour":
		# Les murs clairs renvoient plus que l'herbe du champ de bataille.
		mood["energy"] = float(mood["energy"]) * 0.62
		mood["ambient"] = float(mood["ambient"]) * 1.15
	Arena.add_sky(ground, rng, 62.0, 0.0035, mood)
	ground.build_meadow(FLAT, rng)
	Nature.grass_material().set_shader_parameter("dry_add", plan.get("heath", 0.0))


## La cour du fort : le décor du siège, à nos couleurs, porte fermée.
func _courtyard() -> void:
	Battlefield.woods = null
	Battlefield.walls = null
	Battlefield.taken = true
	tree_exiting.connect(func() -> void:
		Battlefield.taken = false
		Battlefield.keeper = [])
	ground = Battlefield.new()
	Battlefield.keeper = [Color("2450a2"), "couronne"]
	add_child(ground)
	ground.build(60.0, {"place": "fort", "hour": plan["hour"]})
	for b: Array in plan["masonry"]:
		blocks.append(b if b[1] is float else [b[0], b[1], 0.0])


## Arbres et buissons là où il n'y a ni maison, ni chemin, ni eau.
func _plant(rng: RandomNumberGenerator) -> void:
	for i in 64:
		var bush: bool = i >= 16
		for k in 30:
			var at: Vector2 = Vector2.from_angle(rng.randf() * TAU) * (rng.randf_range(9.0, 23.0) if bush else rng.randf_range(16.5, 27.0))
			if ground.mud_at(at.x, at.y) > 0.12 or slide(at, 0.5 if bush else 2.6) != at:
				continue
			# Les buissons poussent contre quelque chose : mur, clôture ou rocher.
			if bush and slide(at, 1.5) == at:
				continue
			var kind: String = ["buisson_a", "buisson_b"][i % 2] if bush else plan["trees_of"][i % plan["trees_of"].size()]
			_place(kind, at, rng.randf() * 360.0).scale = Vector3.ONE * rng.randf_range(0.8, 1.3)
			if not bush:
				blocks.append([at, 0.5])
			break


var _horses: Array[HorseView] = []
var for_sale: HorseView          ## celui que montre le palefrenier
var groom := Vector2.INF         ## place du palefrenier, à la tête du cheval


## Le cheval du joueur l'attend à l'entrée, sellé.
func tether(coat: int, tint := Color("2450a2")) -> void:
	for at: Vector2 in [Vector2(2.4, -7.2), Vector2(-2.4, -7.2), Vector2(2.6, -9.4), Vector2(-2.6, -9.4), Vector2(3.4, -5.8)]:
		var yaw: float = -0.5 * signf(at.x)
		at += heart
		var way := Vector2(sin(yaw), cos(yaw))
		var free: bool = true
		for step: float in [-1.1, 0.0, 1.1]:
			free = free and slide(at + way * step, 0.6).distance_to(at + way * step) < 0.05
		if not free:
			continue
		var h := HorseView.new()
		add_child(h)
		h.setup(tint, coat, true, 0.37)
		h.position = Vector3(at.x, ground.level(at.x, at.y), at.y)
		h.rotation.y = yaw
		_horses.append(h)
		for step: float in [-0.7, 0.0, 0.7]:
			blocks.append([at + way * step, 0.55])
		return


## Place libre à côté de l'encolure, à l'écart des gens et des promenades.
func _beside(at: Vector2, way: Vector2) -> Vector2:
	for side: float in [1.0, -1.0]:
		for along: float in [0.9, 0.5, 1.4]:
			var p: Vector2 = at + way * along + way.orthogonal() * side * 1.15
			var free: bool = slide(p, 0.45).distance_to(p) < 0.02
			for who: Vector2 in plan["people"]:
				free = free and who.distance_to(p) > 2.6
			for walk: Array in plan["life"]:
				for i in walk.size():
					if walk[i] is Vector2 and walk[(i + 1) % walk.size()] is Vector2:
						free = free and Geometry2D.get_closest_point_to_segment(p, walk[i], walk[(i + 1) % walk.size()]).distance_to(p) > 0.9
			if free:
				return p
	return Vector2.INF


## Chevaux au bord de la place, en vue de l'arrivée : l'un broute, l'autre attend son cavalier.
func _stable(rng: RandomNumberGenerator) -> void:
	for k in 2:
		for tries in 400:
			var at: Vector2 = heart + [Vector2(-3.0, 2.0), Vector2(3.4, 4.0)][k] + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * (0.5 + tries * 0.022)
			var yaw: float = rng.randf() * TAU
			var way := Vector2(sin(yaw), cos(yaw))
			# Il faut de la place du nez à la croupe.
			var free: bool = true
			for step: float in [-1.1, 0.0, 1.1, 1.9]:
				free = free and slide(at + way * step, 0.75).distance_to(at + way * step) < 0.05
			for who: Vector2 in plan["people"]:
				free = free and who.distance_to(at) > 2.4
			# Ni au milieu d'une promenade de villageois.
			for walk: Array in plan["life"]:
				for i in walk.size():
					for step: float in [-0.7, 0.0, 0.7, 1.5]:
						var on: Vector2 = at + way * step
						if walk[i] is Vector2 and walk[(i + 1) % walk.size()] is Vector2:
							free = free and Geometry2D.get_closest_point_to_segment(on, walk[i], walk[(i + 1) % walk.size()]).distance_to(on) > 1.0
			if free and k == 0:
				groom = _beside(at, way)
				free = groom != Vector2.INF
			if not free:
				continue
			var h := HorseView.new()
			add_child(h)
			h.setup(Color("2450a2"), HorseView.STAG if k == 1 and plan.get("folk", "") == "elfe" else HorseView.PONY if k == 1 and plan.get("folk", "") == "nain" else HorseView.RAM if k == 1 and plan.get("folk", "") == "gnome" else HorseView.BONES if k == 1 and plan.get("folk", "") == "mort" else HorseView.HORNED if k == 1 and plan.get("folk", "") == "taureau" else HorseView.RIVER if k == 1 and plan.get("folk", "") == "troll" else rng.randi() % 5, k == 0, rng.randf())
			h.graze = float(k)
			if k == 0:
				for_sale = h
			h.position = Vector3(at.x, ground.level(at.x, at.y), at.y)
			h.rotation.y = yaw
			_horses.append(h)
			print_verbose("cheval en ", at)
			for step: float in [-0.7, 0.0, 0.7]:
				blocks.append([at + way * step, 0.55])
			break


func _beasts(rng: RandomNumberGenerator) -> void:
	_stable(rng)
	var dog: Critter = Critter.make("chien", slide(plan["people"][0] + Vector2(1.6, -1.8), 0.4), rng.randi(), self)
	beasts.append(dog)
	add_child(dog)
	var flock: int = 0
	for spot: Array in plan["hens"].map(func(at: Vector2) -> Array: return [at, ["poule", "poule_b", "poule", "coq"]]) + plan["sheep"].map(func(at: Vector2) -> Array: return [at, ["mouton", "mouton_b", "mouton_b"]]):
		for model: String in spot[1]:
			flock += 1
			if flock == 8 or (_dark and model.begins_with("poule") or model == "coq" and _dark):
				continue    # un seul coq par village
			var at: Vector2 = slide(spot[0] + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.3, 1.3), 0.45)
			var c: Critter = Critter.make(model, at, rng.randi(), self)
			beasts.append(c)
			add_child(c)


func _place(model: String, at: Vector2, angle: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = Nature.model(model)
	# Posé au plus bas de son emprise : rien ne flotte au-dessus d'une ornière.
	var half: Vector3 = node.mesh.get_aabb().size * 0.5
	var low: float = ground.level(at.x, at.y)
	for k in 8:
		var p: Vector2 = at + Vector2(signf(cos(k * PI / 4.0 + 0.01)) * half.x, signf(sin(k * PI / 4.0 + 0.01)) * half.z).rotated(-deg_to_rad(angle)) * (0.85 if k % 2 == 0 else 0.45)
		low = minf(low, ground.level(p.x, p.y))
	node.position = Vector3(at.x, minf(low, 0.0) if model != "pont" else 0.0, at.y)
	node.rotation.y = deg_to_rad(angle)
	add_child(node)
	Flames.light(model, node)
	Shard.hang(model, node)
	Vane.hang(model, node)
	return node


var _bonfires: Array[OmniLight3D] = []


## Cheminées : place du conduit dans chaque modèle (tools/build_village.py).
func _smokes() -> void:
	var stacks: Dictionary = {"maison_a": Vector3(-2.5, 9.8, -1.7), "maison_b": Vector3(1.6, 6.0, .2), "maison_d": Vector3(-2.4, 13.0, -1.8), "maison_e": Vector3(2.3, 12.2, -2.2), "maison_cloche": Vector3(0, 4.9, -3.5), "maison_jarre": Vector3(0, 7.5, 0), "maison_pile": Vector3(0, 8.9, 0), "maison_couchee": Vector3(0, 5.7, -1.5), "maison_volute": Vector3(.6, 8.2, -1.9), "maison_volute_b": Vector3(.6, 8.7, -2.1), "maison_volute_c": Vector3(.6, 7.6, -1.8)}
	for h: Array in plan["houses"]:
		if stacks.has(h[0]):
			ground._smoke(self, Vector3(h[1].x, 0, h[1].y) + Basis(Vector3.UP, deg_to_rad(h[2])) * (stacks[h[0]] as Vector3))


## Fenêtres éclairées d'un modèle : milieu et direction de chacune, retrouvés dans sa matière « vitre ».
static func panes(mesh: Mesh) -> Array:
	var out: Array = []
	for i in mesh.get_surface_count():
		if mesh.surface_get_material(i) != Nature.matter("vitre"):
			continue
		var data: Array = mesh.surface_get_arrays(i)
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		for k in points.size():
			var found: bool = false
			for w: Dictionary in out:
				if (w["sum"] / w["n"] as Vector3).distance_to(points[k]) < 1.0 and (w["way"] as Vector3).dot(normals[k]) > 0.7:
					w["sum"] += points[k]
					w["n"] += 1
					found = true
					break
			if not found:
				out.append({"sum": points[k], "n": 1, "way": normals[k]})
	return out.map(func(w: Dictionary) -> Array: return [w["sum"] / w["n"], w["way"]])


## La nuit : chaque fenêtre éclairée jette sa lueur dehors, et une lanterne brûle près de chacun de ceux qu'on vient voir.
func _night() -> void:
	var spots: Array = []
	for h: Array in plan["houses"]:
		var turn := Basis(Vector3.UP, deg_to_rad(h[2]))
		for w: Array in panes(Nature.model(h[0])):
			var at: Vector3 = Vector3(h[1].x, 0.0, h[1].y) + turn * ((w[0] as Vector3) + (w[1] as Vector3) * 0.75)
			spots.append([Vector2(at.x, at.z).length(), at])
	# Les plus proches de la place seulement : au loin, la vitre suffit.
	spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for s: Array in spots.slice(0, 9):
		_glow(s[1], Color("ffa75c"), 1.0, 4.6)
	for i in 4:
		# La dernière éclaire l'arrivée.
		var who: Vector2 = plan["people"][i] if i < 3 else heart + Vector2(0.0, -7.4)
		for k in 12:
			var at: Vector2 = who + Vector2.from_angle(((who - heart).angle() if i < 3 else 0.6) + k * 0.55 * (1.0 if k % 2 else -1.0)) * (1.5 if i < 3 else 3.6)
			if slide(at, 0.3).distance_to(at) > 0.05 or not _clear(at, 0.8):
				continue
			var yaw: float = rad_to_deg(atan2(who.x - at.x, who.y - at.y))
			_place({"elfe": "lampe_fleur", "nain": "lampe_creuset", "gnome": "lampe_bocal", "mort": "lampe_veille", "taureau": "lampe_percee", "troll": "lampe_champi"}.get(plan.get("folk", ""), "lanterne_mat"), at, yaw)
			blocks.append([at, 0.12])
			var lamp: Vector3 = Vector3(at.x, 2.0, at.y) + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0.02, 0.0, 0.46)
			_lamps.append(_glow(lamp, {"elfe": Color("bfe8d0"), "gnome": Color("f4ec9c"), "mort": Color("8f8cff")}.get(plan.get("folk", ""), Color("ffa858")), 2.6, 8.5))
			break


var _lamps: Array[OmniLight3D] = []


## Personne ne se promène par là.
func _clear(at: Vector2, room: float) -> bool:
	for walk: Array in plan["life"]:
		for i in walk.size():
			if walk[i] is Vector2 and walk[(i + 1) % walk.size()] is Vector2 and Geometry2D.get_closest_point_to_segment(at, walk[i], walk[(i + 1) % walk.size()]).distance_to(at) < room:
				return false
	return true


## Flammes froides de Mille-Veilles : place, force et portée de leur lueur.
const WARM: Dictionary = {"lampe_percee": [Vector3(0.72, 2.1, 0), 1.6, 6.0]}    ## braises de Hautes-Jarres
const COLD: Dictionary = {"lampe_veille": [Vector3(0, 1.95, 0.72), 2.4, 7.0], "bassin_veille": [Vector3(0, 2.5, 0), 2.6, 7.5], "tas_bougies": [Vector3(0, 1.3, 0), 1.3, 4.5], "arbre_bougies": [Vector3(0.3, 3.6, 0), 2.0, 7.0], "borne_veille": [Vector3(0, 2.5, 0.3), 1.1, 4.0]}


func _lights() -> void:
	if _dark:
		_night()
	for p: Array in plan["props"]:
		if p[0] == "lampe_creuset":
			var pot: Vector3 = Basis(Vector3.UP, deg_to_rad(p[2])) * Vector3(0, 2.55, 0.62)
			_glow(Vector3(p[1].x, 0.0, p[1].y) + pot, Color("ff9440"), 2.4 if _dark else 1.3, 6.5)
		if p[0] == "lampe_bocal":
			var jar: Vector3 = Basis(Vector3.UP, deg_to_rad(p[2])) * Vector3(0, 2.0, 0.66)
			_glow(Vector3(p[1].x, 0.0, p[1].y) + jar, Color("f4ec9c"), 2.0 if _dark else 0.9, 6.0)
		if p[0] in WARM:
			var w: Array = WARM[p[0]]
			_glow(Vector3(p[1].x, 0.0, p[1].y) + Basis(Vector3.UP, deg_to_rad(p[2])) * (w[0] as Vector3), Color("ffa04a"), float(w[1]) * (1.6 if _dark else 0.7), w[2])
		if p[0] in COLD:
			var c: Array = COLD[p[0]]
			_glow(Vector3(p[1].x, 0.0, p[1].y) + Basis(Vector3.UP, deg_to_rad(p[2])) * (c[0] as Vector3), Color("a6a6ff"), float(c[1]) * (1.6 if _dark else 1.0), c[2])
		if p[0] == "lampe_fleur":
			var bell: Vector3 = Basis(Vector3.UP, deg_to_rad(p[2])) * Vector3(0, 2.0, 0.62)
			_glow(Vector3(p[1].x, 0.0, p[1].y) + bell, Color("c4f0dc"), 1.9 if _dark else 1.1, 6.0)
	for h: Array in plan["houses"]:
		if h[0] == "grand_nautile":
			# Les vitraux colorent le parvis, les bocaux éclairent la salle.
			var turn := Basis(Vector3.UP, deg_to_rad(h[2]))
			for g: Array in [[Vector3(1.6, 2.4, 0.3), Color("ffe08a"), 2.2, 6.5], [Vector3(-3.6, 6.6, 2.2), Color("ff8a50"), 1.6, 8.0], [Vector3(1.6, 7.6, 2.2), Color("ffb060"), 1.2, 7.0], [Vector3(0.0, 4.8, 2.4), Color("80b8ff"), 1.1, 6.0]]:
				_glow(Vector3(h[1].x, 0.0, h[1].y) + turn * (g[0] as Vector3), g[1], g[2] * (1.5 if _dark else 0.8), g[3])
		if h[0] == "grand_four":
			# La braise sort par la gueule et par les yeux ; la fumée par le col.
			var turn := Basis(Vector3.UP, deg_to_rad(h[2]))
			var base := Vector3(h[1].x, 0.0, h[1].y)
			_bonfires.append(_glow(base + turn * Vector3(0, 2.2, 5.9), Color("ff8a38"), 5.0 if _dark else 2.6, 11.0))
			_glow(base + turn * Vector3(0, 6.2, 4.6), Color("ff9a48"), 2.6 if _dark else 0.9, 8.0)
			ground._smoke(self, base + turn * Vector3(0, 11.3, -4.2))
		if h[0] == "tour_pots":
			_bonfires.append(_glow(Vector3(h[1].x, 10.9, h[1].y), Color("ff9a48"), 4.0 if _dark else 1.5, 9.0))
		if h[0] == "mere_veille":
			# La grande flamme éclaire sa couronne, les portails le parvis.
			var front: Vector3 = Basis(Vector3.UP, deg_to_rad(h[2])) * Vector3(0, 0, 1)
			var base := Vector3(h[1].x, 0.0, h[1].y)
			_glow(base + Vector3(0, 11.5, 0), Color("a9a4ff"), 7.0, 14.0)
			_glow(base + front * 6.6 + Vector3(0, 2.6, 0), Color("9aa0ff"), 2.6, 10.0)
			_glow(base + front * 7.4 + Vector3(0, 6.4, 0), Color("9a8cff"), 2.2, 9.0)
		if h[0] in ["maison_cierge", "maison_cierge_b", "maison_torse", "tour_cierge"]:
			_glow(Vector3(h[1].x, 0.0, h[1].y) + Vector3(0, {"maison_torse": 8.6, "tour_cierge": 14.0, "maison_cierge": 6.6}.get(h[0], 7.8), 0), Color("a19cff"), 3.0, 6.5)
		if h[0] == "tour_vis":
			_glow(Vector3(h[1].x, 10.9, h[1].y), Color("f4ec9c"), 4.0 if _dark else 1.5, 9.0)
		if h[0] == "grand_bourdon":
			var pool := Vector3(h[1].x, 1.3, h[1].y)
			_bonfires.append(_glow(pool, Color("ff7a2a"), 5.0 if _dark else 3.2, 10.0))
			_bonfires.append(_glow(pool + Basis(Vector3.UP, deg_to_rad(h[2])) * Vector3(0, 0, 4.2), Color("ff8a38"), 3.0 if _dark else 1.4, 9.0))
			ground._smoke(self, pool + Vector3(0, 9.5, 0) + Basis(Vector3.UP, deg_to_rad(h[2])) * Vector3(0, 0, -3.6))
	for at: Vector2 in plan.get("fires", []):
		_bonfires.append(_glow(Vector3(at.x, 1.1, at.y), Color("ff8a38"), 3.2, 11.0))
		ground._smoke(self, Vector3(at.x, 1.5, at.y))
	_fire = _glow(Vector3(plan["forge"][0].x, 1.25, plan["forge"][0].y) + Basis(Vector3.UP, deg_to_rad(plan["forge"][1])) * Vector3(0, 0, -.15), Color("ff9a48"), 1.5, 4.5)


func _glow(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.light_volumetric_fog_energy = 2.0
	add_child(l)
	return l


## Nappes de brume au ras du sol, derrière les maisons et dans la vallée.
func _mist() -> void:
	for m: Array in [[Vector3(0, 1.5, 30), Vector3(60, 5, 18), 0.07], [Vector3(-8, .6, -3), Vector3(12, 1.8, 10), 0.035], [Vector3(6, .8, 12), Vector3(16, 2.2, 10), 0.03]]:
		var v := FogVolume.new()
		v.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		v.size = m[1]
		v.position = m[0]
		var mat := FogMaterial.new()
		mat.density = m[2]
		mat.albedo = Color(1.0, 0.94, 0.86)
		mat.edge_fade = 0.6
		v.material = mat
		add_child(v)


func _process(delta: float) -> void:
	_t += delta
	_strike -= delta
	for h in _horses:
		h.pose(delta)
	_since += delta
	if _anvil != null and _strike < 0.0 and smith_works:
		_anvil.play()
		_since = 0.0
		_strike = 3.2 if randf() < 0.7 else randf_range(7.0, 14.0)
	for i in _lamps.size():
		_lamps[i].light_energy = 2.6 + sin(_t * 7.0 + i * 2.1) * 0.12 + sin(_t * 17.0 + i) * 0.10
	for b in _bonfires:
		b.light_energy = 3.2 + sin(_t * 9.0) * 0.4 + sin(_t * 23.0 + 2.0) * 0.4
	_fire.light_energy = 1.5 + sin(_t * 11.0) * 0.25 + sin(_t * 27.0 + 1.0) * 0.25


## Hauteur du marteau : 1 levé, 0 sur le fer. Le son porte deux coups, à 0,30 s et 0,57 s.
func hammer() -> float:
	var keys: Array = [[0.0, 1.0], [0.16, 1.0], [0.30, 0.0], [0.44, 0.55], [0.57, 0.0], [0.80, 0.40], [1.3, 0.18]]
	var h: float = 0.18
	for i in keys.size() - 1:
		if _since >= keys[i][0] and _since < keys[i + 1][0]:
			h = lerpf(keys[i][1], keys[i + 1][1], smoothstep(0.0, 1.0, (_since - keys[i][0]) / (keys[i + 1][0] - keys[i][0])))
	return maxf(h, smoothstep(0.45, 0.0, _strike)) if smith_works and _since > 0.6 else h


## Place du forgeron derrière l'enclume, et l'enclume.
func smith_spot() -> Array:
	var turn := Basis(Vector3.UP, deg_to_rad(plan["forge"][1]))
	var at := Vector3(plan["forge"][0].x, 0, plan["forge"][0].y)
	var anvil: Vector3 = at + turn * Vector3(0.98, 0, 0.75)
	var feet: Vector3 = at + turn * Vector3(0.90, 0, 1.45)
	return [Vector2(feet.x, feet.z), Vector2(anvil.x, anvil.z)]


## Ce qu'on entend en se promenant : forge, ruisseau, bêtes. Le menu, lui, reste muet.
func listen() -> void:
	var f: Vector2 = plan["forge"][0]
	Sfx.spot(self, "fire", Vector3(f.x, 1.0, f.y), -8.0, 14.0, true)
	for at: Vector2 in plan.get("fires", []):
		Sfx.spot(self, "fire", Vector3(at.x, 0.6, at.y), -4.0, 16.0, true)
	_anvil = Sfx.spot(self, "anvil", Vector3(f.x, 1.0, f.y), -7.0, 30.0, false)
	if plan.has("bridge"):
		for x: float in [-9.0, 0.0, 9.0]:
			Sfx.spot(self, "stream", Vector3(x, 0.0, 6.0), -12.0, 16.0, true).seek((x + 9.0) * 0.4)
	for at: Vector2 in plan.get("brook", []):
		Sfx.spot(self, "stream", Vector3(at.x, 0.0, at.y), -12.0, 16.0, true).seek(at.x * 0.4)
	for b in beasts:
		b.voice = Sfx.spot(b, "dog" if b.dog else ("hen" if b.hen else "sheep"), Vector3(0, 0.3, 0), -12.0 if b.hen else (-10.0 if b.dog else -8.0), 18.0, false)


## Repousse un marcheur hors des obstacles.
func slide(at: Vector2, body: float = 0.35) -> Vector2:
	for b: Array in blocks:
		if b.size() == 2:
			var away: Vector2 = at - b[0]
			if away.length() < b[1] + body:
				at = b[0] + away.normalized() * (float(b[1]) + body)
			continue
		# Rotation autour de Y : x' = x cos - z sin dans le repère de la maison.
		var local: Vector2 = (at - b[0]).rotated(b[2])
		var half: Vector2 = b[1] + Vector2(body, body)
		if absf(local.x) < half.x and absf(local.y) < half.y:
			if half.x - absf(local.x) < half.y - absf(local.y):
				local.x = half.x * signf(local.x)
			else:
				local.y = half.y * signf(local.y)
			at = b[0] + local.rotated(-b[2])
	return at
