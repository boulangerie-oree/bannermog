class_name Lists
extends Node3D
## La lice : barrière centrale, toiles, pavillons, étendards et badauds. Décor de la joute (Battle.joust).

const SIDE: float = Battle.FENCE          ## distance de la clôture des badauds à la barrière
const FOLK: Array[String] = ["paysan", "villageoise", "vieux", "marchande", "voyageur", "garcon", "ancienne", "homme_armes", "fillette", "forgeron"]
const CLOTHES: Array[String] = ["8a6a34", "6b7a4a", "5d5348", "7d3b26", "3f5260", "7a5a2c", "4c4a55", "2c437c", "7a4038", "5a4632"]

var _murmur: Array[AudioStreamPlayer3D] = []
var _field: Battlefield
var _crowd: Array[FighterView] = []
var _high: Array[FighterView] = []    ## ceux de la tribune
var _tick: int = 0


func build(field: Battlefield, tints: Array[Color]) -> void:
	_field = field
	for side: float in [-1.0, 1.0]:
		_murmur.append(Sfx.spot(self, "crowd", Vector3(SIDE * side, 1.6, 0.0), -13.0, 60.0, true))
	_barrier(tints)
	for side: float in [-1.0, 1.0]:
		for i in 11:
			_put("cloture", Vector2(SIDE * side, -13.0 + i * 2.6), 90.0)
		for i in 15:
			_watcher(i, side)
	_stand(tints)
	# Le pavillon de chacun, derrière sa place de départ.
	for t in 2:
		var back: float = -1.0 if t == 0 else 1.0
		var tint: Color = tints[t]
		_tent(Vector2(-7.5 * back, 37.0 * back), tint, 2.3)
		_tent(Vector2(8.5 * back, 40.0 * back), Color("a8895a"), 1.7)
		for x: float in [-3.6, 3.6]:
			_pennon(Vector2(x, 26.0 * back), tint)
		_put("tonneau", Vector2(-4.6 * back, 35.6 * back), 20.0)
		_put("banc", Vector2(5.6 * back, 37.2 * back), 15.0)
		_put("foin", Vector2(11.5 * back, 35.0 * back), 50.0)
	for z: float in [-14.5, 14.5]:
		for x: float in [-SIDE, SIDE]:
			_pennon(Vector2(x, z), Color("b98a2e"))


func _floor(x: float, z: float) -> float:
	return _field.height(x, z)


func _put(model: String, at: Vector2, angle: float) -> void:
	var node := MeshInstance3D.new()
	node.mesh = Nature.model(model)
	add_child(node)
	node.position = Vector3(at.x, _floor(at.x, at.y), at.y)
	node.rotation.y = deg_to_rad(angle)


## Poteaux, main courante et planches habillées de toile aux deux couleurs.
func _barrier(tints: Array[Color]) -> void:
	var wood: Material = Nature.photo("bois", 0.7, Color(0.72, 0.60, 0.46))
	var n: int = roundi(Battle.RAIL * 2.0 / 2.2)
	var step: float = Battle.RAIL * 2.0 / n
	for i in n + 1:
		var z: float = -Battle.RAIL + i * step
		MeshKit.cyl(self, 0.055, 0.065, 1.42, wood, Vector3(0, 0.71, z), Vector3.ZERO, 8)
		MeshKit.ball(self, 0.085, _gilt(), Vector3(0, 1.46, z), 8)
		if i == n:
			break
		var mid: float = z + step * 0.5
		MeshKit.box(self, Vector3(0.10, 0.09, step), wood, Vector3(0, 1.27, mid))
		MeshKit.box(self, Vector3(0.07, 0.10, step), wood, Vector3(0, 0.34, mid))
		# Toiles alternées, légèrement gonflées.
		for k in 3:
			var c: Color = (tints[0] if (i + k) % 2 == 0 else Color("cfc3a4")) if z < 0.0 else (tints[1] if (i + k) % 2 == 0 else Color("cfc3a4"))
			MeshKit.box(self, Vector3(0.05 + 0.012 * ((i + k) % 2), 0.80, step / 3.0 + 0.004), _linen(c), Vector3(0, 0.82, z + step * (k + 0.5) / 3.0))


static func _linen(c: Color) -> Material:
	# La photo de toile est bise : on force la teinture pour que le bleu reste bleu.
	return Nature.photo("toile", 0.8, Color(c.r * 1.45, c.g * 1.5, c.b * 1.9), true, 0.7)


