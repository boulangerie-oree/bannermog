class_name HorseView
extends Node3D
## Cheval à peau : allures calculées (arrêt, pas, trot, galop), robe, harnais. Modèle : tools/build_horse.py.
## Les os n'ont pas de rotation au repos : tourner autour de x plie la jambe (positif : vers l'arrière).

## Décalage de chaque pied dans la foulée, part du temps au sol, foulées par seconde à la vitesse donnée.
const GAITS: Array[Dictionary] = [
	{"speed": 1.5, "rate": 0.95, "ground": 0.62, "off": [0.25, 0.75, 0.0, 0.5], "bob": 0.012, "nod": 0.07, "fold": 0.55},
	{"speed": 3.8, "rate": 1.45, "ground": 0.44, "off": [0.0, 0.5, 0.5, 0.0], "bob": 0.045, "nod": 0.02, "fold": 1.0},
	{"speed": 9.0, "rate": 2.05, "ground": 0.27, "off": [0.42, 0.30, 0.10, 0.0], "bob": 0.070, "nod": 0.13, "fold": 1.35},
]
const LEGS: Array[Array] = [["brasG", "genouG", "bouletG"], ["brasD", "genouD", "bouletD"], ["cuisseG", "grassetG", "jarretG", "paturonG"], ["cuisseD", "grassetD", "jarretD", "paturonD"]]
## Robes : baie, alezane, noire, grise, isabelle. [corps, crins].
## La sixième robe est celle des montures elfes : grises de lune, un bois d'argent sur le front.
const STAG: int = 5
## La septième est celle des poneys de mine : trapus, gris souris, chanfrein de bronze et lampe au front.
const PONY: int = 6
## La huitième est celle des gnomes : tout petits, crème, des cornes de bélier enroulées.
const RAM: int = 7
## La neuvième est celle des morts-vivants : un cheval desséché, le crâne et les côtes à nu.
const BONES: int = 8
## La dixième porte les hommes-taureaux : grand, lourd, roux, un chanfrein de terre peinte à longues cornes.
const HORNED: int = 9
## La onzième est le cheval de rivière des trolls : noir d'eau, crins d'algue, bois flotté et champignons au front.
const RIVER: int = 10
const COATS: Array[Array] = [[Color("5e3a25"), Color("17120f")], [Color("683f29"), Color("7a5638")], [Color("332925"), Color("1c1715")], [Color("9a9792"), Color("6c6a68")], [Color("9c7c50"), Color("1b1512")], [Color("b9bcae"), Color("d8d6c4")], [Color("6b5f54"), Color("b39a72")], [Color("c9b797"), Color("8a6a4c")], [Color("2e2823"), Color("77705f")], [Color("6e3216"), Color("c49a63")], [Color("27312f"), Color("5d6a2c")]]

var size := Vector3.ONE         ## le poney est plus bas et plus large
var speed: float = 0.0          ## mètres par seconde
var graze: float = 0.0          ## 1 : la tête dans l'herbe
var turn: float = 0.0           ## virage, de -1 à 1 : il se penche et regarde où il va
var beats: int = 0              ## pieds posés depuis le début, pour le bruit des sabots
var _skeleton: Skeleton3D
var _mesh: MeshInstance3D
var _b: Dictionary = {}
var _phase: float = 0.0
var _t: float = 0.0
var _gait: float = 0.0          ## allure en cours, de 0 (pas) à 2 (galop)
var _going: float = 0.0         ## 0 à l'arrêt, 1 en marche
var _graze: float = 0.0


## Monture du peuple de ce cavalier, -1 : un cheval comme les autres.
static func native(model: String) -> int:
	return STAG if model.begins_with("elfe_") else PONY if model.begins_with("nain_") else RAM if model.begins_with("gnome_") else BONES if model.begins_with("mort_") else HORNED if model.begins_with("taureau_") else RIVER if model.begins_with("troll_") else -1



