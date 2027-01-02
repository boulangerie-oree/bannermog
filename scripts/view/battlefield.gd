class_name Battlefield
extends Node3D
## Décor de bataille : pré de Valbrume, chemin de terre, lisière, ferme et moulin.

const CHUNK: float = 9.0
const GRASS_FAR: float = 38.0
const GRASS_MID: float = 23.0     ## au-delà, encore moitié moins de brins, deux fois plus larges
const GRASS_NEAR: float = 13.0    ## jusque-là, brins fins ; au-delà, moins de brins et plus larges

var grass_density: float = 1.0
var _sails: Node3D
var _radius: float
var _bare: float = 0.0        ## rayon sans herbe au centre (cour dallée)
var lay: Texture2D             ## sol peint du village (tools/build_ground.py) : relief, hauteur, boue
const LAY: float = 48.0        ## côté du carré qu'il couvre
var _relief := FastNoiseLite.new()


var lay_mirror: float = 1.0    ## -1 : village retourné, gauche pour droite
var heath: float = 0.0         ## part de bruyère (0 à 1)
var _sol: Image
var _low: Image                ## le même, en petit : voir level()
var place: String = "champs"   ## champs, foret ou landes
var hour: String = "jour"      ## clé de Arena.HOURS
var folk: String = "humain"    ## qui tient la région : ses bornes, ses clôtures, ses ruines
var _marks: Array[Vector3] = []    ## emplacements réservés : x, z, rayon où rien ne pousse
var _wet: float = 0.0
var lists: bool = false        ## joute : pré dégagé, deux couloirs battus le long de la barrière

const PLACES: Array[String] = ["champs", "foret", "landes", "gue"]
const SHORE := 7.0             ## demi-largeur de la rivière au gué
static var walls: Fort = null  ## le fort en cours d'assaut : hauteur des remparts
static var taken: bool = false  ## le fort est à nous : nos couleurs sur le donjon
static var keeper: Array = []   ## [couleur, emblème] de ceux qui le tiennent ; vide : le Percepteur
static var rammers: String = ""  ## l'armée qui donne l'assaut : son bélier
static var woods: Grove = null  ## la futaie de la bataille en cours
static var ford: bool = false  ## le combat en cours se livre dans l'eau


## Milieu de la rivière qui coupe le champ entre les deux armées.
static func river_z(x: float) -> float:
	return sin(x * 0.045) * 6.0 - sin(x * 0.11) * 1.5


## 0 au milieu de l'eau, 1 au bord, davantage sur la rive.
static func shore(x: float, z: float) -> float:
	return absf(z - river_z(x)) / SHORE


## Décor tiré au sort d'après la graine : le même chez tous les joueurs.
static func any_site(seed_value: int) -> Dictionary:
	return {"place": PLACES[absi(seed_value) % PLACES.size()], "hour": Arena.HOURS.keys()[absi(seed_value / 7) % 4]}


func build(radius: float, site: Dictionary = {}) -> void:
	place = site.get("place", "champs")
	hour = site.get("hour", "jour")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--site="):
			place = a.trim_prefix("--site=").split(",")[0]
			hour = a.trim_prefix("--site=").split(",")[1]
	heath = 1.0 if place == "landes" else 0.0
	lists = site.get("lists", false)
	folk = site.get("folk", "humain")
	var signs: Array = _signs(radius)
	for s: Array in signs:
		_marks.append(Vector3(s[1].x, s[1].y, s[3]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 21 + maxi(0, PLACES.find(place)) * 7
	Arena.add_sky(self, rng, 75.0, 0.0030, Arena.HOURS[hour])
	build_meadow(radius, rng)
	_wide_grass(rng)
	_flowers(rng)
	match place:
		"champs":
			_fence(radius, rng)
			if not lists:
				_obstacles()
			if folk == "orc":
				_outpost(Vector3(radius * 0.72, 0, radius * 0.95))
			elif folk == "elfe":
				_grovestead(Vector3(radius * 0.60, 0, radius * 1.02))
			elif folk == "nain":
				_foundry(Vector3(radius * 0.60, 0, radius * 1.02))
			elif folk == "gnome":
				_shells(Vector3(radius * 0.60, 0, radius * 1.02))
			elif folk == "mort":
				_vigil(Vector3(radius * 0.60, 0, radius * 1.02))
			elif folk == "taureau":
				_pottery(Vector3(radius * 0.60, 0, radius * 1.02))
			elif folk == "troll":
				_tollhouse(Vector3(radius * 0.60, 0, radius * 1.02))
			else:
				_farm(Vector3(radius * 0.72, 0, radius * 0.95))
				_mill(Vector3(-radius * 0.62, 0, radius * 1.12))
		"landes":
			_ruins(radius, rng)
			_obstacles()
			_thicket(["bruyere_a", "bruyere_b"], 5200, _heather, rng)
		"fort":
			_fort()
		"camp":
			_camp()
		"gue":
			_river(rng)
		"foret":
			_obstacles()
			_thicket(["fougere_a", "fougere_b"], 900, func(x: float, z: float) -> float: return _relief.get_noise_2d(x * 3.1 + 40.0, z * 3.1) - 0.085, rng)
	for s: Array in signs:
		_put(s[0], s[1], s[2])
	Nature.grass_material().set_shader_parameter("dry_add", {"champs": 0.0, "foret": -0.25, "fort": 0.05, "gue": -0.18, "landes": 0.08, "camp": -0.05}[place])
	if hour == "pluie":
		add_child(Rain.new())


## Les marques du peuple qui tient la région, hors de l'espace de jeu : [modèle, place, angle, rayon dégagé].
func _signs(radius: float) -> Array:
	if place in ["fort", "camp"]:
		return []
	var out: Array = []
	var post: String = "mat_crane_loin" if folk == "orc" else "borne_elfe" if folk == "elfe" else "borne_nain" if folk == "nain" else "borne_gnome" if folk == "gnome" else "borne_veille" if folk == "mort" else "borne_corne" if folk == "taureau" else "borne_ancre" if folk == "troll" else "borne_lune"
	for side: float in [-1.0, 1.0]:    # de part et d'autre du chemin, à l'entrée et à la sortie du champ
		for z: float in [radius + 3.5, -radius - 3.5]:
			out.append([post, Vector2(path_x(z) + side * 3.6, z), 0.0 if z < 0.0 else PI, 1.2])
	var far: float = radius + 13.0
	if folk == "orc":
		if place != "champs":
			out.append(["carcasse", Vector2(path_x(far) - 15.0, far), 2.5, 8.5])
		out.append(["monolithe", Vector2(path_x(far) + (11.0 if place != "champs" else -17.0), far - 4.0), PI, 3.6])
	elif folk == "elfe":
		out.append(["portail_tresse_loin", Vector2(path_x(radius + 8.0), radius + 8.0), PI, 4.0])
		for k in 7:
			var side: float = -1.0 if k % 2 == 0 else 1.0
			out.append(["arbre_argent_loin", Vector2(path_x(radius + 9.0) + side * (7.0 + k * 4.3), radius + 7.0 + 2.5 * (k % 3)), k * 1.7, 2.0])
	elif folk == "gnome":
		out.append(["porte_cornes_loin", Vector2(path_x(radius + 8.0), radius + 8.0), PI, 4.5])
		for k in 7:
			var side: float = -1.0 if k % 2 == 0 else 1.0
			var spot := Vector2(path_x(radius + 9.0) + side * (9.0 + k * 4.6), radius + 7.0 + 2.5 * (k % 3))
			out.append(["coquille_vide_loin", spot, k * 1.7, 1.8])
			out.append(["mat_moulinet", spot + Vector2(side * 2.2, -1.0), PI + 0.2 * side, 0.4])
	elif folk == "taureau":
		out.append(["porte_taureau_loin", Vector2(path_x(radius + 8.0), radius + 8.0), PI, 4.5])
		for k in 7:
			var side: float = -1.0 if k % 2 == 0 else 1.0
			var spot := Vector2(path_x(radius + 9.0) + side * (9.0 + k * 4.6), radius + 7.0 + 2.5 * (k % 3))
			out.append(["borne_corne_loin" if k % 3 else "pile_pots_loin", spot, PI + 0.3 * side, 1.2])
			out.append(["banniere_taureau", spot + Vector2(side * 2.3, -1.0), PI + 0.2 * side, 0.4])
	elif folk == "troll":
		out.append(["porte_goulue_loin", Vector2(path_x(radius + 8.0), radius + 8.0), PI, 4.5])
		for k in 7:
			var side: float = -1.0 if k % 2 == 0 else 1.0
			var spot := Vector2(path_x(radius + 9.0) + side * (9.0 + k * 4.6), radius + 7.0 + 2.5 * (k % 3))
			out.append(["bosquet_champi_loin" if k % 3 else "butin_peage_loin", spot, PI + 0.3 * side, 1.9])
			out.append(["banniere_troll", spot + Vector2(side * 2.5, -1.6), PI + 0.2 * side, 0.4])
	elif folk == "mort":
		out.append(["porte_mains_loin", Vector2(path_x(radius + 8.0), radius + 8.0), PI, 5.0])
		for k in 7:
			var side: float = -1.0 if k % 2 == 0 else 1.0
			var spot := Vector2(path_x(radius + 9.0) + side * (9.0 + k * 4.6), radius + 7.0 + 2.5 * (k % 3))
			out.append(["arbre_bougies_loin", spot, k * 1.7, 1.2])
			out.append(["tas_bougies_loin", spot + Vector2(side * 2.4, -1.4), k * 2.3, 1.1])
	elif folk == "nain":
		out.append(["porte_torque_loin", Vector2(path_x(radius + 8.0), radius + 8.0), PI, 4.5])
		for k in 7:
			var side: float = -1.0 if k % 2 == 0 else 1.0
			out.append(["orgues_loin", Vector2(path_x(radius + 9.0) + side * (9.0 + k * 4.6), radius + 7.0 + 2.5 * (k % 3)), k * 1.7, 2.6])
	elif place != "champs":
		out.append(["arche_brisee", Vector2(path_x(far), far), PI, 6.5])
	return out


## Troncs, pierres levées, murets et meules de la bataille en cours (scripts/sim/grove.gd).
func _obstacles() -> void:
	var grove: Grove = woods if woods != null else Grove.new(1, _radius, place)
	for kind: String in Grove.KINDS:
		var spots: Array[Transform3D] = []
		for t in grove.trees:
			if t["kind"] == kind:
				spots.append(Transform3D(Basis(Vector3.UP, t["turn"]).scaled(Vector3.ONE * t["size"]), Vector3(t["at"].x, -0.02, t["at"].y)))
		if not spots.is_empty():
			_lay(Nature.model({"sapin": "sapin_haut", "couche": "tronc_couche", "meule": "foin"}.get(kind, kind)), spots, true)


## Le campement surpris en pleine nuit : les tentes, et la lueur des feux.
func _camp() -> void:
	var grove: Grove = woods if woods != null else Grove.new(1, _radius, place)
	for t in grove.trees:
		var node: MeshInstance3D = _put(t["kind"], t["at"], t["turn"])
		if t["kind"] == "foyer":
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_glow(Vector3(t["at"].x, 1.5, t["at"].y), 5.5, 17.0, true)
	for x: float in [-3.4, 3.6]:
		var flag: MeshInstance3D = BannerView.cloth(Color("2450a2"), "couronne", Vector2(1.0, 1.9))
		flag.position = Vector3(x, 3.3, -39.4)
		add_child(flag)
		MeshKit.cyl(self, 0.03, 0.04, 3.7, Nature.photo("bois", 0.8, Color(0.5, 0.38, 0.28)), Vector3(x, 1.8, -39.5), Vector3.ZERO, 8)


var _glows: Array[OmniLight3D] = []


func _glow(at: Vector3, power: float, reach: float, shadow: bool) -> OmniLight3D:
	var fire := OmniLight3D.new()
	fire.position = at
	fire.light_color = Color("ff9440")
	fire.light_energy = power
	fire.omni_range = reach
	fire.omni_attenuation = 1.3
	fire.shadow_enabled = shadow
	fire.set_meta("power", power)
	add_child(fire)
	_glows.append(fire)
	return fire


## Nappes de fougères ou de bruyère, denses là où `dense` est positif ; jamais sur le chemin.
func _thicket(models: Array[String], count: int, dense: Callable, rng: RandomNumberGenerator) -> void:
	for name in models:
		var squares: Dictionary = {}
		var laid: int = 0
		for k in count * 12:
			if laid >= count:
				break
			var at: Vector2 = Vector2.from_angle(rng.randf() * TAU) * (_radius + 24.0) * sqrt(rng.randf())
			if dense.call(at.x, at.y) < rng.randf_range(-0.13, 0.13) or absf(at.x - path_x(at.y)) < 2.8 or at.length() < 5.0:
				continue
			laid += 1
			# Par carrés : on ne dessine que ceux qui sont devant, et pas trop loin.
			var c := Vector2i(floori(at.x / 24.0), floori(at.y / 24.0))
			var mid := Vector3(c.x + 0.5, 0, c.y + 0.5) * 24.0
			squares.get_or_add(c, []).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.65, 1.35)), Vector3(at.x, height(at.x, at.y) - 0.02, at.y) - mid))
		for c: Vector2i in squares:
			var spots: Array[Transform3D] = []
			spots.assign(squares[c])
			var node: MultiMeshInstance3D = _lay(Nature.model(name), spots, false)
			node.position = Vector3(c.x + 0.5, 0, c.y + 0.5) * 24.0
			node.visibility_range_end = 80.0