static func _gilt() -> Material:
	return MeshKit.mat(Color("8a6420"), 0.35, 0.45)


func _pennon(at: Vector2, tint: Color) -> void:
	var base: float = _floor(at.x, at.y)
	MeshKit.cyl(self, 0.028, 0.045, 4.4, Nature.photo("bois", 0.7, Color(0.72, 0.60, 0.46)), Vector3(at.x, base + 2.2, at.y), Vector3.ZERO, 8)
	MeshKit.ball(self, 0.07, _gilt(), Vector3(at.x, base + 4.45, at.y), 8)
	var flag: MeshInstance3D = BannerView.cloth(tint, "couronne", Vector2(0.75, 1.9))
	flag.position = Vector3(at.x, base + 4.25, at.y - 0.06)
	add_child(flag)


## Pavillon rond à rayures : mur droit, toit en cône, lambrequin festonné, entrée relevée.
func _tent(at: Vector2, tint: Color, size: float) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position = Vector3(at.x, _floor(at.x, at.y) - 0.05, at.y)
	# L'entrée regarde la lice.
	root.rotation.y = atan2(-at.x * 0.6, -at.y)
	var sides: int = 48
	var wall: float = 2.0
	for part in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in sides:
			if (i / 4) % 2 != part:
				continue
			var a: float = TAU * (i - 0.5) / sides
			var b: float = TAU * (i + 0.5) / sides
			var ends: Array = []
			for w: float in [a, b]:
				# Les piquets tirent la toile : elle creuse entre deux.
				var sag: float = 1.0 - 0.025 * absf(sin(w * sides / 8.0))
				var out := Vector3(sin(w), 0, cos(w)) * size
				ends.append([out * 1.06, out * sag + Vector3(0, wall, 0), out * 1.09 * sag + Vector3(0, wall - 0.03, 0),
					out * 0.50 * sag + Vector3(0, wall + size * 0.52, 0), Vector3(0, wall + size * 1.25, 0) + out * 0.02,
					out * 1.10 + Vector3(0, wall - 0.20 - 0.16 * absf(sin(w * sides / 8.0 + PI / 2.0)), 0)])
			var door: bool = i == 0 or i == 1 or i == sides - 1 or i == 2 or i == sides - 2
			if not door:
				_quad(st, ends[0][0], ends[1][0], ends[1][1], ends[0][1])
			_quad(st, ends[0][2], ends[1][2], ends[1][3], ends[0][3])
			_quad(st, ends[0][3], ends[1][3], ends[1][4], ends[0][4])
			_quad(st, ends[0][5], ends[1][5], ends[1][2], ends[0][2])
		st.generate_normals()
		st.generate_tangents()
		var node := MeshInstance3D.new()
		node.mesh = st.commit()
		var m: StandardMaterial3D = (_linen(tint if part == 0 else Color("cfc3a4")) as StandardMaterial3D).duplicate()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.backlight_enabled = true
		m.backlight = Color(0.22, 0.20, 0.16)
		node.material_override = m
		root.add_child(node)
	var wood: Material = Nature.photo("bois", 0.7, Color(0.72, 0.60, 0.46))
	MeshKit.cyl(root, 0.05, 0.06, wall + size * 1.4, wood, Vector3(0, (wall + size * 1.4) * 0.5, 0), Vector3.ZERO, 8)
	MeshKit.ball(root, 0.10, _gilt(), Vector3(0, wall + size * 1.42, 0), 10)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for p: Vector3 in [a, c, b, a, d, c]:
		st.set_color(Color.WHITE)
		st.set_uv(Vector2(atan2(p.x, p.z) * 2.0, p.y))
		st.add_vertex(p)