func setup(tint: Color, coat: int = 0, tacked: bool = true, seed_value: float = 0.0) -> void:
	var body: Node3D = (load("res://assets/characters/cheval.glb") as PackedScene).instantiate()
	add_child(body)
	_t = seed_value * 7.3
	_phase = fposmod(seed_value * 0.37, 1.0)
	_skeleton = body.find_children("*", "Skeleton3D", true, false)[0]
	_mesh = body.find_children("*", "MeshInstance3D", true, false)[0]
	_mesh.custom_aabb = AABB(Vector3(-0.9, -0.2, -1.8), Vector3(1.8, 2.8, 3.8))
	for i in _skeleton.get_bone_count():
		_b[_skeleton.get_bone_name(i)] = i
	var fur: ShaderMaterial = _fur(coat % COATS.size(), 0)
	var hair: ShaderMaterial = _fur(coat % COATS.size(), 1)
	for i in _mesh.mesh.get_surface_count():
		var name_: String = _mesh.mesh.surface_get_material(i).resource_name
		var m: Material = fur if name_ == "bete" else (hair if name_ == "crin" else Mats.get_mat(name_, tint, coat % 4))
		if not tacked and not name_ in ["bete", "crin"]:
			m = _nothing()
		_mesh.set_surface_override_material(i, m)
	if coat == PONY:
		size = Vector3(0.98, 0.80, 0.84)
		body.scale = size
	if coat == RAM:
		size = Vector3(0.80, 0.68, 0.72)
		body.scale = size
	if coat == HORNED:
		size = Vector3(1.16, 1.06, 1.06)
		body.scale = size
	if coat == RIVER:
		size = Vector3(1.18, 1.10, 1.10)
		body.scale = size
	if coat == STAG or coat == RAM or coat == BONES or coat == HORNED or coat == RIVER or coat == PONY and tacked:
		var crown: Node3D = (load("res://assets/weapons/%s.glb" % ({STAG: "bois_argent", PONY: "chanfrein_nain", RAM: "cornes_belier", BONES: "crane_cheval", HORNED: "chanfrein_taureau", RIVER: "chanfrein_troll"}[coat])) as PackedScene).instantiate()
		Mats.dress(crown, tint)
		var hold := BoneAttachment3D.new()
		_skeleton.add_child(hold)
		hold.bone_name = "tete"
		crown.transform = _skeleton.get_bone_global_rest(_b["tete"]).affine_inverse()
		hold.add_child(crown)
	if coat == BONES:
		var cage: Node3D = (load("res://assets/weapons/cotes_cheval.glb") as PackedScene).instantiate()
		Mats.dress(cage, tint)
		var back := BoneAttachment3D.new()
		_skeleton.add_child(back)
		back.bone_name = "garrot"
		cage.transform = _skeleton.get_bone_global_rest(_b["garrot"]).affine_inverse()
		back.add_child(cage)
	pose(0.0)


## Change de robe sans refaire le cheval.
func recoat(coat: int) -> void:
	for i in _mesh.mesh.get_surface_count():
		var name_: String = _mesh.mesh.surface_get_material(i).resource_name
		if name_ in ["bete", "crin"]:
			_mesh.set_surface_override_material(i, _fur(coat % COATS.size(), 0 if name_ == "bete" else 1))


var _shade: MeshInstance3D


## 0 : pas d'ombre, 1 : celle du modèle complet, 2 : silhouette allégée. Comme pour les hommes.
func set_shadow(kind: int) -> void:
	if kind >= 2 and _shade == null:
		_shade = MeshInstance3D.new()
		_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		_shade.custom_aabb = _mesh.custom_aabb
		_mesh.get_parent().add_child(_shade)
		_shade.transform = _mesh.transform
		_shade.skin = _mesh.skin
		_shade.skeleton = _shade.get_path_to(_skeleton)
	if _shade != null:
		_shade.visible = kind >= 2
		if kind >= 2:
			_shade.mesh = Shade.of(_mesh.mesh, Shade.KEEP if kind == 2 else Shade.FAR)
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if kind == 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static var _furs: Dictionary = {}

## Crins : rubans découpés en mèches fines, de plus en plus clairsemées vers la pointe et les bords.
const HAIR: String = """shader_type spatial;
render_mode cull_disabled;
global uniform float rain;
uniform vec3 coat;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
void fragment() {
	float fine = texture(grain, vec2(UV.x * 7.0, UV.y * 0.16)).r;
	float lock_ = texture(grain, vec2(UV.x * 1.7 + 0.4, UV.y * 0.10)).r;
	float v = smoothstep(0.25, 0.75, fine * 0.6 + lock_ * 0.4);
	ALPHA = clamp(0.5 + (v - mix(0.12, 0.80, smoothstep(0.35, 1.0, UV.y))) * 3.0, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * 512.0;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ALBEDO = coat * mix(0.45, 1.55, v) * (0.55 + 0.45 * COLOR.r * 2.0) * mix(1.0, 0.75, rain);
	ROUGHNESS = mix(mix(0.62, 0.42, v), 0.3, rain);
	SPECULAR = 0.4;
	RIM = 0.2;
	RIM_TINT = 0.6;
}"""


