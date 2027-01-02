class_name MapScene
extends Node3D
## La vallée en relief : terrain, rivière, forêts, villages, chemins, et les troupes qui marchent dessus.
## Une unité de la carte vaut 0,1 m ici. Les modèles sont volontairement grossis, comme sur un plateau.

const K: float = 0.1
const EDGE: float = 46.0                ## terrain visible au-delà des bords
const MAN: float = 1.65

static var rider: String = "Joueur"   ## le joueur de cet ordinateur
static var coat: int = -1              ## robe du cheval du joueur, -1 : la monture de son peuple
static var loadout: String = ""         ## arme et apparence du joueur, pour son pion
var camera: Camera3D
var campaign: Campaign
var zoom: float = 46.0
var pan := Vector2.ZERO                 ## décalage de la caméra choisi à la souris
var _w: float
var _h: float
var _noise := FastNoiseLite.new()
var _roads: Array = []
var _places: Array[Vector2] = []
var _troop: Node3D
var _bands: Dictionary = {}             ## numéro de bande -> pion
var _focus := Vector2.INF


func build(c: Campaign) -> void:
	campaign = c
	_w = float(c.rules["map"][0]) * K
	_h = float(c.rules["map"][1]) * K
	_noise.seed = 5
	_noise.frequency = 0.017
	_noise.fractal_octaves = 4
	for p: Dictionary in c.rules["places"]:
		_places.append(Vector2(p["at"][0], p["at"][1]) * K)
	for r: Array in c.rules["roads"]:
		_roads.append([_places[r[0]], _places[r[1]]])
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	Arena.add_sky(self, rng, 130.0, 0.0022, Arena.VALLEY)
	_terrain()
	_water()
	_forest(rng)
	_settle(rng)
	_countryside(rng)
	_crops(rng)
	_lamps()
	_clouds()
	_birds(rng)
	camera = Camera3D.new()
	camera.fov = 38.0
	camera.near = 1.0
	camera.far = 500.0
	add_child(camera)
	_troop = _pawn(c.army, true)
	follow(1.0)


static func river(x: float) -> float:
	return Campaign.river(x / K) * K


func height(x: float, z: float) -> float:
	var out: float = maxf(maxf(-x, x - _w), maxf(-z, z - _h))
	var p := Vector2(x, z)
	var h: float = (_noise.get_noise_2d(x, z) + 0.18) * 6.5
	h = maxf(h, 0.0) + _noise.get_noise_2d(x * 4.0, z * 4.0) * 0.5
	# Plat autour des villages, doux le long des chemins.
	var calm: float = 1.0
	for v in _places:
		calm = minf(calm, smoothstep(3.0, 10.0, p.distance_to(v)))
	for r: Array in _roads:
		calm = minf(calm, 0.25 + 0.75 * smoothstep(0.8, 6.0, p.distance_to(Geometry2D.get_closest_point_to_segment(p, r[0], r[1]))))
	var bank: float = absf(z - river(x))
	h = h * calm * (0.12 + 0.88 * smoothstep(3.0, 15.0, bank)) + 0.5
	# Montagnes tout autour de la vallée.
	h += smoothstep(-6.0, 34.0, out) * (11.0 + 15.0 * absf(_noise.get_noise_2d(x * 1.3 + 90.0, z * 1.3)))
	# La rivière sort des montagnes par une gorge.
	return lerpf(-0.9, h, smoothstep(0.7, 4.2, bank))


## Ce qui fait onduler les parcelles : le même calcul pour le dessin du sol et pour les haies.
func _warp(p: Vector2) -> float:
	return _noise.get_noise_2d(p.x * 2.6 + 90.0, p.y * 2.6) * 0.30


## Des champs autour des villages de la vallée, pas du fort ni du camp des orcs.
func _farmed(i: int) -> bool:
	var p: Dictionary = campaign.rules["places"][i]
	return p["kind"] == "village" and not p.has("folk")