## Tribune du seigneur, à mi-lice : plancher sur pieux, dais rayé, trois hôtes de marque.
func _stand(tints: Array[Color]) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position = Vector3(-SIDE - 2.3, _floor(-SIDE - 2.3, 0.0), 0.0)
	var wood: Material = Nature.photo("planche", 1.1, Color(0.70, 0.58, 0.44))
	var post: Material = Nature.photo("bois", 0.7, Color(0.62, 0.50, 0.38))
	MeshKit.box(root, Vector3(2.5, 0.08, 6.0), wood, Vector3(0, 1.0, 0))
	for z: float in [-2.9, 0.0, 2.9]:
		MeshKit.cyl(root, 0.06, 0.07, 3.5, post, Vector3(1.15, 1.75, z), Vector3.ZERO, 8)
		MeshKit.cyl(root, 0.06, 0.07, 4.1, post, Vector3(-1.15, 2.05, z), Vector3.ZERO, 8)
	MeshKit.box(root, Vector3(0.09, 0.09, 6.0), post, Vector3(1.15, 1.95, 0))
	for k in 3:
		MeshKit.box(root, Vector3(0.5, 0.07, 1.3), wood, Vector3(-1.5 - 0.35 * k, 0.78 - 0.26 * k, 2.2))
	var n: int = 10
	for i in n:
		var c: Color = tints[0] if i % 2 == 0 else Color("cfc3a4")
		var z: float = -3.1 + 6.2 * (i + 0.5) / n
		# Dais en pente vers la lice, lambrequin devant, tenture sous la main courante.
		MeshKit.box(root, Vector3(2.85, 0.03, 6.2 / n + 0.004), _linen(c), Vector3(0, 3.82, z), Vector3(0, 0, -0.245))
		MeshKit.box(root, Vector3(0.03, 0.34 + 0.05 * (i % 2), 6.2 / n + 0.004), _linen(c), Vector3(1.40, 3.30, z))
		MeshKit.box(root, Vector3(0.03, 0.86, 6.0 / n + 0.004), _linen(Color("b98a2e") if i % 2 == 0 else tints[0]), Vector3(1.22, 1.50, z * 0.968))
	for i in 3:
		var v: FighterView = _person(["marchande", "percepteur", "villageoise"][i], ["6a3a78", "2c437c", "8a2f26"][i], Vector2(root.position.x + 0.55, (i - 1) * 1.5), 1.0, 300 + i)
		v.position.y = root.position.y + 1.04
		_high.append(v)


func _watcher(i: int, side: float) -> void:
	# La tribune tient la place du milieu.
	if side < 0.0 and i / 3 == 2:
		return
	var k: int = (i * 3 + (5 if side > 0.0 else 0)) % FOLK.size()
	# Serrés par petits groupes, comme on se tient pour regarder.
	var at := Vector2((SIDE + 0.75 + 0.35 * fposmod(i * 0.61, 1.0)) * side, -10.5 + (i / 3) * 5.0 + (i % 3) * 0.95 + 0.5 * sin(i * 2.4))
	_person(FOLK[k], CLOTHES[k], at, -side, 90 + i + int(side) * 30)


## Une personne tournée vers la lice ; `way` : 1 si elle regarde vers les x positifs.
func _person(model: String, cloth: String, at: Vector2, way: float, seed_value: int) -> FighterView:
	var u: Unit = Battle.new([{"horses": false, "army": "bandits", "count": 1}, {"horses": false, "army": "bandits", "count": 1}], seed_value).units[0]
	u.stats = u.stats.duplicate()
	u.stats["look"] = {"model": model, "weapon": "sword", "item": "epee", "shield": "", "variant": seed_value % 4}
	u.pos = at
	u.yaw = PI / 2.0 * way
	u.velocity = Vector2.ZERO
	var v := FighterView.new()
	add_child(v)
	v.setup(u, Color(cloth), false)
	v.rest(false)
	v.update_view(0.0)
	_crowd.append(v)
	return v


## Les têtes suivent le cavalier le plus proche.
func watch(riders: Array, delta: float) -> void:
	_tick += 1
	for i in _crowd.size():
		# Un badaud sur deux par image : personne n'y voit de différence.
		if (i + _tick) % 2 == 0:
			continue
		var v: FighterView = _crowd[i]
		var best := Vector2(0, 0)
		var near: float = INF
		for u: Unit in riders:
			if u.pos.distance_to(v.fighter.pos) < near:
				near = u.pos.distance_to(v.fighter.pos)
				best = u.pos
		var way: Vector2 = best - v.fighter.pos
		v.gaze = clampf(wrapf(atan2(way.x, way.y) - v.fighter.yaw, -PI, PI), -1.2, 1.2)
		v.update_view(delta * 2.0)
		if v in _high:
			v.position.y = 1.04 + _floor(-SIDE - 2.3, 0.0)


func cheer(seconds: float) -> void:
	for p in _murmur:
		p.volume_db = -3.0
		create_tween().tween_property(p, "volume_db", -13.0, seconds + 1.0)
	for v in _crowd:
		v.cheer = seconds * randf_range(0.5, 1.2)
