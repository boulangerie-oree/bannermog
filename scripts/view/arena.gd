class_name Arena
extends Node3D
## Décor de duel : cour impériale en ruine sous la lune brisée.

const SUN_FROM := Vector3(-0.80, 0.46, -0.42)   ## direction d'où vient le soleil
const SKY_SUN: float = 2.277                     ## azimut du soleil dans l'image du ciel

var _shard: Node3D
var _t: float = 0.0


## Ambiance du soir doré : soleil bas devant le visiteur, brume dans la vallée.
const GOLDEN: Dictionary = {
	"from": Vector3(-0.26, 0.36, 0.90), "sky": "soir_dore", "azimuth": 2.538, "gain": Vector3(0.84, 0.72, 0.62), "clip": 2.6,
	"color": Color("ffb06a"), "energy": 2.7, "ambient": 1.6, "exposure": 0.88, "fog": Color("b39a80"), "mist": 0.006, "moon": false,
}
## Écran d'accueil : soleil bas sur le côté, ciel d'orage derrière les toits.
const WELCOME: Dictionary = {
	"from": Vector3(0.80, 0.42, -0.45), "sky": "soir_orageux", "azimuth": SKY_SUN, "gain": Vector3(2.0, 1.9, 1.8), "clip": 6.0,
	"color": Color("ffc890"), "energy": 2.3, "ambient": 0.9, "exposure": 0.92, "fog": Color("9a9fa8"), "mist": 0.003, "haze": 0.4, "moon": true,
}
## Ambiance des batailles : même soir que le duel, plus chaud, lointains bleutés par l'air.
const FIELD: Dictionary = {
	"from": SUN_FROM, "sky": "soir_orageux", "azimuth": SKY_SUN, "gain": Vector3(2.3, 2.05, 1.8), "clip": 10.0,
	"color": Color("ffd6a6"), "energy": 2.6, "ambient": 0.95, "exposure": 0.90, "fog": Color("9fa3a6"), "mist": 0.0, "haze": 0.45, "moon": true,
}
## Carte de campagne : fin d'après-midi, soleil de côté pour modeler le relief.
const VALLEY: Dictionary = {
	"from": Vector3(-0.72, 0.55, 0.28), "sky": "soir_orageux", "azimuth": SKY_SUN, "gain": Vector3(2.2, 2.0, 1.8), "clip": 8.0,
	"color": Color("ffd09a"), "energy": 2.5, "ambient": 0.8, "exposure": 0.95, "fog": Color("a8adb2"), "mist": 0.0, "haze": 0.3, "moon": false,
}
## Cour du duel : soleil bas de côté, brume légère entre les ruines.
const COURT: Dictionary = {
	"from": Vector3(-0.62, 0.34, 0.70), "sky": "soir_dore", "azimuth": 2.538, "gain": Vector3(0.85, 0.66, 0.52), "clip": 3.0,
	"color": Color("ffae66"), "energy": 2.9, "ambient": 1.15, "exposure": 0.90, "fog": Color("b08d6e"), "mist": 0.004, "moon": true,
}
## Heures de bataille (voir Battlefield.build) : FIELD sert d'après-midi.
const HOURS: Dictionary = {
	"jour": FIELD,
	"matin": {
		"from": Vector3(0.66, 0.42, 0.55), "sky": "matin", "azimuth": 2.401, "gain": Vector3(0.44, 0.50, 0.60), "clip": 1.5,
		"color": Color("ffd09a"), "energy": 2.7, "ambient": 1.5, "exposure": 0.95, "fog": Color("9db0c6"), "mist": 0.006, "veil": 0.2, "halo": Vector3(1.25, 1.02, 0.80), "haze": 0.5, "density": 0.0042, "scatter": 0.07, "moon": false,
	},
	"soir": {
		"from": Vector3(-0.70, 0.30, 0.62), "sky": "soir_dore", "azimuth": 2.419, "gain": Vector3(0.92, 0.66, 0.50), "clip": 3.0,
		"color": Color("ffb27a"), "energy": 2.5, "ambient": 1.0, "exposure": 0.92, "fog": Color("b78f70"), "mist": 0.003, "haze": 0.4, "moon": true,
	},
	"pluie": {
		"from": Vector3(-0.40, 0.80, 0.30), "sky": "couvert", "azimuth": -2.95, "gain": Vector3(0.42, 0.45, 0.50), "clip": 1.4,
		"color": Color("c9d4e2"), "energy": 0.75, "ambient": 1.45, "exposure": 0.95, "fog": Color("828c98"), "mist": 0.006, "haze": 0.5, "density": 0.010, "moon": false,
	},
	# L'heure de Mille-Veilles : le soleil est couché depuis toujours, la brume est violette.
	"veille": {
		"from": Vector3(0.46, 0.34, 0.62), "sky": "soir_orageux", "azimuth": SKY_SUN, "gain": Vector3(0.24, 0.225, 0.34), "clip": 0.9, "stars": 0.55,
		"color": Color("c4c6ea"), "energy": 1.35, "ambient": 2.3, "exposure": 1.05, "fog": Color("37364f"), "mist": 0.008, "inject": 0.10, "haze": 0.45, "density": 0.012, "scatter": 0.06, "moon": true, "glow": 1.0,
	},
	# Toujours en dernier : le tirage au sort d'un décor ne connaît que les quatre premières.
	"nuit": {
		"from": Vector3(0.36, 0.46, 0.80), "sky": "soir_orageux", "azimuth": SKY_SUN, "gain": Vector3(0.045, 0.062, 0.115), "clip": 0.10, "stars": 1.0,
		"color": Color("93b0e6"), "energy": 1.15, "ambient": 5.5, "exposure": 1.15, "fog": Color("141c2e"), "mist": 0.003, "inject": 0.06, "haze": 0.2, "density": 0.011, "scatter": 0.05, "moon": true, "glow": 1.0,
	},
}
const STORM: Dictionary = {
	"from": SUN_FROM, "sky": "soir_orageux", "azimuth": SKY_SUN, "gain": Vector3(2.5, 2.35, 2.2), "clip": 14.0,
	"color": Color("ffdcae"), "energy": 2.4, "ambient": 1.0, "exposure": 0.95, "fog": Color("8f99a6"), "mist": 0.0, "moon": true,
}