## Poil court : couleur de la robe sur le corps, extrémités sombres, reflet rasant, plus foncé sous la pluie.
static func _fur(coat: int, part: int) -> ShaderMaterial:
	var key: int = coat * 2 + part
	if _furs.has(key):
		return _furs[key]
	if _furs.is_empty():
		var s := Shader.new()
		s.code = """shader_type spatial;
global uniform float rain;
uniform vec3 coat;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 at;
void vertex() {
	at = VERTEX;
}
void fragment() {
	// Le relief de couleur du modèle est celui d'une robe baie (rouge 0,079 au plus clair).
	vec3 c = mix(COLOR.rgb * 2.0, coat * COLOR.r * 2.0 / 0.079, COLOR.a);
	// Poil couché vers l'arrière et le bas, et larges nuances de robe.
	vec2 lie = vec2(at.z * 0.45 + at.y * 0.9, at.y * 0.45 - at.z * 0.9 + at.x * 0.7);
	float hairs = texture(grain, lie * vec2(3.0, 16.0)).r - 0.5;
	float cloud = texture(grain, lie * 0.9).r - 0.5;
	c *= 1.0 + 0.55 * hairs + 0.45 * cloud;
	ALBEDO = c * mix(1.0, 0.75, rain);
	ROUGHNESS = mix(0.60 - 0.35 * hairs, 0.35, rain);
	SPECULAR = 0.35;
	RIM = 0.25;
	RIM_TINT = 0.7;
}"""
		_furs[-1] = s
		var h := Shader.new()
		h.code = HAIR
		_furs[-2] = h
	var m := ShaderMaterial.new()
	m.shader = _furs[-1 - part]
	m.set_shader_parameter("grain", Mats.texture("boue_hauteur"))
	var c: Color = (COATS[coat][part] as Color).srgb_to_linear()
	m.set_shader_parameter("coat", Vector3(c.r, c.g, c.b))
	_furs[key] = m
	return m


static var _void: ShaderMaterial


static func _nothing() -> ShaderMaterial:
	if _void == null:
		var s := Shader.new()
		s.code = "shader_type spatial;\nvoid vertex() { VERTEX = vec3(0.0); }\nvoid fragment() { discard; }"
		_void = ShaderMaterial.new()
		_void.shader = s
	return _void


## Milieu de la selle, dans le monde.
func saddle() -> Transform3D:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_b["racine"]) * Transform3D(Basis.IDENTITY, Vector3(0, 0.27, 0.06))


## Hauteur prise ou perdue par le tronc dans la foulée.
func sway() -> float:
	return _skeleton.get_bone_pose_position(_b["racine"]).y * size.y - _skeleton.get_bone_rest(_b["racine"]).origin.y * size.y


var _clods: CPUParticles3D


## Mottes et poussière arrachées au galop. Éteint au pas ; sous la pluie, plus de poussière.
func _kick(on: bool) -> void:
	if _clods == null:
		if not on:
			return
		_clods = CPUParticles3D.new()
		_clods.amount = 34
		_clods.lifetime = 0.75
		_clods.local_coords = false
		_clods.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_clods.emission_box_extents = Vector3(0.28, 0.02, 0.7)
		_clods.direction = Vector3(0, 1.0, -0.7)
		_clods.spread = 32.0
		_clods.initial_velocity_min = 1.6
		_clods.initial_velocity_max = 4.0
		_clods.gravity = Vector3(0, -9.0, 0)
		_clods.scale_amount_min = 0.5
		_clods.scale_amount_max = 1.9
		_clods.angular_velocity_max = 300.0
		var clod := BoxMesh.new()
		clod.size = Vector3(0.05, 0.03, 0.045)
		var earth := StandardMaterial3D.new()
		earth.albedo_color = Color("3b2b1c")
		earth.roughness = 1.0
		clod.material = earth
		_clods.mesh = clod
		_clods.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_clods.position = Vector3(0, 0.06, -0.2)
		add_child(_clods)
	_clods.emitting = on