## Là où pousse la bruyère : positif au coeur des nappes.
func _heather(x: float, z: float) -> float:
	return _relief.get_noise_2d(x * 3.4 + 80.0, z * 3.4) - 0.02


func _lay(mesh: Mesh, spots: Array[Transform3D], shadow: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## Vieille tour effondrée au bord des landes.
func _ruins(radius: float, rng: RandomNumberGenerator) -> void:
	var at := Vector2(radius * 0.55, radius * 1.02)
	for i in 7:
		var a: float = TAU * i / 7.0
		if i == 2:
			continue
		_put(["ruine_a", "ruine_d", "ruine_b", "ruine_a", "ruine_c", "ruine_b", "ruine_d"][i], at + Vector2.from_angle(a) * 4.9, -a - PI / 2.0)
	for i in 6:
		_put("eboulis", at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(4.0, 8.0), rng.randf() * TAU)
	for i in 3:
		_put(["colonne", "colonne_b", "colonne"][i], Vector2(-radius * 0.7 + i * 4.0, radius * 1.05 + (i % 2) * 2.0), i * 1.1)


## Terrain, herbe et arbres autour d'un espace de jeu plat de rayon donné.
func build_meadow(radius: float, rng: RandomNumberGenerator, bare: float = 0.0) -> void:
	_wet = 1.0 if hour == "pluie" else 0.0
	ford = place == "gue" and lay == null
	walls = null
	RenderingServer.global_shader_parameter_set("rain", _wet)
	Nature.soak(_wet)
	_radius = radius
	_bare = bare
	_relief.seed = 12
	_relief.frequency = 0.011
	_ground()
	_grass(rng)
	var field: Callable = func() -> Vector2:
		var at: Vector2 = Vector2.from_angle(rng.randf() * TAU) * (_bare + (radius + 8.0 - _bare) * sqrt(rng.randf()))
		if lists and absf(at.x) < 12.0:
			at.x = 12.0 + absf(at.x) * 2.0    # rien sous les sabots
		return at
	# La forêt se resserre avec la distance, avec des bosquets.
	var edge: Callable = func() -> Vector2:
		for k in 12:
			var at: Vector2 = Vector2.from_angle(rng.randf() * TAU) * (radius + 26.0 + 62.0 * sqrt(rng.randf()))
			if _relief.get_noise_2d(at.x * 2.4, at.y * 2.4) > rng.randf_range(-0.25, 0.25) and absf(at.x - path_x(at.y)) > 5.0 and (lay == null or absf(at.x * lay_mirror + 0.28 * at.y) > 9.0 or at.y < 0.0):
				return at
		return Vector2.from_angle(rng.randf() * TAU) * (radius + 80.0)
	# Lisière : les seuls arbres assez proches pour mériter le modèle complet.
	var near: Callable = func() -> Vector2:
		for k in 20:
			var at: Vector2 = Vector2.from_angle(rng.randf() * TAU) * (radius + 8.0 + 17.0 * rng.randf())
			if _relief.get_noise_2d(at.x * 2.4, at.y * 2.4) > (rng.randf_range(-0.6, -0.1) if place == "foret" and lay == null else rng.randf_range(-0.05, 0.3)) and absf(at.x - path_x(at.y)) > 6.0 and (lay == null or absf(at.x * lay_mirror + 0.28 * at.y) > 9.0):
				return at
		return Vector2.from_angle(rng.randf() * TAU) * (radius + 26.0)
	var thick: bool = place == "foret" and lay == null
	var moor: bool = place == "landes" and lay == null
	for tree: Array in [["chene_a", 46 if thick else (3 if moor else 22)], ["chene_b", 12 if thick else (1 if moor else 7)], ["sapin_a", 24 if thick else (4 if moor else 9)], ["sapin_b", 18 if thick else (3 if moor else 7)]]:
		_scatter(Nature.model(tree[0]), tree[1], near, 0.8, 1.25, rng, true)
	for tree: Array in [["chene_a_loin", 260 if thick else (40 if moor else 190)], ["sapin_a_loin", 120 if thick else (45 if moor else 70)], ["sapin_b_loin", 90 if thick else (35 if moor else 60)]]:
		_scatter(Nature.model(tree[0]), tree[1], edge, 0.8, 1.3, rng, false)    # plus loin que les ombres portées
	for i in 2:
		_scatter(Nature.model(["buisson_a", "buisson_b"][i]), 110, near if thick else edge, 0.9, 2.0, rng, false)
		if lay == null:
			_scatter(Nature.model(["rocher", "rocher_b"][i]), 30 if moor else 14, field, 0.15, 0.55, rng, false)
		_scatter(Nature.model(["rocher", "rocher_b"][i]), 70 if moor else 22, near if moor else edge, 0.5, 2.4 if moor else 1.6, rng, false)


static func path_x(z: float) -> float:
	return sin(z * 0.04) * 9.0


func height(x: float, z: float) -> float:
	var d: float = maxf(0.0, Vector2(x, z).length() - _radius - 4.0)
	# Bosses minuscules sur le pré (purement visuelles), collines autour.
	if place == "fort" and lay == null:
		# Le fort est bâti sur un replat.
		d *= 1.0 - smoothstep(72.0, 56.0, absf(x - FORT.x)) * smoothstep(-22.0, -4.0, z) * smoothstep(82.0, 70.0, z)
	if place == "gue" and lay == null:
		d *= smoothstep(1.5, 5.0, shore(x, z))
	return smoothstep(0.0, 45.0, d) * (_relief.get_noise_2d(x, z) * 16.0 + 5.0 + d * 0.03)


func _ground() -> void:
	var step: float = 3.5
	var half: int = 60
	var side: int = half * 2 + 1
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for iz in side:
		for ix in side:
			# Maille plus large au loin.
			var x: float = (ix - half) * step
			var z: float = (iz - half) * step
			x *= 1.0 + absf(x) * 0.0015
			z *= 1.0 + absf(z) * 0.0015
			# Sous le sol fin du village, le terrain grossier s'efface.
			v.append(Vector3(x, height(x, z) - (0.5 if lay != null and maxf(absf(x), absf(z)) < 20.0 else 0.0), z))
			n.append(Vector3(height(x - 1.0, z) - height(x + 1.0, z), 2.0, height(x, z - 1.0) - height(x, z + 1.0)).normalized())
			uv.append(Vector2(x, z))
	for iz in side - 1:
		for ix in side - 1:
			var q: int = iz * side + ix
			idx.append_array(PackedInt32Array([q, q + 1, q + side + 1, q, q + side + 1, q + side]))
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_INDEX] = idx
	var st := SurfaceTool.new()
	st.create_from_arrays(out)
	st.generate_tangents()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform sampler2D grass_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dry_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_r : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D blot : filter_linear_mipmap, repeat_enable;