## Ciel photographié, soleil du soir et lune brisée, communs à tous les décors.
static func add_sky(parent: Node3D, _rng: RandomNumberGenerator, shadow_distance: float, fog: float, mood: Dictionary = STORM) -> void:
	RenderingServer.global_shader_parameter_set("rain", 0.0)
	Nature.soak(0.0)
	var env := Environment.new()
	var shader := Shader.new()
	shader.code = """
shader_type sky;
uniform sampler2D pano : filter_linear, source_color, hint_default_black;
uniform vec3 gain;
uniform float clip;
uniform float stars = 0.0;
uniform vec3 sun_way = vec3(0.0, 1.0, 0.0);
uniform vec3 halo = vec3(0.0);
float twinkle(vec3 d) {
	// Une étoile au plus par case d'une grille en trois dimensions.
	vec3 g = d * 95.0;
	vec3 id = floor(g);
	vec3 h = fract(sin(vec3(dot(id, vec3(127.1, 311.7, 74.7)), dot(id, vec3(269.5, 183.3, 246.1)), dot(id, vec3(113.5, 271.9, 124.6)))) * 43758.5);
	float r = length(fract(g) - 0.25 - h * 0.5);
	return step(0.93, h.x) * smoothstep(0.16, 0.02, r) * (0.25 + 2.2 * pow(h.y, 6.0));
}
void sky() {
	vec2 uv = vec2(atan(EYEDIR.x, -EYEDIR.z) / TAU + 0.5, acos(clamp(EYEDIR.y, -1.0, 1.0)) / PI);
	uv.y = min(uv.y, 0.497);
	// Le soleil est rendu par la lumière du décor : on écrête celui de la photo.
	vec3 c = min(textureLod(pano, uv, 0.0).rgb * gain, vec3(clip));
	if (stars > 0.0) {
		// De nuit, les nuages de la photo ne gardent que leurs formes, sous la lune.
		float l = dot(textureLod(pano, uv, 0.0).rgb, vec3(0.3, 0.6, 0.1));
		c = mix(vec3(0.0050, 0.0095, 0.026), vec3(0.030, 0.042, 0.075), smoothstep(0.25, 1.8, l) * 0.75) + vec3(0.010, 0.016, 0.030) * smoothstep(0.35, 0.0, EYEDIR.y);
	}
	if (stars > 0.0) c += vec3(0.80, 0.90, 1.10) * twinkle(EYEDIR) * smoothstep(0.02, 0.30, EYEDIR.y) * (1.0 - smoothstep(0.035, 0.065, c.b)) * stars;
	// Brume dorée autour du soleil : sans elle, les arbres voilés sortaient plus clairs que le ciel.
	float near = max(dot(normalize(EYEDIR * vec3(1.0, 0.6, 1.0)), sun_way), 0.0);
	c = mix(c, max(c, halo), pow(near, 3.0) * smoothstep(0.75, 0.0, EYEDIR.y));
	COLOR = mix(c, vec3(0.10, 0.11, 0.065), smoothstep(0.02, -0.05, EYEDIR.y));
}"""
	var dome := ShaderMaterial.new()
	dome.shader = shader
	dome.set_shader_parameter("pano", load("res://assets/sky/%s.hdr" % mood["sky"]))
	dome.set_shader_parameter("gain", mood["gain"])
	dome.set_shader_parameter("clip", mood["clip"])
	dome.set_shader_parameter("stars", mood.get("stars", 0.0))
	dome.set_shader_parameter("sun_way", Vector3(sin(float(mood["azimuth"])), 0.15, cos(float(mood["azimuth"]))).normalized())    # le ciel tourne avec sa photo
	dome.set_shader_parameter("halo", mood.get("halo", Vector3.ZERO))
	var sky := Sky.new()
	sky.sky_material = dome
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.sky_rotation = Vector3(0, atan2(mood["from"].x, mood["from"].z) - float(mood["azimuth"]), 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = mood["ambient"]
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = mood["exposure"]
	env.tonemap_white = 6.0
	env.ssao_enabled = true
	env.ssao_radius = 0.8
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_hdr_threshold = 1.4
	env.fog_enabled = fog > 0.0
	env.fog_light_color = mood["fog"]
	env.fog_light_energy = 0.7
	env.fog_sun_scatter = mood.get("scatter", 0.25)
	env.fog_density = mood.get("density", fog)
	env.fog_sky_affect = 0.15
	env.fog_aerial_perspective = mood.get("haze", 0.0)
	if mood["mist"] > 0.0:
		# Brume basse, traversée par les rayons ; reflets des flaques (coupés en qualité moindre : quality.gd).
		env.fog_aerial_perspective = 0.35 if mood.get("stars", 0.0) == 0.0 else 0.0
		env.fog_sky_affect = mood.get("veil", 0.0)
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = mood["mist"]
		env.volumetric_fog_albedo = Color(1.0, 0.93, 0.84)
		env.volumetric_fog_anisotropy = 0.55
		env.volumetric_fog_length = 90.0
		env.volumetric_fog_ambient_inject = mood.get("inject", 0.35)
		env.volumetric_fog_sky_affect = mood.get("veil", 0.0)
		env.ssr_enabled = true
		env.ssr_max_steps = 48
		env.set_meta("rich", true)
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.12
	var world := WorldEnvironment.new()
	world.environment = env
	world.add_to_group("sky")
	parent.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.basis = Basis.looking_at(-(mood["from"] as Vector3).normalized(), Vector3.UP)
	sun.light_color = mood["color"]
	sun.light_energy = mood["energy"]
	sun.light_angular_distance = 0.5
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_max_distance = shadow_distance
	sun.set_meta("distance", shadow_distance)
	sun.add_to_group("sun")
	sun.directional_shadow_blend_splits = true
	parent.add_child(sun)
	if mood["moon"]:
		_moon(parent)


## La lune brisée, pâle en plein jour : une grande image très loin.
static func _moon(parent: Node3D) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(330, 330)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = load("res://assets/textures/lune_brisee.png")
	m.albedo_color = Color(1.25, 1.28, 1.35, 0.62)
	m.disable_fog = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var moon := MeshInstance3D.new()
	moon.mesh = quad
	moon.material_override = m
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon.position = Vector3(330, 420, 900)
	moon.basis = Basis.looking_at(moon.position, Vector3.UP) * Basis(Vector3.BACK, 0.35)
	parent.add_child(moon)


## Pavé de pierre ou poutre dont la texture se projette d'elle-même.
static func block(parent: Node3D, size: Vector3, material: Material, at: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	return MeshKit.box(parent, size, material, at, rot)


## Pose un modèle sur un cercle, face au centre.
func _put(model: String, a: float, away: float, turn: float, size: float = 1.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = Nature.model(model)
	node.position = Vector3(cos(a) * away, -0.03, sin(a) * away)
	node.rotation.y = -a - PI / 2.0 + turn
	node.scale = Vector3.ONE * size
	add_child(node)
	Flames.light(model, node)
	return node


## Pavés usés : mousse dans les joints, flaques dans les creux.
func _paving(radius: float) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform sampler2D stone_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_r : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D blot : filter_linear_mipmap, repeat_enable;
uniform sampler2D litter_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float reach = 13.0;
varying vec3 w;
void vertex() { w = VERTEX; }
void fragment() {
	vec2 p = w.xz;
	vec2 uv = p / 3.0;
	float big = texture(blot, p * 0.035).r;
	float small = texture(blot, p * 0.23 + 0.4).r;
	vec3 orm = texture(stone_r, uv).rgb;
	vec3 c = texture(stone_c, uv).rgb * vec3(0.68, 0.65, 0.60) * (0.70 + 0.6 * small);
	float joint = smoothstep(0.85, 0.45, orm.r);
	c = mix(c, vec3(0.075, 0.095, 0.030), joint * smoothstep(0.35, 0.65, big + (small - 0.5) * 0.5) * 0.85);
	// Terre apportée du pré au pied des murs, et feuilles mortes que le vent y pousse.
	float rim = smoothstep(reach - 3.2, reach - 0.4, length(p) + (small - 0.5) * 3.0 + (big - 0.5) * 2.0);
	c = mix(c, vec3(0.13, 0.095, 0.06) * (0.7 + 0.6 * small), rim * 0.8);
	vec3 leaf = texture(litter_c, p / 1.7).rgb;
	float drift = smoothstep(0.50, 0.62, rim * 0.55 + small * 0.55 + (leaf.r - 0.25) * 0.5);
	c = mix(c, leaf * 0.9, drift);
	float wet = smoothstep(0.50, 0.66, big * 0.75 + (1.0 - small) * 0.25);
	float pool = smoothstep(0.64, 0.68, big * 0.75 + (1.0 - small) * 0.25 + joint * 0.05);
	ALBEDO = c * mix(1.0, 0.45, wet);
	NORMAL_MAP = mix(texture(stone_n, uv).rgb, vec3(0.5, 0.5, 1.0), pool * (1.0 - drift) * 0.96);
	NORMAL_MAP_DEPTH = 1.2;
	TANGENT = normalize((VIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	BINORMAL = normalize((VIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = mix(mix(orm.g, 0.35, wet), 0.04, pool);
	SPECULAR = 0.5;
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
	m.set_shader_parameter("litter_c", Mats.texture("litiere_couleur"))
	m.set_shader_parameter("reach", radius)
	m.set_shader_parameter("stone_c", Mats.texture("dalles_couleur"))
	m.set_shader_parameter("stone_n", Mats.texture("dalles_relief"))
	m.set_shader_parameter("stone_r", Mats.texture("dalles_orm"))
	return m


func build(radius: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	add_sky(self, rng, 50.0, 0.0035, COURT)
	var ground := Battlefield.new()
	add_child(ground)
	ground.build_meadow(radius + 3.0, rng, radius + 0.5)
	var floor_ := MeshKit.cyl(self, radius + 1.2, radius + 1.4, 0.3, _paving(radius), Vector3(0, -0.145, 0), Vector3.ZERO, 64)
	floor_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Mur d'enceinte écroulé, avec une brèche, du lierre et des éboulis à son pied.
	var wall: float = radius + 1.5
	var count: int = int(TAU * wall / 4.1)
	for i in count:
		var a: float = TAU * (i + 0.5) / count
		if i == count / 2:
			_put("eboulis", a, wall, 0.0)
			_put("eboulis", a + 0.12, wall + 0.6, 1.4)
			continue
		var ruin: MeshInstance3D = _put(["ruine_a", "ruine_b", "ruine_d", "ruine_c", "ruine_b", "ruine_a", "ruine_c"][i % 7], a, wall, 0.0 if i % 2 == 0 else PI)
		if i % 2 == 1:
			_put("eboulis", a + 0.1, wall - 1.1, a * 3.0, rng.randf_range(0.4, 0.8))
		_put(["buisson_a", "buisson_b"][i % 2], a + rng.randf_range(-0.12, 0.12), wall + 1.2, a, rng.randf_range(0.9, 1.6))
		# Lierre plaqué sur la face intérieure, plus dru d'un pan sur deux.
		for k in 2:
			Nature.climb(ruin, "lierre_a" if (i + k) % 2 == 0 else "lierre_b", rng.randf_range(-1.7, 1.7), i % 2 == 1)
		_put(["fougere_a", "fougere_b"][i % 2], a + rng.randf_range(-0.14, 0.14), wall - rng.randf_range(0.6, 1.0), a * 5.0, rng.randf_range(0.7, 1.1))
		if i % 3 == 0:
			_put("buisson_b", a - 0.14, wall - 0.75, a * 2.0, 0.55)
	_weeds(radius, rng)
	for i in 8:
		var a: float = TAU * (i + 0.5) / 8.0
		if i % 2 == 0:
			_put("colonne" if i % 4 == 0 else "colonne_b", a, radius - 0.4, a)
			continue
		var at := Vector3(cos(a), 0, sin(a)) * (radius - 0.4)
		var wood := Nature.photo("bois", 1.5, Color(0.55, 0.44, 0.34), true)
		MeshKit.cyl(self, 0.05, 0.065, 4.6, wood, at + Vector3(0, 2.3, 0), Vector3.ZERO, 10)
		var flag := BannerView.cloth(Color("2c437c") if i % 4 == 1 else Color("8a2f26"), "couronne" if i % 4 == 1 else "anneau", Vector2(1.1, 2.2))
		flag.position = at + Vector3(0, 4.35, 0)
		flag.rotation.y = -a - PI / 2.0
		add_child(flag)
		MeshKit.cyl(self, 0.03, 0.03, 1.3, wood, at + Vector3(0, 4.38, 0), Vector3(0, -a + PI / 2.0, PI / 2.0), 8)
	# Deux braseros éclairent l'entrée du champ clos.
	for s: float in [-1.0, 1.0]:
		var fire := OmniLight3D.new()
		fire.light_color = Color("ff9a4a")
		fire.light_energy = 2.0
		fire.omni_range = 6.0
		_put("brasero", PI / 2.0 + s * 0.30, radius - 0.6, 0.0).add_child(fire)
		fire.position = Vector3(0, 1.3, 0)
	# L'éclat de mog qui veille sur la cour.
	_shard = Node3D.new()
	_shard.position = Vector3(0, 3.4, radius + 1.0)
	add_child(_shard)
	_shard.add_child(BannerView.crystal(Color("6fe3ff"), 0.55))
	var glow := OmniLight3D.new()
	glow.light_color = Color("6fe3ff")
	glow.omni_range = 7.0
	glow.light_energy = 2.0
	_shard.add_child(glow)


## Herbes folles : serrées au pied des murs, quelques brins entre les pavés vers le centre.
func _weeds(radius: float, rng: RandomNumberGenerator) -> void:
	for pass_ in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Nature.tuft(rng, 16 if pass_ == 0 else 7, 0.16 if pass_ == 0 else 0.05)
		mm.instance_count = 520 if pass_ == 0 else 260
		for i in mm.instance_count:
			var away: float = radius + 1.1 - absf(rng.randfn()) * 0.9 if pass_ == 0 else radius * sqrt(rng.randf_range(0.10, 1.0))
			var at: Vector2 = Vector2.from_angle(rng.randf() * TAU) * away
			var size: float = rng.randf_range(0.35, 0.85) if pass_ == 0 else rng.randf_range(0.14, 0.30)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(at.x, 0.0, at.y)))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func _process(delta: float) -> void:
	if _shard == null:
		return
	_t += delta
	_shard.rotation.y = _t * 0.6
	_shard.position.y = 3.4 + sin(_t * 1.3) * 0.2