func pose(dt: float) -> void:
	_t += dt
	_kick(speed > 6.0 and dt > 0.0)
	_going = move_toward(_going, 1.0 if speed > 0.15 else 0.0, dt * 3.5)
	_graze = move_toward(_graze, graze if speed < 0.3 else 0.0, dt * 0.8)
	var want: float = 0.0 if speed < 2.4 else (1.0 if speed < 5.8 else 2.0)
	_gait = move_toward(_gait, want, dt * 2.5)
	var low: Dictionary = GAITS[int(_gait)]
	var high: Dictionary = GAITS[mini(int(_gait) + 1, 2)]
	var k: float = _gait - int(_gait)
	# Foulées plus fréquentes et plus longues quand il accélère, sans changer d'allure.
	var base: Dictionary = high if k > 0.5 else low
	var rate: float = lerpf(low["rate"], high["rate"], k) * pow(maxf(speed, 0.3) / lerpf(low["speed"], high["speed"], k), 0.5)
	var before: float = _phase
	_phase = fposmod(_phase + dt * rate * (1.0 if speed > 0.05 else 0.0), 1.0)
	var ground: float = lerpf(low["ground"], high["ground"], k)
	var fold: float = lerpf(low["fold"], high["fold"], k)
	var reach: float = asin(clampf(speed * ground / rate / 2.1, 0.0, 0.75))
	for i in 4:
		var off: float = lerp_angle(low["off"][i] * TAU, high["off"][i] * TAU, k) / TAU
		if speed > 0.3 and dt > 0.0 and fposmod(_phase + off, 1.0) < fposmod(before + off, 1.0):
			beats += 1
		_leg(i, fposmod(_phase + off, 1.0), ground, reach, fold * _going)
	var bob: float = lerpf(low["bob"], high["bob"], k) * _going
	var nod: float = lerpf(low["nod"], high["nod"], k) * _going
	var beat: float = sin(_phase * TAU * (1.0 if base == GAITS[2] else 2.0))
	var gallop: float = smoothstep(1.0, 2.0, _gait) * _going
	var breath: float = sin(_t * 1.5) * 0.006 * (1.0 - _going)
	_skeleton.set_bone_pose_position(_b["racine"], _skeleton.get_bone_rest(_b["racine"]).origin + Vector3(0, bob * beat - 0.035 * _going * minf(1.0, reach * 1.6), 0))
	_bend("racine", Vector3(0.075 * sin(_phase * TAU + 0.6) * gallop, 0, turn * 0.12 * _going))
	_bend("croupe", Vector3(-0.10 * sin(_phase * TAU + 1.4) * gallop, 0.02 * sin(_phase * TAU) * _going, 0))
	_bend("garrot", Vector3(breath, turn * 0.10, 0))
	# Encolure : haute à l'arrêt, tendue au galop, au sol quand il broute.
	var neck: float = nod * sin(_phase * TAU * (1.0 if base == GAITS[2] else 2.0) + 0.9) + 0.22 * gallop + _graze * 0.98 + 0.03 * sin(_t * 0.43) * (1.0 - _going)
	var look: float = (sin(_t * 0.31) + sin(_t * 0.173 + 2.0)) * 0.10 * (1.0 - _going) * (1.0 - _graze) + turn * 0.22
	_bend("cou1", Vector3(neck, look, 0))
	_bend("cou2", Vector3(neck * 0.45 + _graze * 0.35, look, 0))
	_bend("tete", Vector3(-neck * 0.75 + _graze * (0.25 + 0.05 * sin(_t * 5.0)) + 0.05 * sin(_t * 0.9) * (1.0 - _going), look * 0.5, 0))
	# Queue : elle chasse les mouches à l'arrêt, flotte au galop.
	var flick: float = pow(maxf(0.0, sin(_t * 0.62)), 6.0) * sin(_t * 6.5) * (1.0 - _going)
	_bend("queue1", Vector3(0.10 * _going + 0.55 * gallop, 0, 0.10 * sin(_t * 0.8) + flick * 0.35))
	_bend("queue2", Vector3(0.12 * sin(_phase * TAU * 2.0) * _going + 0.25 * gallop, 0, 0.12 * sin(_t * 0.8 - 0.6) + flick * 0.45))
	_bend("queue3", Vector3(0.16 * sin(_phase * TAU * 2.0 - 0.8) * _going, 0, flick * 0.55))


func _bend(bone: String, r: Vector3) -> void:
	_skeleton.set_bone_pose_rotation(_b[bone], Quaternion.from_euler(r))


## Un pied : posé devant, il recule avec le sol, puis se replie et revient.
func _leg(i: int, phase: float, ground: float, reach: float, fold: float) -> void:
	var bones: Array = LEGS[i]
	var swing: float = 0.0     # avant (+) ou arrière (-)
	var up: float = 0.0        # repli pendant le retour
	var load_: float = 0.0     # appui : le boulet descend
	if phase < ground:
		var k: float = phase / ground
		swing = lerpf(1.0, -1.0, k)
		load_ = sin(k * PI)
	else:
		var k: float = (phase - ground) / (1.0 - ground)
		swing = lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, k * 1.08))
		up = pow(sin(minf(k * 1.08, 1.0) * PI), 1.2) * fold
	var a: float = swing * reach
	if i < 2:
		_bend(bones[0], Vector3(-a - up * 0.38, 0, 0))
		_bend(bones[1], Vector3(up * 1.05, 0, 0))
		_bend(bones[2], Vector3(up * 0.75 - load_ * reach * 0.30, 0, 0))
	else:
		_bend(bones[0], Vector3(-a * 0.92 - up * 0.42, 0, 0))
		_bend(bones[1], Vector3(up * 0.72 + maxf(0.0, a) * 0.10, 0, 0))
		_bend(bones[2], Vector3(-up * 0.85 - maxf(0.0, a) * 0.12, 0, 0))
		_bend(bones[3], Vector3(up * 0.95 - load_ * reach * 0.30, 0, 0))