uniform float bare;
uniform float wetness = 0.0;
uniform float heath = 0.0;
uniform vec3 soil = vec3(1.0);
uniform bool village;
uniform bool ford = false;
uniform bool yard = false;
uniform bool camp = false;
uniform bool lists;
uniform bool woods = false;
uniform sampler2D trample : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D litter_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float lift;
uniform float mirror = 1.0;
uniform sampler2D lay : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D mud_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_h : filter_linear_mipmap_anisotropic, repeat_enable;
// Ronds dans l'eau : une goutte par carreau de 22 cm, à un moment différent.
vec2 rings(vec2 p) {
	vec2 sum = vec2(0.0);
	for (int k = 0; k < 2; k++) {
		vec2 g = p / 0.22 + float(k) * 7.3;
		vec2 id = floor(g);
		float h = fract(sin(dot(id, vec2(127.1, 311.7)) + float(k)) * 43758.5);
		float t = fract(TIME * 1.1 + h);
		vec2 c = fract(g) - 0.5 - (vec2(fract(h * 17.0), fract(h * 31.0)) - 0.5) * 0.3;
		float d = length(c);
		float w = (d - t * 0.42) * 34.0;
		sum += c / max(d, 0.02) * sin(w) * exp(-w * w * 0.12) * (1.0 - t) * step(d, 0.48);
	}
	return sum;
}
varying vec3 w;
void vertex() {
	w = VERTEX;
	if (lift > 0.0) VERTEX.y += (max(textureLod(lay, w.xz * vec2(mirror, 1.0) / 48.0 + 0.5, 3.2).b, 0.40) - 0.6) * 0.30 * lift * smoothstep(24.0, 21.0, max(abs(w.x), abs(w.z)));
}
void fragment() {
	vec2 p = w.xz;
	float big = texture(blot, p * 0.011).r;
	float mid = texture(blot, p * 0.07).r;
	float small = texture(blot, p * 0.45).r;
	// Deux échelles mélangées : la répétition ne se voit plus.
	vec3 g = mix(texture(grass_c, p / 2.3).rgb, texture(grass_c, p.yx / 5.9 + 0.37).rgb, 0.45);
	vec3 d = texture(dry_c, p / 2.9).rgb * 1.7;
	float lum = dot(g, vec3(0.33));
	vec3 green = mix(g, lum * vec3(0.62, 0.86, 0.26), 0.70) * 0.50;
	vec3 col = mix(green, mix(d, lum * vec3(0.95, 0.78, 0.40), 0.5) * 0.45, smoothstep(0.42, 0.75, big * 0.6 + mid * 0.4));
	// Landes : tourbe sombre et lande rase entre les touffes.
	col = mix(col, lum * mix(vec3(0.42, 0.30, 0.20), vec3(0.50, 0.46, 0.22), smoothstep(0.35, 0.7, mid)) * 0.75, heath * 0.8);
	// Au loin : prairies, chaumes et labours se partagent les collines, et la teinte rejoint celle des brins.
	float far = smoothstep(22.0, 70.0, length(w - CAMERA_POSITION_WORLD));
	vec2 cell = vec2(p.x * 0.83 + p.y * 0.56, p.y * 0.83 - p.x * 0.56) / vec2(46.0, 31.0) + (mid - 0.5) * 0.10;
	float id = fract(sin(dot(floor(cell), vec2(127.1, 311.7))) * 43758.5);
	float rows = 0.5 + 0.5 * sin(cell.y * 31.0 * 2.6);
	vec2 rim = abs(fract(cell) - 0.5);
	float hedge = smoothstep(0.462, 0.485, max(rim.x, rim.y));
	vec3 land = mix(vec3(0.085, 0.105, 0.030), vec3(0.150, 0.150, 0.050), big);
	if (id > 0.80) land = mix(vec3(0.27, 0.205, 0.085), vec3(0.20, 0.15, 0.06), rows);
	else if (id > 0.66) land = mix(vec3(0.115, 0.078, 0.046), vec3(0.075, 0.052, 0.032), rows);
	else if (id > 0.45) land = mix(land, vec3(0.055, 0.095, 0.022), 0.6);
	land *= 0.72 + 0.56 * small;
	land = mix(land, vec3(0.032, 0.046, 0.014), hedge);
	// Landes : bruyère et herbe rase, sans cultures.
	land = mix(land, mix(vec3(0.125, 0.100, 0.060), vec3(0.155, 0.075, 0.095), smoothstep(0.45, 0.65, mid)) * (0.7 + 0.6 * small), heath);
	float away = smoothstep(62.0, 85.0, length(p)) * (village ? 0.0 : 1.0);
	col = mix(col, mix(mix(vec3(0.085, 0.110, 0.030), vec3(0.19, 0.17, 0.065), smoothstep(0.35, 0.75, big * 0.6 + mid * 0.4)) * (0.72 + 0.56 * small), land, away), far);
	// Chemin de terre : deux ornières et une bande d'herbe au milieu.
	float off = abs(p.x - sin(p.y * 0.04) * 9.0);
	if (lists) off = abs(p.y) < 34.0 ? abs(abs(p.x) - 1.2) + 1.05 : 9.0;
	float ruts = smoothstep(0.95, 0.35, abs(off - 1.05)) + smoothstep(2.6, 1.2, off) * 0.35;
	float dirt = bare > 0.0 ? smoothstep(bare + 2.5, bare, length(p) + (small - 0.5) * 2.0) : ruts;
	// Usure au centre du pré, là où les armées piétinent.
	if (village) dirt = 0.0;
	dirt = clamp(dirt + smoothstep(0.62, 0.78, mid * 0.55 + small * 0.45) * 0.7 * smoothstep(60.0, 20.0, length(p)), 0.0, 1.0);
	float bank = ford ? abs(p.y - sin(p.x * 0.045) * 6.0 + sin(p.x * 0.11) * 1.5) / 7.0 : 9.0;
	dirt = max(dirt, smoothstep(1.55, 1.15, bank + (mid - 0.5) * 0.4));
	if (yard) {
		// Cour battue, et terre piétinée devant la porte du fort.
		vec2 c = p - vec2(4.9, 14.0);
		float court = smoothstep(-1.0, 1.5, c.y) * smoothstep(46.5, 45.5, max(abs(c.x), abs(c.y - 0.5)));
		court = max(court * 0.92, smoothstep(13.0, 5.0, length(c * vec2(0.75, 1.0) + vec2(0.0, 3.0))));
		dirt = max(dirt, court);
	}
	if (camp) dirt = max(dirt, smoothstep(1.1, 0.55, length((p + vec2(0.0, 20.0)) / vec2(24.0, 28.0)) + (mid - 0.5) * 0.7) * 0.85);
	if (woods) {
		// Tapis de feuilles mortes ; l'herbe ne tient que par plaques.
		vec3 dead = mix(texture(litter_c, p / 2.0).rgb, texture(litter_c, p.yx / 3.7 + 0.21).rgb, 0.35) * (0.75 + 0.5 * mid);
		col = mix(dead, col, max(smoothstep(0.56, 0.72, big * 0.5 + mid * 0.5), far * 0.72));
		col = mix(col, col * vec3(0.72, 1.12, 0.62), smoothstep(0.50, 0.66, big * 0.5 + mid * 0.5) * (1.0 - far));    // mousse
		dirt *= 0.8;
	}
	float worn = village ? 0.0 : textureLod(trample, p / 160.0 + 0.5, 0.0).g;
	dirt = max(dirt, worn * 0.95);
	dirt = smoothstep(0.35, 0.75, dirt + (small - 0.5) * 0.5);
	vec3 mud = texture(dirt_c, p / 2.6).rgb;
	mud = mix(texture(mud_c, p / 2.2).rgb, texture(mud_c, p.yx / 5.1 + 0.3).rgb, 0.4) * vec3(0.95, 0.86, 0.74) * soil;
	ALBEDO = mix(col, mud, dirt);
	NORMAL_MAP = mix(woods ? texture(litter_n, p / 2.0).rgb : texture(grass_n, p / 2.3).rgb, texture(mud_n, p / 2.2).rgb, dirt);
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = mix(0.95, texture(dirt_r, p / 2.6).g, dirt);
	SPECULAR = 0.3;
	if (ford) {
		// Lit de galets, grève semée de pierres, puis la boue ; le tout sombre et luisant au ras de l'eau.
		float beach = smoothstep(1.34, 1.14, bank + (mid - 0.5) * 0.55 + (small - 0.5) * 0.25);
		vec3 stones = mix(texture(stone_c, p / 1.5).rgb, texture(stone_c, p.yx / 3.1 + 0.4).rgb, smoothstep(0.4, 0.6, mid) * 0.8) * 0.85;
		ALBEDO = mix(ALBEDO, stones, beach);
		NORMAL_MAP = mix(NORMAL_MAP, texture(stone_n, p / 1.5).rgb, beach);
		float soak = smoothstep(1.16, 1.02, bank + (small - 0.5) * 0.10);
		ALBEDO *= mix(1.0, 0.50, soak);
		ROUGHNESS = mix(ROUGHNESS, 0.30, soak);
	}
	if (yard) {
		// Chaussée de pavés usés, de la porte du fort à celle du donjon, à demi mangée par la boue ; paille et flaques autour.
		vec2 c = p - vec2(4.9, 14.0);
		float axis = abs(c.x + 9.0 * smoothstep(3.0, 15.0, c.y));
		float way = max(smoothstep(3.3, 2.3, axis) * smoothstep(-12.0, -7.0, c.y) * smoothstep(19.0, 17.5, c.y), smoothstep(5.2, 4.0, length((c - vec2(-9.0, 17.0)) * vec2(0.8, 1.0))));
		vec3 cobble = texture(stone_c, p / 2.1).rgb;
		float top = smoothstep(0.20, 0.34, dot(cobble, vec3(0.33)));
		float fine = texture(mud_c, p / 1.3).g;
		float keep = smoothstep(0.42, 0.58, way - 0.55 * smoothstep(0.50, 0.72, mid * 0.5 + small * 0.5) + (top - 0.5) * 0.25 + (fine - 0.3) * 0.2);
		float inside = smoothstep(0.0, 2.0, c.y) * smoothstep(46.0, 44.0, max(abs(c.x), c.y));
		// Paille piétinée en traînées, loin de la chaussée.
		float straw = inside * smoothstep(0.50, 0.66, texture(blot, p * 0.13 + 0.3).r * 0.6 + small * 0.4) * (1.0 - keep);
		ALBEDO = mix(ALBEDO, dot(texture(dry_c, p / 1.7).rgb, vec3(0.33)) * vec3(1.35, 1.10, 0.70), straw * 0.50);
		// Creux humides.
		float damp = inside * smoothstep(0.63, 0.72, texture(blot, p * 0.055 + 0.61).r * 0.75 + texture(blot, p * 0.21).r * 0.25) * (1.0 - keep * 0.6);
		ALBEDO *= mix(1.0, 0.50, damp);
		ROUGHNESS = mix(ROUGHNESS, 0.50, damp);
		ALBEDO = mix(ALBEDO, cobble * vec3(0.58, 0.58, 0.54) * mix(0.75, 1.05, mid), keep);
		NORMAL_MAP = mix(NORMAL_MAP, texture(stone_n, p / 2.1).rgb, keep);
		ROUGHNESS = mix(ROUGHNESS, 0.72, keep);
	}
	if (wetness > 0.0) {
		// Sous la pluie : terre sombre, flaques dans les ornières.
		float pool = wetness * dirt * smoothstep(0.52, 0.60, mid * 0.5 + (1.0 - small) * 0.5);
		ALBEDO *= mix(1.0, 0.62, wetness) * mix(1.0, 0.45, pool);
		ROUGHNESS = mix(mix(ROUGHNESS, 0.55, wetness * 0.7), 0.05, pool);
		SPECULAR = 0.5;
		NORMAL_MAP = mix(NORMAL_MAP, vec3(0.5 + rings(p) * 0.10, 1.0), pool * 0.95);
	}
	vec2 q = p * vec2(mirror, 1.0) / 48.0 + 0.5;
	if (village && max(abs(p.x), abs(p.y)) < 23.9) {
		vec4 L = texture(lay, q);
		float fine = texture(mud_h, p / 1.9).r;
		float h = (L.b - 0.6) * 0.30 + (fine - 0.5) * 0.022;
		float m = smoothstep(0.35, 0.65, L.a + (small - 0.5) * 0.35 + (fine - 0.5) * 0.3);
		vec3 earth = mix(texture(mud_c, p / 1.9).rgb, texture(mud_c, p.yx / 4.7 + 0.3).rgb, 0.35);
		// Sec et paillé sur les hauteurs, sombre et luisant près de l'eau.
		float wet = max(smoothstep(0.012, -0.045, h), wetness * 0.75);
		vec3 straw = lum * vec3(1.25, 0.98, 0.58);
		earth = mix(earth * vec3(1.15, 1.0, 0.84), straw, smoothstep(0.50, 0.72, mid * 0.6 + small * 0.4) * 0.55 * (1.0 - wet));
		earth *= mix(1.0, 0.42, wet) * soil;
		float pool = smoothstep(-0.052 + wetness * 0.022, -0.060 + wetness * 0.022, h) * m;
		vec2 slope = (L.rg - 0.5) * vec2(2.0 * mirror, 2.0);
		vec3 t = texture(mud_n, p / 1.9).rgb * 2.0 - 1.0;
		vec3 nw = normalize(vec3(slope.x + t.x * 0.8, 1.0, slope.y - t.y * 0.8));
		vec2 rip = vec2(sin(p.x * 21.0 + TIME * 1.7 + p.y * 9.0), sin(p.y * 24.0 - TIME * 1.4 + p.x * 7.0)) * 0.004 + rings(p) * 0.16 * wetness;
		// Ruisseau : plus creux que les ornières, il court sur des galets.
		float brook = smoothstep(-0.085, -0.125, h);
		rip += (vec2(texture(blot, p * vec2(0.9, 1.5) + vec2(-TIME * 0.11, 0.0)).r, texture(blot, p * vec2(1.3, 1.1) + vec2(-TIME * 0.14, 0.4)).r) - 0.5) * 0.16 * brook;
		nw = normalize(mix(nw, vec3(rip.x, 1.0, rip.y), pool));
		vec3 nv = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
		// Maisons et arbres se reflètent près de l'horizon : l'eau n'y renvoie pas le ciel.
		vec3 back = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, nv), 0.0)).xyz;
		float veil = pool * smoothstep(0.42, 0.16, back.y + (texture(blot, vec2(atan(back.x, back.z) * 0.7, 0.2)).r - 0.5) * 0.35) * 0.85;
		vec3 bed = mix(vec3(0.030, 0.022, 0.014), texture(stone_c, p / 1.3).rgb * vec3(0.20, 0.19, 0.15), brook);
		ALBEDO = mix(ALBEDO, mix(earth, bed + vec3(0.020, 0.018, 0.010) * veil, pool), m);
		ROUGHNESS = mix(ROUGHNESS, mix(mix(0.9, 0.38, wet), 0.03, pool), m);
		SPECULAR = mix(0.3, mix(0.45, mix(0.65, 0.22, veil), pool), m);
		NORMAL = normalize(mix(NORMAL, nv, m));
		NORMAL_MAP = mix(NORMAL_MAP, vec3(0.5, 0.5, 1.0), m);
	}
}"""
	var m := ShaderMaterial.new()
	m.shader = shader
	var noise := FastNoiseLite.new()
	noise.frequency = 0.016
	noise.fractal_octaves = 4
	var blot := NoiseTexture2D.new()
	blot.noise = noise
	blot.seamless = true
	blot.width = 256
	blot.height = 256
	m.set_shader_parameter("blot", blot)
	if lay == null:
		Trample.ground = m
	m.set_shader_parameter("stone_c", Mats.texture("galets_couleur"))
	m.set_shader_parameter("grass_c", Mats.texture("herbe_couleur"))
	m.set_shader_parameter("grass_n", Mats.texture("herbe_relief"))
	m.set_shader_parameter("dry_c", Mats.texture("pre_couleur"))
	m.set_shader_parameter("dirt_c", Mats.texture("terre_couleur"))
	m.set_shader_parameter("dirt_n", Mats.texture("terre_relief"))
	m.set_shader_parameter("dirt_r", Mats.texture("terre_orm"))
	m.set_shader_parameter("bare", _bare)
	m.set_shader_parameter("wetness", _wet)
	m.set_shader_parameter("heath", heath)
	# Terre rouge autour de Hautes-Jarres.
	m.set_shader_parameter("soil", Vector3(1.85, 0.92, 0.60) if folk == "taureau" else Vector3.ONE)
	m.set_shader_parameter("lists", lists)
	if place == "foret" and lay == null:
		m.set_shader_parameter("woods", true)
		m.set_shader_parameter("litter_c", Mats.texture("litiere_couleur"))
		m.set_shader_parameter("litter_n", Mats.texture("litiere_relief"))
	m.set_shader_parameter("yard", place == "fort" and lay == null)
	m.set_shader_parameter("camp", place == "camp" and lay == null)
	if place == "fort" and lay == null:
		m.set_shader_parameter("stone_c", Mats.texture("dalles_couleur"))
		m.set_shader_parameter("stone_n", Mats.texture("dalles_relief"))
	if place == "gue" and lay == null:
		m.set_shader_parameter("ford", true)
		m.set_shader_parameter("stone_n", Mats.texture("galets_relief"))
	m.set_shader_parameter("mud_c", Mats.texture("boue_couleur"))
	m.set_shader_parameter("mud_n", Mats.texture("boue_relief"))
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = m
	add_child(node)
	if lay == null:
		return
	m.set_shader_parameter("village", true)
	m.set_shader_parameter("lay", lay)
	m.set_shader_parameter("mirror", lay_mirror)
	m.set_shader_parameter("mud_h", Mats.texture("boue_hauteur"))
	var plane := PlaneMesh.new()
	plane.size = Vector2(LAY, LAY)
	plane.subdivide_width = 260
	plane.subdivide_depth = 260
	var near := MeshInstance3D.new()
	near.mesh = plane
	var fine: ShaderMaterial = m.duplicate()
	fine.set_shader_parameter("lift", 1.0)
	near.material_override = fine
	near.position.y = 0.01
	near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(near)


## Part de boue (0 à 1) du sol du village.
func mud_at(x: float, z: float) -> float:
	if _sol == null:
		_sol = lay.get_image()
		if _sol.is_compressed():
			_sol.decompress()    # import oublié en mode compressé : moins fin, mais juste
	if maxf(absf(x), absf(z)) > 23.5:
		return 0.0
	return _sol.get_pixel(int((x * lay_mirror / LAY + 0.5) * _sol.get_width()), int((z / LAY + 0.5) * _sol.get_height())).a


## Hauteur du sol dans le village, telle que le relief la dessine : ornières et flaques sont en creux.
func level(x: float, z: float) -> float:
	if lay == null or maxf(absf(x), absf(z)) > 21.0:
		return 0.0
	if _sol == null:
		_sol = lay.get_image()
		if _sol.is_compressed():
			_sol.decompress()    # import oublié en mode compressé : moins fin, mais juste
	if _low == null:
		_low = _sol.duplicate()
		_low.clear_mipmaps()
		_low.resize(224, 224, Image.INTERPOLATE_TRILINEAR)
	var q := Vector2(x * lay_mirror / LAY + 0.5, z / LAY + 0.5) * 224.0 - Vector2(0.5, 0.5)
	var c := Vector2i(q.floor())
	var t: Vector2 = q - q.floor()
	var high: float = lerpf(lerpf(_low.get_pixel(c.x, c.y).b, _low.get_pixel(c.x + 1, c.y).b, t.x), lerpf(_low.get_pixel(c.x, c.y + 1).b, _low.get_pixel(c.x + 1, c.y + 1).b, t.x), t.y)
	return (maxf(high, 0.40) - 0.6) * 0.30 + 0.01


## Herbe en carrés : seuls ceux qui entourent la caméra sont dessinés.
func _grass(rng: RandomNumberGenerator) -> void:
	var near: ArrayMesh = Nature.tuft(rng, 42, 0.26)
	var mid_: ArrayMesh = Nature.tuft(rng, 14, 0.25, 1.9)
	var far_: ArrayMesh = Nature.tuft(rng, 7, 0.26, 3.1)
	var woods: bool = place == "foret" and lay == null
	var herb: ArrayMesh = Nature.herb(rng, 11 if woods else 7, 0.13 if woods else 0.02)
	var span: int = ceili((_radius + 26.0) / CHUNK)
	for cx in range(-span, span):
		for cz in range(-span, span):
			var mid := Vector2(cx + 0.5, cz + 0.5) * CHUNK
			if mid.length() > _radius + 26.0 or mid.length() < _bare - CHUNK:
				continue
			var spots := PackedFloat32Array()
			for i in int(CHUNK * CHUNK * 9.0 * grass_density):
				var x: float = (cx + rng.randf()) * CHUNK
				var z: float = (cz + rng.randf()) * CHUNK
				var off: float = absf(x - path_x(z))
				if place == "gue" and lay == null and shore(x, z) < rng.randf_range(1.05, 1.5):
					continue
				if _trodden(x, z) > rng.randf_range(0.15, 1.1):
					continue
				if place == "foret" and lay == null and _relief.get_noise_2d(x * 5.0, z * 5.0) < rng.randf_range(-0.05, 0.35):
					continue
				if lay != null and maxf(absf(x), absf(z)) < 23.5:
					if mud_at(x, z) > rng.randf_range(0.30, 0.55):
						continue
				elif (_bare > 0.0 and Vector2(x, z).length() < _bare + 1.2) or (_bare == 0.0 and not lists and absf(off - 1.05) < 0.55):
					continue
				if heath > 0.0 and lay == null and _heather(x, z) > rng.randf_range(0.0, 0.14):
					continue
				var s: float = rng.randf_range(0.16, 0.36) * (1.0 + 0.5 * _relief.get_noise_2d(x * 6.0, z * 6.0))
				s *= _lush(x, z)
				if lists and absf(x) < 8.4 and absf(z) < 32.0:
					s *= 0.5    # fauché pour la fête
				if off < 2.6 and _bare == 0.0 and lay == null:
					s *= 0.6
				_plant(spots, Vector3(x, height(x, z) - 0.01, z), rng.randf() * TAU, 1.0, s)
			_sow(near, spots, "grass_near", 0.0, GRASS_NEAR)
			_sow(mid_, spots, "grass_mid", GRASS_NEAR, GRASS_MID)
			_sow(far_, spots, "grass", GRASS_MID, GRASS_FAR)
			# Entre les touffes : petites plantes à larges feuilles, plus serrées sous les arbres.
			var low := PackedFloat32Array()
			for i in int(CHUNK * CHUNK * (5.0 if woods else 1.6) * grass_density):
				var x: float = (cx + rng.randf()) * CHUNK
				var z: float = (cz + rng.randf()) * CHUNK
				var off: float = absf(x - path_x(z))
				if place == "gue" and lay == null and shore(x, z) < 1.5 or _trodden(x, z) > 0.2 or lay != null or lists or off < 2.2 or Vector2(x, z).length() < _bare + 1.0:
					continue
				if _relief.get_noise_2d(x * 7.0 + 30.0, z * 7.0) < rng.randf_range(-0.1, 0.4):
					continue
				var size: float = rng.randf_range(0.7, 1.5)
				_plant(low, Vector3(x, height(x, z) - 0.01, z), rng.randf() * TAU, size, size)
			_sow(herb, low, "grass_near", 0.0, GRASS_NEAR + 4.0)


## Une plante tournée de `turn`, au format attendu par MultiMesh.buffer (remplissage d'un coup, bien plus rapide).
static func _plant(into: PackedFloat32Array, at: Vector3, turn: float, wide: float, tall: float) -> void:
	var c: float = cos(turn) * wide
	var s: float = sin(turn) * wide
	into.append_array([c, 0.0, s, at.x, 0.0, tall, 0.0, at.y, -s, 0.0, c, at.z])


func _sow(mesh: Mesh, spots: PackedFloat32Array, group: String, from: float, to: float) -> void:
	if spots.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size() / 12
	mm.buffer = spots
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_to_group(group)
	node.visibility_range_begin = from
	node.visibility_range_begin_margin = 3.0 if from > 0.0 else 0.0
	node.visibility_range_end = to
	node.visibility_range_end_margin = 7.0 if group == "grass" else 3.0
	node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(node)


## Le pré n'est pas un gazon : plaques d'herbe haute et coins ras.
func _lush(x: float, z: float) -> float:
	if lay != null:
		return 1.0
	var n: float = _relief.get_noise_2d(x * 3.2 + 90.0, z * 3.2)
	return 0.80 + 0.95 * smoothstep(0.10, 0.34, n) - 0.25 * smoothstep(-0.10, -0.35, n)


## Au-delà de l'herbe fine : touffes larges et clairsemées, pour que le pré ne s'arrête pas net.
func _wide_grass(rng: RandomNumberGenerator) -> void:
	var mesh: ArrayMesh = Nature.tuft(rng, 18, 0.75, 4.2)
	var size: float = 20.0
	var span: int = ceili((_radius + 60.0) / size)
	for cx in range(-span, span):
		for cz in range(-span, span):
			if (Vector2(cx + 0.5, cz + 0.5) * size).length() > _radius + 60.0:
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = int(size * size * 1.1)
			for i in mm.instance_count:
				var x: float = (cx + rng.randf()) * size
				var z: float = (cz + rng.randf()) * size
				var s: float = rng.randf_range(0.18, 0.38) * _lush(x, z)
				if absf(absf(x - path_x(z)) - 1.05) < 0.9:
					s = 0.02
				if place == "gue" and shore(x, z) < 1.35 or _trodden(x, z) > 0.5 or place == "foret" and _relief.get_noise_2d(x * 5.0, z * 5.0) < rng.randf_range(0.0, 0.4) or heath > 0.0 and _heather(x, z) > rng.randf_range(0.0, 0.14):
					s = 0.0
				# Là où rien ne pousse, la touffe est enterrée (aplatie, elle faisait des points noirs).
				mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.0, maxf(s, 0.02), 1.0)), Vector3(x, height(x, z) - (0.02 if s > 0.0 else 3.0), z)))
			var node := MultiMeshInstance3D.new()
			node.multimesh = mm
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_to_group("grass_wide")
			node.visibility_range_begin = GRASS_FAR - 8.0
			node.visibility_range_begin_margin = 7.0
			node.visibility_range_end = 105.0
			node.visibility_range_end_margin = 25.0
			node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			add_child(node)


## Fleurs des champs et hautes herbes sèches, par taches.
func _flowers(rng: RandomNumberGenerator) -> void:
	for kind in 3:
		var mesh: ArrayMesh = Nature.flower(rng, ([Color(0.62, 0.28, 0.48), Color(0.72, 0.40, 0.58), Color(0.50, 0.22, 0.42)] if place == "landes" else [Color(0.90, 0.90, 0.88), Color(0.45, 0.40, 0.72), Color(0.85, 0.80, 0.45)] if place == "foret" else [Color(0.95, 0.93, 0.85), Color(0.75, 0.10, 0.05), Color(0.90, 0.68, 0.10)])[kind])
		var spots: Array[Vector3] = []
		while spots.size() < (1 if place == "landes" else (160 if place == "foret" else 420)):
			var mid: Vector2 = Vector2.from_angle(rng.randf() * TAU) * (_radius + 15.0) * sqrt(rng.randf())
			for i in rng.randi_range(8, 30):
				var at: Vector2 = mid + Vector2(rng.randfn(), rng.randfn()) * 1.8
				if absf(at.x - path_x(at.y)) > 2.2 and not _taken(at):
					spots.append(Vector3(at.x, height(at.x, at.y), at.y))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = spots.size()
		for i in spots.size():
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.2)), spots[i]))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func _scatter(mesh: Mesh, count: int, place: Callable, low: float, high: float, rng: RandomNumberGenerator, shadow: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		var at: Vector2 = place.call()
		for k in 40:
			if not _taken(at):
				break
			at = place.call()
		var s: float = rng.randf_range(low, high)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(at.x, height(at.x, at.y) - 0.02, at.y)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Clôture rustique : la limite du champ. Chez les orcs, des pieux ferrés et des côtes, reliés par une chaîne.
func _fence(radius: float, rng: RandomNumberGenerator) -> void:
	if folk == "orc":
		var spots: Array[Transform3D] = []
		for i in 110:
			var angle: float = TAU * i / 110
			var spot := Vector2(cos(angle), sin(angle)) * (radius + 1.4)
			if absf(spot.x - path_x(spot.y)) >= 4.5 and i % 13 != 7:
				spots.append(Transform3D(Basis(Vector3.UP, -angle), Vector3(spot.x, rng.randf_range(-0.12, 0.0), spot.y)))
		_lay(Nature.model("pieu_os_loin"), spots, true)
		return
	if folk in ["elfe", "nain", "gnome", "mort", "taureau", "troll"]:
		var hedge: Array[Transform3D] = []
		var n: int = roundi(TAU * (radius + 1.4) / 2.6)
		for i in n:
			var angle: float = TAU * i / n
			var spot := Vector2(cos(angle), sin(angle)) * (radius + 1.4)
			if absf(spot.x - path_x(spot.y)) >= 4.0 and i % 17 != 7:
				hedge.append(Transform3D(Basis(Vector3.UP, -angle + PI * 0.5), Vector3(spot.x, height(spot.x, spot.y) - 0.05, spot.y)))
		_lay(Nature.model({"elfe": "haie_tressee_loin", "nain": "muret_orgue_loin", "gnome": "muret_peigne_loin", "mort": "grille_veille_loin", "taureau": "muret_tessons_loin", "troll": "muret_galets_loin"}[folk]), hedge, true)
		return
	var wood := Nature.photo("bois", 1.4, Color(0.62, 0.54, 0.45), true)
	var count: int = 110
	for i in count:
		var a: float = TAU * i / count
		var at := Vector3(cos(a), 0, sin(a)) * (radius + 1.4)
		if absf(at.x - path_x(at.z)) < 4.0 or i % 13 == 7:
			continue
		MeshKit.cyl(self, 0.055, 0.075, 1.25, wood, at + Vector3(0, 0.5, 0), Vector3(rng.randf_range(-0.1, 0.1), rng.randf(), rng.randf_range(-0.1, 0.1)), 7)
		for y: float in [0.45, 0.9]:
			MeshKit.cyl(self, 0.032, 0.045, 4.0, wood, at + Vector3(0, y + rng.randf_range(-0.05, 0.05), 0), Vector3(0, -a, 0) + Vector3(PI / 2.0 + rng.randf_range(-0.03, 0.03), 0, 0), 6)


const FORT := Vector2(4.9, 14.0)     ## milieu de la porte (data/units.json, « fort »)


## Rien ne pousse dans le fort ni devant sa porte.
func _taken(at: Vector2) -> bool:
	for m in _marks:
		if at.distance_squared_to(Vector2(m.x, m.y)) < m.z * m.z:
			return true
	if place == "gue" and lay == null:
		return shore(at.x, at.y) < 1.5
	return place == "fort" and lay == null and absf(at.x - FORT.x) < 54.0 and at.y > FORT.y - 7.0 and at.y < FORT.y + 50.0


## Terre battue du fort, de 0 (pré) à 1 : la cour, et l'abord de la porte. Même tracé que dans le sol.
func _trodden(x: float, z: float) -> float:
	if lists:
		return smoothstep(1.5, 0.5, absf(absf(x) - 1.2)) if absf(z) < 34.0 else 0.0
	if place == "camp" and lay == null:
		# L'herbe est couchée entre les tentes et autour des feux.
		return smoothstep(1.15, 0.6, Vector2(x / 24.0, (z + 20.0) / 28.0).length()) * 0.9
	if place != "fort" or lay != null:
		return 0.0
	var c: Vector2 = Vector2(x, z) - FORT
	if absf(c.x) > 46.5 or c.y > 46.5:
		return 0.0
	if absf(c.x + 9.0 * smoothstep(3.0, 15.0, c.y)) < 3.2 and c.y < 19.0:
		return 1.5    # la chaussée pavée
	# Contre les murs, l'herbe tient encore.
	var court: float = smoothstep(-1.0, 1.5, c.y) * (1.0 if absf(c.x) < 43.5 and c.y < 42.0 else 0.6)
	return maxf(court, smoothstep(13.0, 5.0, Vector2(c.x * 0.75, c.y + 3.0).length()))


## Le fort du Percepteur, derrière l'ennemi : remparts, étendards aux murs, feux de part et d'autre de la porte.
func _fort() -> void:
	_pieces("rempart")
	var colours: Array = [Color("5f5a3c"), "piece"] if keeper.is_empty() else keeper
	for x: float in [-15.0, 15.0, -35.0, 35.0]:
		var flag: MeshInstance3D = BannerView.cloth(colours[0], colours[1], Vector2(2.2, 4.6))
		flag.position = Vector3(FORT.x + x, 7.6, FORT.y - 0.75)
		flag.rotation.y = PI
		add_child(flag)
	# Lierre et broussailles au pied des courtines, à l'écart de la porte.
	for p: Array in [["a", -18.5, 1.5], ["b", -12.0, 1.3], ["a", -30.0, 1.7], ["b", -33.5, 1.4], ["a", -41.0, 1.3], ["b", 9.6, 1.3], ["a", 19.2, 1.7], ["b", 17.0, 1.3], ["a", 29.0, 1.4], ["a", 38.5, 1.8], ["b", 41.5, 1.5]]:
		var ivy: MeshInstance3D = _put("lierre_" + p[0], Vector2(FORT.x + p[1], FORT.y - 0.93), PI)
		ivy.position.y = -0.1
		ivy.basis = Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.20) * Basis.from_scale(Vector3(p[2], p[2], 1.0))
		_put("buisson_b" if p[0] == "a" else "buisson_a", Vector2(FORT.x + p[1] + 1.6, FORT.y - 1.7), p[1]).scale = Vector3.ONE * 0.75
	for s: float in [-1.0, 1.0]:
		var at := Vector2(FORT.x + s * 4.2, FORT.y - 6.5)
		_put("brasero", at, 0.0)
		var l := OmniLight3D.new()
		l.position = Vector3(at.x, 1.8, at.y)
		l.light_color = Color("ff9a48")
		l.light_energy = 4.0
		l.omni_range = 11.0
		add_child(l)
	for p: Array in [["foin", -28.5, 0.4], ["charrette_vide", 30.0, 2.4], ["tonneau", 14.2, 0.0], ["tonneau", 15.0, 1.0], ["caisse", 14.6, 0.6], ["bois", -14.5, 1.5]]:
		_put(p[0], Vector2(FORT.x + p[1], FORT.y - 2.9), p[2])
	_pieces("cour")
	# Vie de la cour, rangée contre les murs : rien au milieu, on s'y bat.
	for p: Array in [["foin", 42.5, 13.0, 0.3], ["foin", 42.8, 16.5, 1.9], ["bois", -43.5, 12.0, 1.57], ["forge", -41.5, 33.0, 1.57], ["charrette", 41.5, 32.0, 2.0], ["tonneau", 23.4, 5.0, 0.2], ["tonneau", 24.2, 5.1, 1.2], ["tonneau", 23.8, 5.8, 2.1], ["caisse", 25.3, 5.0, 0.3], ["caisse", -23.4, 5.0, 0.1], ["sac", -24.2, 5.2, 1.0], ["sac", -24.7, 4.9, 2.0], ["cible", -38.0, 5.6, 0.0], ["cible", -35.5, 5.5, 0.0], ["banc", 18.0, 16.6, 0.0], ["tonneau", 30.3, 16.7, 0.0], ["echelle", -28.0, 3.2, PI], ["puits", -27.0, 24.0, 0.4]]:
		_put(p[0], FORT + Vector2(p[1], p[2]), p[3])
	for p: Vector2 in [Vector2(-7.5, 8.0), Vector2(7.5, 8.0), Vector2(-12.0, 17.0)]:
		_put("brasero", FORT + p, 0.0)
		var fire := OmniLight3D.new()
		fire.position = Vector3(FORT.x + p.x, 1.9, FORT.y + p.y)
		fire.light_color = Color("ff9a48")
		fire.light_energy = 3.0
		fire.omni_range = 12.0
		add_child(fire)
	# Étendards du Percepteur sur le donjon, au-dessus de sa porte et au revers du châtelet.
	for p: Array in [[-11.9, 18.15, 9.4, PI], [-6.1, 18.15, 9.4, PI], [0.0, 2.75, 10.2, 0.0]]:
		var flag: MeshInstance3D = BannerView.cloth(Color("2450a2") if taken else colours[0], "couronne" if taken else colours[1], Vector2(1.7, 4.4))
		flag.position = Vector3(FORT.x + p[0], p[2], FORT.y + p[1])
		flag.rotation.y = p[3]
		add_child(flag)
	_build_ram()
	for k in Fort.LADDERS.size():
		var rope := MeshInstance3D.new()
		rope.mesh = Nature.model("echelle_siege")
		rope.position = Vector3(FORT.x + Fort.LADDERS[k], 0.0, FORT.y + Fort.FOOT)
		rope.visible = false
		add_child(rope)
		_ladders.append(rope)
	for s: float in [-1.0, 1.0]:
		var leaf: MeshInstance3D = _put("battant", FORT + Vector2(s * 2.38, Fort.DOOR), 0.0)
		leaf.position.y = 0.02
		leaf.basis = Basis(Vector3.UP, PI).scaled(Vector3(s, 1, 1))
		_leaves.append(leaf)
	_occluders()


## Ce que les murs cachent n'est pas dessiné : volumes grossiers, tous à l'intérieur de la maçonnerie.
func _occluders() -> void:
	var boxes: Array = [[Vector3(-9.0, 12.0, 27.0), Vector3(14.2, 24.0, 14.2)], [Vector3(0.0, 8.05, -1.0), Vector3(5.4, 5.3, 0.4)]]
	for s: float in [-1.0, 1.0]:
		boxes.append([Vector3(s * 27.2, 3.6, 1.1), Vector3(39.2, 9.0, 1.6)])
		boxes.append([Vector3(s * 46.9, 3.6, 23.0), Vector3(0.2, 9.0, 43.0)])
		boxes.append([Vector3(s * 5.6, 5.0, -0.8), Vector3(6.4, 12.0, 0.4)])
	boxes.append([Vector3(0.0, 2.4, Fort.DOOR), Vector3(4.8, 5.9, 0.1)])
	for b: Array in boxes:
		var o := OccluderInstance3D.new()
		var box := BoxOccluder3D.new()
		box.size = b[1]
		o.occluder = box
		o.position = b[0] + Vector3(FORT.x, 0.0, FORT.y)
		add_child(o)
		_shut = o
	var on := func(value: bool) -> void:
		if is_inside_tree():
			get_viewport().use_occlusion_culling = value
	tree_entered.connect(on.bind(true))
	tree_exiting.connect(on.bind(false))
	on.call(true)


var _shut: OccluderInstance3D = null   ## la porte fermée, qui ne cache plus rien une fois abattue

var _leaves: Array[MeshInstance3D] = []
var _jolt: float = 0.0
var _falling: float = -1.0


var _ram: Node3D
var _log: MeshInstance3D
var _wheels: Array[MeshInstance3D] = []


func gate_hit(force: float = 0.5) -> void:
	_jolt = minf(3.0, _jolt + force)


func _build_ram() -> void:
	_ram = Node3D.new()
	_ram.position = Vector3(FORT.x, 0.0, FORT.y - 6.0)
	add_child(_ram)
	# Chaque peuple pousse le sien ; mêmes cotes, mêmes places autour.
	var make: String = "belier_orc" if rammers == "fer_serment" else "belier"
	var parts: Array = [[make, Vector3.ZERO], [make + "_tronc", Vector3(0, 1.95, 0)]]
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.75, 1.75]:
			parts.append(["belier_roue", Vector3(s * 0.83, 0.42, z)])
	for p: Array in parts:
		var node := MeshInstance3D.new()
		node.mesh = Nature.model(p[0])
		node.position = p[1]
		_ram.add_child(node)
		if p[0] == make + "_tronc":
			_log = node
		elif p[0] == "belier_roue":
			_wheels.append(node)


var _ladders: Array[MeshInstance3D] = []
var _lean: Array[float] = [-1.5, -1.5, -1.5, -1.5]    ## inclinaison de chaque échelle : couchée dans l'herbe, 0 debout, puis contre le mur
var _topple: Array[float] = [0.0, 0.0, 0.0, 0.0]


func _move_ladders(dt: float) -> void:
	for k in _ladders.size():
		var up: float = walls.up[k]
		var goal: float = lerpf(-1.5, 0.375, ease(maxf(up, 0.0), 1.3))
		if up < 0.0 and _lean[k] > -1.5:
			# Repoussée : elle part lentement, puis s'abat.
			_topple[k] += dt * 2.2
			_lean[k] = maxf(-1.5, _lean[k] - _topple[k] * dt)
			if _lean[k] <= -1.5:
				crashed.emit(walls.foot(k) + Vector2(0, -4.0))
		else:
			_topple[k] = 0.0
			_lean[k] = move_toward(_lean[k], goal - 0.12 * walls.shove[k] * (1.0 + 0.4 * sin(walls.shove[k] * 40.0)), dt * 1.2)
		_ladders[k].visible = true
		_ladders[k].rotation = Vector3(_lean[k], 0.0, 0.0)
		_ladders[k].position.y = 0.06 * smoothstep(-1.0, -1.5, _lean[k])


signal crashed(at: Vector2)


## Le bélier roule, son tronc recule lentement puis frappe.
func _move_ram() -> void:
	if walls == null:
		return
	_ram.position = Vector3(FORT.x, 0.0, FORT.y + walls.ram)
	for w in _wheels:
		w.rotation.x = walls.ram / 0.42
	var s: float = walls.swing
	_log.position.z = -0.85 * (smoothstep(0.0, 0.72, s) - smoothstep(0.84, 1.0, s)) + 0.25 * smoothstep(0.90, 1.0, s) + 0.25 * smoothstep(0.25, 0.0, s) * float(s > 0.0)
	_log.position.y = 1.95 + absf(_log.position.z) * 0.18


func gate_fall() -> void:
	if _shut != null:
		_shut.visible = false
	_falling = maxf(_falling, 0.0)


## Les vantaux tremblent sous les coups, puis basculent vers la cour.
func _gate(dt: float) -> void:
	_jolt = maxf(0.0, _jolt - dt * 4.0)
	if _falling >= 0.0:
		_falling += dt
	for i in _leaves.size():
		var s: float = -1.0 if i == 0 else 1.0
		var tilt: float = _jolt * 0.035 * absf(sin(Time.get_ticks_msec() * 0.05 + i))
		if _falling >= 0.0:
			var t: float = maxf(0.0, _falling - i * 0.18)
			tilt = minf(PI / 2.0 - 0.02, 2.2 * t * t)
			var after: float = t - sqrt((PI / 2.0 - 0.02) / 2.2)
			if after > 0.0:
				tilt -= 0.10 * exp(-after * 6.0) * absf(sin(after * 11.0))
		_leaves[i].basis = Basis(Vector3.RIGHT, tilt) * Basis(Vector3.UP, PI).scaled(Vector3(s, 1, 1))
		_leaves[i].position.y = 0.02 + 0.16 * sin(tilt)


## La rivière du gué : nappe peu profonde, galets, roseaux sur les berges, pont rompu en amont.
func _river(rng: RandomNumberGenerator) -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in 241:
		var x: float = (i - 120) * 1.8
		for s: float in [-1.15, 1.15]:
			v.append(Vector3(x, 0.07, river_z(x) + s * SHORE))
			uv.append(Vector2(x, s))
		if i > 0:
			var q: int = i * 2
			idx.append_array(PackedInt32Array([q - 2, q, q + 1, q - 2, q + 1, q - 1]))
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float rain;
varying vec3 w;
void vertex() { w = VERTEX; NORMAL = vec3(0.0, 1.0, 0.0); }
float wave(vec2 p) {
	float swell = texture(grain, p * vec2(0.045, 0.085) + vec2(-TIME * 0.030, 0.0)).r * 1.5;
	float rip = texture(grain, p * vec2(0.16, 0.27) + vec2(-TIME * 0.085, TIME * 0.012)).r;
	return swell + 0.45 * rip + rain * 0.5 * texture(grain, p * 1.7 + vec2(TIME * 0.9, -TIME * 0.7)).r;
}
void fragment() {
	vec2 p = w.xz;
	float e = 0.14;
	float h = wave(p);
	float away = length(VERTEX);
	float calm = mix(1.9, 7.0, smoothstep(6.0, 70.0, away));
	vec3 n = normalize(vec3(h - wave(p + vec2(e, 0.0)), calm * e * 3.2, h - wave(p + vec2(0.0, e))));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float side = abs(UV.y) + (texture(grain, p * 0.16).r - 0.5) * 0.16;
	float deep = smoothstep(1.02, 0.35, side);
	// Écume : filets dans le courant, liseré clair contre la grève.
	float lace = texture(grain, p * vec2(0.50, 1.1) + vec2(-TIME * 0.16, 0.0)).r;
	float fine = texture(grain, p * vec2(1.7, 2.6) + vec2(-TIME * 0.30, 0.0)).r;
	float lap = side + sin(TIME * 0.9 + p.x * 0.7) * 0.008;
	float edge = smoothstep(0.955, 0.985, lap) * smoothstep(1.03, 1.0, lap);
	float foam = smoothstep(0.66, 0.84, lace * 0.62 + fine * 0.38 + deep * 0.03) * 0.55 + edge * smoothstep(0.35, 0.6, fine) * 0.55;
	foam *= smoothstep(70.0, 20.0, away) * 0.8 + 0.2;
	// Reflet des bois de la rive : sous une certaine hauteur, l'eau renvoie du feuillage sombre et non du ciel.
	vec3 back = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	// Une vaguelette trop penchée viserait sous l'horizon : elle renvoie le ciel bas à la place.
	back.y = abs(back.y) + 0.015;
	NORMAL = normalize(VIEW + normalize((VIEW_MATRIX * vec4(back, 0.0)).xyz));
	float crest = 0.15 + 0.13 * texture(grain, vec2(atan(back.x, back.z) * 0.55, 0.3)).r;
	float trees = smoothstep(crest + 0.13, crest - 0.10, back.y);
	vec3 body = mix(vec3(0.050, 0.046, 0.026), vec3(0.018, 0.030, 0.024), deep);
	body = mix(body, vec3(0.024, 0.029, 0.015), trees * 0.7);
	ALBEDO = mix(body, vec3(0.62, 0.66, 0.66), foam);
	ROUGHNESS = mix(0.05, 0.5, foam);
	SPECULAR = mix(0.5, 0.24, trees);
	float graze = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALPHA = smoothstep(1.03, 0.97, side) * clamp(max(mix(0.28, 0.72, deep) + graze * 0.5, foam), 0.0, 0.97);
}"""
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("grain", Mats.texture("boue_hauteur"))
	m.render_priority = -1    # les gerbes se dessinent par-dessus
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	# Galets dans le lit et sur les berges.
	var bed: Callable = func() -> Vector2:
		var x: float = rng.randf_range(-75.0, 75.0)
		return Vector2(x, river_z(x) + rng.randf_range(-1.25, 1.25) * SHORE)
	for name: String in ["rocher", "rocher_b"]:
		_strew(Nature.model(name), 16, bed, 0.25, 0.5, rng)
	for k in 3:
		_strew(Nature.pebble(rng), 330, bed, 0.035, 0.15, rng, Color(0.55, 0.50, 0.44), Color(0.95, 0.92, 0.88))
	# Joncs : touffes hautes au ras de l'eau, par bouquets, jamais sur le chemin.
	var clump: Vector2 = Vector2.ZERO
	var reeds: Array[Vector2] = []
	while reeds.size() < 900:
		if reeds.size() % 30 == 0 or clump == Vector2.ZERO:
			var x: float = rng.randf_range(-95.0, 95.0)
			clump = Vector2(x, river_z(x) + (1.0 if rng.randf() < 0.5 else -1.0) * SHORE * rng.randf_range(1.0, 1.2))
			if absf(clump.x - path_x(clump.y)) < 6.0:
				clump = Vector2.ZERO
				continue
		reeds.append(clump + Vector2(rng.randfn() * 1.6, rng.randfn() * 0.5))
	var k: Array[int] = [0]
	_strew(Nature.tuft(rng, 14, 0.30), reeds.size(), func() -> Vector2:
		k[0] += 1
		return reeds[k[0] - 1], 0.85, 1.35, rng)
	# Pont emporté par une crue, en amont.
	var z: float = river_z(-50.0)
	_put("pont", Vector2(-50.0, z - SHORE * 0.9), PI / 2.0).rotation.x = 0.0
	for x: float in [-30.0, 0.0, 30.0]:
		Sfx.spot(self, "stream", Vector3(x, 0.3, river_z(x)), -6.0, 34.0, true)