func _terrain() -> void:
	var step: float = 1.0
	var nx: int = int((_w + EDGE * 2.0) / step) + 1
	var nz: int = int((_h + EDGE * 2.0) / step) + 1
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var tall := PackedFloat32Array()
	for iz in nz:
		for ix in nx:
			tall.append(height(ix * step - EDGE, iz * step - EDGE))
	for iz in nz:
		for ix in nx:
			var q: int = iz * nx + ix
			v.append(Vector3(ix * step - EDGE, tall[q], iz * step - EDGE))
			uv.append(Vector2(_warp(Vector2(v[q].x, v[q].z)), 0.0))
			var l: float = tall[q - 1] if ix > 0 else tall[q]
			var r: float = tall[q + 1] if ix < nx - 1 else tall[q]
			var u: float = tall[q - nx] if iz > 0 else tall[q]
			var d: float = tall[q + nx] if iz < nz - 1 else tall[q]
			n.append(Vector3(l - r, 2.0 * step, u - d).normalized())
			if ix < nx - 1 and iz < nz - 1:
				idx.append_array(PackedInt32Array([q, q + 1, q + nx + 1, q, q + nx + 1, q + nx]))
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform sampler2D grass_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D blot : filter_linear_mipmap, repeat_enable;
uniform vec4 roads[24];
uniform int road_count;
uniform vec3 places[16];   // z : 1 si des champs l'entourent
uniform int place_count;
varying vec3 w;
varying vec3 up;
void vertex() { w = VERTEX; up = NORMAL; }
void fragment() {
	vec2 p = w.xz;
	float big = texture(blot, p * 0.009).r;
	float mid = texture(blot, p * 0.045).r;
	float small = texture(blot, p * 0.31).r;
	float close = smoothstep(75.0, 30.0, length(VERTEX));
	float grain = mix(dot(texture(grass_c, p / 3.1).rgb, vec3(0.33)), dot(texture(grass_c, p.yx / 1.3).rgb, vec3(0.33)), 0.5 * close);
	vec3 col = mix(vec3(0.070, 0.098, 0.028), vec3(0.165, 0.155, 0.055), smoothstep(0.35, 0.7, big * 0.5 + mid * 0.5));
	// Landes rousses et prés plus gras, par grandes taches.
	col = mix(col, vec3(0.150, 0.095, 0.070), smoothstep(0.56, 0.70, texture(blot, p * 0.021 + 0.3).r) * 0.55);
	col *= 0.50 + 1.7 * grain + 0.35 * (small - 0.5);
	// Champs en lanières autour des villages.
	float near = 1e3, tilled = 1e3;
	for (int i = 0; i < place_count; i++) {
		float d = distance(p, places[i].xy);
		near = min(near, d);
		if (places[i].z > 0.5) tilled = min(tilled, d);
	}
	float farm = smoothstep(12.5, 10.5, tilled + UV.x * 22.0);
	vec2 cell = vec2(p.x * 0.80 + p.y * 0.60, p.y * 0.80 - p.x * 0.60) / vec2(3.6, 2.1) + UV.x;
	float id = fract(dot(floor(cell), vec2(0.754878, 0.569840)) + 0.5);   // même calcul que _crops()
	float rows = 0.5 + 0.5 * sin(cell.y * 6.2832 * 7.0);
	vec2 rim = abs(fract(cell) - 0.5);
	vec3 crop = id > 0.62 ? mix(vec3(0.33, 0.24, 0.09), vec3(0.25, 0.18, 0.07), rows) : (id > 0.38 ? mix(vec3(0.13, 0.085, 0.05), vec3(0.085, 0.056, 0.034), rows) : mix(vec3(0.085, 0.13, 0.03), vec3(0.06, 0.10, 0.024), rows));
	crop = mix(crop, vec3(0.045, 0.065, 0.02), smoothstep(0.43, 0.48, max(rim.x, rim.y)));
	col = mix(col, crop * (0.8 + 0.4 * small), farm * step(0.16, id));
	// Chemins de terre battue.
	float road = 1e3;
	for (int i = 0; i < road_count; i++) {
		vec2 a = roads[i].xy, b = roads[i].zw - roads[i].xy;
		float t = clamp(dot(p - a, b) / dot(b, b), 0.0, 1.0);
		vec2 o = p - a - b * t;
		road = min(road, abs(dot(o, normalize(vec2(-b.y, b.x))) + sin(t * length(b) * 0.55 + float(i)) * 0.55 * smoothstep(0.0, 0.1, t) * smoothstep(1.0, 0.9, t)) + max(0.0, length(o) - 1.4));
	}
	float beaten = max(smoothstep(0.42, 0.20, road + (small - 0.5) * 0.18), smoothstep(2.3, 1.2, near + (small - 0.5) * 1.6));
	col = mix(col, vec3(0.26, 0.19, 0.115) * (0.75 + 0.5 * small), beaten);
	// Roche sur les pentes et les sommets, neige tout en haut.
	float slope = 1.0 - normalize(up).y;
	float stone = smoothstep(0.16, 0.34, slope + (small - 0.5) * 0.12 + max(0.0, w.y - 12.0) * 0.012);
	vec3 rock = texture(rock_c, vec2(p.x + p.y * 0.4, w.y * 1.3 + p.y * 0.5) / 5.0).rgb * vec3(0.85, 0.82, 0.80);
	rock = mix(vec3(dot(rock, vec3(0.33))), rock, 0.25) * vec3(1.0, 0.97, 0.92);
	col = mix(col, rock, stone);
	col = mix(col, vec3(0.78, 0.80, 0.84), smoothstep(17.5, 20.0, w.y + (small - 0.5) * 5.0) * smoothstep(0.55, 0.30, slope));
	// Rives : galets puis vase.
	col = mix(col, vec3(0.17, 0.145, 0.10) * (0.5 + 1.0 * small), smoothstep(0.24, 0.0, w.y + (mid - 0.5) * 0.25));
	ALBEDO = col;
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), texture(rock_n, p / 5.0).rgb, 0.35 + 0.65 * stone);
	TANGENT = normalize((VIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	BINORMAL = normalize((VIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}"""
	var m := ShaderMaterial.new()
	m.shader = shader
	var soft := FastNoiseLite.new()
	soft.frequency = 0.016
	soft.fractal_octaves = 4
	var blot := NoiseTexture2D.new()
	blot.noise = soft
	blot.seamless = true
	blot.width = 256
	blot.height = 256
	m.set_shader_parameter("blot", blot)
	m.set_shader_parameter("grass_c", Mats.texture("herbe_couleur"))
	m.set_shader_parameter("rock_c", Mats.texture("roche_couleur"))
	m.set_shader_parameter("rock_n", Mats.texture("roche_relief"))
	var lines: Array[Vector4] = []
	for r: Array in _roads:
		lines.append(Vector4(r[0].x, r[0].y, r[1].x, r[1].y))
	m.set_shader_parameter("road_count", lines.size())
	while lines.size() < 24:
		lines.append(Vector4.ZERO)
	m.set_shader_parameter("roads", lines)
	var spots: Array[Vector3] = []
	for i in _places.size():
		spots.append(Vector3(_places[i].x, _places[i].y, 1.0 if _farmed(i) else 0.0))
	m.set_shader_parameter("place_count", spots.size())
	while spots.size() < 16:
		spots.append(Vector3.ZERO)
	m.set_shader_parameter("places", spots)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = m
	node.layers = 3
	add_child(node)


func _water() -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var count: int = 260
	for i in count:
		var x: float = lerpf(-EDGE, _w + EDGE, i / float(count - 1))
		for s: float in [-3.4, 3.4]:
			v.append(Vector3(x, 0.0, river(x) + s))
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
uniform sampler2D blot : filter_linear_mipmap, repeat_enable;
varying vec3 w;
void vertex() { w = VERTEX; NORMAL = vec3(0.0, 1.0, 0.0); }
float wave(vec2 p) { return texture(blot, p * 0.11 + vec2(-TIME * 0.035, 0.0)).r + 0.6 * texture(blot, p * 0.27 + vec2(-TIME * 0.06, TIME * 0.01)).r; }
void fragment() {
	vec2 p = w.xz;
	float e = 0.12;
	vec3 n = normalize(vec3(wave(p) - wave(p + vec2(e, 0.0)), 0.75, wave(p) - wave(p + vec2(0.0, e))));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float side = abs(UV.y) / 3.4;
	float foam = smoothstep(0.60, 0.72, side + (wave(p * 2.0) - 0.8) * 0.35);
	ALBEDO = mix(mix(vec3(0.018, 0.050, 0.055), vec3(0.05, 0.095, 0.075), side), vec3(0.35, 0.40, 0.38), foam * 0.12);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}"""
	var m := ShaderMaterial.new()
	m.shader = shader
	var soft := FastNoiseLite.new()
	soft.frequency = 0.03
	var blot := NoiseTexture2D.new()
	blot.noise = soft
	blot.seamless = true
	blot.width = 256
	blot.height = 256
	m.set_shader_parameter("blot", blot)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Distance au chemin le plus proche.
func _road_gap(p: Vector2) -> float:
	var d: float = 1e3
	for r: Array in _roads:
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, r[0], r[1])))
	return d


func _forest(rng: RandomNumberGenerator) -> void:
	var spots: Array = [[], [], []]
	for i in 26000:
		var p := Vector2(rng.randf_range(-EDGE + 2.0, _w + EDGE - 2.0), rng.randf_range(-EDGE + 2.0, _h + EDGE - 2.0))
		var dense: float = Campaign.woods(p / K)
		if dense < rng.randf_range(0.02, 0.24) and rng.randf() > 0.012:
			continue
		if absf(p.y - river(p.x)) < 3.6 or _road_gap(p) < 1.5:
			continue
		var close: bool = false
		for v in _places:
			close = close or p.distance_to(v) < (9.5 if dense < 0.3 else 8.0)
		var h: float = height(p.x, p.y)
		if close or h > 15.0:
			continue
		var kind: int = 2 if h + rng.randfn() * 1.6 > 5.2 else (1 if rng.randf() < 0.35 else 0)
		spots[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.15, 0.27)), Vector3(p.x, h - 0.05, p.y)))
	for kind in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Nature.model(["mini_chene", "mini_hetre", "mini_sapin"][kind])
		mm.instance_count = spots[kind].size()
		for i in spots[kind].size():
			mm.set_instance_transform(i, spots[kind][i])
			var cell := Vector2i((Vector2(spots[kind][i].origin.x, spots[kind][i].origin.z) / 4.0).floor())
			if not _trees.has(cell):
				_trees[cell] = []
			_trees[cell].append([mm, i, spots[kind][i], 1.0])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		add_child(node)


var _trees: Dictionary = {}    ## arbres par carrés de 4 m : [multimesh, rang, place, taille]
var _low: Array = []           ## ceux qui s'effacent en ce moment


## Les arbres qui cachent la troupe se font tout petits, puis reprennent leur taille derrière elle.
func _clear_view(at: Vector2, delta: float) -> void:
	var c := Vector2i((at / 4.0).floor())
	for x in range(c.x - 1, c.x + 2):
		for y in range(c.y - 1, c.y + 2):
			for tree: Array in _trees.get(Vector2i(x, y), []):
				if _hides(tree, at) and not tree in _low:
					_low.append(tree)
	for tree: Array in _low.duplicate():
		var want: float = 0.28 if _hides(tree, at) else 1.0
		tree[3] = move_toward(tree[3], want, delta * 2.5)
		(tree[0] as MultiMesh).set_instance_transform(tree[1], (tree[2] as Transform3D).scaled_local(Vector3.ONE * float(tree[3])))
		if want == 1.0 and tree[3] == 1.0:
			_low.erase(tree)


## Autour des figurines, et plus loin du côté de l'œil.
func _hides(tree: Array, at: Vector2) -> bool:
	var d := Vector2((tree[2] as Transform3D).origin.x, (tree[2] as Transform3D).origin.z) - at
	return absf(d.x) < 2.3 and d.y > -2.6 and d.y < 3.6


func _put(model: String, at: Vector2, turn: float, size: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = Nature.model(model)
	node.position = Vector3(at.x, height(at.x, at.y) - 0.03, at.y)
	node.rotation.y = turn
	node.scale = Vector3.ONE * size
	add_child(node)
	Flames.light(model, node)
	Shard.hang(model, node, false)
	Vane.hang(model, node)
	return node


## Le camp des orcs : huttes en rond derrière leur palissade.
func _camp(at: Vector2) -> void:
	_put("salle_echine_loin", at + Vector2(-2.3, -1.7), 0.6, 0.25)
	_put("tour_fourneau_loin", at + Vector2(2.2, -6.9), 0.0, 0.30)
	for k in 5:
		var a: float = 0.1 + k * 0.95
		var spot: Vector2 = at + Vector2(cos(a), sin(a)) * 3.1
		_put("hutte_cornue_loin", spot, atan2(at.x - spot.x, at.y - spot.y), 0.33)
	_put("foyer", at, 0.0, 0.5)
	Battlefield._smoke(self, Vector3(at.x, height(at.x, at.y) + 0.6, at.y), 0.3)
	_put("mat_crane_loin", at + Vector2(1.5, 0.9), 0.4, 0.55)
	_put("mat_crane_loin", at + Vector2(-1.6, 1.1), -0.3, 0.55)
	for k in 22:
		var a: float = PI * 0.5 + 0.30 + (TAU - 0.60) * k / 21.0
		_put("rempart_os_loin", at + Vector2(cos(a), sin(a)) * 5.2, PI * 0.5 - a, 0.56)
	_put("porte_gueule_loin", at + Vector2(0, 5.2), 0.0, 0.5)


## Ramelune : l'arbre-cœur dépasse la forêt, les maisons-bourgeons autour de la source.
func _glade(at: Vector2) -> void:
	_put("arbre_coeur_loin", at + Vector2(0.2, -2.6), 0.0, 0.34)
	_put("halle_feuille_loin", at + Vector2(3.1, -0.4), 2.7, 0.27)
	for a: float in [0.45, 2.3, 3.0, 3.75]:
		var spot: Vector2 = at + Vector2(cos(a), sin(a)) * 3.3
		_built.append(spot)
		_put("maison_bourgeon_loin", spot, atan2(at.x - spot.x, at.y - spot.y), 0.29)
	_put("source_elfe", at, 0.0, 0.5)
	_put("portail_tresse_loin", at + Vector2(0.0, 4.4), 0.0, 0.40)
	for k in 9:
		var a: float = PI * 0.5 + 0.55 + (TAU - 1.1) * k / 8.0
		_put("arbre_argent_loin", at + Vector2(cos(a), sin(a)) * (5.2 + 0.5 * (k % 2)), a * 3.0, 0.30)
	for k in 15:
		var a: float = k * 2.4
		var spot: Vector2 = at + Vector2(cos(a), sin(a)) * (7.0 + fmod(k * 1.7, 2.4))
		if _road_gap(spot) > 0.9:
			_put("arbre_argent_loin", spot, a, 0.24 + 0.05 * (k % 3))
	for s: float in [-1.0, 1.0]:
		_put("lampe_fleur_loin", at + Vector2(s * 1.5, 2.2), -s * 1.2, 0.55)


## Sonnebraise : le Grand Bourdon entre ses falaises d'orgues, les maisons-cloches autour de la fontaine chaude.
func _foundry(at: Vector2) -> void:
	_put("grand_bourdon_loin", at + Vector2(0.0, -3.4), 0.0, 0.34)
	_put("halle_orgue_loin", at + Vector2(3.5, -0.3), 2.7, 0.27)
	for a: float in [0.55, 2.3, 3.0, 3.75]:
		var spot: Vector2 = at + Vector2(cos(a), sin(a)) * 3.4
		_built.append(spot)
		_put("maison_cloche_loin", spot, atan2(at.x - spot.x, at.y - spot.y), 0.27)
		Battlefield._smoke(self, Vector3(spot.x, height(spot.x, spot.y) + 1.5, spot.y), 0.18)
	_built.append(at + Vector2(0.0, -3.4))
	_put("source_nain", at, 0.0, 0.5)
	_put("porte_torque_loin", at + Vector2(0.0, 4.4), 0.0, 0.38)
	for k in 9:
		var a: float = k * 2.4 + 0.4
		var spot: Vector2 = at + Vector2(cos(a), sin(a)) * (6.0 + fmod(k * 1.7, 2.0))
		if _road_gap(spot) > 1.0:
			_built.append(spot)
			_put("orgues_loin", spot, a, 0.26 + 0.07 * (k % 3))
	for s: float in [-1.0, 1.0]:
		_put("lampe_creuset_loin", at + Vector2(s * 1.5, 2.2), -s * 1.2, 0.55)
	Battlefield._smoke(self, Vector3(at.x, height(at.x, at.y - 3.4) + 3.6, at.y - 4.4), 0.35)


## Tournecoque : le Grand Nautile et la tour-vis, des coquilles habitées tout autour de la fontaine.
func _shells(at: Vector2) -> void:
	_put("grand_nautile_loin", at + Vector2(-0.2, -3.6), 0.0, 0.36)
	_put("tour_vis_loin", at + Vector2(3.5, -1.7), 0.5, 0.36)
	_built.append_array([at + Vector2(0.0, -3.6), at + Vector2(3.5, -1.7)])
	var kinds: Array[String] = ["maison_volute_b_loin", "maison_volute_loin", "maison_toupie_loin", "maison_volute_c_loin"]
	for i in 4:
		var a: float = [0.55, 2.3, 3.0, 3.75][i]
		var spot: Vector2 = at + Vector2(cos(a), sin(a)) * 3.5
		_built.append(spot)
		_put(kinds[i], spot, atan2(at.x - spot.x, at.y - spot.y) + 0.5, 0.30)
		Battlefield._smoke(self, Vector3(spot.x, height(spot.x, spot.y) + 2.4, spot.y), 0.14)
	_put("source_gnome", at, 0.0, 0.5)
	_put("porte_cornes_loin", at + Vector2(0.0, 4.4), 0.0, 0.40)
	for k in 7:
		var a: float = k * 2.4 + 0.4
		var spot: Vector2 = at + Vector2(cos(a), sin(a)) * (6.0 + fmod(k * 1.7, 2.0))
		if _road_gap(spot) > 1.0:
			_built.append(spot)
			if k % 2 == 0:
				_put("coquille_vide_loin", spot, a, 0.40)
			else:
				_put("mat_moulinet", spot, 0.0, 0.62)
	for s: float in [-1.0, 1.0]:
		_put("lampe_bocal_loin", at + Vector2(s * 1.5, 2.2), -s * 1.2, 0.55)


## Mille-Veilles : la Mère-Veille et le long cierge, des maisons de cire autour de la vasque, des arbres morts pleins de bougies.
func _vigil(at: Vector2) -> void:
	_put("mere_veille_loin", at + Vector2(0.0, -3.5), 0.0, 0.34)
	_put("tour_cierge_loin", at + Vector2(3.5, -1.9), 0.5, 0.36)
	_built.append_array([at + Vector2(0.0, -3.5), at + Vector2(3.5, -1.9)])
	var kinds: Array[String] = ["maison_cierge_loin", "maison_torse_loin", "maison_eteinte_loin", "maison_cierge_b_loin"]
	for i in 4:
		var a: float = [0.55, 2.3, 3.0, 3.75][i]
		var spot: Vector2 = at + Vector2(cos(a), sin(a)) * 3.5
		_built.append(spot)
		_put(kinds[i], spot, atan2(at.x - spot.x, at.y - spot.y), 0.31)
	_put("bassin_veille", at, 0.0, 0.5)
	_put("porte_mains_loin", at + Vector2(0.0, 4.4), 0.0, 0.36)
	for k in 8:
		var a: float = k * 2.4 + 0.4
		var spot: Vector2 = at + Vector2(cos(a), sin(a)) * (6.0 + fmod(k * 1.7, 2.0))
		if _road_gap(spot) > 1.0:
			_built.append(spot)
			_put("arbre_bougies_loin" if k % 3 != 2 else "tas_bougies_loin", spot, a, 0.42 if k % 3 != 2 else 0.6)
	for s: float in [-1.0, 1.0]:
		_put("lampe_veille_loin", at + Vector2(s * 1.5, 2.2), -s * 1.2, 0.55)
	var glow := OmniLight3D.new()
	glow.light_color = Color("8f8cff")
	glow.light_energy = 2.2
	glow.omni_range = 8.0
	glow.position = Vector3(at.x, height(at.x, at.y) + 3.4, at.y - 0.6)
	add_child(glow)


## Hautes-Jarres : la tête du Grand Four, des jarres en rond, la tour de pots, l'arche de cornes.
func _pottery(at: Vector2) -> void:
	_put("grand_four_loin", at + Vector2(0.0, -3.0), 0.0, 0.33)
	_put("tour_pots_loin", at + Vector2(3.9, -1.6), -0.6, 0.38)
	_built.append_array([at + Vector2(0.0, -3.0), at + Vector2(3.9, -1.6)])
	var kinds: Array[String] = ["maison_jarre_b_loin", "maison_bol_loin", "maison_pile_loin", "maison_jarre_loin", "maison_couchee_loin"]
	for i in 5:
		var a: float = [0.35, 1.05, 2.25, 2.95, 3.6][i]
		var spot: Vector2 = at + Vector2(cos(a), sin(a)) * 3.7
		_built.append(spot)
		_put(kinds[i], spot, atan2(at.x - spot.x, at.y - spot.y), 0.31)
	_put("bassin_jarre", at, 0.0, 0.5)
	_put("porte_taureau_loin", at + Vector2(0.0, 4.6), 0.0, 0.34)
	for k in 7:
		var a: float = k * 2.4 + 0.4
		var spot: Vector2 = at + Vector2(cos(a), sin(a)) * (5.9 + fmod(k * 1.7, 2.0))
		if _road_gap(spot) > 1.0:
			_built.append(spot)
			_put("pile_pots_loin" if k % 2 else "borne_corne_loin", spot, a, 0.5)
	Battlefield._smoke(self, Vector3(at.x, height(at.x, at.y) + 3.7, at.y - 4.4), 0.34)


## Pont-Goulu : la tête du pont, des bateaux à sec, la vigie, des champignons plus hauts qu'un cheval.
func _tollhouse(at: Vector2) -> void:
	_put("grand_pont_loin", at + Vector2(0.0, -3.4), 0.0, 0.34)
	_put("tour_vigie_loin", at + Vector2(3.6, 0.6), -0.6, 0.34)
	_built.append_array([at + Vector2(-2.6, -3.4), at + Vector2(0.0, -3.4), at + Vector2(2.6, -3.4), at + Vector2(3.6, 0.6)])
	var kinds: Array[String] = ["maison_coque_loin", "maison_debout_loin", "maison_champi_loin", "maison_double_loin"]
	for i in 4:
		var a: float = [0.75, 2.05, 2.75, 3.5][i]
		var spot: Vector2 = at + Vector2(cos(a), sin(a)) * 3.8
		_built.append(spot)
		_put(kinds[i], spot, atan2(at.x - spot.x, at.y - spot.y), 0.31)
	_put("butin_peage_loin", at, 0.0, 0.5)
	_put("porte_goulue_loin", at + Vector2(0.0, 4.6), 0.0, 0.36)
	for k in 7:
		var a: float = k * 2.4 + 0.4
		var spot: Vector2 = at + Vector2(cos(a), sin(a)) * (5.9 + fmod(k * 1.7, 2.0))
		if _road_gap(spot) > 1.0:
			_built.append(spot)
			_put("bosquet_champi_loin" if k % 3 else "borne_ancre_loin", spot, a, 0.36)
	Battlefield._smoke(self, Vector3(at.x + 3.2, height(at.x, at.y) + 2.6, at.y - 3.6), 0.3)


var _built: Array[Vector2] = []    ## maisons et moulins : rien ne pousse dessous


func _settle(rng: RandomNumberGenerator) -> void:
	var i: int = 0
	for p: Dictionary in campaign.rules["places"]:
		var at: Vector2 = _places[i]
		i += 1
		if p["kind"] == "fort":
			_put("fort", at + Vector2(0, -1.5), 0.25, 0.25)
			_keep = at + Vector2(1.7, 3.3)
			continue
		if p.has("folk"):
			if p["folk"] == "elfe":
				_glade(at)
			elif p["folk"] == "nain":
				_foundry(at)
			elif p["folk"] == "gnome":
				_shells(at)
			elif p["folk"] == "mort":
				_vigil(at)
			elif p["folk"] == "taureau":
				_pottery(at)
			elif p["folk"] == "troll":
				_tollhouse(at)
			else:
				_camp(at)
			continue
		_put("puits", at, 0.3, 0.38)
		# Le clocher fendu se voit de loin : c'est lui qu'on cherche sur la route.
		_put("clocher_loin", at + Vector2(0.9, -1.9), 0.0, 0.26)
		var turn: float = rng.randf() * TAU
		var houses: Array = ["maison_a_loin", "maison_d_loin", "maison_b", "maison_c", "grange", "maison_e_loin", "maison_c"]
		var count: int = 5 + i % 3
		for k in count:
			var a: float = turn + TAU * k / count + rng.randf_range(-0.2, 0.2)
			var spot: Vector2 = at + Vector2(cos(a), sin(a)) * rng.randf_range(3.3, 4.6)
			if _road_gap(spot) < 0.9:
				spot += Vector2(-sin(a), cos(a)) * 1.5
			_built.append(spot)
			_put(houses[(k + i) % houses.size()], spot, atan2(at.x - spot.x, at.y - spot.y) + rng.randf_range(-0.25, 0.25), 0.25)
			if k % 3 == 0:
				Battlefield._smoke(self, Vector3(spot.x, height(spot.x, spot.y) + 1.9, spot.y), 0.22)
		for k in 4:
			var a: float = rng.randf() * TAU
			_put(["foin", "mini_chene", "foin", "mini_hetre"][k], at + Vector2(cos(a), sin(a)) * rng.randf_range(5.4, 6.8), a, 0.24)
		if i % 2 == 0:
			var hill: Vector2 = at + Vector2.from_angle(turn + 0.6) * 7.6
			_built.append(hill)
			var mill: MeshInstance3D = _put("moulin", hill, PI * 0.9, 0.30)
			var sails := MeshInstance3D.new()
			sails.mesh = Nature.model("moulin_ailes")
			sails.position = Vector3(0, 8.65, 2.85)
			mill.add_child(sails)
			var tween: Tween = sails.create_tween().set_loops()
			tween.tween_property(sails, "rotation:z", TAU, 14.0).from(0.0)
	# Un pont partout où un chemin passe l'eau.
	for r: Array in _roads:
		var was: float = r[0].y - river(r[0].x)
		for k in range(1, 201):
			var q: Vector2 = (r[0] as Vector2).lerp(r[1], k / 200.0)
			var now: float = q.y - river(q.x)
			if now * was < 0.0:
				var way: Vector2 = (r[1] as Vector2) - r[0]
				var bridge: MeshInstance3D = _put("pont", q, -way.angle(), 0.5)
				bridge.position.y = 0.30
				bridge.scale = Vector3(0.52, 0.42, 0.42)
			was = now


## Ce qui peuple les champs et les landes : haies, meules, moutons, rochers.
func _countryside(rng: RandomNumberGenerator) -> void:
	var sets: Dictionary = {"buisson_a": [], "buisson_b": [], "foin": [], "mouton": [], "rocher": [], "bloc": []}
	var add: Callable = func(kind: String, p: Vector2, size: float) -> void:
		sets[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(p.x, height(p.x, p.y) - 0.02, p.y)))
	for i in campaign.rules["places"].size():
		if not _farmed(i):
			continue
		for k in 5200:
			var p: Vector2 = _places[i] + Vector2.from_angle(rng.randf() * TAU) * 13.0 * sqrt(rng.randf())
			var near: float = p.distance_to(_places[i])
			if near < 5.6 or near + _warp(p) * 22.0 > 11.0 or _road_gap(p) < 0.75 or absf(p.y - river(p.x)) < 3.7:
				continue
			var cell: Vector2 = Vector2(p.x * 0.80 + p.y * 0.60, p.y * 0.80 - p.x * 0.60) / Vector2(3.6, 2.1) + Vector2.ONE * _warp(p)
			var rim: Vector2 = (cell - cell.floor() - Vector2(0.5, 0.5)).abs()
			if rim.x > 0.478 or rim.y > 0.463:
				add.call("buisson_a" if k % 2 == 0 else "buisson_b", p, rng.randf_range(0.11, 0.20))
			elif k % 130 == 0:
				add.call("foin", p, rng.randf_range(0.17, 0.24))
	for k in 150:
		# Fourrés et buissons isolés dans les prés.
		var at := Vector2(rng.randf_range(3.0, _w - 3.0), rng.randf_range(3.0, _h - 3.0))
		for j in rng.randi_range(1, 6):
			var p: Vector2 = at + Vector2(rng.randfn(), rng.randfn()) * 0.8
			if absf(p.y - river(p.x)) < 4.0 or _road_gap(p) < 0.9 or _places.any(func(v: Vector2) -> bool: return v.distance_to(p) < 11.5) or height(p.x, p.y) > 11.0:
				continue
			add.call("buisson_a" if rng.randf() < 0.5 else "buisson_b", p, rng.randf_range(0.14, 0.34))
	for k in 46:
		# Troupeaux dispersés dans les prés ouverts.
		var at := Vector2(rng.randf_range(4.0, _w - 4.0), rng.randf_range(4.0, _h - 4.0))
		var rocky: bool = k % 2 == 0
		for j in rng.randi_range(5, 11):
			var p: Vector2 = at + Vector2(rng.randfn(), rng.randfn()) * (1.5 if rocky else 1.1)
			if absf(p.y - river(p.x)) < 4.0 or _road_gap(p) < 1.0 or Campaign.woods(p / K) > 0.05 or _places.any(func(v: Vector2) -> bool: return v.distance_to(p) < 11.5) or height(p.x, p.y) > 12.0:
				continue
			if rocky:
				add.call("bloc" if j == 0 else "rocher", p, rng.randf_range(0.20, 0.55))
			else:
				add.call("mouton", p, rng.randf_range(0.30, 0.36))
	for kind: String in sets:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Nature.model(kind)
		mm.instance_count = sets[kind].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, sets[kind][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		add_child(node)


## De près, les champs portent leurs épis et les prés leur herbe ; de loin le sol peint suffit.
func _crops(rng: RandomNumberGenerator) -> void:
	var wheat: Mesh = Nature.crop(rng, Color(0.20, 0.15, 0.05), Color(0.46, 0.335, 0.125), true)
	var green: Mesh = Nature.crop(rng, Color(0.035, 0.065, 0.015), Color(0.13, 0.21, 0.05), false)
	for i in _places.size():
		if not _farmed(i):
			continue
		var at: Array = [[], []]
		var c: Vector2 = _places[i]
		var mid := Vector2(c.x * 0.80 + c.y * 0.60, c.y * 0.80 - c.x * 0.60) / Vector2(3.6, 2.1)
		for cy in range(floori(mid.y) - 7, floori(mid.y) + 8):
			for cx in range(floori(mid.x) - 4, floori(mid.x) + 5):
				var id: float = fposmod(cx * 0.754878 + cy * 0.569840 + 0.5, 1.0)
				if id < 0.16 or (id > 0.37 and id < 0.63):
					continue
				for row in 7:
					for k in 17:
						var q := Vector2(cx + 0.06 + 0.88 * (k + rng.randf()) / 17.0, cy + (row + 0.25 + rng.randf_range(-0.12, 0.12)) / 7.0)
						if absf(q.y - cy - 0.5) > 0.44:
							continue
						var p: Vector2 = c
						for turn in 2:
							var b: Vector2 = (q - Vector2.ONE * _warp(p)) * Vector2(3.6, 2.1)
							p = Vector2(b.x * 0.80 - b.y * 0.60, b.x * 0.60 + b.y * 0.80)
						var near: float = p.distance_to(c)
						if near < 2.6 or near + _warp(p) * 22.0 > 11.2 or _road_gap(p) < 0.62 or absf(p.y - river(p.x)) < 3.9 or _built.any(func(h: Vector2) -> bool: return h.distance_to(p) < 1.75):
							continue
						at[0 if id > 0.62 else 1].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.30, 0.40) * (1.0 if id > 0.62 else 0.7)), Vector3(p.x, height(p.x, p.y) - 0.02, p.y)))
		_sow(wheat, at[0])
		_sow(green, at[1])
	# Prés et roseaux, par carrés de la carte pour n'afficher que les plus proches.
	var grass: Mesh = Nature.tuft(rng, 9, 0.9, 3.2)
	var lawn: ArrayMesh = Nature.tuft(rng, 15, 2.1, 6.0)
	# Vue d'en haut, l'herbe prend la lumière du sol : sans cela, ses brins font des points noirs.
	var sward := Shader.new()
	sward.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 tone;