func _strew(mesh: Mesh, count: int, where: Callable, low: float, high: float, rng: RandomNumberGenerator, dark := Color.WHITE, pale := Color.WHITE) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = dark != pale
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		var at: Vector2 = where.call()
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(low, high)), Vector3(at.x, height(at.x, at.y) - 0.02, at.y)))
		if mm.use_colors:
			mm.set_instance_color(i, dark.lerp(pale, rng.randf()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Avant-poste orc au bord du champ : la salle du clan, le fourneau, des huttes derrière un bout de rempart.
func _outpost(at: Vector3) -> void:
	for h: Array in [["salle_echine_loin", 1.0, 3.0, 1.0], ["tour_fourneau_loin", -13.5, 13.0, PI], ["hutte_cornue_loin", 11.5, 2.0, -2.6], ["hutte_cornue_loin", -9.5, 2.5, 2.9], ["hutte_cornue_loin", 14.0, 11.5, -2.2],
			["rempart_os_loin", -6.6, -6.4, PI], ["rempart_os_loin", -4.0, -6.9, PI - 0.1], ["rempart_os_loin", 6.0, -6.6, PI + 0.1], ["rempart_os_loin", 8.6, -6.0, PI + 0.2],
			["foyer", 2.5, -5.0, 0.0], ["bois", 12.0, -2.5, 1.2], ["tonneau", 6.0, -3.5, 0.0], ["sapin_a", 20.0, 9.0, 0.4], ["sapin_b", -3.0, 15.0, 2.0]]:
		_put(h[0], Vector2(at.x + h[1], at.z + h[2]), h[3])
	_smoke(self, Vector3(at.x + 2.5, height(at.x + 2.5, at.z - 5.0) + 1.2, at.z - 5.0), 0.7)


## Un essart elfe au bord du champ : l'arbre-cœur, la halle et trois maisons-bourgeons.
func _grovestead(at: Vector3) -> void:
	for h: Array in [["arbre_coeur_loin", 4.0, 15.0, PI], ["halle_feuille_loin", 15.0, 3.0, -1.0], ["maison_bourgeon_loin", -8.0, 4.0, 2.9], ["maison_bourgeon_loin", -15.0, 12.0, 2.6], ["maison_bourgeon_loin", 4.0, 0.0, -2.9],
			["arbre_argent", -2.0, 8.0, 0.4], ["arbre_argent", 22.0, 12.0, 2.0], ["arbre_argent", -20.0, 5.0, 3.0], ["arbre_argent", 10.0, -3.0, 1.0], ["lampe_fleur", -3.0, -2.0, PI], ["lampe_fleur", 9.0, -1.5, PI], ["source_elfe", -2.0, 3.0, 0.0]]:
		_put(h[0], Vector2(at.x + h[1], at.z + h[2]), h[3])


## Une fonderie naine au bord du champ : le Grand Bourdon, la halle aux orgues et trois maisons-cloches.
func _foundry(at: Vector3) -> void:
	for h: Array in [["grand_bourdon_loin", 3.0, 17.0, PI], ["halle_orgue_loin", 15.0, 3.0, -1.0], ["maison_cloche_loin", -8.5, 4.0, 2.9], ["maison_cloche_loin", -16.0, 12.0, 2.6], ["maison_cloche_loin", 3.5, 0.0, -2.9],
			["orgues", -2.5, 9.0, 0.4], ["orgues", 24.0, 12.0, 2.0], ["orgues", -22.0, 4.0, 3.0], ["sapin_a", 11.0, 12.0, 1.0], ["sapin_b", -11.0, 15.0, 2.0], ["lampe_creuset", -3.0, -2.5, PI], ["lampe_creuset", 9.0, -2.0, PI], ["source_nain", -2.5, 3.0, 0.0]]:
		_put(h[0], Vector2(at.x + h[1], at.z + h[2]), h[3])
	_smoke(self, Vector3(at.x + 3.0, height(at.x + 3.0, at.z + 17.0) + 10.5, at.z + 20.0), 0.9)
	_smoke(self, Vector3(at.x - 8.5, height(at.x - 8.5, at.z + 4.0) + 5.0, at.z + 7.4), 0.4)


## Un bourg gnome au bord du champ : le Grand Nautile, la tour-vis, trois coquilles habitées.
func _shells(at: Vector3) -> void:
	for h: Array in [["grand_nautile_loin", 2.0, 15.0, PI], ["tour_vis_loin", 15.0, 6.0, -2.4], ["maison_volute_b_loin", -9.5, 4.0, 2.5], ["maison_toupie_loin", -17.0, 11.0, 2.6], ["maison_volute_loin", 4.5, 0.0, -2.5],
			["coquille_vide_loin", -2.5, 8.0, 0.4], ["coquille_vide_loin", 23.0, 11.0, 2.0], ["mat_moulinet", -4.0, -2.0, 3.0], ["mat_moulinet", 10.0, -1.0, 3.3], ["chene_a", 22.0, 18.0, 1.0], ["chene_b", -13.0, 18.0, 2.0], ["lampe_bocal", -2.0, -2.5, PI], ["lampe_bocal", 8.0, -2.5, PI], ["source_gnome", -2.5, 3.0, 0.0]]:
		_put(h[0], Vector2(at.x + h[1], at.z + h[2]), h[3])
	_smoke(self, Vector3(at.x - 9.5, height(at.x - 9.5, at.z + 4.0) + 8.7, at.z + 5.5), 0.4)


## Un quartier de Mille-Veilles au bord du champ : la Mère-Veille, le long cierge, trois maisons de cire.
func _vigil(at: Vector3) -> void:
	for h: Array in [["mere_veille_loin", 3.0, 17.0, PI], ["tour_cierge_loin", 15.5, 6.0, -2.4], ["maison_cierge_loin", -9.5, 4.0, 2.7], ["maison_torse_loin", -17.0, 11.0, 2.6], ["maison_eteinte_loin", 4.5, 0.5, -2.7],
			["arbre_bougies", -3.0, 8.0, 0.4], ["arbre_bougies_loin", 23.0, 11.0, 2.0], ["arbre_bougies_loin", -22.0, 5.0, 3.0], ["arbre_bougies", 11.0, -1.0, 1.0], ["tas_bougies", -4.5, -2.0, 3.0], ["cercueil", 8.0, -1.0, 2.9], ["lampe_veille", -2.0, -2.5, PI], ["lampe_veille", 8.5, -3.0, PI], ["bassin_veille", -2.5, 3.0, 0.0]]:
		_put(h[0], Vector2(at.x + h[1], at.z + h[2]), h[3])


## Hautes-Jarres au bord du champ : le Grand Four qui fume et quelques jarres.
func _pottery(at: Vector3) -> void:
	for h: Array in [["grand_four_loin", 3.0, 17.0, PI], ["tour_pots_loin", 15.5, 6.0, -2.4], ["maison_jarre", -9.5, 4.0, 2.7], ["maison_jarre_b_loin", -17.0, 11.0, 2.6], ["maison_couchee", 5.0, 1.0, -2.7], ["maison_bol_loin", 24.0, 13.0, -2.5],
			["pile_pots", -3.0, 7.0, 0.4], ["pile_pots", 11.0, -1.0, 1.0], ["sechoir_jarres", -4.5, -2.0, 3.0], ["tour_potier", 8.6, -1.6, 2.9], ["lampe_percee", -2.0, -2.5, PI], ["lampe_percee", 8.5, -3.6, PI], ["bassin_jarre", -2.5, 2.4, 0.0]]:
		_put(h[0], Vector2(at.x + h[1], at.z + h[2]), h[3])
	_smoke(self, Vector3(at.x + 3.0, height(at.x + 3.0, at.z + 21.0) + 11.4, at.z + 21.2))


## Pont-Goulu au bord du champ : le pont qui regarde, la vigie, trois bateaux où l'on dort.
func _tollhouse(at: Vector3) -> void:
	for h: Array in [["grand_pont_loin", 3.0, 17.0, PI], ["tour_vigie_loin", 17.0, 5.0, -2.4], ["maison_coque", -9.5, 3.0, 2.7], ["maison_champi_loin", -18.0, 10.0, 2.6], ["maison_debout", 5.0, 1.0, -2.7], ["maison_double_loin", 25.0, 14.0, -2.5],
			["bosquet_champi", -2.5, 7.5, 0.4], ["bosquet_champi", 11.5, 1.0, 1.0], ["sechoir_poisson", -3.5, -2.0, 3.0], ["butin_peage", 9.0, -2.6, 2.9], ["lampe_champi", -1.0, -2.5, PI], ["lampe_champi", 8.0, -4.0, PI], ["borne_ancre", 0.5, 2.0, PI]]:
		_put(h[0], Vector2(at.x + h[1], at.z + h[2]), h[3])


## Hameau au bord du champ : les maisons du village, leurs clos et leurs arbres.
func _farm(at: Vector3) -> void:
	for h: Array in [["maison_b", 0.0, 0.0, -2.6], ["grange", 15.0, 6.0, -1.9], ["maison_c", -12.5, 7.0, -3.4], ["maison_a_loin", 3.0, 15.0, -2.9], ["maison_d_loin", -17.0, 17.0, -2.4], ["clocher_loin", 13.0, 24.0, -2.9],
			["foin", -6.5, -6.0, 0.0], ["foin", -3.2, -7.5, 1.0], ["foin", 8.0, -5.5, 2.0], ["charrette", 5.5, -4.8, 0.7], ["bois", -8.5, 1.0, 1.2],
			["cloture", -9.0, -4.0, 0.2], ["cloture", -11.6, -3.6, 0.1], ["cloture", 11.0, -3.5, -0.2], ["cloture", 13.6, -3.1, -0.1],
			["chene_a", 9.0, 9.0, 0.4], ["chene_b", -6.0, 11.0, 2.0], ["chene_a", 22.0, 10.0, 3.0], ["buisson_a", -9.5, -1.5, 0.0], ["buisson_b", 10.5, -1.0, 0.0]]:
		_put(h[0], Vector2(at.x + h[1], at.z + h[2]), h[3])
	_smoke(self, Vector3(at.x, height(at.x, at.z) + 6.0, at.z) + Basis(Vector3.UP, -2.6) * Vector3(1.6, 0, 0.2))


## Grand ouvrage livré en quartiers (tools/build_village.py, « cut »).
func _pieces(model: String) -> void:
	var k: int = 0
	while ResourceLoader.exists("res://assets/nature/%s_%d.glb" % [model, k]):
		_put("%s_%d" % [model, k], FORT, PI).position.y = 0.0
		k += 1


func _put(model: String, at: Vector2, turn: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = Nature.model(model)
	# Posé sur le point le plus bas de son emprise : rien ne flotte dans une pente.
	var low: float = height(at.x, at.y)
	var reach: float = 2.5 if model.begins_with("maison") or model.begins_with("arbre_coeur") or model.begins_with("halle_") or model.begins_with("grand_") or model.begins_with("portail") or model == "grange" or model == "moulin" or model.begins_with("clocher") or model.begins_with("salle_") or model.begins_with("arche") or model.begins_with("carcasse") else 1.5 if model.begins_with("monolithe") or model.begins_with("tour_") or model.begins_with("hutte") else 0.0
	for k in 4:
		var p: Vector2 = at + Vector2.from_angle(k * PI / 2.0) * reach
		low = minf(low, height(p.x, p.y))
	node.position = Vector3(at.x, low - 0.04, at.y)
	node.rotation.y = turn
	add_child(node)
	Flames.light(model, node)
	Shard.hang(model, node, model == "monolithe" and hour in ["nuit", "soir"])
	Vane.hang(model, node)
	return node


## Fumée de la cheminée, poussée par le vent.
static var _puff_image: ImageTexture


## Une bouffée de fumée : boule de bruit aux bords effilochés.
static func _puff() -> ImageTexture:
	if _puff_image != null:
		return _puff_image
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.03
	noise.fractal_octaves = 4
	var img := Image.create(96, 96, true, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var r: float = Vector2(x - 47.5, y - 47.5).length() / 48.0
			var n: float = noise.get_noise_2d(x, y) * 0.5 + 0.5
			var a: float = smoothstep(1.0, 0.0, r) * smoothstep(0.25, 0.75, n + 0.35 * (1.0 - r))
			var g: float = lerpf(0.50, 0.70, n)
			img.set_pixel(x, y, Color(g, g * 0.98, g * 0.95, a * 0.34))
	img.generate_mipmaps()
	_puff_image = ImageTexture.create_from_image(img)
	return _puff_image


static func _smoke(parent: Node3D, at: Vector3, size: float = 1.0) -> void:
	var p := CPUParticles3D.new()
	p.amount = 40
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 0.7 * size
	p.initial_velocity_max = 1.0 * size
	p.gravity = Vector3(0.22, 0.03, 0.08) * size
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.25))
	grow.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = grow
	var quad := QuadMesh.new()
	quad.size = Vector2(3.2, 3.2) * size
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _puff()
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 1.5
	quad.material = m
	p.mesh = quad
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.08, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -9.0
	p.angular_velocity_max = 9.0
	p.color_ramp = fade
	p.position = at
	parent.add_child(p)


func _mill(at: Vector3) -> void:
	var tower: MeshInstance3D = _put("moulin", Vector2(at.x, at.z), PI - 0.5)
	_sails = MeshInstance3D.new()
	(_sails as MeshInstance3D).mesh = Nature.model("moulin_ailes")
	_sails.position = Vector3(0, 8.65, 2.85)
	tower.add_child(_sails)


func _process(delta: float) -> void:
	if not _leaves.is_empty():
		_gate(delta)
		_move_ram()
		if walls != null:
			_move_ladders(delta)
	if _sails != null:
		_sails.rotation.z += delta * 0.5