void vertex() {
	vec2 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float drift = sin(w.x * 0.31 + sin(w.y * 0.23) * 2.0) * 0.5 + 0.5;
	tone = mix(mix(vec3(0.075, 0.120, 0.030), vec3(0.150, 0.170, 0.050), drift), vec3(0.235, 0.205, 0.085), smoothstep(0.55, 1.0, COLOR.r)) * mix(0.75, 1.35, COLOR.g);
}
void fragment() {
	ALBEDO = tone;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}"""
	var turf := ShaderMaterial.new()
	turf.shader = sward
	lawn.surface_set_material(0, turf)
	var beds: Dictionary = {}
	var lawns: Dictionary = {}
	for k in 46000:
		var p := Vector2(rng.randf_range(0.0, _w), rng.randf_range(0.0, _h))
		var size: float = rng.randf_range(0.14, 0.26)
		if k % 6 == 0:
			p.y = river(p.x) + rng.randf_range(3.35, 4.3) * (1.0 if k % 12 == 0 else -1.0)
			size *= 1.9
			if _noise.get_noise_2d(p.x * 9.0, 40.0) < 0.0:
				continue
		elif absf(p.y - river(p.x)) < 4.0 or _noise.get_noise_2d(p.x * 7.0 + 300.0, p.y * 7.0) < rng.randf_range(-0.45, 0.0):
			continue
		var h: float = height(p.x, p.y)
		if h > 9.0 or _road_gap(p) < 0.6 or _places.any(func(v: Vector2) -> bool: return v.distance_to(p) < 11.0):
			continue
		var key := Vector2i(p / 20.0)
		if k % 6 != 0:
			size *= 1.55
		var into: Dictionary = beds if k % 6 == 0 else lawns
		if not into.has(key):
			into[key] = []
		into[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(p.x, h - 0.02, p.y)))
	for key: Vector2i in beds:
		_sow(grass, beds[key])
	for key: Vector2i in lawns:
		_sow(lawn, lawns[key], 64.0)
	# Fleurs des prés, par nappes.
	for tint: Color in [Color(0.95, 0.93, 0.85), Color(0.80, 0.12, 0.06), Color(0.92, 0.72, 0.12)]:
		var bloom: Array = []
		for i in 34:
			var mid := Vector2(rng.randf_range(2.0, _w - 2.0), rng.randf_range(2.0, _h - 2.0))
			for j in rng.randi_range(14, 40):
				var p: Vector2 = mid + Vector2(rng.randfn(), rng.randfn()) * 1.3
				var h: float = height(p.x, p.y)
				if h > 8.0 or absf(p.y - river(p.x)) < 4.0 or _road_gap(p) < 0.6 or Campaign.woods(p / K) > 0.05 or _places.any(func(v: Vector2) -> bool: return v.distance_to(p) < 11.0):
					continue
				bloom.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.9, 1.3)), Vector3(p.x, h - 0.01, p.y)))
		_sow(Nature.flower(rng, tint), bloom, 64.0)


func _sow(mesh: Mesh, at: Array, far: float = 78.0) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = far
	add_child(node)


var _glow: Array[OmniLight3D] = []


## Le soir, chaque village s'éclaire.
func _lamps() -> void:
	for i in _places.size():
		for off: Vector2 in [Vector2(1.9, 1.4), Vector2(-2.2, -0.6)]:
			var p: Vector2 = _places[i] + off
			var lamp := OmniLight3D.new()
			lamp.light_color = Color("ff9a48")
			lamp.omni_range = 6.5
			lamp.omni_attenuation = 1.4
			lamp.position = Vector3(p.x, height(p.x, p.y) + 1.3, p.y)
			lamp.light_specular = 0.2
			add_child(lamp)
			_glow.append(lamp)


## Ombres de nuages : un voile sur toute l'image, qui retrouve le point du sol par la profondeur et l'assombrit.
func _clouds() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, unshaded, blend_mul, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform sampler2D blot : filter_linear_mipmap, repeat_enable;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() {
	float d = texture(depth_texture, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	vec3 w = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	vec2 q = w.xz + w.y * vec2(0.8, 0.5) + vec2(1.5, 0.6) * TIME;
	float c = textureLod(blot, q * 0.0050, 0.0).r * 0.7 + textureLod(blot, q * 0.017 + 0.3, 0.0).r * 0.3;
	float shade = smoothstep(0.50, 0.64, c) * step(0.00001, d);
	ALBEDO = mix(vec3(1.0), vec3(0.50, 0.56, 0.68), shade);
}"""
	var m := ShaderMaterial.new()
	m.shader = shader
	m.render_priority = -50
	var noise := FastNoiseLite.new()
	noise.frequency = 0.012
	var blot := NoiseTexture2D.new()
	blot.noise = noise
	blot.seamless = true
	m.set_shader_parameter("blot", blot)
	var node := MeshInstance3D.new()
	node.mesh = QuadMesh.new()
	(node.mesh as QuadMesh).size = Vector2(2, 2)
	node.material_override = m
	node.custom_aabb = AABB(Vector3(-500, -500, -500), Vector3(1000, 1000, 1000))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Trois vols d'oiseaux qui tournent au-dessus de la vallée.
func _birds(rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Corps en losange et deux ailes coudées ; UV.x : distance au corps, pour le battement.
	for t: Array in [[Vector3(0, 0, .5), Vector3(.09, 0, -.1), Vector3(-.09, 0, -.1)], [Vector3(.09, 0, -.1), Vector3(.12, 0, -.5), Vector3(-.12, 0, -.5)], [Vector3(.09, 0, -.1), Vector3(-.12, 0, -.5), Vector3(-.09, 0, -.1)],
			[Vector3(.05, 0, .2), Vector3(.6, 0, .18), Vector3(.05, 0, -.15)], [Vector3(.6, 0, .18), Vector3(.55, 0, -.12), Vector3(.05, 0, -.15)], [Vector3(.6, 0, .18), Vector3(1.15, 0, -.2), Vector3(.55, 0, -.12)],
			[Vector3(-.05, 0, .2), Vector3(-.05, 0, -.15), Vector3(-.6, 0, .18)], [Vector3(-.6, 0, .18), Vector3(-.05, 0, -.15), Vector3(-.55, 0, -.12)], [Vector3(-.6, 0, .18), Vector3(-.55, 0, -.12), Vector3(-1.15, 0, -.2)]]:
		for c: Vector3 in t:
			st.set_normal(Vector3.UP)
			st.add_vertex(c)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
void vertex() {
	float phase = INSTANCE_CUSTOM.x * 6.28;
	float beat = sin(TIME * (7.0 + INSTANCE_CUSTOM.y * 2.0) + phase) * smoothstep(-0.3, 0.4, sin(TIME * 0.7 + phase));
	float a = abs(VERTEX.x);
	VERTEX.y += (beat * 0.55 + 0.12) * a * (0.6 + 0.5 * a);
	// Chaque vol tourne en rond ; l'oiseau garde sa place dans le groupe.
	float turn = TIME * 0.055 * (INSTANCE_CUSTOM.z > 0.5 ? 1.0 : -1.0);
	mat3 r = mat3(vec3(cos(turn), 0.0, -sin(turn)), vec3(0.0, 1.0, 0.0), vec3(sin(turn), 0.0, cos(turn)));
	vec3 mid = NODE_POSITION_WORLD;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(r * ((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - mid) + mid, 1.0)).xyz;
}
void fragment() { ALBEDO = vec3(0.035, 0.035, 0.04); ROUGHNESS = 0.9; }"""
	var m := ShaderMaterial.new()
	m.shader = shader
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, m)
	for flock in 3:
		var way: float = 1.0 if flock % 2 == 0 else -1.0
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = 11 + flock * 3
		var reach: float = 14.0 + flock * 7.0
		for i in mm.instance_count:
			var at := Vector3(reach + rng.randf_range(-3.0, 3.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-4.5, 4.5))
			# Le bec suit le cercle.
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI if way > 0.0 else 0.0).scaled(Vector3.ONE * 0.42), at))
			mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), 1.0 if way > 0.0 else 0.0))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.position = Vector3(_w * [0.13, 0.62, 0.45][flock], 13.0 + flock * 2.0, _h * [0.72, 0.6, 0.5][flock])
		node.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 10, 80))
		add_child(node)


## Ma troupe sur la carte : mon personnage devant, ses couleurs, et les siens derrière lui.
func _ours() -> Dictionary:
	var kin: Dictionary = Campaign.no_kin()
	for people: String in kin:
		for kind: String in Campaign.KINDS:
			# Huit figurants pour toute la troupe : chaque peuple y garde sa part.
			kin[people][kind] = roundi(8.0 * int(campaign.kin[people][kind]) / maxf(1.0, campaign.soldiers()))
	return {"heroes": [campaign.sheet_of(rider)], "colours": campaign.colours(), "kin": kin}


## Un pion : un chef en armes, sa bannière au dos, et d'autant plus d'hommes derrière lui que la troupe est grosse.
func _pawn(army: String, mine: bool, boss: bool = false, strength: int = 12, chief: Dictionary = {}) -> Node3D:
	var node := Node3D.new()
	node.scale = Vector3.ONE * (MAN * (1.25 if boss else 1.0))
	add_child(node)
	var crowd := Battle.new([{"horses": false, "army": army, "count": 8, "loadouts": [loadout] if mine else []}.merged(_ours() if mine else {} if chief.is_empty() else {"chief": chief}), {"horses": false, "army": army, "count": 2}], 5)
	var folk: Array = []
	var places: Array = [Vector2.ZERO, Vector2(-0.95, -0.9), Vector2(1.0, -1.1), Vector2(0.1, -2.0), Vector2(-1.25, -2.1), Vector2(1.35, -2.3), Vector2(-0.4, -3.0)]
	var tint: Color = crowd.teams[0].color if mine else Color(str(chief["color"])) if chief.has("color") else crowd.teams[0].color
	for i in mini(rank(strength), crowd.units.size()):
		var u: Unit = crowd.units[i]
		var v := FighterView.new()
		node.add_child(v)
		v.setup(u, tint, false)
		v.rest(i == 0)
		if i == 0:
			# Le chef va à cheval, ses hommes suivent à pied.
			v.ride((coat if coat >= 0 else maxi(0, HorseView.native(u.stats["look"]["model"]))) if mine else int(chief["coat"]) if chief.has("coat") else (2 if boss else 1 + army.length() % 4), tint)
		u.pos = places[i]
		u.yaw = 0.0
		folk.append([u, v])
	var pole := MeshKit.cyl(node, 0.03, 0.035, 3.5, Nature.photo("bois", 0.6, Color(0.6, 0.5, 0.4)), Vector3(-0.55, 1.75, -0.75), Vector3.ZERO, 8)
	pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var flag := BannerView.cloth(tint, chief.get("emblem", crowd.teams[0].emblem), Vector2(0.85, 1.25))
	flag.position = Vector3(-0.55, 3.45, -0.69)
	node.add_child(flag)
	if mine:
		# Anneau d'or au sol : on retrouve sa troupe d'un coup d'œil.
		var ring := Decal.new()
		ring.texture_albedo = _halo()
		ring.size = Vector3(3.6, 3.0, 3.6)
		ring.position = Vector3(0, 0, -0.6)
		ring.cull_mask = 2
		node.add_child(ring)
	node.set_meta("folk", folk)
	node.set_meta("rank", rank(strength))
	node.set_meta("last", Vector2.INF)
	return node


var _tents: Node3D
var _tents_at := Vector2.INF


## Tentes et feu autour de la troupe tant qu'elle campe.
func _pitch() -> void:
	var at: Vector2 = campaign.pos * K if campaign.camping else Vector2.INF
	if at == _tents_at:
		return
	_tents_at = at
	if _tents != null:
		_tents.queue_free()
		_tents = null
	if at == Vector2.INF:
		return
	_tents = Node3D.new()
	add_child(_tents)
	# [modèle, place, tourné vers, taille]
	for t: Array in [["pavillon", Vector2(-0.4, -4.6), 0.0, 0.62], ["tente", Vector2(-3.9, -2.7), 0.95, 0.72], ["tente", Vector2(3.3, -3.0), -0.85, 0.72], ["tente", Vector2(-4.6, 0.3), 1.6, 0.72], ["tente", Vector2(4.4, -0.3), -1.5, 0.72], ["tente", Vector2(-3.6, 3.0), 2.3, 0.72], ["foyer", Vector2(2.1, 1.9), 0.0, 0.62], ["bois", Vector2(3.6, 2.5), 0.6, 0.6], ["charrette", Vector2(4.6, -5.2), 1.1, 0.62]]:
		var p: Vector2 = at + t[1]
		if absf(p.y - river(p.x)) < 4.6 or _road_gap(p) < 1.0:
			continue    # ni dans l'eau, ni en travers du chemin
		var node: MeshInstance3D = _put(t[0], p, t[2], t[3])
		node.reparent(_tents)
	var glow := OmniLight3D.new()
	glow.position = Vector3(at.x + 2.1, height(at.x + 2.1, at.y + 1.9) + 1.0, at.y + 1.9)
	glow.light_color = Color("ff9a48")
	glow.light_energy = 2.0
	glow.omni_range = 6.5
	_tents.add_child(glow)


static func rank(strength: int) -> int:
	return clampi(2 + strength / 8, 2, 7)


static func _halo() -> ImageTexture:
	var img := Image.create(256, 256, true, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var d: float = Vector2(x - 127.5, y - 127.5).length() / 127.5
			var line: float = smoothstep(0.05, 0.02, absf(d - 0.88)) + 0.5 * smoothstep(0.03, 0.01, absf(d - 0.76))
			img.set_pixel(x, y, Color(0.95, 0.74, 0.34, clampf(line, 0.0, 1.0) * 0.85 + 0.10 * smoothstep(0.9, 0.5, d)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _march(node: Node3D, at: Vector2, delta: float) -> void:
	var p: Vector2 = at * K
	var last: Vector2 = node.get_meta("last")
	var way: Vector2 = p - last if last != Vector2.INF else Vector2.ZERO
	node.set_meta("last", p)
	node.position = Vector3(p.x, maxf(height(p.x, p.y), 0.35), p.y)
	var on: bool = way.length() > 0.0005
	# Reste en marche quelques images : la position de l'hôte n'arrive pas à chaque image.
	var until: float = node.get_meta("until", 0.0) - delta
	if on:
		until = 0.25
		node.rotation.y = lerp_angle(node.rotation.y, atan2(way.x, way.y), minf(1.0, 8.0 * delta))
	node.set_meta("until", until)
	for f: Array in node.get_meta("folk"):
		var u: Unit = f[0]
		u.velocity = Vector2(0, 1.5) if until > 0.0 else Vector2.ZERO
		(f[1] as FighterView).update_view(delta)


func update_scene(delta: float) -> void:
	var size: int = campaign.soldiers() + campaign.party.size()
	if _troop.get_meta("rank") != rank(size):
		var turn: float = _troop.rotation.y
		_troop.queue_free()
		_troop = _pawn(campaign.army, true, false, size)
		_troop.rotation.y = turn
	_march(_troop, campaign.pos, delta)
	_pitch()
	_hoist()
	_clear_view(campaign.pos * K, delta)
	for b in campaign.bands:
		var id: int = b["id"]
		var chief: Dictionary = campaign.chief_of(id)
		if _bands.has(id) and _bands[id].get_meta("led") != not chief.is_empty():
			_bands[id].queue_free()    # il a été pris, ou il est de retour
			_bands.erase(id)
		if not _bands.has(id):
			var r: Dictionary = campaign.band_rules(id)
			_bands[id] = _pawn(r["army"], false, r.get("boss", false), campaign.band_size(id) + 1, chief)
			_bands[id].set_meta("led", not chief.is_empty())
		var node: Node3D = _bands[id]
		node.visible = not b["beaten"] and campaign.seen(b)
		if node.visible:
			_march(node, b["at"] + (Vector2(0, 48) if campaign.band_rules(id).get("boss", false) else Vector2.ZERO), delta)
	_light()
	follow(1.0 - exp(-4.0 * delta))


var _keep := Vector2.ZERO
var _owner: String = ""
var _colours: Node3D


static func _color_of(army: String) -> Color:
	return Color(str(Battle.load_rules()["armies"][army]["color"]))


## À qui est le fort : sa bannière flotte devant la porte.
func _hoist() -> void:
	var owner_: String = "vorgh" if campaign.lost_fort else "nous" if campaign.freed else "mordrac"
	if owner_ == _owner:
		return
	_owner = owner_
	if _colours != null:
		_colours.queue_free()
	_colours = Node3D.new()
	_colours.position = Vector3(_keep.x, height(_keep.x, _keep.y), _keep.y)
	add_child(_colours)
	var look: Array = {"nous": [_color_of(campaign.colours()), Battle.EMBLEMS[campaign.colours()]], "vorgh": [_color_of(campaign.band_rules(-1)["army"]).darkened(0.2), Battle.EMBLEMS[campaign.band_rules(-1)["army"]]], "mordrac": [Color("5f5a3c"), "piece"]}[owner_]
	var flag: MeshInstance3D = BannerView.cloth(look[0], look[1], Vector2(1.0, 1.7))
	flag.position = Vector3(0, 2.9, 0.06)
	_colours.add_child(flag)
	MeshKit.cyl(_colours, 0.035, 0.05, 4.0, Nature.photo("bois", 0.8, Color(0.5, 0.38, 0.28)), Vector3(0, 2.0, 0), Vector3.ZERO, 8)


func follow(k: float) -> void:
	var want: Vector2 = campaign.pos * K + pan
	var side: float = zoom * 0.42
	want = Vector2(clampf(want.x, minf(side, _w * 0.5), maxf(_w - side, _w * 0.5)), clampf(want.y, minf(zoom * 0.2, _h * 0.5), maxf(_h - zoom * 0.10, _h * 0.5)))
	_focus = want if _focus == Vector2.INF else _focus.lerp(want, k)
	# Plus on est près, plus la vue est rasante.
	var tilt: float = deg_to_rad(remap(clampf(zoom, 22.0, 110.0), 22.0, 110.0, 36.0, 60.0))
	camera.position = Vector3(_focus.x, 1.0, _focus.y) + Vector3(0, sin(tilt), cos(tilt)) * zoom
	camera.look_at(Vector3(_focus.x, 1.0, _focus.y))


var _sun: DirectionalLight3D
var _env: Environment

## La journée sur la carte : aube rose, plein jour, couchant, crépuscule bleuté. [heure, soleil, force, ambiance, exposition]
const DAY: Array = [
	[0.00, Color("7d9de8"), 1.9, 0.80, 1.12], [0.08, Color("ffb48c"), 1.7, 0.70, 0.90], [0.25, Color("ffe6c4"), 2.5, 0.80, 0.95],
	[0.55, Color("fff0d8"), 2.6, 0.80, 0.95], [0.78, Color("ffc07c"), 2.6, 0.78, 0.95], [0.92, Color("ffa06c"), 1.9, 0.72, 0.92], [1.00, Color("7d9de8"), 1.9, 0.80, 1.12],
]


## Le soleil tourne avec l'heure de la campagne ; les ombres s'allongent matin et soir.
func _light() -> void:
	if _sun == null:
		for n in get_children():
			if n.is_in_group("sun"):
				_sun = n
			elif n.is_in_group("sky"):
				_env = (n as WorldEnvironment).environment
	var t: float = campaign.light_hour()
	var i: int = 0
	while i < DAY.size() - 2 and t > float(DAY[i + 1][0]):
		i += 1
	var a: Array = DAY[i]
	var b: Array = DAY[i + 1]
	var k: float = smoothstep(float(a[0]), float(b[0]), t)
	_sun.light_color = (a[1] as Color).lerp(b[1], k)
	_sun.light_energy = lerpf(a[2], b[2], k)
	_env.ambient_light_energy = lerpf(a[3], b[3], k)
	_env.tonemap_exposure = lerpf(a[4], b[4], k)
	var dark: float = maxf(smoothstep(0.07, 0.01, t), smoothstep(0.88, 0.97, t))
	for lamp in _glow:
		lamp.visible = dark > 0.01
		lamp.light_energy = 2.6 * dark
	# D'est en ouest, jamais plus bas que 20 degrés : la carte reste lisible.
	var turn: float = lerpf(-1.25, 1.25, t)
	var high: float = lerpf(0.38, 0.95, sin(t * PI))
	_sun.basis = Basis.looking_at(-Vector3(-sin(turn), high, 0.55 * cos(turn) + 0.1).normalized(), Vector3.UP)


## Point de la carte sous un point de l'écran.
func pick(screen: Vector2) -> Vector2:
	var from: Vector3 = camera.project_ray_origin(screen)
	var way: Vector3 = camera.project_ray_normal(screen)
	var t: float = 0.0
	for i in 400:
		var p: Vector3 = from + way * t
		if p.y < maxf(0.0, height(p.x, p.z)):
			break
		t += 0.6
	var hit: Vector3 = from + way * t
	return Vector2(hit.x, hit.z) / K


## Où écrire sur l'écran pour un point de la carte, `up` mètres au-dessus du sol ; INF si derrière.
func spot(at: Vector2, up: float) -> Vector2:
	var p: Vector2 = at * K
	var here := Vector3(p.x, maxf(height(p.x, p.y), 0.3) + up, p.y)
	return Vector2.INF if camera.is_position_behind(here) else camera.unproject_position(here)
